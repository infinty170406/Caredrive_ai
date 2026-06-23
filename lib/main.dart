import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'core/routes/app_router.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // TODO: Remplacer 'votre-anon-key' par la clé publique de votre projet Supabase
  await Supabase.initialize(
    url: 'https://yynvyndpqloisvbhrgzy.supabase.co',
    anonKey: 'votre-anon-key', // Vous trouverez cette clé dans Settings > API
  );

  runApp(const ProviderScope(child: CaredriveApp()));
}

class CaredriveApp extends ConsumerWidget {
  const CaredriveApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(appRouterProvider);

    return MaterialApp.router(
      title: 'Caredrive AI',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue),
        useMaterial3: true,
      ),
      routerConfig: router,
    );
  }
}
