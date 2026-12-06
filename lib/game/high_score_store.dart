import 'package:shared_preferences/shared_preferences.dart';

/// Tempat menyimpan skor tertinggi di antara sesi permainan.
abstract class HighScoreStore {
  Future<int> load();

  Future<void> save(int score);
}

class PrefsHighScoreStore implements HighScoreStore {
  static const _key = 'high_score';

  @override
  Future<int> load() async => (await SharedPreferences.getInstance()).getInt(_key) ?? 0;

  @override
  Future<void> save(int score) async => (await SharedPreferences.getInstance()).setInt(_key, score);
}

class MemoryHighScoreStore implements HighScoreStore {
  int _score;

  MemoryHighScoreStore([this._score = 0]);

  @override
  Future<int> load() async => _score;

  @override
  Future<void> save(int score) async => _score = score;
}
