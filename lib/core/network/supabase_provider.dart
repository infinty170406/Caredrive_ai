import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Provider global pour accéder à l'instance de Supabase.
/// Cela permet d'injecter facilement le client Supabase dans vos DataSources.
final supabaseProvider = Provider<SupabaseClient>((ref) {
  return Supabase.instance.client;
});
