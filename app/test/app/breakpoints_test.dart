import 'package:flutter_test/flutter_test.dart';
import 'package:vesper/app/breakpoints.dart';

void main() {
  group('Breakpoint.fromWidth', () {
    const cases = <(double, Breakpoint)>[
      (0.0, Breakpoint.compact),
      (390.0, Breakpoint.compact),
      (599.9, Breakpoint.compact),
      (600.0, Breakpoint.medium),
      (1023.9, Breakpoint.medium),
      (1024.0, Breakpoint.expanded),
      (1280.0, Breakpoint.expanded),
      (1439.9, Breakpoint.expanded),
      (1440.0, Breakpoint.large),
      (3840.0, Breakpoint.large),
    ];
    for (final (width, expected) in cases) {
      test('$width dp is $expected', () => expect(Breakpoint.fromWidth(width), expected));
    }
  });

  test('only expanded and large show the sidebar and the drawer', () {
    expect(Breakpoint.values.where((b) => b.hasSidebar), [Breakpoint.expanded, Breakpoint.large]);
  });

  test('phones show one column, everything else two', () {
    expect(Breakpoint.compact.columns, 1);
    expect(Breakpoint.medium.columns, 2);
    expect(Breakpoint.expanded.columns, 2);
    expect(Breakpoint.large.columns, 2);
  });
}
