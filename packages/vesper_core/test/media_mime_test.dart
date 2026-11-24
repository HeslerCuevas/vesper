@Tags(['pbt'])
library;

import 'package:kiri_check/kiri_check.dart';
import 'package:test/test.dart';
import 'package:vesper_core/vesper_core.dart';

import 'support/arbitraries.dart';
import 'support/pbt.dart';

void main() {
  configurePbt();

  group('normalize', () {
    final cases = <String, String>{
      'audio/webm;codecs=opus': 'audio/webm',
      'audio/webm; codecs=opus': 'audio/webm',
      'Audio/WebM;codecs="opus"': 'audio/webm',
      'audio/mp4;codecs=mp4a.40.2': 'audio/mp4',
      'audio/webm': 'audio/webm',
      '  image/PNG  ': 'image/png',
      'audio/ogg;codecs=opus;rate=16000': 'audio/ogg',
      '': '',
    };
    cases.forEach((input, expected) {
      test('"$input"', () => expect(MediaMime.normalize(input), expected));
    });
  });

  group('transcribeFormat', () {
    final cases = <String, String?>{
      'audio/webm;codecs=opus': 'webm',
      'audio/webm': 'webm',
      'audio/mp4': 'mp4',
      'audio/m4a': 'mp4',
      'audio/x-m4a': 'mp4',
      'audio/mpeg': 'mp3',
      'audio/wav': 'wav',
      'image/png': null,
      'video/mp4': null,
    };
    cases.forEach((input, expected) {
      test('"$input"', () => expect(MediaMime.transcribeFormat(input), expected));
    });
  });

  test('fromFileName covers the picker types', () {
    expect(MediaMime.fromFileName('Shot.PNG'), 'image/png');
    expect(MediaMime.fromFileName('a.jpeg'), 'image/jpeg');
    expect(MediaMime.fromFileName('doc.pdf'), 'application/pdf');
    expect(MediaMime.fromFileName('noext'), 'application/octet-stream');
  });

  property('property: normalize is idempotent and never keeps parameters', () {
    final paramArb = textArb(maxLength: 20);
    forAll(
      combine3(constantFrom(['audio', 'image', 'application']), wordArb(maxLength: 8), paramArb),
      (p) {
        final raw = '${p.$1}/${p.$2};codecs=${p.$3}';
        final once = MediaMime.normalize(raw);
        expect(MediaMime.normalize(once), once);
        expect(once.contains(';'), isFalse);
        expect(once, once.trim().toLowerCase());
        expect(once, '${p.$1}/${p.$2}'.trim().toLowerCase());
      },
    );
  });
}
