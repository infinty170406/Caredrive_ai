import 'dart:async';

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

  /// Libère les ressources de la caméra.
  void dispose();
}

/// Implémentation préparatoire (stubbed) du service de gaze-tracking.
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
  }

  @override
  Future<void> stopTracking() async {
    _isTracking = false;
  }

  @override
  bool get isFixationMaintained => true;

  @override
  int get fixationLossesCount => _fixationLosses;

  @override
  Stream<bool> get fixationStream => _controller.stream;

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
