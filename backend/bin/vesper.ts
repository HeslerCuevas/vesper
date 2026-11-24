#!/usr/bin/env node
import * as fs from 'node:fs';
import * as path from 'node:path';
import { App } from 'aws-cdk-lib';
import { loadDeployConfig } from '../lib/deploy-config';
import { VesperStack } from '../lib/vesper-stack';

// Load `.env` from the repo root, then from backend/. Variables already set in the shell win.
for (const dir of [path.join(__dirname, '..', '..'), path.join(__dirname, '..')]) {
  const file = path.join(dir, '.env');
  if (fs.existsSync(file)) process.loadEnvFile(file);
}

const config = loadDeployConfig();
const app = new App();
new VesperStack(app, 'VesperStack', {
  config,
  env: { account: process.env.CDK_DEFAULT_ACCOUNT, region: config.region },
  description: 'Vesper backend: capture digestion API, Seance Conductor and cost guardrails (spec 02).',
});
