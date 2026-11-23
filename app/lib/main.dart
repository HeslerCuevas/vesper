import 'package:material_ui/material_ui.dart';

import 'theme/font_licenses.dart';
import 'theme/vesper_icons.dart';
import 'theme/vesper_theme.dart';
import 'theme/vesper_typography.dart';

void main() {
  registerFontLicenses();
  runApp(const VesperApp());
}

/// Root widget. The router and responsive shell arrive in spec 01 task 6.
class VesperApp extends StatelessWidget {
  const VesperApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Vesper',
      debugShowCheckedModeBanner: false,
      theme: VesperTheme.dark(),
      home: const _Wordmark(),
    );
  }
}

class _Wordmark extends StatelessWidget {
  const _Wordmark();

  @override
  Widget build(BuildContext context) {
    final type = VesperTypography.of(context);
    return Scaffold(
      body: Center(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(VesperIcons.brand, size: 20),
            const SizedBox(width: 10),
            Text('Vesper', style: type.wordmark),
          ],
        ),
      ),
    );
  }
}
