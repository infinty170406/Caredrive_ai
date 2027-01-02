import 'exponential_backoff.dart';

/// Modèle de base pour toutes les entités synchronisables (offline-first).
///
/// Chaque entité locale hérite de `SyncModel` afin de suivre son état de
/// synchronisation : UUID v4 généré localement, horodatages client, drapeau
/// `isSynced`, compteur de tentatives `syncAttempts` et dernière erreur.
abstract class SyncModel implements SyncModelBackoff {
  final String id;
  final DateTime createdAt;
  final DateTime updatedAt;
  final bool isSynced;
  @override
  final int syncAttempts;
  final String? lastSyncError;

  const SyncModel({
    required this.id,
    required this.createdAt,
    required this.updatedAt,
    this.isSynced = false,
    this.syncAttempts = 0,
    this.lastSyncError,
  });

  /// Copie avec remplacement des champs de synchronisation.
  SyncModel copyWith({
    DateTime? updatedAt,
    bool? isSynced,
    int? syncAttempts,
    String? lastSyncError,
  });

  /// Sérialisation pour la persistance locale et la synchronisation distante.
  Map<String, dynamic> toSyncJson();
}

/// Alias : clé de tri des files de synchronisation.
typedef SyncPriority = int;
