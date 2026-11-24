// Pure-JS image handling for the Seer (spec 02 task 5.4). pngjs + jpeg-js only: no sharp and no
// native binary, so `cdk deploy` bundles from Windows without Docker.
import * as jpeg from 'jpeg-js';
import { PNG } from 'pngjs';

export interface RgbaImage {
  width: number;
  height: number;
  /** RGBA, 4 bytes per pixel. */
  data: Uint8Array;
}

export type ImageFormat = 'png' | 'jpeg' | 'gif' | 'webp';

/** Claude's sweet spot and our cap for what is sent to the model. */
export const MODEL_LONG_EDGE = 1568;
/** Bedrock Converse accepts images up to 3.75 MB. */
export const MODEL_MAX_BYTES = 3_500_000;
export const MAX_DECODE_PIXELS = 40_000_000;

export class ImageError extends Error {
  constructor(
    readonly code: 'unsupported' | 'too_large' | 'corrupt',
    message: string,
  ) {
    super(message);
    this.name = 'ImageError';
  }
}

/** Format from the file's magic bytes. The declared MIME type is never trusted. */
export function detectImageFormat(b: Uint8Array): ImageFormat | undefined {
  if (b.length >= 8 && b[0] === 0x89 && b[1] === 0x50 && b[2] === 0x4e && b[3] === 0x47) return 'png';
  if (b.length >= 3 && b[0] === 0xff && b[1] === 0xd8 && b[2] === 0xff) return 'jpeg';
  if (b.length >= 6 && b[0] === 0x47 && b[1] === 0x49 && b[2] === 0x46 && b[3] === 0x38) return 'gif';
  if (b.length >= 12 && b[0] === 0x52 && b[1] === 0x49 && b[2] === 0x46 && b[3] === 0x46 && b[8] === 0x57 && b[9] === 0x45 && b[10] === 0x42 && b[11] === 0x50) {
    return 'webp';
  }
  return undefined;
}

/** Width and height from the headers, without decoding any pixels. */
export function peekDimensions(b: Uint8Array, format: ImageFormat): { width: number; height: number } | undefined {
  const dv = new DataView(b.buffer, b.byteOffset, b.byteLength);
  if (format === 'png') {
    if (b.length < 24) return undefined;
    return { width: dv.getUint32(16), height: dv.getUint32(20) };
  }
  if (format === 'jpeg') {
    let i = 2;
    while (i + 9 < b.length) {
      if (b[i] !== 0xff) {
        i++;
        continue;
      }
      const marker = b[i + 1]!;
      if (marker === 0xff) {
        i++;
        continue;
      }
      if (marker === 0xd8 || marker === 0x01 || (marker >= 0xd0 && marker <= 0xd7)) {
        i += 2;
        continue;
      }
      const len = dv.getUint16(i + 2);
      // SOF0..SOF15 except DHT (C4), JPG (C8) and DAC (CC)
      if (marker >= 0xc0 && marker <= 0xcf && marker !== 0xc4 && marker !== 0xc8 && marker !== 0xcc) {
        return { height: dv.getUint16(i + 5), width: dv.getUint16(i + 7) };
      }
      i += 2 + len;
    }
    return undefined;
  }
  return undefined;
}

/** EXIF orientation (1..8) of a JPEG, or 1 when absent or unreadable. */
export function jpegOrientation(b: Uint8Array): number {
  try {
    const dv = new DataView(b.buffer, b.byteOffset, b.byteLength);
    let i = 2;
    while (i + 4 < b.length) {
      if (b[i] !== 0xff) return 1;
      const marker = b[i + 1]!;
      const len = dv.getUint16(i + 2);
      if (marker === 0xe1 && b[i + 4] === 0x45 && b[i + 5] === 0x78 && b[i + 6] === 0x69 && b[i + 7] === 0x66) {
        const tiff = i + 10;
        const little = b[tiff] === 0x49;
        const u16 = (o: number) => dv.getUint16(o, little);
        const u32 = (o: number) => dv.getUint32(o, little);
        const ifd = tiff + u32(tiff + 4);
        const count = u16(ifd);
        for (let e = 0; e < count; e++) {
          const entry = ifd + 2 + e * 12;
          if (u16(entry) === 0x0112) {
            const v = u16(entry + 8);
            return v >= 1 && v <= 8 ? v : 1;
          }
        }
        return 1;
      }
      if (marker === 0xda) return 1; // start of scan: no more headers
      i += 2 + len;
    }
  } catch {
    // Truncated EXIF: treat as upright.
  }
  return 1;
}

