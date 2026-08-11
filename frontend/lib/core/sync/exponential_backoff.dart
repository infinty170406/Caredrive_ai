import 'dart:math' as math;

/// Stratégie de relance réseau par repli exponentiel avec gigue :
///   t_attente = min(t_max, t_init · 2ⁿ) + rand(0,1) · gigue
///
/// Paramètres réglementaires (cahier de conception §2.3) :
///   t_init = 2 s ; t_max = 300 s ; gigue = 5 s ; n = syncAttempts.
class ExponentialBackoff {
  ExponentialBackoff({
    this.initialDelay = const Duration(seconds: 2),
    this.maxDelay = const Duration(seconds: 300),
    this.jitter = const Duration(seconds: 5),
    math.Random? random,
  }) : _random = random ?? math.Random();

  final Duration initialDelay;
  final Duration maxDelay;
  final Duration jitter;
  final math.Random _random;

  /// Délai d'attente avant la prochaine relance pour `attempt` tentatives
  /// infructueuses (0-indexé : première relance → attempt = 0 → t_init).
  Duration delayFor(int attempt) {
    if (attempt < 0) attempt = 0;
    final baseMs = math.min(
      maxDelay.inMilliseconds,
      initialDelay.inMilliseconds * math.pow(2, attempt).toInt(),
    );
    final jitterMs = _random.nextDouble() * jitter.inMilliseconds;
    return Duration(milliseconds: baseMs + jitterMs.round());
  }

  /// Utilise `syncAttempts` de l'entité pour calculer le prochain délai.
  Duration nextDelayFor(SyncModelBackoff entity) {
    return delayFor(entity.syncAttempts);
  }
}

/// Vue minimale d'une entité synchro pour le calcul du backoff.
abstract class SyncModelBackoff {
  int get syncAttempts;
}
