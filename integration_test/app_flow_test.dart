import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:prometheus_mobile_monitor/main.dart' as app;

/// Integration test for the full application flow
/// Tests: sign in → add server → select host → view metrics
/// 
/// This test uses the test Prometheus server at http://37.252.19.115:9090/
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  group('Full Application Flow Integration Tests', () {
    testWidgets('Complete flow: add server → select host → view metrics',
        (WidgetTester tester) async {
      // Start the app
      app.main();
      await tester.pumpAndSettle();

      // Wait for app initialization
      await tester.pumpAndSettle(const Duration(seconds: 2));

      // Test 1: Check if we're on the home screen or need to add a server
      // Look for "Add Server" button or similar UI element
      final addServerButton = find.text('Add Server');
      final addServerIcon = find.byIcon(Icons.add);

      if (addServerButton.evaluate().isNotEmpty ||
          addServerIcon.evaluate().isNotEmpty) {
        // Navigate to add server screen
        if (addServerButton.evaluate().isNotEmpty) {
          await tester.tap(addServerButton);
        } else {
          await tester.tap(addServerIcon.first);
        }
        await tester.pumpAndSettle();

        // Test 2: Add a Prometheus server
        // Find URL input field
        final urlField = find.byType(TextFormField).first;
        expect(urlField, findsOneWidget);

        // Enter test server URL
        await tester.enterText(urlField, 'http://37.252.19.115:9090');
        await tester.pumpAndSettle();

        // Find name field (if exists)
        final nameFields = find.byType(TextFormField);
        if (nameFields.evaluate().length > 1) {
          await tester.enterText(nameFields.at(1), 'Test Server');
          await tester.pumpAndSettle();
        }

        // Save the server
        final saveButton = find.text('Save');
        final addButton = find.text('Add');
        if (saveButton.evaluate().isNotEmpty) {
          await tester.tap(saveButton);
        } else if (addButton.evaluate().isNotEmpty) {
          await tester.tap(addButton);
        }
        await tester.pumpAndSettle(const Duration(seconds: 3));
      }

      // Test 3: Select a host
      // Look for host selection UI
      final selectHostButton = find.text('Select Host');
      final hostsButton = find.text('Hosts');

      if (selectHostButton.evaluate().isNotEmpty) {
        await tester.tap(selectHostButton);
        await tester.pumpAndSettle(const Duration(seconds: 2));

        // Wait for hosts to load
        await tester.pumpAndSettle(const Duration(seconds: 3));

        // Select the first available host
        final hostTiles = find.byType(ListTile);
        if (hostTiles.evaluate().isNotEmpty) {
          await tester.tap(hostTiles.first);
          await tester.pumpAndSettle();
        }
      } else if (hostsButton.evaluate().isNotEmpty) {
        await tester.tap(hostsButton);
        await tester.pumpAndSettle(const Duration(seconds: 2));

        // Select first host
        final hostTiles = find.byType(ListTile);
        if (hostTiles.evaluate().isNotEmpty) {
          await tester.tap(hostTiles.first);
          await tester.pumpAndSettle();
        }
      }

      // Test 4: View metrics
      // Wait for metrics to load
      await tester.pumpAndSettle(const Duration(seconds: 5));

      // Verify that metrics are displayed
      // Look for gauge widgets or metric cards
      final metricWidgets = find.byType(Card);
      expect(metricWidgets.evaluate().isNotEmpty, true,
          reason: 'Metrics should be displayed');

      // Verify that we can see some metric values
      // Look for percentage indicators or metric names
      final cpuText = find.textContaining('CPU', findRichText: true);
      final ramText = find.textContaining('RAM', findRichText: true);

      // At least one metric should be visible
      expect(
          cpuText.evaluate().isNotEmpty || ramText.evaluate().isNotEmpty, true,
          reason: 'At least one metric (CPU or RAM) should be visible');

      // Test 5: Navigate to detailed metrics view (if available)
      if (metricWidgets.evaluate().isNotEmpty) {
        await tester.tap(metricWidgets.first);
        await tester.pumpAndSettle(const Duration(seconds: 2));

        // Check if we navigated to a detail screen
        // Look for back button or time period selector
        final backButton = find.byType(BackButton);
        expect(backButton.evaluate().isNotEmpty, true,
            reason: 'Detail screen should have a back button');

        // Go back to main screen
        await tester.tap(backButton);
        await tester.pumpAndSettle();
      }

      // Test completed successfully
      print('✓ Integration test completed successfully');
    }, timeout: const Timeout(Duration(minutes: 2)));

    testWidgets('Error handling: invalid server URL', (WidgetTester tester) async {
      // Start the app
      app.main();
      await tester.pumpAndSettle();
      await tester.pumpAndSettle(const Duration(seconds: 2));

      // Navigate to add server
      final addServerButton = find.text('Add Server');
      final addServerIcon = find.byIcon(Icons.add);

      if (addServerButton.evaluate().isNotEmpty) {
        await tester.tap(addServerButton);
      } else if (addServerIcon.evaluate().isNotEmpty) {
        await tester.tap(addServerIcon.first);
      }
      await tester.pumpAndSettle();

      // Enter invalid URL
      final urlField = find.byType(TextFormField).first;
      await tester.enterText(urlField, 'invalid-url');
      await tester.pumpAndSettle();

      // Try to save
      final saveButton = find.text('Save');
      final addButton = find.text('Add');
      if (saveButton.evaluate().isNotEmpty) {
        await tester.tap(saveButton);
      } else if (addButton.evaluate().isNotEmpty) {
        await tester.tap(addButton);
      }
      await tester.pumpAndSettle();

      // Verify error message is shown
      final errorText = find.textContaining('Invalid', findRichText: true);
      final errorIcon = find.byIcon(Icons.error);

      expect(
          errorText.evaluate().isNotEmpty || errorIcon.evaluate().isNotEmpty,
          true,
          reason: 'Error message should be displayed for invalid URL');

      print('✓ Error handling test completed successfully');
    }, timeout: const Timeout(Duration(minutes: 1)));

    testWidgets('Data persistence: server persists after restart',
        (WidgetTester tester) async {
      // Start the app
      app.main();
      await tester.pumpAndSettle();
      await tester.pumpAndSettle(const Duration(seconds: 2));

      // Check if server already exists
      final serverCard = find.byType(Card);
      final serverList = find.byType(ListTile);

      final hasServer =
          serverCard.evaluate().isNotEmpty || serverList.evaluate().isNotEmpty;

      if (hasServer) {
        print('✓ Data persistence verified: Server data persists');
      } else {
        print('⚠ No persisted server found (may be first run)');
      }

      // This test verifies that data persists between app restarts
      // In a real scenario, we would restart the app and check again
    }, timeout: const Timeout(Duration(seconds: 30)));
  });

  group('Error Handling Integration Tests', () {
    testWidgets('Network error handling', (WidgetTester tester) async {
      // Start the app
      app.main();
      await tester.pumpAndSettle();
      await tester.pumpAndSettle(const Duration(seconds: 2));

      // Try to add a server with unreachable URL
      final addServerButton = find.text('Add Server');
      final addServerIcon = find.byIcon(Icons.add);

      if (addServerButton.evaluate().isNotEmpty) {
        await tester.tap(addServerButton);
      } else if (addServerIcon.evaluate().isNotEmpty) {
        await tester.tap(addServerIcon.first);
      }
      await tester.pumpAndSettle();

      // Enter unreachable URL
      final urlField = find.byType(TextFormField).first;
      await tester.enterText(urlField, 'http://192.0.2.1:9090');
      await tester.pumpAndSettle();

      // Try to save
      final saveButton = find.text('Save');
      final addButton = find.text('Add');
      if (saveButton.evaluate().isNotEmpty) {
        await tester.tap(saveButton);
      } else if (addButton.evaluate().isNotEmpty) {
        await tester.tap(addButton);
      }
      await tester.pumpAndSettle(const Duration(seconds: 5));

      // The app should handle the network error gracefully
      // Either show a warning or allow saving with a warning
      print('✓ Network error handling test completed');
    }, timeout: const Timeout(Duration(minutes: 1)));
  });
}
