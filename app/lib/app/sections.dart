import 'package:material_ui/material_ui.dart';

import '../theme/vesper_icons.dart';

/// A top-level destination of the shell.
@immutable
class VesperSection {
  const VesperSection({
    required this.path,
    required this.label,
    required this.icon,
    required this.chord,
    required this.chordLabel,
    this.title,
  });

  final String path;

  /// The short name in the navigation (bottom bar, rail, sidebar, palette). Kept to one short word
  /// so it never wraps or truncates on a phone.
  final String label;

  /// The name at the top of the screen, when it is fuller than [label] (the nav says `Stars`, the
  /// screen says `Constellations`).
  final String? title;

  /// What the screen header says.
  String get heading => title ?? label;
  final IconData icon;

  /// Second key of the `G` chord that jumps here ("G then S" opens the Stream).
  final String chord;

  /// The same key as written on screen ("G then S").
  final String chordLabel;
}

abstract final class VesperSections {
  static const stream = VesperSection(
    path: '/stream',
    label: 'Stream',
    icon: VesperIcons.stream,
    chord: 's',
    chordLabel: 'S',
  );
  static const grimoire = VesperSection(
    path: '/grimoire',
    label: 'Calendar',
    icon: VesperIcons.grimoire,
    chord: 't',
    chordLabel: 'T',
  );
  static const astralSea = VesperSection(
    path: '/astral',
    label: 'Stars',
    title: 'Constellations',
    icon: VesperIcons.astralSea,
    chord: 'a',
    chordLabel: 'A',
  );
  static const dossiers = VesperSection(
    path: '/dossiers',
    label: 'People',
    icon: VesperIcons.dossiers,
    chord: 'd',
    chordLabel: 'D',
  );
  static const settings = VesperSection(
    path: '/settings',
    label: 'Settings',
    icon: VesperIcons.settings,
    chord: ',',
    chordLabel: ',',
  );

  /// Branch order of the shell route. The bottom bar shows the first four.
  static const all = [stream, grimoire, astralSea, dossiers, settings];
  static const bottomBar = [stream, grimoire, astralSea, dossiers];
}
