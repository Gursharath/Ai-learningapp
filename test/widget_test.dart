import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:learnflow/features/auth/presentation/auth_screen.dart';

void main() {
  testWidgets('AuthScreen compiles and renders successfully', (WidgetTester tester) async {
    // Build AuthScreen inside a test MaterialApp
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(
          home: AuthScreen(),
        ),
      ),
    );

    // Verify that the AuthScreen widgets are rendered correctly
    expect(find.byType(AuthScreen), findsOneWidget);
    expect(find.text('LearnFlow AI'), findsWidgets);
    expect(find.text('Your Smart Personalized Study Engine'), findsOneWidget);
    
    // Pump frames to complete initial micro-animations
    await tester.pump(const Duration(milliseconds: 500));
  });
}
