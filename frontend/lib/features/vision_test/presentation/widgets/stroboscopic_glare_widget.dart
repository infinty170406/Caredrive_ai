import 'package:flutter/material.dart';

/// Widget d'éblouissement stroboscopique BRUTAL - sans transition, sans dégradé
/// Alterne instantanément entre noir total et blanc pur à haute fréquence
class StroboscopicGlareWidget extends StatefulWidget {
  /// Taille du stimulus de fixation central (croix rouge)
  final double fixationSize;

  /// Fréquence des flashes en Hz (ex: 15 = 15 cycles noir/blanc par seconde)
  final double flashFrequencyHz;

  /// Durée totale d'exposition
  final Duration exposureDuration;

  /// Couleur du flash (blanc pur par défaut)
  final Color flashColor;

  /// Couleur du fond "sombre" (noir pur par défaut)
  final Color darkColor;

  /// Callback à la fin de l'exposition
  final VoidCallback? onExposureCompleted;

  /// Callback à chaque cycle (optionnel, pour synchro)
  final VoidCallback? onCycleCompleted;

  const StroboscopicGlareWidget({
    super.key,
    this.fixationSize = 32.0,
    this.flashFrequencyHz = 15.0,
    this.exposureDuration = const Duration(seconds: 40),
    this.flashColor = Colors.white,
    this.darkColor = Colors.black,
    this.onExposureCompleted,
    this.onCycleCompleted,
  });

  @override
  State<StroboscopicGlareWidget> createState() => StroboscopicGlareWidgetState();
}

class StroboscopicGlareWidgetState extends State<StroboscopicGlareWidget>
    with TickerProviderStateMixin {
  late AnimationController _exposureController;
  late AnimationController _strobeController;
  bool _isFlash = false;
  int _cycleCount = 0;
  bool _hasCompleted = false;

  int get cycleCount => _cycleCount;

  @override
  void initState() {
    super.initState();

    // Contrôleur d'exposition totale
    _exposureController = AnimationController(
      vsync: this,
      duration: widget.exposureDuration,
    );

    // Contrôleur stroboscopique - cycle = 1 flash (noir → blanc → noir)
    // Période = 1000ms / frequencyHz
    final strobePeriodMs = (1000.0 / widget.flashFrequencyHz).round();
    _strobeController = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: strobePeriodMs),
    );

    _exposureController.addStatusListener((status) {
      if (status == AnimationStatus.completed && !_hasCompleted) {
        _hasCompleted = true;
        _strobeController.stop();
        widget.onExposureCompleted?.call();
      }
    });

    _strobeController.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        _cycleCount++;
        widget.onCycleCompleted?.call();
        if (!_hasCompleted) {
          _strobeController.repeat();
        }
      }
    });

    _start();
  }

  void _start() {
    _hasCompleted = false;
    _cycleCount = 0;
    _isFlash = false;
    _exposureController.forward(from: 0.0);
    _strobeController.forward(from: 0.0);
  }

  @override
  void dispose() {
    _exposureController.dispose();
    _strobeController.dispose();
    super.dispose();
  }

  void stopEffect() {
    _exposureController.stop();
    _strobeController.stop();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([_exposureController, _strobeController]),
      builder: (context, child) {
        // Calcul instantané : flash ou noir selon la position dans le cycle stroboscopique
        final strobeProgress = _strobeController.value;
        // 0.0 à 0.5 = FLASH BLANC, 0.5 à 1.0 = NOIR
        final bool showFlash = strobeProgress < 0.5;

        // Mise à jour d'état pour le flash (sans rebuild inutile)
        if (showFlash != _isFlash) {
          _isFlash = showFlash;
        }

        final backgroundColor = _isFlash ? widget.flashColor : widget.darkColor;

        return Container(
          color: backgroundColor,
          child: Center(
            child: IgnorePointer(
              child: SizedBox(
                width: widget.fixationSize,
                height: widget.fixationSize,
                child: CustomPaint(
                  painter: _FixationCrossPainter(
                    color: _isFlash ? Colors.red : Colors.red,
                    strokeWidth: 3.0,
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Croix de fixation rouge simple, visible sur fond blanc ET noir
class _FixationCrossPainter extends CustomPainter {
  final Color color;
  final double strokeWidth;

  const _FixationCrossPainter({
    required this.color,
    required this.strokeWidth,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final halfLength = size.width * 0.35;

    final paint = Paint()
      ..color = color
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    // Croix + (vertical + horizontal)
    canvas.drawLine(
      Offset(center.dx, center.dy - halfLength),
      Offset(center.dx, center.dy + halfLength),
      paint,
    );
    canvas.drawLine(
      Offset(center.dx - halfLength, center.dy),
      Offset(center.dx + halfLength, center.dy),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant _FixationCrossPainter oldDelegate) {
    return oldDelegate.color != color || oldDelegate.strokeWidth != strokeWidth;
  }
}

/// Configuration simplifiée pour le widget stroboscopique
class StroboscopicConfig {
  final double flashFrequencyHz;
  final Duration exposureDuration;
  final Color flashColor;
  final Color darkColor;
  final double fixationSize;

  const StroboscopicConfig({
    this.flashFrequencyHz = 15.0,
    this.exposureDuration = const Duration(seconds: 40),
    this.flashColor = Colors.white,
    this.darkColor = Colors.black,
    this.fixationSize = 32.0,
  });

  /// Config par défaut ultra-rapide (15 Hz = 15 flashes/seconde)
  static const StroboscopicConfig ultraFast = StroboscopicConfig(
    flashFrequencyHz: 15.0,
    exposureDuration: Duration(seconds: 40),
  );

  /// Config très rapide (20 Hz)
  static const StroboscopicConfig extreme = StroboscopicConfig(
    flashFrequencyHz: 20.0,
    exposureDuration: Duration(seconds: 30),
  );

  /// Config standard clinique (1.8 Hz - pour comparaison)
  static const StroboscopicConfig clinical = StroboscopicConfig(
    flashFrequencyHz: 1.8,
    exposureDuration: Duration(seconds: 40),
  );
}