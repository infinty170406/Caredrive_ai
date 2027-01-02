import 'package:caredrive_ai/l10n/app_localizations.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/widgets/desktop_adaptive_scaffold.dart';
import '../../../../core/services/voice_alert.dart';
import '../../domain/entities/test_entities.dart';
import '../providers/test_session_provider.dart';
/// Test de discrimination chromatique — feux tricolores (rouge / vert / ambre).
///
/// Normes : « Discrimination des feux tricolores (rouge, vert, ambre) »
/// pour les permis légers ; « vision des couleurs sans anomalie majeure »
/// pour les permis lourds.
class ColorVisionTestScreen extends ConsumerStatefulWidget {
  const ColorVisionTestScreen({super.key});

  @override
  ConsumerState<ColorVisionTestScreen> createState() =>
      _ColorVisionTestScreenState();
}

class _ColorVisionTestScreenState extends ConsumerState<ColorVisionTestScreen> {
  static const _order = [ColorTarget.red, ColorTarget.green, ColorTarget.amber];

  int _index = 0;
  bool _answered = false;
  ColorTarget? _userAnswer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      VoiceAlert.speak(AppLocalizations.of(context)!.testVisionCouleursConsigne, languageCode: Localizations.localeOf(context).languageCode);
    });
  }

  Color _targetColor(ColorTarget target) {
    switch (target) {
      case ColorTarget.red:
        return const Color(0xFFE53935);
      case ColorTarget.green:
        return const Color(0xFF43A047);
      case ColorTarget.amber:
        return const Color(0xFFF9A825);
    }
  }

  void _answer(ColorTarget perceived) {
    if (_answered) return;
    final target = _order[_index];
    _answered = true;
    _userAnswer = perceived;

    ref.read(testSessionProvider.notifier).recordColorVision(
          target: target,
          perceived: true,
          correct: perceived == target,
        );

    Future.delayed(const Duration(milliseconds: 350), () {
      if (!mounted) return;
      if (_index < _order.length - 1) {
        setState(() {
          _index++;
          _answered = false;
          _userAnswer = null;
        });
      } else {
        context.go('/test-eblouissement');
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final target = _order[_index];
    final targetColor = _targetColor(target);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(AppLocalizations.of(context)!.visionDesCouleurs,
            style: const TextStyle(fontWeight: FontWeight.bold)),
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: () => context.go('/dashboard'),
        ),
      ),
      body: SafeArea(
        child: DesktopCenteredContent(
          maxWidth: 760,
          child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  Text(
                    AppLocalizations.of(context)!.essaiNumber(_index + 1, 3),
                    style: Theme.of(context).textTheme.labelLarge?.copyWith(
                          color: AppColors.onSurfaceVariant,
                        ),
                  ),
                  const SizedBox(height: 8),
                  Text(AppLocalizations.of(context)!.quelleCouleurVoyezVous,
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                ],
              ),
            ),
            Expanded(
              child: Center(
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  width: 180,
                  height: 180,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: _answered ? targetColor.withValues(alpha: 0.4) : targetColor,
                    boxShadow: [
                      BoxShadow(
                        color: targetColor.withValues(alpha: 0.4),
                        blurRadius: 60,
                        spreadRadius: 10,
                      ),
                    ],
                  ),
                  child: Center(
                    child: _answered
                        ? Icon(
                            _userAnswer == target
                                ? Icons.check_circle
                                : Icons.cancel,
                            color: _userAnswer == target
                                ? AppColors.success
                                : AppColors.error,
                            size: 56,
                          )
                        : null,
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(20),
              child: Row(
                children: [
                  Expanded(
                    child: _colorButton(context, ColorTarget.red, Icons.circle,
                        const Color(0xFFE53935)),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _colorButton(context, ColorTarget.green, Icons.circle,
                        const Color(0xFF43A047)),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _colorButton(context, ColorTarget.amber, Icons.circle,
                        const Color(0xFFF9A825)),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
          ],
        ),
        ),
      ),
    );
  }

  Widget _colorButton(BuildContext context, ColorTarget target, IconData icon,
      Color color) {
    return ElevatedButton.icon(
      onPressed: _answered ? null : () => _answer(target),
      icon: Icon(icon, color: color, size: 20),
      label: Text(target.label),
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.surfaceContainerLowest,
        foregroundColor: AppColors.onSurface,
        side: BorderSide(color: color.withValues(alpha: 0.5)),
        minimumSize: const Size.fromHeight(56),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }
}
