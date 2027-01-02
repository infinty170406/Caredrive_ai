import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';

/// Client REST léger pour Cloud Firestore (API v1) utilisé en secours sur les
/// plateformes Desktop sans SDK natif Firebase (notamment Linux Desktop).
///
/// Permet de lire/écrire les profils `users`, les rapports `admin_reports` et
/// la configuration `app_config/admin` directement sur le projet Firebase
/// `caredrive-ia` sans dépendance externe.
class FirestoreRestClient {
  static final FirestoreRestClient _instance = FirestoreRestClient._internal();
  factory FirestoreRestClient() => _instance;
  FirestoreRestClient._internal();

  static const String projectId = String.fromEnvironment(
    'FIREBASE_PROJECT_ID',
    defaultValue: 'caredrive-ia',
  );

  static const Duration _timeout = Duration(seconds: 5);

  String get _baseDocumentsUrl =>
      'https://firestore.googleapis.com/v1/projects/$projectId/databases/(default)/documents';

  /// Recherche tous les documents de `users` dont le champ `email` correspond.
  /// Retourne une liste de maps Dart (incluant `_docId`).
  Future<List<Map<String, dynamic>>> queryUsersByEmail(String email) async {
    final cleanEmail = email.trim().toLowerCase();
    if (cleanEmail.isEmpty || kIsWeb) return const [];

    try {
      final uri = Uri.parse('$_baseDocumentsUrl:runQuery');
      final body = jsonEncode({
        'structuredQuery': {
          'from': [
            {'collectionId': 'users'},
          ],
          'where': {
            'fieldFilter': {
              'field': {'fieldPath': 'email'},
              'op': 'EQUAL',
              'value': {'stringValue': cleanEmail},
            },
          },
        },
      });

      final raw = await _sendRequest('POST', uri, body: body);
      if (raw == null) return const [];
      final decoded = jsonDecode(raw);
      if (decoded is! List) return const [];

      final results = <Map<String, dynamic>>[];
      for (final entry in decoded) {
        if (entry is Map<String, dynamic> && entry['document'] is Map) {
          final doc = Map<String, dynamic>.from(entry['document'] as Map);
          final parsed = decodeDocument(doc);
          if (parsed != null) results.add(parsed);
        }
      }
      return results;
    } catch (e) {
      debugPrint('[FirestoreRestClient] queryUsersByEmail échoué: $e');
      return const [];
    }
  }

  /// Lit un document Firestore par collection et ID.
  Future<Map<String, dynamic>?> getDocument(
    String collection,
    String docId,
  ) async {
    if (collection.isEmpty || docId.isEmpty || kIsWeb) return null;
    try {
      final encodedId = Uri.encodeComponent(docId);
      final uri = Uri.parse('$_baseDocumentsUrl/$collection/$encodedId');
      final raw = await _sendRequest('GET', uri);
      if (raw == null) return null;
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return null;
      return decodeDocument(decoded);
    } catch (e) {
      debugPrint('[FirestoreRestClient] getDocument($collection/$docId) échoué: $e');
      return null;
    }
  }

  /// Liste les documents d'une collection Firestore (ex. `admin_reports`).
  Future<List<Map<String, dynamic>>> listCollection(
    String collection, {
    int pageSize = 100,
  }) async {
    if (collection.isEmpty || kIsWeb) return const [];
    try {
      final uri = Uri.parse(
        '$_baseDocumentsUrl/$collection?pageSize=$pageSize',
      );
      final raw = await _sendRequest('GET', uri);
      if (raw == null) return const [];
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return const [];
      final docs = decoded['documents'];
      if (docs is! List) return const [];

      final results = <Map<String, dynamic>>[];
      for (final d in docs) {
        if (d is Map) {
          final parsed = decodeDocument(Map<String, dynamic>.from(d));
          if (parsed != null) results.add(parsed);
        }
      }
      return results;
    } catch (e) {
      debugPrint('[FirestoreRestClient] listCollection($collection) échoué: $e');
      return const [];
    }
  }

