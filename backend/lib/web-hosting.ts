import { Duration, RemovalPolicy } from 'aws-cdk-lib';
import * as cloudfront from 'aws-cdk-lib/aws-cloudfront';
import * as origins from 'aws-cdk-lib/aws-cloudfront-origins';
import * as iam from 'aws-cdk-lib/aws-iam';
import * as s3 from 'aws-cdk-lib/aws-s3';
import { Construct } from 'constructs';

export const GITHUB_OIDC_URL = 'https://token.actions.githubusercontent.com';
const GITHUB_OIDC_HOST = 'token.actions.githubusercontent.com';

/** Key prefix in the web bucket that the staging dry run may write to. */
export const STAGING_PREFIX = 'staging';

export interface WebHostingProps {
  /** API origin (scheme + host, no path) that the app may call: the CSP `connect-src` entry. */
  apiOrigin: string;
  /** Regional S3 host of the media bucket (presigned PUT/GET): `bucket.s3.region.amazonaws.com`. */
  mediaHost: string;
  /** `owner/name` of the GitHub repository allowed to assume the deploy roles. */
  githubRepo: string;
  /** Existing account-wide GitHub OIDC provider; created here when omitted. */
  githubOidcProviderArn?: string;
}

/**
 * Builds the Content-Security-Policy for the Flutter WASM app. `wasm-unsafe-eval` lets the
 * browser compile `main.dart.wasm` and nothing else; there is no `unsafe-eval` and no inline
 * script. `style-src` keeps `unsafe-inline` because Flutter writes inline styles on its host
 * elements.
 */
export function contentSecurityPolicy(apiOrigin: string, mediaHost: string): string {
  const media = `https://${mediaHost}`;
  return [
    `default-src 'self'`,
    `script-src 'self' 'wasm-unsafe-eval'`,
    `style-src 'self' 'unsafe-inline'`,
    `img-src 'self' data: blob: ${media}`,
    `media-src 'self' blob: data: ${media}`,
    `font-src 'self' data:`,
    `connect-src 'self' blob: data: ${apiOrigin} ${media}`,
    `worker-src 'self' blob:`,
    `manifest-src 'self'`,
    `object-src 'none'`,
    `base-uri 'self'`,
    `form-action 'self'`,
    `frame-ancestors 'none'`,
  ].join('; ');
}

/**
 * The public web app: a private S3 bucket behind CloudFront (Origin Access Control), plus
 * the GitHub Actions OIDC deploy roles. No static AWS keys exist anywhere.
 */
export class WebHosting extends Construct {
  readonly bucket: s3.Bucket;
  readonly distribution: cloudfront.Distribution;
  readonly deployRole: iam.Role;
  readonly stagingDeployRole: iam.Role;

