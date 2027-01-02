import 'package:caredrive_ai/l10n/app_localizations.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:permission_handler/permission_handler.dart';
import '../../../../core/platform/desktop_capabilities.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/widgets/caredrive_button.dart';
import '../../../../core/widgets/desktop_adaptive_scaffold.dart';
import '../../../../core/services/voice_recorder_service.dart';
import '../../../../core/services/whisper_service.dart';
import '../../../../core/services/text_comparison_service.dart';
import '../../../../core/services/speech_service.dart';
import '../../../../core/services/voice_alert.dart';
import '../../../../core/ai/gemini_screening_service.dart';
import '../../../admin/data/services/admin_report_service.dart';
import '../../../admin/domain/entities/admin_test_report.dart';
import '../../../profile/presentation/providers/profile_provider.dart';
import '../../data/pdf/vision_report_generator.dart';
import '../../domain/entities/test_entities.dart';
import '../providers/fatigue_provider.dart';
import '../providers/test_session_provider.dart';
import '../services/pdf_direct_download_service.dart';
import 'package:caredrive_ai/features/vision_test/domain/services/fatigue_calculator_service.dart';

class ReadingSpeedTestScreen extends ConsumerStatefulWidget {
  final CffResult cffResult;
  final ContrastSensitivityResult contrastResult;

  const ReadingSpeedTestScreen({
    super.key,
    required this.cffResult,
    required this.contrastResult,
  });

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

  // Phases: 1 = Recording & Transcription, 2 = Results (automatic anomaly detection)
  int _phase = 1;

  // Services Micro, Whisper & Reconnaissance Vocale
  final VoiceRecorderService _recorderService = VoiceRecorderService();
  final WhisperService _whisperService = WhisperService(allowGeminiFallback: true);
  final SpeechService _speechService = SpeechService();

  int _recordingDurationMs = 0;
  bool _isTranscribing = false;
  String _transcribingStep = '';
  String _liveRecognizedWords = '';
  String? _transcriptionErrorMessage;
  TranscriptionErrorType _transcriptionErrorType = TranscriptionErrorType.none;

  WhisperTranscriptionResult? _whisperResult;
  TextComparisonResult? _comparisonResult;

  VisualFatigueResult? _finalResult;

