import { App } from 'aws-cdk-lib';
import { Match, Template } from 'aws-cdk-lib/assertions';
import { describe, expect, it } from 'vitest';
import { inferenceProfilePrefix, loadDeployConfig } from '../lib/deploy-config';
import { VesperStack } from '../lib/vesper-stack';

const baseEnv = { VESPER_BUDGET_EMAIL: 'me@vesper-test.dev', AWS_REGION: 'us-east-1' };

function synth(env: NodeJS.ProcessEnv = baseEnv): Template {
  // Skip esbuild: these tests assert the template, the bundle is exercised by `cdk synth`.
  const app = new App({ context: { 'aws:cdk:bundling-stacks': [] } });
  const stack = new VesperStack(app, 'TestStack', {
    config: loadDeployConfig(env),
    env: { account: '123456789012', region: 'us-east-1' },
  });
  return Template.fromStack(stack);
}

describe('deploy config', () => {
  it('requires a real budget email', () => {
    expect(() => loadDeployConfig({})).toThrow(/VESPER_BUDGET_EMAIL/);
    expect(() => loadDeployConfig({ VESPER_BUDGET_EMAIL: 'you@example.com' })).toThrow(/VESPER_BUDGET_EMAIL/);
  });

  it('defaults to cross-region inference profiles that match the region', () => {
    expect(loadDeployConfig(baseEnv).haikuModelId).toBe('us.anthropic.claude-haiku-4-5-20251001-v1:0');
    expect(loadDeployConfig(baseEnv).sonnetModelId).toBe('us.anthropic.claude-sonnet-4-5-20250929-v1:0');
    expect(loadDeployConfig(baseEnv).embedModelId).toBe('amazon.titan-embed-text-v2:0');
    expect(inferenceProfilePrefix('eu-west-1')).toBe('eu');
    expect(inferenceProfilePrefix('ap-southeast-2')).toBe('apac');
    expect(loadDeployConfig({ ...baseEnv, AWS_REGION: 'eu-west-1' }).haikuModelId.startsWith('eu.')).toBe(true);
  });

  it('lets the environment override models, quotas and origins', () => {
    const c = loadDeployConfig({
      ...baseEnv,
      VESPER_MODEL_FAST: 'custom-fast',
      VESPER_QUOTA_DIGEST_PER_DAY: '5',
      VESPER_WEB_ORIGIN: 'https://app.example.org/',
    });
    expect(c.haikuModelId).toBe('custom-fast');
    expect(c.quota.digest).toBe(5);
    expect(c.webOrigins).toContain('https://app.example.org');
    expect(() => loadDeployConfig({ ...baseEnv, VESPER_QUOTA_DIGEST_PER_DAY: '-1' })).toThrow();
  });

  it('defaults the GitHub repo and validates what reaches the IAM trust policy', () => {
    expect(loadDeployConfig(baseEnv).githubRepo).toBe('HeslerCuevas@176766870/vesper@1468120701');
    expect(loadDeployConfig(baseEnv).githubOidcProviderArn).toBeUndefined();
    expect(loadDeployConfig({ ...baseEnv, VESPER_GITHUB_REPO: 'me/fork' }).githubRepo).toBe('me/fork');
    for (const bad of ['no-slash', 'a/b/c', 'me/*', 'me/fork" ,"x']) {
      expect(() => loadDeployConfig({ ...baseEnv, VESPER_GITHUB_REPO: bad })).toThrow(/VESPER_GITHUB_REPO/);
    }
    expect(() => loadDeployConfig({ ...baseEnv, VESPER_GITHUB_OIDC_PROVIDER_ARN: 'arn:aws:iam::1:role/x' })).toThrow(
      /VESPER_GITHUB_OIDC_PROVIDER_ARN/,
    );
  });
});

