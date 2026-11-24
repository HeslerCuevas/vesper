// Bundles the Conductor exactly like the CDK does (esbuild, Node 22, CJS) and checks the two
// deploy constraints that only show up in AWS: crew prompts and schemas are INSIDE the bundle
// (no ENOENT from /var/task), and nothing native is pulled in (deploys from Windows without Docker).
import { join, resolve } from 'node:path';
import { buildSync } from 'esbuild';
import { describe, expect, it } from 'vitest';
import { AGENT_NAMES } from '../src/contracts/agents';

const backend = resolve(__dirname, '..');

describe('conductor bundle', () => {
  const result = buildSync({
    entryPoints: [join(backend, 'src', 'handlers', 'conductor.ts')],
    bundle: true,
    platform: 'node',
    target: 'node22',
    format: 'cjs',
    write: false,
    metafile: true,
    logLevel: 'silent',
  });
  const code = result.outputFiles[0]!.text;
  const inputs = Object.keys(result.metafile.inputs);

  it('contains every prompt and tool name, so no file is read at runtime', () => {
    for (const agent of AGENT_NAMES) {
      expect(code, agent).toContain(`emit_${agent}`);
      expect(code, agent).toContain('Return ONLY by calling the tool');
    }
    expect(code).toContain('Oracle of the Seance Crew');
    expect(code).not.toMatch(/readFileSync\([^)]*crew/);
  });

  it('uses the pure-JS image decoders and no native module', () => {
    expect(inputs.some((i) => i.includes('node_modules/pngjs'))).toBe(true);
    expect(inputs.some((i) => i.includes('node_modules/jpeg-js'))).toBe(true);
    expect(inputs.some((i) => /node_modules\/(sharp|canvas|@napi-rs)/.test(i))).toBe(false);
    expect(inputs.some((i) => i.endsWith('.node'))).toBe(false);
  });

  it('every handler bundles without unresolved imports', () => {
    for (const name of ['uploads', 'digest-start', 'digest-status', 'embed', 'context', 'conductor']) {
      expect(() =>
        buildSync({
          entryPoints: [join(backend, 'src', 'handlers', `${name}.ts`)],
          bundle: true,
          platform: 'node',
          target: 'node22',
          format: 'cjs',
          write: false,
          logLevel: 'silent',
        }),
      ).not.toThrow();
    }
  });
});
