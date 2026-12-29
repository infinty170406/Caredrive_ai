import 'dart:math' as math;
import '../entities/clinical_test_models.dart';

/// Spécification d'apparition d'un stimulus visuel clinique.
class StimulusConfig {
  final String id;
  final double x; // [-1.0, 1.0]
  final double y; // [-1.0, 1.0]
  final String quadrant;
  final String fixationCorner;
  final double intensity; // [0.1, 1.0]
  final double sizePx;
  final int durationMs; // [150, 200]
  final int interStimulusDelayMs; // [500, 1100]
  final bool isFalsePositiveCheck;
  final bool isFalseNegativeCheck;
  final bool isRepeat;
  final String? originalPointId;

  const StimulusConfig({
    required this.id,
    required this.x,
    required this.y,
    required this.quadrant,
    required this.fixationCorner,
    required this.intensity,
    required this.sizePx,
    required this.durationMs,
    required this.interStimulusDelayMs,
    this.isFalsePositiveCheck = false,
    this.isFalseNegativeCheck = false,
    this.isRepeat = false,
    this.originalPointId,
  });
}

/// Configuration centralisée et modifiable des stimuli du champ visuel
/// calibrée pour une accessibilité optimale des conducteurs seniors.
class VisualFieldStimulusSettings {
  final int minDurationMs;
  final int maxDurationMs;
  final double minSizePx;
  final double maxSizePx;
  final double minIntensity;
  final double maxIntensity;
  final int minInterStimulusDelayMs;
  final int maxInterStimulusDelayMs;
  final int postStimulusResponseWindowMs;

  const VisualFieldStimulusSettings({
    this.minDurationMs = 250,
    this.maxDurationMs = 350,
    this.minSizePx = 18.0,
    this.maxSizePx = 28.0,
    this.minIntensity = 0.45,
    this.maxIntensity = 1.0,
    this.minInterStimulusDelayMs = 800,
    this.maxInterStimulusDelayMs = 1300,
    this.postStimulusResponseWindowMs = 700,
  });

  /// Profil adapté aux seniors (affichage plus long et stimulus plus large)
  static const VisualFieldStimulusSettings seniorAccessible =
      VisualFieldStimulusSettings();

  /// Profil standard dynamique
  static const VisualFieldStimulusSettings standardSpeed =
      VisualFieldStimulusSettings(
    minDurationMs: 200,
    maxDurationMs: 280,
    minSizePx: 14.0,
    maxSizePx: 22.0,
    minIntensity: 0.35,
    maxIntensity: 1.0,
    minInterStimulusDelayMs: 600,
    maxInterStimulusDelayMs: 1100,
    postStimulusResponseWindowMs: 500,
  );

  /// Profil de dépistage rapide (réduit la durée totale du champ visuel à ~35-45 s)
  static const VisualFieldStimulusSettings fastScreening =
      VisualFieldStimulusSettings(
    minDurationMs: 250,
    maxDurationMs: 320,
    minSizePx: 18.0,
    maxSizePx: 26.0,
    minIntensity: 0.45,
    maxIntensity: 1.0,
    minInterStimulusDelayMs: 350,
    maxInterStimulusDelayMs: 550,
    postStimulusResponseWindowMs: 450,
  );
}

/// Générateur de stimuli visuels pour le protocole Melbourne Rapid Fields.
class StimulusGenerator {
  final math.Random _random;
  final VisualFieldStimulusSettings settings;

  StimulusGenerator({
    math.Random? random,
    this.settings = VisualFieldStimulusSettings.seniorAccessible,
  }) : _random = random ?? math.Random();

