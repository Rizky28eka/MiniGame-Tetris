import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:tetris_flutter/game/high_score_store.dart';
import 'package:tetris_flutter/game/level.dart';
import 'package:tetris_flutter/game/piece.dart';
import 'package:tetris_flutter/game/rotation.dart';
import 'package:tetris_flutter/game/score.dart';
import 'package:tetris_flutter/game/touch.dart';
import 'package:tetris_flutter/game/vector.dart';

export 'package:tetris_flutter/game/high_score_store.dart';

enum GameStatus { playing, paused, gameOver }

class Board extends ChangeNotifier {
  static const Duration lockDelayTime = Duration(seconds: 1);
  static const Duration animationTime = Duration(milliseconds: 600);
  static const int x = 10;
  static const int y = 2 * x;
  Ticker? _ticker;
  int lastMovedTime = 0;

  final List<Vector> _blocked;

  Piece currentPiece;

  Piece? holdPiece;

  final List<Piece> _nextPieces = [];

  List<Piece> get nextPieces => _nextPieces;

  Vector _cursor;

  Vector get cursor => _cursor;

  int _clearedLines = 0;

  int get clearedLines => _clearedLines;

  int get level => getLevel(_clearedLines).id;

  int _score = 0;

  int get score => _score;

  int _highScore = 0;

  int get highScore => _highScore;

  /// Benar bila permainan yang baru berakhir memecahkan rekor.
  bool isNewHighScore = false;

  GameStatus _status = GameStatus.playing;

  GameStatus get status => _status;

  bool get isPlaying => _status == GameStatus.playing;

  bool _holdUsed = false;

  final bool animationsEnabled;

  final HighScoreStore _store;

  late final Future<void> ready;

  List<AnimationController> animationController;

  Board(
    TickerProvider tickerProvider, {
    this.animationsEnabled = true,
    HighScoreStore? store,
  })  : currentPiece = Piece.empty(),
        _blocked = [],
        _cursor = Vector.zero,
        _store = store ?? PrefsHighScoreStore(),
        animationController = animationsEnabled
            ? List.generate(
                x * y,
                (index) => AnimationController(
                    duration: animationTime, vsync: tickerProvider),
              )
            : [] {
    ready = _loadHighScore();
    _ticker = tickerProvider.createTicker(onTick);
    _ticker?.start();
    startGame();
  }

  Future<void> _loadHighScore() async {
    final saved = await _store.load();
    if (saved > _highScore) {
      _highScore = saved;
      notifyListeners();
    }
  }

  int ticks = 0;

  void onTick(Duration elapsed) {
    if (!isPlaying) {
      return;
    }
    if (ticks % getLevel(clearedLines).speed == 0) {
      move(const Vector(0, -1));
    }
    if (isBlockOut()) {
      _gameOver();
    } else if (!canMove(const Vector(0, -1)) && isLockDelayExpired()) {
      lock();
    }
    ticks++;
  }

  /// Mengunci bidak yang sedang jatuh, menghapus baris penuh, lalu memunculkan bidak berikutnya.
  void lock() {
    merge();
    clearRows();
    spawn();
  }

  void pause() {
    if (isPlaying) {
      _status = GameStatus.paused;
      notifyListeners();
    }
  }

  void resume() {
    if (_status == GameStatus.paused) {
      _status = GameStatus.playing;
      _notify(); // lock delay dihitung ulang dari saat lanjut
    }
  }

  void togglePause() => isPlaying ? pause() : resume();

  void restart() {
    _nextPieces.clear();
    startGame();
  }

  void _gameOver() {
    _status = GameStatus.gameOver;
    if (_score > _highScore) {
      _highScore = _score;
      isNewHighScore = true;
      _store.save(_highScore);
    }
    notifyListeners();
  }

  /// Menyiapkan keadaan papan tertentu; hanya untuk pengujian.
  @visibleForTesting
  void debugSetup({
    Iterable<Vector> blocked = const [],
    required Piece piece,
    required Vector cursor,
    int score = 0,
  }) {
    _blocked
      ..clear()
      ..addAll(blocked);
    currentPiece = piece;
    _cursor = cursor;
    _score = score;
    _holdUsed = false;
    _status = GameStatus.playing;
    lastMovedTime = DateTime.now().millisecondsSinceEpoch;
  }

