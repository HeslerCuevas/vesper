import 'dart:io';
import 'dart:ui' as ui;

import 'package:clock/clock.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vesper/data/cards/card_repository.dart';
import 'package:vesper/data/media/media_store.dart';

import '../support/app_harness.dart';
import '../support/card_factory.dart';

/// Renders the real app (real bundled fonts) at the three judged resolutions and writes
/// PNGs. Skipped unless `VESPER_EVIDENCE_DIR` names an output directory, so the normal
/// suite stays fast and platform independent:
///
///     VESPER_EVIDENCE_DIR=build/evidence flutter test test/evidence
void main() {
  final out = Platform.environment['VESPER_EVIDENCE_DIR'];
  final now = DateTime(2025, 11, 19, 21, 30);

  for (final screen in TestScreen.values) {
    testWidgets('screenshot ${screen.label}', skip: out == null, (tester) async {
      await withClock(Clock.fixed(now), () async {
        final db = memoryDatabase();
        final repo = CardRepository(db, MediaStore(db));
        await tester.runAsync(
          () => storeAll(repo, [
            makeCard(
              'rain',
              createdAt: DateTime(2025, 11, 19, 20, 12),
              headline: 'The room after rain',
              text:
                  'The whole apartment felt rinsed clean. I opened the window and listened '
                  'to the gutters for a while.',
            ),
            makeCard(
              'begin',
              createdAt: DateTime(2025, 11, 19, 7, 40),
              headline: 'A softer way to begin',
              text:
                  'Start with one page before opening the day. Keep the first thought '
                  'unedited.',
            ),
            makeCard(
              'voice',
              createdAt: DateTime(2025, 11, 19, 6, 18),
              headline: 'Voice note',
              text:
                  'A short recording from the walk home, with the last light between the '
                  'trees.',
              voice: true,
            ),
            makeCard(
              'cup',
              createdAt: DateTime(2025, 11, 19, 6, 6),
              headline: 'The blue cup',
              text: 'Found it on the back shelf, still carrying the quiet warmth of breakfast.',
            ),
          ]),
        );
        final key = GlobalKey();
        await pumpVesper(tester, screen: screen, database: db, captureKey: key);
        for (var i = 0; i < 4; i++) {
          await tester.pump(const Duration(milliseconds: 150));
        }
        await tester.runAsync(() async {
          final boundary = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
          final image = await boundary.toImage(pixelRatio: 2);
          final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
          final file = File('$out/stream-${screen.label}.png')..createSync(recursive: true);
          file.writeAsBytesSync(bytes!.buffer.asUint8List());
        });
      });
    });
  }
}
