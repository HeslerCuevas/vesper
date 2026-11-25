// `npm run eval` (spec 02 task 9.1, Requirement 11): runs every Seance Crew agent against its golden
// fixtures on the live Bedrock models, scores schema validity and key fields, and writes
// crew/evals/report.md and report.json. A schema validity below 100% fails the run.
//
//   npm run eval                       all agents, region from the AWS profile (us-east-1)
//   npm run eval -- --agent=oracle     one agent
//   npm run eval -- --dry              validate the fixtures only, no Bedrock calls
//
// The agents run exactly as in production: same prompts, same forced tool call, same single repair
// retry, and the same server-side sanitizers on their answers.
import { readFileSync, writeFileSync } from 'node:fs';
import { join } from 'node:path';
import { sanitizeChronomancer, sanitizeOracle, sanitizeTable } from '../../backend/src/conductor/conductor';
import { AGENT_NAMES, type AgentName } from '../../backend/src/contracts/agents';
import {
  AGENT_SETTINGS,
  archivistContent,
  chronomancerContent,
  createAgentRunner,
  mediumContent,
  modelFor,
  oracleContent,
  oracleNeighborText,
  oracleNewCardText,
  seerContent,
  type AgentRunner,
  type CaptureMeta,
  type OracleNeighbor,
} from '../../backend/src/crew/agents';
import { AgentError } from '../../backend/src/crew/bedrock';
import { bedrock } from '../../backend/src/lib/aws';
import { loadConfig } from '../../backend/src/lib/config';
import { prepareImageForModel } from '../../backend/src/lib/image';
import { EVALS_DIR, FIXTURES_DIR, MIN_FIXTURES_PER_AGENT, loadFixtures, type Fixture } from './fixtures';
import {
  scoreArchivist,
  scoreChronomancer,
  scoreMedium,
  scoreOracle,
  scoreSeer,
  type ArchivistExpect,
  type Check,
  type ChronomancerExpect,
  type MediumExpect,
  type OracleExpect,
  type SeerExpect,
} from './score';

interface FixtureResult {
  id: string;
  description: string;
  schemaValid: boolean;
  repaired: boolean;
  error?: string;
  checks: Check[];
  inputTokens: number;
  outputTokens: number;
  ms: number;
}

interface AgentResult {
  agent: AgentName;
  model: string;
  fixtures: FixtureResult[];
}

const metaOf = (f: Fixture): CaptureMeta => f.meta as CaptureMeta;

/** Runs one fixture through its agent and scores the answer. Never throws. */
async function runFixture(agent: AgentName, f: Fixture, run: AgentRunner): Promise<FixtureResult> {
  const started = Date.now();
  const base = { id: f.id, description: f.description };
  try {
    let checks: Check[];
    let repaired: boolean;
    let usage: { inputTokens: number; outputTokens: number };
    const input = f.input as Record<string, any>;
    switch (agent) {
      case 'archivist': {
        const r = await run('archivist', archivistContent({ meta: metaOf(f), links: [], ...input }));
        ({ repaired, usage } = r);
        checks = scoreArchivist(r.output, f.expect as ArchivistExpect);
        break;
      }
      case 'seer': {
        const images = (input.images as string[]).map((p) => {
          const prepared = prepareImageForModel(new Uint8Array(readFileSync(join(FIXTURES_DIR, p))));
          return prepared;
        });
        const prepared = await Promise.all(images);
        const r = await run(
          'seer',
          seerContent({ meta: metaOf(f), ...(input.caption ? { caption: input.caption as string } : {}), images: prepared.map((p) => ({ format: p.format, bytes: p.bytes })) }),
        );
        ({ repaired, usage } = r);
        checks = scoreSeer(r.output, f.expect as SeerExpect);
        break;
      }
      case 'medium': {
        const r = await run('medium', mediumContent({ meta: metaOf(f), transcriptLines: input.transcriptLines as string }));
        ({ repaired, usage } = r);
        const table = sanitizeTable(r.output.structuredTable);
        const shipped = { ...r.output, ...(table ? { structuredTable: table } : { structuredTable: undefined }) };
        checks = scoreMedium(shipped, f.expect as MediumExpect, f.meta.durationSec ?? 0, f.meta.brainDump === true);
        break;
      }
      case 'chronomancer': {
        const r = await run('chronomancer', chronomancerContent({ meta: metaOf(f), ...input }));
        ({ repaired, usage } = r);
        const captureText = [input.text, input.transcript].filter(Boolean).join('\n');
        checks = scoreChronomancer({ ...r.output, ...sanitizeChronomancer(r.output, f.meta.capturedAt, captureText) }, f.expect as ChronomancerExpect);
        break;
      }
      case 'oracle': {
        const neighbors = input.neighbors as OracleNeighbor[];
        const r = await run('oracle', oracleContent({ meta: metaOf(f), ...input, neighbors }));
        ({ repaired, usage } = r);
        const newCard = { headline: input.headline, summary: input.summary, text: input.text };
        const shipped = sanitizeOracle(
          r.output,
          oracleNewCardText(newCard),
          neighbors.map((n) => ({ id: n.id, text: oracleNeighborText(n) })),
          'eval_self',
        );
        checks = scoreOracle(shipped, f.expect as OracleExpect);
        break;
      }
    }
    return { ...base, schemaValid: true, repaired, checks, inputTokens: usage.inputTokens, outputTokens: usage.outputTokens, ms: Date.now() - started };
  } catch (err) {
    const message = err instanceof AgentError ? `${err.kind}: ${err.message}` : err instanceof Error ? `${err.name}: ${err.message}` : String(err);
    // A throttled or unreachable model says nothing about prompt quality, so it is reported apart.
    return { ...base, schemaValid: false, repaired: false, error: message, checks: [], inputTokens: 0, outputTokens: 0, ms: Date.now() - started };
  }
}

