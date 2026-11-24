import 'package:test/test.dart';
import 'package:vesper_core/vesper_core.dart';

void main() {
  test('exposes a semantic version', () {
    expect(vesperCoreVersion, matches(RegExp(r'^\d+\.\d+\.\d+$')));
  });
}
