// Contract tests (spec 02 task 4.1): the JSON Schemas in contracts/ and crew/schemas/ are the
// source of truth. Every fixture must be judged identically by Ajv (the schema itself) and by
// the zod mirror used at runtime. The Dart side runs the same fixtures in
// packages/vesper_core/test/contract.
import { readdirSync, readFileSync } from 'node:fs';
import { join, resolve } from 'node:path';
import Ajv from 'ajv';
import addFormats from 'ajv-formats';
import { describe, expect, it } from 'vitest';
import type { ZodType } from 'zod';
import {
  AGENT_NAMES,
  DIGEST_STEPS,
  ENTITY_TYPES,
  MODALITIES,
  VIBES,
  WEATHER_CONDITIONS,
  agentOutputSchemas,
  apiError,
  contextRequest,
  contextResponse,
  digestAccepted,
  digestRequest,
  digestResult,
  embedRequest,
  embedResponse,
  compileRequest,
  compileResponse,
  microStepsRequest,
  microStepsResponse,
  synthesizeRequest,
  synthesizeResponse,
  uploadRequest,
  uploadResponse,
} from '../../src/contracts';

const repoRoot = resolve(__dirname, '..', '..', '..');
const contractsDir = join(repoRoot, 'contracts');
const crewSchemasDir = join(repoRoot, 'crew', 'schemas');

type Json = Record<string, unknown>;
const readJson = (path: string): Json => JSON.parse(readFileSync(path, 'utf8')) as Json;
const listJson = (dir: string, suffix: string) =>
  readdirSync(dir)
    .filter((f) => f.endsWith(suffix))
    .sort();

/** Contracts that have a runtime zod mirror, by schema file prefix. */
const zodMirrors: Record<string, ZodType> = {
  digest_request: digestRequest,
  digest_result: digestResult,
  upload_request: uploadRequest,
  upload_response: uploadResponse,
  embed_request: embedRequest,
  embed_response: embedResponse,
  synthesize_request: synthesizeRequest,
  synthesize_response: synthesizeResponse,
  compile_request: compileRequest,
  compile_response: compileResponse,
  microsteps_request: microStepsRequest,
  microsteps_response: microStepsResponse,
  context_request: contextRequest,
  context_response: contextResponse,
  digest_accepted: digestAccepted,
  api_error: apiError,
};

function buildAjv(): Ajv {
  const ajv = new Ajv({ strict: true, strictTypes: false, strictRequired: false, allErrors: true });
  addFormats(ajv);
  for (const f of listJson(contractsDir, '.schema.json')) ajv.addSchema(readJson(join(contractsDir, f)));
  for (const f of listJson(crewSchemasDir, '.output.schema.json')) ajv.addSchema(readJson(join(crewSchemasDir, f)));
  return ajv;
}

const ajv = buildAjv();
const idBase = 'https://schemas.vesper.invalid/v1/';

function validateWith(schemaId: string, doc: unknown): boolean {
  const validate = ajv.getSchema(schemaId);
  if (!validate) throw new Error(`schema not loaded: ${schemaId}`);
  return validate(doc) as boolean;
}

describe('contracts/ schemas', () => {
  it('are Draft-07, use definitions (never $defs) and compile', () => {
    for (const f of listJson(contractsDir, '.schema.json')) {
      const raw = readFileSync(join(contractsDir, f), 'utf8');
      const schema = JSON.parse(raw) as Json;
      expect(schema.$schema, f).toBe('http://json-schema.org/draft-07/schema#');
      expect(raw, f).not.toContain('$defs');
      expect(() => ajv.getSchema(`${idBase}${f}`), f).not.toThrow();
      expect(ajv.getSchema(`${idBase}${f}`), f).toBeDefined();
    }
  });

  it('every wire schema has a zod mirror (model-only contracts are exempt)', () => {
    for (const name of Object.keys(zodMirrors)) {
      expect(listJson(contractsDir, '.schema.json')).toContain(`${name}.schema.json`);
    }
  });

  const validDir = join(contractsDir, 'fixtures', 'valid');
  const invalidDir = join(contractsDir, 'fixtures', 'invalid');

  for (const f of listJson(validDir, '.json')) {
    const contract = f.split('.')[0]!;
    it(`valid ${f}`, () => {
      const doc = readJson(join(validDir, f));
      expect(validateWith(`${idBase}${contract}.schema.json`, doc), 'ajv').toBe(true);
      const mirror = zodMirrors[contract];
      if (mirror) expect(mirror.safeParse(doc).success, 'zod').toBe(true);
    });
  }

  for (const f of listJson(invalidDir, '.json')) {
    const contract = f.split('.')[0]!;
    it(`invalid ${f}`, () => {
      const doc = readJson(join(invalidDir, f));
      expect(validateWith(`${idBase}${contract}.schema.json`, doc), 'ajv').toBe(false);
      const mirror = zodMirrors[contract];
      if (mirror) expect(mirror.safeParse(doc).success, 'zod').toBe(false);
    });
  }
});

