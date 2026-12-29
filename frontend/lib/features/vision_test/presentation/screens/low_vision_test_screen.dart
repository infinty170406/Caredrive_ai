import 'package:caredrive_ai/l10n/app_localizations.dart';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/services/voice_alert.dart';
import '../../../../core/widgets/desktop_adaptive_scaffold.dart';
import '../../domain/entities/test_entities.dart';
import '../providers/test_session_provider.dart';
/// Low-vision rescue test.
///
/// Three phases: PL (light perception), CD (counting fingers),
/// MD (hand motion direction).
/// 
/// NOTE: Pour validité clinique réelle, ces tests nécessitent :
/// - PL: Calibration luminance écran (cd/m²) via capteur ou étalonnage
/// - CD: Distance contrôlée (1m ou 2m) + silhouettes doigts réalistes
/// - MD: Vitesse mouvement standardisée (ex: 10°/s)
class LowVisionTestScreen extends ConsumerStatefulWidget {
  const LowVisionTestScreen({super.key});

  @override
  ConsumerState<LowVisionTestScreen> createState() =>
      _LowVisionTestScreenState();
}

class _LowVisionTestScreenState extends ConsumerState<LowVisionTestScreen>
    with TickerProviderStateMixin {
  final _rng = Random();
  late AnimationController _pulseController;
  late AnimationController _motionController;
  late Animation<double> _pulseAnimation;
  late Animation<Offset> _motionSlide;

  // Light perception
  bool _lightOn = false;
  int _plRound = 0;
  static const _plRounds = 1;

  // Finger counting
  int _fingerCount = 1;
  int _cdRound = 0;
  static const _cdRounds = 1;

  // Hand motion
  String _motionDirection = '↑';
  int _mdRound = 0;
  static const _mdRounds = 1;
  static const _directions = ['↑', '↓', '←', '→'];

  // Pour calibration clinique (optionnel)
  double? _testDistanceMeters;  // Si mesuré (ARCore/ARKit ou manuel)

  @override
  void initState() {
    super.initState();

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );
    _pulseAnimation = Tween<double>(begin: 0.3, end: 1.0).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
    _pulseController.repeat(reverse: true);

    _motionController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );

    WidgetsBinding.instance.addPostFrameCallback((_) => _startRound());
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _motionController.dispose();
    super.dispose();
  }

  void _startRound() {
    var session = ref.read(testSessionProvider);
    if (!session.isLowVision) {
      ref.read(testSessionProvider.notifier).failAcuityFirstLetter();
      session = ref.read(testSessionProvider);
    }

    final l10n = AppLocalizations.of(context)!;
    final eyeLabel =
        session.currentEye == EyeSide.od ? l10n.oeilDroitLabel : l10n.oeilGaucheLabel;
    final subtitle = _phaseSubtitle(context, session.currentTest);
    VoiceAlert.speak(l10n.palier1NonAtteintEpreuve(eyeLabel, subtitle));

    switch (session.currentTest) {
      case TestType.lowVisionPL:
        _lightOn = _rng.nextBool();
        setState(() {});
      case TestType.lowVisionCD:
        _fingerCount = _rng.nextInt(5) + 1;
        setState(() {});
      case TestType.lowVisionMD:
        _motionDirection = _directions[_rng.nextInt(4)];
        _startMotionAnimation();
        setState(() {});
      default:
        _lightOn = _rng.nextBool();
        setState(() {});
        break;
    }
  }

  void _startMotionAnimation() {
    Offset begin, end;
    switch (_motionDirection) {
      case '↑':
        begin = const Offset(0, 0.4);
        end = const Offset(0, -0.4);
      case '↓':
        begin = const Offset(0, -0.4);
        end = const Offset(0, 0.4);
      case '←':
        begin = const Offset(0.4, 0);
        end = const Offset(-0.4, 0);
      case '→':
        begin = const Offset(-0.4, 0);
        end = const Offset(0.4, 0);
      default:
        begin = Offset.zero;
        end = Offset.zero;
    }
    _motionSlide = Tween<Offset>(begin: begin, end: end).animate(
      CurvedAnimation(parent: _motionController, curve: Curves.easeInOut),
    );
    _motionController
      ..reset()
      ..forward();
  }

  void _answerPL(bool seen) {
    final notifier = ref.read(testSessionProvider.notifier);
    notifier.recordLowVisionPL(detected: seen);
    _plRound++;
    if (_plRound >= _plRounds) {
      // Move to next phase
      _advancePhase(TestType.lowVisionCD);
    } else {
      _startRound();
    }
  }

  void _answerCD(int count) {
    final notifier = ref.read(testSessionProvider.notifier);
    notifier.recordLowVisionCD(count);
    _cdRound++;
    if (_cdRound >= _cdRounds) {
      _advancePhase(TestType.lowVisionMD);
    } else {
      _startRound();
    }
  }

  void _answerMD(String dir) {
    final notifier = ref.read(testSessionProvider.notifier);
    final correct = dir == _motionDirection;
    notifier.recordLowVisionMD(detected: correct);
    _mdRound++;
    if (_mdRound >= _mdRounds) {
      _advancePhase(TestType.nearVision);
    } else {
      _startRound();
    }
  }

  void _advancePhase(TestType next) {
    // La transition vers l'écran suivant est pilotée par l'état de session.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final s = ref.read(testSessionProvider);
      if (s.currentTest == TestType.nearVision) {
        context.go('/test-vision-proche');
        return;
      }
      if (s.currentTest == TestType.glare) {
        context.go('/test-eblouissement');
        return;
      }
      setState(() {});
      _startRound();
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final session = ref.watch(testSessionProvider);
    final currentTest = session.isLowVision ? session.currentTest : TestType.lowVisionPL;
    final eyeLabel =
        session.currentEye == EyeSide.od ? l10n.oeilDroitLabel : l10n.oeilGaucheLabel;

    return Focus(
      autofocus: true,
      onKeyEvent: (node, event) {
        if (event is! KeyDownEvent) return KeyEventResult.ignored;
        final key = event.logicalKey;
        if (currentTest == TestType.lowVisionMD) {
          if (key == LogicalKeyboardKey.arrowUp) {
            _answerMD('↑');
            return KeyEventResult.handled;
          }
          if (key == LogicalKeyboardKey.arrowDown) {
            _answerMD('↓');
            return KeyEventResult.handled;
          }
          if (key == LogicalKeyboardKey.arrowLeft) {
            _answerMD('←');
            return KeyEventResult.handled;
          }
          if (key == LogicalKeyboardKey.arrowRight) {
            _answerMD('→');
            return KeyEventResult.handled;
          }
        } else if (currentTest == TestType.lowVisionCD) {
          final digit = int.tryParse(event.character ?? '');
          if (digit != null && digit >= 1 && digit <= 5) {
            _answerCD(digit);
            return KeyEventResult.handled;
          }
        } else if (currentTest == TestType.lowVisionPL) {
          final ch = event.character?.toLowerCase();
          if (ch == 'o' || ch == 'y' || key == LogicalKeyboardKey.enter) {
            _answerPL(true);
            return KeyEventResult.handled;
          }
          if (ch == 'n') {
            _answerPL(false);
            return KeyEventResult.handled;
          }
        }
        return KeyEventResult.ignored;
      },
      child: Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: DesktopCenteredContent(
          maxWidth: 900,
          child: Column(
          children: [
            // ── warning banner ──────────────────────────────────
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              color: AppColors.tertiaryContainer,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.warning,
                      color: AppColors.onTertiaryContainer, size: 20),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      l10n.palier1EchoueBasseVision(eyeLabel),
                      style: Theme.of(context).textTheme.labelLarge?.copyWith(
                            color: AppColors.onTertiaryContainer,
                            fontWeight: FontWeight.bold,
                          ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            // ── title ───────────────────────────────────────────
            Text(
              _phaseTitle(context, currentTest),
              style: Theme.of(context).textTheme.headlineLarge,
            ),
            const SizedBox(height: 8),
            Text(
              _phaseSubtitle(context, currentTest),
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppColors.onSurfaceVariant,
                  ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            // ── voice prompt ────────────────────────────────────
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 20),
              padding:
                  const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              decoration: BoxDecoration(
                color: AppColors.secondary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(9999),
                border: Border.all(color: AppColors.secondary),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.mic, color: AppColors.secondary),
                  const SizedBox(width: 12),
                  Text(
                    _voicePrompt(context, currentTest),
                    style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                          fontWeight: FontWeight.w500,
                        ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 32),
            // ── visual test area ────────────────────────────────
            Expanded(
              child: _buildTestArea(context, currentTest),
            ),
            const SizedBox(height: 24),
            // ── answer buttons ──────────────────────────────────
            _buildAnswers(context, currentTest),
            const SizedBox(height: 24),
          ],
        ),
        ),
      ),
      ),
    );
  }

  Widget _buildTestArea(BuildContext context, TestType currentTest) {
    switch (currentTest) {
      case TestType.lowVisionPL:
        return _buildPLArea(context);
      case TestType.lowVisionCD:
        return _buildCDArea(context);
      case TestType.lowVisionMD:
        return _buildMDArea(context);
      default:
        return _buildPLArea(context);
    }
  }

  // ── Light Perception ──────────────────────────────────────────
  Widget _buildPLArea(BuildContext context) {
    return AnimatedBuilder(
      animation: _pulseAnimation,
      builder: (context, child) {
        return Container(
          width: double.infinity,
          height: double.infinity,
          color: const Color(0xFF0D0E0E),
          child: Center(
            child: AnimatedOpacity(
              opacity: _lightOn ? 1.0 : 0.0,
              duration: const Duration(milliseconds: 400),
              curve: Curves.easeOut,
              child: Container(
                width: 200,
                height: 200,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.white.withValues(alpha: 0.95 * _pulseAnimation.value),
                      blurRadius: 70,
                      spreadRadius: 30,
                    ),
                    BoxShadow(
                      color: const Color(0xFFFFE082).withValues(alpha: 0.5 * _pulseAnimation.value),
                      blurRadius: 140,
                      spreadRadius: 70,
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  // ── Counting Fingers ──────────────────────────────────────────
  Widget _buildCDArea(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Avertissement distance
          if (_testDistanceMeters == null)
            Container(
              margin: const EdgeInsets.only(bottom: 16),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.tertiaryContainer,
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Text(
                '⚠ Distance non calibrée. Placez-vous à 1m (ou 2m) de l\'écran.',
                style: TextStyle(
                  color: AppColors.onTertiaryContainer,
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
                textAlign: TextAlign.center,
              ),
            ),
          // Silhouettes de doigts réalistes
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 20),
            padding: const EdgeInsets.all(40),
            decoration: BoxDecoration(
              color: AppColors.surfaceContainerLowest,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.primary, width: 2),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(_fingerCount, (index) {
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: _FingerSilhouette(
                    index: index,
                    color: AppColors.primary,
                  ),
                );
              }),
            ),
          ),
        ],
      ),
    );
  }

  // ── Hand Motion ───────────────────────────────────────────────
  Widget _buildMDArea(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Info vitesse standardisée
        if (_testDistanceMeters == null)
          Container(
            margin: const EdgeInsets.only(bottom: 16),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: AppColors.tertiaryContainer,
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Text(
              '⚠ Distance non calibrée. Vitesse mouvement ~10°/s à 1m.',
              style: TextStyle(
                color: AppColors.onTertiaryContainer,
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
              textAlign: TextAlign.center,
            ),
          ),
        AnimatedBuilder(
          animation: _motionController,
          builder: (context, child) {
            return Center(
              child: SlideTransition(
                position: _motionController.isAnimating
                    ? _motionSlide
                    : const AlwaysStoppedAnimation(Offset.zero),
                child: Container(
                  width: 160,
                  height: 160,
                  decoration: BoxDecoration(
                    color: AppColors.surfaceContainerLowest,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(
                        color: AppColors.primaryContainer, width: 2),
                  ),
                  child: Center(
                    child: _HandSilhouette(
                      direction: _motionDirection,
                      color: AppColors.primary,
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ],
    );
  }

  // ── answer buttons per phase ──────────────────────────────────
  Widget _buildAnswers(BuildContext context, TestType currentTest) {
    switch (currentTest) {
      case TestType.lowVisionPL:
        return _buildPLAnswers(context);
      case TestType.lowVisionCD:
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Wrap(
            spacing: 12,
            runSpacing: 12,
            alignment: WrapAlignment.center,
            children: List.generate(5, (i) {
              final num = i + 1;
              return SizedBox(
                width: 64,
                height: 56,
                child: ElevatedButton(
                  onPressed: () => _answerCD(num),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: AppColors.onPrimary,
                  ),
                  child: Text('$num',
                      style: const TextStyle(
                          fontSize: 22, fontWeight: FontWeight.bold)),
                ),
              );
            }),
          ),
        );
      case TestType.lowVisionMD:
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: SizedBox(
            width: 280,
            child: GridView.count(
              crossAxisCount: 3,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 1,
              children: [
                const SizedBox(),
                _DPadButton(icon: Icons.arrow_upward,
                    onTap: () => _answerMD('↑')),
                const SizedBox(),
                _DPadButton(icon: Icons.arrow_back,
                    onTap: () => _answerMD('←')),
                const SizedBox(),
                _DPadButton(icon: Icons.arrow_forward,
                    onTap: () => _answerMD('→')),
                const SizedBox(),
                _DPadButton(icon: Icons.arrow_downward,
                    onTap: () => _answerMD('↓')),
                const SizedBox(),
              ],
            ),
          ),
        );
      default:
        return _buildPLAnswers(context);
    }
  }

  Widget _buildPLAnswers(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        children: [
          Expanded(
            child: ElevatedButton(
              onPressed: () => _answerPL(true),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.secondary,
                foregroundColor: AppColors.onSecondary,
                minimumSize: const Size.fromHeight(56),
              ),
              child: Text(AppLocalizations.of(context)!.ouiJeVois, style: const TextStyle(fontSize: 18)),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: OutlinedButton(
              onPressed: () => _answerPL(false),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.error,
                side: const BorderSide(color: AppColors.error),
                minimumSize: const Size.fromHeight(56),
              ),
              child: Text(AppLocalizations.of(context)!.nonRien, style: const TextStyle(fontSize: 18)),
            ),
          ),
        ],
      ),
    );
  }

  // ── helpers ───────────────────────────────────────────────────
  String _phaseTitle(BuildContext context, TestType t) {
    final l10n = AppLocalizations.of(context)!;
    switch (t) {
      case TestType.lowVisionPL:
        return l10n.perceptionLumineuseTitle;
      case TestType.lowVisionCD:
        return l10n.comptageDoigtsTitle;
      case TestType.lowVisionMD:
        return l10n.mouvementMainTitle;
      default:
        return l10n.perceptionLumineuseTitle;
    }
  }

  String _phaseSubtitle(BuildContext context, TestType t) {
    final l10n = AppLocalizations.of(context)!;
    switch (t) {
      case TestType.lowVisionPL:
        return l10n.perceptionLumineuseSub;
      case TestType.lowVisionCD:
        return l10n.comptageDoigtsSub;
      case TestType.lowVisionMD:
        return l10n.mouvementMainSub;
      default:
        return '';
    }
  }

  String _voicePrompt(BuildContext context, TestType t) {
    final l10n = AppLocalizations.of(context)!;
    switch (t) {
      case TestType.lowVisionPL:
        return l10n.voicePromptLumiere;
      case TestType.lowVisionCD:
        return l10n.voicePromptDoigts;
      case TestType.lowVisionMD:
        return l10n.voicePromptMain;
      default:
        return '';
    }
  }
}

