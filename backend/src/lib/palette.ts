// Deterministic dominant colors (spec 02 task 5.4): weighted k-means in CIE Lab, k = 5.
//
// Determinism by construction: pixels are folded into a 15-bit RGB histogram (integer sums, so
// pixel order cannot matter), bins are processed in key order, initialization is a fixed
// weighted farthest-first rule, and ties always go to the lower index. No randomness anywhere.
import { nearestColorName } from './color-lexicon';
import { deltaE, rgbToLab, toHex, type Lab } from './color';
import type { RgbaImage } from './image';

export const PALETTE_K = 5;
const SAMPLE_LONG_EDGE = 96;
const MAX_ITERATIONS = 30;
const MERGE_DELTA_E = 6;

interface Bin {
  r: number; // sums
  g: number;
  b: number;
  n: number;
}

/** Quantized color histogram: 5 bits per channel, key = r5 << 10 | g5 << 5 | b5. */
export type Histogram = Map<number, Bin>;

/** Folds the opaque pixels of an image (area-sampled down to ~96 px) into a histogram. */
export function histogramOf(img: RgbaImage, into: Histogram = new Map()): Histogram {
  const { width, height, data } = img;
  const scale = Math.min(1, SAMPLE_LONG_EDGE / Math.max(width, height));
  const dw = Math.max(1, Math.round(width * scale));
  const dh = Math.max(1, Math.round(height * scale));

  // Area average into dw x dh cells first, so a speck of noise cannot become a "color".
  const cells = dw * dh;
  const sr = new Float64Array(cells);
  const sg = new Float64Array(cells);
  const sb = new Float64Array(cells);
  const sn = new Float64Array(cells);
  for (let y = 0; y < height; y++) {
    const dy = Math.min(dh - 1, Math.floor((y * dh) / height));
    for (let x = 0; x < width; x++) {
      const i = (y * width + x) * 4;
      if (data[i + 3]! < 128) continue;
      const c = dy * dw + Math.min(dw - 1, Math.floor((x * dw) / width));
      sr[c]! += data[i]!;
      sg[c]! += data[i + 1]!;
      sb[c]! += data[i + 2]!;
      sn[c]! += 1;
    }
  }
  for (let c = 0; c < cells; c++) {
    const n = sn[c]!;
    if (n === 0) continue;
    const r = Math.round(sr[c]! / n);
    const g = Math.round(sg[c]! / n);
    const b = Math.round(sb[c]! / n);
    const key = ((r >> 3) << 10) | ((g >> 3) << 5) | (b >> 3);
    const bin = into.get(key) ?? { r: 0, g: 0, b: 0, n: 0 };
    // Weight by covered pixels so large flat areas outweigh small details.
    bin.r += r * n;
    bin.g += g * n;
    bin.b += b * n;
    bin.n += n;
    into.set(key, bin);
  }
  return into;
}

export interface PaletteColor {
  /** `#RRGGBB`, upper case. */
  hex: string;
  /** Lexicon name of the nearest named color. */
  name: string;
  /** Fraction of the opaque pixels, 0..1. Shares of one palette sum to 1. */
  share: number;
}

interface Point {
  lab: Lab;
  n: number;
  r: number;
  g: number;
  b: number;
}

