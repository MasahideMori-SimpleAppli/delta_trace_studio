import 'package:delta_trace_db/delta_trace_db.dart';
import 'package:delta_trace_studio/application/util_convert_type.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  List<Object?> values(ConvertTypeResult r) =>
      r.items.map((e) => e['v']).toList();

  test('int: whitespace, 0x and empty string; double values fail', () {
    final items = [
      {'v': ' 7 '},
      {'v': '0x10'},
      {'v': ''},
      {'v': null},
      {'w': 1},
      {'v': 3},
    ];
    final r = UtilConvertType.convert(items, 'v', EnumConvertType.int_);
    expect((r.failedCount, r.changedCount), (0, 3));
    expect(values(r), [7, 16, null, null, null, 3]);
    expect(items.first['v'], ' 7 ');
    final f = UtilConvertType.convert(
      [
        {'v': '1'},
        {'v': 1.5},
        {'v': '2.0'},
      ],
      'v',
      EnumConvertType.int_,
    );
    expect((f.failedCount, f.firstFailed), (2, 1.5));
  });

  test('double accepts NaN and Infinity but rejects too large numbers', () {
    final r = UtilConvertType.convert(
      [
        {'v': 'NaN'},
        {'v': 'Infinity'},
        {'v': '-Infinity'},
        {'v': double.nan},
      ],
      'v',
      EnumConvertType.double_,
    );
    expect((r.failedCount, r.changedCount), (0, 3));
    expect(r.items[0]['v'], isNaN);
    expect(values(r).sublist(1, 3), [double.infinity, double.negativeInfinity]);
    final f = UtilConvertType.convert(
      [
        {'v': '1e999'},
        {'v': '-1e999'},
      ],
      'v',
      EnumConvertType.double_,
    );
    expect((f.failedCount, f.firstFailed), (2, '1e999'));
  });

  test('double from numbers, bool ignores case, string', () {
    expect(
      values(
        UtilConvertType.convert(
          [
            {'v': '1e3'},
            {'v': 2},
          ],
          'v',
          EnumConvertType.double_,
        ),
      ),
      [1000.0, 2.0],
    );
    expect(
      values(
        UtilConvertType.convert(
          [
            {'v': 'TRUE'},
            {'v': 'false'},
          ],
          'v',
          EnumConvertType.bool_,
        ),
      ),
      [true, false],
    );
    expect(
      UtilConvertType.convert(
        [
          {'v': 'yes'},
          {'v': 1},
        ],
        'v',
        EnumConvertType.bool_,
      ).failedCount,
      2,
    );
    final s = UtilConvertType.convert(
      [
        {'v': 1.5},
        {'v': true},
        {'v': ''},
      ],
      'v',
      EnumConvertType.string_,
    );
    expect(values(s), ['1.5', 'true', '']);
    expect(s.changedCount, 2);
    expect(
      UtilConvertType.convert(
        [
          {
            'v': [1],
          },
        ],
        'v',
        EnumConvertType.string_,
      ).failedCount,
      1,
    );
  });

  test('json restores NaN and Infinity in a CSV made with fromItems', () {
    final items = [
      {
        'v': [1.5, double.negativeInfinity],
      },
      {
        'v': {'a': double.nan},
      },
    ];
    final r = UtilConvertType.convert(
      UtilCsv.toItems(UtilCsv.fromItems(items)),
      'v',
      EnumConvertType.json_,
    );
    expect((r.failedCount, r.changedCount), (0, 2));
    expect(r.items[0]['v'], [1.5, double.negativeInfinity]);
    expect(r.items[1]['v']['a'], isNaN);
  });

  test('json accepts only JSON of a map or a list', () {
    final r = UtilConvertType.convert(
      [
        {'v': '{"a":{"b":1}}'},
        {'v': '["x",2]'},
        {'v': ''},
        {
          'v': {'c': 1},
        },
      ],
      'v',
      EnumConvertType.json_,
    );
    expect((r.failedCount, r.changedCount), (0, 3));
    expect(values(r), [
      {
        'a': {'b': 1},
      },
      ['x', 2],
      null,
      {'c': 1},
    ]);
    for (final v in ['30', 'true', '"s"', '{bad', 1]) {
      expect(
        UtilConvertType.convert(
          [
            {'v': v},
          ],
          'v',
          EnumConvertType.json_,
        ).failedCount,
        1,
        reason: '$v',
      );
    }
  });
}
