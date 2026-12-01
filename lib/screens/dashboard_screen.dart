import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../models/dashboard_summary.dart';
import '../models/driver.dart';
import '../models/maintenance_record.dart';
import '../models/vehicle_document.dart';
import '../state/vms_state.dart';
import '../theme/app_colors.dart';
import '../widgets/dashboard_charts.dart';
import '../widgets/document_expiry_badge.dart';
import '../widgets/fleet_modals.dart';
import '../widgets/skeleton_loader.dart';

/// Fully Redesigned Interactive Fleet Analytics Dashboard (Feature #10).
/// All KPIs, pie/donut charts, bar charts, trend line/area graphs, and
/// interactive tables are populated dynamically via `/api/dashboard/summary`.
class DashboardScreen extends StatefulWidget {
  final VoidCallback onNavigateToVehicles;
  final VoidCallback onNavigateToDrivers;
  final VoidCallback onNavigateToMaintenance;
  final VoidCallback? onNavigateToDocuments;

  const DashboardScreen({
    super.key,
    required this.onNavigateToVehicles,
    required this.onNavigateToDrivers,
    required this.onNavigateToMaintenance,
    this.onNavigateToDocuments,
  });

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  // Interactive chart & table controls
  bool _fleetPieMode = false;
  bool _docPieMode = false;
  bool _trendShowBars = false;
  bool _trendMetricCost = true; // true = Cost ($), false = Job Count
  bool _fleetBreakdownByCompany = true; // true = Company, false = Vehicle Type
  bool _maintRightShowServiceTypes = false; // false = Status Donut, true = Service Type Bars
  String _docTableFilter = 'ALL'; // ALL, EXPIRED, EXPIRING_SOON
  bool _complianceShowDrivers = false; // false = Vehicle Docs, true = Driver Licenses
  bool _maintTableShowTopVehicles = false; // false = Recent Logs, true = Top Cost Vehicles

  @override
  Widget build(BuildContext context) {
    final state = VmsScope.of(context);
    final summary = state.dashboardSummary;
    final screenWidth = MediaQuery.of(context).size.width;
    final isCompact = screenWidth < 900;
    final isMobile = screenWidth < 600;

    if (state.isLoadingDashboard && summary.totalVehicles == 0 && summary.totalDocuments == 0) {
      return const DashboardSkeletonLoader();
    }

    return RefreshIndicator(
      color: AppColors.corporateBlue,
      onRefresh: () => state.loadAllFleetData(),
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.symmetric(horizontal: isMobile ? 12 : 24, vertical: 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // 1. Live Control Header Bar
            _buildTopControlStrip(state, summary, isMobile),
            const SizedBox(height: 16),

            // 2. Primary Dynamic KPI Cards
            _buildPrimaryKpiGrid(summary, isMobile),
            const SizedBox(height: 20),

            // 3. Interactive Distribution Charts (Fleet Status & Document Compliance)
            _buildTwoColumnResponsive(
              isCompact: isCompact,
              left: _buildFleetDistributionCard(summary),
              right: _buildDocumentComplianceCard(summary),
            ),
            const SizedBox(height: 20),

            // 4. Interactive Maintenance Trend Graph + Maintenance Status / Service Breakdown
            _buildTwoColumnResponsive(
              isCompact: isCompact,
              leftFlex: 6,
              rightFlex: 4,
              left: _buildMaintenanceTrendCard(state, summary),
              right: _buildMaintenanceBreakdownCard(summary),
            ),
            const SizedBox(height: 20),

            // 5. Interactive Category Stacked Bar Charts (Fleet Breakdown & Docs by Type)
            _buildTwoColumnResponsive(
              isCompact: isCompact,
              left: _buildFleetCategoryBarCard(summary),
              right: _buildDocumentsByTypeBarCard(summary),
            ),
            const SizedBox(height: 20),

            // 6. Interactive Data Tables (Urgent Compliance & Maintenance Logs/Top Vehicles)
            _buildTwoColumnResponsive(
              isCompact: isCompact,
              left: _buildComplianceTableCard(context, state, summary),
              right: _buildMaintenanceTableCard(context, state, summary),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildTwoColumnResponsive({
    required bool isCompact,
    required Widget left,
    required Widget right,
    int leftFlex = 5,
    int rightFlex = 5,
  }) {
    if (isCompact) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          left,
          const SizedBox(height: 16),
          right,
        ],
      );
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(flex: leftFlex, child: left),
        const SizedBox(width: 16),
        Expanded(flex: rightFlex, child: right),
      ],
    );
  }

