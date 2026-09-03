import 'package:caredrive_ai/l10n/app_localizations.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/widgets/caredrive_button.dart';
import '../../../../core/services/voice_recorder_service.dart';
import '../../../../core/services/whisper_service.dart';
import '../../../../core/services/text_comparison_service.dart';
import '../../domain/entities/test_entities.dart';
import '../providers/fatigue_provider.dart';
class ReadingSpeedTestScreen extends ConsumerStatefulWidget {
  final CffResult cffResult;
  final ContrastSensitivityResult contrastResult;

  const ReadingSpeedTestScreen({
    Key? key,
    required this.cffResult,
    required this.contrastResult,
  }) : super(key: key);

  @override
  ConsumerState<ReadingSpeedTestScreen> createState() =>
      _ReadingSpeedTestScreenState();
}

class _ReadingSpeedTestScreenState
    extends ConsumerState<ReadingSpeedTestScreen> with TickerProviderStateMixin {
  // Calibrated text passage with embedded anomalies
  final List<Map<String, dynamic>> _wordsData = [
    {'word': 'La', 'isAnomaly': false},
    {'word': 'vigilance', 'isAnomaly': false},
    {'word': 'visuelle', 'isAnomaly': false},
    {'word': 'est', 'isAnomaly': false},
    {'word': 'essentielle', 'isAnomaly': false},
    {'word': 'pour', 'isAnomaly': false},
    {'word': 'garantir', 'isAnomaly': false},
    {'word': 'une', 'isAnomaly': false},
    {'word': 'conduite', 'isAnomaly': false},
    {'word': 'en', 'isAnomaly': false},
    {'word': 'sécurité', 'isAnomaly': false},
    {'word': 'sur', 'isAnomaly': false},
    {'word': 'les', 'isAnomaly': false},
    {'word': 'routes.', 'isAnomaly': false},
    {'word': 'Une', 'isAnomaly': false},
    {'word': 'exposistion', 'isAnomaly': true}, // Anomaly 1
    {'word': 'prolongée', 'isAnomaly': false},
    {'word': 'aux', 'isAnomaly': false},
    {'word': 'écrans', 'isAnomaly': false},
    {'word': 'ou', 'isAnomaly': false},
    {'word': 'un', 'isAnomaly': false},
    {'word': 'trajet', 'isAnomaly': false},
    {'word': 'de', 'isAnomaly': false},
    {'word': 'nuit', 'isAnomaly': false},
    {'word': 'réduit', 'isAnomaly': false},
    {'word': 'la', 'isAnomaly': false},
    {'word': 'sensibilitée', 'isAnomaly': true}, // Anomaly 2
    {'word': 'au', 'isAnomaly': false},
    {'word': 'contraste.', 'isAnomaly': false},
    {'word': 'Si', 'isAnomaly': false},
    {'word': 'vos', 'isAnomaly': false},
    {'word': 'yeux', 'isAnomaly': false},
    {'word': 'devienent', 'isAnomaly': true}, // Anomaly 3
    {'word': 'lourds,', 'isAnomaly': false},
    {'word': 'faites', 'isAnomaly': false},
    {'word': 'immédiatement', 'isAnomaly': false},
    {'word': 'une', 'isAnomaly': false},
    {'word': 'pause', 'isAnomaly': false},
    {'word': 'de', 'isAnomaly': false},
    {'word': 'quinze', 'isAnomaly': false},
    {'word': 'minutes.', 'isAnomaly': false},
  ];

  // 1: Voice Recording & Whisper, 2: Anomaly Detection, 3: Final Results
  int _phase = 1;

  // Services Micro & Whisper
  final VoiceRecorderService _recorderService = VoiceRecorderService();
  final WhisperService _whisperService = WhisperService();

  int _recordingDurationMs = 0;
  bool _isTranscribing = false;
  String _transcribingStep = '';

  WhisperTranscriptionResult? _whisperResult;
  TextComparisonResult? _comparisonResult;

  final Set<int> _selectedWordIndices = {};
  VisualFatigueResult? _finalResult;

  // Animation Pulse du bouton Micro
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);

    _pulseAnimation = Tween<double>(begin: 1.0, end: 1.15).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    _recorderService.onTimerTick = (ms) {
      if (mounted) {
        setState(() {
          _recordingDurationMs = ms;
        });
      }
    };
  }

  @override
  void dispose() {
    _recorderService.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  /// Démarre ou arrête l'enregistrement vocal Dictaphone ("comme si c'était voice")
  Future<void> _toggleVoiceRecording() async {
    if (_recorderService.isRecording) {
      final res = await _recorderService.stopRecording();
      _processWhisperTranscription(res['path'] as String, res['durationMs'] as int);
    } else {
      final success = await _recorderService.startRecording();
      if (!success && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppLocalizations.of(context)!.accesAuMicrophoneRequisPourEnregistrerLaVoix),
            backgroundColor: AppColors.error,
          ),
        );
      } else {
        setState(() {});
      }
    }
  }

  /// Transcrit le fichier audio via Whisper IA puis compare avec le texte affiché
  Future<void> _processWhisperTranscription(String path, int durationMs) async {
    setState(() {
      _isTranscribing = true;
      _transcribingStep = "Capture de l'enregistrement vocal...";
    });

    await Future.delayed(const Duration(milliseconds: 400));
    if (!mounted) return;

    setState(() {
      _transcribingStep = "Envoi à l'IA Whisper pour transcription...";
    });

    final screenPassage = _wordsData.map((w) => w['word']).join(' ');

    final whisperRes = await _whisperService.transcribeAudio(
      audioPath: path,
      durationMs: durationMs,
      referenceText: screenPassage,
    );

    if (!mounted) return;

    setState(() {
      _transcribingStep = "Alignement & Comparaison orthographique...";
    });

    await Future.delayed(const Duration(milliseconds: 500));

    final comparison = TextComparisonService.compareText(
      targetWordsData: _wordsData,
      whisperTranscript: whisperRes.transcript,
      recordingDurationMs: durationMs > 0 ? durationMs : 12000,
    );

    if (!mounted) return;

    setState(() {
      _isTranscribing = false;
      _whisperResult = whisperRes;
      _comparisonResult = comparison;
    });
  }

  void _proceedToPhase2() {
    setState(() {
      _phase = 2;
    });
  }

  void _toggleWordSelection(int index) {
    if (_phase != 2) return;
    setState(() {
      if (_selectedWordIndices.contains(index)) {
        _selectedWordIndices.remove(index);
      } else {
        _selectedWordIndices.add(index);
      }
    });
  }

  void _calculateFinalFatigueIndex() {
    final totalAnomalies =
        _wordsData.where((w) => w['isAnomaly'] == true).length;
    int correctIdentified = 0;

    for (int idx in _selectedWordIndices) {
      if (_wordsData[idx]['isAnomaly'] == true) {
        correctIdentified++;
      }
    }

    final accuracy = totalAnomalies > 0
        ? (correctIdentified / totalAnomalies) * 100
        : 100.0;

    final wpm = _comparisonResult?.wordsPerMinute ?? 130.0;
    final readingTime = _recordingDurationMs > 0 ? _recordingDurationMs : 15000;

    final readingResult = ReadingSpeedResult(
      wpm: wpm,
      anomalyAccuracy: accuracy,
      timePerLineMs: readingTime / 5,
    );

    final cffDrop = widget.cffResult.fatigueDropPercentage;
    final contrastScore = (widget.contrastResult.minContrastPercentage / 100);
    final contrastFatigue = (1.0 - contrastScore) * 100;
    final readingFatigue = (100.0 - accuracy);

    final fatigueIndex =
        (cffDrop * 0.4 + contrastFatigue * 0.3 + readingFatigue * 0.3)
            .clamp(0.0, 100.0);

    final finalRes = VisualFatigueResult(
      testedAt: DateTime.now(),
      cff: widget.cffResult,
      contrast: widget.contrastResult,
      reading: readingResult,
      fatigueIndex: fatigueIndex,
    );

    ref.read(fatigueProvider.notifier).setFatigueResult(finalRes);

    setState(() {
      _finalResult = finalRes;
      _phase = 3;
    });
  }

  String _formatTimer(int milliseconds) {
    final totalSec = milliseconds ~/ 1000;
    final min = (totalSec ~/ 60).toString().padLeft(2, '0');
    final sec = (totalSec % 60).toString().padLeft(2, '0');
    final tenths = ((milliseconds % 1000) ~/ 100).toString();
    return '$min:$sec.$tenths';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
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
            Text(
              _phase == 3 ? AppLocalizations.of(context)!.bilanFatigueVisuelle : AppLocalizations.of(context)!.testVocalWhisperEtLecture,
              style: const TextStyle(
                fontFamily: 'Poppins',
                fontWeight: FontWeight.bold,
                fontSize: 16,
                color: AppColors.primaryNavy,
              ),
            ),
          ],
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (_phase == 1) ...[
                _buildVoiceRecordingInstructions(),
                const SizedBox(height: 16),
                Expanded(
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildScreenTextCard(),
                        const SizedBox(height: 16),
                        _buildDictaphoneRecorderCard(),
                        if (_isTranscribing) ...[
                          const SizedBox(height: 20),
                          _buildWhisperLoadingCard(),
                        ],
                        if (_comparisonResult != null && !_isTranscribing) ...[
                          const SizedBox(height: 20),
                          _buildWhisperComparisonCard(),
                        ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                if (_comparisonResult != null && !_isTranscribing)
                  CaredriveButton(
                    onPressed: _proceedToPhase2,
                    label: AppLocalizations.of(context)!.passerAlaDetectionDesAnomalies,
                    icon: Icons.arrow_forward_rounded,
                  )
                else if (!_recorderService.isRecording && !_isTranscribing)
                  CaredriveButton(
                    onPressed: _toggleVoiceRecording,
                    label: AppLocalizations.of(context)!.demarrerLenregistrementVocal,
                    icon: Icons.mic_rounded,
                  ),
              ],

              if (_phase == 2) ...[
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.secondary.withValues(alpha: 0.3)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.touch_app, color: AppColors.secondary),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          AppLocalizations.of(context)!.phase2Sur2(_selectedWordIndices.length),
                          style: const TextStyle(color: AppColors.textDark, fontSize: 14),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.primaryNavy.withValues(alpha: 0.12)),
                    ),
                    child: SingleChildScrollView(
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: List.generate(_wordsData.length, (index) {
                          final isSelected = _selectedWordIndices.contains(index);
                          return InkWell(
                            onTap: () => _toggleWordSelection(index),
                            borderRadius: BorderRadius.circular(8),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? AppColors.secondary.withValues(alpha: 0.2)
                                    : Colors.transparent,
                                border: isSelected
                                    ? Border.all(color: AppColors.secondary)
                                    : null,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                _wordsData[index]['word'],
                                style: TextStyle(
                                  color: isSelected
                                      ? AppColors.primaryNavy
                                      : AppColors.textDark,
                                  fontSize: 18,
                                  fontWeight: isSelected
                                      ? FontWeight.bold
                                      : FontWeight.normal,
                                ),
                              ),
                            ),
                          );
                        }),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                CaredriveButton(
                  onPressed: _calculateFinalFatigueIndex,
                  label: AppLocalizations.of(context)!.validerEtObtenirLeBilanComplet,
                  icon: Icons.assessment_rounded,
                ),
              ],

              if (_phase == 3 && _finalResult != null)
                Expanded(
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    child: _buildFatigueResultsView(context, _finalResult!),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildVoiceRecordingInstructions() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.primaryNavy.withValues(alpha: 0.12)),
      ),
      child: Row(
        children: [
          Icon(Icons.record_voice_over_rounded, color: AppColors.secondary, size: 24),
          SizedBox(width: 12),
          Expanded(
            child: Text(AppLocalizations.of(context)!.phase12EnregistrezVotreVoixAVoix,
              style: TextStyle(color: AppColors.textDark, fontSize: 13, height: 1.3),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildScreenTextCard() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.primaryNavy.withValues(alpha: 0.15)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.menu_book_rounded, color: AppColors.primaryNavy, size: 20),
              const SizedBox(width: 8),
              Text(
                AppLocalizations.of(context)!.texteALireSurLecran,
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                  color: AppColors.primaryNavy,
                  fontFamily: 'Poppins',
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.primaryNavy.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  AppLocalizations.of(context)!.motsCardLabel(_wordsData.length),
                  style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.primaryNavy),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            _wordsData.map((w) => w['word']).join(' '),
            style: const TextStyle(
              color: AppColors.textDark,
              fontSize: 17,
              height: 1.6,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDictaphoneRecorderCard() {
    final isRecording = _recorderService.isRecording;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: isRecording
            ? const Color(0xFF1E293B)
            : AppColors.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isRecording
              ? const Color(0xFFEF4444)
              : AppColors.primaryNavy.withValues(alpha: 0.12),
          width: isRecording ? 2 : 1,
        ),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: isRecording ? const Color(0xFFEF4444) : Colors.grey,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    isRecording ? AppLocalizations.of(context)!.enregistrementEnCoursUpper : AppLocalizations.of(context)!.dictaphoneVocalUpper,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.8,
                      color: isRecording ? Colors.white : AppColors.primaryNavy,
                    ),
                  ),
                ],
              ),
              Text(
                _formatTimer(_recordingDurationMs),
                style: TextStyle(
                  fontFamily: 'Courier Prime',
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: isRecording ? const Color(0xFFEF4444) : AppColors.primaryNavy,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Visualiseur d'ondes d'amplitude audio
          SizedBox(
            height: 44,
            child: StreamBuilder<List<double>>(
              stream: _recorderService.amplitudeStream,
              builder: (context, snapshot) {
                final amps = snapshot.data ?? List.generate(24, (_) => 0.1);
                return Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: List.generate(amps.length, (idx) {
                    final height = isRecording ? (amps[idx] * 36).clamp(4.0, 38.0) : 6.0;
                    return AnimatedContainer(
                      duration: const Duration(milliseconds: 60),
                      width: 4,
                      height: height,
                      decoration: BoxDecoration(
                        color: isRecording
                            ? (idx % 2 == 0 ? const Color(0xFFEF4444) : const Color(0xFFF59E0B))
                            : AppColors.primaryNavy.withValues(alpha: 0.3),
                        borderRadius: BorderRadius.circular(4),
                      ),
                    );
                  }),
                );
              },
            ),
          ),
          const SizedBox(height: 16),

          // Bouton d'action Micro Dictaphone
          GestureDetector(
            onTap: _toggleVoiceRecording,
            child: ScaleTransition(
              scale: isRecording ? _pulseAnimation : const AlwaysStoppedAnimation(1.0),
              child: Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isRecording ? const Color(0xFFEF4444) : AppColors.primaryNavy,
                  boxShadow: [
                    BoxShadow(
                      color: (isRecording ? const Color(0xFFEF4444) : AppColors.primaryNavy)
                          .withValues(alpha: 0.35),
                      blurRadius: 16,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Icon(
                  isRecording ? Icons.stop_rounded : Icons.mic_rounded,
                  color: Colors.white,
                  size: 32,
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            isRecording ? AppLocalizations.of(context)!.appuyezPourStopperEtAnalyserAvecWhisper : AppLocalizations.of(context)!.appuyezSurLeMicroPourDemarrerLaDictee,
            style: TextStyle(
              fontSize: 12,
              color: isRecording ? Colors.white70 : AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWhisperLoadingCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.secondary.withValues(alpha: 0.3)),
      ),
      child: Column(
        children: [
          const SizedBox(
            width: 36,
            height: 36,
            child: CircularProgressIndicator(
              strokeWidth: 3,
              valueColor: AlwaysStoppedAnimation(AppColors.secondary),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            _transcribingStep,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 14,
              color: AppColors.primaryNavy,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            AppLocalizations.of(context)!.whisperIaAnalyseLacoustiqueEtConvertitVotreVoixEnTexte,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }

  Widget _buildWhisperComparisonCard() {
    final comp = _comparisonResult;
    if (comp == null) return const SizedBox();

    final accuracyColor = comp.accuracyPercentage >= 85
        ? AppColors.success
        : (comp.accuracyPercentage >= 60 ? const Color(0xFFF1C40F) : AppColors.error);

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.secondary.withValues(alpha: 0.4)),
        boxShadow: [
          BoxShadow(
            color: AppColors.secondary.withValues(alpha: 0.08),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.auto_awesome_rounded, color: AppColors.secondary, size: 22),
              const SizedBox(width: 8),
              Text(
                _whisperResult?.isWhisperApi == true ? AppLocalizations.of(context)!.resultatWhisperApi : AppLocalizations.of(context)!.resultatWhisperIa,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                  color: AppColors.primaryNavy,
                  fontFamily: 'Poppins',
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: accuracyColor.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: accuracyColor),
                ),
                child: Text(
                  AppLocalizations.of(context)!.precisionPercentage(comp.accuracyPercentage.toStringAsFixed(0)),
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                    color: accuracyColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Métriques de vitesse et de précision
          Row(
            children: [
              Expanded(
                child: _buildMiniStat(
                  title: AppLocalizations.of(context)!.vitesseSpecifique,
                  value: '${comp.wordsPerMinute.round()} WPM',
                  subtitle: AppLocalizations.of(context)!.motsParMinuteSubtitle,
                  icon: Icons.speed_rounded,
                  color: const Color(0xFF0EA5E9),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _buildMiniStat(
                  title: AppLocalizations.of(context)!.motsCorrects,
                  value: '${comp.correctCount} / ${comp.totalTargetWords}',
                  subtitle: AppLocalizations.of(context)!.omisSubtitle(comp.missedCount),
                  icon: Icons.check_circle_outline_rounded,
                  color: AppColors.success,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          Text(AppLocalizations.of(context)!.transcriptionBruteParWhisper,
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppColors.primaryNavy),
          ),
          const SizedBox(height: 6),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              '« ${comp.whisperTranscript} »',
              style: const TextStyle(
                fontStyle: FontStyle.italic,
                fontSize: 14,
                color: AppColors.textDark,
              ),
            ),
          ),
          const SizedBox(height: 16),

          Text(AppLocalizations.of(context)!.comparaisonMotAMotEcranVsVoice,
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppColors.primaryNavy),
          ),
          const SizedBox(height: 8),

          // Rendu comparatif mot à mot
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: comp.wordItems.map((item) {
              Color chipBg;
              Color chipBorder;
              Color textColor;
              IconData? icon;

              switch (item.status) {
                case WordMatchStatus.correct:
                  chipBg = AppColors.success.withValues(alpha: 0.12);
                  chipBorder = AppColors.success;
                  textColor = AppColors.primaryNavy;
                  icon = Icons.check;
                  break;
                case WordMatchStatus.missed:
                  chipBg = AppColors.error.withValues(alpha: 0.12);
                  chipBorder = AppColors.error;
                  textColor = AppColors.error;
                  icon = Icons.close;
                  break;
                case WordMatchStatus.substituted:
                  chipBg = const Color(0xFFF59E0B).withValues(alpha: 0.15);
                  chipBorder = const Color(0xFFF59E0B);
                  textColor = const Color(0xFFB45309);
                  icon = Icons.edit_rounded;
                  break;
              }

              return Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: chipBg,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: chipBorder.withValues(alpha: 0.6)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(icon, size: 12, color: chipBorder),
                    const SizedBox(width: 4),
                    Text(
                      item.originalWord,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: textColor,
                        decoration: item.status == WordMatchStatus.missed
                            ? TextDecoration.lineThrough
                            : null,
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildMiniStat({
    required String title,
    required String value,
    required String subtitle,
    required IconData icon,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 22),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                Text(value, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: color)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFatigueResultsView(
      BuildContext context, VisualFatigueResult result) {
    final score = result.fatigueIndex;
    final scoreColor = score < 35
        ? AppColors.success
        : (score < 65 ? const Color(0xFFF1C40F) : AppColors.error);

    final levelLabel = result.fatigueLevelLabel;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 1. Gauge Score VFI
        Center(
          child: Column(
            children: [
              Text(AppLocalizations.of(context)!.indiceDeFatigueVisuelleVocaleVfi,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppColors.primaryNavy,
                  fontFamily: 'Poppins',
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: 180,
                height: 180,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    SizedBox(
                      width: 180,
                      height: 180,
                      child: CircularProgressIndicator(
                        value: score / 100,
                        strokeWidth: 12,
                        backgroundColor: AppColors.surfaceContainerHighest,
                        valueColor: AlwaysStoppedAnimation(scoreColor),
                      ),
                    ),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '${score.toStringAsFixed(0)}%',
                          style: TextStyle(
                            fontSize: 32,
                            color: scoreColor,
                            fontWeight: FontWeight.bold,
                            fontFamily: 'Poppins',
                          ),
                        ),
                        const SizedBox(height: 4),
                        Icon(
                          score < 35
                              ? Icons.check_circle_rounded
                              : (score < 65
                                  ? Icons.warning_amber_rounded
                                  : Icons.cancel_rounded),
                          color: scoreColor,
                          size: 24,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          levelLabel,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: scoreColor,
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 28),

        // 2. Detailed Performance Cards
        Text(AppLocalizations.of(context)!.detailDesEpreuves,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: AppColors.primaryNavy,
            fontFamily: 'Poppins',
          ),
        ),
        const SizedBox(height: 12),
        _buildMetricDetailCard(
          title: AppLocalizations.of(context)!.seuilCffFusionLumineuse,
          subtitle:
              '${result.cff.thresholdHz.toStringAsFixed(1)} Hz (Baisse oculaire : ${result.cff.fatigueDropPercentage.toStringAsFixed(1)}%)',
          icon: Icons.remove_red_eye_rounded,
          color: const Color(0xFF0EA5E9),
        ),
        const SizedBox(height: 10),
        _buildMetricDetailCard(
          title: AppLocalizations.of(context)!.sensibiliteAuContrasteLandolt,
          subtitle:
              'Min perçu : ${result.contrast.minContrastPercentage.toInt()}% | Temps de réaction : ${result.contrast.meanReactionTimeMs.round()} ms',
          icon: Icons.contrast_rounded,
          color: const Color(0xFFF59E0B),
        ),
        const SizedBox(height: 10),
        _buildMetricDetailCard(
          title: AppLocalizations.of(context)!.vitesseVocaleEtWhisperStt,
          subtitle:
              '${result.reading.wpm.round()} WPM | Détection anomalies : ${result.reading.anomalyAccuracy.round()}%',
          icon: Icons.mic_rounded,
          color: const Color(0xFF10B981),
        ),
        const SizedBox(height: 28),

        // 3. Clinical AI Analysis Card
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: AppColors.primaryFixed.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.primaryFixedDim),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.psychology, color: AppColors.primary, size: 26),
                  SizedBox(width: 10),
                  Text(AppLocalizations.of(context)!.analyseIaCliniqueDeFatigue,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      color: AppColors.onPrimaryFixedVariant,
                      fontFamily: 'Poppins',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                'Synthèse : ${score < 35 ? "Excellente endurance visuelle et fluidité vocale. Aucun signe d'asténopie." : (score < 65 ? "Fatigue visuelle et vocalisation modérée. Une baisse du débit de parole et de contraste est notée." : "Fatigue visuelle et baisse de vigilance installées. Risque élevé au volant.")}',
                style: const TextStyle(
                  fontSize: 13,
                  height: 1.4,
                  color: AppColors.textDark,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'Recommandation IA : ${score < 35 ? "Poursuivez la conduite en observant les pauses réglementaires." : (score < 65 ? "Accordez-vous une pause de 15 minutes loin des écrans." : "PAUSE IMPÉRATIVE : Arrêtez-vous dans une zone sécurisée.")}',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: AppColors.primaryNavy,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 28),

        // 4. Action Buttons
        CaredriveButton(
          label: AppLocalizations.of(context)!.consulterLattestationDeFatigue,
          icon: Icons.article_rounded,
          onPressed: () => context.push('/certificat-medical'),
        ),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          height: 50,
          child: OutlinedButton.icon(
            onPressed: () => context.go('/dashboard'),
            icon: const Icon(Icons.home_rounded),
            label: Text(AppLocalizations.of(context)!.retourAuTableauDeBord),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.primaryNavy,
              side: const BorderSide(color: AppColors.primaryNavy),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(9999),
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),
      ],
    );
  }

  Widget _buildMetricDetailCard({
    required String title,
    required String subtitle,
    required IconData icon,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.primaryNavy.withValues(alpha: 0.1)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.15),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: color, size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                    color: AppColors.primaryNavy,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