  // Analyse IA & TTS
  bool _isAnalyzingAI = false;
  bool _hasAnalyzedAi = false;
  VisualFatigueAIAnalysis? _aiAnalysis;
  bool _isPlayingTts = false;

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
    VoiceAlert.stop();
    _speechService.dispose();
    _recorderService.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  /// Démarre ou arrête l'enregistrement vocal Dictaphone avec reconnaissance en temps réel
  Future<void> _toggleVoiceRecording() async {
    if (_recorderService.isRecording) {
      try {
        await _speechService.stopListening();
      } catch (_) {}
      final res = await _recorderService.stopRecording();
      _processWhisperTranscription(res['path'] as String, res['durationMs'] as int);
    } else {
      setState(() {
        _transcriptionErrorMessage = null;
        _transcriptionErrorType = TranscriptionErrorType.none;
        _liveRecognizedWords = '';
      });

      final success = await _recorderService.startRecording();
      if (!success && mounted) {
        setState(() {
          _transcriptionErrorMessage = 'Accès au microphone refusé ou non disponible. Veuillez autoriser le micro dans les réglages pour enregistrer votre voix.';
          _transcriptionErrorType = TranscriptionErrorType.permissionDenied;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppLocalizations.of(context)!.accesAuMicrophoneRequisPourEnregistrerLaVoix),
            backgroundColor: AppColors.error,
            action: DesktopCapabilities.supportsPermissionHandler
                ? SnackBarAction(
                    label: 'Paramètres',
                    textColor: Colors.white,
                    onPressed: () {
                      try {
                        openAppSettings();
                      } catch (_) {}
                    },
                  )
                : null,
          ),
        );
        return;
      }

      // Note: AudioRecorder conserve l'accès exclusif au microphone pour garantir un enregistrement WAV pur et sans interruption d'audio focus Android.

      setState(() {});
    }
  }

  /// Transcrit le fichier audio via le Backend Whisper (ou reconnaissance native de secours)
  Future<void> _processWhisperTranscription(String path, int durationMs) async {
    setState(() {
      _isTranscribing = true;
      _transcriptionErrorMessage = null;
      _transcribingStep = "Enregistrement en cours...";
    });

    await Future.delayed(const Duration(milliseconds: 300));
    if (!mounted) return;

    setState(() {
      _transcribingStep = "Analyse de la voix...";
    });

    await Future.delayed(const Duration(milliseconds: 300));
    if (!mounted) return;

    setState(() {
      _transcribingStep = "Transcription en cours...";
    });

    final screenPassage = _wordsData.map((w) => w['word']).join(' ');

    final whisperRes = await _whisperService.transcribeAudio(
      audioPath: path,
      durationMs: durationMs,
      referenceText: screenPassage,
    );

    if (!mounted) return;

    String finalTranscript = '';
    bool fromBackend = false;

    if (whisperRes.isSuccess) {
      finalTranscript = whisperRes.transcript;
      fromBackend = true;
      debugPrint('[ReadingSpeedTest] Transcription obtenue via le backend : "$finalTranscript"');
    } else if (_liveRecognizedWords.trim().isNotEmpty) {
      finalTranscript = _liveRecognizedWords.trim();
      debugPrint('[ReadingSpeedTest] Fallback sur reconnaissance vocale sur appareil : "$finalTranscript"');
    }

    // Gestion explicite des erreurs : ne jamais calculer artificiellement 0 WPM
    if (finalTranscript.trim().isEmpty) {
      debugPrint('[ReadingSpeedTest] Transcription vide ou en échec : ${whisperRes.error}');
      setState(() {
        _isTranscribing = false;
        _transcriptionErrorMessage = whisperRes.error ??
            (_liveRecognizedWords.isEmpty
                ? 'Aucune parole détectée. Veuillez lire le texte à voix haute en face du micro.'
                : 'Erreur lors de la transcription vocale.');
        _transcriptionErrorType = whisperRes.errorType != TranscriptionErrorType.none
            ? whisperRes.errorType
            : TranscriptionErrorType.noSpeechDetected;
        _whisperResult = null;
        _comparisonResult = null;
      });
      return;
    }

    setState(() {
      _transcribingStep = "Alignement & Comparaison orthographique...";
    });

    await Future.delayed(const Duration(milliseconds: 350));
    if (!mounted) return;

    final comparison = TextComparisonService.compareText(
      targetWordsData: _wordsData,
      whisperTranscript: finalTranscript,
      recordingDurationMs: durationMs > 0 ? durationMs : 12000,
    );

    final resolvedWhisperRes = WhisperTranscriptionResult(
      transcript: finalTranscript,
      confidence: whisperRes.confidence > 0 ? whisperRes.confidence : 0.95,
      words: finalTranscript.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList(),
      durationMs: durationMs,
      isWhisperApi: fromBackend,
    );

    setState(() {
      _isTranscribing = false;
      _transcribingStep = "Transcription terminée.";
      _whisperResult = resolvedWhisperRes;
      _comparisonResult = comparison;
      _transcriptionErrorMessage = null;
    });
  }

  /// Calcule l'index de fatigue automatiquement à partir de la comparaison Whisper
  void _calculateFinalFatigueIndex() {
    final comp = _comparisonResult;
    if (comp == null) {
      debugPrint('[FatigueTest] Pas de résultat de comparaison disponible');
      return;
    }

    // Utiliser le service de calcul de fatigue pour une logique centralisée et testable
    final fatigueCalc = FatigueCalculatorService();
    final calculation = fatigueCalc.calculateFatigueIndex(
      cffResult: widget.cffResult,
      contrastResult: widget.contrastResult,
      comparisonResult: comp,
      recordingDurationMs: _recordingDurationMs > 0 ? _recordingDurationMs : 15000,
      whisperConfidence: _whisperResult?.confidence ?? 0.0,
    );

    final finalRes = VisualFatigueResult(
      testedAt: DateTime.now(),
      cff: widget.cffResult,
      contrast: widget.contrastResult,
      reading: calculation.readingResult,
      fatigueIndex: calculation.fatigueIndex,
      evaluationMode: ReadingEvaluationMode.automatic,
      readingTimeMs: calculation.readingTimeMs,
      correctlyIdentifiedWords: calculation.correctCount,
      incorrectlyIdentifiedWords: calculation.incorrectCount,
      missedWords: calculation.missedCount,
      pronunciationErrors: calculation.incorrectCount,
      transcriptionConfidence: _whisperResult?.confidence ?? 0.0,
      usedFallback: false,
    );

    ref.read(fatigueProvider.notifier).setFatigueResult(finalRes);
    debugPrint('[FatigueTest] Résultat final calculé (mode=automatique, fatigueIndex=${finalRes.fatigueIndex.toStringAsFixed(1)})');

    setState(() {
      _finalResult = finalRes;
      _phase = 3;
      _isAnalyzingAI = true;
    });

    _performAiAnalysisAndSpeech(finalRes);
  }

  /// Appelle l'analyse IA UNIQUEMENT APRÈS la finalisation des résultats et gère la prononciation vocale unique
  Future<void> _performAiAnalysisAndSpeech(VisualFatigueResult result) async {
    if (_hasAnalyzedAi) return;
    _hasAnalyzedAi = true;

    debugPrint('[FatigueTest] Demande d\'analyse IA');
    final aiService = GeminiScreeningService();
    final analysis = await aiService.analyzeVisualFatigueResult(result: result);

    if (!mounted) return;
    setState(() {
      _aiAnalysis = analysis;
      _isAnalyzingAI = false;
    });

    // Transmission automatique du bilan de fatigue visuelle (VFI) vers l'Admin (Firestore + E-mail)
    try {
      final candidate = ref.read(candidateProvider);
      final profile = ref.read(userProfileProvider).profile;
      final candidateName = candidate?.fullName.isNotEmpty == true
          ? candidate!.fullName
          : (profile?.name ?? 'Conducteur');
      final adminReport = AdminTestReport.fromVisualFatigue(
        result: result,
        candidateName: candidateName,
        candidateEmail: profile?.email ?? '',
        phoneNumber: candidate?.phoneNumber ?? profile?.phone ?? '',
        nationalId: candidate?.nationalId ?? '',
        licenseClass: candidate?.licenseClassTargeted.code ?? 'B',
        region: candidate?.region ?? '',
        aiSummary: analysis.summary,
      );
      unawaited(AdminReportService().submitReportAndNotifyAdmin(adminReport));
    } catch (e) {
      debugPrint('[FatigueTest] Transmission rapport admin ignorée: $e');
    }

    debugPrint('[FatigueTest] Préparation du texte TTS');
    final textToSpeak = '''
Votre test de fatigue visuelle est terminé.
Votre score de fatigue est de ${result.fatigueIndex.round()} pour cent, niveau ${result.fatigueLevelLabel}.
${analysis.summary}
${analysis.interpretation}
${analysis.recommendations}
''';

    debugPrint('[FatigueTest] Prononciation du résultat final');
    setState(() => _isPlayingTts = true);
    await VoiceAlert.speak(textToSpeak, languageCode: 'fr');
    if (mounted) setState(() => _isPlayingTts = false);
  }

  Future<void> _toggleResultsTts() async {
    if (_finalResult == null || _aiAnalysis == null) return;
    if (_isPlayingTts) {
      await VoiceAlert.stop();
      if (mounted) setState(() => _isPlayingTts = false);
      return;
    }

    final textToSpeak = '''
Votre score de fatigue visuelle est de ${_finalResult!.fatigueIndex.round()} pour cent, niveau ${_finalResult!.fatigueLevelLabel}.
${_aiAnalysis!.summary}
${_aiAnalysis!.interpretation}
${_aiAnalysis!.recommendations}
''';
    setState(() => _isPlayingTts = true);
    await VoiceAlert.speak(textToSpeak, languageCode: 'fr');
    if (mounted) setState(() => _isPlayingTts = false);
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
            Expanded(
              child: Text(
                _phase == 3 ? AppLocalizations.of(context)!.bilanFatigueVisuelle : AppLocalizations.of(context)!.testVocalWhisperEtLecture,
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
          maxWidth: 1040,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final isWide = constraints.maxWidth >= 820;
              return Padding(
                padding: EdgeInsets.all(isWide ? 24.0 : 16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (_phase == 1) ...[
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
                            Icon(Icons.mic_rounded, size: 16, color: AppColors.primaryNavy),
                            SizedBox(width: 6),
                            Text(
                              'Étape 3/3 • Vitesse Vocale & Dictaphone',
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
                      _buildVoiceRecordingInstructions(),
                      const SizedBox(height: 16),
                      Expanded(
                        child: SingleChildScrollView(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (isWide)
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Expanded(flex: 3, child: _buildScreenTextCard()),
                                    const SizedBox(width: 20),
                                    Expanded(flex: 2, child: _buildDictaphoneRecorderCard()),
                                  ],
                                )
                              else ...[
                                _buildScreenTextCard(),
                                const SizedBox(height: 16),
                                _buildDictaphoneRecorderCard(),
                              ],
                              if (_isTranscribing) ...[
                                const SizedBox(height: 20),
                                _buildWhisperLoadingCard(),
                              ],
                              if (_transcriptionErrorMessage != null && !_isTranscribing) ...[
                                const SizedBox(height: 20),
                                _buildTranscriptionErrorCard(),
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
                      Align(
                        alignment: isWide ? Alignment.centerRight : Alignment.center,
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            maxWidth: isWide ? 420 : double.infinity,
                          ),
                          child: _comparisonResult != null && !_isTranscribing
                              ? CaredriveButton(
                                  onPressed: _calculateFinalFatigueIndex,
                                  label: AppLocalizations.of(context)!.validerEtObtenirLeBilanComplet,
                                  icon: Icons.assessment_rounded,
                                )
                              : (_transcriptionErrorMessage != null && !_isTranscribing
                                  ? CaredriveButton(
                                      onPressed: _toggleVoiceRecording,
                                      label: 'Réessayer l\'enregistrement',
                                      icon: Icons.refresh_rounded,
                                    )
                                  : (!_recorderService.isRecording && !_isTranscribing
                                      ? CaredriveButton(
                                          onPressed: _toggleVoiceRecording,
                                          label: AppLocalizations.of(context)!.demarrerLenregistrementVocal,
                                          icon: Icons.mic_rounded,
                                        )
                                      : const SizedBox.shrink())),
                        ),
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
              );
            },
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
          const Icon(Icons.record_voice_over_rounded, color: AppColors.secondary, size: 24),
          const SizedBox(width: 12),
          Expanded(
            child: Text(AppLocalizations.of(context)!.phase12EnregistrezVotreVoixAVoix,
              style: const TextStyle(color: AppColors.textDark, fontSize: 13, height: 1.3),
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
                style: const TextStyle(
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
              Expanded(
                child: Row(
                  children: [
                    Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: isRecording ? const Color(0xFFEF4444) : Colors.grey,
                        boxShadow: isRecording
                            ? [
                                BoxShadow(
                                  color: const Color(0xFFEF4444).withValues(alpha: 0.6),
                                  blurRadius: 8,
                                  spreadRadius: 2,
                                )
                              ]
                            : null,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        isRecording ? AppLocalizations.of(context)!.enregistrementEnCoursUpper : AppLocalizations.of(context)!.dictaphoneVocalUpper,
                        overflow: TextOverflow.ellipsis,
                        maxLines: 1,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0.5,
                          color: isRecording ? Colors.white : AppColors.primaryNavy,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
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

          // Visualiseur dynamique d'ondes d'amplitude audio
          Container(
            height: 52,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: isRecording
                  ? Colors.black.withValues(alpha: 0.3)
                  : AppColors.primaryNavy.withValues(alpha: 0.04),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: isRecording
                    ? const Color(0xFFEF4444).withValues(alpha: 0.35)
                    : Colors.transparent,
              ),
            ),
            child: StreamBuilder<List<double>>(
              stream: _recorderService.amplitudeStream,
              builder: (context, snapshot) {
                final amps = snapshot.data ?? List.generate(28, (_) => 0.0);
                return Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: List.generate(amps.length, (idx) {
                    final normalizedVal = amps[idx];
                    // Hauteur 100% fidèle au son vocal capté en direct par le micro (sans cloche artificielle)
                    // Silence = 4.0 px (ligne de repos), voix articulée = jusqu'à 38.0 px
                    final height = isRecording
                        ? (4.0 + normalizedVal * 34.0).clamp(4.0, 38.0)
                        : 4.0;

                    return AnimatedContainer(
                      duration: const Duration(milliseconds: 40),
                      curve: Curves.easeOutQuad,
                      width: 4.0,
                      height: height,
                      decoration: BoxDecoration(
                        gradient: isRecording && normalizedVal > 0.15
                            ? const LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  Color(0xFFEF4444),
                                  Color(0xFFF59E0B),
                                ],
                              )
                            : null,
                        color: isRecording
                            ? (normalizedVal > 0.15
                                ? null
                                : const Color(0xFFEF4444).withValues(alpha: 0.35))
                            : AppColors.primaryNavy.withValues(alpha: 0.25),
                        borderRadius: BorderRadius.circular(3),
                        boxShadow: isRecording && normalizedVal > 0.45
                            ? [
                                BoxShadow(
                                  color: const Color(0xFFEF4444).withValues(alpha: 0.5),
                                  blurRadius: 6,
                                  spreadRadius: 1,
                                )
                              ]
                            : null,
                      ),
                    );
                  }),
                );
              },
            ),
          ),
          if (isRecording) ...[
            const SizedBox(height: 8),
            const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.graphic_eq_rounded, color: Color(0xFFEF4444), size: 15),
                SizedBox(width: 6),
                Flexible(
                  child: Text(
                    'Microphone actif — Enregistrement en cours',
                    overflow: TextOverflow.ellipsis,
                    maxLines: 1,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: Colors.white70,
                    ),
                  ),
                ),
              ],
            ),
          ],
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
            style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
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
              Expanded(
                child: Text(
                  _whisperResult?.isWhisperApi == true ? AppLocalizations.of(context)!.resultatWhisperApi : AppLocalizations.of(context)!.resultatWhisperIa,
                  overflow: TextOverflow.ellipsis,
                  maxLines: 1,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                    color: AppColors.primaryNavy,
                    fontFamily: 'Poppins',
                  ),
                ),
              ),
              const SizedBox(width: 8),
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
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppColors.primaryNavy),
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
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppColors.primaryNavy),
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
                style: const TextStyle(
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
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: AppColors.primaryNavy,
            fontFamily: 'Poppins',
          ),
        ),
        const SizedBox(height: 12),
        _buildMetricDetailCard(
          title: "1. Seuil CFF (Fusion Lumineuse)",
          subtitle:
              '${result.cff.thresholdHz.toStringAsFixed(1)} Hz (Réf. repos: 42 Hz) • ${result.cff.thresholdHz >= 38.0 ? "Vigilance normale" : "Fatigue centrale"}',
          icon: Icons.remove_red_eye_rounded,
          color: const Color(0xFF0EA5E9),
        ),
        const SizedBox(height: 10),
        _buildMetricDetailCard(
          title: "2. Sensibilité au Contraste (Landolt)",
          subtitle:
              'Min perçu : ${result.contrast.minContrastPercentage.toInt()}% • TR moyen : ${result.contrast.meanReactionTimeMs.round()} ms • ${result.contrast.minContrastPercentage <= 10 ? "Excellente" : (result.contrast.minContrastPercentage <= 25 ? "Moyenne" : "Dégradée")}',
          icon: Icons.contrast_rounded,
          color: const Color(0xFFF59E0B),
        ),
        const SizedBox(height: 10),
        _buildMetricDetailCard(
          title: "3. Vitesse Vocale & Dictaphone (Whisper)",
          subtitle:
              'Débit : ${result.reading.wpm.round()} WPM • Fidélité : ${result.reading.anomalyAccuracy.round()}% • ${result.reading.wpm >= 130 ? "Débit fluide" : (result.reading.wpm >= 90 ? "Débit ralenti" : "Débit hésitant")}',
          icon: Icons.mic_rounded,
          color: const Color(0xFF10B981),
        ),
        const SizedBox(height: 28),

        // 3. Clinical AI Analysis Card
        if (_isAnalyzingAI) ...[
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.secondary.withValues(alpha: 0.3)),
            ),
            child: const Column(
              children: [
                SizedBox(
                  width: 32,
                  height: 32,
                  child: CircularProgressIndicator(strokeWidth: 3, color: AppColors.secondary),
                ),
                SizedBox(height: 14),
                Text(
                  "Analyse personnalisée de vos résultats...",
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppColors.primaryNavy),
                ),
                SizedBox(height: 4),
                Text(
                  "L'intelligence clinique analyse vos indicateurs physiologiques et vocaux...",
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                ),
              ],
            ),
          ),
        ] else if (_aiAnalysis != null) ...[
          _buildClinicalAiCard(_aiAnalysis!),
        ],
        const SizedBox(height: 28),

        // 4. Action Buttons
        CaredriveButton(
          label: AppLocalizations.of(context)!.consulterLattestationDeFatigue,
          icon: Icons.download_rounded,
          onPressed: () {
            PdfDirectDownloadService.downloadReport(
              context: context,
              ref: ref,
              reportType: ReportType.visualFatigue,
              visualFatigueResult: _finalResult,
              aiAnalysis: _aiAnalysis?.fullText,
            );
          },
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

  Widget _buildTranscriptionErrorCard() {
    final title = _transcriptionErrorType == TranscriptionErrorType.noSpeechDetected
        ? "Aucune parole détectée"
        : (_transcriptionErrorType == TranscriptionErrorType.networkError
            ? "Erreur réseau"
            : (_transcriptionErrorType == TranscriptionErrorType.serverError
                ? "Erreur du serveur de transcription"
                : (_transcriptionErrorType == TranscriptionErrorType.permissionDenied
                    ? "Permission microphone refusée"
                    : "Erreur de transcription")));

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.red.shade50,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.red.shade300),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.error_outline_rounded, color: AppColors.error, size: 24),
              const SizedBox(width: 8),
              Text(
                title,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                  color: AppColors.error,
                  fontFamily: 'Poppins',
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            _transcriptionErrorMessage ?? "Une erreur est survenue lors de l'enregistrement ou de la transcription.",
            style: const TextStyle(fontSize: 13, color: AppColors.textDark, height: 1.4),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _toggleVoiceRecording,
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: const Text("Réessayer l'enregistrement"),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryNavy,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ),
          if (_transcriptionErrorType == TranscriptionErrorType.permissionDenied &&
              DesktopCapabilities.supportsPermissionHandler) ...[
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () {
                  try {
                    openAppSettings();
                  } catch (_) {}
                },
                icon: const Icon(Icons.settings_outlined, size: 18),
                label: const Text("Ouvrir les Paramètres de l'appareil"),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.primaryNavy,
                  side: const BorderSide(color: AppColors.primaryNavy),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildClinicalAiCard(VisualFatigueAIAnalysis ai) {
    final isAI = ai.isFromAI;
    final cardTitle = isAI ? "Analyse personnalisée" : "Interprétation de vos résultats";

    return Container(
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
              Icon(isAI ? Icons.psychology : Icons.lightbulb_outline, color: AppColors.primary, size: 26),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  cardTitle,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                    color: AppColors.onPrimaryFixedVariant,
                    fontFamily: 'Poppins',
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: isAI ? AppColors.secondary.withValues(alpha: 0.15) : Colors.grey.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  isAI ? "IA" : "Déterministe",
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: isAI ? AppColors.secondary : AppColors.textSecondary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            ai.summary,
            style: const TextStyle(fontSize: 13, height: 1.45, fontWeight: FontWeight.w600, color: AppColors.primaryNavy),
          ),
          const SizedBox(height: 10),
          Text(
            ai.interpretation,
            style: const TextStyle(fontSize: 13, height: 1.4, color: AppColors.textDark),
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.7),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.primary.withValues(alpha: 0.15)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.info_outline, size: 18, color: AppColors.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    ai.recommendations,
                    style: const TextStyle(fontSize: 12, height: 1.35, fontWeight: FontWeight.w500, color: AppColors.primaryNavy),
                  ),
                ),
              ],
            ),
          ),
          if (ai.orientation.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              ai.orientation,
              style: const TextStyle(fontSize: 12, fontStyle: FontStyle.italic, color: AppColors.textSecondary),
            ),
          ],
          const SizedBox(height: 14),
          OutlinedButton.icon(
            onPressed: _toggleResultsTts,
            icon: Icon(_isPlayingTts ? Icons.stop_circle_rounded : Icons.volume_up_rounded, size: 18),
            label: Text(_isPlayingTts ? "Arrêter la lecture" : "Écouter l'analyse vocale"),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.primary,
              side: const BorderSide(color: AppColors.primary),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              visualDensity: VisualDensity.compact,
            ),
          ),
        ],
      ),
    );
  }
}