  /// Génère la séquence de stimuli pour un coin de fixation spécifique.
  List<StimulusConfig> generateSequenceForCorner({
    required String fixationCorner,
    required List<VisualFieldGridPoint> previouslySeenPoints,
    int gridColumns = 4,
    int gridRows = 4,
  }) {
    final list = <StimulusConfig>[];
    int counter = 0;

    // Définition de la plage de grille selon le coin de fixation
    // (L'écran disponible s'étend à l'opposé de la croix de fixation)
    double minX = -0.7, maxX = 0.7;
    double minY = -0.7, maxY = 0.7;

    switch (fixationCorner) {
      case 'bas_gauche':
        minX = -0.6; maxX = 0.8;
        minY = -0.8; maxY = 0.6;
        break;
      case 'bas_droite':
        minX = -0.8; maxX = 0.6;
        minY = -0.8; maxY = 0.6;
        break;
      case 'haut_droite':
        minX = -0.8; maxX = 0.6;
        minY = -0.6; maxY = 0.8;
        break;
      case 'haut_gauche':
        minX = -0.6; maxX = 0.8;
        minY = -0.6; maxY = 0.8;
        break;
    }

    final stepX = (maxX - minX) / (gridColumns - 1);
    final stepY = (maxY - minY) / (gridRows - 1);

    final points = <(double, double)>[];
    for (int r = 0; r < gridRows; r++) {
      for (int c = 0; c < gridColumns; c++) {
        final x = minX + c * stepX;
        final y = minY + r * stepY;
        // Ignorer les points trop proches du coin de fixation lui-même
        if (_isTooCloseToCorner(x, y, fixationCorner)) continue;
        points.add((x, y));
      }
    }

    points.shuffle(_random);

    for (final pt in points) {
      counter++;
      final duration = settings.minDurationMs +
          (settings.maxDurationMs > settings.minDurationMs
              ? _random.nextInt(settings.maxDurationMs - settings.minDurationMs + 1)
              : 0);
      final delay = settings.minInterStimulusDelayMs +
          (settings.maxInterStimulusDelayMs > settings.minInterStimulusDelayMs
              ? _random.nextInt(settings.maxInterStimulusDelayMs - settings.minInterStimulusDelayMs + 1)
              : 0);
      final intensity = settings.minIntensity +
          _random.nextDouble() * (settings.maxIntensity - settings.minIntensity);
      final sizePx = settings.minSizePx +
          _random.nextDouble() * (settings.maxSizePx - settings.minSizePx);

      list.add(StimulusConfig(
        id: 'stim_${fixationCorner}_$counter',
        x: pt.$1,
        y: pt.$2,
        quadrant: _determineQuadrant(pt.$1, pt.$2),
        fixationCorner: fixationCorner,
        intensity: intensity,
        sizePx: sizePx,
        durationMs: duration,
        interStimulusDelayMs: delay,
      ));

      // Insérer occasionnellement un test de Faux Positif (aucun stimulus affiché)
      if (counter % 5 == 0) {
        list.add(StimulusConfig(
          id: 'fp_${fixationCorner}_$counter',
          x: 0,
          y: 0,
          quadrant: _determineQuadrant(pt.$1, pt.$2),
          fixationCorner: fixationCorner,
          intensity: 0,
          sizePx: 0,
          durationMs: settings.minDurationMs,
          interStimulusDelayMs: settings.minInterStimulusDelayMs,
          isFalsePositiveCheck: true,
        ));
      }

      // Insérer occasionnellement un test de Faux Négatif (stimulus très lumineux sur point vu)
      if (counter % 7 == 0 && previouslySeenPoints.isNotEmpty) {
        final targetPoint =
            previouslySeenPoints[_random.nextInt(previouslySeenPoints.length)];
        list.add(StimulusConfig(
          id: 'fn_${fixationCorner}_$counter',
          x: targetPoint.x,
          y: targetPoint.y,
          quadrant: targetPoint.quadrant,
          fixationCorner: fixationCorner,
          intensity: 1.0, // Luminance maximale
          sizePx: settings.maxSizePx,
          durationMs: settings.maxDurationMs,
          interStimulusDelayMs: settings.minInterStimulusDelayMs,
          isFalseNegativeCheck: true,
        ));
      }
    }

    return list;
  }

  bool _isTooCloseToCorner(double x, double y, String corner) {
    switch (corner) {
      case 'bas_gauche':
        return x < -0.65 && y > 0.65;
      case 'bas_droite':
        return x > 0.65 && y > 0.65;
      case 'haut_droite':
        return x > 0.65 && y < -0.65;
      case 'haut_gauche':
        return x < -0.65 && y < -0.65;
      default:
        return false;
    }
  }

  String _determineQuadrant(double x, double y) {
    if (x >= 0 && y < 0) return 'haut_droite';
    if (x < 0 && y < 0) return 'haut_gauche';
    if (x < 0 && y >= 0) return 'bas_gauche';
    return 'bas_droite';
  }
}
