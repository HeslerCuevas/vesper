import { describe, expect, it } from 'vitest';
import { apiError, contextResponse, embedResponse } from '../../src/contracts/api';
import { createContextHandler, type ContextCache } from '../../src/handlers/context';
import { createEmbedHandler } from '../../src/handlers/embed';
import { guard } from '../../src/lib/http';
import {
  cellKey,
  placeNameFromAddress,
  toCell,
  weatherFromWmo,
  type FetchLike,
} from '../../src/lib/place-weather';
import { bodyOf, makeEvent, makeQuota } from '../support/fakes';
import type { ContextResponse } from '../../src/contracts/api';

function fakeBedrock(vector: number[] = Array.from({ length: 512 }, (_, i) => i / 512)) {
  const bodies: unknown[] = [];
  return {
    bodies,
    client: {
      send: async (cmd: { input: { body?: string; modelId?: string } }) => {
        bodies.push({ modelId: cmd.input.modelId, ...JSON.parse(cmd.input.body ?? '{}') });
        return { body: new TextEncoder().encode(JSON.stringify({ embedding: vector, inputTextTokenCount: 4 })) };
      },
    } as never,
  };
}

describe('POST /v1/embed', () => {
  function setup(vector?: number[]) {
    const b = fakeBedrock(vector);
    const { deps } = makeQuota({ embed: 2 });
    const handler = guard(createEmbedHandler({ bedrock: b.client, modelId: 'amazon.titan-embed-text-v2:0', quota: deps }), () => {});
    return { handler, bodies: b.bodies };
  }

  it('returns a 512-d Titan V2 vector and asks Titan for 512 dimensions', async () => {
    const { handler, bodies } = setup();
    const res = await handler(makeEvent({ body: { text: 'Call Carlos about the deposit' } }));
    expect(res.statusCode).toBe(200);
    const { embedding } = embedResponse.parse(bodyOf(res));
    expect(embedding.dims).toBe(512);
    expect(embedding.vector).toHaveLength(512);
    expect(embedding.model).toBe('amazon.titan-embed-text-v2:0');
    expect(bodies[0]).toMatchObject({ dimensions: 512, normalize: true, inputText: 'Call Carlos about the deposit' });
  });

  it('never calls Titan for empty or whitespace-only text', async () => {
    const { handler, bodies } = setup();
    for (const text of ['', '   ', '\n\t ']) {
      const res = await handler(makeEvent({ body: { text } }));
      expect(res.statusCode, JSON.stringify(text)).toBe(400);
    }
    expect(bodies).toHaveLength(0);
  });

  it('maps an upstream failure to 502 upstream_unavailable', async () => {
    const { handler } = setup([1, 2, 3]); // wrong length: the model answer fails validation
    const res = await handler(makeEvent({ body: { text: 'hello' } }));
    expect(res.statusCode).toBe(502);
    expect(apiError.parse(bodyOf(res)).code).toBe('upstream_unavailable');
  });

  it('is quota limited', async () => {
    const { handler } = setup();
    await handler(makeEvent({ body: { text: 'a' } }));
    await handler(makeEvent({ body: { text: 'b' } }));
    const res = await handler(makeEvent({ body: { text: 'c' } }));
    expect(res.statusCode).toBe(429);
  });
});

describe('place and weather helpers', () => {
  it('maps WMO codes to the contract vocabulary', () => {
    expect(weatherFromWmo(0)).toBe('clear');
    expect(weatherFromWmo(2)).toBe('partly_cloudy');
    expect(weatherFromWmo(3)).toBe('cloudy');
    expect(weatherFromWmo(45)).toBe('fog');
    expect(weatherFromWmo(53)).toBe('drizzle');
    expect(weatherFromWmo(63)).toBe('rain');
    expect(weatherFromWmo(81)).toBe('rain');
    expect(weatherFromWmo(73)).toBe('snow');
    expect(weatherFromWmo(95)).toBe('thunderstorm');
    expect(weatherFromWmo(4)).toBeUndefined();
  });

  it('rounds coordinates to a 0.05 degree grid and shares one cache key per cell', () => {
    const a = toCell(18.4861, -69.9312);
    const b = toCell(18.5102, -69.9501);
    expect(a.latitude).toBe(18.5);
    expect(a.longitude).toBe(-69.95);
    expect(cellKey(a)).toBe(cellKey(b));
    expect(cellKey(toCell(19.2, -69.9))).not.toBe(cellKey(a));
  });

  it('prefers the city over smaller or larger areas', () => {
    expect(placeNameFromAddress({ suburb: 'Gazcue', city: 'Santo Domingo' })).toBe('Santo Domingo');
    expect(placeNameFromAddress({ suburb: 'Gazcue', state: 'Distrito Nacional' })).toBe('Gazcue');
    expect(placeNameFromAddress({})).toBeUndefined();
    expect(placeNameFromAddress(undefined)).toBeUndefined();
  });
});

