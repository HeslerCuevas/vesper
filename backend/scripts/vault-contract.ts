// Validates a vault snapshot against contracts/vault_snapshot.schema.json. Lives in backend/scripts
// because ajv is a backend dev dependency and the seed script in crew/ cannot resolve it itself.
import { readFileSync } from 'node:fs';
import { join } from 'node:path';
import Ajv from 'ajv';
import addFormats from 'ajv-formats';

type Json = Record<string, unknown>;

const SCHEMAS = ['common', 'action_item', 'memory_card', 'memory_thread', 'notification_event', 'person_dossier', 'vault_snapshot'];

/** Returns up to ten readable violations, or an empty list when the snapshot conforms. */
export function validateVaultSnapshot(snapshot: unknown, contractsDir: string): string[] {
  const read = (name: string): Json => JSON.parse(readFileSync(join(contractsDir, `${name}.schema.json`), 'utf8')) as Json;
  const ajv = new Ajv({ strict: true, strictTypes: false, strictRequired: false, allErrors: true });
  addFormats(ajv);
  for (const name of SCHEMAS) ajv.addSchema(read(name));
  const validate = ajv.getSchema(read('vault_snapshot').$id as string);
  if (!validate) throw new Error('vault_snapshot schema not found');
  validate(snapshot);
  return (validate.errors ?? []).slice(0, 10).map((e) => `${e.instancePath}: ${e.message}`);
}