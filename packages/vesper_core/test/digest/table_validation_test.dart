import 'package:test/test.dart';
import 'package:vesper_core/vesper_core.dart';

void main() {
  StructuredTable table(List<String> headers, List<List<String>> rows) =>
      StructuredTable(headers: headers, rows: rows);

  test('a well-formed table passes through unchanged', () {
    final t = table(
      ['Phone', 'Price'],
      [
        ['Pixel', r'$600'],
        ['Galaxy', r'$700'],
      ],
    );
    expect(TableValidator.validate(t), t);
    expect(TableValidator.isValid(t), isTrue);
  });

  test('a short row is padded and a blank cell reads as the unknown marker', () {
    final out = TableValidator.validate(
      table(
        ['Phone', 'Price', 'Battery'],
        [
          ['Pixel', r'$600'],
          ['Galaxy', '  ', '5000 mAh'],
        ],
      ),
    );
    expect(unknownTableCell, '—');
    expect(out!.rows, [
      ['Pixel', r'$600', '—'],
      ['Galaxy', '—', '5000 mAh'],
    ]);
  });

  test('cells and headers are trimmed', () {
    final out = TableValidator.validate(
      table(
        [' A ', 'B'],
        [
          [' 1 ', '2'],
          ['3', ' 4'],
        ],
      ),
    );
    expect(out!.headers, ['A', 'B']);
    expect(out.rows, [
      ['1', '2'],
      ['3', '4'],
    ]);
  });

  group('is rejected', () {
    test('null', () => expect(TableValidator.validate(null), isNull));

    test('with one column', () {
      expect(
        TableValidator.validate(
          table(
            ['A'],
            [
              ['1'],
              ['2'],
            ],
          ),
        ),
        isNull,
      );
    });

    test('with one row', () {
      expect(
        TableValidator.validate(
          table(
            ['A', 'B'],
            [
              ['1', '2'],
            ],
          ),
        ),
        isNull,
      );
    });

    test('with a blank header', () {
      expect(
        TableValidator.validate(
          table(
            ['A', ' '],
            [
              ['1', '2'],
              ['3', '4'],
            ],
          ),
        ),
        isNull,
      );
    });

    test('with a row longer than the headers', () {
      expect(
        TableValidator.validate(
          table(
            ['A', 'B'],
            [
              ['1', '2', '3'],
              ['4', '5'],
            ],
          ),
        ),
        isNull,
      );
    });
  });
}
