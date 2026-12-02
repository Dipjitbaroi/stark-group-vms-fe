import 'package:flutter/material.dart';
import '../models/vehicle.dart';
import '../state/vms_state.dart';
import '../theme/app_colors.dart';
import '../widgets/confirmation_dialog.dart';
import '../widgets/fleet_kpi_bar.dart';
import '../widgets/fleet_modals.dart';
import '../widgets/skeleton_loader.dart';
import '../widgets/status_badge.dart';

/// Vehicle List Screen for Stark Group VMS.
class VehicleListScreen extends StatefulWidget {
  const VehicleListScreen({super.key});

  @override
  State<VehicleListScreen> createState() => _VehicleListScreenState();
}

class _VehicleListScreenState extends State<VehicleListScreen> {
  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        final state = VmsScope.of(context);
        if (state.paginatedVehicles.isEmpty && !state.isLoadingVehicles) {
          state.fetchVehicles();
        }
        state.fetchVehicleSummary();
      }
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _confirmDelete(BuildContext context, Vehicle vehicle) async {
    final messenger = ScaffoldMessenger.of(context);
    final state = VmsScope.of(context);

    final hasDriver = vehicle.hasDriver;
    final hasDocs = vehicle.documentCount > 0;
    if (hasDriver || hasDocs) {
      final blockerReason = (hasDriver && hasDocs)
          ? 'has an assigned driver (${vehicle.driverName}) and ${vehicle.documentCount} attached document(s)'
          : (hasDriver
              ? 'has an assigned driver (${vehicle.driverName})'
              : 'still has ${vehicle.documentCount} attached document(s)');
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Cannot Delete Vehicle'),
          content: Text(
            'Vehicle ${vehicle.vehicleNumber} $blockerReason. Remove documents and unassign the driver before deleting.',
          ),
          actions: [
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.deepBlue,
                foregroundColor: AppColors.white,
              ),
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('OK'),
            ),
          ],
        ),
      );
      return;
    }

    final confirmed = await ConfirmationDialog.show(context, vehicle);
    if (confirmed == true && mounted) {
      try {
        final removed = await state.deleteVehicle(vehicle.id);
        if (removed && mounted) {
          messenger.showSnackBar(
            SnackBar(
              backgroundColor: AppColors.charcoal,
              behavior: SnackBarBehavior.floating,
              content: Text(
                'Vehicle ${vehicle.vehicleNumber} deleted successfully',
                style: const TextStyle(color: AppColors.white),
              ),
            ),
          );
        }
      } catch (e) {
        if (mounted) {
          messenger.showSnackBar(
            SnackBar(
              backgroundColor: AppColors.red,
              content: Text('Failed to delete vehicle: $e'),
            ),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = VmsScope.of(context);
    final paginatedVehicles = state.paginatedVehicles;
    final screenWidth = MediaQuery.of(context).size.width;
    final isCompact = screenWidth < 900;

    return SingleChildScrollView(
      padding: EdgeInsets.symmetric(horizontal: isCompact ? 12 : 28, vertical: isCompact ? 14 : 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // KPI Metric Summary Bar
          _buildKpiMetrics(state, isCompact),
          SizedBox(height: isCompact ? 14 : 20),

          // Search and Filters Bar
          _buildSearchAndFilterBar(state),
          SizedBox(height: isCompact ? 12 : 16),

          // Vehicle Records Container
          if (state.isLoadingVehicles)
            _buildLoadingState()
          else if (state.vehiclesError != null)
            _buildErrorState(state)
          else if (paginatedVehicles.isEmpty)
            _buildEmptyState(state)
          else ...[
            LayoutBuilder(
              builder: (context, constraints) {
                const double minTableWidth = 700;
                final double tableWidth = constraints.maxWidth > minTableWidth
                    ? constraints.maxWidth
                    : minTableWidth;
                return SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: SizedBox(
                    width: tableWidth,
                    child: _buildDesktopTable(context, state, paginatedVehicles),
                  ),
                );
              },
            ),
            const SizedBox(height: 16),
            _buildPaginationControls(state),
          ],
        ],
      ),
    );
  }

  Widget _buildLoadingState() {
    return const TableSkeletonLoader(rows: 6, columns: 6);
  }

  Widget _buildErrorState(VmsState state) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.redBackground,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.redBorder),
      ),
      child: Column(
        children: [
          const Icon(Icons.error_outline_rounded, size: 36, color: AppColors.red),
          const SizedBox(height: 8),
          Text(state.vehiclesError!, style: const TextStyle(fontWeight: FontWeight.w600, color: AppColors.red)),
          const SizedBox(height: 12),
          ElevatedButton(
            onPressed: () => state.loadAllFleetData(),
            child: const Text('Retry Connection'),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(VmsState state) {
    return Container(
      padding: const EdgeInsets.all(40),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      child: Center(
        child: Column(
          children: [
            const Icon(Icons.search_off_rounded, size: 48, color: AppColors.charcoalMuted),
            const SizedBox(height: 12),
            const Text('No vehicles match your active search or filters.', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: AppColors.charcoal)),
            const SizedBox(height: 8),
            TextButton(
              onPressed: () {
                _searchController.clear();
                state.setSearchQuery('');
                state.setStatusFilter('All');
                state.setTypeFilter('All');
              },
              child: const Text('Reset All Filters'),
            ),
          ],
        ),
      ),
    );
  }

  // KPI Metrics sourced strictly from dedicated GET /api/vehicles/summary
  Widget _buildKpiMetrics(VmsState state, bool isCompact) {
    final summary = state.vehicleSummary;
    return FleetKpiBar(
      items: [
        KpiMetricItem(
          label: 'Total Fleet Assets',
          value: summary.totalVehicles.toString(),
          icon: Icons.directions_car_rounded,
          color: AppColors.deepBlue,
        ),
        KpiMetricItem(
          label: 'Active Units',
          value: summary.activeVehicles.toString(),
          icon: Icons.check_circle_rounded,
          color: AppColors.green,
          hasDot: true,
        ),
        KpiMetricItem(
          label: 'Under Maintenance',
          value: summary.maintenanceVehicles.toString(),
          icon: Icons.build_rounded,
          color: AppColors.purple,
          hasDot: true,
        ),
        KpiMetricItem(
          label: 'Inactive / Standby',
          value: summary.inactiveVehicles.toString(),
          icon: Icons.pause_circle_outline_rounded,
          color: AppColors.neutralStatusText,
        ),
      ],
    );
  }

  // Search & Filter Bar (Feature #6 Search, Feature #7 Filter)
  Widget _buildSearchAndFilterBar(VmsState state) {
    return FleetFilterBar(
      searchController: _searchController,
      searchHint: 'Search Vehicle #, Brand, Driver...',
      onSearchChanged: state.setSearchQuery,
      onClearSearch: () {
        _searchController.clear();
        state.setSearchQuery('');
      },
      filters: [
        FilterDropdownConfig(
          label: 'Status',
          value: state.statusFilter,
          items: const [
            DropdownMenuItem(value: 'All', child: Text('All Statuses', overflow: TextOverflow.ellipsis)),
            DropdownMenuItem(value: 'Active', child: Text('Active', overflow: TextOverflow.ellipsis)),
            DropdownMenuItem(value: 'Maintenance', child: Text('Maintenance', overflow: TextOverflow.ellipsis)),
            DropdownMenuItem(value: 'Inactive', child: Text('Inactive', overflow: TextOverflow.ellipsis)),
          ],
          onChanged: (val) => state.setStatusFilter(val ?? 'All'),
        ),
        FilterDropdownConfig(
          label: 'Type',
          value: state.typeFilter,
          items: [
            const DropdownMenuItem(value: 'All', child: Text('All Types', overflow: TextOverflow.ellipsis)),
            ...Vehicle.standardTypes.map((t) => DropdownMenuItem(value: t, child: Text(t, overflow: TextOverflow.ellipsis))),
          ],
          onChanged: (val) => state.setTypeFilter(val ?? 'All'),
        ),
      ],
    );
  }

  // Vehicles Table with Sorting & Advanced Features
  Widget _buildDesktopTable(BuildContext context, VmsState state, List<Vehicle> vehicles) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Table Column Headers with Sort Clicks
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: const BoxDecoration(
              color: Color(0xFFF9FAFB),
              borderRadius: BorderRadius.vertical(top: Radius.circular(10)),
              border: Border(bottom: BorderSide(color: AppColors.border)),
            ),
            child: Row(
              children: [
                Expanded(flex: 3, child: _sortHeader(state, 'vehicleNumber', 'VEHICLE #')),
                const SizedBox(width: 8),
                Expanded(flex: 2, child: _sortHeader(state, 'company', 'COMPANY')),
                const SizedBox(width: 8),
                Expanded(flex: 3, child: _sortHeader(state, 'brand', 'MAKE / MODEL')),
                const SizedBox(width: 8),
                Expanded(flex: 2, child: _sortHeader(state, 'driver', 'DRIVER')),
                const SizedBox(width: 8),
                const SizedBox(width: 60, child: Text('DOCS', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.charcoalSecondary))),
                const SizedBox(width: 8),
                SizedBox(width: 108, child: _sortHeader(state, 'status', 'STATUS')),
                const SizedBox(width: 40, child: Text('', textAlign: TextAlign.right)),
              ],
            ),
          ),

          // Table Rows
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: vehicles.length,
            separatorBuilder: (_, __) => const Divider(height: 1, color: AppColors.border),
            itemBuilder: (context, idx) {
              final v = vehicles[idx];
              return InkWell(
                onTap: () => FleetModals.showVehicle(context, v),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                  child: Row(
                    children: [
                      // Vehicle Number
                      Expanded(
                        flex: 3,
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(6),
                              decoration: BoxDecoration(color: AppColors.corporateBlueTint, borderRadius: BorderRadius.circular(6)),
                              child: const Icon(Icons.directions_car_rounded, color: AppColors.deepBlue, size: 17),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(v.vehicleNumber, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: AppColors.deepBlue)),
                                  Text(v.type, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11, color: AppColors.charcoalSecondary)),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),

                      // Company
                      Expanded(
                        flex: 2,
                        child: Text(v.company, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13, color: AppColors.charcoal)),
                      ),
                      const SizedBox(width: 8),

                      // Make / Model
                      Expanded(
                        flex: 3,
                        child: Text('${v.brand} ${v.model}', overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.charcoal)),
                      ),
                      const SizedBox(width: 8),

                      // Assigned Driver (Feature #9)
                      Expanded(
                        flex: 2,
                        child: Row(
                          children: [
                            Icon(
                              Icons.person_rounded,
                              size: 15,
                              color: v.hasDriver ? AppColors.deepBlue : AppColors.charcoalMuted,
                            ),
                            const SizedBox(width: 5),
                            Expanded(
                              child: Text(
                                v.hasDriver ? v.driverName! : 'Unassigned',
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: v.hasDriver ? FontWeight.w700 : FontWeight.w400,
                                  color: v.hasDriver ? AppColors.deepBlue : AppColors.charcoalMuted,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),

                      // Documents & Expiry Indicator (Doc icon with count number beside it)
                      SizedBox(
                        width: 60,
                        child: _buildDocCountBadge(v),
                      ),
                      const SizedBox(width: 8),

                      // Status Badge (short and compact)
                      SizedBox(
                        width: 108,
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: StatusBadge(status: v.status),
                        ),
                      ),

                      // Actions (Delete button has trash icon only)
                      SizedBox(
                        width: 40,
                        child: Align(
                          alignment: Alignment.centerRight,
                          child: IconButton(
                            icon: const Icon(Icons.delete_outline_rounded, size: 19, color: AppColors.red),
                            tooltip: 'Delete Vehicle',
                            splashRadius: 18,
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                            onPressed: () => _confirmDelete(context, v),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildDocCountBadge(Vehicle v) {
    Color iconColor;
    String tooltip;

    if (v.isExpiredDocument) {
      iconColor = AppColors.red;
      tooltip = '${v.documentCount} document(s) - EXPIRED';
    } else if (v.isExpiringSoonDocument) {
      iconColor = AppColors.amber;
      tooltip = '${v.documentCount} document(s) - EXPIRING SOON';
    } else if (v.documentCount > 0) {
      iconColor = AppColors.green;
      tooltip = '${v.documentCount} document(s) - ACTIVE';
    } else {
      iconColor = AppColors.charcoalMuted;
      tooltip = '0 documents uploaded';
    }

    return Tooltip(
      message: tooltip,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.description_rounded,
            size: 20,
            color: iconColor,
          ),
          const SizedBox(width: 5),
          Text(
            '${v.documentCount}',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: iconColor,
            ),
          ),
        ],
      ),
    );
  }

  Widget _sortHeader(VmsState state, String field, String label) {
    final isSelected = state.sortBy == field;
    return InkWell(
      onTap: () => state.setSorting(field),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: isSelected ? AppColors.deepBlue : AppColors.charcoalSecondary)),
          const SizedBox(width: 4),
          Icon(
            isSelected
                ? (state.sortAscending ? Icons.arrow_upward_rounded : Icons.arrow_downward_rounded)
                : Icons.unfold_more_rounded,
            size: 14,
            color: isSelected ? AppColors.deepBlue : AppColors.charcoalMuted,
          ),
        ],
      ),
    );
  }

  // Pagination Controls (Feature #7 - Server-Side Paginated)
  Widget _buildPaginationControls(VmsState state) {
    return ServerPaginationBar(
      entityLabel: 'vehicles',
      currentPage: state.currentPage,
      totalPages: state.totalPages,
      pageSize: state.pageSize,
      totalElements: state.totalVehiclesCount,
      onPageChanged: state.setPage,
    );
  }
}
