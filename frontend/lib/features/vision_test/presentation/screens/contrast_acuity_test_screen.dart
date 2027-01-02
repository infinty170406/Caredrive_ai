import 'package:caredrive_ai/l10n/app_localizations.dart';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../domain/entities/test_entities.dart';
import '../providers/fatigue_provider.dart';
import 'reading_speed_test_screen.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/widgets/caredrive_button.dart';
import '../../../../core/widgets/desktop_adaptive_scaffold.dart';
enum LandoltDirection { up, down, left, right }

class ContrastAcuityTestScreen extends ConsumerStatefulWidget {
  final CffResult cffResult;

  const ContrastAcuityTestScreen({super.key, required this.cffResult});

  @override
  ConsumerState<ContrastAcuityTestScreen> createState() =>
      _ContrastAcuityTestScreenState();
}

class _ContrastAcuityTestScreenState
    extends ConsumerState<ContrastAcuityTestScreen> {
  static const List<double> _contrastLevels = [1.0, 0.5, 0.25, 0.10, 0.05];
  int _currentLevelIndex = 0;

  LandoltDirection _currentDirection = LandoltDirection.right;
  final Stopwatch _stopwatch = Stopwatch();
  final List<int> _reactionTimesMs = [];
  int _errorsCount = 0;
  double _minContrastSeen = 1.0;

  bool _isTestFinished = false;

  @override
  void initState() {
    super.initState();
    _startNextStimulus();
  }

  void _startNextStimulus() {
    if (_currentLevelIndex >= _contrastLevels.length) {
      _finishTest();
      return;
    }

    final random = math.Random();
    _currentDirection = LandoltDirection.values[random.nextInt(4)];
    _stopwatch.reset();
    _stopwatch.start();
    setState(() {});
  }

  void _userAnswer(LandoltDirection answer) {
    _stopwatch.stop();
    final elapsedMs = _stopwatch.elapsedMilliseconds;
    _reactionTimesMs.add(elapsedMs);

    if (answer == _currentDirection) {
      _minContrastSeen = _contrastLevels[_currentLevelIndex];
    } else {
      _errorsCount++;
    }

    _currentLevelIndex++;
    _startNextStimulus();
  }

  void _finishTest() {
    setState(() {
      _isTestFinished = true;
    });
  }

  void _proceedToReadingTest() {
    final meanReaction = _reactionTimesMs.isEmpty
        ? 0.0
        : _reactionTimesMs.fold(0, (a, b) => a + b) / _reactionTimesMs.length;

    final contrastResult = ContrastSensitivityResult(
      minContrastPercentage: _minContrastSeen * 100,
      meanReactionTimeMs: meanReaction,
      totalErrors: _errorsCount,
      totalTrials: _contrastLevels.length,
    );

    // Enregistrer le résultat de l'Étape 2 dans le provider
    ref.read(fatigueProvider.notifier).setContrastResult(contrastResult);

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => ReadingSpeedTestScreen(
          cffResult: widget.cffResult,
          contrastResult: contrastResult,
        ),
      ),
    );
  }

  double _getRotationAngle(LandoltDirection dir) {
    switch (dir) {
      case LandoltDirection.right:
        return 0;
      case LandoltDirection.down:
        return math.pi / 2;
      case LandoltDirection.left:
        return math.pi;
      case LandoltDirection.up:
        return 3 * math.pi / 2;
    }
  }

  @override
  Widget build(BuildContext context) {
    final double contrastRatio = _currentLevelIndex < _contrastLevels.length
        ? _contrastLevels[_currentLevelIndex]
        : 0.05;

    return Focus(
      autofocus: true,
      onKeyEvent: (node, event) {
        if (event is! KeyDownEvent) return KeyEventResult.ignored;
        final key = event.logicalKey;

        if (_isTestFinished) {
          if (key == LogicalKeyboardKey.enter ||
              key == LogicalKeyboardKey.space) {
            _proceedToReadingTest();
            return KeyEventResult.handled;
          }
          return KeyEventResult.ignored;
        }

        if (key == LogicalKeyboardKey.arrowUp) {
          _userAnswer(LandoltDirection.up);
          return KeyEventResult.handled;
        }
        if (key == LogicalKeyboardKey.arrowDown) {
          _userAnswer(LandoltDirection.down);
          return KeyEventResult.handled;
        }
        if (key == LogicalKeyboardKey.arrowLeft) {
          _userAnswer(LandoltDirection.left);
          return KeyEventResult.handled;
        }
        if (key == LogicalKeyboardKey.arrowRight) {
          _userAnswer(LandoltDirection.right);
          return KeyEventResult.handled;
        }

        return KeyEventResult.ignored;
      },
      child: Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppColors.primaryNavy),
          onPressed: () => context.go('/dashboard'),
        ),
        title: Row(
          children: [
            Image.asset('assets/images/logo.png', height: 30, fit: BoxFit.contain),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                AppLocalizations.of(context)!.contrasteLandolt,
                overflow: TextOverflow.ellipsis,
                maxLines: 1,
                style: const TextStyle(
                  fontFamily: 'Poppins',
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                  color: AppColors.primaryNavy,
                ),
              ),
            ),
          ],
        ),
      ),
      body: SafeArea(
        child: DesktopCenteredContent(
          maxWidth: 720,
          child: Padding(
            padding: const EdgeInsets.all(20.0),
            child: Column(
            children: [
              // Step Indicator Badge
              Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: AppColors.primaryNavy.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.contrast_rounded, size: 16, color: AppColors.primaryNavy),
                    SizedBox(width: 6),
                    Text(
                      'Étape 2/3 • Sensibilité au Contraste (Landolt)',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: AppColors.primaryNavy,
                        fontFamily: 'Poppins',
                      ),
                    ),
                  ],
                ),
              ),

              // Progress Bar
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.primaryNavy.withValues(alpha: 0.12)),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primaryNavy.withValues(alpha: 0.05),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Niveau ${_currentLevelIndex + 1} / ${_contrastLevels.length}',
                      style: const TextStyle(
                        color: AppColors.primaryNavy,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        fontFamily: 'Poppins',
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: AppColors.primaryContainer,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        'Contraste : ${(contrastRatio * 100).toInt()}%',
                        style: const TextStyle(
                          color: AppColors.primaryNavy,
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Indiquez la direction de l\'ouverture de l\'anneau de Landolt le plus rapidement possible.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppColors.textDark,
                  fontSize: 14,
                  height: 1.4,
                ),
              ),
              const Spacer(),

              // Dark Optometric Canvas Box for Landolt Stimulus
              if (!_isTestFinished)
                Flexible(
                  child: Container(
                    width: double.infinity,
                    constraints: const BoxConstraints(
                      minHeight: 150,
                      maxHeight: 240,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFF0F172A),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: AppColors.primaryNavy.withValues(alpha: 0.3)),
                      boxShadow: const [
                        BoxShadow(
                          color: Colors.black26,
                          blurRadius: 12,
                          offset: Offset(0, 6),
                        ),
                      ],
                    ),
                    child: Center(
                      child: Transform.rotate(
                        angle: _getRotationAngle(_currentDirection),
                        child: CustomPaint(
                          size: const Size(110, 110),
                          painter: _LandoltRingPainter(
                            color: Colors.white.withValues(alpha: contrastRatio),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),

              const SizedBox(height: 16),

              // Directional Controls (Up, Down, Left, Right)
              if (!_isTestFinished)
                Column(
                  children: [
                    IconButton(
                      iconSize: 52,
                      padding: EdgeInsets.zero,
                      icon: const Icon(Icons.arrow_circle_up_rounded, color: AppColors.primaryNavy),
                      onPressed: () => _userAnswer(LandoltDirection.up),
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        IconButton(
                          iconSize: 52,
                          padding: EdgeInsets.zero,
                          icon: const Icon(Icons.arrow_circle_left_rounded, color: AppColors.primaryNavy),
                          onPressed: () => _userAnswer(LandoltDirection.left),
                        ),
                        const SizedBox(width: 52),
                        IconButton(
                          iconSize: 52,
                          padding: EdgeInsets.zero,
                          icon: const Icon(Icons.arrow_circle_right_rounded, color: AppColors.primaryNavy),
                          onPressed: () => _userAnswer(LandoltDirection.right),
                        ),
                      ],
                    ),
                    IconButton(
                      iconSize: 52,
                      padding: EdgeInsets.zero,
                      icon: const Icon(Icons.arrow_circle_down_rounded, color: AppColors.primaryNavy),
                      onPressed: () => _userAnswer(LandoltDirection.down),
                    ),
                  ],
                ),

              if (_isTestFinished)
                Column(
                  children: [
                    const Icon(Icons.check_circle_rounded, color: AppColors.success, size: 64),
                    const SizedBox(height: 12),
                    Text(
                      'Contraste min perçu : ${(_minContrastSeen * 100).toInt()}%',
                      style: const TextStyle(
                        color: AppColors.primaryNavy,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        fontFamily: 'Poppins',
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Erreurs : $_errorsCount | TR moyen : ${(_reactionTimesMs.fold(0, (a, b) => a + b) / math.max(1, _reactionTimesMs.length)).round()} ms',
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 24),
                    CaredriveButton(
                      label: AppLocalizations.of(context)!.passerAuTestDeLecture,
                      icon: Icons.menu_book_rounded,
                      onPressed: _proceedToReadingTest,
                    ),
                  ],
                ),
            ],
          ),
        ),
        ),
      ),
      ),
    );
  }
}

class _LandoltRingPainter extends CustomPainter {
  final Color color;

  _LandoltRingPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final strokeWidth = size.width / 5;
    final radius = (size.width - strokeWidth) / 2;
    final center = Offset(size.width / 2, size.height / 2);

    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;

    // Draw arc with gap at 0 degrees (Right)
    const gapAngle = math.pi / 4; // 45 degrees gap
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      gapAngle / 2,
      2 * math.pi - gapAngle,
      false,
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