  @override
  void dispose() {
    _ticker?.stop(canceled: true);
    super.dispose();
  }

  bool isLockDelayExpired() =>
      lastMovedTime <
      DateTime.now().millisecondsSinceEpoch - lockDelayTime.inMilliseconds;

  void hardDrop() {
    if (!isPlaying) {
      return;
    }
    while (move(const Vector(0, -1))) {
      _score += hardDropPoints;
    }
    lastMovedTime = 0;
  }

  /// Turun satu petak atas permintaan pemain (bernilai poin, berbeda dari gravitasi).
  bool softDrop() {
    final moved = move(const Vector(0, -1));
    if (moved) {
      _score += softDropPoints;
    }
    return moved;
  }

  void startGame() {
    reset();
  }

  bool isBlocked(Vector v) => _blocked.contains(v);

  bool isCurrentPieceTile(Vector v) => currentPiece.tiles.contains(v - _cursor);

  bool isFree({Vector offset = Vector.zero}) => currentPiece.tiles
      .where((v) => _blocked.contains(v + _cursor + offset))
      .isEmpty;

  bool inBounds({Vector offset = Vector.zero}) =>
      currentPiece.tiles
          .where((v) => v + _cursor + offset >= const Vector(x, y))
          .isEmpty &&
      currentPiece.tiles
          .where((v) => v + _cursor + offset < Vector.zero)
          .isEmpty;

  bool move(Vector offset) {
    if (isPlaying && canMove(offset)) {
      _cursor += offset;
      _notify();
      return true;
    }
    return false;
  }

  bool canMove(Vector offset) =>
      inBounds(offset: offset) && isFree(offset: offset);

  bool rotate({bool clockwise = true}) {
    if (!isPlaying) {
      return false;
    }
    final from = currentPiece.rotation;
    currentPiece.rotate(clockwise: clockwise);
    if (inBounds() && isFree()) {
      // always apply first kick translation to correct o piece "wobble"
      final kick =
          currentPiece.getKicks(from: from, clockwise: clockwise).first;
      if (canMove(kick)) {
        _cursor += kick;
      }
      _notify();
      return true;
    } else {
      final kicks = currentPiece.getKicks(from: from, clockwise: clockwise);
      for (final kick in kicks) {
        if (inBounds(offset: kick) && isFree(offset: kick)) {
          _cursor += kick;
          _notify();
          return true;
        }
      }
    }
    currentPiece.rotate(clockwise: !clockwise);
    return false;
  }

  void spawn() {
    _holdUsed = false;
    if (_nextPieces.length <= 3) {
      _nextPieces.addAll(nextPieceBag);
    }
    currentPiece = _nextPieces[0];
    _nextPieces.removeAt(0);
    _cursor = currentPiece.spawnOffset(x, y);
    _notify();
  }

  void merge() {
    for (final element in currentPiece.tiles) {
      _blocked.add(element + _cursor);
    }
  }

  void clearRows() {
    var clearedRows = 0;
    var blocked = List.of(_blocked);
    for (var yp = y - 1; yp >= 0; yp--) {
      final result = _blocked.where((element) => element.y == yp);
      if (result.length == x) {
        clearedRows++;
        final belowVectors = blocked.where((element) => element.y < yp);
        final aboveVectors = blocked
            .where((element) => element.y > yp)
            .map((e) => e + const Vector(0, -1));
        blocked = [...belowVectors, ...aboveVectors];
        if (animationsEnabled) {
          for (var x = 0; x < Board.x; x++) {
            final index = (Board.y - yp - 1) * Board.x + x;
            animationController[index]
              ..forward()
              ..addStatusListener((status) {
                if (status == AnimationStatus.dismissed ||
                    status == AnimationStatus.completed) {
                  _blocked
                    ..clear()
                    ..addAll(blocked);
                  _notify();
                  animationController[index].reset();
                }
              });
          }
        }
      }
    }
    if (!animationsEnabled) {
      _blocked
        ..clear()
        ..addAll(blocked);
    }
    _score += lineClearPoints(clearedRows, level);
    _clearedLines += clearedRows;
  }

