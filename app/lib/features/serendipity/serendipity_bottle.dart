import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Whether today's Serendipity pairing has washed up on the Astral Sea shore as a bottle.
/// Task 10 gives it a value; until a pairing exists the shore stays empty.
final serendipityBottleVisibleProvider = Provider<bool>((ref) => false);

/// Opens the pairing the bottle carries.
Future<void> openSerendipityBottle(BuildContext context, WidgetRef ref) async {}
