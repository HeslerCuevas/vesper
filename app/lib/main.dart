import 'package:material_ui/material_ui.dart';

void main() {
  runApp(const VesperApp());
}

/// Root widget. The real theme, router and shell arrive in spec 01 tasks 5 and 6.
class VesperApp extends StatelessWidget {
  const VesperApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Vesper',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(brightness: Brightness.dark),
      home: const Scaffold(body: Center(child: Text('Vesper'))),
    );
  }
}
