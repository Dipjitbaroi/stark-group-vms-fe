import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'screens/dashboard_screen.dart';
import 'screens/document_management_screen.dart';
import 'screens/driver_management_screen.dart';
import 'screens/login_screen.dart';
import 'screens/maintenance_screen.dart';
import 'screens/vehicle_list_screen.dart';
import 'state/vms_state.dart';
import 'theme/app_theme.dart';
import 'widgets/app_shell.dart';
import 'widgets/fleet_modals.dart';
import 'widgets/primary_button.dart';
import 'widgets/skeleton_loader.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await dotenv.load(fileName: ".env", isOptional: true);
  } catch (e) {
    debugPrint('Note: .env could not be loaded; falling back to environment: $e');
  }
  runApp(const VmsApp());
}

/// Root Application Widget for Stark Group VMS.
class VmsApp extends StatefulWidget {
  final bool startAuthenticated;

  const VmsApp({
    super.key,
    this.startAuthenticated = false,
  });

  @override
  State<VmsApp> createState() => _VmsAppState();
}

class _VmsAppState extends State<VmsApp> {
  late final VmsState _vmsState;

  @override
  void initState() {
    super.initState();
    _vmsState = VmsState(initialAuthenticated: widget.startAuthenticated);
  }

  @override
  void dispose() {
    _vmsState.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return VmsScope(
      state: _vmsState,
      child: MaterialApp(
        title: 'VMS — Vehicle Management System | Stark Group',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        home: const VmsRootRouter(),
      ),
    );
  }
}

/// Internal screen view states for the authenticated shell.
enum _ActiveView {
  dashboard,
  vehicleList,
  drivers,
  documents,
  maintenance,
}

/// Root view switcher that toggles between [LoginScreen] and [AppShell].
class VmsRootRouter extends StatefulWidget {
  const VmsRootRouter({super.key});

  @override
  State<VmsRootRouter> createState() => _VmsRootRouterState();
}

class _VmsRootRouterState extends State<VmsRootRouter> {
  _ActiveView _parseView(String name) {
    for (final v in _ActiveView.values) {
      if (v.name == name) return v;
    }
    return _ActiveView.dashboard;
  }

  void _selectView(_ActiveView view) {
    VmsScope.of(context).setActiveViewName(view.name);
    setState(() {});
  }

  void _navigateToDashboard() => _selectView(_ActiveView.dashboard);
  void _navigateToVehicles() => _selectView(_ActiveView.vehicleList);
  void _navigateToDrivers() => _selectView(_ActiveView.drivers);
  void _navigateToMaintenance() => _selectView(_ActiveView.maintenance);
  void _navigateToDocuments() => _selectView(_ActiveView.documents);

  @override
  Widget build(BuildContext context) {
    final vmsState = VmsScope.of(context);

    // If session is still being restored from local storage, display skeleton shell
    if (!vmsState.isSessionRestored) {
      return const AppSessionSkeletonLoader();
    }

    // If not authenticated, present the centralized Login Screen
    if (!vmsState.isAuthenticated) {
      return LoginScreen(
        onLoginSuccess: () {
          _selectView(_ActiveView.dashboard);
        },
      );
    }

    final currentView = _parseView(vmsState.activeViewName);

    // Determine current AppShell navigation tab
    AppShellNav activeNav;
    switch (currentView) {
      case _ActiveView.dashboard:
        activeNav = AppShellNav.dashboard;
        break;
      case _ActiveView.vehicleList:
        activeNav = AppShellNav.vehicles;
        break;
      case _ActiveView.drivers:
        activeNav = AppShellNav.drivers;
        break;
      case _ActiveView.documents:
        activeNav = AppShellNav.documents;
        break;
      case _ActiveView.maintenance:
        activeNav = AppShellNav.maintenance;
        break;
    }

    // Build the corresponding view and header configuration (top-right primary add/create per page)
    switch (currentView) {
      case _ActiveView.dashboard:
        return AppShell(
          currentNav: activeNav,
          title: 'Fleet Operations Dashboard',
          subtitle: 'Live fleet performance, asset compliance, and maintenance overview',
          onNavSelected: _handleNavSelection,
          child: DashboardScreen(
            onNavigateToVehicles: _navigateToVehicles,
            onNavigateToDrivers: _navigateToDrivers,
            onNavigateToMaintenance: _navigateToMaintenance,
            onNavigateToDocuments: _navigateToDocuments,
          ),
        );

      case _ActiveView.drivers:
        return AppShell(
          currentNav: activeNav,
          title: 'Driver Management',
          subtitle: 'Manage commercial licenses, assignments, and driver availability',
          primaryAction: PrimaryButton(
            label: 'Add Driver',
            icon: Icons.person_add_rounded,
            onPressed: () => FleetModals.showDriver(context, null),
          ),
          onNavSelected: _handleNavSelection,
          child: const DriverManagementScreen(),
        );

      case _ActiveView.documents:
        return AppShell(
          currentNav: activeNav,
          title: 'Fleet Document Management',
          subtitle: 'Regulatory compliance, renewal schedules, and document vault',
          primaryAction: PrimaryButton(
            label: 'Upload Document',
            icon: Icons.add_rounded,
            onPressed: () => FleetModals.showDocument(
              context,
              null,
              presetVehicleId: vmsState.docVehicleFilter != 'ALL' ? vmsState.docVehicleFilter : null,
            ),
          ),
          onNavSelected: _handleNavSelection,
          child: const DocumentManagementScreen(),
        );

      case _ActiveView.maintenance:
        return AppShell(
          currentNav: activeNav,
          title: 'Fleet Maintenance Management',
          subtitle: 'Full maintenance history, cost monitoring, and scheduled servicing',
          primaryAction: PrimaryButton(
            label: 'Record Service',
            icon: Icons.add_rounded,
            onPressed: () => FleetModals.showMaintenance(context, null),
          ),
          onNavSelected: _handleNavSelection,
          child: const MaintenanceScreen(),
        );

      case _ActiveView.vehicleList:
        return AppShell(
          currentNav: activeNav,
          title: 'Vehicles',
          subtitle: 'Overview and real-time registry of corporate fleet assets',
          primaryAction: PrimaryButton(
            label: 'Register Vehicle',
            icon: Icons.add_rounded,
            onPressed: () => FleetModals.showVehicle(context, null),
          ),
          onNavSelected: _handleNavSelection,
          child: const VehicleListScreen(),
        );
    }
  }

  void _handleNavSelection(AppShellNav nav) {
    switch (nav) {
      case AppShellNav.dashboard:
        _navigateToDashboard();
        break;
      case AppShellNav.vehicles:
        _navigateToVehicles();
        break;
      case AppShellNav.drivers:
        _navigateToDrivers();
        break;
      case AppShellNav.documents:
        _navigateToDocuments();
        break;
      case AppShellNav.maintenance:
        _navigateToMaintenance();
        break;
    }
  }
}
