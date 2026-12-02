import 'package:flutter/rendering.dart' show SemanticsProperties;
import 'package:material_ui/material_ui.dart';

import 'pressable.dart';
import 'vesper_metrics.dart';

/// A [Switch] that a screen reader can name and a finger can find: it carries [label] as its
/// accessible name (the visible title next to it is not part of the switch's own node) and keeps
/// a 48 dp tap area around its 40 dp track.
class VesperSwitch extends StatelessWidget {
  const VesperSwitch({
    required this.label,
    required this.value,
    required this.onChanged,
    super.key,
  });

  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => TapTargetSemantics(
    minSize: const Size.square(VesperMetrics.minTouchTarget),
    properties: SemanticsProperties(label: label),
    child: Switch(value: value, onChanged: onChanged),
  );
}
