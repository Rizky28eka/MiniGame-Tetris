import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:tetris_flutter/game/board.dart';
import 'package:tetris_flutter/game/piece.dart';
import 'package:tetris_flutter/game/tetris.dart';
import 'package:tetris_flutter/game/vector.dart';
import 'package:tetris_flutter/main.dart';

Future<Board> open(WidgetTester tester, {int best = 0}) async {
  tester.view.physicalSize = const Size(900, 1600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(
    theme: buildTheme(),
    home: Tetris(store: MemoryHighScoreStore(best), animations: false),
  ));
  await tester.pump();
  return Provider.of<Board>(tester.element(find.byType(TetrisView)), listen: false);
}

void topOut(Board board, {int score = 0}) {
  board.debugSetup(
    blocked: const [Vector(3, Board.y - 1)],
    piece: nextPieceBag.first,
    cursor: const Vector(4, 5),
    score: score,
  );
  board.onTick(Duration.zero);
}

void main() {
  testWidgets('panel samping menampilkan skor, rekor, level, dan baris', (tester) async {
    await open(tester, best: 4200);
    for (final label in ['HOLD', 'NEXT', 'SCORE', 'BEST', 'LEVEL', 'LINES']) {
      expect(find.text(label), findsOneWidget, reason: label);
    }
    expect(find.text('4200'), findsOneWidget);
  });

  testWidgets('tombol jeda menampilkan lapisan PAUSED dan RESUME melanjutkan', (tester) async {
    final board = await open(tester);
    expect(find.text('PAUSED'), findsNothing);
    await tester.tap(find.byTooltip('Pause'));
    await tester.pump();
    expect(board.status, GameStatus.paused);
    expect(find.text('PAUSED'), findsOneWidget);
    await tester.tap(find.text('RESUME'));
    await tester.pump();
    expect(board.status, GameStatus.playing);
    expect(find.text('PAUSED'), findsNothing);
  });

  testWidgets('game over menampilkan skor dan PLAY AGAIN memulai dari nol', (tester) async {
    final board = await open(tester);
    topOut(board, score: 1500);
    await tester.pump();
    expect(find.text('GAME OVER'), findsOneWidget);
    expect(find.text('NEW BEST!'), findsOneWidget);
    expect(find.text('1500'), findsWidgets);
    await tester.tap(find.text('PLAY AGAIN'));
    await tester.pump();
    expect(find.text('GAME OVER'), findsNothing);
    expect(board.score, 0);
    expect(board.status, GameStatus.playing);
  });

  testWidgets('tanpa rekor baru, lapisan game over tidak merayakan', (tester) async {
    final board = await open(tester, best: 9000);
    topOut(board, score: 10);
    await tester.pump();
    expect(find.text('GAME OVER'), findsOneWidget);
    expect(find.text('NEW BEST!'), findsNothing);
  });
}
