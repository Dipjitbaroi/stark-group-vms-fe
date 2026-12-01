import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'models/vehicle.dart';
import 'screens/dashboard_screen.dart';
import 'screens/document_management_screen.dart';
import 'screens/driver_management_screen.dart';
import 'screens/login_screen.dart';
import 'screens/maintenance_screen.dart';
import 'screens/register_edit_vehicle_screen.dart';
import 'screens/vehicle_list_screen.dart';
import 'state/vms_state.dart';
import 'theme/app_colors.dart';
import 'theme/app_theme.dart';
import 'widgets/app_shell.dart';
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
  registerVehicle,
  editVehicle,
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
  Vehicle? _selectedVehicleForEdit;
  bool _isInlineEditVehicle = false;

  _ActiveView _parseView(String name) {
    if (_isInlineEditVehicle) return _ActiveView.editVehicle;
    for (final v in _ActiveView.values) {
      if (v.name == name) return v;
    }
    return _ActiveView.dashboard;
  }

  void _selectView(_ActiveView view, {Vehicle? editVehicle}) {
    setState(() {
      _selectedVehicleForEdit = editVehicle;
      _isInlineEditVehicle = view == _ActiveView.editVehicle;
    });
    if (view != _ActiveView.editVehicle) {
      VmsScope.of(context).setActiveViewName(view.name);
    }
  }

  void _navigateToDashboard() => _selectView(_ActiveView.dashboard);
  void _navigateToVehicles() => _selectView(_ActiveView.vehicleList);
  void _navigateToDrivers() => _selectView(_ActiveView.drivers);
  void _navigateToMaintenance() => _selectView(_ActiveView.maintenance);
  void _navigateToDocuments() => _selectView(_ActiveView.documents);
  void _navigateToRegister() => _selectView(_ActiveView.registerVehicle);
  void _navigateToEdit(Vehicle vehicle) => _selectView(_ActiveView.editVehicle, editVehicle: vehicle);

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
      case _ActiveView.registerVehicle:
        activeNav = AppShellNav.register;
        break;
      case _ActiveView.editVehicle:
        activeNav = AppShellNav.vehicles;
        break;
    }

    // Build the corresponding view and header configuration
    switch (currentView) {
      case _ActiveView.dashboard:
        return AppShell(
          currentNav: activeNav,
          title: 'Fleet Operations Dashboard',
          subtitle: 'Live fleet performance, asset compliance, and maintenance overview',
          primaryAction: PrimaryButton(
            label: 'Register Vehicle',
            icon: Icons.add_rounded,
            onPressed: _navigateToRegister,
          ),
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
            label: 'Register Vehicle',
            icon: Icons.add_rounded,
            onPressed: _navigateToRegister,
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
            label: 'Register Vehicle',
            icon: Icons.add_rounded,
            onPressed: _navigateToRegister,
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
            label: 'Register Vehicle',
            icon: Icons.add_rounded,
            onPressed: _navigateToRegister,
          ),
          onNavSelected: _handleNavSelection,
          child: const MaintenanceScreen(),
        );

      case _ActiveView.registerVehicle:
        return AppShell(
          currentNav: activeNav,
          title: 'Register Vehicle',
          subtitle: 'Add a new transport asset to the Stark Group fleet',
          primaryAction: OutlinedButton.icon(
            onPressed: _navigateToVehicles,
            icon: const Icon(Icons.arrow_back_rounded, size: 16),
            label: const Text('Back to Fleet'),
            style: OutlinedButton.styleFrom(
              side: const BorderSide(color: AppColors.border, width: 1),
              foregroundColor: AppColors.charcoal,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
          ),
          onNavSelected: _handleNavSelection,
          child: RegisterEditVehicleScreen(
            vehicleToEdit: null,
            onFinished: _navigateToVehicles,
            onCancel: _navigateToVehicles,
          ),
        );

      case _ActiveView.editVehicle:
        final vehicle = _selectedVehicleForEdit;
        final vehicleNumber = vehicle?.vehicleNumber ?? '';

        return AppShell(
          currentNav: activeNav,
          title: 'Edit Vehicle: $vehicleNumber',
          subtitle: 'Modify specifications, status, and driver assignment for $vehicleNumber',
          primaryAction: OutlinedButton.icon(
            onPressed: _navigateToVehicles,
            icon: const Icon(Icons.arrow_back_rounded, size: 16),
            label: const Text('Back to Fleet'),
            style: OutlinedButton.styleFrom(
              side: const BorderSide(color: AppColors.border, width: 1),
              foregroundColor: AppColors.charcoal,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
          ),
          onNavSelected: _handleNavSelection,
          child: RegisterEditVehicleScreen(
            vehicleToEdit: vehicle,
            onFinished: _navigateToVehicles,
            onCancel: _navigateToVehicles,
          ),
        );

      case _ActiveView.vehicleList:
        return AppShell(
          currentNav: activeNav,
          title: 'Vehicles',
          subtitle: 'Overview and real-time registry of corporate fleet assets',
          primaryAction: PrimaryButton(
            label: 'Register Vehicle',
            icon: Icons.add_rounded,
            onPressed: _navigateToRegister,
          ),
          onNavSelected: _handleNavSelection,
          child: VehicleListScreen(
            onRegisterVehicle: _navigateToRegister,
            onEditVehicle: _navigateToEdit,
          ),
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
      case AppShellNav.register:
        _navigateToRegister();
        break;
    }
  }
}