  // --- 1. TOP CONTROL BAR ---
  Widget _buildTopControlStrip(VmsState state, DashboardSummary s, bool isMobile) {
    final hasUrgentAlerts = s.expiredDocumentsCount > 0 || s.expiredDriverLicensesCount > 0;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      child: Wrap(
        spacing: 12,
        runSpacing: 10,
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 9,
                    height: 9,
                    decoration: BoxDecoration(
                      color: state.isLoadingDashboard ? AppColors.amber : AppColors.green,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      state.isLoadingDashboard
                          ? 'Syncing live fleet analytics...'
                          : 'Live Fleet Analytics (${s.totalVehicles} vehicles • ${s.totalDocuments} docs)',
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.charcoal),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              if (hasUrgentAlerts)
                InkWell(
                  onTap: widget.onNavigateToDocuments ?? widget.onNavigateToVehicles,
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: AppColors.redBackground,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.redBorder),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.warning_amber_rounded, size: 13, color: AppColors.red),
                        const SizedBox(width: 4),
                        Text(
                          '${s.expiredDocumentsCount + s.expiredDriverLicensesCount} Expired',
                          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.red),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (!isMobile)
                const Padding(
                  padding: EdgeInsets.only(right: 8),
                  child: Text('Trend Window:', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.charcoalSecondary)),
                ),
              _segmentedToggle(
                options: const ['3M', '6M', '12M'],
                selectedIndex: state.dashboardMonths == 3 ? 0 : (state.dashboardMonths == 12 ? 2 : 1),
                onChanged: (idx) {
                  final months = idx == 0 ? 3 : (idx == 2 ? 12 : 6);
                  state.setDashboardMonths(months);
                },
              ),
              const SizedBox(width: 8),
              OutlinedButton.icon(
                onPressed: state.isLoadingDashboard ? null : () => state.loadAllFleetData(),
                icon: const Icon(Icons.refresh_rounded, size: 16),
                label: Text(isMobile ? 'Sync' : 'Refresh'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.deepBlue,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  side: const BorderSide(color: AppColors.borderDark),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // --- 2. KPI GRID ---
  Widget _buildPrimaryKpiGrid(DashboardSummary s, bool isMobile) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth;
        int cols = 6;
        if (w < 540) {
          cols = 1;
        } else if (w < 860) {
          cols = 2;
        } else if (w < 1240) {
          cols = 3;
        }
        const spacing = 12.0;
        final cardWidth = cols == 1 ? w : (w - spacing * (cols - 1)) / cols;

        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: [
            _kpiTile(
              width: cardWidth,
              title: 'TOTAL VEHICLES',
              value: s.totalVehicles.toString(),
              footer: '${s.fleetAvailabilityRate.toStringAsFixed(0)}% fleet availability',
              icon: Icons.directions_car_rounded,
              color: AppColors.deepBlue,
              bgTint: AppColors.corporateBlueTint,
              onTap: widget.onNavigateToVehicles,
            ),
            _kpiTile(
              width: cardWidth,
              title: 'ACTIVE VEHICLES',
              value: s.activeVehicles.toString(),
              footer: '${s.inactiveVehicles} inactive standby',
              icon: Icons.check_circle_rounded,
              color: AppColors.green,
              bgTint: AppColors.greenBackground,
              onTap: widget.onNavigateToVehicles,
            ),
            _kpiTile(
              width: cardWidth,
              title: 'UNDER MAINTENANCE',
              value: s.maintenanceVehicles.toString(),
              footer: '${s.inProgressMaintenanceCount} active workshop jobs',
              icon: Icons.build_rounded,
              color: AppColors.purple,
              bgTint: AppColors.purpleBackground,
              onTap: widget.onNavigateToMaintenance,
            ),
            _kpiTile(
              width: cardWidth,
              title: 'DOCUMENT EXPIRY',
              value: '${s.expiredDocumentsCount + s.expiringSoonDocumentsCount}',
              footer: '${s.expiredDocumentsCount} expired • ${s.expiringSoonDocumentsCount} soon',
              icon: Icons.folder_copy_rounded,
              color: s.expiredDocumentsCount > 0 ? AppColors.red : AppColors.amber,
              bgTint: s.expiredDocumentsCount > 0 ? AppColors.redBackground : AppColors.amberBackground,
              onTap: widget.onNavigateToDocuments ?? widget.onNavigateToVehicles,
            ),
            _kpiTile(
              width: cardWidth,
              title: 'MAINTENANCE SPEND',
              value: '\$${_formatCompactCurrency(s.totalMaintenanceCost)}',
              footer: '${s.totalMaintenanceJobs} jobs • avg \$${s.averageMaintenanceCost.toStringAsFixed(0)}',
              icon: Icons.payments_rounded,
              color: AppColors.corporateBluePressed,
              bgTint: AppColors.corporateBlueTint,
              onTap: widget.onNavigateToMaintenance,
            ),
            _kpiTile(
              width: cardWidth,
              title: 'DRIVER COVERAGE',
              value: '${s.assignedDrivers}/${s.totalDrivers}',
              footer: '${s.unassignedDrivers} unassigned drivers',
              icon: Icons.badge_rounded,
              color: AppColors.deepBlue,
              bgTint: AppColors.softGray,
              onTap: widget.onNavigateToDrivers,
            ),
          ],
        );
      },
    );
  }

  Widget _kpiTile({
    required double width,
    required String title,
    required String value,
    required String footer,
    required IconData icon,
    required Color color,
    required Color bgTint,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        width: width,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      color: AppColors.charcoalSecondary,
                      letterSpacing: 0.5,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: bgTint,
                    borderRadius: BorderRadius.circular(7),
                  ),
                  child: Icon(icon, size: 16, color: color),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              value,
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: color, height: 1.1),
            ),
            const SizedBox(height: 6),
            Text(
              footer,
              style: const TextStyle(fontSize: 11, color: AppColors.charcoalSecondary),
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  // --- 3A. FLEET STATUS PIE / DONUT CHART ---
  Widget _buildFleetDistributionCard(DashboardSummary s) {
    return _sectionCard(
      title: 'Fleet Operational Status',
      subtitle: 'Active vs Under Maintenance vs Inactive units',
      trailing: _segmentedToggle(
        options: const ['Donut', 'Pie'],
        selectedIndex: _fleetPieMode ? 1 : 0,
        onChanged: (i) => setState(() => _fleetPieMode = i == 1),
      ),
      child: InteractiveDonutChart(
        isPieMode: _fleetPieMode,
        centerTitle: s.totalVehicles.toString(),
        centerSubtitle: 'Total Fleet',
        segments: [
          DonutChartSegment(
            label: 'Active',
            value: s.activeVehicles.toDouble(),
            color: AppColors.green,
            onTap: widget.onNavigateToVehicles,
          ),
          DonutChartSegment(
            label: 'Under Maintenance',
            value: s.maintenanceVehicles.toDouble(),
            color: AppColors.purple,
            onTap: widget.onNavigateToMaintenance,
          ),
          DonutChartSegment(
            label: 'Inactive',
            value: s.inactiveVehicles.toDouble(),
            color: AppColors.neutralStatusText,
            onTap: widget.onNavigateToVehicles,
          ),
        ],
      ),
    );
  }

  // --- 3B. DOCUMENT EXPIRY & COMPLIANCE PIE / DONUT CHART ---
  Widget _buildDocumentComplianceCard(DashboardSummary s) {
    return _sectionCard(
      title: 'Document Expiry Health',
      subtitle: '${s.documentComplianceRate.toStringAsFixed(0)}% fleet compliance across ${s.totalDocuments} files',
      trailing: _segmentedToggle(
        options: const ['Donut', 'Pie'],
        selectedIndex: _docPieMode ? 1 : 0,
        onChanged: (i) => setState(() => _docPieMode = i == 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InteractiveDonutChart(
            isPieMode: _docPieMode,
            centerTitle: '${s.documentComplianceRate.toStringAsFixed(0)}%',
            centerSubtitle: 'Compliant',
            segments: [
              DonutChartSegment(
                label: 'Valid',
                value: s.validDocumentsCount.toDouble(),
                color: AppColors.green,
                onTap: widget.onNavigateToDocuments,
              ),
              DonutChartSegment(
                label: 'Permanent',
                value: s.permanentDocumentsCount.toDouble(),
                color: AppColors.corporateBlue,
                onTap: widget.onNavigateToDocuments,
              ),
              DonutChartSegment(
                label: 'Expiring Soon (≤30d)',
                value: s.expiringSoonDocumentsCount.toDouble(),
                color: AppColors.amber,
                onTap: widget.onNavigateToDocuments,
              ),
              DonutChartSegment(
                label: 'Expired',
                value: s.expiredDocumentsCount.toDouble(),
                color: AppColors.red,
                onTap: widget.onNavigateToDocuments,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: AppColors.softGray,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppColors.border),
            ),
            child: Wrap(
              spacing: 8,
              runSpacing: 4,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                const Text(
                  'Driver Licenses:',
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.charcoalSecondary),
                ),
                Text(
                  '${s.expiredDriverLicensesCount} expired • ${s.expiringSoonDriverLicensesCount} expiring soon',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: s.expiredDriverLicensesCount > 0 ? AppColors.red : AppColors.charcoal,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // --- 4A. INTERACTIVE MAINTENANCE TREND GRAPH ---
  Widget _buildMaintenanceTrendCard(VmsState state, DashboardSummary s) {
    final points = s.monthlyMaintenanceStats.map((m) {
      return TrendDataPoint(
        label: m.monthLabel,
        value: _trendMetricCost ? m.totalCost : m.jobCount.toDouble(),
        secondaryCount: m.jobCount,
        tooltipTitle: m.monthLabel,
        tooltipSubtitle:
            'Spend: \$${m.totalCost.toStringAsFixed(0)} • ${m.jobCount} jobs (${m.completedCount} done, ${m.inProgressCount} active, ${m.scheduledCount} sched)',
      );
    }).toList();

    return _sectionCard(
      title: 'Maintenance Cost & Activity Trend',
      subtitle: 'Last ${state.dashboardMonths} months performance from API',
      trailing: Wrap(
        spacing: 8,
        runSpacing: 6,
        children: [
          _segmentedToggle(
            options: const ['Cost', 'Jobs'],
            selectedIndex: _trendMetricCost ? 0 : 1,
            onChanged: (i) => setState(() => _trendMetricCost = i == 0),
          ),
          _segmentedToggle(
            options: const ['Line', 'Bar'],
            selectedIndex: _trendShowBars ? 1 : 0,
            onChanged: (i) => setState(() => _trendShowBars = i == 1),
          ),
        ],
      ),
      child: InteractiveTrendChart(
        points: points,
        showBars: _trendShowBars,
        primaryColor: _trendMetricCost ? AppColors.corporateBlue : AppColors.purple,
        valueFormatter: (val) => _trendMetricCost
            ? '\$${_formatCompactCurrency(val)}'
            : val.round().toString(),
      ),
    );
  }

  // --- 4B. MAINTENANCE STATUS DONUT / TOP SERVICE TYPES BAR ---
  Widget _buildMaintenanceBreakdownCard(DashboardSummary s) {
    return _sectionCard(
      title: 'Maintenance Statistics',
      subtitle: 'Status mix & expenditure by service category',
      trailing: _segmentedToggle(
        options: const ['Status', 'Types'],
        selectedIndex: _maintRightShowServiceTypes ? 1 : 0,
        onChanged: (i) => setState(() => _maintRightShowServiceTypes = i == 1),
      ),
      child: _maintRightShowServiceTypes
          ? _buildMaintenanceTypeCostBars(s.maintenanceByType)
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                InteractiveDonutChart(
                  chartSize: 164,
                  centerTitle: s.totalMaintenanceJobs.toString(),
                  centerSubtitle: 'Total Jobs',
                  segments: [
                    DonutChartSegment(
                      label: 'Completed',
                      value: s.completedMaintenanceCount.toDouble(),
                      color: AppColors.green,
                      onTap: widget.onNavigateToMaintenance,
                    ),
                    DonutChartSegment(
                      label: 'In Progress',
                      value: s.inProgressMaintenanceCount.toDouble(),
                      color: AppColors.purple,
                      onTap: widget.onNavigateToMaintenance,
                    ),
                    DonutChartSegment(
                      label: 'Scheduled',
                      value: s.scheduledMaintenanceCount.toDouble(),
                      color: AppColors.amber,
                      onTap: widget.onNavigateToMaintenance,
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    _miniStatBox('Total Spend', '\$${s.totalMaintenanceCost.toStringAsFixed(0)}', AppColors.deepBlue),
                    const SizedBox(width: 8),
                    _miniStatBox('Avg / Job', '\$${s.averageMaintenanceCost.toStringAsFixed(0)}', AppColors.purple),
                  ],
                ),
              ],
            ),
    );
  }

  Widget _buildMaintenanceTypeCostBars(List<CategoryCostBreakdownItem> items) {
    if (items.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 40),
        child: Center(
          child: Text('No maintenance cost breakdown available.', style: TextStyle(fontSize: 12, color: AppColors.charcoalMuted)),
        ),
      );
    }
    final maxCost = items.fold<double>(1.0, (prev, e) => math.max(prev, e.totalCost));
    return Column(
      children: items.take(6).map((item) {
        final ratio = (item.totalCost / maxCost).clamp(0.0, 1.0);
        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      '${item.label} (${item.count})',
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.charcoal),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Text(
                    '\$${item.totalCost.toStringAsFixed(0)}',
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: AppColors.deepBlue),
                  ),
                ],
              ),
              const SizedBox(height: 5),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: ratio,
                  minHeight: 8,
                  backgroundColor: AppColors.softGray,
                  valueColor: const AlwaysStoppedAnimation<Color>(AppColors.purple),
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  Widget _miniStatBox(String label, String value, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: AppColors.softGray,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: AppColors.charcoalSecondary)),
            const SizedBox(height: 2),
            Text(value, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: color)),
          ],
        ),
      ),
    );
  }

  // --- 5A. VEHICLES BY COMPANY / TYPE STACKED BAR CHART ---
  Widget _buildFleetCategoryBarCard(DashboardSummary s) {
    final source = _fleetBreakdownByCompany ? s.vehiclesByCompany : s.vehiclesByType;
    return _sectionCard(
      title: 'Fleet Distribution Breakdown',
      subtitle: _fleetBreakdownByCompany ? 'Vehicles grouped by company' : 'Vehicles grouped by classification type',
      trailing: _segmentedToggle(
        options: const ['Company', 'Type'],
        selectedIndex: _fleetBreakdownByCompany ? 0 : 1,
        onChanged: (i) => setState(() => _fleetBreakdownByCompany = i == 0),
      ),
      child: InteractiveStackedBarList(
        labels: source.map((e) => e.label).toList(),
        legendItems: const [
          StackedBarSegment(label: 'Active', count: 1, color: AppColors.green),
          StackedBarSegment(label: 'Maintenance', count: 1, color: AppColors.purple),
          StackedBarSegment(label: 'Inactive', count: 1, color: AppColors.neutralStatusText),
        ],
        rows: source.map((e) {
          return [
            StackedBarSegment(label: 'Active', count: e.active, color: AppColors.green),
            StackedBarSegment(label: 'Maintenance', count: e.maintenance, color: AppColors.purple),
            StackedBarSegment(label: 'Inactive', count: e.inactive, color: AppColors.neutralStatusText),
          ];
        }).toList(),
      ),
    );
  }

  // --- 5B. DOCUMENTS BY TYPE STACKED BAR CHART ---
  Widget _buildDocumentsByTypeBarCard(DashboardSummary s) {
    final source = s.documentsByType;
    return _sectionCard(
      title: 'Compliance by Document Type',
      subtitle: 'Status distribution across certificates and permits',
      trailing: TextButton(
        onPressed: widget.onNavigateToDocuments,
        child: const Text('Open Vault', style: TextStyle(fontSize: 12)),
      ),
      child: InteractiveStackedBarList(
        labels: source.map((e) => VehicleDocument.formatDocumentType(e.documentType)).toList(),
        legendItems: const [
          StackedBarSegment(label: 'Valid', count: 1, color: AppColors.green),
          StackedBarSegment(label: 'Permanent', count: 1, color: AppColors.corporateBlue),
          StackedBarSegment(label: 'Expiring Soon', count: 1, color: AppColors.amber),
          StackedBarSegment(label: 'Expired', count: 1, color: AppColors.red),
        ],
        rows: source.map((e) {
          return [
            StackedBarSegment(label: 'Valid', count: e.valid, color: AppColors.green),
            StackedBarSegment(label: 'Permanent', count: e.permanent, color: AppColors.corporateBlue),
            StackedBarSegment(label: 'Expiring Soon', count: e.expiringSoon, color: AppColors.amber),
            StackedBarSegment(label: 'Expired', count: e.expired, color: AppColors.red),
          ];
        }).toList(),
      ),
    );
  }

  // --- 6A. INTERACTIVE COMPLIANCE ALERTS TABLE ---
  Widget _buildComplianceTableCard(BuildContext context, VmsState state, DashboardSummary s) {
    final filteredDocs = s.urgentDocuments.where((d) {
      if (_docTableFilter == 'EXPIRED') return d.isExpired;
      if (_docTableFilter == 'EXPIRING_SOON') return d.isExpiringSoon;
      return true;
    }).toList();

    return _sectionCard(
      title: 'Urgent Expiry & Compliance Queue',
      subtitle: _complianceShowDrivers
          ? 'Driver licenses expired or expiring within 30 days'
          : 'Vehicle documents requiring renewal action',
      trailing: Wrap(
        spacing: 8,
        runSpacing: 6,
        children: [
          _segmentedToggle(
            options: const ['Docs', 'Licenses'],
            selectedIndex: _complianceShowDrivers ? 1 : 0,
            onChanged: (i) => setState(() => _complianceShowDrivers = i == 1),
          ),
          if (!_complianceShowDrivers)
            _segmentedToggle(
              options: const ['All', 'Expired', 'Soon'],
              selectedIndex: _docTableFilter == 'EXPIRED' ? 1 : (_docTableFilter == 'EXPIRING_SOON' ? 2 : 0),
              onChanged: (i) {
                setState(() {
                  _docTableFilter = i == 1 ? 'EXPIRED' : (i == 2 ? 'EXPIRING_SOON' : 'ALL');
                });
              },
            ),
        ],
      ),
      child: _complianceShowDrivers
          ? _buildExpiringDriversTable(s.expiringDrivers)
          : _buildUrgentDocsTable(context, state, filteredDocs),
    );
  }

  Widget _buildUrgentDocsTable(BuildContext context, VmsState state, List<VehicleDocument> docs) {
    if (docs.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 28),
        child: Column(
          children: [
            Icon(Icons.verified_rounded, size: 34, color: AppColors.green),
            SizedBox(height: 8),
            Text('All vehicle documents in this filter are compliant.', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.green)),
          ],
        ),
      );
    }

    return _responsiveDataTable(
      DataTable(
        headingRowHeight: 38,
        dataRowMinHeight: 44,
        dataRowMaxHeight: 54,
        columnSpacing: 16,
        headingRowColor: WidgetStateProperty.all(AppColors.softGray),
        columns: const [
          DataColumn(label: Text('VEHICLE', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700))),
          DataColumn(label: Text('DOCUMENT', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700))),
          DataColumn(label: Text('EXPIRY DATE', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700))),
          DataColumn(label: Text('STATUS', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700))),
        ],
        rows: docs.map((d) {
          return DataRow(
            onSelectChanged: (_) => FleetModals.showDocument(context, d),
            cells: [
              DataCell(Text(d.vehicleNumber ?? '#${d.vehicleId}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: AppColors.deepBlue))),
              DataCell(Text(VehicleDocument.formatDocumentType(d.documentType), style: const TextStyle(fontSize: 12, color: AppColors.charcoal))),
              DataCell(Text(d.expiryDate != null ? d.expiryDate!.toIso8601String().substring(0, 10) : 'N/A', style: const TextStyle(fontSize: 12))),
              DataCell(DocumentExpiryBadge(status: d.expiryStatus, daysUntilExpiry: d.daysUntilExpiry)),
            ],
          );
        }).toList(),
      ),
    );
  }

  Widget _buildExpiringDriversTable(List<Driver> drivers) {
    if (drivers.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 28),
        child: Column(
          children: [
            Icon(Icons.badge_rounded, size: 34, color: AppColors.green),
            SizedBox(height: 8),
            Text('No driver licenses expired or expiring within 30 days.', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.green)),
          ],
        ),
      );
    }

    return _responsiveDataTable(
      DataTable(
        headingRowHeight: 38,
        dataRowMinHeight: 44,
        dataRowMaxHeight: 54,
        columnSpacing: 16,
        headingRowColor: WidgetStateProperty.all(AppColors.softGray),
        columns: const [
          DataColumn(label: Text('DRIVER', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700))),
          DataColumn(label: Text('LICENSE #', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700))),
          DataColumn(label: Text('EXPIRY', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700))),
          DataColumn(label: Text('HEALTH', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700))),
        ],
        rows: drivers.map((dr) {
          final isExp = dr.isLicenseExpired;
          return DataRow(
            onSelectChanged: (_) => FleetModals.showDriver(context, dr),
            cells: [
              DataCell(Text(dr.name, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.charcoal))),
              DataCell(Text(dr.licenseNumber, style: const TextStyle(fontSize: 12))),
              DataCell(Text(dr.licenseExpiryDate != null ? dr.licenseExpiryDate!.toIso8601String().substring(0, 10) : 'N/A', style: const TextStyle(fontSize: 12))),
              DataCell(
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: isExp ? AppColors.redBackground : AppColors.amberBackground,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    isExp ? 'EXPIRED' : 'EXPIRING SOON',
                    style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: isExp ? AppColors.red : AppColors.amber),
                  ),
                ),
              ),
            ],
          );
        }).toList(),
      ),
    );
  }

  // --- 6B. INTERACTIVE MAINTENANCE TABLE (RECENT LOGS / TOP SPEND VEHICLES) ---
  Widget _buildMaintenanceTableCard(BuildContext context, VmsState state, DashboardSummary s) {
    return _sectionCard(
      title: 'Maintenance & Spend Ledger',
      subtitle: _maintTableShowTopVehicles
          ? 'Highest cumulative maintenance spend per vehicle'
          : 'Latest fleet workshop and service activities',
      trailing: _segmentedToggle(
        options: const ['Recent Logs', 'Top Vehicles'],
        selectedIndex: _maintTableShowTopVehicles ? 1 : 0,
        onChanged: (i) => setState(() => _maintTableShowTopVehicles = i == 1),
      ),
      child: _maintTableShowTopVehicles
          ? _buildTopVehiclesSpendTable(context, state, s.topMaintenanceVehicles)
          : _buildRecentMaintenanceTable(context, state, s.recentMaintenance),
    );
  }

  Widget _buildRecentMaintenanceTable(BuildContext context, VmsState state, List<MaintenanceRecord> records) {
    if (records.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 28),
        child: Center(
          child: Text('No maintenance logs recorded yet.', style: TextStyle(fontSize: 13, color: AppColors.charcoalMuted)),
        ),
      );
    }

    return _responsiveDataTable(
      DataTable(
        headingRowHeight: 38,
        dataRowMinHeight: 44,
        dataRowMaxHeight: 54,
        columnSpacing: 16,
        headingRowColor: WidgetStateProperty.all(AppColors.softGray),
        columns: const [
          DataColumn(label: Text('VEHICLE', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700))),
          DataColumn(label: Text('SERVICE & VENDOR', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700))),
          DataColumn(label: Text('COST', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700))),
          DataColumn(label: Text('STATUS', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700))),
        ],
        rows: records.map((m) {
          return DataRow(
            onSelectChanged: (_) => FleetModals.showMaintenance(context, m),
            cells: [
              DataCell(Text(m.vehicleNumber ?? '#${m.vehicleId}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: AppColors.deepBlue))),
              DataCell(
                Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(m.maintenanceType, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.charcoal)),
                    Text('${m.workshopVendor} • ${m.serviceDate.toIso8601String().substring(0, 10)}', style: const TextStyle(fontSize: 10, color: AppColors.charcoalSecondary)),
                  ],
                ),
              ),
              DataCell(Text('\$${m.cost.toStringAsFixed(0)}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700))),
              DataCell(
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                  decoration: BoxDecoration(
                    color: m.isCompleted
                        ? AppColors.greenBackground
                        : (m.isInProgress ? AppColors.purpleBackground : AppColors.amberBackground),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    m.status,
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      color: m.isCompleted
                          ? AppColors.green
                          : (m.isInProgress ? AppColors.purple : AppColors.amber),
                    ),
                  ),
                ),
              ),
            ],
          );
        }).toList(),
      ),
    );
  }

  Widget _buildTopVehiclesSpendTable(BuildContext context, VmsState state, List<VehicleCostStat> stats) {
    if (stats.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 28),
        child: Center(
          child: Text('No vehicle spend records available.', style: TextStyle(fontSize: 13, color: AppColors.charcoalMuted)),
        ),
      );
    }

    return _responsiveDataTable(
      DataTable(
        headingRowHeight: 38,
        dataRowMinHeight: 44,
        dataRowMaxHeight: 54,
        columnSpacing: 16,
        headingRowColor: WidgetStateProperty.all(AppColors.softGray),
        columns: const [
          DataColumn(label: Text('VEHICLE', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700))),
          DataColumn(label: Text('MODEL / COMPANY', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700))),
          DataColumn(label: Text('JOBS', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700))),
          DataColumn(label: Text('TOTAL SPEND', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700))),
        ],
        rows: stats.map((st) {
          return DataRow(
            onSelectChanged: (_) {
              final vehicle = state.allVehicles.where((v) => v.id == st.vehicleId).firstOrNull;
              if (vehicle != null) {
                FleetModals.showVehicle(context, vehicle);
              } else {
                widget.onNavigateToVehicles();
              }
            },
            cells: [
              DataCell(Text(st.vehicleNumber, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: AppColors.deepBlue))),
              DataCell(
                Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(st.brandModel, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.charcoal)),
                    Text(st.company, style: const TextStyle(fontSize: 10, color: AppColors.charcoalSecondary)),
                  ],
                ),
              ),
              DataCell(Text('${st.jobCount}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700))),
              DataCell(Text('\$${st.totalCost.toStringAsFixed(0)}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: AppColors.purple))),
            ],
          );
        }).toList(),
      ),
    );
  }

  Widget _responsiveDataTable(DataTable table) {
    return LayoutBuilder(
      builder: (context, constraints) {
        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: ConstrainedBox(
            constraints: BoxConstraints(minWidth: constraints.maxWidth),
            child: table,
          ),
        );
      },
    );
  }

  // --- SHARED UI HELPERS ---
  Widget _sectionCard({
    required String title,
    required String subtitle,
    Widget? trailing,
    required Widget child,
  }) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: 10,
            runSpacing: 8,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: AppColors.deepBlue),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: const TextStyle(fontSize: 11, color: AppColors.charcoalSecondary),
                  ),
                ],
              ),
              if (trailing != null) trailing,
            ],
          ),
          const Divider(height: 24, color: AppColors.border),
          child,
        ],
      ),
    );
  }

  Widget _segmentedToggle({
    required List<String> options,
    required int selectedIndex,
    required ValueChanged<int> onChanged,
  }) {
    return Container(
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        color: AppColors.softGray,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: List.generate(options.length, (i) {
          final isSelected = selectedIndex == i;
          return GestureDetector(
            onTap: () => onChanged(i),
            child: MouseRegion(
              cursor: SystemMouseCursors.click,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 140),
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: isSelected ? AppColors.deepBlue : Colors.transparent,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  options[i],
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: isSelected ? AppColors.white : AppColors.charcoalSecondary,
                  ),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }

  String _formatCompactCurrency(double amount) {
    if (amount >= 1000000) {
      return '${(amount / 1000000).toStringAsFixed(1)}M';
    }
    if (amount >= 10000) {
      return '${(amount / 1000).toStringAsFixed(1)}k';
    }
    return amount.toStringAsFixed(0);
  }
}
