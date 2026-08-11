import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:caredrive_ai/main.dart';

void main() {
  testWidgets('App démarre sur l\'onboarding', (WidgetTester tester) async {
    await tester.pumpWidget(const ProviderScope(child: CaredriveApp()));
    await tester.pumpAndSettle();
    expect(find.text('Votre vision,\nvotre sécurité'), findsOneWidget);
  });
}