// ── Widgets anatomiques pour basse vision ────────────────────────

/// Silhouette de doigt réaliste pour le test de comptage de doigts (CD)
class _FingerSilhouette extends StatelessWidget {
  final int index;
  final Color color;

  const _FingerSilhouette({
    required this.index,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    // Variation légère de hauteur/largeur pour réalisme
    final widths = [24.0, 28.0, 26.0, 25.0, 22.0];
    final heights = [110.0, 120.0, 115.0, 110.0, 100.0];
    final radius = [12.0, 14.0, 13.0, 12.5, 11.0];

    return Container(
      width: widths[index % widths.length],
      height: heights[index % heights.length],
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(radius[index % radius.length]),
          topRight: Radius.circular(radius[index % radius.length]),
          bottomLeft: Radius.circular(radius[index % radius.length] * 0.5),
          bottomRight: Radius.circular(radius[index % radius.length] * 0.5),
        ),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.3),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
    );
  }
}

/// Silhouette de main pour le test de mouvement de la main (MD)
class _HandSilhouette extends StatelessWidget {
  final String direction;
  final Color color;

  const _HandSilhouette({
    required this.direction,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    // Rotation selon la direction du mouvement
    double rotation = 0;
    switch (direction) {
      case '↑':
        rotation = 0;
        break;
      case '→':
        rotation = 90 * 3.14159 / 180;
        break;
      case '↓':
        rotation = 180 * 3.14159 / 180;
        break;
      case '←':
        rotation = 270 * 3.14159 / 180;
        break;
    }

    return Transform.rotate(
      angle: rotation,
      child: CustomPaint(
        size: const Size(100, 120),
        painter: _HandPainter(color: color),
      ),
    );
  }
}

class _HandPainter extends CustomPainter {
  final Color color;