async function pool<T, R>(items: T[], size: number, fn: (item: T) => Promise<R>): Promise<R[]> {
  const out: R[] = new Array(items.length);
  let next = 0;
  await Promise.all(
    Array.from({ length: Math.min(size, items.length) }, async () => {
      while (next < items.length) {
        const i = next++;
        out[i] = await fn(items[i]!);
      }
    }),
  );
  return out;
}

const pct = (n: number, d: number) => (d === 0 ? 100 : Math.round((n / d) * 1000) / 10);

function summarize(r: AgentResult) {
  const valid = r.fixtures.filter((f) => f.schemaValid).length;
  const checks = r.fixtures.flatMap((f) => f.checks);
  const passed = checks.filter((c) => c.ok).length;
  return {
    fixtures: r.fixtures.length,
    schemaValidity: pct(valid, r.fixtures.length),
    repaired: r.fixtures.filter((f) => f.repaired).length,
    keyFieldAccuracy: pct(passed, checks.length),
    checks: checks.length,
    passed,
    inputTokens: r.fixtures.reduce((s, f) => s + f.inputTokens, 0),
    outputTokens: r.fixtures.reduce((s, f) => s + f.outputTokens, 0),
  };
}

function renderReport(results: AgentResult[], stamp: string): string {
  const lines: string[] = [
    '# Seance Crew eval report',
    '',
    `Generated ${stamp} against live Bedrock models (regenerate with \`npm run eval\` in \`backend/\`). Requirement 11.2: a schema validity below 100% fails the run.`,
    '',
    '| Agent | Model | Fixtures | Schema validity | Repaired | Key-field accuracy | Tokens in / out |',
    '| --- | --- | ---: | ---: | ---: | ---: | ---: |',
  ];
  for (const r of results) {
    const s = summarize(r);
    lines.push(`| ${r.agent} | \`${r.model}\` | ${s.fixtures} | ${s.schemaValidity}% | ${s.repaired} | ${s.keyFieldAccuracy}% (${s.passed}/${s.checks}) | ${s.inputTokens} / ${s.outputTokens} |`);
  }
  for (const r of results) {
    lines.push('', `## ${r.agent}`, '');
    for (const f of r.fixtures) {
      const failed = f.checks.filter((c) => !c.ok);
      const mark = !f.schemaValid ? 'INVALID' : failed.length === 0 ? 'pass' : `${f.checks.length - failed.length}/${f.checks.length}`;
      lines.push(`- \`${f.id}\` (${mark}${f.repaired ? ', repaired once' : ''}, ${f.ms} ms): ${f.description}`);
      if (f.error) lines.push(`  - error: ${f.error}`);
      for (const c of failed) lines.push(`  - missed: ${c.name}${c.detail ? ` (${c.detail})` : ''}`);
    }
  }
  return `${lines.join('\n')}\n`;
}

async function main() {
  const args = process.argv.slice(2);
  const only = args.find((a) => a.startsWith('--agent='))?.slice('--agent='.length);
  const dry = args.includes('--dry');
  const agents = AGENT_NAMES.filter((a) => !only || a === only);
  if (agents.length === 0) throw new Error(`Unknown agent "${only}"`);

  for (const a of agents) {
    const n = loadFixtures(a).length;
    if (n < MIN_FIXTURES_PER_AGENT) throw new Error(`${a} has ${n} fixtures, need at least ${MIN_FIXTURES_PER_AGENT}`);
  }
  if (dry) {
    console.log(`Fixtures ok: ${agents.map((a) => `${a}=${loadFixtures(a).length}`).join(' ')}`);
    return;
  }

  const config = loadConfig();
  const run = createAgentRunner({ client: bedrock(), config });
  const results: AgentResult[] = [];
  for (const agent of agents) {
    const fixtures = loadFixtures(agent);
    console.log(`${agent}: ${fixtures.length} fixtures on ${modelFor(agent, config)} (max ${AGENT_SETTINGS[agent].maxTokens} tokens)`);
    const done = await pool(fixtures, 3, async (f) => {
      // An upstream hiccup says nothing about the prompt: try again (twice) before counting it.
      let r = await runFixture(agent, f, run);
      for (let retry = 0; retry < 2 && r.error?.startsWith('upstream') ; retry++) r = await runFixture(agent, f, run);
      console.log(`  ${r.schemaValid ? (r.checks.every((c) => c.ok) ? 'ok  ' : 'part') : 'FAIL'} ${f.id}${r.error ? `  ${r.error}` : ''}`);
      return r;
    });
    results.push({ agent, model: modelFor(agent, config), fixtures: done });
  }

  // A partial run (--agent) never overwrites the committed full report.
  if (!only) {
    const stamp = new Date().toISOString().slice(0, 10);
    writeFileSync(join(EVALS_DIR, 'report.md'), renderReport(results, stamp));
    writeFileSync(
      join(EVALS_DIR, 'report.json'),
      `${JSON.stringify({ generated: stamp, agents: results.map((r) => ({ agent: r.agent, model: r.model, ...summarize(r), results: r.fixtures })) }, null, 2)}\n`,
    );
    console.log('Wrote crew/evals/report.md and report.json');
  }
  for (const r of results) {
    const s = summarize(r);
    console.log(`${r.agent.padEnd(13)} schema ${s.schemaValidity}%  key fields ${s.keyFieldAccuracy}% (${s.passed}/${s.checks})`);
  }
  if (results.some((r) => summarize(r).schemaValidity < 100)) {
    console.error('Schema validity is below 100%: failing the run (Requirement 11.2).');
    process.exitCode = 1;
  }
}

main().catch((err) => {
  console.error(err);
  process.exitCode = 1;
});