export function decodeImage(bytes: Uint8Array, format: ImageFormat): RgbaImage {
  if (format !== 'png' && format !== 'jpeg') throw new ImageError('unsupported', `Cannot decode ${format} in pure JS.`);
  const dims = peekDimensions(bytes, format);
  if (!dims || dims.width < 1 || dims.height < 1) throw new ImageError('corrupt', 'Unreadable image header.');
  if (dims.width * dims.height > MAX_DECODE_PIXELS) {
    throw new ImageError('too_large', `Image is ${dims.width}x${dims.height}; the limit is ${MAX_DECODE_PIXELS} pixels.`);
  }
  try {
    if (format === 'png') {
      const png = PNG.sync.read(Buffer.from(bytes.buffer, bytes.byteOffset, bytes.byteLength));
      return { width: png.width, height: png.height, data: new Uint8Array(png.data.buffer, png.data.byteOffset, png.data.byteLength) };
    }
    const raw = jpeg.decode(bytes, { useTArray: true, formatAsRGBA: true, maxResolutionInMP: 40, maxMemoryUsageInMB: 700 });
    return { width: raw.width, height: raw.height, data: raw.data as Uint8Array };
  } catch (err) {
    if (err instanceof ImageError) throw err;
    throw new ImageError('corrupt', 'The image could not be decoded.');
  }
}

/** Area-average downscale so the long edge is at most `maxLongEdge`. Never upscales. */
export function resizeBox(img: RgbaImage, maxLongEdge: number): RgbaImage {
  const scale = Math.min(1, maxLongEdge / Math.max(img.width, img.height));
  if (scale >= 1) return img;
  const dw = Math.max(1, Math.round(img.width * scale));
  const dh = Math.max(1, Math.round(img.height * scale));
  const sums = new Float64Array(dw * dh * 4);
  const counts = new Float64Array(dw * dh);
  for (let y = 0; y < img.height; y++) {
    const dy = Math.min(dh - 1, Math.floor((y * dh) / img.height));
    for (let x = 0; x < img.width; x++) {
      const dx = Math.min(dw - 1, Math.floor((x * dw) / img.width));
      const s = (y * img.width + x) * 4;
      const d = dy * dw + dx;
      const a = img.data[s + 3]! / 255;
      // Premultiplied sums keep transparent pixels from bleeding black into edges.
      sums[d * 4]! += img.data[s]! * a;
      sums[d * 4 + 1]! += img.data[s + 1]! * a;
      sums[d * 4 + 2]! += img.data[s + 2]! * a;
      sums[d * 4 + 3]! += img.data[s + 3]!;
      counts[d]! += 1;
    }
  }
  const out = new Uint8Array(dw * dh * 4);
  for (let d = 0; d < dw * dh; d++) {
    const n = counts[d]!;
    if (n === 0) continue;
    const alpha = sums[d * 4 + 3]! / n;
    const a = alpha / 255;
    out[d * 4] = a > 0 ? Math.round(sums[d * 4]! / n / a) : 0;
    out[d * 4 + 1] = a > 0 ? Math.round(sums[d * 4 + 1]! / n / a) : 0;
    out[d * 4 + 2] = a > 0 ? Math.round(sums[d * 4 + 2]! / n / a) : 0;
    out[d * 4 + 3] = Math.round(alpha);
  }
  return { width: dw, height: dh, data: out };
}

