import 'package:flutter/material.dart';
import '../models/maintenance_record.dart';
import '../state/vms_state.dart';
import '../theme/app_colors.dart';
import '../widgets/fleet_kpi_bar.dart';
import '../widgets/fleet_modals.dart';
import '../widgets/skeleton_loader.dart';

/// Screen for fleet-wide maintenance logs & recording services (Feature #3, #4).
/// Styled identically to Vehicles & Drivers tables with server-side search,
/// filtering, sorting, pagination, and skeleton loading.
class MaintenanceScreen extends StatefulWidget {
  const MaintenanceScreen({super.key});

  @override
  State<MaintenanceScreen> createState() => _MaintenanceScreenState();
}

class _MaintenanceScreenState extends State<MaintenanceScreen> {
  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final state = VmsScope.of(context);
      _searchController.text = state.maintenanceSearchQuery;
      state.fetchAllMaintenance();
      state.fetchMaintenanceSummary();
      if (state.allVehicles.isEmpty) state.fetchVehicles();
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
    final records = state.paginatedMaintenanceRecords;
    final screenWidth = MediaQuery.of(context).size.width;
    final isCompact = screenWidth < 900;

    final summary = state.maintenanceSummary;

    return SingleChildScrollView(
      padding: EdgeInsets.symmetric(horizontal: isCompact ? 16 : 28, vertical: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Dedicated API Maintenance Analytics KPIs
          FleetKpiBar(
            items: [
              KpiMetricItem(
                label: 'Total Service Jobs',
                value: summary.totalJobs.toString(),
                icon: Icons.build_rounded,
                color: AppColors.deepBlue,
              ),
              KpiMetricItem(
                label: 'Completed Jobs',
                value: summary.completedJobs.toString(),
                icon: Icons.check_circle_rounded,
                color: AppColors.green,
                hasDot: true,
              ),
              KpiMetricItem(
                label: 'Active / Scheduled',
                value: (summary.inProgressJobs + summary.scheduledJobs).toString(),
                icon: Icons.pending_actions_rounded,
                color: AppColors.purple,
                hasDot: true,
              ),
              KpiMetricItem(
                label: 'Total Fleet Spend',
                value: '\$${summary.totalCost.toStringAsFixed(0)}',
                icon: Icons.attach_money_rounded,
                color: AppColors.corporateBlue,
              ),
            ],
          ),
          const SizedBox(height: 20),

          // Search & Filter Toolbar (Record Service lives in AppShell top-right header)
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
                    onChanged: (v) => state.setMaintenanceSearchQuery(v),
                    decoration: InputDecoration(
                      hintText: 'Search vehicle #, service type, or vendor...',
                      prefixIcon: const Icon(Icons.search_rounded, size: 18, color: AppColors.charcoalMuted),
                      suffixIcon: _searchController.text.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.clear_rounded, size: 16),
                              onPressed: () {
                                _searchController.clear();
                                state.setMaintenanceSearchQuery('');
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
                  width: isCompact ? double.infinity : 190,
                  child: DropdownButtonFormField<String>(
                    isExpanded: true,
                    value: state.maintenanceStatusFilter,
                    decoration: const InputDecoration(
                      labelText: 'Status',
                      contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                    ),
                    items: const [
                      DropdownMenuItem(value: 'All', child: Text('All Statuses')),
                      DropdownMenuItem(value: 'COMPLETED', child: Text('Completed')),
                      DropdownMenuItem(value: 'IN_PROGRESS', child: Text('In Progress')),
                      DropdownMenuItem(value: 'SCHEDULED', child: Text('Scheduled')),
                    ],
                    onChanged: (val) => state.setMaintenanceStatusFilter(val ?? 'All'),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Maintenance Logs Table & Pagination
          if (state.isLoadingMaintenance)
            const TableSkeletonLoader(rows: 6, columns: 6)
          else if (state.maintenanceError != null)
            _buildErrorState(state)
          else if (records.isEmpty)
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
                    child: _buildMaintenanceTable(context, state, records),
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
          Text(state.maintenanceError!, style: const TextStyle(fontWeight: FontWeight.w600, color: AppColors.red)),
          const SizedBox(height: 12),
          ElevatedButton(
            onPressed: () => state.fetchAllMaintenance(),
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
            const Icon(Icons.build_circle_outlined, size: 56, color: AppColors.charcoalMuted),
            const SizedBox(height: 16),
            const Text('No maintenance records found matching your active filters.', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: AppColors.charcoal)),
            if (state.maintenanceSearchQuery.isNotEmpty || state.maintenanceStatusFilter != 'All') ...[
              const SizedBox(height: 12),
              TextButton(
                onPressed: () {
                  _searchController.clear();
                  state.setMaintenanceSearchQuery('');
                  state.setMaintenanceStatusFilter('All');
                },
                child: const Text('Reset All Filters'),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildMaintenanceTable(BuildContext context, VmsState state, List<MaintenanceRecord> records) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: const BoxDecoration(
              color: Color(0xFFF9FAFB),
              borderRadius: BorderRadius.vertical(top: Radius.circular(10)),
              border: Border(bottom: BorderSide(color: AppColors.border)),
            ),
            child: Row(
              children: [
                Expanded(flex: 2, child: _sortHeader(state, 'vehicle.vehicleNumber', 'VEHICLE #')),
                const SizedBox(width: 8),
                Expanded(flex: 3, child: _sortHeader(state, 'maintenanceType', 'SERVICE TYPE & NOTES')),
                const SizedBox(width: 8),
                SizedBox(width: 96, child: _sortHeader(state, 'serviceDate', 'DATE')),
                const SizedBox(width: 8),
                Expanded(flex: 3, child: _sortHeader(state, 'workshopVendor', 'WORKSHOP / VENDOR')),
                const SizedBox(width: 8),
                SizedBox(width: 88, child: _sortHeader(state, 'cost', 'COST')),
                const SizedBox(width: 8),
                SizedBox(width: 112, child: _sortHeader(state, 'status', 'STATUS')),
                const SizedBox(width: 40, child: Text('', textAlign: TextAlign.right)),
              ],
            ),
          ),
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: records.length,
            separatorBuilder: (_, __) => const Divider(height: 1, color: AppColors.border),
            itemBuilder: (context, idx) {
              final m = records[idx];
              return InkWell(
                onTap: () => FleetModals.showMaintenance(context, m),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                  child: Row(
                    children: [
                      // Vehicle #
                      Expanded(
                        flex: 2,
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(6),
                              decoration: BoxDecoration(color: AppColors.purpleBackground, borderRadius: BorderRadius.circular(6)),
                              child: const Icon(Icons.build_rounded, color: AppColors.purple, size: 15),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                m.vehicleNumber ?? 'Vehicle #${m.vehicleId}',
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: AppColors.deepBlue),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),

                      // Service Type & Notes
                      Expanded(
                        flex: 3,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(m.maintenanceType, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.charcoal)),
                            if (m.notes != null && m.notes!.isNotEmpty)
                              Text(m.notes!, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11, color: AppColors.charcoalSecondary)),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),

                      // Service Date
                      SizedBox(
                        width: 96,
                        child: Text(m.serviceDate.toIso8601String().substring(0, 10), style: const TextStyle(fontSize: 12, color: AppColors.charcoal)),
                      ),
                      const SizedBox(width: 8),

                      // Workshop Vendor
                      Expanded(
                        flex: 3,
                        child: Text(m.workshopVendor, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, color: AppColors.charcoal)),
                      ),
                      const SizedBox(width: 8),

                      // Cost
                      SizedBox(
                        width: 88,
                        child: Text('\$${m.cost.toStringAsFixed(2)}', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.deepBlue)),
                      ),
                      const SizedBox(width: 8),

                      // Status
                      SizedBox(
                        width: 112,
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: m.isCompleted
                                  ? AppColors.greenBackground
                                  : (m.isInProgress ? AppColors.purpleBackground : AppColors.amberBackground),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              m.status,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: m.isCompleted
                                    ? AppColors.green
                                    : (m.isInProgress ? AppColors.purple : AppColors.amber),
                              ),
                            ),
                          ),
                        ),
                      ),

