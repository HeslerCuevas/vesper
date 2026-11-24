// POST /v1/context -> { locationName?, weatherCondition?, tempC? } for a coordinate pair.
// Results are cached by a 0.05 degree grid cell for 30 minutes in the jobs table.
import { GetCommand, PutCommand, type DynamoDBDocumentClient } from '@aws-sdk/lib-dynamodb';
import { contextRequest, type ContextResponse } from '../contracts/api';
import { ApiException, guard, json, parseBody, type Handler } from '../lib/http';
import { enforceQuota, type QuotaDeps } from '../lib/quota';
import {
  CONTEXT_CACHE_TTL_SEC,
  cellKey,
  lookupPlace,
  lookupWeather,
  toCell,
  type FetchLike,
} from '../lib/place-weather';
import { config as getConfig, dynamo, quotaDeps } from '../lib/aws';
import { requireConfig } from '../lib/config';

export interface ContextCache {
  get(key: string): Promise<ContextResponse | undefined>;
  put(key: string, value: ContextResponse, expiresAtEpochSec: number): Promise<void>;
}

export class DynamoContextCache implements ContextCache {
  constructor(
    private readonly doc: DynamoDBDocumentClient,
    private readonly table: string,
  ) {}

  async get(key: string) {
    const r = await this.doc.send(new GetCommand({ TableName: this.table, Key: { pk: key } }));
    const item = r.Item as ({ value?: ContextResponse; ttl?: number }) | undefined;
    // DynamoDB TTL deletion lags by minutes to hours, so expiry is checked here too.
    if (!item?.value || (item.ttl ?? 0) <= Math.floor(Date.now() / 1000)) return undefined;
    return item.value;
  }

  async put(key: string, value: ContextResponse, expiresAtEpochSec: number) {
    await this.doc.send(new PutCommand({ TableName: this.table, Item: { pk: key, value, ttl: expiresAtEpochSec } }));
  }
}

export interface ContextDeps {
  fetcher: FetchLike;
  cache: ContextCache;
  quota: QuotaDeps;
  userAgent: string;
  now?: () => Date;
}

export function createContextHandler(deps: ContextDeps): Handler {
  const now = deps.now ?? (() => new Date());
  return async (event) => {
    const { latitude, longitude } = parseBody(event, contextRequest);
    await enforceQuota(deps.quota, event, 'context');

    const cell = toCell(latitude, longitude);
    const key = cellKey(cell);
    const hit = await deps.cache.get(key);
    if (hit) return json(200, hit);

    const [weather, place] = await Promise.all([
      lookupWeather(deps.fetcher, cell),
      lookupPlace(deps.fetcher, cell, deps.userAgent),
    ]);
    if (!weather && !place) {
      throw new ApiException('upstream_unavailable', 'Place and weather lookups are unavailable right now.');
    }
    const body: ContextResponse = { ...(place ? { locationName: place } : {}), ...(weather ?? {}) };
    // Only complete answers are cached, so a transient upstream failure is not remembered.
    if (place && weather) {
      await deps.cache.put(key, body, Math.floor(now().getTime() / 1000) + CONTEXT_CACHE_TTL_SEC);
    }
    return json(200, body);
  };
}

let cached: Handler | undefined;
export const handler: Handler = guard((event) => {
  if (!cached) {
    const c = getConfig();
    requireConfig(c, 'jobsTable');
    cached = createContextHandler({
      fetcher: (url, init) => fetch(url, init),
      cache: new DynamoContextCache(dynamo(), c.jobsTable),
      quota: quotaDeps(),
      userAgent: c.contextUserAgent,
    });
  }
  return cached(event);
});