/** Weighted k-means over histogram bins. Same histogram in, same palette out. */
export function paletteFromHistogram(hist: Histogram, k = PALETTE_K): PaletteColor[] {
  const points: Point[] = [...hist.entries()]
    .sort((x, y) => x[0] - y[0])
    .map(([, bin]) => ({
      lab: rgbToLab(bin.r / bin.n, bin.g / bin.n, bin.b / bin.n),
      n: bin.n,
      r: bin.r,
      g: bin.g,
      b: bin.b,
    }));
  if (points.length === 0) return [];
  const total = points.reduce((s, p) => s + p.n, 0);

  // Initialization: heaviest bin first, then repeatedly the bin with the largest weight x distance^2.
  const centers: Lab[] = [];
  let first = 0;
  for (let i = 1; i < points.length; i++) if (points[i]!.n > points[first]!.n) first = i;
  centers.push({ ...points[first]!.lab });
  const minD2 = points.map((p) => deltaE(p.lab, centers[0]!) ** 2);
  while (centers.length < Math.min(k, points.length)) {
    let pick = -1;
    let best = 0;
    for (let i = 0; i < points.length; i++) {
      const score = points[i]!.n * minD2[i]!;
      if (score > best) {
        best = score;
        pick = i;
      }
    }
    if (pick < 0) break; // every remaining point coincides with a center
    centers.push({ ...points[pick]!.lab });
    const c = centers[centers.length - 1]!;
    for (let i = 0; i < points.length; i++) minD2[i] = Math.min(minD2[i]!, deltaE(points[i]!.lab, c) ** 2);
  }

  const assign = new Int32Array(points.length);
  for (let iter = 0; iter < MAX_ITERATIONS; iter++) {
    for (let i = 0; i < points.length; i++) {
      let bestJ = 0;
      let bestD = Number.POSITIVE_INFINITY;
      for (let j = 0; j < centers.length; j++) {
        const d = deltaE(points[i]!.lab, centers[j]!);
        if (d < bestD) {
          bestD = d;
          bestJ = j;
        }
      }
      assign[i] = bestJ;
    }
    const sums = centers.map(() => ({ l: 0, a: 0, b: 0, n: 0 }));
    for (let i = 0; i < points.length; i++) {
      const s = sums[assign[i]!]!;
      const p = points[i]!;
      s.l += p.lab.l * p.n;
      s.a += p.lab.a * p.n;
      s.b += p.lab.b * p.n;
      s.n += p.n;
    }
    let shift = 0;
    sums.forEach((s, j) => {
      if (s.n === 0) return; // empty cluster keeps its center and is dropped below
      const next = { l: s.l / s.n, a: s.a / s.n, b: s.b / s.n };
      shift = Math.max(shift, deltaE(next, centers[j]!));
      centers[j] = next;
    });
    if (shift < 0.01) break;
  }

  // Final clusters from the last assignment.
  interface Cluster {
    lab: Lab;
    n: number;
    r: number;
    g: number;
    b: number;
  }
  let clusters: Cluster[] = centers.map((lab) => ({ lab, n: 0, r: 0, g: 0, b: 0 }));
  for (let i = 0; i < points.length; i++) {
    const c = clusters[assign[i]!]!;
    const p = points[i]!;
    c.n += p.n;
    c.r += p.r;
    c.g += p.g;
    c.b += p.b;
  }
  clusters = clusters.filter((c) => c.n > 0);

  // Merge near-duplicates (gradients split into neighbors) so the palette lists distinct colors.
  clusters.sort((x, y) => y.n - x.n);
  const merged: Cluster[] = [];
  for (const c of clusters) {
    const mine = rgbToLab(c.r / c.n, c.g / c.n, c.b / c.n);
    const twin = merged.find((m) => deltaE(rgbToLab(m.r / m.n, m.g / m.n, m.b / m.n), mine) < MERGE_DELTA_E);
    if (twin) {
      twin.n += c.n;
      twin.r += c.r;
      twin.g += c.g;
      twin.b += c.b;
    } else {
      merged.push({ ...c });
    }
  }

  return merged
    .map((c) => {
      const r = c.r / c.n;
      const g = c.g / c.n;
      const b = c.b / c.n;
      return { hex: toHex(r, g, b), name: nearestColorName(rgbToLab(r, g, b)), share: c.n / total, lab: rgbToLab(r, g, b) };
    })
    .sort((x, y) => y.share - x.share || x.lab.l - y.lab.l || x.lab.a - y.lab.a || x.lab.b - y.lab.b || (x.hex < y.hex ? -1 : 1))
    .map(({ hex, name, share }) => ({ hex, name, share }));
}

/** Palette of one or more images pooled together. */
export function extractPalette(images: RgbaImage[], k = PALETTE_K): PaletteColor[] {
  const hist: Histogram = new Map();
  for (const img of images) histogramOf(img, hist);
  return paletteFromHistogram(hist, k);
}

export interface VisualPalette {
  dominantColors: string[];
  hexPalette: string[];
  paletteShares: number[];
}

/** Shape used by `visualMetadata`: distinct color names in order, hex codes and shares. */
export function toVisualPalette(palette: PaletteColor[]): VisualPalette {
  const names: string[] = [];
  for (const c of palette) if (!names.includes(c.name)) names.push(c.name);
  return {
    dominantColors: names,
    hexPalette: palette.map((c) => c.hex),
    paletteShares: palette.map((c) => Number(c.share.toFixed(4))),
  };
}
