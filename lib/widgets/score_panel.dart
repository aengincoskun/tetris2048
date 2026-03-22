import 'package:flutter/material.dart';

import '../game/game_controller.dart';
import '../theme/colors.dart';

class ScorePanel extends StatelessWidget {
  final GameController controller;

  const ScorePanel({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (_, __) {
        return Column(
          children: [
            Row(
              children: [
                Expanded(
                    child: _ScoreCard(
                        label: 'SCORE', value: controller.score.toString())),
                const SizedBox(width: 8),
                Expanded(
                    child: _ScoreCard(
                        label: 'BEST', value: controller.highScore.toString())),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                    child: _ScoreCard(
                        label: 'LEVEL', value: controller.level.toString())),
                const SizedBox(width: 8),
                Expanded(
                    child: _ScoreCard(
                        label: 'LINES',
                        value: controller.linesCleared.toString())),
              ],
            ),
            if (controller.maxTile >= 128) ...[
              const SizedBox(height: 8),
              _MaxTileCard(value: controller.maxTile),
            ],
          ],
        );
      },
    );
  }
}

class _ScoreCard extends StatelessWidget {
  final String label;
  final String value;

  const _ScoreCard({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.panelBg,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: const TextStyle(
              color: AppColors.labelText,
              fontSize: 10,
              fontWeight: FontWeight.bold,
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}

class _MaxTileCard extends StatelessWidget {
  final int value;

  const _MaxTileCard({required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.tileColor(value),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Column(
        children: [
          Text(
            'BEST TILE',
            style: TextStyle(
              color: AppColors.tileTextColor(value).withAlpha(180),
              fontSize: 10,
              fontWeight: FontWeight.bold,
              letterSpacing: 1.2,
            ),
          ),
          Text(
            value.toString(),
            style: TextStyle(
              color: AppColors.tileTextColor(value),
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}
