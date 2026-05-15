import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_spice/features/dashboard/dashboard_screen.dart';

void main() {
  testWidgets('DashboardScreen shows core feature tiles', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    // Note: This test might fail if AuthService.currentUser is null and returns 'User'.
    // In a real test, we would mock AuthService.
    await tester.pumpWidget(MaterialApp(
      home: DashboardScreen(),
    ));

    // Verify that the title 'Smart Spice' is present
    expect(find.text('Smart Spice'), findsOneWidget);

    // Verify feature tiles are present
    expect(find.text('Disease Detection'), findsOneWidget);
    expect(find.text('Price Prediction'), findsOneWidget);
    expect(find.text('Live Auction'), findsOneWidget);
    expect(find.text('Notifications'), findsOneWidget);

    // Verify that icons are present (using IconData)
    expect(find.byIcon(Icons.camera_alt_rounded), findsOneWidget);
    expect(find.byIcon(Icons.trending_up_rounded), findsOneWidget);
  });
}
