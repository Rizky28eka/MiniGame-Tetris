# Tetris — Flutter

[![Flutter](https://img.shields.io/badge/Flutter-02569B?style=flat-square&logo=flutter&logoColor=white)](https://flutter.dev) [![Dart](https://img.shields.io/badge/Dart-0175C2?style=flat-square&logo=dart&logoColor=white)](https://dart.dev)

A Tetris game built with **Flutter** for the web, Android and iOS. It plays with Guideline rules (Super Rotation System, 7-bag, hold, ghost piece), keeps score, and remembers your best score.

**Play it:** [rizky28eka.github.io/MiniGame-Tetris](https://rizky28eka.github.io/MiniGame-Tetris/)

| Playing | Paused | Game over |
|---|---|---|
| <img src="docs/screenshots/playing.jpg" alt="Playing" width="240" /> | <img src="docs/screenshots/paused.jpg" alt="Paused" width="240" /> | <img src="docs/screenshots/game-over.jpg" alt="Game over" width="240" /> |

## Table of contents

- [Features](#features)
- [Controls](#controls)
- [Scoring](#scoring)
- [Architecture](#architecture)
- [Getting started](#getting-started)
- [Testing](#testing)
- [Known limits](#known-limits)

## Features

- **Super Rotation System:** wall kicks and floor kicks, in both rotation directions.
- **7-bag generator:** every piece appears once in each cycle of seven.
- **Ghost piece**, **hold** (once per piece) and a three-piece **next** queue.
- **Levels:** gravity speeds up every 10 lines, using the Game Boy frame table.
- **Score, pause and game over,** with a best score saved on the device (browser storage on the web).
- **Line-clear animation** that can be switched off.

## Controls

| Action | Keyboard | Touch |
|---|---|---|
| Move | Left, Right | Swipe left or right |
| Soft drop | Down | Swipe down |
| Hard drop | Space | Fast swipe down |
| Rotate | D clockwise, A counter-clockwise | Tap the right or left half |
| Hold | Up | Fast swipe up |
| Pause | P or Esc | Pause button |
| Restart | R, or Enter after game over | Play again button |

## Scoring

| Lines cleared at once | Points |
|---|---|
| 1 / 2 / 3 / 4 | 100 / 300 / 500 / 800, times the current level |

Soft drop adds 1 point per cell and hard drop adds 2 points per cell.

## Architecture

```mermaid
flowchart LR
    I["Keyboard and touch"] --> B["Board<br/>ChangeNotifier"]
    B --> P["Piece<br/>rotation and kick tables"]
    B --> S["High score store"]
    B -- "Provider" --> V["Widgets<br/>board, panels, overlay"]
```

| File | Responsibility |
|---|---|
| `lib/game/board.dart` | Game state: grid, current piece, gravity, locking, line clears, score and status |
| `lib/game/piece.dart` | Shapes, the 7-bag generator, rotation and SRS kick data |
| `lib/game/score.dart` | Points for line clears and drops |
| `lib/game/level.dart` | Level from cleared lines, and gravity speed |
| `lib/game/high_score_store.dart` | Saved best score (`shared_preferences`) |
| `lib/game/touch.dart` | Swipe and tap detection |
| `lib/game/tetris.dart` | Widgets |

## Getting started

Requirements: Flutter 3.44 (the version it is developed and tested with).

```bash
git clone https://github.com/Rizky28eka/MiniGame-Tetris.git
cd MiniGame-Tetris
flutter pub get
flutter run -d chrome     # or any connected device
```

Build the web version the way the live site is built:

```bash
flutter build web --release --base-href /MiniGame-Tetris/
```

## Testing

```bash
flutter analyze
flutter test
```

The tests cover the 7-bag, rotation and wall kicks, line clears and scoring, hold, pause, game over, the saved best score, and the on-screen panels and overlays.

## Known limits

- Desktop builds (Windows, macOS, Linux) are not included.
- No sound, no marathon or sprint modes, and no online leaderboard.
- Lock delay is a fixed one second, and it resets on every move without a limit.
- Touch controls and the iOS and Android builds were not re-tested after the latest changes; the web version was played in a browser.

## License

MIT. See [LICENSE](LICENSE).
