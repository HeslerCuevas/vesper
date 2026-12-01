import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vesper/features/grimoire/day_panel.dart';

import '../features/grimoire_test.dart' hide main;
import '../support/app_harness.dart';

/// Spec 05 stage 1 evidence: the Temporal Grimoire at 1440x900, 1280x720 and 390x844. Stills
/// are written only when `VESPER_EVIDENCE_DIR` names an output directory:
///
///     cd app
///     VESPER_EVIDENCE_DIR=../docs/evidence/phase5-stage1 flutter test test/evidence/phase5_stage1_test.dart
void main() {
  final out = Platform.environment['VESPER_EVIDENCE_DIR'];

  Future<void> save(WidgetTester tester, GlobalKey key, String path) async {
    await tester.runAsync(() async {
      final boundary = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await boundary.toImage();
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      File('$out/$path')
        ..createSync(recursive: true)
        ..writeAsBytesSync(bytes!.buffer.asUint8List());
    });
  }

  grimoire('stills', (tester) async {
    final key = GlobalKey();
    await pumpGrimoire(tester, captureKey: key);
    await save(tester, key, 'grimoire-1440x900.png');
    await tester.tap(dayKey(20));
    await frames(tester);
    await tapVisible(
      tester,
      find.descendant(of: find.byType(DayPanel), matching: find.text('Call Maya')),
    );
    await settle(tester);
    await save(tester, key, 'grimoire-1440x900-open-source.png');
  }, skip: out == null);

  grimoire('laptop', (tester) async {
    final key = GlobalKey();
    await pumpGrimoire(tester, screen: TestScreen.laptop, captureKey: key);
    await save(tester, key, 'grimoire-1280x720.png');
  }, skip: out == null);

  grimoire('phone', (tester) async {
    final key = GlobalKey();
    await pumpGrimoire(tester, screen: TestScreen.phone, captureKey: key);
    await save(tester, key, 'grimoire-390x844.png');
    await tester.tap(find.text('Month'));
    await frames(tester);
    await save(tester, key, 'grimoire-390x844-month.png');
    await tester.tap(dayKey(20));
    await frames(tester);
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -420));
    await frames(tester);
    await save(tester, key, 'grimoire-390x844-todos.png');
  }, skip: out == null);
}
