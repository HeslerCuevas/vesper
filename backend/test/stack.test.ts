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

  it('holds no static AWS keys', () => {
    expect(JSON.stringify(t.toJSON())).not.toMatch(/AKIA[0-9A-Z]{16}/);
    expect(Object.keys(t.findResources('AWS::IAM::AccessKey'))).toHaveLength(0);
    expect(Object.keys(t.findResources('AWS::IAM::User'))).toHaveLength(0);
  });
});
