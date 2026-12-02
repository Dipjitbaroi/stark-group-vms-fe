import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vms_web/main.dart';
import 'package:vms_web/models/dashboard_summary.dart';
import 'package:vms_web/models/driver.dart';
import 'package:vms_web/models/maintenance_record.dart';
import 'package:vms_web/models/vehicle.dart';
import 'package:vms_web/models/vehicle_document.dart';
import 'package:vms_web/services/document_api_service.dart';
import 'package:vms_web/services/driver_api_service.dart';
import 'package:vms_web/services/maintenance_api_service.dart';
import 'package:vms_web/services/vehicle_api_service.dart';
import 'package:vms_web/state/vms_state.dart';
import 'package:vms_web/widgets/attachment_tiles.dart';
import 'package:vms_web/widgets/document_expiry_badge.dart';
import 'package:vms_web/widgets/fleet_kpi_bar.dart';
import 'package:vms_web/widgets/fleet_modals.dart';
import 'package:vms_web/widgets/searchable_driver_dropdown.dart';
import 'package:vms_web/widgets/skeleton_loader.dart';
import 'package:vms_web/widgets/status_badge.dart';
import 'package:vms_web/widgets/unified_details_modal.dart';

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
    expect(find.text('Documents'), findsWidgets);
    expect(find.text('Maintenance'), findsWidgets);
    expect(find.text('Register Vehicle'), findsNothing);
    expect(find.text('ASSET REGISTRY'), findsNothing);
  });

  testWidgets('VMS App displays login portal by default', (WidgetTester tester) async {
    await tester.pumpWidget(const VmsApp());
    await tester.pumpAndSettle();

    expect(find.text('Stark Group VMS'), findsWidgets);
    expect(find.text('Sign In to VMS'), findsWidgets);
    expect(find.byType(BackdropFilter), findsOneWidget);
    expect(find.byType(Image), findsOneWidget);
  });

  testWidgets('LoginScreen adapts cleanly across desktop, tablet, mobile, and short landscape viewports',
      (WidgetTester tester) async {
    const viewports = <Size>[
      Size(1280, 800),
      Size(768, 1024),
      Size(360, 740),
      Size(640, 360),
    ];

    for (final size in viewports) {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1.0;

      await tester.pumpWidget(const VmsApp());
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Stark Group VMS'), findsOneWidget);
      expect(find.text('Sign In to VMS'), findsOneWidget);
      expect(find.byType(BackdropFilter), findsOneWidget);
      final image = tester.widget<Image>(find.byType(Image));
      final assetImage = image.image as AssetImage;
      expect(
        assetImage.assetName,
        size.width >= 700 || size.width > size.height
            ? 'asset/fleet_white_bg_extended.jpeg'
            : 'asset/fleet_white_bg_mobile.jpeg',
      );
    }
    tester.view.resetPhysicalSize();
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

    expect(find.text('Register Vehicle'), findsOneWidget);
    expect(find.text('Total Fleet Assets'), findsOneWidget);
    expect(find.text('Company'), findsNothing);

    // Top-right Register Vehicle button opens modal
    await tester.tap(find.text('Register Vehicle'));
    await tester.pumpAndSettle();
    expect(find.byType(UnifiedRecordModal), findsOneWidget);
    await tester.tap(find.byIcon(Icons.close_rounded).last);
    await tester.pumpAndSettle();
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
    expect(find.text('Total Drivers'), findsOneWidget);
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
    expect(find.text('Total Service Jobs'), findsOneWidget);
    expect(find.text('Record Service'), findsOneWidget);
  });

  testWidgets('Navigation switches to Documents screen when tapped', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(const VmsApp(startAuthenticated: true));
    await tester.pumpAndSettle();

    // Tap on Documents nav item
    await tester.tap(find.text('Documents').first);
    await tester.pumpAndSettle();

    expect(find.text('Fleet Document Management'), findsOneWidget);
    expect(find.text('Total Documents'), findsOneWidget);
    expect(find.text('Upload Document'), findsOneWidget);
    expect(find.text('Compliance Status'), findsOneWidget);
  });

  test('VehicleDocument serializes and deserializes renewDate correctly', () {
    final json = {
      'id': '101',
      'vehicleId': '5',
      'vehicleNumber': 'STK-9901',
      'documentType': 'REGISTRATION',
      'documentNumber': 'REG-2026-001',
      'fileUrl': 'https://res.cloudinary.com/stark/image/upload/v1/registration.pdf',
      'publicId': 'stark/registration',
      'issueDate': '2026-01-01',
      'expiryDate': '2027-01-01',
      'renewDate': '2026-12-15',
      'notes': 'Renew before year end',
      'expiryStatus': 'VALID',
      'daysUntilExpiry': 300,
      'createdAt': '2026-01-01T10:00:00.000Z',
    };

    final doc = VehicleDocument.fromJson(json);
    expect(doc.id, '101');
    expect(doc.documentType, 'REGISTRATION');
    expect(doc.renewDate, isNotNull);
    expect(doc.renewDate!.year, 2026);
    expect(doc.renewDate!.month, 12);
    expect(doc.renewDate!.day, 15);
    expect(doc.expiryDate!.year, 2027);

    final outJson = doc.toJson();
    expect(outJson['renewDate'], '2026-12-15');
    expect(outJson['documentType'], 'REGISTRATION');
  });

  test('VehicleDocument handles optional renewDate when absent', () {
    final json = {
      'id': '102',
      'vehicleId': '5',
      'documentType': 'INSURANCE',
      'fileUrl': 'https://res.cloudinary.com/stark/doc.pdf',
      'createdAt': '2026-01-01T10:00:00.000Z',
    };

    final doc = VehicleDocument.fromJson(json);
    expect(doc.renewDate, isNull);
    final outJson = doc.toJson();
    expect(outJson['renewDate'], isNull);
  });

  test('Driver serializes and deserializes licenseRenewDate and documentUrl correctly', () {
    final json = {
      'id': '10',
      'name': 'Peter Parker',
      'licenseNumber': 'DL-NY-1020',
      'licenseRenewDate': '2026-03-01',
      'licenseExpiryDate': '2028-03-01',
      'documentUrl': 'https://storage.cloud.com/stark-vms/drivers/license.pdf',
      'phone': '+1-555-0999',
      'status': 'ACTIVE',
      'createdAt': '2026-01-01T10:00:00.000Z',
    };

    final driver = Driver.fromJson(json);
    expect(driver.id, '10');
    expect(driver.name, 'Peter Parker');
    expect(driver.licenseRenewDate, isNotNull);
    expect(driver.licenseRenewDate!.year, 2026);
    expect(driver.licenseRenewDate!.month, 3);
    expect(driver.documentUrl, 'https://storage.cloud.com/stark-vms/drivers/license.pdf');

    final out = driver.toJson();
    expect(out['licenseRenewDate'], '2026-03-01');
    expect(out['documentUrl'], 'https://storage.cloud.com/stark-vms/drivers/license.pdf');
  });

  testWidgets('Unified Vehicle modal supports minimal View, tabs, and inline Edit', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    final vmsState = VmsState();
    final vehicle = Vehicle(
      id: '1',
      vehicleNumber: 'STK-8421',
      company: 'Stark Logistics',
      type: 'Heavy Truck',
      brand: 'Volvo',
      model: 'FH16 750',
      status: 'Active',
      createdAt: DateTime.now(),
    );

    await tester.pumpWidget(
      VmsScope(
        state: vmsState,
        child: MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () => FleetModals.showVehicle(context, vehicle),
                child: const Text('Open Vehicle'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open Vehicle'));
    await tester.pumpAndSettle();

    expect(find.byType(UnifiedRecordModal), findsOneWidget);
    expect(find.text('STK-8421'), findsWidgets);
    expect(find.text('Details'), findsOneWidget);
    expect(find.byIcon(Icons.edit_outlined), findsOneWidget);
    expect(find.text('Assigned Driver'), findsOneWidget);
    expect(find.text('Reassign Driver'), findsNothing);
    expect(find.text('Unassign'), findsNothing);
    expect(find.byType(DropdownButtonFormField<String>), findsNothing);
    expect(find.byType(SearchableDriverDropdown), findsNothing);

    await tester.tap(find.byIcon(Icons.edit_outlined));
    await tester.pumpAndSettle();

    expect(find.text('Assigned Driver'), findsOneWidget);
    expect(find.text('Unassigned (None)'), findsOneWidget);
    expect(find.byType(SearchableDriverDropdown), findsOneWidget);
    expect(find.text('Save Changes'), findsOneWidget);
    expect(find.text('Cancel'), findsOneWidget);

    // Open searchable minimal driver picker modal
    await tester.ensureVisible(find.byType(SearchableDriverDropdown));
    await tester.tap(find.byType(SearchableDriverDropdown));
    await tester.pumpAndSettle();
    expect(find.text('Select Driver'), findsOneWidget);
    expect(find.text('AVAILABLE DRIVERS (0)'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.close_rounded).last);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.edit_outlined), findsOneWidget);
    expect(find.text('Save Changes'), findsNothing);
    expect(find.byType(SearchableDriverDropdown), findsNothing);
  });

  testWidgets('Burger menu opens drawer on mobile screens (< 900px)', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(500, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(const VmsApp(startAuthenticated: true));
    await tester.pumpAndSettle();

    // The menu burger button should be visible
    final menuButtonFinder = find.byIcon(Icons.menu_rounded);
    expect(menuButtonFinder, findsOneWidget);

    // Tap burger menu
    await tester.tap(menuButtonFinder);
    await tester.pumpAndSettle();

    // Drawer is now open and displays the brand and sign out
    expect(find.text('STARK VMS'), findsOneWidget);
    expect(find.text('Fleet Manager'), findsOneWidget);
  });

  test('DashboardSummary deserializes extended interactive analytics from API JSON', () {
    final json = {
      'totalVehicles': 12,
      'activeVehicles': 8,
      'maintenanceVehicles': 2,
      'inactiveVehicles': 2,
      'totalDrivers': 10,
      'activeDrivers': 9,
      'assignedDrivers': 7,
      'unassignedDrivers': 3,
      'expiredDriverLicensesCount': 1,
      'expiringSoonDriverLicensesCount': 2,
      'totalDocuments': 20,
      'expiredDocumentsCount': 2,
      'expiringSoonDocumentsCount': 3,
      'validDocumentsCount': 11,
      'permanentDocumentsCount': 4,
      'totalMaintenanceJobs': 15,
      'completedMaintenanceCount': 10,
      'inProgressMaintenanceCount': 3,
      'scheduledMaintenanceCount': 2,
      'totalMaintenanceCost': 12500.50,
      'averageMaintenanceCost': 833.37,
      'monthlyMaintenanceStats': [
        {
          'monthKey': '2026-11',
          'monthLabel': 'Nov 26',
          'jobCount': 4,
          'totalCost': 3200.0,
          'completedCount': 3,
          'inProgressCount': 1,
          'scheduledCount': 0,
        },
      ],
      'vehiclesByCompany': [
        {'label': 'Stark Logistics', 'total': 7, 'active': 5, 'maintenance': 1, 'inactive': 1},
      ],
      'vehiclesByType': [
        {'label': 'Heavy Truck', 'total': 5, 'active': 4, 'maintenance': 1, 'inactive': 0},
      ],
      'documentsByType': [
        {'documentType': 'TAX_TOKEN', 'total': 6, 'valid': 3, 'expiringSoon': 2, 'expired': 1, 'permanent': 0},
      ],
      'topMaintenanceVehicles': [
        {'vehicleId': 1, 'vehicleNumber': 'STK-8421', 'brandModel': 'Volvo FH16', 'company': 'Stark Logistics', 'jobCount': 4, 'totalCost': 4500.0},
      ],
      'maintenanceByType': [
        {'label': 'Engine Repair', 'count': 3, 'totalCost': 6000.0},
      ],
    };

    final summary = DashboardSummary.fromJson(json);
    expect(summary.totalVehicles, 12);
    expect(summary.permanentDocumentsCount, 4);
    expect(summary.monthlyMaintenanceStats.length, 1);
    expect(summary.monthlyMaintenanceStats.first.monthLabel, 'Nov 26');
    expect(summary.vehiclesByCompany.first.label, 'Stark Logistics');
    expect(summary.documentsByType.first.documentType, 'TAX_TOKEN');
    expect(summary.topMaintenanceVehicles.first.vehicleNumber, 'STK-8421');
    expect(summary.maintenanceByType.first.totalCost, 6000.0);
  });

  testWidgets('Redesigned Dashboard renders KPIs, interactive charts, toggles, and tables', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(const VmsApp(startAuthenticated: true));
    await tester.pumpAndSettle();

    expect(find.text('TOTAL VEHICLES'), findsOneWidget);
    expect(find.text('ACTIVE VEHICLES'), findsOneWidget);
    expect(find.text('UNDER MAINTENANCE'), findsOneWidget);
    expect(find.text('DOCUMENT EXPIRY'), findsOneWidget);
    expect(find.text('MAINTENANCE SPEND'), findsOneWidget);
    expect(find.text('Fleet Operational Status'), findsOneWidget);
    expect(find.text('Document Expiry Health'), findsOneWidget);
    expect(find.text('Maintenance Cost & Activity Trend'), findsOneWidget);
    expect(find.text('Fleet Distribution Breakdown'), findsOneWidget);
    expect(find.text('Compliance by Document Type'), findsOneWidget);
    expect(find.text('Urgent Expiry & Compliance Queue'), findsOneWidget);
    expect(find.text('Maintenance & Spend Ledger'), findsOneWidget);
    expect(find.byType(Checkbox), findsNothing);

    // Interactive chart toggles (scroll into view for below-the-fold sections)
    await tester.tap(find.text('Pie').first);
    await tester.ensureVisible(find.text('Bar'));
    await tester.tap(find.text('Bar'));
    await tester.ensureVisible(find.text('Jobs'));
    await tester.tap(find.text('Jobs'));
    await tester.ensureVisible(find.text('Type'));
    await tester.tap(find.text('Type'));
    await tester.ensureVisible(find.text('Top Vehicles'));
    await tester.tap(find.text('Top Vehicles'));
    await tester.pumpAndSettle();

    expect(find.text('Vehicles grouped by classification type'), findsOneWidget);
    expect(find.text('Highest cumulative maintenance spend per vehicle'), findsOneWidget);
  });

  test('PaginatedDriverResponse deserializes backend PageResponse correctly', () {
    final json = {
      'content': [
        {
          'id': 1,
          'name': 'James Rhodes',
          'licenseNumber': 'DL-STK-9011',
          'phone': '+1-555-0191',
          'status': 'ACTIVE',
          'createdAt': '2026-01-01T10:00:00',
        },
      ],
      'page': 0,
      'size': 8,
      'totalElements': 15,
      'totalPages': 2,
      'first': true,
      'last': false,
    };

    final parsed = PaginatedDriverResponse.fromJson(json);
    expect(parsed.content.length, 1);
    expect(parsed.content.first.name, 'James Rhodes');
    expect(parsed.totalElements, 15);
    expect(parsed.totalPages, 2);
    expect(parsed.size, 8);
  });

  test('PaginatedMaintenanceResponse deserializes backend PageResponse correctly', () {
    final json = {
      'content': [
        {
          'id': 1,
          'vehicleId': 5,
          'vehicleNumber': 'STK-8421',
          'serviceDate': '2026-11-20',
          'maintenanceType': 'Oil Change',
          'cost': 250.0,
          'workshopVendor': 'City Lube',
          'status': 'COMPLETED',
          'createdAt': '2026-11-20T10:00:00',
        },
      ],
      'page': 0,
      'size': 8,
      'totalElements': 9,
      'totalPages': 2,
      'first': true,
      'last': false,
    };

    final parsed = PaginatedMaintenanceResponse.fromJson(json);
    expect(parsed.content.length, 1);
    expect(parsed.content.first.maintenanceType, 'Oil Change');
    expect(parsed.totalElements, 9);
    expect(parsed.totalPages, 2);
  });

  testWidgets('Skeleton loaders render cleanly across desktop and mobile without overflow', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(500, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: Column(
              children: [
                TableSkeletonLoader(rows: 3, columns: 5),
                SizedBox(height: 16),
                DocumentListSkeletonLoader(items: 2),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.byType(TableSkeletonLoader), findsOneWidget);
    expect(find.byType(DocumentListSkeletonLoader), findsOneWidget);
  });

  testWidgets('VmsApp remembers last visited page across reload using SessionService', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    SharedPreferences.setMockInitialValues({
      'vms_auth_token': 'demo-jwt-token',
      'vms_auth_user': 'fleet.manager@starkgroup.com',
      'vms_active_view': 'drivers',
    });

    await tester.pumpWidget(const VmsApp());
    await tester.pumpAndSettle();

    expect(find.text('Driver Management'), findsOneWidget);
    expect(find.text('Add Driver'), findsOneWidget);
  });

  testWidgets('Unified Driver, Maintenance, and Document modals support View and pinned inline Edit', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    final vmsState = VmsState();
    final driver = Driver(
      id: '1',
      name: 'James Rhodes',
      licenseNumber: 'DL-STK-9011',
      phone: '+1-555-0191',
      status: 'ACTIVE',
      createdAt: DateTime.now(),
    );

    final maint = MaintenanceRecord(
      id: '10',
      vehicleId: '1',
      vehicleNumber: 'STK-8421',
      serviceDate: DateTime(2026, 11, 20),
      maintenanceType: 'Oil Change',
      cost: 250.0,
      workshopVendor: 'City Lube',
      status: 'COMPLETED',
      createdAt: DateTime.now(),
    );

    final doc = VehicleDocument(
      id: '20',
      vehicleId: '1',
      vehicleNumber: 'STK-8421',
      documentType: 'TAX_TOKEN',
      documentNumber: 'TAX-99',
      fileUrl: 'https://storage.cloud.com/tax.pdf',
      createdAt: DateTime.now(),
    );

    await tester.pumpWidget(
      VmsScope(
        state: vmsState,
        child: MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => Column(
                children: [
                  ElevatedButton(
                    onPressed: () => FleetModals.showDriver(context, driver),
                    child: const Text('Open Driver'),
                  ),
                  ElevatedButton(
                    onPressed: () => FleetModals.showMaintenance(context, maint),
                    child: const Text('Open Maint'),
                  ),
                  ElevatedButton(
                    onPressed: () => FleetModals.showDocument(context, doc),
                    child: const Text('Open Doc'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    // 1. Driver modal: View -> Edit -> Cancel -> Close
    await tester.tap(find.text('Open Driver'));
    await tester.pumpAndSettle();
    expect(find.text('James Rhodes'), findsWidgets);
    await tester.tap(find.byIcon(Icons.edit_outlined));
    await tester.pumpAndSettle();
    expect(find.text('Save Changes'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.edit_outlined), findsOneWidget);
    await tester.tap(find.byIcon(Icons.close_rounded));
    await tester.pumpAndSettle();

    // 2. Maintenance modal: View -> Edit -> Close
    await tester.tap(find.text('Open Maint'));
    await tester.pumpAndSettle();
    expect(find.text('Oil Change'), findsWidgets);
    await tester.tap(find.byIcon(Icons.edit_outlined));
    await tester.pumpAndSettle();
    expect(find.text('Save Changes'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.close_rounded));
    await tester.pumpAndSettle();

    // 3. Document modal: View -> Attachment Tile visible -> Edit -> Close
    await tester.tap(find.text('Open Doc'));
    await tester.pumpAndSettle();
    expect(find.text('Tax Token'), findsWidgets);
    expect(find.byType(AttachmentTileGrid), findsOneWidget);
    expect(find.text('tax.pdf'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.edit_outlined));
    await tester.pumpAndSettle();
    expect(find.text('Save Changes'), findsOneWidget);
    expect(find.byType(AttachmentTileGrid), findsOneWidget);
    await tester.tap(find.byIcon(Icons.close_rounded).first);
    await tester.pumpAndSettle();
  });

  test('Dedicated summary DTOs and PaginatedDocumentResponse deserialize correctly', () {
    final vSummary = VehicleSummary.fromJson({
      'totalVehicles': 24,
      'activeVehicles': 18,
      'maintenanceVehicles': 4,
      'inactiveVehicles': 2,
    });
    expect(vSummary.totalVehicles, 24);
    expect(vSummary.maintenanceVehicles, 4);

    final dSummary = DriverSummary.fromJson({
      'totalDrivers': 15,
      'activeDrivers': 13,
      'assignedDrivers': 11,
      'unassignedDrivers': 4,
      'expiredLicenses': 1,
      'expiringSoonLicenses': 2,
    });
    expect(dSummary.totalDrivers, 15);
    expect(dSummary.expiredLicenses, 1);

    final docSummary = DocumentSummary.fromJson({
      'totalDocuments': 40,
      'expiredDocuments': 3,
      'expiringSoonDocuments': 5,
      'validDocuments': 22,
      'permanentDocuments': 10,
    });
    expect(docSummary.totalDocuments, 40);
    expect(docSummary.permanentDocuments, 10);

    final maintSummary = MaintenanceSummary.fromJson({
      'totalJobs': 32,
      'completedJobs': 25,
      'inProgressJobs': 4,
      'scheduledJobs': 3,
      'totalCost': 15800.75,
    });
    expect(maintSummary.totalJobs, 32);
    expect(maintSummary.totalCost, 15800.75);

    final docPage = PaginatedDocumentResponse.fromJson({
      'content': [
        {
          'id': 1,
          'vehicleId': 10,
          'vehicleNumber': 'STK-8421',
          'documentType': 'INSURANCE',
          'documentNumber': 'INS-100',
          'fileUrl': 'https://storage.cloud.com/ins.pdf',
          'expiryStatus': 'VALID',
          'createdAt': '2026-11-20T10:00:00',
        },
      ],
      'page': 0,
      'size': 8,
      'totalElements': 19,
      'totalPages': 3,
      'first': true,
      'last': false,
    });
    expect(docPage.content.length, 1);
    expect(docPage.totalElements, 19);
    expect(docPage.totalPages, 3);
  });

  testWidgets('KPI cards and filter bars render cleanly on 390px mobile viewport without Vehicle Filter on Documents',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(const VmsApp(startAuthenticated: true));
    await tester.pumpAndSettle();

    Future<void> openNavFromDrawer(String label) async {
      await tester.tap(find.byIcon(Icons.menu_rounded));
      await tester.pumpAndSettle();
      await tester.tap(find.text(label).last);
      await tester.pumpAndSettle();
    }

    await openNavFromDrawer('Documents');
    expect(find.text('Total Documents'), findsOneWidget);
    expect(find.text('Document Type'), findsOneWidget);
    expect(find.text('Compliance Status'), findsOneWidget);
    expect(find.text('Vehicle Filter'), findsNothing);

    await openNavFromDrawer('Vehicles');
    expect(find.text('Total Fleet Assets'), findsOneWidget);

    await openNavFromDrawer('Drivers');
    expect(find.text('Total Drivers'), findsOneWidget);

    await openNavFromDrawer('Maintenance');
    expect(find.text('Total Service Jobs'), findsOneWidget);
  });

  testWidgets('ServerPaginationBar renders compact single-line layout on 360px mobile viewport',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(360, 720);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(12),
            child: ServerPaginationBar(
              entityLabel: 'maintenance records',
              currentPage: 1,
              totalPages: 3,
              pageSize: 8,
              totalElements: 24,
              onPageChanged: (_) {},
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('1–8 of 24'), findsOneWidget);
    expect(find.text('1/3'), findsOneWidget);
    expect(find.text('Prev'), findsOneWidget);
    expect(find.text('Next'), findsOneWidget);
  });

  testWidgets('AttachmentTileGrid shows file format tile, opens full-size viewer on tap, and removes via cross icon',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(800, 700);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    var removed = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AttachmentTileGrid(
            items: const [
              AttachmentItem(url: 'https://res.cloudinary.com/stark-vms/raw/upload/v1/policy.pdf'),
            ],
            onRemove: (_) async {
              removed = true;
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('policy.pdf'), findsOneWidget);
    expect(find.text('PDF'), findsOneWidget);

    // Tap tile to open full-size viewer
    await tester.tap(find.text('policy.pdf'));
    await tester.pumpAndSettle();
    expect(find.byType(FullSizeAttachmentDialog), findsOneWidget);
    expect(find.text('Format: PDF'), findsOneWidget);
    expect(find.byIcon(Icons.download_rounded), findsOneWidget);
    expect(find.byIcon(Icons.copy_rounded), findsNothing);

    // Close preview dialog
    await tester.tap(find.byIcon(Icons.close_rounded).last);
    await tester.pumpAndSettle();
    expect(find.byType(FullSizeAttachmentDialog), findsNothing);

    // Tap top-right cross icon on tile
    await tester.tap(find.byIcon(Icons.close_rounded).first);
    await tester.pumpAndSettle();
    expect(removed, isTrue);
  });

  testWidgets('Document modal treats Renew Date as optional and Expiry Date as required for Tax, Insurance, and Fitness',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    final vmsState = VmsState();
    for (final type in const ['TAX_TOKEN', 'INSURANCE', 'FITNESS_CERTIFICATE']) {
      final doc = VehicleDocument(
        id: '50',
        vehicleId: '1',
        vehicleNumber: 'STK-8421',
        documentType: type,
        documentNumber: 'REF-1',
        fileUrl: 'https://storage.cloud.com/doc.pdf',
        expiryDate: DateTime(2027, 1, 1),
        createdAt: DateTime.now(),
      );

      await tester.pumpWidget(
        VmsScope(
          state: vmsState,
          child: MaterialApp(
            home: Scaffold(
              body: Builder(
                builder: (context) => ElevatedButton(
                  onPressed: () => FleetModals.showDocument(context, doc),
                  child: const Text('Open Doc'),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open Doc'));
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.edit_outlined));
      await tester.pumpAndSettle();

      expect(find.text('Renew Date'), findsOneWidget);
      expect(find.text('Renew Date *'), findsNothing);
      expect(find.text('Expiry Date *'), findsOneWidget);

      await tester.tap(find.byIcon(Icons.close_rounded).first);
      await tester.pumpAndSettle();
    }
  });
}
