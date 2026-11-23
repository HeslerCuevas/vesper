import 'package:flutter_test/flutter_test.dart';

import 'package:vesper/main.dart';

void main() {
  testWidgets('VesperApp boots and shows the wordmark', (tester) async {
    await tester.pumpWidget(const VesperApp());
    expect(find.text('Vesper'), findsOneWidget);
  });
}
