import * as path from 'node:path';
import {
  Annotations,
  Aws,
  CfnOutput,
  Duration,
  Fn,
  Names,
  RemovalPolicy,
  Stack,
  type StackProps,
} from 'aws-cdk-lib';
import * as apigw from 'aws-cdk-lib/aws-apigatewayv2';
import { HttpLambdaIntegration } from 'aws-cdk-lib/aws-apigatewayv2-integrations';
import * as budgets from 'aws-cdk-lib/aws-budgets';
import * as dynamodb from 'aws-cdk-lib/aws-dynamodb';
import * as iam from 'aws-cdk-lib/aws-iam';
import * as lambda from 'aws-cdk-lib/aws-lambda';
import { NodejsFunction, OutputFormat } from 'aws-cdk-lib/aws-lambda-nodejs';
import * as logs from 'aws-cdk-lib/aws-logs';
import * as s3 from 'aws-cdk-lib/aws-s3';
import type { Construct } from 'constructs';
import { DEV_WEB_ORIGINS, type DeployConfig } from './deploy-config';
import { WebHosting } from './web-hosting';

export interface VesperStackProps extends StackProps {
  config: DeployConfig;
}

const BACKEND_ROOT = path.join(__dirname, '..');

export class VesperStack extends Stack {
  readonly mediaBucket: s3.Bucket;
  readonly jobsTable: dynamodb.Table;
  readonly httpApi: apigw.HttpApi;
  readonly functions: Record<string, NodejsFunction> = {};
  readonly web: WebHosting;

