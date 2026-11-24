import * as jpeg from 'jpeg-js';
import { PNG } from 'pngjs';
import { describe, expect, it } from 'vitest';
import {
  ImageError,
  applyOrientation,
  decodeImage,
  detectImageFormat,
  encodeImage,
  jpegOrientation,
  peekDimensions,
  prepareImageForModel,
  resizeBox,
  type RgbaImage,
} from '../../src/lib/image';
import { extractPalette } from '../../src/lib/palette';

function solid(width: number, height: number, [r, g, b, a]: [number, number, number, number] = [200, 30, 30, 255]): RgbaImage {
  const data = new Uint8Array(width * height * 4);
  for (let i = 0; i < width * height; i++) data.set([r, g, b, a], i * 4);
  return { width, height, data };
}

/** A 2x2 image whose four pixels are all different, to prove rotation direction. */
const quad = (): RgbaImage => ({
  width: 2,
  height: 2,
  data: Uint8Array.from([
    255, 0, 0, 255, /* TL red */ 0, 255, 0, 255, /* TR green */
    0, 0, 255, 255, /* BL blue */ 255, 255, 0, 255, /* BR yellow */
  ]),
});
const pixel = (img: RgbaImage, x: number, y: number) => [...img.data.subarray((y * img.width + x) * 4, (y * img.width + x) * 4 + 3)];

/** Inserts an EXIF APP1 segment with one Orientation tag right after the SOI marker. */
function withOrientation(jpegBytes: Uint8Array, orientation: number, little = true): Uint8Array {
  const tiff = [
    ...(little ? [0x49, 0x49, 0x2a, 0x00, 0x08, 0x00, 0x00, 0x00] : [0x4d, 0x4d, 0x00, 0x2a, 0x00, 0x00, 0x00, 0x08]),
    ...(little ? [0x01, 0x00] : [0x00, 0x01]), // one entry
    ...(little ? [0x12, 0x01, 0x03, 0x00, 0x01, 0x00, 0x00, 0x00, orientation, 0x00, 0x00, 0x00] : [0x01, 0x12, 0x00, 0x03, 0x00, 0x00, 0x00, 0x01, 0x00, orientation, 0x00, 0x00]),
    0, 0, 0, 0,
  ];
  const payload = [0x45, 0x78, 0x69, 0x66, 0x00, 0x00, ...tiff];
  const len = payload.length + 2;
  return Uint8Array.from([0xff, 0xd8, 0xff, 0xe1, len >> 8, len & 0xff, ...payload, ...jpegBytes.subarray(2)]);
}

describe('format detection and headers', () => {
  const png = encodeImage(solid(8, 5), 'png');
  const jpg = encodeImage(solid(8, 5), 'jpeg');

  it('detects formats by magic bytes, not by name', () => {
    expect(detectImageFormat(png)).toBe('png');
    expect(detectImageFormat(jpg)).toBe('jpeg');
    expect(detectImageFormat(Uint8Array.from([0x47, 0x49, 0x46, 0x38, 0x39, 0x61]))).toBe('gif');
    expect(detectImageFormat(Uint8Array.from([0x52, 0x49, 0x46, 0x46, 0, 0, 0, 0, 0x57, 0x45, 0x42, 0x50]))).toBe('webp');
    expect(detectImageFormat(Buffer.from('<svg></svg>'))).toBeUndefined();
    expect(detectImageFormat(Buffer.from('MZ\u0090\u0000'))).toBeUndefined();
  });

  it('reads dimensions without decoding', () => {
    expect(peekDimensions(png, 'png')).toEqual({ width: 8, height: 5 });
    expect(peekDimensions(jpg, 'jpeg')).toEqual({ width: 8, height: 5 });
  });

  it('refuses a decompression-bomb PNG before decoding any pixel', () => {
    const header = Buffer.alloc(33);
    Buffer.from([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a]).copy(header);
    header.writeUInt32BE(13, 8);
    header.write('IHDR', 12);
    header.writeUInt32BE(60_000, 16);
    header.writeUInt32BE(60_000, 20);
    expect(() => decodeImage(header, 'png')).toThrow(/limit/);
    try {
      decodeImage(header, 'png');
    } catch (e) {
      expect((e as ImageError).code).toBe('too_large');
    }
  });

  it('reports corrupt data as a typed error', () => {
    const bad = Uint8Array.from([0x89, 0x50, 0x4e, 0x47, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 4, 0, 0, 0, 4, 1, 2, 3]);
    expect(() => decodeImage(bad, 'png')).toThrow(ImageError);
  });
});

