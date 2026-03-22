import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'constants.dart';
import 'tetromino.dart';

class GameController extends ChangeNotifier {
  // ── Board state ────────────────────────────────────────────────────────────
  List<List<int>> board =
      List.generate(kBoardRows, (_) => List.filled(kBoardCols, 0));

  Tetromino? currentPiece;
  Tetromino? nextPiece;

  // ── Stats ──────────────────────────────────────────────────────────────────
  int _score = 0;
  int _highScore = 0;
  int _level = 1;
  int _linesCleared = 0;
  int _maxTile = 2;

  int get score => _score;
  int get highScore => _highScore;
  int get level => _level;
  int get linesCleared => _linesCleared;
  int get maxTile => _maxTile;

  // ── Game state ─────────────────────────────────────────────────────────────
  bool _gameOver = false;
  bool _isPaused = false;
  bool _isStarted = false;

  bool get gameOver => _gameOver;
  bool get isPaused => _isPaused;
  bool get isStarted => _isStarted;

  Timer? _dropTimer;

  int get _dropInterval => max(120, 850 - (_level - 1) * 75);

  // ── Public API ─────────────────────────────────────────────────────────────

  void startGame() {
    _dropTimer?.cancel();
    board = List.generate(kBoardRows, (_) => List.filled(kBoardCols, 0));
    _score = 0;
    _level = 1;
    _linesCleared = 0;
    _maxTile = 2;
    _gameOver = false;
    _isPaused = false;
    _isStarted = true;
    currentPiece = Tetromino.random();
    nextPiece = Tetromino.random();
    _startTimer();
    notifyListeners();
  }

  void togglePause() {
    if (!_isStarted || _gameOver) return;
    _isPaused = !_isPaused;
    if (!_isPaused) _startTimer();
    notifyListeners();
  }

  void moveLeft() {
    if (!_canControl) return;
    _tryMove(currentPiece!.copyWith(col: currentPiece!.col - 1));
  }

  void moveRight() {
    if (!_canControl) return;
    _tryMove(currentPiece!.copyWith(col: currentPiece!.col + 1));
  }

  void rotate() {
    if (!_canControl) return;
    final p = currentPiece!;
    final rotated =
        p.copyWith(rotation: (p.rotation + 1) % p.rotationCount);

    if (_isValid(rotated)) {
      currentPiece = rotated;
    } else if (_isValid(rotated.copyWith(col: rotated.col - 1))) {
      currentPiece = rotated.copyWith(col: rotated.col - 1); // wall-kick left
    } else if (_isValid(rotated.copyWith(col: rotated.col + 1))) {
      currentPiece = rotated.copyWith(col: rotated.col + 1); // wall-kick right
    } else if (_isValid(rotated.copyWith(col: rotated.col - 2))) {
      currentPiece = rotated.copyWith(col: rotated.col - 2); // I-piece kick
    } else if (_isValid(rotated.copyWith(col: rotated.col + 2))) {
      currentPiece = rotated.copyWith(col: rotated.col + 2); // I-piece kick
    }
    notifyListeners();
  }

  void softDrop() {
    if (!_canControl) return;
    final next = currentPiece!.copyWith(row: currentPiece!.row + 1);
    if (_isValid(next)) {
      currentPiece = next;
      _score += 1;
      notifyListeners();
    } else {
      _landPiece();
    }
  }

  void hardDrop() {
    if (!_canControl) return;
    int dropped = 0;
    while (true) {
      final next = currentPiece!.copyWith(row: currentPiece!.row + 1);
      if (_isValid(next)) {
        currentPiece = next;
        dropped++;
      } else {
        break;
      }
    }
    _score += dropped * 2;
    _landPiece();
  }

  /// Returns the ghost (shadow) piece showing where the current piece will land.
  Tetromino? get ghostPiece {
    if (currentPiece == null || _gameOver) return null;
    var ghost = currentPiece!;
    while (true) {
      final next = ghost.copyWith(row: ghost.row + 1);
      if (_isValid(next)) {
        ghost = next;
      } else {
        break;
      }
    }
    return ghost.row > currentPiece!.row ? ghost : null;
  }