  /// Menukar bidak dengan bidak simpanan. Hanya sekali per bidak; mengembalikan false bila ditolak.
  bool hold() {
    if (!isPlaying || _holdUsed) {
      return false;
    }
    final tmp = currentPiece;
    while (tmp.rotation != Rotation.zero) {
      tmp.rotate();
    }
    if (holdPiece == null) {
      holdPiece = tmp;
      spawn();
    } else {
      currentPiece = holdPiece!;
      holdPiece = tmp;
    }
    _holdUsed = true;
    _cursor = currentPiece.spawnOffset(x, y);
    _notify();
    return true;
  }

  void reset() {
    _blocked.clear();
    _clearedLines = 0;
    _score = 0;
    isNewHighScore = false;
    holdPiece = null;
    _status = GameStatus.playing;
    spawn();
  }

  /// https://harddrop.com/wiki/Top_out
  bool isBlockOut() => _blocked.where((e) => e.y == y - 1).isNotEmpty;

  // Map grid tile index to a vector.
  // ignore: unused_element
  Vector _tileVectorFromIndex(int index) {
    final xp = index % x;
    final yp = y - ((index - index % x) / x).round() - 1;
    return Vector(xp, yp);
  }

  void _notify() {
    lastMovedTime = DateTime.now().millisecondsSinceEpoch;
    notifyListeners();
  }

  bool isGhostTile(Vector v) {
    var offset = const Vector(0, -1);
    while (canMove(offset)) {
      offset += const Vector(0, -1);
    }
    return currentPiece.tiles
        .contains(v - _cursor - offset - const Vector(0, 1));
  }

  Tile _getTile(Vector vector) {
    if (isBlocked(vector)) {
      return Tile.blocked;
    } else if (isCurrentPieceTile(vector)) {
      return Tile.piece;
    } else if (isGhostTile(vector)) {
      return Tile.ghost;
    }
    return Tile.blank;
  }

  List<Tile> getTiles() => List.generate(
      Board.x * Board.y, (index) => _getTile(_tileVectorFromIndex(index)));

  KeyEventResult onKey(FocusNode node, KeyEvent event) {
    if (event is KeyUpEvent) {
      return KeyEventResult.ignored;
    }
    final key = event.logicalKey;
    final repeating = event is KeyRepeatEvent;
    if (key == LogicalKeyboardKey.arrowLeft) {
      move(const Vector(-1, 0));
    } else if (key == LogicalKeyboardKey.arrowRight) {
      move(const Vector(1, 0));
    } else if (key == LogicalKeyboardKey.arrowDown) {
      softDrop();
    } else if (repeating) {
      return KeyEventResult.handled;
    } else if (key == LogicalKeyboardKey.arrowUp) {
      hold();
    } else if (key == LogicalKeyboardKey.keyA) {
      rotate(clockwise: false);
    } else if (key == LogicalKeyboardKey.keyD) {
      rotate();
    } else if (key == LogicalKeyboardKey.space) {
      hardDrop();
    } else if (key == LogicalKeyboardKey.keyP || key == LogicalKeyboardKey.escape) {
      togglePause();
    } else if (key == LogicalKeyboardKey.keyR ||
        (key == LogicalKeyboardKey.enter && _status == GameStatus.gameOver)) {
      restart();
    } else {
      // Tombol lain (mis. F5, F12 di web) dibiarkan untuk browser.
      return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }

  void onTapUp(BuildContext context, TapUpDetails details) {
    if (!isPlaying) {
      return;
    }
    final box = context.findRenderObject() as RenderBox;
    final localOffset = box.globalToLocal(details.globalPosition);
    final x = localOffset.dx;
    final clockwise = x >= box.size.width / 2;
    rotate(clockwise: clockwise);
  }

  void onTouch(TouchAction action) {
    switch (action) {
      case TouchAction.right:
        move(const Vector(1, 0));
        break;
      case TouchAction.left:
        move(const Vector(-1, 0));
        break;
      case TouchAction.up:
        break;
      case TouchAction.down:
        softDrop();
        break;
      case TouchAction.upEnd:
        hold();
        break;
      case TouchAction.downEnd:
        hardDrop();
        break;
    }
  }
}

enum Tile { blank, blocked, piece, ghost }