  constructor(scope: Construct, id: string, props: WebHostingProps) {
    super(scope, id);

    this.bucket = new s3.Bucket(this, 'WebBucket', {
      blockPublicAccess: s3.BlockPublicAccess.BLOCK_ALL,
      encryption: s3.BucketEncryption.S3_MANAGED,
      enforceSSL: true,
      // The build is reproducible from `main`, so a `cdk destroy` may remove it.
      removalPolicy: RemovalPolicy.DESTROY,
      autoDeleteObjects: true,
    });

    const headers = new cloudfront.ResponseHeadersPolicy(this, 'WebHeaders', {
      comment: 'Vesper web: CSP for Flutter WASM, cross-origin isolation for OPFS and SharedArrayBuffer',
      securityHeadersBehavior: {
        contentSecurityPolicy: {
          contentSecurityPolicy: contentSecurityPolicy(props.apiOrigin, props.mediaHost),
          override: true,
        },
        contentTypeOptions: { override: true },
        frameOptions: { frameOption: cloudfront.HeadersFrameOption.DENY, override: true },
        referrerPolicy: {
          referrerPolicy: cloudfront.HeadersReferrerPolicy.STRICT_ORIGIN_WHEN_CROSS_ORIGIN,
          override: true,
        },
        strictTransportSecurity: {
          accessControlMaxAge: Duration.days(365),
          includeSubdomains: true,
          override: true,
        },
      },
      customHeadersBehavior: {
        customHeaders: [
          { header: 'Cross-Origin-Opener-Policy', value: 'same-origin', override: true },
          // credentialless keeps cross-origin isolation without requiring CORP on every
          // cross-origin subresource (the presigned S3 media URLs).
          { header: 'Cross-Origin-Embedder-Policy', value: 'credentialless', override: true },
        ],
      },
    });

    // Objects carry their own Cache-Control (set by the deploy workflow): hashed files are
    // immutable for a year, entry points are `no-cache`. An object without the header is
    // revalidated, never served stale.
    const cachePolicy = new cloudfront.CachePolicy(this, 'WebCache', {
      comment: 'Honor the origin Cache-Control; revalidate when it is absent',
      minTtl: Duration.seconds(0),
      defaultTtl: Duration.seconds(0),
      maxTtl: Duration.days(365),
      enableAcceptEncodingGzip: true,
      enableAcceptEncodingBrotli: true,
    });

    this.distribution = new cloudfront.Distribution(this, 'WebDistribution', {
      comment: 'Vesper web app',
      defaultRootObject: 'index.html',
      httpVersion: cloudfront.HttpVersion.HTTP2_AND_3,
      priceClass: cloudfront.PriceClass.PRICE_CLASS_100,
      defaultBehavior: {
        origin: origins.S3BucketOrigin.withOriginAccessControl(this.bucket),
        viewerProtocolPolicy: cloudfront.ViewerProtocolPolicy.REDIRECT_TO_HTTPS,
        allowedMethods: cloudfront.AllowedMethods.ALLOW_GET_HEAD,
        cachePolicy,
        responseHeadersPolicy: headers,
        compress: true,
      },
      // A private bucket answers 403 for a missing key. Both codes fall back to the SPA shell,
      // so a deep link such as /astral reaches the router.
      errorResponses: [403, 404].map((httpStatus) => ({
        httpStatus,
        responseHttpStatus: 200,
        responsePagePath: '/index.html',
        ttl: Duration.seconds(0),
      })),
    });

    // --- GitHub Actions OIDC (no stored AWS keys) --------------------------------------------
    const providerArn =
      props.githubOidcProviderArn ??
      new iam.OidcProviderNative(this, 'GithubOidcProvider', {
        url: GITHUB_OIDC_URL,
        clientIds: ['sts.amazonaws.com'],
      }).oidcProviderArn;

    const trustFor = (ref: string): iam.IPrincipal =>
      new iam.FederatedPrincipal(
        providerArn,
        {
          StringEquals: {
            [`${GITHUB_OIDC_HOST}:aud`]: 'sts.amazonaws.com',
            [`${GITHUB_OIDC_HOST}:sub`]: `repo:${props.githubRepo}:ref:refs/heads/${ref}`,
          },
        },
        'sts:AssumeRoleWithWebIdentity',
      );

    const invalidate = new iam.PolicyStatement({
      actions: ['cloudfront:CreateInvalidation'],
      resources: [this.distribution.distributionArn],
    });

    // `main`: publishes the whole site.
    this.deployRole = new iam.Role(this, 'DeployRole', {
      description: `GitHub Actions (${props.githubRepo}, main): publish the Vesper web build`,
      assumedBy: trustFor('main'),
      maxSessionDuration: Duration.hours(1),
    });
    this.deployRole.addToPolicy(
      new iam.PolicyStatement({
        actions: ['s3:PutObject', 's3:DeleteObject'],
        resources: [this.bucket.arnForObjects('*')],
      }),
    );
    this.deployRole.addToPolicy(
      new iam.PolicyStatement({ actions: ['s3:ListBucket'], resources: [this.bucket.bucketArn] }),
    );
    this.deployRole.addToPolicy(invalidate);

    // `develop`: the staging dry run may touch only the `staging/` prefix.
    this.stagingDeployRole = new iam.Role(this, 'StagingDeployRole', {
      description: `GitHub Actions (${props.githubRepo}, develop): staging dry run under ${STAGING_PREFIX}/`,
      assumedBy: trustFor('develop'),
      maxSessionDuration: Duration.hours(1),
    });
    this.stagingDeployRole.addToPolicy(
      new iam.PolicyStatement({
        actions: ['s3:PutObject', 's3:DeleteObject'],
        resources: [this.bucket.arnForObjects(`${STAGING_PREFIX}/*`)],
      }),
    );
    this.stagingDeployRole.addToPolicy(
      new iam.PolicyStatement({
        actions: ['s3:ListBucket'],
        resources: [this.bucket.bucketArn],
        conditions: { StringLike: { 's3:prefix': [`${STAGING_PREFIX}/*`, `${STAGING_PREFIX}/`] } },
      }),
    );
    this.stagingDeployRole.addToPolicy(invalidate);
  }
}
