import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vms_web/main.dart';
import 'package:vms_web/models/driver.dart';
import 'package:vms_web/models/vehicle.dart';
import 'package:vms_web/models/vehicle_document.dart';
import 'package:vms_web/widgets/document_expiry_badge.dart';
import 'package:vms_web/widgets/status_badge.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    dotenv.loadFromString(envString: 'API_BASE_URL=http://localhost:8080/api\n');
  });

  testWidgets('VMS App mounts and renders fleet title and navigation when authenticated', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(const VmsApp(startAuthenticated: true));
    await tester.pumpAndSettle();

    expect(find.text('Fleet Operations Dashboard'), findsOneWidget);
    expect(find.text('Vehicles'), findsWidgets);
    expect(find.text('Drivers'), findsWidgets);
    expect(find.text('Maintenance'), findsWidgets);
    expect(find.text('Register Vehicle'), findsWidgets);
  });

  testWidgets('VMS App displays login portal by default', (WidgetTester tester) async {
    await tester.pumpWidget(const VmsApp());
    await tester.pumpAndSettle();

    expect(find.text('Stark Group VMS'), findsWidgets);
    expect(find.text('Sign In to VMS'), findsWidgets);
  });

  testWidgets('StatusBadge renders Active, Inactive, and Maintenance correctly', (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              StatusBadge(status: 'Active'),
              StatusBadge(status: 'Inactive'),
              StatusBadge(status: 'Maintenance'),
            ],
          ),
        ),
      ),
    );

    expect(find.text('Active'), findsOneWidget);
    expect(find.text('Inactive'), findsOneWidget);
    expect(find.text('Maintenance'), findsOneWidget);
  });

  testWidgets('DocumentExpiryBadge renders Valid, Expiring Soon, and Expired badges', (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              DocumentExpiryBadge(status: 'VALID'),
              DocumentExpiryBadge(status: 'EXPIRING_SOON', daysUntilExpiry: 12),
              DocumentExpiryBadge(status: 'EXPIRED', daysUntilExpiry: -5),
            ],
          ),
        ),
      ),
    );

    expect(find.text('Valid'), findsOneWidget);
    expect(find.text('Expiring in 12d'), findsOneWidget);
    expect(find.text('Expired (5d ago)'), findsOneWidget);
  });

  testWidgets('Navigation switches to Vehicles screen when tapped', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(const VmsApp(startAuthenticated: true));
    await tester.pumpAndSettle();

    // Tap on Vehicles nav item
    await tester.tap(find.text('Vehicles').first);
    await tester.pumpAndSettle();

    expect(find.text('Register Vehicle'), findsWidgets);
    expect(find.text('Total Fleet Assets'), findsOneWidget);
  });

  testWidgets('Navigation switches to Drivers screen when tapped', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(const VmsApp(startAuthenticated: true));
    await tester.pumpAndSettle();

    // Tap on Drivers nav item
    await tester.tap(find.text('Drivers').first);
    await tester.pumpAndSettle();

    expect(find.text('Driver Management'), findsOneWidget);
    expect(find.text('Add Driver'), findsOneWidget);
  });

  testWidgets('Navigation switches to Maintenance screen when tapped', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(const VmsApp(startAuthenticated: true));
    await tester.pumpAndSettle();

    // Tap on Maintenance nav item
    await tester.tap(find.text('Maintenance').first);
    await tester.pumpAndSettle();

    expect(find.text('Fleet Maintenance Management'), findsOneWidget);
    expect(find.text('Record Service'), findsOneWidget);
  });
}
