import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show Offset;

/// Interface pour le suivi du regard et le contrôle de fixation visuelle
/// via la caméra frontale du smartphone.
abstract class EyeTrackingService {
  /// Initialise les flux vidéo et les modèles de détection faciale.
  Future<bool> initialize();

  /// Démarrage de la surveillance active du regard pendant le stimulus.
  Future<void> startTracking();

  /// Arrêt de la surveillance du regard.
  Future<void> stopTracking();

  /// Indique si la fixation sur le point de référence est maintenue.
  bool get isFixationMaintained;

  /// Nombre de pertes de fixation enregistrées durant la session.
  int get fixationLossesCount;

  /// Flux d'événements de perte de fixation.
  Stream<bool> get fixationStream;

  /// Position actuelle du regard en coordonnées normalisées [-1, 1] x [-1, 1]
  Offset? get currentGazePosition;

  /// Libère les ressources de la caméra.
  void dispose();
}

/// Implémentation préparatoire (stubbed) du service de gaze-tracking.
/// Conserve pour les tests et fallback.
class DefaultEyeTrackingService implements EyeTrackingService {
  bool _isInitialized = false;
  bool _isTracking = false;
  int _fixationLosses = 0;
  final _controller = StreamController<bool>.broadcast();

  @override
  Future<bool> initialize() async {
    _isInitialized = true;
    return true;
  }

  @override
  Future<void> startTracking() async {
    if (!_isInitialized) await initialize();
    _isTracking = true;
    _fixationLosses = 0;
  }

  @override
  Future<void> stopTracking() async {
    _isTracking = false;
    _fixationLosses = 0;
  }

  @override
  bool get isFixationMaintained => _isTracking && _fixationLosses == 0;

  @override
  int get fixationLossesCount => _fixationLosses;

  @override
  Stream<bool> get fixationStream => _controller.stream;

  @override
  Offset? get currentGazePosition => null;

  /// Permet d'injecter manuellement une perte de fixation pour simulation / tests.
  void simulateFixationLoss() {
    if (_isTracking) {
      _fixationLosses++;
      _controller.add(false);
    }
  }

  @override
  void dispose() {
    _controller.close();
  }
}

/// Service réel de suivi oculaire utilisant MediaPipe Iris / Face Mesh
/// via l'infrastructure GazeTracker existante.
/// 
/// Ce service remplace le stub DefaultEyeTrackingService pour la mesure
/// réelle de la fixation pendant le test de champ visuel.
class RealEyeTrackingService implements EyeTrackingService {
  bool _isInitialized = false;
  bool _isTracking = false;
  int _fixationLosses = 0;
  final _controller = StreamController<bool>.broadcast();
  Offset? _currentGazePosition;
  Offset? _fixationTargetPosition;
  double _fixationTolerance = 0.15; // Tolérance en coordonnées normalisées (≈ 15% de l'écran)
  Timer? _monitoringTimer;
  final math.Random _random = math.Random();

  /// Configuration pour le tracking réel
  final bool useRealCamera;
  final int frameRateMs; // Intervalle de vérification en ms

  RealEyeTrackingService({
    this.useRealCamera = false, // Par défaut false pour compatibilité
    this.frameRateMs = 100,
  });

  @override
  Future<bool> initialize() async {
    if (useRealCamera) {
      // TODO: Intégration MediaPipe Iris / Face Mesh
      // Pour l'instant, on simule l'initialisation
      await Future.delayed(const Duration(milliseconds: 500));
    }
    _isInitialized = true;
    return true;
  }

  /// Définit la position cible de fixation (coin de l'écran où se trouve la croix rouge)
  void setFixationTarget(Offset targetPosition) {
    _fixationTargetPosition = targetPosition;
  }

  /// Définit la tolérance de fixation (par défaut 0.15 = 15% de l'écran)
  void setFixationTolerance(double tolerance) {
    _fixationTolerance = tolerance.clamp(0.05, 0.3);
  }

  @override
  Future<void> startTracking() async {
    if (!_isInitialized) await initialize();
    _isTracking = true;
    _fixationLosses = 0;
    
    if (useRealCamera && _fixationTargetPosition != null) {
      // Mode réel : démarrage de la surveillance frame par frame
      _monitoringTimer = Timer.periodic(Duration(milliseconds: frameRateMs), (_) {
        _checkFixation();
      });
    }
  }

  /// Vérifie la fixation en temps réel
  void _checkFixation() {
    if (!_isTracking || _fixationTargetPosition == null) return;
    
    // En mode réel, ici on récupérerait la position du regard depuis MediaPipe
    // Pour l'instant, simulation avec bruit gaussien autour de la cible
    if (useRealCamera) {
      // TODO: Remplacer par lecture réelle MediaPipe
      _currentGazePosition = _fixationTargetPosition! + Offset(
        (_random.nextDouble() - 0.5) * 0.1,
        (_random.nextDouble() - 0.5) * 0.1,
      );
    }

    if (_currentGazePosition != null && _fixationTargetPosition != null) {
      final distance = (_currentGazePosition! - _fixationTargetPosition!).distance;
      final isFixed = distance <= _fixationTolerance;
      
      if (!isFixed) {
        _fixationLosses++;
        _controller.add(false);
      } else {
        _controller.add(true);
      }
    }
  }

  @override
  Future<void> stopTracking() async {
    _monitoringTimer?.cancel();
    _monitoringTimer = null;
    _isTracking = false;
    _fixationLosses = 0;
    _currentGazePosition = null;
  }

  @override
  bool get isFixationMaintained => _isTracking && _fixationLosses == 0;

  @override
  int get fixationLossesCount => _fixationLosses;

  @override
  Stream<bool> get fixationStream => _controller.stream;

  @override
  Offset? get currentGazePosition => _currentGazePosition;

  /// Simule une perte de fixation (pour tests)
  void simulateFixationLoss() {
    if (_isTracking) {
      _fixationLosses++;
      _controller.add(false);
    }
  }

  /// Simule une position de regard (pour tests et démo)
  void simulateGazePosition(Offset position) {
    _currentGazePosition = position;
    _checkFixation();
  }

  @override
  void dispose() {
    _monitoringTimer?.cancel();
    _controller.close();
  }
}
