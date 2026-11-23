import 'package:material_ui/material_ui.dart';

import 'vesper_colors.dart';

/// Typography (design-system.md): Source Serif 4 for the wordmark, hero headings,
/// card titles and the detail title; Inter for everything else. No fixed-width fonts,
/// no all-caps tracked eyebrow labels.
@immutable
class VesperTypography extends ThemeExtension<VesperTypography> {
  const VesperTypography({
    required this.hero,
    required this.wordmark,
    required this.cardTitle,
    required this.drawerTitle,
    required this.bodyLarge,
    required this.body,
    required this.label,
    required this.caption,
  });

  static const serif = 'Source Serif 4';
  static const sans = 'Inter';

  /// Same ramp on every breakpoint: the layout changes, the type does not.
  factory VesperTypography.ramp() => const VesperTypography(
    // text-4xl, tight leading.
    hero: TextStyle(
      fontFamily: serif,
      fontWeight: FontWeight.w500,
      fontSize: 36,
      height: 1.12,
      letterSpacing: -0.4,
      color: VesperColors.textPrimary,
    ),
    // text-xl.
    wordmark: TextStyle(
      fontFamily: serif,
      fontWeight: FontWeight.w400,
      fontSize: 20,
      height: 28 / 20,
      color: VesperColors.textPrimary,
    ),
    // text-xl, medium weight like the reference.
    cardTitle: TextStyle(
      fontFamily: serif,
      fontWeight: FontWeight.w500,
      fontSize: 20,
      height: 1.3,
      color: VesperColors.textPrimary,
    ),
    // text-2xl, medium weight.
    drawerTitle: TextStyle(
      fontFamily: serif,
      fontWeight: FontWeight.w500,
      fontSize: 24,
      height: 32 / 24,
      color: VesperColors.textPrimary,
    ),
    // text-base: detail drawer body.
    bodyLarge: TextStyle(
      fontFamily: sans,
      fontWeight: FontWeight.w400,
      fontSize: 16,
      height: 1.7,
      color: VesperColors.textStrong,
    ),
    // text-sm: excerpts, descriptions.
    body: TextStyle(
      fontFamily: sans,
      fontWeight: FontWeight.w400,
      fontSize: 14,
      height: 1.65,
      color: VesperColors.textSecondary,
    ),
    // Controls, nav items, tabs, buttons.
    label: TextStyle(
      fontFamily: sans,
      fontWeight: FontWeight.w500,
      fontSize: 14,
      height: 20 / 14,
      color: VesperColors.textPrimary,
    ),
    // text-xs: quiet timestamps, aligned digits.
    caption: TextStyle(
      fontFamily: sans,
      fontWeight: FontWeight.w400,
      fontSize: 12,
      height: 16 / 12,
      color: VesperColors.textSecondary,
      fontFeatures: [FontFeature.tabularFigures()],
    ),
  );

  /// Hero heading: Source Serif 4, 36 px, tight leading.
  final TextStyle hero;

  /// Brand wordmark: Source Serif 4, 20 px.
  final TextStyle wordmark;

  /// Card title: Source Serif 4, 20 px.
  final TextStyle cardTitle;

  /// Detail drawer title: Source Serif 4, 24 px.
  final TextStyle drawerTitle;

  /// Detail body: Inter, 16 px.
  final TextStyle bodyLarge;

  /// Excerpts and descriptions: Inter, 14 px.
  final TextStyle body;

  /// Controls and navigation: Inter 500, 14 px.
  final TextStyle label;

  /// Timestamps: Inter, 12 px, tabular figures.
  final TextStyle caption;

  static VesperTypography of(BuildContext context) =>
      Theme.of(context).extension<VesperTypography>() ?? VesperTypography.ramp();

  /// Material text theme mapped onto the ramp, for stock widgets.
  TextTheme toTextTheme() => TextTheme(
    displaySmall: hero,
    headlineSmall: drawerTitle,
    titleLarge: cardTitle,
    titleMedium: label,
    bodyLarge: bodyLarge,
    bodyMedium: body,
    bodySmall: caption,
    labelLarge: label,
    labelMedium: label,
    labelSmall: caption,
  );

  @override
  VesperTypography copyWith({
    TextStyle? hero,
    TextStyle? wordmark,
    TextStyle? cardTitle,
    TextStyle? drawerTitle,
    TextStyle? bodyLarge,
    TextStyle? body,
    TextStyle? label,
    TextStyle? caption,
  }) => VesperTypography(
    hero: hero ?? this.hero,
    wordmark: wordmark ?? this.wordmark,
    cardTitle: cardTitle ?? this.cardTitle,
    drawerTitle: drawerTitle ?? this.drawerTitle,
    bodyLarge: bodyLarge ?? this.bodyLarge,
    body: body ?? this.body,
    label: label ?? this.label,
    caption: caption ?? this.caption,
  );

  @override
  VesperTypography lerp(covariant VesperTypography? other, double t) {
    if (other == null) return this;
    TextStyle l(TextStyle a, TextStyle b) => TextStyle.lerp(a, b, t)!;
    return VesperTypography(
      hero: l(hero, other.hero),
      wordmark: l(wordmark, other.wordmark),
      cardTitle: l(cardTitle, other.cardTitle),
      drawerTitle: l(drawerTitle, other.drawerTitle),
      bodyLarge: l(bodyLarge, other.bodyLarge),
      body: l(body, other.body),
      label: l(label, other.label),
      caption: l(caption, other.caption),
    );
  }
}
