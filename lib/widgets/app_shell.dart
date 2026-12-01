import 'package:flutter/material.dart';
import '../state/vms_state.dart';
import '../theme/app_colors.dart';

/// Navigation items supported by the AppShell.
enum AppShellNav {
  dashboard,
  vehicles,
  drivers,
  documents,
  maintenance,
  register,
}

/// The core layout shell for Stark Group VMS.
///
/// Features:
/// - Persistent left-side navigation bar in Deep Blue (`#1F4E79`) with VMS branding
/// - Clean Soft Gray (`#F5F7FA`) workspace on the right
/// - Automatic drawer collapse on tablet/mobile (< 900px)
/// - Standardized top page header with top-left title and top-right primary action
/// - Clean responsive layout with zero overflows
class AppShell extends StatefulWidget {
  final AppShellNav currentNav;
  final String title;
  final String? subtitle;
  final Widget? primaryAction;
  final Widget child;
  final ValueChanged<AppShellNav>? onNavSelected;

  const AppShell({
    super.key,
    required this.currentNav,
    required this.title,
    this.subtitle,
    this.primaryAction,
    required this.child,
    this.onNavSelected,
  });

  static const double _breakpointTablet = 900;
  static const double _sidebarWidth = 260;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isCompact = screenWidth < AppShell._breakpointTablet;

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: AppColors.softGray,
      drawer: isCompact ? _buildDrawer(context) : null,
      body: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Persistent Sidebar on Desktop
          if (!isCompact)
            SizedBox(
              width: AppShell._sidebarWidth,
              child: _buildSidebarContent(context, isDrawer: false),
            ),
          // Main Workspace
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildStandardHeader(context, showMenuButton: isCompact),
                Expanded(
                  child: Container(
                    color: AppColors.softGray,
                    child: widget.child,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Drawer for compact viewports (< 900px)
  Widget _buildDrawer(BuildContext context) {
    return Drawer(
      backgroundColor: AppColors.deepBlue,
      child: SafeArea(
        child: _buildSidebarContent(context, isDrawer: true),
      ),
    );
  }

  /// Unified sidebar / drawer content in #1F4E79 Deep Blue
  Widget _buildSidebarContent(BuildContext context, {required bool isDrawer}) {
    final vmsState = VmsScope.of(context);

    return Container(
      color: AppColors.deepBlue,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // --- Brand Header ---
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
            child: Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: AppColors.white.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: AppColors.white.withValues(alpha: 0.2),
                      width: 1,
                    ),
                  ),
                  child: const Center(
                    child: Icon(
                      Icons.local_shipping_rounded,
                      color: AppColors.white,
                      size: 22,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'STARK VMS',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          color: AppColors.white,
                          letterSpacing: 0.8,
                        ),
                      ),
                      Text(
                        'Fleet Enterprise OS',
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w400,
                          color: Color(0xFFD6E4F0),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const Divider(
            color: Color(0xFF2C6396),
            height: 1,
            thickness: 1,
          ),
          const SizedBox(height: 16),

          // --- Navigation Items ---
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    child: Text(
                      'FLEET OPERATIONS',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFFA5C2DE),
                        letterSpacing: 0.8,
                      ),
                    ),
                  ),
                  _buildNavItem(
                    context: context,
                    nav: AppShellNav.dashboard,
                    label: 'Dashboard',
                    icon: Icons.dashboard_rounded,
                    isDrawer: isDrawer,
                  ),
                  const SizedBox(height: 4),
                  _buildNavItem(
                    context: context,
                    nav: AppShellNav.vehicles,
                    label: 'Vehicles',
                    icon: Icons.directions_car_rounded,
                    count: vmsState.totalCount,
                    isDrawer: isDrawer,
                  ),
                  const SizedBox(height: 4),
                  _buildNavItem(
                    context: context,
                    nav: AppShellNav.drivers,
                    label: 'Drivers',
                    icon: Icons.badge_rounded,
                    count: vmsState.totalDriversCount,
                    isDrawer: isDrawer,
                  ),
                  const SizedBox(height: 4),
                  _buildNavItem(
                    context: context,
                    nav: AppShellNav.documents,
                    label: 'Documents',
                    icon: Icons.folder_shared_rounded,
                    count: vmsState.totalDocumentsCount > 0 ? vmsState.totalDocumentsCount : null,
                    warningCount: vmsState.urgentDocumentsCount > 0 ? vmsState.urgentDocumentsCount : null,
                    isDrawer: isDrawer,
                  ),
                  const SizedBox(height: 4),
                  _buildNavItem(
                    context: context,
                    nav: AppShellNav.maintenance,
                    label: 'Maintenance',
                    icon: Icons.build_rounded,
                    count: vmsState.maintenanceCount > 0 ? vmsState.maintenanceCount : null,
                    isDrawer: isDrawer,
                  ),
                  const SizedBox(height: 16),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    child: Text(
                      'ASSET REGISTRY',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFFA5C2DE),
                        letterSpacing: 0.8,
                      ),
                    ),
                  ),
                  _buildNavItem(
                    context: context,
                    nav: AppShellNav.register,
                    label: 'Register Vehicle',
                    icon: Icons.add_circle_outline_rounded,
                    isDrawer: isDrawer,
                  ),
                ],
              ),
            ),
          ),

          // --- Bottom User Profile & Sign Out ---
          const Divider(
            color: Color(0xFF2C6396),
            height: 1,
            thickness: 1,
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Container(
                      width: 34,
                      height: 34,
                      decoration: const BoxDecoration(
                        color: Color(0xFF2E6A9E),
                        shape: BoxShape.circle,
                      ),
                      child: const Center(
                        child: Icon(
                          Icons.person_rounded,
                          color: AppColors.white,
                          size: 18,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Fleet Manager',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: AppColors.white,
                            ),
                          ),
                          Text(
                            vmsState.currentUser.isNotEmpty
                                ? vmsState.currentUser
                                : 'Fleet Administrator',
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 11,
                              color: Color(0xFFD6E4F0),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: () {
                    if (isDrawer) Navigator.of(context).pop();
                    vmsState.logout();
                  },
                  icon: const Icon(
                    Icons.logout_rounded,
                    size: 16,
                    color: Color(0xFFD6E4F0),
                  ),
                  label: const Text(
                    'Sign Out',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: Color(0xFFD6E4F0),
                    ),
                  ),
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: Color(0xFF3B72A4), width: 1),
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(6),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Interactive navigation button in sidebar
  Widget _buildNavItem({
    required BuildContext context,
    required AppShellNav nav,
    required String label,
    required IconData icon,
    int? count,
    int? warningCount,
    required bool isDrawer,
  }) {
    final bool isSelected = widget.currentNav == nav;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          if (isDrawer) Navigator.of(context).pop();
          widget.onNavSelected?.call(nav);
        },
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
          decoration: BoxDecoration(
            color: isSelected
                ? AppColors.white.withValues(alpha: 0.16)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: isSelected
                  ? AppColors.white.withValues(alpha: 0.25)
                  : Colors.transparent,
              width: 1,
            ),
          ),
          child: Row(
            children: [
              Icon(
                icon,
                size: 20,
                color: isSelected ? AppColors.white : const Color(0xFFD6E4F0),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                    color: isSelected ? AppColors.white : const Color(0xFFD6E4F0),
                  ),
                ),
              ),
              if (count != null)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? AppColors.corporateBlue
                        : AppColors.white.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    count.toString(),
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: AppColors.white,
                    ),
                  ),
                ),
              if (warningCount != null && warningCount > 0)
                Container(
                  margin: const EdgeInsets.only(left: 6),
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: AppColors.red,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.warning_amber_rounded, size: 11, color: AppColors.white),
                      const SizedBox(width: 2),
                      Text(
                        warningCount.toString(),
                        style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          color: AppColors.white,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  /// Top Page Header (Mobile responsive with reliable drawer trigger)
  Widget _buildStandardHeader(BuildContext context, {required bool showMenuButton}) {
    final screenWidth = MediaQuery.of(context).size.width;
    final bool isMobile = screenWidth < 600;

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: isMobile ? 12 : 24,
        vertical: isMobile ? 10 : 16,
      ),
      decoration: const BoxDecoration(
        color: AppColors.white,
        border: Border(
          bottom: BorderSide(color: AppColors.border, width: 1),
        ),
      ),
      child: Row(
        children: [
          if (showMenuButton) ...[
            IconButton(
              icon: const Icon(Icons.menu_rounded, color: AppColors.charcoal, size: 22),
              onPressed: () => _scaffoldKey.currentState?.openDrawer(),
              tooltip: 'Open navigation drawer',
              splashRadius: 20,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
            ),
            const SizedBox(width: 8),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  widget.title,
                  style: TextStyle(
                    fontSize: isMobile ? 16 : 22,
                    fontWeight: FontWeight.w800,
                    color: AppColors.deepBlue,
                    letterSpacing: -0.2,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
                if (widget.subtitle != null && !isMobile) ...[
                  const SizedBox(height: 2),
                  Text(
                    widget.subtitle!,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w400,
                      color: AppColors.charcoalSecondary,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ],
            ),
          ),
          if (widget.primaryAction != null) ...[
            SizedBox(width: isMobile ? 8 : 16),
            widget.primaryAction!,
          ],
        ],
      ),
    );
  }
}
