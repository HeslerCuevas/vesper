import 'package:flutter_test/flutter_test.dart';

import 'support/app_harness.dart';

void main() {
  testWidgets('VesperApp boots and shows the wordmark', (tester) async {
    await pumpVesper(tester);
    expect(find.text('Vesper'), findsWidgets);
  });
}
