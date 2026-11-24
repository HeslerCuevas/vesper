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
  });

  final String path;
  final String label;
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
    label: 'Grimoire',
    icon: VesperIcons.grimoire,
    chord: 't',
    chordLabel: 'T',
  );
  static const astralSea = VesperSection(
    path: '/astral',
    label: 'Astral Sea',
    icon: VesperIcons.astralSea,
    chord: 'a',
    chordLabel: 'A',
  );
  static const dossiers = VesperSection(
    path: '/dossiers',
    label: 'Dossiers',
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
