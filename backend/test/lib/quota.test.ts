import fc from 'fast-check';
import { describe, expect, it } from 'vitest';
import { ApiException, guard, json, type Handler } from '../../src/lib/http';
import {
  createSaltProvider,
  dayKey,
  enforceQuota,
  hashIp,
  quotaKey,
  secondsUntilNextUtcMidnight,
  withQuota,
} from '../../src/lib/quota';
import { makeEvent, makeQuota, bodyOf } from '../support/fakes';

describe('hashIp', () => {
  it('never contains the IP, is stable and depends on the salt', () => {
    expect(hashIp('203.0.113.7', 's1')).toBe(hashIp('203.0.113.7', 's1'));
    expect(hashIp('203.0.113.7', 's1')).not.toBe(hashIp('203.0.113.7', 's2'));
    expect(hashIp('203.0.113.7', 's1')).not.toContain('203');
    expect(hashIp('203.0.113.7', 's1')).toMatch(/^[0-9a-f]{32}$/);
  });

  it('distinct IPs hash to distinct keys', () => {
    fc.assert(
      fc.property(fc.ipV4(), fc.ipV4(), (a, b) => {
        fc.pre(a !== b);
        expect(hashIp(a, 'salt')).not.toBe(hashIp(b, 'salt'));
      }),
    );
  });
});

describe('day keys', () => {
  it('uses the UTC date', () => {
    expect(dayKey(new Date('2026-11-24T23:59:59-04:00'))).toBe('20261125');
    expect(quotaKey('abc', new Date('2026-01-02T00:00:00Z'))).toBe('quota#abc#20260102');
  });

  it('counts down to the next UTC midnight', () => {
    expect(secondsUntilNextUtcMidnight(new Date('2026-11-24T23:00:00Z'))).toBe(3600);
    expect(secondsUntilNextUtcMidnight(new Date('2026-11-24T00:00:00Z'))).toBe(86400);
  });
});

describe('enforceQuota', () => {
  const now = () => new Date('2026-11-24T12:00:00Z');

  it('allows up to the limit and then throws 429 quota_exhausted', async () => {
    const { deps } = makeQuota({ digest: 3 }, now);
    const event = makeEvent();
    for (let i = 0; i < 3; i++) await enforceQuota(deps, event, 'digest');
    await expect(enforceQuota(deps, event, 'digest')).rejects.toMatchObject({
      status: 429,
      body: { code: 'quota_exhausted', retryAfterSec: 43200 },
    });
  });

  it('counts each kind separately and each IP separately', async () => {
    const { deps } = makeQuota({ digest: 1, embed: 1 }, now);
    await enforceQuota(deps, makeEvent({ ip: '198.51.100.1' }), 'digest');
    await enforceQuota(deps, makeEvent({ ip: '198.51.100.1' }), 'embed');
    await enforceQuota(deps, makeEvent({ ip: '198.51.100.2' }), 'digest');
    await expect(enforceQuota(deps, makeEvent({ ip: '198.51.100.1' }), 'digest')).rejects.toBeInstanceOf(ApiException);
  });

  it('resets on the next UTC day', async () => {
    let t = new Date('2026-11-24T23:59:00Z');
    const { deps } = makeQuota({ digest: 1 }, () => t);
    await enforceQuota(deps, makeEvent(), 'digest');
    await expect(enforceQuota(deps, makeEvent(), 'digest')).rejects.toBeInstanceOf(ApiException);
    t = new Date('2026-11-25T00:00:01Z');
    await expect(enforceQuota(deps, makeEvent(), 'digest')).resolves.toBeUndefined();
  });

  it('stores only the hashed IP in the counter key', async () => {
    const { deps, store } = makeQuota({}, now);
    await enforceQuota(deps, makeEvent({ ip: '203.0.113.7' }), 'embed');
    expect(store.keys).toHaveLength(1);
    expect(store.keys[0]).not.toContain('203.0.113.7');
    expect(store.keys[0]).toMatch(/^quota#[0-9a-f]{32}#20261124$/);
  });
});

describe('withQuota middleware', () => {
  it('runs the inner handler only while quota remains and renders the typed 429', async () => {
    const { deps } = makeQuota({ synth: 1 });
    let ran = 0;
    const inner: Handler = async () => {
      ran++;
      return json(200, { ok: true });
    };
    const handler = guard(withQuota(deps, 'synth', inner), () => {});
    expect((await handler(makeEvent())).statusCode).toBe(200);
    const blocked = await handler(makeEvent());
    expect(blocked.statusCode).toBe(429);
    expect(bodyOf(blocked)).toMatchObject({ code: 'quota_exhausted' });
    expect(ran).toBe(1);
  });
});

describe('createSaltProvider', () => {
  it('reads SSM once and caches', async () => {
    let calls = 0;
    const salt = createSaltProvider({
      ssm: { send: async () => (calls++, { Parameter: { Value: 'from-ssm' } }) } as never,
      paramName: '/vesper/quota-salt',
      fallback: 'fallback',
    });
    expect(await salt()).toBe('from-ssm');
    expect(await salt()).toBe('from-ssm');
    expect(calls).toBe(1);
  });

  it('falls back when the parameter is missing or unreadable', async () => {
    const salt = createSaltProvider({
      ssm: { send: async () => Promise.reject(new Error('ParameterNotFound')) } as never,
      paramName: '/vesper/quota-salt',
      fallback: 'fallback',
    });
    expect(await salt()).toBe('fallback');
  });
});