describe('VesperStack', () => {
  const t = synth();

  it('has a private media bucket that expires objects after 7 days', () => {
    t.hasResourceProperties('AWS::S3::Bucket', {
      PublicAccessBlockConfiguration: {
        BlockPublicAcls: true,
        BlockPublicPolicy: true,
        IgnorePublicAcls: true,
        RestrictPublicBuckets: true,
      },
      LifecycleConfiguration: { Rules: Match.arrayWith([Match.objectLike({ ExpirationInDays: 7, Status: 'Enabled' })]) },
    });
  });

  it('allows PUT, GET and HEAD with Content-Type from the app origins (S3 CORS)', () => {
    t.hasResourceProperties('AWS::S3::Bucket', {
      CorsConfiguration: {
        CorsRules: [
          Match.objectLike({
            AllowedMethods: ['PUT', 'GET', 'HEAD'],
            AllowedHeaders: ['Content-Type'],
            ExposedHeaders: ['ETag'],
            AllowedOrigins: Match.arrayWith(['http://localhost:*']),
          }),
        ],
      },
    });
  });

  it('configures HTTP API CORS for the browser app and throttles the stage', () => {
    t.hasResourceProperties('AWS::ApiGatewayV2::Api', {
      CorsConfiguration: Match.objectLike({
        AllowHeaders: ['content-type'],
        AllowMethods: Match.arrayWith(['GET', 'POST', 'OPTIONS']),
        AllowOrigins: Match.arrayWith(['http://localhost:8080']),
      }),
    });
    t.hasResourceProperties('AWS::ApiGatewayV2::Stage', {
      DefaultRouteSettings: { ThrottlingRateLimit: 20, ThrottlingBurstLimit: 40 },
    });
  });

  it('exposes exactly the spec 02 routes plus POST /v1/synthesize and POST /v1/compile', () => {
    const routes = Object.values(t.findResources('AWS::ApiGatewayV2::Route')).map(
      (r) => (r.Properties as { RouteKey: string }).RouteKey,
    );
    expect(routes.sort()).toEqual(
      [
        'GET /v1/digest/{jobId}',
        'POST /v1/compile',
        'POST /v1/context',
        'POST /v1/digest',
        'POST /v1/embed',
        'POST /v1/synthesize',
        'POST /v1/uploads',
      ].sort(),
    );
  });

  it('uses a TTL on the jobs table', () => {
    t.hasResourceProperties('AWS::DynamoDB::Table', {
      TimeToLiveSpecification: { AttributeName: 'ttl', Enabled: true },
      BillingMode: 'PAY_PER_REQUEST',
    });
  });

  it('grants Bedrock InvokeModel on both foundation-model/* and inference-profile/*', () => {
    const policies = Object.values(t.findResources('AWS::IAM::Policy'));
    const statements = policies.flatMap(
      (p) =>
        (p.Properties as { PolicyDocument: { Statement: Array<{ Action: string | string[]; Resource: unknown }> } })
          .PolicyDocument.Statement,
    );
    const bedrock = statements.filter(
      (s) => JSON.stringify(s.Action).includes('bedrock:InvokeModel') && JSON.stringify(s.Resource).includes('foundation-model/*'),
    );
    expect(bedrock.length).toBeGreaterThanOrEqual(2); // conductor and embed
    for (const s of bedrock) {
      const resources = JSON.stringify(s.Resource);
      expect(resources).toContain('foundation-model/*');
      expect(resources).toContain('inference-profile/*');
    }
  });

  it('wires SynthesizeFn with a 25 s timeout, the synth quota env and Sonnet-only InvokeModel', () => {
    const fns = Object.entries(t.findResources('AWS::Lambda::Function')).filter(([id]) => id.startsWith('SynthesizeFn'));
    expect(fns).toHaveLength(1);
    const [fnId, fn] = fns[0]!;
    const props = fn.Properties as { Timeout: number; Handler: string; Environment: { Variables: Record<string, unknown> } };
    expect(props.Timeout).toBe(25);
    expect(props.Environment.Variables.SONNET_MODEL_ID).toBe('us.anthropic.claude-sonnet-4-5-20250929-v1:0');
    expect(props.Environment.Variables.QUOTA_SYNTH_PER_DAY).toBe('30');

    const policies = Object.entries(t.findResources('AWS::IAM::Policy')).filter(([id]) => id.startsWith('SynthesizeFn'));
    expect(policies).toHaveLength(1);
    const statements = (
      policies[0]![1].Properties as { PolicyDocument: { Statement: Array<{ Action: string | string[]; Resource: unknown }> } }
    ).PolicyDocument.Statement;
    const invoke = statements.filter((s) => JSON.stringify(s.Action).includes('bedrock:'));
    expect(invoke).toHaveLength(1);
    expect(invoke[0]!.Action).toBe('bedrock:InvokeModel');
    const resources = JSON.stringify(invoke[0]!.Resource);
    expect(resources).toContain('foundation-model/anthropic.claude-sonnet-4-5-20250929-v1:0');
    expect(resources).toContain('inference-profile/us.anthropic.claude-sonnet-4-5-20250929-v1:0');
    expect(resources).not.toContain('claude-haiku');
    expect(resources).not.toContain('/*"');
    expect(fnId).toMatch(/^SynthesizeFn/);
  });

  it('wires CompileFn like SynthesizeFn: 25 s, the synth quota and Sonnet-only InvokeModel', () => {
    const fns = Object.entries(t.findResources('AWS::Lambda::Function')).filter(([id]) => id.startsWith('CompileFn'));
    expect(fns).toHaveLength(1);
    const props = fns[0]![1].Properties as { Timeout: number; Environment: { Variables: Record<string, unknown> } };
    expect(props.Timeout).toBe(25);
    expect(props.Environment.Variables.SONNET_MODEL_ID).toBe('us.anthropic.claude-sonnet-4-5-20250929-v1:0');
    expect(props.Environment.Variables.QUOTA_SYNTH_PER_DAY).toBe('30');

    const policies = Object.entries(t.findResources('AWS::IAM::Policy')).filter(([id]) => id.startsWith('CompileFn'));
    expect(policies).toHaveLength(1);
    const statements = (
      policies[0]![1].Properties as { PolicyDocument: { Statement: Array<{ Action: string | string[]; Resource: unknown }> } }
    ).PolicyDocument.Statement;
    const invoke = statements.filter((s) => JSON.stringify(s.Action).includes('bedrock:'));
    expect(invoke).toHaveLength(1);
    const resources = JSON.stringify(invoke[0]!.Resource);
    expect(resources).toContain('foundation-model/anthropic.claude-sonnet-4-5-20250929-v1:0');
    expect(resources).not.toContain('claude-haiku');
  });

  it('passes configurable model ids and quotas to every function', () => {
    const fns = Object.values(t.findResources('AWS::Lambda::Function')).filter(
      (f) => (f.Properties as { Environment?: { Variables?: Record<string, unknown> } }).Environment?.Variables?.HAIKU_MODEL_ID,
    );
    expect(fns.length).toBe(8);
    for (const f of fns) {
      const env = (f.Properties as { Environment: { Variables: Record<string, unknown> } }).Environment.Variables;
      expect(env.HAIKU_MODEL_ID).toBe('us.anthropic.claude-haiku-4-5-20251001-v1:0');
      expect(env.SONNET_MODEL_ID).toBe('us.anthropic.claude-sonnet-4-5-20250929-v1:0');
      expect(env.EMBED_MODEL_ID).toBe('amazon.titan-embed-text-v2:0');
      expect(env.QUOTA_DIGEST_PER_DAY).toBe('60');
    }
  });

  it('never runs a failed conductor twice', () => {
    t.hasResourceProperties('AWS::Lambda::EventInvokeConfig', { MaximumRetryAttempts: 0 });
  });

  it('includes a Budgets alarm that mails the configured address', () => {
    t.hasResourceProperties('AWS::Budgets::Budget', {
      Budget: Match.objectLike({ BudgetType: 'COST', TimeUnit: 'MONTHLY', BudgetLimit: { Amount: 25, Unit: 'USD' } }),
      NotificationsWithSubscribers: Match.arrayWith([
        Match.objectLike({ Subscribers: [{ SubscriptionType: 'EMAIL', Address: 'me@vesper-test.dev' }] }),
      ]),
    });
  });

  describe('web hosting (spec 06 task 1)', () => {
    it('keeps the web bucket private and serves it only through an OAC-signed CloudFront origin', () => {
      const buckets = Object.values(t.findResources('AWS::S3::Bucket'));
      expect(buckets).toHaveLength(2); // media + web
      for (const b of buckets) {
        expect((b.Properties as { PublicAccessBlockConfiguration: unknown }).PublicAccessBlockConfiguration).toEqual({
          BlockPublicAcls: true,
          BlockPublicPolicy: true,
          IgnorePublicAcls: true,
          RestrictPublicBuckets: true,
        });
      }
      t.resourceCountIs('AWS::CloudFront::OriginAccessControl', 1);
      t.hasResourceProperties('AWS::CloudFront::OriginAccessControl', {
        OriginAccessControlConfig: Match.objectLike({ SigningBehavior: 'always', OriginAccessControlOriginType: 's3' }),
      });
      t.resourceCountIs('AWS::CloudFront::CloudFrontOriginAccessIdentity', 0);
    });

    it('serves index.html as the root and falls back to it (200) for 403 and 404', () => {
      t.hasResourceProperties('AWS::CloudFront::Distribution', {
        DistributionConfig: Match.objectLike({
          DefaultRootObject: 'index.html',
          CustomErrorResponses: [
            { ErrorCode: 403, ResponseCode: 200, ResponsePagePath: '/index.html', ErrorCachingMinTTL: 0 },
            { ErrorCode: 404, ResponseCode: 200, ResponsePagePath: '/index.html', ErrorCachingMinTTL: 0 },
          ],
          DefaultCacheBehavior: Match.objectLike({ ViewerProtocolPolicy: 'redirect-to-https', Compress: true }),
        }),
      });
    });

    it('sends COOP, COEP and a CSP that allows wasm and the API, with no unsafe-eval', () => {
      const [policy] = Object.values(t.findResources('AWS::CloudFront::ResponseHeadersPolicy'));
      const config = (policy!.Properties as { ResponseHeadersPolicyConfig: Record<string, unknown> })
        .ResponseHeadersPolicyConfig as {
        CustomHeadersConfig: { Items: Array<{ Header: string; Value: string; Override: boolean }> };
        SecurityHeadersConfig: { ContentSecurityPolicy: { ContentSecurityPolicy: unknown; Override: boolean } };
      };
      const custom = Object.fromEntries(config.CustomHeadersConfig.Items.map((h) => [h.Header, h]));
      expect(custom['Cross-Origin-Opener-Policy']).toMatchObject({ Value: 'same-origin', Override: true });
      expect(custom['Cross-Origin-Embedder-Policy']).toMatchObject({ Value: 'credentialless', Override: true });

      const csp = JSON.stringify(config.SecurityHeadersConfig.ContentSecurityPolicy.ContentSecurityPolicy);
      expect(config.SecurityHeadersConfig.ContentSecurityPolicy.Override).toBe(true);
      expect(csp).toContain(`script-src 'self' 'wasm-unsafe-eval'`);
      expect(csp).not.toContain(`'unsafe-eval'`);
      expect(csp).toContain('connect-src');
      // The API endpoint and the media bucket host are references, not literals.
      expect(csp).toContain('"Fn::GetAtt"');
      expect(csp).toMatch(/"Fn::GetAtt":\["HttpApi[A-F0-9]+","ApiEndpoint"\]/);
      expect(csp).toMatch(/"Fn::GetAtt":\["MediaBucket[A-F0-9]+","RegionalDomainName"\]/);
      expect(csp).toContain(`frame-ancestors 'none'`);
    });

    it('revalidates objects without a Cache-Control header and honors the ones that have it', () => {
      t.hasResourceProperties('AWS::CloudFront::CachePolicy', {
        CachePolicyConfig: Match.objectLike({ MinTTL: 0, DefaultTTL: 0, MaxTTL: 31536000 }),
      });
    });

    it('creates the GitHub OIDC provider and trusts only this repo on main and develop', () => {
      t.hasResourceProperties('AWS::IAM::OIDCProvider', {
        Url: 'https://token.actions.githubusercontent.com',
        ClientIdList: ['sts.amazonaws.com'],
      });
      const roles = Object.values(t.findResources('AWS::IAM::Role')).filter((r) =>
        JSON.stringify(r.Properties).includes('AssumeRoleWithWebIdentity'),
      );
      expect(roles).toHaveLength(2);
      const subs = roles
        .map((r) => JSON.stringify(r.Properties))
        .map((json) => /"token\.actions\.githubusercontent\.com:sub":"([^"]+)"/.exec(json)?.[1])
        .sort();
      expect(subs).toEqual([
        'repo:HeslerCuevas@176766870/vesper@1468120701:ref:refs/heads/develop',
        'repo:HeslerCuevas@176766870/vesper@1468120701:ref:refs/heads/main',
      ]);
      for (const r of roles) {
        const json = JSON.stringify(r.Properties);
        expect(json).toContain('"token.actions.githubusercontent.com:aud":"sts.amazonaws.com"');
        expect(json).not.toContain('*');
      }
    });

    it('limits the deploy roles to the web bucket and one distribution', () => {
      const statementsOf = (prefix: string) => {
        const policies = Object.entries(t.findResources('AWS::IAM::Policy')).filter(([id]) => id.startsWith(prefix));
        expect(policies).toHaveLength(1);
        return (
          policies[0]![1].Properties as {
            PolicyDocument: { Statement: Array<{ Action: string | string[]; Resource: unknown; Condition?: unknown }> };
          }
        ).PolicyDocument.Statement;
      };
      for (const prefix of ['WebDeployRole', 'WebStagingDeployRole']) {
        const statements = statementsOf(prefix);
        const actions = statements.flatMap((s) => (Array.isArray(s.Action) ? s.Action : [s.Action]));
        expect(actions.sort()).toEqual(
          ['cloudfront:CreateInvalidation', 's3:DeleteObject', 's3:ListBucket', 's3:PutObject'].sort(),
        );
      }
      const staging = JSON.stringify(statementsOf('WebStagingDeployRole'));
      expect(staging).toContain('/staging/*');
      expect(staging).not.toContain('"/*"');
      expect(JSON.stringify(statementsOf('WebDeployRole'))).toContain('"/*"');
    });

    it('imports an existing GitHub OIDC provider instead of creating a second one', () => {
      const arn = 'arn:aws:iam::123456789012:oidc-provider/token.actions.githubusercontent.com';
      const imported = synth({ ...baseEnv, VESPER_GITHUB_OIDC_PROVIDER_ARN: arn, VESPER_GITHUB_REPO: 'me/fork' });
      imported.resourceCountIs('AWS::IAM::OIDCProvider', 0);
      expect(JSON.stringify(imported.toJSON())).toContain('repo:me/fork:ref:refs/heads/main');
      expect(JSON.stringify(imported.toJSON())).toContain(arn);
    });

    it('exports the values for the GitHub repository variables', () => {
      const outputs = Object.keys(t.toJSON().Outputs as Record<string, unknown>);
      for (const name of ['ApiUrl', 'WebUrl', 'WebBucketName', 'DistributionId', 'DeployRoleArn', 'StagingDeployRoleArn']) {
        expect(outputs).toContain(name);
      }
    });
  });

  it('holds no static AWS keys', () => {
    expect(JSON.stringify(t.toJSON())).not.toMatch(/AKIA[0-9A-Z]{16}/);
    expect(Object.keys(t.findResources('AWS::IAM::AccessKey'))).toHaveLength(0);
    expect(Object.keys(t.findResources('AWS::IAM::User'))).toHaveLength(0);
  });
});
