import fc from 'fast-check';
import { describe, expect, it } from 'vitest';
import { isPublicAddress, parseIPv6 } from '../../src/lib/ip';

describe('isPublicAddress', () => {
  it.each([
    '8.8.8.8',
    '1.1.1.1',
    '93.184.216.34',
    '172.15.255.255',
    '172.32.0.1',
    '100.63.255.255',
    '100.128.0.1',
    '2606:4700:4700::1111',
    '2a00:1450:4001:81b::200e',
    '::ffff:8.8.8.8',
    '64:ff9b::808:808',
  ])('accepts public %s', (ip) => {
    expect(isPublicAddress(ip)).toBe(true);
  });

  it.each([
    '0.0.0.0',
    '10.0.0.1',
    '127.0.0.1',
    '127.255.255.254',
    '169.254.169.254', // AWS/GCP metadata
    '172.16.0.1',
    '172.31.255.255',
    '192.168.1.1',
    '100.64.0.1', // CGNAT
    '100.127.255.255',
    '192.0.0.1',
    '192.0.2.1',
    '198.18.0.1',
    '198.51.100.7',
    '203.0.113.9',
    '224.0.0.1',
    '240.0.0.1',
    '255.255.255.255',
    '::',
    '::1',
    'fe80::1',
    'fc00::1',
    'fd00:ec2::254', // AWS IMDS over IPv6
    'ff02::1',
    '2001:db8::1',
    '2001::1', // Teredo / protocol assignments
    '::ffff:127.0.0.1',
    '::ffff:7f00:1', // same address, hex spelling
    '::ffff:a9fe:a9fe', // 169.254.169.254, hex spelling
    '::ffff:10.1.2.3',
    '64:ff9b::7f00:1', // NAT64 to 127.0.0.1
    '2002:7f00:1::1', // 6to4 embedding 127.0.0.1
    '2002:a9fe:a9fe::1',
    '::127.0.0.1', // IPv4-compatible
  ])('rejects non-public %s', (ip) => {
    expect(isPublicAddress(ip)).toBe(false);
  });

  it('rejects anything that is not an address', () => {
    for (const bad of ['', 'example.com', '1.2.3', '1.2.3.4.5', '256.1.1.1', '0x7f.0.0.1', '017700000001', '127.1', '::g', 'fe80::1%eth0']) {
      expect(isPublicAddress(bad), bad).toBe(false);
    }
  });

  it('rejects every address in the private IPv4 blocks', () => {
    const octet = fc.integer({ min: 0, max: 255 });
    const privateV4 = fc.oneof(
      fc.tuple(fc.constant(10), octet, octet, octet),
      fc.tuple(fc.constant(127), octet, octet, octet),
      fc.tuple(fc.constant(169), fc.constant(254), octet, octet),
      fc.tuple(fc.constant(192), fc.constant(168), octet, octet),
      fc.tuple(fc.constant(172), fc.integer({ min: 16, max: 31 }), octet, octet),
      fc.tuple(fc.constant(100), fc.integer({ min: 64, max: 127 }), octet, octet),
    );
    fc.assert(
      fc.property(privateV4, ([a, b, c, d]) => {
        const v4 = `${a}.${b}.${c}.${d}`;
        const hex = (n: number) => n.toString(16);
        const mapped = `::ffff:${hex(a * 256 + b)}:${hex(c * 256 + d)}`;
        expect(isPublicAddress(v4)).toBe(false);
        expect(isPublicAddress(`::ffff:${v4}`)).toBe(false);
        expect(isPublicAddress(mapped)).toBe(false);
      }),
    );
  });
});

describe('parseIPv6', () => {
  it('expands zero compression and embedded IPv4', () => {
    expect(parseIPv6('::1')).toEqual([...Array(15).fill(0), 1]);
    expect(parseIPv6('::ffff:1.2.3.4')).toEqual([...Array(10).fill(0), 255, 255, 1, 2, 3, 4]);
    expect(parseIPv6('1:2:3:4:5:6:7:8')).toEqual([0, 1, 0, 2, 0, 3, 0, 4, 0, 5, 0, 6, 0, 7, 0, 8]);
    expect(parseIPv6('1::2::3')).toBeUndefined();
    expect(parseIPv6('1:2:3:4:5:6:7:8:9')).toBeUndefined();
  });
});
