import 'dart:math';

enum TetrominoType { I, O, T, S, Z, J, L }

// Each shape is a list of [row, col] offsets from the spawn origin.
// Spawn origin is at row=0, col=3 (top-center of the 10-wide board).
const Map<TetrominoType, List<List<List<int>>>> _kShapes = {
  TetrominoType.I: [
    [[0, 0], [0, 1], [0, 2], [0, 3]], // 0°  horizontal
    [[0, 0], [1, 0], [2, 0], [3, 0]], // 90° vertical
  ],
  TetrominoType.O: [
    [[0, 0], [0, 1], [1, 0], [1, 1]], // only one rotation
  ],
  TetrominoType.T: [
    [[0, 1], [1, 0], [1, 1], [1, 2]], // 0°   ↑
    [[0, 0], [1, 0], [1, 1], [2, 0]], // 90°  →
    [[0, 0], [0, 1], [0, 2], [1, 1]], // 180° ↓
    [[0, 1], [1, 0], [1, 1], [2, 1]], // 270° ←
  ],
  TetrominoType.S: [
    [[0, 1], [0, 2], [1, 0], [1, 1]], // 0°  horizontal
    [[0, 0], [1, 0], [1, 1], [2, 1]], // 90° vertical
  ],
  TetrominoType.Z: [
    [[0, 0], [0, 1], [1, 1], [1, 2]], // 0°  horizontal
    [[0, 1], [1, 0], [1, 1], [2, 0]], // 90° vertical
  ],
  TetrominoType.J: [
    [[0, 0], [1, 0], [1, 1], [1, 2]], // 0°   J normal
    [[0, 0], [0, 1], [1, 0], [2, 0]], // 90°
    [[0, 0], [0, 1], [0, 2], [1, 2]], // 180°
    [[0, 1], [1, 1], [2, 0], [2, 1]], // 270°
  ],
  TetrominoType.L: [
    [[0, 2], [1, 0], [1, 1], [1, 2]], // 0°   L normal
    [[0, 0], [1, 0], [2, 0], [2, 1]], // 90°
    [[0, 0], [0, 1], [0, 2], [1, 0]], // 180°
    [[0, 0], [0, 1], [1, 1], [2, 1]], // 270°
  ],
};

class Tetromino {
  final TetrominoType type;
  final int value;
  final int row;
  final int col;
  final int rotation;

  const Tetromino({
    required this.type,
    required this.value,
    this.row = 0,
    this.col = 3,
    this.rotation = 0,
  });

  List<List<int>> get shape {
    final shapes = _kShapes[type]!;
    return shapes[rotation % shapes.length];
  }

  int get rotationCount => _kShapes[type]!.length;

  /// Returns absolute [row, col] positions on the board.
  List<List<int>> get absoluteCells =>
      shape.map((c) => [row + c[0], col + c[1]]).toList();

  Tetromino copyWith({int? row, int? col, int? rotation}) => Tetromino(
        type: type,
        value: value,
        row: row ?? this.row,
        col: col ?? this.col,
        rotation: rotation ?? this.rotation,
      );

  static final _rng = Random();

  // Weighted values: 2 is most common, higher numbers are rare
  static const _values = [2, 2, 2, 2, 4, 4, 4, 8, 8, 16];

  static Tetromino random() {
    final type =
        TetrominoType.values[_rng.nextInt(TetrominoType.values.length)];
    final value = _values[_rng.nextInt(_values.length)];
    return Tetromino(type: type, value: value, row: 0, col: 3);
  }
}
