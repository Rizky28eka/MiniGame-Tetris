import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tetris_flutter/game/piece.dart';
import 'package:tetris_flutter/game/rotation.dart';
import 'package:tetris_flutter/game/vector.dart';

Piece pieceOf(Color color) => nextPieceBag.firstWhere((p) => p.color == color);

void main() {
  group('7-bag', () {
    test('tiap kantong berisi ketujuh bentuk tepat satu kali', () {
      for (var i = 0; i < 50; i++) {
        final bag = nextPieceBag;
        expect(bag, hasLength(7));
        expect(bag.map((p) => p.color).toSet(), hasLength(7));
      }
    });

    test('urutannya diacak antar kantong', () {
      final orders = {
        for (var i = 0; i < 30; i++) nextPieceBag.map((p) => p.color.toARGB32()).join(','),
      };
      expect(orders.length, greaterThan(1));
    });
  });

  group('rotasi', () {
    test('empat kali searah jarum jam kembali ke posisi semula', () {
      for (final piece in nextPieceBag) {
        final before = List.of(piece.tiles);
        for (var i = 0; i < 4; i++) {
          piece.rotate();
        }
        expect(piece.tiles, unorderedEquals(before), reason: '${piece.color}');
        expect(piece.rotation, Rotation.zero);
      }
    });

    test('searah lalu berlawanan arah saling membatalkan', () {
      final piece = pieceOf(Colors.purple);
      final before = List.of(piece.tiles);
      piece.rotate();
      piece.rotate(clockwise: false);
      expect(piece.tiles, unorderedEquals(before));
    });
  });

  group('SRS wall kick', () {
    test('T dari 0 ke R memakai lima uji Guideline', () {
      final kicks = pieceOf(Colors.purple).getKicks(from: Rotation.zero).take(5).toList();
      expect(kicks, const [Vector(0, 0), Vector(-1, 0), Vector(-1, 1), Vector(0, -2), Vector(-1, -2)]);
    });

    test('T dari 0 ke L (berlawanan arah) mencerminkan R', () {
      final kicks = pieceOf(Colors.purple).getKicks(from: Rotation.zero, clockwise: false).take(5).toList();
      expect(kicks, const [Vector(0, 0), Vector(1, 0), Vector(1, 1), Vector(0, -2), Vector(1, -2)]);
    });
  });
}
