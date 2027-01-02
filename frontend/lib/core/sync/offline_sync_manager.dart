import 'dart:async';
import 'dart:collection';
import 'exponential_backoff.dart';
import 'sync_model.dart';

/// Opération en file d'attente : une entité à synchroniser avec sa priorité.
class SyncOperation {
  final String entityType;
  final SyncModel entity;
  final SyncPriority priority;

  const SyncOperation({
    required this.entityType,
    required this.entity,
    this.priority = 0,
  });
}

/// Transport asynchrone vers le cloud (PowerSync / broker) — abstrait pour
/// permettre la substitution (API HTTP, websocket, RabbitMQ, etc.).
abstract class SyncTransport {
  /// Pousse une entité vers le serveur.
  /// Le serveur peut répondre avec une version plus récente (conflit LWW).
  Future<RemoteSyncResponse> push({
    required String entityType,
    required SyncModel entity,
  });

  /// Tire les modifications distantes plus récentes que `since`.
  Future<List<RemoteSyncResponse>> pull({
    required String entityType,
    required DateTime since,
  });

  /// Indique si un canal réseau valide est disponible.
  Future<bool> get isOnline;
}

/// Réponse distante lors d'une opération de synchronisation.
class RemoteSyncResponse {
  final SyncModel entity;

  const RemoteSyncResponse({required this.entity});
}

/// Résolution de conflit Last-Write-Wins (LWW) sur `updatedAt` :
/// l'entité dont l'horodatage est le plus récent l'emporte.
SyncModel resolveLastWriteWins({required SyncModel local, required SyncModel remote}) {
  if (remote.updatedAt.isAfter(local.updatedAt)) {
    return remote;
  }
  return local;
}

/// File d'attente à priorités : l'entité de priorité la plus basse part en
/// premier (une priorité de 0 = plus haute urgence).
class _PriorityQueue<T extends SyncOperation> {
  final SplayTreeSet<T> _set = SplayTreeSet<T>((a, b) {
    final c = a.priority.compareTo(b.priority);
    if (c != 0) return c;
    return a.entity.id.compareTo(b.entity.id);
  });

  bool get isNotEmpty => _set.isNotEmpty;
  int get length => _set.length;

  void add(T op) => _set.add(op);
  T? removeFirst() {
    if (_set.isEmpty) return null;
    final op = _set.first;
    _set.remove(op);
    return op;
  }
  void removeWhere(bool Function(T) test) => _set.removeWhere(test);
}

/// Orchestrateur de synchronisation locale-première.
///
/// - Les écritures métier passent toujours par la base locale.
/// - `enqueue` regroupe les entités en attente.
/// - `syncPending` pousse/ tire depuis le transport avec résolution LWW.
/// - En cas d'erreur réseau : backoff exponentiel + gigue, puis relance.
class OfflineSyncManager {
  OfflineSyncManager({
    required this.transport,
    ExponentialBackoff? backoff,
    this.isolateMode = false,
  }) : _backoff = backoff ?? ExponentialBackoff();

  final SyncTransport transport;
  final bool isolateMode;
  final _PriorityQueue<SyncOperation> _queue = _PriorityQueue();
  final Map<String, Timer> _retryTimers = {};
  final ExponentialBackoff _backoff;
  final List<SyncResultListener> _listeners = [];

  bool _processing = false;
  bool get isProcessing => _processing;

  int get pendingCount => _queue.length;

  /// Souscription aux résultats de synchronisation (batch terminé).
  Stream<SyncBatchResult> get results => _resultsController.stream;
  final StreamController<SyncBatchResult> _resultsController =
      StreamController<SyncBatchResult>.broadcast();

  /// Ajoute une entité à synchroniser (ou ré-ajoute après conflit local).
  void enqueue({required String entityType, required SyncModel entity, SyncPriority priority = 0}) {
    _queue.removeWhere((op) => op.entity.id == entity.id);
    _queue.add(SyncOperation(entityType: entityType, entity: entity, priority: priority));
    unawaited(processQueue());
  }

  /// Déclenche un cycle de synchronisation de la file d'attente.
  Future<SyncBatchResult> processQueue() async {
    if (_processing) {
      return const SyncBatchResult(synced: 0, failed: 0, errors: []);
    }
    _processing = true;
    var synced = 0;
    var failed = 0;
    final errors = <String>[];

    try {
      while (_queue.isNotEmpty) {
        final op = _queue.removeFirst()!;
        final result = await _syncOne(op);
        if (result.success) {
          synced++;
        } else {
          failed++;
          errors.add('${op.entityType}:${op.entity.id} → ${result.error}');
          _scheduleRetry(op);
        }
      }
    } finally {
      _processing = false;
    }

    final batch = SyncBatchResult(synced: synced, failed: failed, errors: errors);
    if (_resultsController.hasListener) {
      _resultsController.add(batch);
    }
    for (final listener in _listeners) {
      listener(batch);
    }
    return batch;
  }

  Future<_SyncAttempt> _syncOne(SyncOperation op) async {
    try {
      if (!await transport.isOnline) {
        return const _SyncAttempt(false, 'Hors ligne');
      }
      final remote = await transport.push(entityType: op.entityType, entity: op.entity);
      final winner = resolveLastWriteWins(local: op.entity, remote: remote.entity);
      if (winner.id == remote.entity.id && winner.updatedAt.isAfter(op.entity.updatedAt)) {
        // Le serveur est plus récent : il écrasera la base locale.
      }
      return const _SyncAttempt(true, null);
    } catch (e) {
      return _SyncAttempt(false, e.toString());
    }
  }

  /// Planifie une relance selon la politique de repli exponentiel avec gigue.
  void _scheduleRetry(SyncOperation op) {
    _retryTimers[op.entity.id]?.cancel();
    final delay = _backoff.delayFor(op.entity.syncAttempts);
    _retryTimers[op.entity.id] = Timer(delay, () {
      _retryTimers.remove(op.entity.id);
      enqueue(entityType: op.entityType, entity: op.entity, priority: op.priority);
    });
  }

  /// Re-planifie une entité manquée (incrémente syncAttempts, mémorise l'erreur).
  void markFailed(SyncModel entity, String error) {
    final updated = entity.copyWith(
      syncAttempts: entity.syncAttempts + 1,
      lastSyncError: error,
    );
    enqueue(entityType: entity.runtimeType.toString(), entity: updated);
  }

  /// Souscrit un écouteur appelé à chaque fin de cycle de synchronisation.
  void onBatch(SyncResultListener listener) => _listeners.add(listener);

  void dispose() {
    for (final timer in _retryTimers.values) {
      timer.cancel();
    }
    _retryTimers.clear();
    _resultsController.close();
  }
}

class _SyncAttempt {
  final bool success;
  final String? error;
  const _SyncAttempt(this.success, this.error);
}

/// Résultat d'un cycle de synchronisation.
class SyncBatchResult {
  final int synced;
  final int failed;
  final List<String> errors;

  const SyncBatchResult({
    required this.synced,
    required this.failed,
    required this.errors,
  });
}

/// Signature d'un écouteur de résultats de synchronisation.
typedef SyncResultListener = void Function(SyncBatchResult);
