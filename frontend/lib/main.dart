import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'core/routes/app_router.dart';
import 'core/theme/app_theme.dart';
import 'core/device/device_metrics.dart';
import 'features/vision_test/presentation/providers/screening_context_provider.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final views = WidgetsBinding.instance.platformDispatcher.views;
  final initialPpi =
      views.isEmpty ? 0.0 : DeviceMetrics.fromView(views.first).ppi;

  runApp(ProviderScope(
    overrides: [
      screeningContextProvider.overrideWith(
        (ref) => ScreeningContextNotifier(initialPpi: initialPpi),
      ),
      initialLocationProvider.overrideWithValue('/splash'),
    ],
    child: const CaredriveApp(),
  ));
}

class CaredriveApp extends ConsumerWidget {
  const CaredriveApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(appRouterProvider);

    return MaterialApp.router(
      title: 'Caredrive IA',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      routerConfig: router,
    );
  }
}
