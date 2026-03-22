import 'dart:math';

import 'package:flutter/material.dart';

import '../game/game_controller.dart';
import '../game/tetromino.dart';
import '../theme/colors.dart';

class NextPieceWidget extends StatelessWidget {
  final GameController controller;
  final bool small;

  const NextPieceWidget({
    super.key,
    required this.controller,
    this.small = false,
  });

  @override
  Widget build(BuildContext context) {
    final boxSize = small ? 72.0 : 100.0;

    return AnimatedBuilder(
      animation: controller,
      builder: (_, __) {
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'NEXT',
              style: TextStyle(
                color: AppColors.titleBrown,
                fontSize: small ? 10 : 12,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.5,
              ),
            ),
            const SizedBox(height: 6),
            Container(
              width: boxSize,
              height: boxSize,
              decoration: BoxDecoration(
                color: AppColors.panelBg,
                borderRadius: BorderRadius.circular(6),
              ),
              child: controller.nextPiece == null
                  ? const SizedBox()
                  : CustomPaint(
                      painter: _NextPiecePainter(controller.nextPiece!),
                    ),
            ),
          ],
        );
      },
    );
  }
}

class _NextPiecePainter extends CustomPainter {
  final Tetromino piece;

  _NextPiecePainter(this.piece);

  @override
  void paint(Canvas canvas, Size size) {
    final cells = piece.shape;
    if (cells.isEmpty) return;

    // Bounding box of the shape
    int minR = 99, maxR = -1, minC = 99, maxC = -1;
    for (final c in cells) {
      if (c[0] < minR) minR = c[0];
      if (c[0] > maxR) maxR = c[0];
      if (c[1] < minC) minC = c[1];
      if (c[1] > maxC) maxC = c[1];
    }
    final rows = maxR - minR + 1;
    final cols = maxC - minC + 1;

    final tileSize = min(size.width / (cols + 2), size.height / (rows + 2));
    final offsetX = (size.width - cols * tileSize) / 2;
    final offsetY = (size.height - rows * tileSize) / 2;

    for (final cell in cells) {
      final r = cell[0] - minR;
      final c = cell[1] - minC;
      const pad = 2.0;
      final rect = Rect.fromLTWH(
        offsetX + c * tileSize + pad,
        offsetY + r * tileSize + pad,
        tileSize - pad * 2,
        tileSize - pad * 2,
      );
      final rRect = RRect.fromRectAndRadius(rect, const Radius.circular(4));
      canvas.drawRRect(
          rRect, Paint()..color = AppColors.tileColor(piece.value));

      // Number
      final text = piece.value.toString();
      final fontSize = tileSize * 0.32;
      final tp = TextPainter(
        text: TextSpan(
          text: text,
          style: TextStyle(
            color: AppColors.tileTextColor(piece.value),
            fontSize: fontSize,
            fontWeight: FontWeight.w900,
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
  }

  @override
  bool shouldRepaint(_NextPiecePainter old) => old.piece != piece;
}