  _HandPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    final centerX = size.width / 2;
    final centerY = size.height / 2;

    // Paume (ellipse)
    final palmRect = Rect.fromCenter(
      center: Offset(centerX, centerY + 10),
      width: 50,
      height: 60,
    );
    canvas.drawOval(palmRect, paint);

    // Doigts (5 rectangles arrondis)
    const fingerWidth = 8.0;
    const fingerHeight = 45.0;
    const fingerSpacing = 10.0;
    final startX = centerX - (fingerWidth * 2 + fingerSpacing * 2);

    for (int i = 0; i < 5; i++) {
      final x = startX + i * (fingerWidth + fingerSpacing);
      final fingerRect = RRect.fromRectAndRadius(
        Rect.fromLTWH(x, centerY - 40, fingerWidth, fingerHeight),
        const Radius.circular(4),
      );
      canvas.drawRRect(fingerRect, paint);
    }

    // Pouce (positionné sur le côté)
    final thumbRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(centerX - 45, centerY + 5, 25, 35),
      const Radius.circular(6),
    );
    canvas.drawRRect(thumbRect, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _DPadButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _DPadButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surfaceContainerLowest,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.outlineVariant),
          ),
          child: Icon(icon, color: AppColors.onSurfaceVariant),
        ),
      ),
    );
  }
}
