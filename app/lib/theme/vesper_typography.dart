import 'package:material_ui/material_ui.dart';

import 'vesper_colors.dart';

/// Typography hierarchy (SRS §5.3, design-system.md): Newsreader for editorial
/// headlines, Inter for reading and controls, JetBrains Mono for catalog stamps.
@immutable
class VesperTypography extends ThemeExtension<VesperTypography> {
  const VesperTypography({
    required this.cardHeadline,
    required this.sectionTitle,
    required this.body,
    required this.label,
    required this.stamp,
  });

  static const serif = 'Newsreader';
  static const sans = 'Inter';
  static const mono = 'JetBrains Mono';

  /// [desktop] selects the larger desktop sizes of the ramp (expanded and wider).
  factory VesperTypography.ramp({required bool desktop}) => VesperTypography(
    cardHeadline: TextStyle(
      fontFamily: serif,
      fontWeight: FontWeight.w600,
      fontSize: desktop ? 20 : 18,
      height: desktop ? 26 / 20 : 24 / 18,
      color: VesperColors.parchment,
    ),
    sectionTitle: TextStyle(
      fontFamily: serif,
      fontWeight: FontWeight.w500,
      fontSize: desktop ? 30 : 24,
      height: desktop ? 36 / 30 : 30 / 24,
      color: VesperColors.parchment,
    ),
    body: const TextStyle(
      fontFamily: sans,
      fontWeight: FontWeight.w400,
      fontSize: 15,
      height: 22 / 15,
      color: VesperColors.parchment,
    ),
    label: const TextStyle(
      fontFamily: sans,
      fontWeight: FontWeight.w500,
      fontSize: 13,
      height: 18 / 13,
      color: VesperColors.parchment,
    ),
    stamp: TextStyle(
      fontFamily: mono,
      fontWeight: FontWeight.w400,
      fontSize: desktop ? 12 : 11,
      height: 16 / (desktop ? 12 : 11),
      // +0.04em tracking; stamps are rendered uppercase by the widget.
      letterSpacing: (desktop ? 12 : 11) * 0.04,
      color: VesperColors.silverAsh,
    ),
  );

  /// Serif card headline: Newsreader 600, 18/24 mobile, 20/26 desktop.
  final TextStyle cardHeadline;

  /// Serif section title: Newsreader 500, 24/30 mobile, 30/36 desktop.
  final TextStyle sectionTitle;

  /// Body and previews: Inter 400, 15/22.
  final TextStyle body;

  /// UI labels and chips: Inter 500, 13/18.
  final TextStyle label;

  /// Metadata stamp: JetBrains Mono 400, 11/16 mobile, 12/16 desktop, uppercase.
  final TextStyle stamp;

  static VesperTypography of(BuildContext context) =>
      Theme.of(context).extension<VesperTypography>() ?? VesperTypography.ramp(desktop: false);

  /// Material text theme mapped onto the ramp, for stock widgets.
  TextTheme toTextTheme() => TextTheme(
    headlineSmall: sectionTitle,
    titleLarge: sectionTitle,
    titleMedium: cardHeadline,
    bodyLarge: body,
    bodyMedium: body,
    bodySmall: body.copyWith(fontSize: 13, height: 18 / 13, color: VesperColors.silverAsh),
    labelLarge: label,
    labelMedium: label,
    labelSmall: stamp,
  );

  @override
  VesperTypography copyWith({
    TextStyle? cardHeadline,
    TextStyle? sectionTitle,
    TextStyle? body,
    TextStyle? label,
    TextStyle? stamp,
  }) => VesperTypography(
    cardHeadline: cardHeadline ?? this.cardHeadline,
    sectionTitle: sectionTitle ?? this.sectionTitle,
    body: body ?? this.body,
    label: label ?? this.label,
    stamp: stamp ?? this.stamp,
  );

  @override
  VesperTypography lerp(covariant VesperTypography? other, double t) {
    if (other == null) return this;
    TextStyle l(TextStyle a, TextStyle b) => TextStyle.lerp(a, b, t)!;
    return VesperTypography(
      cardHeadline: l(cardHeadline, other.cardHeadline),
      sectionTitle: l(sectionTitle, other.sectionTitle),
      body: l(body, other.body),
      label: l(label, other.label),
      stamp: l(stamp, other.stamp),
    );
  }
}