  /// Crée ou met à jour (merge partiel) un document Firestore via PATCH REST.
  Future<bool> setDocument(
    String collection,
    String docId,
    Map<String, dynamic> data, {
    bool merge = true,
  }) async {
    if (collection.isEmpty || docId.isEmpty || kIsWeb) return false;
    try {
      final encodedId = Uri.encodeComponent(docId);
      final fields = <String, dynamic>{};
      final fieldPaths = <String>[];
      data.forEach((key, value) {
        if (key == '_docId') return;
        fields[key] = encodeValue(value);
        fieldPaths.add(key);
      });

      final query = merge && fieldPaths.isNotEmpty
          ? '?${fieldPaths.map((p) => 'updateMask.fieldPaths=${Uri.encodeQueryComponent(p)}').join('&')}'
          : '';
      final uri = Uri.parse('$_baseDocumentsUrl/$collection/$encodedId$query');
      final body = jsonEncode({'fields': fields});

      final raw = await _sendRequest('PATCH', uri, body: body);
      return raw != null;
    } catch (e) {
      debugPrint('[FirestoreRestClient] setDocument($collection/$docId) échoué: $e');
      return false;
    }
  }

  Future<String?> _sendRequest(
    String method,
    Uri uri, {
    String? body,
  }) async {
    final client = HttpClient()..connectionTimeout = _timeout;
    try {
      final req = await client.openUrl(method, uri).timeout(_timeout);
      req.headers.set(HttpHeaders.acceptHeader, 'application/json');
      if (body != null) {
        req.headers.set(HttpHeaders.contentTypeHeader, 'application/json; charset=utf-8');
        req.add(utf8.encode(body));
      }
      final resp = await req.close().timeout(_timeout);
      final responseBody =
          await resp.transform(utf8.decoder).join().timeout(_timeout);
      if (resp.statusCode >= 200 && resp.statusCode < 300) {
        return responseBody;
      }
      debugPrint(
        '[FirestoreRestClient] HTTP ${resp.statusCode} sur $method ${uri.path}',
      );
      return null;
    } finally {
      client.close(force: true);
    }
  }

  /// Convertit un objet Document Firestore REST en Map Dart classique.
  static Map<String, dynamic>? decodeDocument(Map<String, dynamic> doc) {
    final fields = doc['fields'];
    if (fields is! Map) return null;
    final out = <String, dynamic>{};
    final name = doc['name']?.toString() ?? '';
    if (name.isNotEmpty) {
      out['_docId'] = name.split('/').last;
    }
    fields.forEach((key, value) {
      if (key is String && value is Map) {
        out[key] = decodeValue(Map<String, dynamic>.from(value));
      }
    });
    return out;
  }

  static dynamic decodeValue(Map<String, dynamic> value) {
    if (value.containsKey('stringValue')) return value['stringValue'];
    if (value.containsKey('booleanValue')) return value['booleanValue'];
    if (value.containsKey('integerValue')) {
      return int.tryParse(value['integerValue'].toString()) ?? 0;
    }
    if (value.containsKey('doubleValue')) {
      final v = value['doubleValue'];
      return (v is num) ? v.toDouble() : double.tryParse(v.toString()) ?? 0.0;
    }
    if (value.containsKey('timestampValue')) return value['timestampValue'];
    if (value.containsKey('nullValue')) return null;
    if (value.containsKey('arrayValue')) {
      final arr = value['arrayValue'];
      if (arr is Map && arr['values'] is List) {
        return (arr['values'] as List)
            .whereType<Map>()
            .map((e) => decodeValue(Map<String, dynamic>.from(e)))
            .toList();
      }
      return const <dynamic>[];
    }
    if (value.containsKey('mapValue')) {
      final mapVal = value['mapValue'];
      if (mapVal is Map && mapVal['fields'] is Map) {
        final out = <String, dynamic>{};
        (mapVal['fields'] as Map).forEach((k, v) {
          if (k is String && v is Map) {
            out[k] = decodeValue(Map<String, dynamic>.from(v));
          }
        });
        return out;
      }
      return const <String, dynamic>{};
    }
    return null;
  }

  static Map<String, dynamic> encodeValue(dynamic value) {
    if (value == null) return {'nullValue': null};
    if (value is bool) return {'booleanValue': value};
    if (value is int) return {'integerValue': value.toString()};
    if (value is double) return {'doubleValue': value};
    if (value is String) return {'stringValue': value};
    if (value is DateTime) {
      return {'timestampValue': value.toUtc().toIso8601String()};
    }
    if (value is List) {
      return {
        'arrayValue': {
          'values': value.map(encodeValue).toList(),
        },
      };
    }
    if (value is Map) {
      final mapFields = <String, dynamic>{};
      value.forEach((k, v) {
        mapFields[k.toString()] = encodeValue(v);
      });
      return {
        'mapValue': {'fields': mapFields},
      };
    }
    return {'stringValue': value.toString()};
  }
}
