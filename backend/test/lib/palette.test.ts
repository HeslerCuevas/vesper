import fc from 'fast-check';
import { describe, expect, it } from 'vitest';
import { rgbToLab } from '../../src/lib/color';
import { COLOR_LEXICON, nearestColorName } from '../../src/lib/color-lexicon';
import type { RgbaImage } from '../../src/lib/image';
import { PALETTE_K, extractPalette, histogramOf, paletteFromHistogram, toVisualPalette, type Histogram } from '../../src/lib/palette';

/** Builds an image from horizontal bands: [r, g, b, rows]. */
function bands(width: number, spec: Array<[number, number, number, number]>): RgbaImage {
  const height = spec.reduce((s, b) => s + b[3], 0);
  const data = new Uint8Array(width * height * 4);
  let y = 0;
  for (const [r, g, b, rows] of spec) {
    for (let row = 0; row < rows; row++, y++) {
      for (let x = 0; x < width; x++) data.set([r, g, b, 255], (y * width + x) * 4);
    }
  }
  return { width, height, data };
}

describe('color lexicon', () => {
  it('has exactly 140 unique, well-formed entries', () => {
    expect(COLOR_LEXICON).toHaveLength(140);
    expect(new Set(COLOR_LEXICON.map(([n]) => n)).size).toBe(140);
    for (const [name, hex] of COLOR_LEXICON) {
      expect(hex, name).toMatch(/^[0-9A-F]{6}$/);
      expect(name, name).toMatch(/^[a-z]+( [a-z]+)*$/);
    }
  });

  it('names pure and near colors', () => {
    expect(nearestColorName(rgbToLab(255, 0, 0))).toBe('red');
    expect(nearestColorName(rgbToLab(255, 255, 255))).toBe('white');
    expect(nearestColorName(rgbToLab(0, 0, 0))).toBe('black');
    expect(nearestColorName(rgbToLab(250, 5, 3))).toBe('red');
    expect(nearestColorName(rgbToLab(30, 30, 120))).toMatch(/blue/);
    expect(nearestColorName(rgbToLab(120, 120, 120))).toBe('gray');
  });

  it('every lexicon color maps back to itself (or an identical-hex twin)', () => {
    for (const [name, hex] of COLOR_LEXICON) {
      const r = Number.parseInt(hex.slice(0, 2), 16);
      const g = Number.parseInt(hex.slice(2, 4), 16);
      const b = Number.parseInt(hex.slice(4, 6), 16);
      const found = nearestColorName(rgbToLab(r, g, b));
      const foundHex = COLOR_LEXICON.find(([n]) => n === found)![1];
      expect(foundHex, `${name} -> ${found}`).toBe(hex);
    }
  });
});

