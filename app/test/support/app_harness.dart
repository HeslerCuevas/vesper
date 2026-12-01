import 'dart:ui' as ui;

import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vesper/app/providers.dart';
import 'package:vesper/app/vesper_app.dart';
import 'package:vesper/data/db/vesper_database.dart';
import 'package:vesper/services/sound/sound_engine.dart';

import 'fake_sound_engine.dart';

/// The three judged resolutions (NFR-05).
enum TestScreen {
  phone('390x844', ui.Size(390, 844)),
  laptop('1280x720', ui.Size(1280, 720)),
  desktop('1440x900', ui.Size(1440, 900));

  const TestScreen(this.label, this.size);

  final String label;
  final ui.Size size;
}

bool _fontsLoaded = false;

/// Loads the bundled fonts so layout is measured with the real glyph widths. Without
/// this, flutter_test falls back to the square Ahem font and text metrics are wrong.
Future<void> loadVesperFonts() async {
  if (_fontsLoaded) return;
  const families = {
    'Source Serif 4': [
      'assets/fonts/source_serif_4/SourceSerif4-Regular.ttf',
      'assets/fonts/source_serif_4/SourceSerif4-Medium.ttf',
      'assets/fonts/source_serif_4/SourceSerif4-It.ttf',
    ],
    'Inter': [
      'assets/fonts/inter/Inter-Regular.ttf',
      'assets/fonts/inter/Inter-Medium.ttf',
      'assets/fonts/inter/Inter-SemiBold.ttf',
    ],
  };
  for (final MapEntry(key: family, value: assets) in families.entries) {
    final loader = FontLoader(family);
    for (final asset in assets) {
      loader.addFont(rootBundle.load(asset));
    }
    await loader.load();
  }
  final lucide = FontLoader('packages/lucide_icons_flutter/Lucide300')
    ..addFont(
      rootBundle.load('packages/lucide_icons_flutter/assets/build_font/LucideVariable-w300.ttf'),
    );
  await lucide.load();
  _fontsLoaded = true;
}

/// An in-memory vault for widget tests.
VesperDatabase memoryDatabase() => VesperDatabase(NativeDatabase.memory());

/// Pumps the whole app at [screen] and [textScale] on an in-memory vault, with a fake sound
/// engine.
///
/// Returns the database so a test can seed it. The caller owns closing it through
/// `addTearDown`, which this helper registers.
Future<VesperDatabase> pumpVesper(
  WidgetTester tester, {
  TestScreen screen = TestScreen.desktop,
  double textScale = 1.0,
  SettingsState settings = const SettingsState(),
  VesperDatabase? database,
  List<Override> overrides = const [],
  GlobalKey? captureKey,
  FakeSoundEngine? sound,
}) async {
  await tester.runAsync(loadVesperFonts);
  final db = database ?? memoryDatabase();
  tester.view
    ..physicalSize = screen.size
    ..devicePixelRatio = 1.0;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(() {
    tester.view.reset();
    tester.platformDispatcher.clearTextScaleFactorTestValue();
  });
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        databaseProvider.overrideWithValue(db),
        initialSettingsProvider.overrideWithValue(settings),
        // No platform audio in widget tests: [sound] records what would have been heard.
        soundEngineFactoryProvider.overrideWithValue(() => sound ?? FakeSoundEngine()),
        ...overrides,
      ],
      child: captureKey == null
          ? const VesperApp()
          : RepaintBoundary(key: captureKey, child: const VesperApp()),
    ),
  );
  await tester.pump(const Duration(milliseconds: 300));
  // Tear the tree down before the database so no stream outlives it.
  addTearDown(() async {
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 50));
    await db.close();
  });
  return db;
}
