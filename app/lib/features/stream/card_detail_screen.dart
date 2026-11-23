import 'package:material_ui/material_ui.dart';

import '../placeholders/placeholder_screen.dart';

/// Full-screen memory on phones. Task 7 fills it with the real detail view.
class CardDetailScreen extends StatelessWidget {
  const CardDetailScreen({required this.cardId, super.key});

  final String cardId;

  @override
  Widget build(BuildContext context) => const Scaffold(
    body: PlaceholderScreen(title: 'A memory', line: 'The full memory opens here.'),
  );
}