describe('extractPalette', () => {
  it('finds the three bands of a three-color image, largest first, with shares', () => {
    const img = bands(40, [
      [220, 20, 30, 30], // red, 50%
      [20, 40, 200, 18], // blue, 30%
      [240, 240, 240, 12], // near white, 20%
    ]);
    const palette = extractPalette([img]);
    expect(palette).toHaveLength(3);
    expect(palette.map((p) => p.share.toFixed(2))).toEqual(['0.50', '0.30', '0.20']);
    expect(palette[0]!.hex).toBe('#DC141E');
    expect(palette[0]!.name).toBe('crimson');
    expect(palette[1]!.name).toMatch(/blue/);
    expect(palette[2]!.name).toMatch(/white|snow|ghost|smoke/);
  });

  it('returns at most k colors for a busy image, with shares summing to 1', () => {
    const data = new Uint8Array(64 * 64 * 4);
    for (let i = 0; i < 64 * 64; i++) data.set([(i * 37) % 256, (i * 91) % 256, (i * 13) % 256, 255], i * 4);
    const palette = extractPalette([{ width: 64, height: 64, data }]);
    expect(palette.length).toBeLessThanOrEqual(PALETTE_K);
    expect(palette.reduce((s, p) => s + p.share, 0)).toBeCloseTo(1, 6);
  });

  it('is deterministic across repeated runs', () => {
    const data = new Uint8Array(50 * 50 * 4);
    for (let i = 0; i < 50 * 50; i++) data.set([(i * 7) % 256, (i * 3) % 256, (i * 11) % 256, 255], i * 4);
    const img = { width: 50, height: 50, data };
    const first = JSON.stringify(extractPalette([img]));
    for (let n = 0; n < 5; n++) expect(JSON.stringify(extractPalette([img]))).toBe(first);
  });

  it('ignores transparent pixels and returns [] for a fully transparent image', () => {
    const data = new Uint8Array(10 * 10 * 4); // all zero alpha
    expect(extractPalette([{ width: 10, height: 10, data }])).toEqual([]);
    const half = bands(10, [[255, 0, 0, 5]]);
    for (let i = 0; i < 10 * 5; i++) half.data[(i + 50) * 4 + 3] = 0;
    expect(extractPalette([half])).toHaveLength(1);
  });

  it('pools several images into one palette', () => {
    const palette = extractPalette([bands(20, [[255, 0, 0, 20]]), bands(20, [[0, 0, 255, 20]])]);
    expect(palette.map((p) => p.name).sort()).toEqual(['blue', 'red']);
    expect(palette[0]!.share).toBeCloseTo(0.5, 2);
  });

  it('does not depend on the order bins were inserted into the histogram (property)', () => {
    fc.assert(
      fc.property(
        fc.array(fc.tuple(fc.integer({ min: 0, max: 255 }), fc.integer({ min: 0, max: 255 }), fc.integer({ min: 0, max: 255 }), fc.integer({ min: 1, max: 500 })), {
          minLength: 1,
          maxLength: 40,
        }),
        fc.integer(),
        (colors, seed) => {
          const build = (list: typeof colors): Histogram => {
            const h: Histogram = new Map();
            for (const [r, g, b, n] of list) {
              const key = ((r >> 3) << 10) | ((g >> 3) << 5) | (b >> 3);
              const bin = h.get(key) ?? { r: 0, g: 0, b: 0, n: 0 };
              bin.r += r * n;
              bin.g += g * n;
              bin.b += b * n;
              bin.n += n;
              h.set(key, bin);
            }
            return h;
          };
          const shuffled = [...colors].sort((a, b) => ((a[0] * 31 + a[3] + seed) % 97) - ((b[0] * 31 + b[3] + seed) % 97));
          expect(paletteFromHistogram(build(shuffled))).toEqual(paletteFromHistogram(build(colors)));
        },
      ),
    );
  });

  it('always yields valid hex, at most k colors and shares in (0, 1] (property)', () => {
    fc.assert(
      fc.property(fc.integer({ min: 1, max: 24 }), fc.integer({ min: 1, max: 24 }), fc.array(fc.integer({ min: 0, max: 255 }), { minLength: 1, maxLength: 64 }), (w, h, seedBytes) => {
        const data = new Uint8Array(w * h * 4);
        for (let i = 0; i < w * h; i++) {
          data.set([seedBytes[i % seedBytes.length]!, seedBytes[(i * 3) % seedBytes.length]!, seedBytes[(i * 7) % seedBytes.length]!, 255], i * 4);
        }
        const palette = extractPalette([{ width: w, height: h, data }]);
        expect(palette.length).toBeGreaterThan(0);
        expect(palette.length).toBeLessThanOrEqual(PALETTE_K);
        let sum = 0;
        for (const p of palette) {
          expect(p.hex).toMatch(/^#[0-9A-F]{6}$/);
          expect(p.share).toBeGreaterThan(0);
          expect(p.share).toBeLessThanOrEqual(1);
          sum += p.share;
        }
        expect(sum).toBeCloseTo(1, 6);
        for (let i = 1; i < palette.length; i++) expect(palette[i - 1]!.share).toBeGreaterThanOrEqual(palette[i]!.share);
      }),
    );
  });

  it('histogramOf samples a large image without keeping every pixel', () => {
    const big = bands(1200, [[10, 200, 10, 900]]);
    const hist = histogramOf(big);
    expect(hist.size).toBe(1);
  });
});

describe('toVisualPalette', () => {
  it('lists distinct names in order alongside the hex codes and shares', () => {
    const v = toVisualPalette([
      { hex: '#DC141E', name: 'crimson', share: 0.5 },
      { hex: '#D01020', name: 'crimson', share: 0.3 },
      { hex: '#14288C', name: 'dark blue', share: 0.2 },
    ]);
    expect(v.dominantColors).toEqual(['crimson', 'dark blue']);
    expect(v.hexPalette).toEqual(['#DC141E', '#D01020', '#14288C']);
    expect(v.paletteShares).toEqual([0.5, 0.3, 0.2]);
  });
});
