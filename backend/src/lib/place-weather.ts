// Place name + current weather for a coordinate pair (POST /v1/context).
// Open-Meteo gives the weather (no key). Nominatim gives the place name (needs a real User-Agent).
// Coordinates are rounded to 0.05 degrees (about 5 km) BEFORE any outbound call or cache write,
// so precise positions never leave the Lambda. Coordinates are never logged.
import { z } from 'zod';
import type { ContextResponse } from '../contracts/api';
import type { WeatherCondition } from '../contracts/common';

export const GRID_DEGREES = 0.05;
export const CONTEXT_CACHE_TTL_SEC = 30 * 60;

export interface GridCell {
  latIndex: number;
  lonIndex: number;
  latitude: number;
  longitude: number;
}

export function toCell(latitude: number, longitude: number): GridCell {
  const latIndex = Math.round(latitude / GRID_DEGREES);
  const lonIndex = Math.round(longitude / GRID_DEGREES);
  return {
    latIndex,
    lonIndex,
    latitude: Number((latIndex * GRID_DEGREES).toFixed(2)),
    longitude: Number((lonIndex * GRID_DEGREES).toFixed(2)),
  };
}

export const cellKey = (c: GridCell) => `ctx#${c.latIndex}#${c.lonIndex}`;

/** WMO weather interpretation codes (Open-Meteo) to the contract's condition vocabulary. */
export function weatherFromWmo(code: number): WeatherCondition | undefined {
  if (code === 0 || code === 1) return 'clear';
  if (code === 2) return 'partly_cloudy';
  if (code === 3) return 'cloudy';
  if (code === 45 || code === 48) return 'fog';
  if (code >= 51 && code <= 57) return 'drizzle';
  if ((code >= 61 && code <= 67) || (code >= 80 && code <= 82)) return 'rain';
  if ((code >= 71 && code <= 77) || code === 85 || code === 86) return 'snow';
  if (code >= 95 && code <= 99) return 'thunderstorm';
  return undefined;
}

const openMeteo = z.object({
  current: z.object({ temperature_2m: z.number(), weather_code: z.number() }),
});

const nominatim = z.object({
  address: z.record(z.string(), z.unknown()).optional(),
  name: z.string().optional(),
});

/** City level first ("Santo Domingo"), then smaller or larger areas as a fallback. */
const PLACE_FIELDS = [
  'city',
  'town',
  'village',
  'municipality',
  'suburb',
  'neighbourhood',
  'city_district',
  'county',
  'state',
] as const;

export function placeNameFromAddress(address: Record<string, unknown> | undefined): string | undefined {
  if (!address) return undefined;
  for (const f of PLACE_FIELDS) {
    const v = address[f];
    if (typeof v === 'string' && v.trim()) return v.trim().slice(0, 120);
  }
  return undefined;
}

export type FetchLike = (url: string, init?: { headers?: Record<string, string>; signal?: AbortSignal }) => Promise<{
  ok: boolean;
  json(): Promise<unknown>;
}>;

const TIMEOUT_MS = 4000;

export async function lookupWeather(
  fetcher: FetchLike,
  cell: GridCell,
): Promise<Pick<ContextResponse, 'weatherCondition' | 'tempC'> | undefined> {
  const url =
    `https://api.open-meteo.com/v1/forecast?latitude=${cell.latitude}&longitude=${cell.longitude}` +
    `&current=temperature_2m,weather_code`;
  try {
    const res = await fetcher(url, { signal: AbortSignal.timeout(TIMEOUT_MS) });
    if (!res.ok) return undefined;
    const { current } = openMeteo.parse(await res.json());
    const out: Pick<ContextResponse, 'weatherCondition' | 'tempC'> = {
      tempC: Math.max(-90, Math.min(60, Math.round(current.temperature_2m))),
    };
    const condition = weatherFromWmo(current.weather_code);
    if (condition) out.weatherCondition = condition;
    return out;
  } catch {
    return undefined;
  }
}

export async function lookupPlace(
  fetcher: FetchLike,
  cell: GridCell,
  userAgent: string,
): Promise<string | undefined> {
  const url =
    `https://nominatim.openstreetmap.org/reverse?format=jsonv2&zoom=12&addressdetails=1&accept-language=en` +
    `&lat=${cell.latitude}&lon=${cell.longitude}`;
  try {
    const res = await fetcher(url, {
      headers: { 'User-Agent': userAgent, Accept: 'application/json' },
      signal: AbortSignal.timeout(TIMEOUT_MS),
    });
    if (!res.ok) return undefined;
    const parsed = nominatim.parse(await res.json());
    return placeNameFromAddress(parsed.address);
  } catch {
    return undefined;
  }
}