describe('decode, resize, encode (pure JS)', () => {
  it('round-trips PNG and JPEG', () => {
    const png = decodeImage(encodeImage(solid(16, 8, [10, 20, 30, 255]), 'png'), 'png');
    expect(png).toMatchObject({ width: 16, height: 8 });
    expect(pixel(png, 3, 3)).toEqual([10, 20, 30]);
    const jpg = decodeImage(encodeImage(solid(16, 8, [10, 200, 30, 255]), 'jpeg'), 'jpeg');
    expect(jpg).toMatchObject({ width: 16, height: 8 });
    const [r, g, b] = pixel(jpg, 8, 4);
    expect(Math.abs(r! - 10)).toBeLessThan(12);
    expect(Math.abs(g! - 200)).toBeLessThan(12);
    expect(Math.abs(b! - 30)).toBeLessThan(12);
  });

  it('downscales by area averaging and never upscales', () => {
    const img = resizeBox(solid(400, 200), 100);
    expect(img).toMatchObject({ width: 100, height: 50 });
    expect(pixel(img, 50, 25)).toEqual([200, 30, 30]);
    const small = solid(30, 20);
    expect(resizeBox(small, 100)).toBe(small);
  });

  it('keeps transparency while averaging', () => {
    const img = solid(4, 4, [255, 0, 0, 0]);
    const out = resizeBox(img, 2);
    expect(out.data[3]).toBe(0);
  });
});

describe('EXIF orientation', () => {
  it('reads little and big endian orientation tags', () => {
    const base = encodeImage(solid(8, 4), 'jpeg');
    expect(jpegOrientation(base)).toBe(1);
    for (const o of [3, 6, 8]) {
      expect(jpegOrientation(withOrientation(base, o, true))).toBe(o);
      expect(jpegOrientation(withOrientation(base, o, false))).toBe(o);
    }
  });

  it('rotates upright: 6 = 90 clockwise, 8 = 90 counter-clockwise, 3 = 180', () => {
    const q = quad();
    const cw = applyOrientation(q, 6);
    expect(pixel(cw, 0, 0)).toEqual([0, 0, 255]); // blue (was bottom-left) moves to top-left
    expect(pixel(cw, 1, 0)).toEqual([255, 0, 0]);
    const ccw = applyOrientation(q, 8);
    expect(pixel(ccw, 0, 0)).toEqual([0, 255, 0]); // green (was top-right) moves to top-left
    const half = applyOrientation(q, 3);
    expect(pixel(half, 0, 0)).toEqual([255, 255, 0]);
    expect(applyOrientation(q, 1)).toBe(q);
  });

  it('swaps width and height for quarter turns', () => {
    const img = applyOrientation(solid(6, 2), 6);
    expect(img).toMatchObject({ width: 2, height: 6 });
  });
});

describe('prepareImageForModel', () => {
  it('passes a small PNG through unchanged and exposes pixels for the palette', () => {
    const bytes = encodeImage(solid(64, 32, [220, 20, 30, 255]), 'png');
    const prepared = prepareImageForModel(bytes);
    expect(prepared.resized).toBe(false);
    expect(prepared.bytes).toBe(bytes);
    expect(prepared.format).toBe('png');
    expect(extractPalette([prepared.pixels!])[0]!.hex).toBe('#DC141E');
  });

  it('shrinks a large image to 1568 px on the long edge, in JS', () => {
    const bytes = encodeImage(solid(3200, 1800), 'jpeg');
    const prepared = prepareImageForModel(bytes);
    expect(prepared.resized).toBe(true);
    expect(prepared.format).toBe('jpeg');
    expect(prepared.pixels).toMatchObject({ width: 1568, height: 882 });
    const decoded = jpeg.decode(prepared.bytes, { useTArray: true });
    expect(Math.max(decoded.width, decoded.height)).toBe(1568);
  });

  it('re-encodes an EXIF-rotated photo upright even when it is small', () => {
    const base = encodeImage(solid(40, 20), 'jpeg');
    const prepared = prepareImageForModel(withOrientation(base, 6));
    expect(prepared.resized).toBe(true);
    expect(prepared.pixels).toMatchObject({ width: 20, height: 40 });
    expect(jpeg.decode(prepared.bytes, { useTArray: true })).toMatchObject({ width: 20, height: 40 });
  });

  it('passes GIF and WebP through without a palette', () => {
    const gif = Uint8Array.from([0x47, 0x49, 0x46, 0x38, 0x39, 0x61, 1, 0, 1, 0]);
    const out = prepareImageForModel(gif);
    expect(out).toMatchObject({ format: 'gif', resized: false });
    expect(out.pixels).toBeUndefined();
  });

  it('rejects things that are not images, whatever the extension claimed', () => {
    expect(() => prepareImageForModel(Buffer.from('<?xml version="1.0"?><svg/>'))).toThrow(ImageError);
    expect(() => prepareImageForModel(Buffer.from('%PDF-1.7'))).toThrow(ImageError);
  });

  it('uses pngjs and jpeg-js only: no native image module is installed', async () => {
    const pkg = (await import('../../package.json')).default as { dependencies: Record<string, string> };
    const banned = ['sharp', 'canvas', '@napi-rs/canvas', 'jimp-native', 'node-gyp'];
    for (const name of banned) expect(pkg.dependencies[name], name).toBeUndefined();
    expect(pkg.dependencies.pngjs).toBeDefined();
    expect(pkg.dependencies['jpeg-js']).toBeDefined();
    // PNG helper really is the pure JS one.
    expect(typeof PNG.sync.read).toBe('function');
  });
});
