import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:pandit_ssetu/screens/pandit_login_screen.dart';

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  testWidgets('PanditLoginScreen renders initial phone input and Get OTP button', (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: PanditLoginScreen(),
      ),
    );

    // Initial state: Phone input screen
    expect(find.textContaining('Acharya Portal'), findsOneWidget);
    expect(find.text('Enter 10-digit Mobile'), findsOneWidget);
    expect(find.text('Get OTP Verification'), findsOneWidget);
    expect(find.byType(TextField), findsOneWidget);
  });

  testWidgets('Phone validation prevents sending OTP for invalid phone numbers', (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: PanditLoginScreen(),
      ),
    );

    // Enter short phone
    await tester.enterText(find.byType(TextField), '12345');
    await tester.tap(find.text('Get OTP Verification'));
    await tester.pump();

    // Must show validation snackbar
    expect(find.text('Please enter a valid 10-digit phone number'), findsOneWidget);
  });
}
