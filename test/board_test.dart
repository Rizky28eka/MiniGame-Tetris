import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tetris_flutter/game/board.dart';
import 'package:tetris_flutter/game/piece.dart';
import 'package:tetris_flutter/game/vector.dart';

Piece pieceOf(Color color) => nextPieceBag.firstWhere((p) => p.color == color);

List<Vector> row(int y, {Iterable<int> except = const []}) => [
      for (var x = 0; x < Board.x; x++)
        if (!except.contains(x)) Vector(x, y),
    ];

Future<Board> newBoard({MemoryHighScoreStore? store}) async {
  TestWidgetsFlutterBinding.ensureInitialized();
  final board = Board(const TestVSync(), animationsEnabled: false, store: store ?? MemoryHighScoreStore());
  await board.ready;
  addTearDown(board.dispose);
  return board;
}

void main() {
  group('hapus baris', () {
    test('satu baris penuh: baris hilang, 100 poin di level 1', () async {
      final board = await newBoard();
      board.debugSetup(blocked: row(0, except: [0, 1, 2, 3]), piece: pieceOf(Colors.teal), cursor: const Vector(0, 0));
      board.lock();
      expect(board.clearedLines, 1);
      expect(board.score, 100);
      expect(board.isBlocked(const Vector(5, 0)), isFalse);
    });

    test('baris di atasnya turun satu petak', () async {
      final board = await newBoard();
      board.debugSetup(blocked: [...row(0, except: [0, 1, 2, 3]), const Vector(9, 1)], piece: pieceOf(Colors.teal), cursor: const Vector(0, 0));
      board.lock();
      expect(board.isBlocked(const Vector(9, 0)), isTrue);
      expect(board.isBlocked(const Vector(9, 1)), isFalse);
    });

    test('empat baris sekaligus (Tetris) bernilai 800', () async {
      final board = await newBoard();
      final wall = [for (var y = 0; y < 4; y++) ...row(y, except: [0])];
      final i = pieceOf(Colors.teal)..rotate();
      final minX = i.tiles.map((v) => v.x).reduce((a, b) => a < b ? a : b);
      final minY = i.tiles.map((v) => v.y).reduce((a, b) => a < b ? a : b);
      board.debugSetup(blocked: wall, piece: i, cursor: Vector(-minX, -minY));
      expect(board.isFree() && board.inBounds(), isTrue, reason: 'kedudukan uji harus sah');
      board.lock();
      expect(board.clearedLines, 4);
      expect(board.score, 800);
    });
  });

  group('input', () {
    test('turun lembut menambah 1 poin per petak, gravitasi tidak', () async {
      final board = await newBoard();
      board.debugSetup(blocked: const [], piece: pieceOf(Colors.yellow), cursor: const Vector(4, 10));
      board.softDrop();
      expect(board.score, 1);
      board.move(const Vector(0, -1));
      expect(board.score, 1);
    });

    test('hard drop menambah 2 poin per petak yang dilewati', () async {
      final board = await newBoard();
      board.debugSetup(blocked: const [], piece: pieceOf(Colors.yellow), cursor: const Vector(4, 5));
      board.hardDrop();
      expect(board.cursor.y, 0);
      expect(board.score, 10);
    });

    test('hold hanya sekali per bidak', () async {
      final board = await newBoard();
      final first = board.currentPiece;
      expect(board.hold(), isTrue);
      expect(board.holdPiece, same(first));
      final second = board.currentPiece;
      expect(board.hold(), isFalse);
      expect(board.currentPiece, same(second));
      board.debugSetup(blocked: const [], piece: second, cursor: const Vector(4, 0));
      board.lock();
      expect(board.hold(), isTrue, reason: 'bidak baru boleh di-hold lagi');
    });
  });

  group('status permainan', () {
    test('blok mencapai baris teratas: game over dan skor tersimpan sebagai terbaik', () async {
      final store = MemoryHighScoreStore();
      final board = await newBoard(store: store);
      board.debugSetup(blocked: [const Vector(3, Board.y - 1)], piece: pieceOf(Colors.yellow), cursor: const Vector(4, 5), score: 1234);
      board.onTick(Duration.zero);
      expect(board.status, GameStatus.gameOver);
      expect(board.highScore, 1234);
      expect(board.isNewHighScore, isTrue);
      expect(await store.load(), 1234);
    });

    test('skor di bawah rekor tidak menimpanya', () async {
      final store = MemoryHighScoreStore(500);
      final board = await newBoard(store: store);
      board.debugSetup(blocked: [const Vector(3, Board.y - 1)], piece: pieceOf(Colors.yellow), cursor: const Vector(4, 5), score: 100);
      board.onTick(Duration.zero);
      expect(board.highScore, 500);
      expect(board.isNewHighScore, isFalse);
    });

    test('rekor lama dimuat saat mulai', () async {
      final board = await newBoard(store: MemoryHighScoreStore(777));
      expect(board.highScore, 777);
    });

    test('saat game over bidak tidak bergerak lagi', () async {
      final board = await newBoard();
      board.debugSetup(blocked: [const Vector(3, Board.y - 1)], piece: pieceOf(Colors.yellow), cursor: const Vector(4, 5));
      board.onTick(Duration.zero);
      final at = board.cursor;
      expect(board.move(const Vector(1, 0)), isFalse);
      expect(board.rotate(), isFalse);
      expect(board.cursor, at);
    });

    test('jeda menghentikan gravitasi dan input, lanjut memulihkannya', () async {
      final board = await newBoard();
      board.debugSetup(blocked: const [], piece: pieceOf(Colors.yellow), cursor: const Vector(4, 10));
      board.pause();
      expect(board.status, GameStatus.paused);
      for (var i = 0; i < 200; i++) {
        board.onTick(Duration.zero);
      }
      expect(board.cursor, const Vector(4, 10));
      expect(board.move(const Vector(1, 0)), isFalse);
      board.resume();
      expect(board.status, GameStatus.playing);
      expect(board.move(const Vector(1, 0)), isTrue);
    });

    test('jeda tidak berpengaruh saat game over', () async {
      final board = await newBoard();
      board.debugSetup(blocked: [const Vector(3, Board.y - 1)], piece: pieceOf(Colors.yellow), cursor: const Vector(4, 5));
      board.onTick(Duration.zero);
      board.togglePause();
      expect(board.status, GameStatus.gameOver);
    });

    test('restart mengosongkan papan dan skor tetapi mempertahankan rekor', () async {
      final board = await newBoard();
      board.debugSetup(blocked: [const Vector(3, Board.y - 1)], piece: pieceOf(Colors.yellow), cursor: const Vector(4, 5), score: 900);
      board.onTick(Duration.zero);
      board.restart();
      expect(board.status, GameStatus.playing);
      expect(board.score, 0);
      expect(board.clearedLines, 0);
      expect(board.holdPiece, isNull);
      expect(board.isBlocked(const Vector(3, Board.y - 1)), isFalse);
      expect(board.highScore, 900);
      expect(board.isNewHighScore, isFalse);
    });
  });

  group('rotasi di dekat dinding', () {
    test('T menempel dinding kiri tetap bisa berputar (wall kick)', () async {
      final board = await newBoard();
      board.debugSetup(blocked: const [], piece: pieceOf(Colors.purple), cursor: const Vector(0, 5));
      expect(board.rotate(), isTrue);
      expect(board.inBounds() && board.isFree(), isTrue);
    });

    test('putaran yang gagal dibatalkan dan bidak tetap utuh', () async {
      final board = await newBoard();
      final i = pieceOf(Colors.teal);
      board.debugSetup(blocked: [for (var y = 4; y < 8; y++) ...row(y, except: [4])], piece: i, cursor: const Vector(3, 6));
      final before = List.of(i.tiles);
      final rotation = i.rotation;
      if (!board.rotate()) {
        expect(i.tiles, unorderedEquals(before));
        expect(i.rotation, rotation);
      }
    });
  });
}