describe('crew/schemas agent outputs', () => {
  it('has one self-contained Draft-07 schema per agent', () => {
    for (const agent of AGENT_NAMES) {
      const file = join(crewSchemasDir, `${agent}.output.schema.json`);
      const raw = readFileSync(file, 'utf8');
      const schema = JSON.parse(raw) as Json;
      expect(schema.$schema).toBe('http://json-schema.org/draft-07/schema#');
      expect(schema.type).toBe('object');
      // Bedrock tool schemas cannot resolve references across files.
      expect(raw).not.toContain('"$ref"');
      expect(raw).not.toContain('$defs');
    }
  });

  const validDir = join(crewSchemasDir, 'fixtures', 'valid');
  const invalidDir = join(crewSchemasDir, 'fixtures', 'invalid');

  it('has at least one valid and one invalid fixture per agent', () => {
    for (const agent of AGENT_NAMES) {
      expect(listJson(validDir, '.json').some((f) => f.startsWith(`${agent}.`)), `valid ${agent}`).toBe(true);
      expect(listJson(invalidDir, '.json').some((f) => f.startsWith(`${agent}.`)), `invalid ${agent}`).toBe(true);
    }
  });

  for (const f of listJson(validDir, '.json')) {
    const agent = f.split('.')[0] as (typeof AGENT_NAMES)[number];
    it(`valid ${f}`, () => {
      const doc = readJson(join(validDir, f));
      expect(validateWith(`${idBase}crew/${agent}.output.schema.json`, doc), 'ajv').toBe(true);
      expect(agentOutputSchemas[agent].safeParse(doc).success, 'zod').toBe(true);
    });
  }

  for (const f of listJson(invalidDir, '.json')) {
    const agent = f.split('.')[0] as (typeof AGENT_NAMES)[number];
    it(`invalid ${f}`, () => {
      const doc = readJson(join(invalidDir, f));
      expect(validateWith(`${idBase}crew/${agent}.output.schema.json`, doc), 'ajv').toBe(false);
      expect(agentOutputSchemas[agent].safeParse(doc).success, 'zod').toBe(false);
    });
  }
});

describe('shared enums do not drift', () => {
  const common = readJson(join(contractsDir, 'common.schema.json')).definitions as Record<string, Json>;
  const enumOf = (name: string) => (common[name] as { enum: string[] }).enum;

  it('zod constants equal common.schema.json', () => {
    expect([...VIBES]).toEqual(enumOf('vibe'));
    expect([...DIGEST_STEPS]).toEqual(enumOf('digestStep'));
    expect([...MODALITIES]).toEqual(enumOf('modality'));
    expect([...WEATHER_CONDITIONS]).toEqual(enumOf('weatherCondition'));
    const entity = common.entity as { properties: { type: { enum: string[] } } };
    expect([...ENTITY_TYPES]).toEqual(entity.properties.type.enum);
  });

  it('the Archivist schema inlines the same vibe and entity vocabularies', () => {
    const archivist = readJson(join(crewSchemasDir, 'archivist.output.schema.json')) as {
      properties: {
        moodProfile: { properties: { primaryVibe: { enum: string[] }; tags: { items: { enum: string[] } } } };
        entities: { items: { properties: { type: { enum: string[] } } } };
      };
    };
    expect(archivist.properties.moodProfile.properties.primaryVibe.enum).toEqual(enumOf('vibe'));
    expect(archivist.properties.moodProfile.properties.tags.items.enum).toEqual(enumOf('vibe'));
    expect(archivist.properties.entities.items.properties.type.enum).toEqual([...ENTITY_TYPES]);
  });
});