                      // Delete
                      SizedBox(
                        width: 40,
                        child: Align(
                          alignment: Alignment.centerRight,
                          child: IconButton(
                            icon: const Icon(Icons.delete_outline_rounded, size: 19, color: AppColors.red),
                            tooltip: 'Delete Maintenance Record',
                            splashRadius: 18,
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                            onPressed: () => _confirmDeleteMaintenance(context, state, m),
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
    final isSelected = state.maintenanceSortBy == field;
    return InkWell(
      onTap: () => state.setMaintenanceSorting(field),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: Text(
              label,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: isSelected ? AppColors.deepBlue : AppColors.charcoalSecondary),
            ),
          ),
          const SizedBox(width: 4),
          Icon(
            isSelected
                ? (state.maintenanceSortAscending ? Icons.arrow_upward_rounded : Icons.arrow_downward_rounded)
                : Icons.unfold_more_rounded,
            size: 14,
            color: isSelected ? AppColors.deepBlue : AppColors.charcoalMuted,
          ),
        ],
      ),
    );
  }

  Widget _buildPaginationControls(VmsState state) {
    final current = state.maintenanceCurrentPage;
    final total = state.maintenanceTotalPages;
    final totalElements = state.totalMaintenanceCount;

    final startCount = totalElements == 0 ? 0 : ((current - 1) * state.maintenancePageSize) + 1;
    final endCount = (current * state.maintenancePageSize > totalElements) ? totalElements : (current * state.maintenancePageSize);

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
            'Showing $startCount–$endCount of $totalElements maintenance records',
            style: const TextStyle(fontSize: 12, color: AppColors.charcoalSecondary),
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              OutlinedButton.icon(
                onPressed: current > 1 ? () => state.setMaintenancePage(current - 1) : null,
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
                onPressed: current < total ? () => state.setMaintenancePage(current + 1) : null,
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

  void _confirmDeleteMaintenance(BuildContext context, VmsState state, MaintenanceRecord record) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Maintenance Record?'),
        content: Text('Delete ${record.maintenanceType} for ${record.vehicleNumber ?? 'Vehicle #${record.vehicleId}'}?'),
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

    if (confirmed == true && mounted) {
      await state.deleteMaintenanceRecord(record.id);
    }
  }
}
