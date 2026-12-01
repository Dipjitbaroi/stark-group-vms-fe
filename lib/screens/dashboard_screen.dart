import 'package:flutter/material.dart';
import '../models/dashboard_summary.dart';
import '../models/vehicle.dart';
import '../state/vms_state.dart';
import '../theme/app_colors.dart';
import '../widgets/document_expiry_badge.dart';
import '../widgets/status_badge.dart';
import '../widgets/vehicle_details_modal.dart';

/// Dashboard and Summary Screen for Stark Group VMS (Feature #10).
/// Displays:
/// - Total vehicles, Active, Under Maintenance, Inactive
/// - Driver management stats
/// - Document Expiry Tracking & Alerts (Expired, Expiring Soon, Valid)
/// - Maintenance Statistics (Completed, In Progress, Total Expenditure)
/// - Urgent Expirations & Recent Maintenance logs
class DashboardScreen extends StatelessWidget {
  final VoidCallback onNavigateToVehicles;
  final VoidCallback onNavigateToDrivers;
  final VoidCallback onNavigateToMaintenance;

  const DashboardScreen({
    super.key,
    required this.onNavigateToVehicles,
    required this.onNavigateToDrivers,
    required this.onNavigateToMaintenance,
  });

  @override
  Widget build(BuildContext context) {
    final state = VmsScope.of(context);
    final summary = state.dashboardSummary;
    final screenWidth = MediaQuery.of(context).size.width;
    final isCompact = screenWidth < 900;

    return RefreshIndicator(
      onRefresh: () => state.fetchDashboardSummary(),
      child: SingleChildScrollView(
        padding: EdgeInsets.symmetric(horizontal: isCompact ? 16 : 28, vertical: 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Top Fleet Asset KPIs
            _buildFleetKpis(context, state, summary, isCompact),
            const SizedBox(height: 20),

            // Document Expiry & Maintenance KPI Cards
            _buildComplianceAndMaintenanceRow(summary, isCompact),
            const SizedBox(height: 24),

            // Urgent Documents & Recent Activity Tables
            if (isCompact) ...[
              _buildUrgentDocumentsCard(context, state, summary),
              const SizedBox(height: 20),
              _buildRecentMaintenanceCard(context, summary),
            ] else ...[
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(flex: 5, child: _buildUrgentDocumentsCard(context, state, summary)),
                  const SizedBox(width: 20),
                  Expanded(flex: 5, child: _buildRecentMaintenanceCard(context, summary)),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildFleetKpis(BuildContext context, VmsState state, DashboardSummary s, bool isCompact) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'FLEET OVERVIEW & METRICS',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.charcoalSecondary, letterSpacing: 0.8),
            ),
            IconButton(
              icon: const Icon(Icons.refresh_rounded, size: 20, color: AppColors.corporateBlue),
              tooltip: 'Refresh metrics',
              onPressed: () => state.loadAllFleetData(),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 16,
          runSpacing: 16,
          children: [
            _metricCard(
              title: 'TOTAL FLEET',
              value: s.totalVehicles.toString(),
              subtitle: 'Registered transport units',
              icon: Icons.local_shipping_rounded,
              accentColor: AppColors.deepBlue,
              onTap: onNavigateToVehicles,
              isCompact: isCompact,
            ),
            _metricCard(
              title: 'ACTIVE VEHICLES',
              value: s.activeVehicles.toString(),
              subtitle: 'Fully operational on road',
              icon: Icons.check_circle_rounded,
              accentColor: AppColors.green,
              dotColor: AppColors.green,
              onTap: onNavigateToVehicles,
              isCompact: isCompact,
            ),
            _metricCard(
              title: 'IN MAINTENANCE',
              value: s.maintenanceVehicles.toString(),
              subtitle: 'Under servicing or repair',
              icon: Icons.build_rounded,
              accentColor: AppColors.purple,
              dotColor: AppColors.purple,
              onTap: onNavigateToMaintenance,
              isCompact: isCompact,
            ),
            _metricCard(
              title: 'INACTIVE FLEET',
              value: s.inactiveVehicles.toString(),
              subtitle: 'Depot standby / decommissioned',
              icon: Icons.pause_circle_outline_rounded,
              accentColor: AppColors.neutralStatusText,
              onTap: onNavigateToVehicles,
              isCompact: isCompact,
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildComplianceAndMaintenanceRow(DashboardSummary s, bool isCompact) {
    return Wrap(
      spacing: 16,
      runSpacing: 16,
      children: [
        // Document Expiry Health Card
        _summaryBannerCard(
          title: 'Document Expiry Compliance',
          badgeText: '${s.totalDocuments} Total Documents',
          badgeColor: AppColors.deepBlue,
          content: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _statPill('EXPIRED', s.expiredDocumentsCount.toString(), AppColors.red, AppColors.redBackground),
              _statPill('EXPIRING SOON', s.expiringSoonDocumentsCount.toString(), AppColors.amber, AppColors.amberBackground),
              _statPill('VALID / COMPLIANT', s.validDocumentsCount.toString(), AppColors.green, AppColors.greenBackground),
            ],
          ),
          isCompact: isCompact,
        ),

        // Maintenance Statistics Card
        _summaryBannerCard(
          title: 'Maintenance & Service Expenditure',
          badgeText: '${s.totalMaintenanceJobs} Service Logs',
          badgeColor: AppColors.purple,
          content: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _statPill('COMPLETED', s.completedMaintenanceCount.toString(), AppColors.green, AppColors.greenBackground),
              _statPill('IN PROGRESS', s.inProgressMaintenanceCount.toString(), AppColors.purple, AppColors.purpleBackground),
              _statPill('TOTAL SPEND', '\$${s.totalMaintenanceCost.toStringAsFixed(0)}', AppColors.deepBlue, AppColors.corporateBlueTint),
            ],
          ),
          isCompact: isCompact,
        ),
      ],
    );
  }

  Widget _summaryBannerCard({
    required String title,
    required String badgeText,
    required Color badgeColor,
    required Widget content,
    required bool isCompact,
  }) {
    return Container(
      width: isCompact ? double.infinity : 480,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border, width: 1),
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
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.charcoal),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(color: badgeColor.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(12)),
                child: Text(badgeText, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: badgeColor)),
              ),
            ],
          ),
          const Divider(height: 24),
          content,
        ],
      ),
    );
  }

  Widget _statPill(String label, String value, Color textColor, Color bgColor) {
    return Expanded(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 4),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Column(
          children: [
            Text(value, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: textColor)),
            const SizedBox(height: 2),
            Text(label, textAlign: TextAlign.center, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: textColor)),
          ],
        ),
      ),
    );
  }

  Widget _metricCard({
    required String title,
    required String value,
    required String subtitle,
    required IconData icon,
    required Color accentColor,
    Color? dotColor,
    required VoidCallback onTap,
    required bool isCompact,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        width: isCompact ? double.infinity : 220,
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppColors.border, width: 1),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(title, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.charcoalSecondary, letterSpacing: 0.5)),
                if (dotColor != null)
                  Container(width: 8, height: 8, decoration: BoxDecoration(color: dotColor, shape: BoxShape.circle))
                else
                  Icon(icon, size: 18, color: accentColor),
              ],
            ),
            const SizedBox(height: 10),
            Text(value, style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: accentColor)),
            const SizedBox(height: 4),
            Text(subtitle, style: const TextStyle(fontSize: 11, color: AppColors.charcoalMuted)),
          ],
        ),
      ),
    );
  }

  Widget _buildUrgentDocumentsCard(BuildContext context, VmsState state, DashboardSummary s) {
    final urgents = s.urgentDocuments;

    return Container(
      padding: const EdgeInsets.all(18),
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
              const Expanded(
                child: Text(
                  'URGENT DOCUMENT EXPIRATIONS',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.charcoalSecondary),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              TextButton(onPressed: onNavigateToVehicles, child: const Text('View All Vehicles', style: TextStyle(fontSize: 12))),
            ],
          ),
          const SizedBox(height: 10),
          if (urgents.isEmpty)
            Container(
              padding: const EdgeInsets.all(24),
              alignment: Alignment.center,
              child: const Column(
                children: [
                  Icon(Icons.check_circle_outline_rounded, size: 36, color: AppColors.green),
                  SizedBox(height: 8),
                  Text('All fleet documents are fully compliant & up to date!', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.green)),
                ],
              ),
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: urgents.length,
              separatorBuilder: (_, __) => const Divider(height: 14),
              itemBuilder: (context, idx) {
                final d = urgents[idx];
                return Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: d.isExpired ? AppColors.redBackground : AppColors.amberBackground,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Icon(
                        d.isExpired ? Icons.error_outline_rounded : Icons.schedule_rounded,
                        size: 18,
                        color: d.isExpired ? AppColors.red : AppColors.amber,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${d.vehicleNumber ?? 'Vehicle'}: ${d.documentType}',
                            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.charcoal),
                          ),
                          Text(
                            'Expiry: ${d.expiryDate != null ? d.expiryDate!.toIso8601String().substring(0, 10) : 'N/A'}',
                            style: const TextStyle(fontSize: 11, color: AppColors.charcoalSecondary),
                          ),
                        ],
                      ),
                    ),
                    DocumentExpiryBadge(status: d.expiryStatus, daysUntilExpiry: d.daysUntilExpiry),
                  ],
                );
              },
            ),
        ],
      ),
    );
  }

  Widget _buildRecentMaintenanceCard(BuildContext context, DashboardSummary s) {
    final recents = s.recentMaintenance;

    return Container(
      padding: const EdgeInsets.all(18),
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
              const Expanded(
                child: Text(
                  'RECENT SERVICE & REPAIRS',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.charcoalSecondary),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              TextButton(onPressed: onNavigateToMaintenance, child: const Text('View All Logs', style: TextStyle(fontSize: 12))),
            ],
          ),
          const SizedBox(height: 10),
          if (recents.isEmpty)
            Container(
              padding: const EdgeInsets.all(24),
              alignment: Alignment.center,
              child: const Text('No recent maintenance recorded.', style: TextStyle(fontSize: 13, color: AppColors.charcoalMuted)),
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: recents.length,
              separatorBuilder: (_, __) => const Divider(height: 14),
              itemBuilder: (context, idx) {
                final m = recents[idx];
                return Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: AppColors.purpleBackground,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: const Icon(Icons.build_rounded, size: 18, color: AppColors.purple),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${m.vehicleNumber ?? 'Vehicle'}: ${m.maintenanceType}',
                            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.charcoal),
                          ),
                          Text(
                            '${m.workshopVendor} • \$${m.cost.toStringAsFixed(2)}',
                            style: const TextStyle(fontSize: 11, color: AppColors.charcoalSecondary),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: m.isCompleted ? AppColors.greenBackground : AppColors.amberBackground,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        m.status,
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: m.isCompleted ? AppColors.green : AppColors.amber,
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
        ],
      ),
    );
  }
}
