import 'package:caredrive_ai/l10n/app_localizations.dart';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/services/voice_alert.dart';
import '../../domain/entities/test_entities.dart';
import '../providers/test_session_provider.dart';
/// Low-vision rescue test.
///
/// Three phases: PL (light perception), CD (counting fingers),
/// MD (hand motion direction).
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
  static const _plRounds = 2;

  // Finger counting
  int _fingerCount = 1;
  int _cdRound = 0;
  static const _cdRounds = 2;

  // Hand motion
  String _motionDirection = '↑';
  int _mdRound = 0;
  static const _mdRounds = 2;
  static const _directions = ['↑', '↓', '←', '→'];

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

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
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
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 20),
        padding: const EdgeInsets.all(40),
        decoration: BoxDecoration(
          color: AppColors.surfaceContainerLowest,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.primary, width: 2),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(_fingerCount, (_) {
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Container(
                width: 28,
                height: 120,
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            );
          }),
        ),
      ),
    );
  }

  // ── Hand Motion ───────────────────────────────────────────────
  Widget _buildMDArea(BuildContext context) {
    return AnimatedBuilder(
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
              child: const Center(
                child: Icon(Icons.front_hand,
                    size: 80, color: AppColors.primary),
              ),
            ),
          ),
        );
      },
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
              child: Text(AppLocalizations.of(context)!.ouiJeVois, style: TextStyle(fontSize: 18)),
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
