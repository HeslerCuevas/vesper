import 'package:material_ui/material_ui.dart';

import '../placeholders/placeholder_screen.dart';

/// The memory stream. Task 6 ships a quiet stand-in; task 7 builds the real screen.
class StreamScreen extends StatelessWidget {
  const StreamScreen({super.key});

  @override
  Widget build(BuildContext context) => const PlaceholderScreen(
    title: 'Keep the moments that matter.',
    line: 'A quiet place for the things you want to remember.',
  );
}
