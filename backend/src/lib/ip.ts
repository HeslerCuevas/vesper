// Public-address vetting for the SSRF-safe fetch. Only globally routable unicast addresses pass.
// Everything is decided on raw bytes, so alternative spellings (IPv4-mapped IPv6, hex groups,
// NAT64, 6to4) cannot slip past a string comparison.
import { isIP } from 'node:net';

function parseIPv4(text: string): number[] | undefined {
  const parts = text.split('.');
  if (parts.length !== 4) return undefined;
  const out: number[] = [];
  for (const p of parts) {
    if (!/^\d{1,3}$/.test(p)) return undefined;
    const n = Number(p);
    if (n > 255) return undefined;
    out.push(n);
  }
  return out;
}

/** Parses an IPv6 text form into 16 bytes. Zone ids ("%eth0") are rejected. */
export function parseIPv6(text: string): number[] | undefined {
  if (text.includes('%')) return undefined;
  let head = text;
  let tail: number[] = [];
  // Embedded IPv4 tail ("::ffff:1.2.3.4").
  const lastColon = text.lastIndexOf(':');
  if (text.includes('.')) {
    const v4 = parseIPv4(text.slice(lastColon + 1));
    if (!v4) return undefined;
    tail = v4;
    head = `${text.slice(0, lastColon + 1)}0:0`;
  }
  const halves = head.split('::');
  if (halves.length > 2) return undefined;
  const toGroups = (s: string): number[] | undefined => {
    if (s === '') return [];
    const groups: number[] = [];
    for (const g of s.split(':')) {
      if (!/^[0-9a-fA-F]{1,4}$/.test(g)) return undefined;
      groups.push(Number.parseInt(g, 16));
    }
    return groups;
  };
  const left = toGroups(halves[0] ?? '');
  const right = halves.length === 2 ? toGroups(halves[1] ?? '') : [];
  if (!left || !right) return undefined;
  let groups: number[];
  if (halves.length === 2) {
    const missing = 8 - left.length - right.length;
    if (missing < 1) return undefined;
    groups = [...left, ...Array<number>(missing).fill(0), ...right];
  } else {
    groups = left;
  }
  if (groups.length !== 8) return undefined;
  const bytes = groups.flatMap((g) => [g >> 8, g & 0xff]);
  if (tail.length === 4) bytes.splice(12, 4, ...tail);
  return bytes;
}

function isPublicIPv4(b: number[]): boolean {
  const [a, c, d] = [b[0]!, b[1]!, b[2]!];
  if (a === 0 || a === 10 || a === 127) return false; // this network, private, loopback
  if (a === 100 && c >= 64 && c <= 127) return false; // CGNAT 100.64/10
  if (a === 169 && c === 254) return false; // link-local, cloud metadata
  if (a === 172 && c >= 16 && c <= 31) return false;
  if (a === 192 && c === 0 && (d === 0 || d === 2)) return false; // 192.0.0/24, TEST-NET-1
  if (a === 192 && c === 88 && d === 99) return false; // 6to4 relay anycast
  if (a === 192 && c === 168) return false;
  if (a === 198 && (c === 18 || c === 19)) return false; // benchmarking
  if (a === 198 && c === 51 && d === 100) return false; // TEST-NET-2
  if (a === 203 && c === 0 && d === 113) return false; // TEST-NET-3
  if (a >= 224) return false; // multicast, reserved, broadcast
  return true;
}

function isPublicIPv6(b: number[]): boolean {
  const zeroPrefix = (n: number) => b.slice(0, n).every((x) => x === 0);
  // IPv4-mapped (::ffff:a.b.c.d): judge the embedded IPv4 address.
  if (zeroPrefix(10) && b[10] === 0xff && b[11] === 0xff) return isPublicIPv4(b.slice(12));
  // NAT64 well-known prefix 64:ff9b::/96: judge the embedded IPv4 address.
  if (b[0] === 0x00 && b[1] === 0x64 && b[2] === 0xff && b[3] === 0x9b && b.slice(4, 12).every((x) => x === 0)) {
    return isPublicIPv4(b.slice(12));
  }
  // Only global unicast 2000::/3 can be public. This drops ::, ::1, fc00::/7, fe80::/10,
  // fec0::/10, ff00::/8, 64:ff9b:1::/48 and the deprecated IPv4-compatible range at once.
  if ((b[0]! & 0xe0) !== 0x20) return false;
  if (b[0] === 0x20 && b[1] === 0x01 && b[2]! < 0x02) return false; // 2001::/23 incl. Teredo
  if (b[0] === 0x20 && b[1] === 0x01 && b[2] === 0x0d && b[3] === 0xb8) return false; // documentation
  if (b[0] === 0x20 && b[1] === 0x02) return isPublicIPv4(b.slice(2, 6)); // 6to4: embedded IPv4
  if (b[0] === 0x3f && b[1] === 0xff && b[2]! < 0x10) return false; // 3fff::/20 documentation
  return true;
}

/** True only for a globally routable unicast IPv4 or IPv6 address in canonical or odd spelling. */
export function isPublicAddress(address: string): boolean {
  const kind = isIP(address);
  if (kind === 4) {
    const b = parseIPv4(address);
    return b !== undefined && isPublicIPv4(b);
  }
  if (kind === 6) {
    const b = parseIPv6(address);
    return b !== undefined && isPublicIPv6(b);
  }
  return false;
}