  void handleKeyEvent(KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) return;
    switch (event.logicalKey) {
      case LogicalKeyboardKey.arrowLeft:
      case LogicalKeyboardKey.keyA:
        moveLeft();
      case LogicalKeyboardKey.arrowRight:
      case LogicalKeyboardKey.keyD:
        moveRight();
      case LogicalKeyboardKey.arrowUp:
      case LogicalKeyboardKey.keyW:
        if (event is KeyDownEvent) rotate();
      case LogicalKeyboardKey.arrowDown:
      case LogicalKeyboardKey.keyS:
        softDrop();
      case LogicalKeyboardKey.space:
        if (event is KeyDownEvent) hardDrop();
      case LogicalKeyboardKey.keyP:
      case LogicalKeyboardKey.escape:
        if (event is KeyDownEvent) togglePause();
    }
  }

  // ── Internal ───────────────────────────────────────────────────────────────

  bool get _canControl =>
      _isStarted && !_gameOver && !_isPaused && currentPiece != null;

  void _startTimer() {
    _dropTimer?.cancel();
    _dropTimer = Timer.periodic(
      Duration(milliseconds: _dropInterval),
      (_) {
        if (!_gameOver && !_isPaused) _tick();
      },
    );
  }

  void _tryMove(Tetromino moved) {
    if (_isValid(moved)) {
      currentPiece = moved;
      notifyListeners();
    }
  }

  bool _isValid(Tetromino piece) {
    for (final cell in piece.absoluteCells) {
      final r = cell[0];
      final c = cell[1];
      if (r >= kBoardRows || c < 0 || c >= kBoardCols) return false;
      if (r >= 0 && board[r][c] != 0) return false;
    }
    return true;
  }

  void _tick() {
    if (currentPiece == null) return;
    final next = currentPiece!.copyWith(row: currentPiece!.row + 1);
    if (_isValid(next)) {
      currentPiece = next;
      notifyListeners();
    } else {
      _landPiece();
    }
  }

  void _landPiece() {
    if (currentPiece == null) return;

    // Place cells onto the board
    bool aboveBoard = false;
    for (final cell in currentPiece!.absoluteCells) {
      if (cell[0] < 0) {
        aboveBoard = true;
      } else {
        board[cell[0]][cell[1]] = currentPiece!.value;
      }
    }

    if (aboveBoard) {
      _triggerGameOver();
      return;
    }

    // Birleştirme yalnızca tamamlanan satır oluşunca tetiklenir.
    // Blok yerleştikten sonra önce dolu satırları temizle,
    // ardından kalan tabloda birleştirme + yerçekimi uygula.
    final cleared = _clearFullRows();
    if (cleared > 0) {
      _applyGravity();
      _processMerges();
      _applyGravity();
    }

    // Spawn next piece
    currentPiece = nextPiece;
    nextPiece = Tetromino.random();

    if (currentPiece != null && !_isValid(currentPiece!)) {
      _triggerGameOver();
      return;
    }

    notifyListeners();
  }

  void _triggerGameOver() {
    _gameOver = true;
    _dropTimer?.cancel();
    if (_score > _highScore) _highScore = _score;
    notifyListeners();
  }

  /// Repeatedly find adjacent pairs of equal-valued cells and merge them.
  /// Horizontal: left cell → right cell absorbs and doubles.
  /// Vertical: top cell → bottom cell absorbs and doubles.
  void _processMerges() {
    bool anyMerge = true;
    while (anyMerge) {
      anyMerge = false;

      // Horizontal pass: scan left → right
      for (int r = kBoardRows - 1; r >= 0; r--) {
        for (int c = 0; c < kBoardCols - 1; c++) {
          if (board[r][c] != 0 && board[r][c] == board[r][c + 1]) {
            final val = board[r][c] * 2;
            board[r][c + 1] = val;
            // Kaynak hücre silinmez — sadece tamamlanan satırdaki hücreler ekrandan kalkar
            _addMergeScore(val);
            anyMerge = true;
          }
        }
      }

      // Vertical pass: scan top → bottom
      for (int r = 0; r < kBoardRows - 1; r++) {
        for (int c = 0; c < kBoardCols; c++) {
          if (board[r][c] != 0 && board[r][c] == board[r + 1][c]) {
            final val = board[r][c] * 2;
            board[r + 1][c] = val;
            // Kaynak hücre silinmez — sadece tamamlanan satırdaki hücreler ekrandan kalkar
            _addMergeScore(val);
            anyMerge = true;
          }
        }
      }
    }
  }

  void _addMergeScore(int mergedValue) {
    _score += mergedValue;
    if (mergedValue > _maxTile) _maxTile = mergedValue;
  }

  /// Pull all non-zero cells downward within each column (standard Tetris gravity).
  void _applyGravity() {
    for (int c = 0; c < kBoardCols; c++) {
      final col = <int>[];
      for (int r = 0; r < kBoardRows; r++) {
        if (board[r][c] != 0) col.add(board[r][c]);
      }
      for (int r = 0; r < kBoardRows; r++) {
        final idx = r - (kBoardRows - col.length);
        board[r][c] = idx >= 0 ? col[idx] : 0;
      }
    }
  }

  int _clearFullRows() {
    int cleared = 0;
    final newBoard = <List<int>>[];
    for (int r = 0; r < kBoardRows; r++) {
      if (board[r].every((v) => v != 0)) {
        cleared++;
      } else {
        newBoard.add(List<int>.from(board[r]));
      }
    }
    if (cleared > 0) {
      while (newBoard.length < kBoardRows) {
        newBoard.insert(0, List.filled(kBoardCols, 0));
      }
      board = newBoard;
      _linesCleared += cleared;
      const rowBonus = [0, 100, 300, 500, 800];
      _score += rowBonus[min(cleared, 4)] * _level;
      _level = (_linesCleared ~/ 10) + 1;
      if (_level > 15) _level = 15;
      _startTimer(); // adjust speed
    }
    return cleared;
  }

  @override
  void dispose() {
    _dropTimer?.cancel();
    super.dispose();
  }
}
