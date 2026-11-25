// Loads the golden fixtures (crew/evals/fixtures/<agent>.json). Shared by the live runner and by
// the offline fixture test, so a malformed fixture fails in CI without calling Bedrock.
import { readFileSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';
import { AGENT_NAMES, type AgentName } from '../../backend/src/contracts/agents';

export const EVALS_DIR = dirname(fileURLToPath(import.meta.url));
export const FIXTURES_DIR = join(EVALS_DIR, 'fixtures');

/** Requirement 11.1: every agent runs against at least this many golden fixtures. */
export const MIN_FIXTURES_PER_AGENT = 6;

export interface FixtureMeta {
  capturedAt: string;
  timezone?: string;
  utcOffsetMinutes: number;
  modalities: string[];
  brainDump?: boolean;
  durationSec?: number;
}

export interface Fixture {
  id: string;
  description: string;
  meta: FixtureMeta;
  // The agent-specific input and expectations are validated by the runner, which knows the agent.
  input: Record<string, unknown>;
  expect: Record<string, unknown>;
}

export function loadFixtures(agent: AgentName): Fixture[] {
  return JSON.parse(readFileSync(join(FIXTURES_DIR, `${agent}.json`), 'utf8')) as Fixture[];
}

export function loadAllFixtures(): Record<AgentName, Fixture[]> {
  return Object.fromEntries(AGENT_NAMES.map((a) => [a, loadFixtures(a)])) as Record<AgentName, Fixture[]>;
}
