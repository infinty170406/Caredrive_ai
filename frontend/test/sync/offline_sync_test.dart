import 'dart:math' as math;
import 'package:flutter_test/flutter_test.dart';
import 'package:caredrive_ai/core/sync/exponential_backoff.dart';
import 'package:caredrive_ai/core/sync/offline_sync_manager.dart';
import 'package:caredrive_ai/core/sync/sync_entities.dart';

void main() {
  group('ExponentialBackoff', () {
    test('première tentative : t_init + gigue ∈ [2 s, 7 s]', () {
      final backoff = ExponentialBackoff(random: math.Random(42));
      for (var i = 0; i < 50; i++) {
        final d = backoff.delayFor(0);
        expect(d.inMilliseconds, greaterThanOrEqualTo(2000));
        expect(d.inMilliseconds, lessThanOrEqualTo(2000 + 5000));
      }
    });

    test('plafond à 300 s (t_max)', () {
      final backoff = ExponentialBackoff(random: math.Random(42));
      for (var attempt = 0; attempt < 20; attempt++) {
        final d = backoff.delayFor(attempt);
        expect(d.inMilliseconds,
            lessThanOrEqualTo(300 * 1000 + 5000));
      }
    });

    test('croissance : 2 s · 2ⁿ', () {
      final backoff = ExponentialBackoff(random: math.Random(7));
      final d1 = backoff.delayFor(1).inMilliseconds - 0; // base = 4000
      expect(d1, greaterThanOrEqualTo(4000));
      final d2 = backoff.delayFor(2).inMilliseconds; // base = 8000
      expect(d2, greaterThanOrEqualTo(8000));
      expect(d2, greaterThanOrEqualTo(d1));
    });

    test('nextDelayFor lit syncAttempts de l\'entité', () {
      final backoff = ExponentialBackoff(random: math.Random(1));
      final entity = DriverProfile.newLocal(
        id: 'p1',
        nationalId: '0001',
        firstName: 'A',
        lastName: 'B',
        birthDate: DateTime(1990),
        gender: 'M',
        licenseClassTargeted: 'B',
      ).copyWith(syncAttempts: 3);
      final d = backoff.nextDelayFor(entity);
      // base = 2000 · 2³ = 16000 ms
      expect(d.inMilliseconds, greaterThanOrEqualTo(16000));
    });

    test('attempt négatif ramené à zéro', () {
      final backoff = ExponentialBackoff(random: math.Random(3));
      expect(backoff.delayFor(-5).inMilliseconds, greaterThanOrEqualTo(2000));
    });
  });

  group('resolveLastWriteWins', () {
    final base = DateTime.utc(2024, 1, 1);

    DriverProfile profile(DateTime updatedAt) => DriverProfile.newLocal(
          id: 'p1',
          nationalId: '0001',
          firstName: 'A',
          lastName: 'B',
          birthDate: DateTime(1990),
          gender: 'M',
          licenseClassTargeted: 'B',
        ).copyWith(updatedAt: updatedAt);

    test('l\'entité la plus récente l\'emporte', () {
      final older = profile(base);
      final newer = profile(base.add(const Duration(minutes: 5)));
      expect(resolveLastWriteWins(local: older, remote: newer).id, 'p1');
      expect(resolveLastWriteWins(local: older, remote: newer).updatedAt,
          newer.updatedAt);
    });

    test('le local l\'emporte si plus récent que le serveur', () {
      final local = profile(base.add(const Duration(minutes: 9)));
      final remote = profile(base.add(const Duration(minutes: 5)));
      expect(resolveLastWriteWins(local: local, remote: remote).updatedAt,
          local.updatedAt);
    });
  });

  group('DriverProfile — conventions sync', () {
    test('newLocal initialise client_created_at et is_synced=false', () {
      final p = DriverProfile.newLocal(
        id: 'p1',
        nationalId: '0001',
        firstName: 'A',
        lastName: 'B',
        birthDate: DateTime(1990),
        gender: 'M',
        licenseClassTargeted: 'B',
      );
      expect(p.isSynced, isFalse);
      expect(p.syncAttempts, 0);
      expect(p.createdAt, p.updatedAt);
    });

    test('round-trip toSyncJson / fromSyncJson', () {
      final p = DriverProfile.newLocal(
        id: 'p1',
        nationalId: '0001',
        firstName: 'A',
        lastName: 'B',
        birthDate: DateTime(1990, 5, 3),
        gender: 'M',
        phoneNumber: '699000000',
        licenseClassTargeted: 'C',
        hasSpectaclesCorrection: true,
      );
      final restored = DriverProfile.fromSyncJson(p.toSyncJson());
      expect(restored.id, p.id);
      expect(restored.firstName, 'A');
      expect(restored.birthDate, DateTime(1990, 5, 3));
      expect(restored.licenseClassTargeted, 'C');
      expect(restored.hasSpectaclesCorrection, isTrue);
      expect(restored.isSynced, isFalse);
    });
  });
}
