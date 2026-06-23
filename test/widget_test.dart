// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quick_solar/features/auth/presentation/providers/auth_provider.dart';
import 'package:quick_solar/main.dart';

void main() {
  testWidgets('Solar Planner App renders splash page', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authStateProvider.overrideWith((ref) => const Stream.empty()),
        ],
        child: const SolarPlannerApp(),
      ),
    );

    // Verify that our app renders the splash page containing 'Solar Planner'.
    expect(find.text('Solar Planner'), findsOneWidget);

    // Let the splash screen navigation delay complete to clear pending timers
    await tester.pump(const Duration(seconds: 3));
  });
}
