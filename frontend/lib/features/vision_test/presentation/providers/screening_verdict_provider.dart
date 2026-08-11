import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/entities/test_entities.dart';
import '../../domain/services/scoring_engine.dart';
import 'test_session_provider.dart';

/// Verdict réglementaire calculé à partir de la session et du candidat.
final screeningVerdictProvider = Provider<AptitudeVerdict>((ref) {
  final session = ref.watch(testSessionProvider);
  final candidate = ref.watch(candidateProvider);
  if (candidate == null) {
    return AptitudeVerdict(status: session.aptitude, items: const []);
  }
  return const ScoringEngine().evaluate(session: session, candidate: candidate);
});

/// État du consentement explicite (Loi n° 2024/017, art. 41).
final consentProvider = StateNotifierProvider<ConsentNotifier, ConsentState>((ref) {
  return ConsentNotifier();
});

class ConsentState {
  final bool consentGiven;
  final DateTime? consentedAt;
  final String? consentVersion;

  const ConsentState({
    this.consentGiven = false,
    this.consentedAt,
    this.consentVersion,
  });
}

class ConsentNotifier extends StateNotifier<ConsentState> {
  ConsentNotifier() : super(const ConsentState());

  static const currentVersion = 'v1.0-2024';

  void grant() {
    state = ConsentState(
      consentGiven: true,
      consentedAt: DateTime.now().toUtc(),
      consentVersion: currentVersion,
    );
  }

  void withdraw() => state = const ConsentState();

  void reset() => state = const ConsentState();
}