describe('POST /v1/context', () => {
  class MemCache implements ContextCache {
    readonly store = new Map<string, ContextResponse>();
    puts = 0;
    async get(k: string) {
      return this.store.get(k);
    }
    async put(k: string, v: ContextResponse) {
      this.puts++;
      this.store.set(k, v);
    }
  }

  function setup(opts: { weather?: 'ok' | 'fail'; place?: 'ok' | 'fail' } = {}) {
    const urls: string[] = [];
    const fetcher: FetchLike = async (url, init) => {
      urls.push(url);
      if (url.includes('open-meteo')) {
        if (opts.weather === 'fail') return { ok: false, json: async () => ({}) };
        return { ok: true, json: async () => ({ current: { temperature_2m: 27.4, weather_code: 63 } }) };
      }
      expect(init?.headers?.['User-Agent']).toContain('Vesper');
      if (opts.place === 'fail') return { ok: false, json: async () => ({}) };
      return { ok: true, json: async () => ({ address: { suburb: 'Gazcue', city: 'Santo Domingo' } }) };
    };
    const cache = new MemCache();
    const { deps } = makeQuota();
    const handler = guard(
      createContextHandler({ fetcher, cache, quota: deps, userAgent: 'Vesper/0.1 (test)', now: () => new Date('2026-11-24T12:00:00Z') }),
      () => {},
    );
    return { handler, cache, urls };
  }

  const req = (latitude = 18.4861, longitude = -69.9312) => makeEvent({ body: { latitude, longitude } });

  it('returns place, weather and rounded temperature', async () => {
    const { handler } = setup();
    const res = await handler(req());
    expect(res.statusCode).toBe(200);
    expect(contextResponse.parse(bodyOf(res))).toEqual({
      locationName: 'Santo Domingo',
      weatherCondition: 'rain',
      tempC: 27,
    });
  });

  it('sends only grid-rounded coordinates upstream', async () => {
    const { handler, urls } = setup();
    await handler(req(18.4861, -69.9312));
    expect(urls).toHaveLength(2);
    for (const u of urls) {
      expect(u).not.toContain('18.4861');
      expect(u).not.toContain('69.9312');
      expect(u).toMatch(/18\.5/);
    }
  });

  it('serves the second request in the same cell from the cache', async () => {
    const { handler, urls, cache } = setup();
    await handler(req(18.4861, -69.9312));
    await handler(req(18.5102, -69.9501));
    expect(urls).toHaveLength(2);
    expect(cache.puts).toBe(1);
  });

  it('returns a partial answer and does not cache it when one upstream fails', async () => {
    const { handler, cache } = setup({ place: 'fail' });
    const res = await handler(req());
    expect(res.statusCode).toBe(200);
    expect(contextResponse.parse(bodyOf(res))).toEqual({ weatherCondition: 'rain', tempC: 27 });
    expect(cache.puts).toBe(0);
  });

  it('returns 502 when both upstreams fail', async () => {
    const { handler } = setup({ place: 'fail', weather: 'fail' });
    const res = await handler(req());
    expect(res.statusCode).toBe(502);
    expect(apiError.parse(bodyOf(res)).code).toBe('upstream_unavailable');
  });

  it('rejects out-of-range coordinates', async () => {
    const { handler } = setup();
    expect((await handler(req(91, 0))).statusCode).toBe(400);
    expect((await handler(req(0, -181))).statusCode).toBe(400);
  });
});
