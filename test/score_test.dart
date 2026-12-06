import 'package:flutter_test/flutter_test.dart';
import 'package:tetris_flutter/game/score.dart';

void main() {
  group('lineClearPoints', () {
    test('mengikuti tabel Guideline: 100, 300, 500, 800', () {
      expect(
        [1, 2, 3, 4].map((lines) => lineClearPoints(lines, 1)).toList(),
        [100, 300, 500, 800],
      );
    });

    test('dikali level', () {
      expect(lineClearPoints(4, 3), 2400);
    });

    test('tanpa baris yang dihapus tidak ada poin', () {
      expect(lineClearPoints(0, 5), 0);
    });
  });
}
