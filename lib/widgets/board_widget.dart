import 'package:flutter/material.dart';

import '../game/constants.dart';
import '../game/game_controller.dart';
import '../theme/colors.dart';

class BoardWidget extends StatelessWidget {
  final GameController controller;

  const BoardWidget({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: kBoardCols / kBoardRows,
      child: AnimatedBuilder(
        animation: controller,
        builder: (_, __) => CustomPaint(
          painter: _BoardPainter(controller),
        ),
      ),
    );
  }
}

class _BoardPainter extends CustomPainter {
  final GameController ctrl;

  _BoardPainter(this.ctrl);

  @override
  void paint(Canvas canvas, Size size) {
    final cw = size.width / kBoardCols;
    final ch = size.height / kBoardRows;

    // Board background
    canvas.drawRect(
      Rect.fromLTWH(0, 0, size.width, size.height),
      Paint()..color = AppColors.boardBg,
    );

    // Empty cells
    for (int r = 0; r < kBoardRows; r++) {
      for (int c = 0; c < kBoardCols; c++) {
        _drawTile(canvas, r, c, 0, cw, ch);
      }
    }

    // Ghost piece (semi-transparent shadow)
    final ghost = ctrl.ghostPiece;
    if (ghost != null) {
      for (final cell in ghost.absoluteCells) {
        if (cell[0] >= 0 && cell[0] < kBoardRows) {
          _drawGhostTile(
              canvas, cell[0], cell[1], ctrl.currentPiece!.value, cw, ch);
        }
      }
    }

    // Settled board cells
    for (int r = 0; r < kBoardRows; r++) {
      for (int c = 0; c < kBoardCols; c++) {
        final v = ctrl.board[r][c];
        if (v != 0) _drawTile(canvas, r, c, v, cw, ch);
      }
    }

    // Falling piece
    if (ctrl.currentPiece != null) {
      for (final cell in ctrl.currentPiece!.absoluteCells) {
        if (cell[0] >= 0 && cell[0] < kBoardRows) {
          _drawTile(
              canvas, cell[0], cell[1], ctrl.currentPiece!.value, cw, ch);
        }
      }
    }

    // Paused / Game-Over overlay
    if ((ctrl.isPaused || ctrl.gameOver) && ctrl.isStarted) {
      canvas.drawRect(
        Rect.fromLTWH(0, 0, size.width, size.height),
        Paint()..color = const Color(0xCC000000),
      );
      _drawCenteredText(
        canvas,
        size,
        ctrl.gameOver ? 'GAME OVER' : 'PAUSED',
        fontSize: 28,
        color: Colors.white,
      );
      if (ctrl.gameOver) {
        _drawCenteredText(
          canvas,
          size,
          'Score: ${ctrl.score}',
          fontSize: 18,
          color: const Color(0xFFEEE4DA),
          offsetY: 44,
        );
      }
    }
  }

  // ── Tile helpers ──────────────────────────────────────────────────────────

  void _drawTile(
      Canvas canvas, int r, int c, int value, double cw, double ch) {
    const pad = 2.5;
    final rect =
        Rect.fromLTWH(c * cw + pad, r * ch + pad, cw - pad * 2, ch - pad * 2);
    final rRect = RRect.fromRectAndRadius(rect, const Radius.circular(5));

    canvas.drawRRect(rRect, Paint()..color = AppColors.tileColor(value));

    if (value > 0) _drawNumber(canvas, rect, value);
  }

  void _drawGhostTile(
      Canvas canvas, int r, int c, int value, double cw, double ch) {
    const pad = 2.5;
    final rect =
        Rect.fromLTWH(c * cw + pad, r * ch + pad, cw - pad * 2, ch - pad * 2);
    final rRect = RRect.fromRectAndRadius(rect, const Radius.circular(5));

    // Outline only with the tile color
    canvas.drawRRect(
      rRect,
      Paint()
        ..color = AppColors.tileColor(value).withAlpha(70)
        ..style = PaintingStyle.fill,
    );
    canvas.drawRRect(
      rRect,
      Paint()
        ..color = AppColors.tileColor(value).withAlpha(140)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );
  }

  void _drawNumber(Canvas canvas, Rect rect, int value) {
    final text = value.toString();
    // Shrink font for 4-digit numbers
    final double fontSize =
        value >= 1024 ? rect.width * 0.21 : value >= 100 ? rect.width * 0.27 : rect.width * 0.33;

    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: AppColors.tileTextColor(value),
          fontSize: fontSize,
          fontWeight: FontWeight.w900,
          letterSpacing: -0.5,
          height: 1,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();

    tp.paint(
      canvas,
      Offset(
        rect.left + (rect.width - tp.width) / 2,
        rect.top + (rect.height - tp.height) / 2,
      ),
    );
  }

  void _drawCenteredText(
    Canvas canvas,
    Size size,
    String text, {
    double fontSize = 24,
    Color color = Colors.white,
    double offsetY = 0,
  }) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: color,
          fontSize: fontSize,
          fontWeight: FontWeight.bold,
          letterSpacing: 1.5,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();

    tp.paint(
      canvas,
      Offset(
        (size.width - tp.width) / 2,
        (size.height - tp.height) / 2 + offsetY,
      ),
    );
  }

  @override
  bool shouldRepaint(_BoardPainter _) => true;
}
