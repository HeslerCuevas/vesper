import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vesper/theme/vesper_colors.dart';
import 'package:vesper/theme/vesper_theme.dart';
import 'package:vesper/theme/vesper_typography.dart';
import 'package:vesper_core/vesper_core.dart';

int _argb(Color c) => c.toARGB32();

/// Spec 01 Requirement 4.4: every text token / surface pair the theme uses is at
/// least 4.5:1 (WCAG AA), measured with the same math as the PBT suites.
void main() {
  const tokens = VesperTokens.dark;

  test('theme tokens are exactly the palette values the contrast PBT checks', () {
    expect(_argb(tokens.canvas), VesperPalette.canvas);
    expect(_argb(tokens.surface), VesperPalette.surface);
    expect(_argb(tokens.elevated), VesperPalette.elevated);
    expect(_argb(tokens.hairline), VesperPalette.hairline);
    expect(_argb(tokens.textPrimary), VesperPalette.textPrimary);
    expect(_argb(tokens.textStrong), VesperPalette.textStrong);
    expect(_argb(tokens.textSecondary), VesperPalette.textSecondary);
    expect(_argb(tokens.accent), VesperPalette.accent);
    expect(_argb(tokens.accentText), VesperPalette.accentText);
    expect(_argb(tokens.accentFill), VesperPalette.accentFill);
    expect(_argb(tokens.onAccentFill), VesperPalette.onAccentFill);
    expect(_argb(tokens.mist), VesperPalette.mist);
  });

  test('the palette matches the approved hex values', () {
    expect(VesperPalette.canvas, 0xFF0B0A09);
    expect(VesperPalette.surface, 0xFF141210);
    expect(VesperPalette.elevated, 0xFF1C1917);
    expect(VesperPalette.textPrimary, 0xFFEFEAE2);
    expect(VesperPalette.textSecondary, 0xFF9C948A);
    expect(VesperPalette.textStrong, 0xFFDFD8CE);
    expect(VesperPalette.accent, 0xFFC45D4D);
    expect(VesperPalette.accentText, 0xFFD46A5A);
    expect(VesperPalette.accentFill, 0xFFB4503F);
    expect(VesperPalette.onAccentFill, 0xFFFFFFFF);
    // rgba(244, 238, 228, 0.07): alpha 0.07 * 255 = 17.85, rounded to 0x12.
    expect(VesperPalette.hairline, 0x12F4EEE4);
  });

  final surfaces = {
    'canvas': tokens.canvas,
    'surface': tokens.surface,
    'elevated': tokens.elevated,
  };
  final textTokens = <String, Color>{
    'textPrimary': tokens.textPrimary,
    'textStrong': tokens.textStrong,
    'textSecondary': tokens.textSecondary,
    'accentText': tokens.accentText,
  };

  for (final MapEntry(key: name, value: color) in textTokens.entries) {
    for (final MapEntry(key: surface, value: background) in surfaces.entries) {
      test('$name on $surface is >= 4.5:1', () {
        expect(contrastRatio(_argb(color), _argb(background)), greaterThanOrEqualTo(4.5));
      });
    }
  }

  test('the Capture label (white) on the deeper terracotta fill is >= 4.5:1', () {
    expect(
      contrastRatio(_argb(tokens.onAccentFill), _argb(tokens.accentFill)),
      greaterThanOrEqualTo(4.5),
    );
  });

  test('the raw accent is for fills, icons and rules: it is below AA as small text on surface', () {
    expect(contrastRatio(_argb(tokens.accent), _argb(tokens.surface)), lessThan(4.5));
  });

  testWidgets('every style of the type ramp passes on the card surface and uses the two families', (
    tester,
  ) async {
    late VesperTypography type;
    await tester.pumpWidget(
      MaterialApp(
        theme: VesperTheme.dark(),
        home: Builder(
          builder: (context) {
            type = VesperTypography.of(context);
            return const SizedBox();
          },
        ),
      ),
    );
    final styles = {
      'hero': type.hero,
      'wordmark': type.wordmark,
      'cardTitle': type.cardTitle,
      'drawerTitle': type.drawerTitle,
      'bodyLarge': type.bodyLarge,
      'body': type.body,
      'label': type.label,
      'caption': type.caption,
    };
    for (final MapEntry(key: name, value: style) in styles.entries) {
      expect(
        contrastRatio(_argb(style.color!), VesperPalette.surface),
        greaterThanOrEqualTo(4.5),
        reason: name,
      );
      expect(
        style.fontFamily,
        anyOf(VesperTypography.serif, VesperTypography.sans),
        reason: '$name must use Source Serif 4 or Inter',
      );
    }
    expect(type.hero.fontSize, 36);
    expect(type.cardTitle.fontSize, 20);
    expect(type.drawerTitle.fontSize, 24);
    expect(type.wordmark.fontSize, 20);
    expect(type.hero.fontFamily, VesperTypography.serif);
    expect(type.body.fontFamily, VesperTypography.sans);
    expect(type.caption.fontFeatures, isNotNull);
    expect(
      type.caption.fontFeatures!.map((f) => f.feature),
      contains('tnum'),
      reason: 'timestamps use tabular figures',
    );
  });
}
