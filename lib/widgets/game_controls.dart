import 'package:flutter/material.dart';

import '../game/game_controller.dart';
import '../theme/colors.dart';

/// On-screen touch controls displayed on narrow (mobile) layouts.
class GameControls extends StatelessWidget {
  final GameController controller;

  const GameControls({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.background,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _CtrlBtn(
            icon: Icons.chevron_left_rounded,
            label: 'Left',
            size: 52,
            onPressed: controller.moveLeft,
          ),
          _CtrlBtn(
            icon: Icons.rotate_right_rounded,
            label: 'Rotate',
            size: 48,
            onPressed: controller.rotate,
          ),
          _CtrlBtn(
            icon: Icons.keyboard_double_arrow_down_rounded,
            label: 'Drop',
            size: 52,
            onPressed: controller.hardDrop,
            highlight: true,
          ),
          _CtrlBtn(
            icon: Icons.keyboard_arrow_down_rounded,
            label: 'Down',
            size: 48,
            onPressed: controller.softDrop,
          ),
          _CtrlBtn(
            icon: Icons.chevron_right_rounded,
            label: 'Right',
            size: 52,
            onPressed: controller.moveRight,
          ),
        ],
      ),
    );
  }
}

class _CtrlBtn extends StatelessWidget {
  final IconData icon;
  final String label;
  final double size;
  final VoidCallback onPressed;
  final bool highlight;

  const _CtrlBtn({
    required this.icon,
    required this.label,
    required this.size,
    required this.onPressed,
    this.highlight = false,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => onPressed(),
      // Allow holding for repeated moves
      onLongPressMoveUpdate: (_) => onPressed(),
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: highlight ? AppColors.accent : AppColors.panelBg,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(
          icon,
          color: highlight ? Colors.white : AppColors.labelText,
          size: size * 0.52,
        ),
      ),
    );
  }
}