  constructor(scope: Construct, id: string, props: VesperStackProps) {
    super(scope, id, props);
    const { config } = props;

    // --- Storage -------------------------------------------------------------------------
    this.mediaBucket = new s3.Bucket(this, 'MediaBucket', {
      blockPublicAccess: s3.BlockPublicAccess.BLOCK_ALL,
      encryption: s3.BucketEncryption.S3_MANAGED,
      enforceSSL: true,
      lifecycleRules: [
        { id: 'expire-after-7-days', expiration: Duration.days(7), abortIncompleteMultipartUploadAfter: Duration.days(1) },
      ],
      // Browser uploads (Flutter Web): presigned PUT, then GET/HEAD for playback. Content-Type is
      // the only request header the client sets; ETag is exposed for upload verification.
      cors: [
        {
          allowedMethods: [s3.HttpMethods.PUT, s3.HttpMethods.GET, s3.HttpMethods.HEAD],
          allowedOrigins: [...config.webOrigins, 'http://localhost:*', 'http://127.0.0.1:*'],
          allowedHeaders: ['Content-Type'],
          exposedHeaders: ['ETag'],
          maxAge: 3000,
        },
      ],
      removalPolicy: RemovalPolicy.DESTROY,
      autoDeleteObjects: true,
    });

    this.jobsTable = new dynamodb.Table(this, 'JobsTable', {
      partitionKey: { name: 'pk', type: dynamodb.AttributeType.STRING },
      billingMode: dynamodb.BillingMode.PAY_PER_REQUEST,
      timeToLiveAttribute: 'ttl',
      removalPolicy: RemovalPolicy.DESTROY,
    });

    // --- Shared Lambda wiring -------------------------------------------------------------
    const saltParamArn = this.formatArn({
      service: 'ssm',
      resource: 'parameter',
      resourceName: config.quotaSaltParam.replace(/^\//, ''),
    });
    const baseEnv: Record<string, string> = {
      MEDIA_BUCKET: this.mediaBucket.bucketName,
      JOBS_TABLE: this.jobsTable.tableName,
      HAIKU_MODEL_ID: config.haikuModelId,
      SONNET_MODEL_ID: config.sonnetModelId,
      EMBED_MODEL_ID: config.embedModelId,
      QUOTA_DIGEST_PER_DAY: String(config.quota.digest),
      QUOTA_EMBED_PER_DAY: String(config.quota.embed),
      QUOTA_SYNTH_PER_DAY: String(config.quota.synth),
      QUOTA_CONTEXT_PER_DAY: String(config.quota.context),
      QUOTA_UPLOAD_PER_DAY: String(config.quota.upload),
      QUOTA_SALT_PARAM: config.quotaSaltParam,
      // Used until the operator stores a real secret in SSM (see backend/README.md).
      QUOTA_SALT_FALLBACK: Fn.join('-', [Names.uniqueId(this), Aws.ACCOUNT_ID]),
      NODE_OPTIONS: '--enable-source-maps',
    };

    const makeFn = (
      name: string,
      entry: string,
      opts: { memoryMB?: number; timeout?: Duration; env?: Record<string, string>; retryAttempts?: number } = {},
    ): NodejsFunction => {
      const fn = new NodejsFunction(this, name, {
        entry: path.join(BACKEND_ROOT, 'src', 'handlers', `${entry}.ts`),
        handler: 'handler',
        runtime: lambda.Runtime.NODEJS_22_X,
        architecture: lambda.Architecture.ARM_64,
        memorySize: opts.memoryMB ?? 256,
        timeout: opts.timeout ?? Duration.seconds(15),
        environment: { ...baseEnv, ...opts.env },
        logGroup: new logs.LogGroup(this, `${name}Logs`, {
          retention: logs.RetentionDays.ONE_WEEK,
          removalPolicy: RemovalPolicy.DESTROY,
        }),
        ...(opts.retryAttempts !== undefined ? { retryAttempts: opts.retryAttempts } : {}),
        projectRoot: BACKEND_ROOT,
        depsLockFilePath: path.join(BACKEND_ROOT, 'package-lock.json'),
        bundling: {
          // Local esbuild only (no Docker), so `cdk deploy` works from Windows. The bundle is
          // pure JS: no native modules (sharp and friends are banned, see the palette task).
          forceDockerBundling: false,
          minify: true,
          sourceMap: true,
          target: 'node22',
          format: OutputFormat.CJS,
          // Bundle the AWS SDK too, so behavior does not depend on the runtime's SDK version.
          externalModules: [],
        },
      });
      this.functions[name] = fn;
      return fn;
    };

    const readsSalt = new iam.PolicyStatement({ actions: ['ssm:GetParameter'], resources: [saltParamArn] });

    const bedrockPolicy = new iam.PolicyStatement({
      actions: ['bedrock:InvokeModel', 'bedrock:InvokeModelWithResponseStream'],
      resources: [
        // Foundation models are reached through cross-region inference profiles, which fan out
        // to the underlying models in other regions: allow both resource types.
        'arn:aws:bedrock:*::foundation-model/*',
        `arn:aws:bedrock:${this.region}:${this.account}:inference-profile/*`,
      ],
    });

    // --- Functions ------------------------------------------------------------------------
    const conductor = makeFn('ConductorFn', 'conductor', {
      memoryMB: 1536,
      timeout: Duration.minutes(15),
      retryAttempts: 0, // a failed digestion is retried by the client, never replayed blindly
    });
    this.jobsTable.grantReadWriteData(conductor);
    this.mediaBucket.grantRead(conductor, 'uploads/*');
    this.mediaBucket.grantPut(conductor, 'transcripts/*');
    this.mediaBucket.grantRead(conductor, 'transcripts/*');
    conductor.addToRolePolicy(bedrockPolicy);
    conductor.addToRolePolicy(
      new iam.PolicyStatement({
        actions: ['transcribe:StartTranscriptionJob', 'transcribe:GetTranscriptionJob'],
        resources: [this.formatArn({ service: 'transcribe', resource: 'transcription-job', resourceName: '*' })],
      }),
    );

    const uploads = makeFn('UploadsFn', 'uploads');
    this.mediaBucket.grantPut(uploads, 'uploads/*');
    this.jobsTable.grantReadWriteData(uploads);
    uploads.addToRolePolicy(readsSalt);

    const digestStart = makeFn('DigestStartFn', 'digest-start', {
      env: { CONDUCTOR_FUNCTION_NAME: conductor.functionName },
    });
    this.jobsTable.grantReadWriteData(digestStart);
    conductor.grantInvoke(digestStart);
    digestStart.addToRolePolicy(readsSalt);

    const digestStatus = makeFn('DigestStatusFn', 'digest-status');
    this.jobsTable.grantReadData(digestStatus);

    const embed = makeFn('EmbedFn', 'embed', { timeout: Duration.seconds(20) });
    this.jobsTable.grantReadWriteData(embed);
    embed.addToRolePolicy(bedrockPolicy);
    embed.addToRolePolicy(readsSalt);

    // Synthesis only needs Sonnet: allow that inference profile and its underlying foundation
    // model (the profile id minus its region prefix, in any region the profile fans out to).
    const sonnetFoundationId = config.sonnetModelId.replace(/^[a-z]+(?:-[a-z]+)?\.(?=anthropic\.)/, '');
    const sonnetPolicy = new iam.PolicyStatement({
      actions: ['bedrock:InvokeModel'],
      resources: [
        `arn:aws:bedrock:*::foundation-model/${sonnetFoundationId}`,
        `arn:aws:bedrock:${this.region}:${this.account}:inference-profile/${config.sonnetModelId}`,
      ],
    });
    // 25 s keeps the Lambda under API Gateway's 29 s integration limit, so a slow model surfaces
    // as a typed error and not as a gateway 503.
    const synthesize = makeFn('SynthesizeFn', 'synthesize', { timeout: Duration.seconds(25) });
    this.jobsTable.grantReadWriteData(synthesize);
    synthesize.addToRolePolicy(sonnetPolicy);
    synthesize.addToRolePolicy(readsSalt);

    // Compile writes a longer document than an answer, so the model gets the whole 25 s as well.
    const compile = makeFn('CompileFn', 'compile', { timeout: Duration.seconds(25) });
    this.jobsTable.grantReadWriteData(compile);
    compile.addToRolePolicy(sonnetPolicy);
    compile.addToRolePolicy(readsSalt);

    const context = makeFn('ContextFn', 'context', { timeout: Duration.seconds(15) });
    this.jobsTable.grantReadWriteData(context);
    context.addToRolePolicy(readsSalt);

    // --- HTTP API -------------------------------------------------------------------------
    this.httpApi = new apigw.HttpApi(this, 'HttpApi', {
      apiName: 'vesper-api',
      createDefaultStage: false,
      corsPreflight: {
        allowOrigins: config.webOrigins,
        allowMethods: [apigw.CorsHttpMethod.GET, apigw.CorsHttpMethod.POST, apigw.CorsHttpMethod.OPTIONS],
        allowHeaders: ['content-type'],
        maxAge: Duration.hours(1),
      },
    });
    const stage = new apigw.HttpStage(this, 'DefaultStage', {
      httpApi: this.httpApi,
      stageName: '$default',
      autoDeploy: true,
      throttle: config.throttle,
    });

    const route = (method: apigw.HttpMethod, routePath: string, fn: NodejsFunction) =>
      this.httpApi.addRoutes({
        path: routePath,
        methods: [method],
        integration: new HttpLambdaIntegration(`${fn.node.id}Integration`, fn),
      });
    route(apigw.HttpMethod.POST, '/v1/uploads', uploads);
    route(apigw.HttpMethod.POST, '/v1/digest', digestStart);
    route(apigw.HttpMethod.GET, '/v1/digest/{jobId}', digestStatus);
    route(apigw.HttpMethod.POST, '/v1/embed', embed);
    route(apigw.HttpMethod.POST, '/v1/synthesize', synthesize);
    route(apigw.HttpMethod.POST, '/v1/compile', compile);
    route(apigw.HttpMethod.POST, '/v1/context', context);

    // --- Cost guardrail -------------------------------------------------------------------
    new budgets.CfnBudget(this, 'MonthlyBudget', {
      budget: {
        budgetName: 'vesper-monthly',
        budgetType: 'COST',
        timeUnit: 'MONTHLY',
        budgetLimit: { amount: config.budgetUsd, unit: 'USD' },
      },
      notificationsWithSubscribers: [
        { threshold: 50, type: 'ACTUAL' },
        { threshold: 80, type: 'ACTUAL' },
        { threshold: 100, type: 'FORECASTED' },
      ].map(({ threshold, type }) => ({
        notification: {
          notificationType: type,
          comparisonOperator: 'GREATER_THAN',
          threshold,
          thresholdType: 'PERCENTAGE',
        },
        subscribers: [{ subscriptionType: 'EMAIL', address: config.budgetEmail }],
      })),
    });

    if (config.webOrigins.every((o) => DEV_WEB_ORIGINS.includes(o))) {
      Annotations.of(this).addWarningV2(
        'vesper:no-web-origin',
        'VESPER_WEB_ORIGIN is not set: only localhost origins can call the API from a browser.',
      );
    }

    // --- Web hosting and GitHub OIDC deploy roles (spec 06 task 1) -------------------------
    // The CSP allows the API and the media bucket by exact origin. The API and media CORS lists
    // come from VESPER_WEB_ORIGIN instead of the distribution domain: referencing the domain
    // there would make API -> distribution -> API a dependency cycle.
    this.web = new WebHosting(this, 'Web', {
      apiOrigin: this.httpApi.apiEndpoint,
      mediaHost: this.mediaBucket.bucketRegionalDomainName,
      githubRepo: config.githubRepo,
      ...(config.githubOidcProviderArn ? { githubOidcProviderArn: config.githubOidcProviderArn } : {}),
    });

    // --- Outputs --------------------------------------------------------------------------
    new CfnOutput(this, 'ApiUrl', {
      value: stage.url,
      description: 'Public base URL of the API. Pass it to the Flutter app as --dart-define=VESPER_API_URL=...',
    });
    new CfnOutput(this, 'WebUrl', {
      value: `https://${this.web.distribution.distributionDomainName}`,
      description: 'Public URL of the web app. Set it as VESPER_WEB_ORIGIN and redeploy so the API and media CORS allow it.',
    });
    new CfnOutput(this, 'WebBucketName', { value: this.web.bucket.bucketName, description: 'GitHub variable WEB_BUCKET' });
    new CfnOutput(this, 'DistributionId', {
      value: this.web.distribution.distributionId,
      description: 'GitHub variable DISTRIBUTION_ID',
    });
    new CfnOutput(this, 'DeployRoleArn', {
      value: this.web.deployRole.roleArn,
      description: 'GitHub variable DEPLOY_ROLE_ARN (main)',
    });
    new CfnOutput(this, 'StagingDeployRoleArn', {
      value: this.web.stagingDeployRole.roleArn,
      description: 'GitHub variable STAGING_DEPLOY_ROLE_ARN (develop, staging/ prefix only)',
    });
    new CfnOutput(this, 'MediaBucketName', { value: this.mediaBucket.bucketName });
    new CfnOutput(this, 'ConductorFunctionName', { value: conductor.functionName });
  }
}