/** Rotates pixels so an EXIF-oriented photo is upright. Mirrored orientations count as upright. */
export function applyOrientation(img: RgbaImage, orientation: number): RgbaImage {
  if (orientation !== 3 && orientation !== 6 && orientation !== 8) return img;
  const { width: w, height: h } = img;
  const swap = orientation !== 3;
  const out = new Uint8Array(img.data.length);
  const ow = swap ? h : w;
  for (let y = 0; y < h; y++) {
    for (let x = 0; x < w; x++) {
      let nx: number;
      let ny: number;
      if (orientation === 3) {
        nx = w - 1 - x;
        ny = h - 1 - y;
      } else if (orientation === 6) {
        // 90 degrees clockwise
        nx = h - 1 - y;
        ny = x;
      } else {
        // 8: 90 degrees counter-clockwise
        nx = y;
        ny = w - 1 - x;
      }
      const s = (y * w + x) * 4;
      const d = (ny * ow + nx) * 4;
      out[d] = img.data[s]!;
      out[d + 1] = img.data[s + 1]!;
      out[d + 2] = img.data[s + 2]!;
      out[d + 3] = img.data[s + 3]!;
    }
  }
  return swap ? { width: h, height: w, data: out } : { width: w, height: h, data: out };
}

function flattenOnWhite(img: RgbaImage): RgbaImage {
  const out = new Uint8Array(img.data.length);
  for (let i = 0; i < img.data.length; i += 4) {
    const a = img.data[i + 3]! / 255;
    out[i] = Math.round(img.data[i]! * a + 255 * (1 - a));
    out[i + 1] = Math.round(img.data[i + 1]! * a + 255 * (1 - a));
    out[i + 2] = Math.round(img.data[i + 2]! * a + 255 * (1 - a));
    out[i + 3] = 255;
  }
  return { ...img, data: out };
}

export function encodeImage(img: RgbaImage, format: 'png' | 'jpeg'): Uint8Array {
  if (format === 'png') {
    const png = new PNG({ width: img.width, height: img.height });
    png.data = Buffer.from(img.data.buffer, img.data.byteOffset, img.data.byteLength);
    return new Uint8Array(PNG.sync.write(png));
  }
  const flat = flattenOnWhite(img);
  const encoded = jpeg.encode({ width: flat.width, height: flat.height, data: flat.data }, 85);
  return new Uint8Array(encoded.data);
}

export interface PreparedImage {
  /** What the model gets. */
  format: ImageFormat;
  bytes: Uint8Array;
  /** Pixels for the palette, upright and at most MODEL_LONG_EDGE. Absent for gif and webp. */
  pixels?: RgbaImage;
  resized: boolean;
}

/**
 * Makes one uploaded image safe and small for the Seer: format by magic bytes, decoded and
 * downscaled in JS to at most 1568 px on the long edge, EXIF-rotated upright, and re-encoded only
 * when something had to change. GIF and WebP pass through untouched (and have no palette).
 */
export function prepareImageForModel(bytes: Uint8Array): PreparedImage {
  const format = detectImageFormat(bytes);
  if (!format) throw new ImageError('unsupported', 'Not a PNG, JPEG, GIF or WebP image.');

  if (format === 'gif' || format === 'webp') {
    if (bytes.length > MODEL_MAX_BYTES) throw new ImageError('too_large', `A ${format} image must be under ${MODEL_MAX_BYTES} bytes.`);
    return { format, bytes, resized: false };
  }

  const orientation = format === 'jpeg' ? jpegOrientation(bytes) : 1;
  const decoded = decodeImage(bytes, format);
  const upright = applyOrientation(decoded, orientation);
  const small = resizeBox(upright, MODEL_LONG_EDGE);
  const changed = small !== decoded;

  if (!changed && bytes.length <= MODEL_MAX_BYTES) {
    return { format, bytes, pixels: decoded, resized: false };
  }
  let out = encodeImage(small, format);
  let outFormat: ImageFormat = format;
  if (out.length > MODEL_MAX_BYTES && format === 'png') {
    out = encodeImage(small, 'jpeg'); // photos saved as PNG are far smaller as JPEG
    outFormat = 'jpeg';
  }
  if (out.length > MODEL_MAX_BYTES) throw new ImageError('too_large', 'The image is too large even after resizing.');
  return { format: outFormat, bytes: out, pixels: small, resized: true };
}
