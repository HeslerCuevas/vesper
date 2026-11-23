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
    expect(_argb(tokens.textPrimary), VesperPalette.parchment);
    expect(_argb(tokens.textSecondary), VesperPalette.silverAsh);
    expect(_argb(tokens.connection), VesperPalette.astralTeal);
    expect(_argb(tokens.lantern), VesperPalette.candleAmber);
    expect(_argb(tokens.urgent), VesperPalette.cursedCrimson);
    expect(_argb(tokens.urgentText), VesperPalette.crimsonText);
    expect(_argb(tokens.mist), VesperPalette.mist);
  });

  final surfaces = {
    'canvas': tokens.canvas,
    'surface': tokens.surface,
    'elevated': tokens.elevated,
  };
  final textTokens = <String, (Color, Set<String>)>{
    'textPrimary': (tokens.textPrimary, surfaces.keys.toSet()),
    'textSecondary': (tokens.textSecondary, surfaces.keys.toSet()),
    'connection': (tokens.connection, surfaces.keys.toSet()),
    'lantern': (tokens.lantern, surfaces.keys.toSet()),
    // Small crimson text uses urgentText on elevated (urgent is 4.42:1 there).
    'urgent': (tokens.urgent, {'canvas', 'surface'}),
    'urgentText': (tokens.urgentText, surfaces.keys.toSet()),
  };

  for (final MapEntry(key: name, value: (color, allowed)) in textTokens.entries) {
    for (final surface in allowed) {
      test('$name on $surface is >= 4.5:1', () {
        final ratio = contrastRatio(_argb(color), _argb(surfaces[surface]!));
        expect(ratio, greaterThanOrEqualTo(4.5));
      });
    }
  }

  test('urgent (crimson) on elevated is the documented exception', () {
    expect(contrastRatio(_argb(tokens.urgent), _argb(tokens.elevated)), lessThan(4.5));
  });

  testWidgets('the type ramp renders in token colors that pass on the card surface', (
    tester,
  ) async {
    late VesperTypography type;
    await tester.pumpWidget(
      MaterialApp(
        theme: VesperTheme.dark(desktop: true),
        home: Builder(
          builder: (context) {
            type = VesperTypography.of(context);
            return const SizedBox();
          },
        ),
      ),
    );
    for (final style in [type.cardHeadline, type.sectionTitle, type.body, type.label, type.stamp]) {
      final ratio = contrastRatio(_argb(style.color!), VesperPalette.surface);
      expect(ratio, greaterThanOrEqualTo(4.5), reason: '${style.fontFamily} ${style.fontSize}');
    }
    expect(type.cardHeadline.fontSize, 20);
    expect(type.stamp.fontFamily, VesperTypography.mono);
  });
}
