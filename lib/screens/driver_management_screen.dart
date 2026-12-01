import 'package:flutter/material.dart';
import '../models/driver.dart';
import '../state/vms_state.dart';
import '../theme/app_colors.dart';
import '../widgets/fleet_kpi_bar.dart';
import '../widgets/fleet_modals.dart';
import '../widgets/skeleton_loader.dart';
import '../widgets/status_badge.dart';

/// Screen for managing drivers across the fleet (Feature #8: Driver Management CRUD).
class DriverManagementScreen extends StatefulWidget {
  const DriverManagementScreen({super.key});

  @override
  State<DriverManagementScreen> createState() => _DriverManagementScreenState();
}

class _DriverManagementScreenState extends State<DriverManagementScreen> {
  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final state = VmsScope.of(context);
      _searchController.text = state.driverSearchQuery;
      state.fetchDrivers();
      state.fetchDriverSummary();
      if (state.allVehicles.isEmpty) {
        state.fetchVehicles();
      }
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = VmsScope.of(context);
    final drivers = state.paginatedDrivers;
    final screenWidth = MediaQuery.of(context).size.width;
    final isCompact = screenWidth < 900;

    final summary = state.driverSummary;

    return SingleChildScrollView(
      padding: EdgeInsets.symmetric(horizontal: isCompact ? 16 : 28, vertical: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Dedicated API Driver Analytics KPIs
          FleetKpiBar(
            items: [
              KpiMetricItem(
                label: 'Total Drivers',
                value: summary.totalDrivers.toString(),
                icon: Icons.badge_rounded,
                color: AppColors.deepBlue,
              ),
              KpiMetricItem(
                label: 'Active Drivers',
                value: summary.activeDrivers.toString(),
                icon: Icons.check_circle_rounded,
                color: AppColors.green,
                hasDot: true,
              ),
              KpiMetricItem(
                label: 'Assigned to Vehicles',
                value: summary.assignedDrivers.toString(),
                icon: Icons.directions_car_rounded,
                color: AppColors.corporateBlue,
              ),
              KpiMetricItem(
                label: 'License Alerts (<30d)',
                value: (summary.expiredLicenses + summary.expiringSoonLicenses).toString(),
                icon: Icons.warning_amber_rounded,
                color: summary.expiredLicenses > 0 ? AppColors.red : AppColors.amber,
                hasDot: (summary.expiredLicenses + summary.expiringSoonLicenses) > 0,
              ),
            ],
          ),
          const SizedBox(height: 20),

          // Search & Filter Toolbar (Add Driver lives in AppShell top-right header)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.white,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.border),
            ),
            child: Wrap(
              spacing: 12,
              runSpacing: 12,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                SizedBox(
                  width: isCompact ? double.infinity : 300,
                  child: TextField(
                    controller: _searchController,
                    onChanged: (val) => state.setDriverSearchQuery(val),
                    decoration: InputDecoration(
                      hintText: 'Search driver name, license #, phone...',
                      prefixIcon: const Icon(Icons.search_rounded, size: 18, color: AppColors.charcoalMuted),
                      suffixIcon: _searchController.text.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.clear_rounded, size: 16),
                              onPressed: () {
                                _searchController.clear();
                                state.setDriverSearchQuery('');
                              },
                            )
                          : null,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(6), borderSide: const BorderSide(color: AppColors.border)),
                      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(6), borderSide: const BorderSide(color: AppColors.border)),
                    ),
                  ),
                ),
                SizedBox(
                  width: 170,
                  child: DropdownButtonFormField<String>(
                    isExpanded: true,
                    value: state.driverStatusFilter,
                    decoration: const InputDecoration(
                      labelText: 'Status',
                      contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                    ),
                    items: const [
                      DropdownMenuItem(value: 'All', child: Text('All Statuses')),
                      DropdownMenuItem(value: 'ACTIVE', child: Text('Active')),
                      DropdownMenuItem(value: 'INACTIVE', child: Text('Inactive')),
                      DropdownMenuItem(value: 'ON_LEAVE', child: Text('On Leave')),
                    ],
                    onChanged: (val) => state.setDriverStatusFilter(val ?? 'All'),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Drivers Table & Server-Side Pagination
          if (state.isLoadingDrivers)
            _buildLoadingState()
          else if (state.driversError != null)
            _buildErrorState(state)
          else if (drivers.isEmpty)
            _buildEmptyState(state)
          else ...[
            LayoutBuilder(
              builder: (context, constraints) {
                const double minTableWidth = 720;
                final double tableWidth = constraints.maxWidth > minTableWidth
                    ? constraints.maxWidth
                    : minTableWidth;
                return SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: SizedBox(
                    width: tableWidth,
                    child: _buildDriversTable(state, drivers),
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
          Text(state.driversError!, style: const TextStyle(fontWeight: FontWeight.w600, color: AppColors.red)),
          const SizedBox(height: 12),
          ElevatedButton(
            onPressed: () => state.fetchDrivers(),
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
            const Icon(Icons.badge_outlined, size: 56, color: AppColors.charcoalMuted),
            const SizedBox(height: 16),
            const Text('No drivers found matching your active search or filters.', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: AppColors.charcoal)),
            if (state.driverSearchQuery.isNotEmpty || state.driverStatusFilter != 'All') ...[
              const SizedBox(height: 12),
              TextButton(
                onPressed: () {
                  _searchController.clear();
                  state.setDriverSearchQuery('');
                  state.setDriverStatusFilter('All');
                },
                child: const Text('Reset All Filters'),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildDriversTable(VmsState state, List<Driver> drivers) {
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
                Expanded(flex: 3, child: _sortHeader(state, 'name', 'DRIVER')),
                const SizedBox(width: 8),
                Expanded(flex: 2, child: _sortHeader(state, 'licenseNumber', 'LICENSE #')),
                const SizedBox(width: 8),
                Expanded(flex: 3, child: _sortHeader(state, 'licenseExpiryDate', 'ISSUE & EXPIRY')),
                const SizedBox(width: 8),
                const SizedBox(width: 78, child: Text('DOC', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.charcoalSecondary))),
                const SizedBox(width: 8),
                const Expanded(flex: 2, child: Text('VEHICLE', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.charcoalSecondary))),
                const SizedBox(width: 8),
                SizedBox(width: 108, child: _sortHeader(state, 'status', 'STATUS')),
                const SizedBox(width: 40, child: Text('', textAlign: TextAlign.right)),
              ],
            ),
          ),

          // Table Rows (Click row to open Unified View & Edit Modal)
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: drivers.length,
            separatorBuilder: (_, __) => const Divider(height: 1, color: AppColors.border),
            itemBuilder: (context, idx) {
              final d = drivers[idx];
              return InkWell(
                onTap: () => FleetModals.showDriver(context, d),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                  child: Row(
                    children: [
                      // Driver Name & Contact
                      Expanded(
                        flex: 3,
                        child: Row(
                          children: [
                            Container(
                              width: 32,
                              height: 32,
                              decoration: BoxDecoration(
                                color: AppColors.corporateBlueTint,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                d.name.isNotEmpty ? d.name[0].toUpperCase() : 'D',
                                style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.deepBlue, fontSize: 14),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(d.name, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: AppColors.deepBlue)),
                                  Text(
                                    '${d.phone}${d.email != null && d.email!.isNotEmpty ? ' • ${d.email}' : ''}',
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(fontSize: 11, color: AppColors.charcoalSecondary),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),

                      // License Number
                      Expanded(
                        flex: 2,
                        child: Text(d.licenseNumber, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.charcoal)),
                      ),
                      const SizedBox(width: 8),

                      // Issue & Expiry Dates
                      Expanded(
                        flex: 3,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (d.licenseRenewDate != null)
                              Row(
                                children: [
                                  const Icon(Icons.update_rounded, size: 12, color: AppColors.corporateBlue),
                                  const SizedBox(width: 4),
                                  Flexible(
                                    child: Text(
                                      'Iss: ${d.licenseRenewDate!.toIso8601String().substring(0, 10)}',
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(fontSize: 11, color: AppColors.charcoalSecondary),
                                    ),
                                  ),
                                ],
                              ),
                            Row(
                              children: [
                                Icon(
                                  Icons.event_busy_rounded,
                                  size: 12,
                                  color: d.isLicenseExpired ? AppColors.red : AppColors.amber,
                                ),
                                const SizedBox(width: 4),
                                Flexible(
                                  child: Text(
                                    'Exp: ${d.licenseExpiryDate != null ? d.licenseExpiryDate!.toIso8601String().substring(0, 10) : 'None'}',
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      color: d.isLicenseExpired ? AppColors.red : AppColors.charcoal,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),

                      // Document Badge
                      SizedBox(
                        width: 78,
                        child: d.documentUrl != null && d.documentUrl!.isNotEmpty
                            ? InkWell(
                                onTap: () {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text('Document Link: ${d.documentUrl}'),
                                      backgroundColor: AppColors.corporateBlue,
                                    ),
                                  );
                                },
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: AppColors.greenBackground,
                                    borderRadius: BorderRadius.circular(6),
                                    border: Border.all(color: AppColors.greenBorder),
                                  ),
                                  child: const Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(Icons.description_rounded, size: 13, color: AppColors.green),
                                      SizedBox(width: 3),
                                      Text('File', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.green)),
                                    ],
                                  ),
                                ),
                              )
                            : const Text('None', style: TextStyle(fontSize: 11, color: AppColors.charcoalMuted)),
                      ),
                      const SizedBox(width: 8),

                      // Assigned Vehicle
                      Expanded(
                        flex: 2,
                        child: Row(
                          children: [
                            Icon(
                              Icons.directions_car_rounded,
                              size: 14,
                              color: d.hasAssignedVehicle ? AppColors.deepBlue : AppColors.charcoalMuted,
                            ),
                            const SizedBox(width: 5),
                            Expanded(
                              child: Text(
                                d.hasAssignedVehicle ? d.assignedVehicleNumber! : 'Unassigned',
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: d.hasAssignedVehicle ? FontWeight.w700 : FontWeight.w400,
                                  color: d.hasAssignedVehicle ? AppColors.deepBlue : AppColors.charcoalMuted,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),

                      // Status Badge (Short & Compact matching Vehicle Table)
                      SizedBox(
                        width: 108,
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: StatusBadge(status: d.status),
                        ),
                      ),

                      // Actions (Trash icon only, click row to edit)
                      SizedBox(
                        width: 40,
                        child: Align(
                          alignment: Alignment.centerRight,
                          child: IconButton(
                            icon: const Icon(Icons.delete_outline_rounded, size: 19, color: AppColors.red),
                            tooltip: 'Delete Driver',
                            splashRadius: 18,
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                            onPressed: () => _confirmDeleteDriver(context, d),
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

  Widget _sortHeader(VmsState state, String field, String label) {
    final isSelected = state.driverSortBy == field;
    return InkWell(
      onTap: () => state.setDriverSorting(field),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: isSelected ? AppColors.deepBlue : AppColors.charcoalSecondary)),
          const SizedBox(width: 4),
          Icon(
            isSelected
                ? (state.driverSortAscending ? Icons.arrow_upward_rounded : Icons.arrow_downward_rounded)
                : Icons.unfold_more_rounded,
            size: 14,
            color: isSelected ? AppColors.deepBlue : AppColors.charcoalMuted,
          ),
        ],
      ),
    );
  }

  Widget _buildPaginationControls(VmsState state) {
    final current = state.driverCurrentPage;
    final total = state.driverTotalPages;
    final totalElements = state.totalDriversCount;

    final startCount = totalElements == 0 ? 0 : ((current - 1) * state.driverPageSize) + 1;
    final endCount = (current * state.driverPageSize > totalElements) ? totalElements : (current * state.driverPageSize);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.border),
      ),
      child: Wrap(
        spacing: 12,
        runSpacing: 8,
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text(
            'Showing $startCount–$endCount of $totalElements drivers',
            style: const TextStyle(fontSize: 12, color: AppColors.charcoalSecondary),
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              OutlinedButton.icon(
                onPressed: current > 1 ? () => state.setDriverPage(current - 1) : null,
                icon: const Icon(Icons.chevron_left_rounded, size: 16),
                label: const Text('Previous'),
                style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8)),
              ),
              const SizedBox(width: 10),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(color: AppColors.corporateBlueTint, borderRadius: BorderRadius.circular(6)),
                child: Text('Page $current of $total', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.deepBlue)),
              ),
              const SizedBox(width: 10),
              OutlinedButton.icon(
                onPressed: current < total ? () => state.setDriverPage(current + 1) : null,
                icon: const Icon(Icons.chevron_right_rounded, size: 16),
                label: const Text('Next'),
                style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8)),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _confirmDeleteDriver(BuildContext context, Driver driver) async {
    final messenger = ScaffoldMessenger.of(context);
    final state = VmsScope.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Delete Driver: ${driver.name}?'),
        content: Text('Are you sure you want to remove driver ${driver.name} (${driver.licenseNumber}) from the fleet registry? Any assigned vehicle will be unassigned.'),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.red, foregroundColor: AppColors.white),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        await state.deleteDriver(driver.id);
        if (mounted) {
          messenger.showSnackBar(
            SnackBar(backgroundColor: AppColors.charcoal, content: Text('Driver ${driver.name} removed successfully.')),
          );
        }
      } catch (e) {
        if (mounted) {
          messenger.showSnackBar(
            SnackBar(backgroundColor: AppColors.red, content: Text('Failed to delete driver: $e')),
          );
        }
      }
    }
  }
}
