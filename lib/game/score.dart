/// Poin untuk baris yang dihapus sekaligus, mengikuti tabel Guideline
/// (https://tetris.wiki/Scoring), dikali level saat ini.
int lineClearPoints(int lines, int level) {
  const table = [0, 100, 300, 500, 800];
  return table[lines.clamp(0, 4)] * level;
}

/// Poin per petak untuk turun lembut dan hard drop.
const softDropPoints = 1;
const hardDropPoints = 2;
