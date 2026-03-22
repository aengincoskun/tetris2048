import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../game/game_controller.dart';
import '../theme/colors.dart';
import '../widgets/board_widget.dart';
import '../widgets/game_controls.dart';
import '../widgets/next_piece_widget.dart';
import '../widgets/score_panel.dart';

class GameScreen extends StatefulWidget {
  const GameScreen({super.key});

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  late final GameController _ctrl;
  final FocusNode _focusNode = FocusNode();

  // Swipe detection
  Offset? _dragStart;
  DateTime? _dragStartTime;

  @override
  void initState() {
    super.initState();
    _ctrl = GameController();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  // ── Input ──────────────────────────────────────────────────────────────────

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    _ctrl.handleKeyEvent(event);
    return KeyEventResult.handled;
  }

  void _onPanStart(DragStartDetails d) {
    _dragStart = d.globalPosition;
    _dragStartTime = DateTime.now();
  }

  void _onPanEnd(DragEndDetails d) {
    if (_dragStart == null) return;

    final vx = d.velocity.pixelsPerSecond.dx;
    final vy = d.velocity.pixelsPerSecond.dy;
    final elapsed =
        DateTime.now().difference(_dragStartTime!).inMilliseconds;

    // Distinguish swipe direction by velocity
    if (vx.abs() > vy.abs()) {
      if (vx > 200) _ctrl.moveRight();
      if (vx < -200) _ctrl.moveLeft();
    } else {
      if (vy < -400 && elapsed < 400) _ctrl.rotate(); // swipe up = rotate
      if (vy > 600) _ctrl.hardDrop(); // fast swipe down = hard drop
      if (vy > 150 && elapsed > 400) _ctrl.softDrop(); // slow drag down
    }
    _dragStart = null;
  }

  void _onTap() => _ctrl.rotate();

  // ── Build ──────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Focus(
      focusNode: _focusNode,
      onKeyEvent: _onKey,
      autofocus: true,
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
          child: AnimatedBuilder(
            animation: _ctrl,
            builder: (context, _) {
              return LayoutBuilder(
                builder: (context, constraints) {
                  final wide = constraints.maxWidth >= 620;
                  return wide
                      ? _wideLayout(context, constraints)
                      : _narrowLayout(context, constraints);
                },
              );
            },
          ),
        ),
      ),
    );
  }

  // ── Wide layout (tablet / web / desktop) ──────────────────────────────────

  Widget _wideLayout(BuildContext context, BoxConstraints constraints) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Board
        Expanded(
          flex: 3,
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: _boardArea(),
            ),
          ),
        ),
        // Side panel
        SizedBox(
          width: 200,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(0, 24, 20, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _title(fontSize: 22),
                const SizedBox(height: 20),
                ScorePanel(controller: _ctrl),
                const SizedBox(height: 20),
                NextPieceWidget(controller: _ctrl),
                const Spacer(),
                _actionButton(),
                const SizedBox(height: 8),
                if (_ctrl.isStarted && !_ctrl.gameOver) _pauseButton(),
                const SizedBox(height: 16),
                _keyboardHint(),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // ── Narrow layout (phone) ─────────────────────────────────────────────────

  Widget _narrowLayout(BuildContext context, BoxConstraints constraints) {
    return Column(
      children: [
        // Header bar
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          child: Row(
            children: [
              Expanded(child: _miniScoreCard('SCORE', _ctrl.score.toString())),
              const SizedBox(width: 8),
              _title(fontSize: 18),
              const SizedBox(width: 8),
              Expanded(child: _miniScoreCard('BEST', _ctrl.highScore.toString())),
            ],
          ),
        ),
        // Board + mini side panel
        Expanded(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: _boardArea()),
              SizedBox(
                width: 88,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
                  child: Column(
                    children: [
                      NextPieceWidget(controller: _ctrl, small: true),
                      const SizedBox(height: 10),
                      _miniScoreCard('LEVEL', _ctrl.level.toString()),
                      const SizedBox(height: 6),
                      _miniScoreCard('LINES', _ctrl.linesCleared.toString()),
                      const Spacer(),
                      SizedBox(
                        width: double.infinity,
                        child: _actionButton(compact: true),
                      ),
                      const SizedBox(height: 6),
                      if (_ctrl.isStarted && !_ctrl.gameOver)
                        SizedBox(
                          width: double.infinity,
                          child: _pauseButton(compact: true),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        // On-screen controls
        GameControls(controller: _ctrl),
      ],
    );
  }

  // ── Shared widgets ─────────────────────────────────────────────────────────

  Widget _boardArea() {
    return GestureDetector(
      onTap: _onTap,
      onPanStart: _onPanStart,
      onPanEnd: _onPanEnd,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: BoardWidget(controller: _ctrl),
      ),
    );
  }

  Widget _title({double fontSize = 20}) {
    return Text.rich(
      TextSpan(children: [
        TextSpan(
          text: 'Tetris',
          style: TextStyle(
            color: AppColors.accent,
            fontSize: fontSize,
            fontWeight: FontWeight.w900,
          ),
        ),
        TextSpan(
          text: ' × ',
          style: TextStyle(
            color: AppColors.titleBrown,
            fontSize: fontSize * 0.8,
            fontWeight: FontWeight.w400,
          ),
        ),
        TextSpan(
          text: '2048',
          style: TextStyle(
            color: const Color(0xFFEDC22E),
            fontSize: fontSize,
            fontWeight: FontWeight.w900,
          ),
        ),
      ]),
      textAlign: TextAlign.center,
    );
  }

  Widget _miniScoreCard(String label, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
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
              fontSize: 9,
              fontWeight: FontWeight.bold,
              letterSpacing: 1,
            ),
          ),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 15,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _actionButton({bool compact = false}) {
    final label =
        (_ctrl.isStarted && !_ctrl.gameOver) ? 'RESTART' : 'START';
    return ElevatedButton(
      onPressed: _ctrl.startGame,
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.accent,
        foregroundColor: Colors.white,
        padding: EdgeInsets.symmetric(vertical: compact ? 8 : 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        elevation: 0,
      ),
      child: Text(
        label,
        style: TextStyle(
          fontWeight: FontWeight.bold,
          fontSize: compact ? 11 : 13,
          letterSpacing: 1,
        ),
      ),
    );
  }

  Widget _pauseButton({bool compact = false}) {
    return OutlinedButton(
      onPressed: _ctrl.togglePause,
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.accent,
        side: const BorderSide(color: AppColors.accent),
        padding: EdgeInsets.symmetric(vertical: compact ? 8 : 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
      child: Text(
        _ctrl.isPaused ? 'RESUME' : 'PAUSE',
        style: TextStyle(
          fontWeight: FontWeight.bold,
          fontSize: compact ? 11 : 13,
          letterSpacing: 1,
        ),
      ),
    );
  }

  Widget _keyboardHint() {
    const style = TextStyle(
      color: AppColors.titleBrown,
      fontSize: 10,
      height: 1.6,
    );
    return const Text(
      '← → Move   ↑ Rotate\n↓ Soft drop   Space Hard drop\nP / Esc  Pause',
      style: style,
      textAlign: TextAlign.center,
    );
  }
}
