import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

/// Descriptor for a single KPI metric card inside [FleetKpiBar].
class KpiMetricItem {
  final String label;
  final String value;
  final IconData icon;
  final Color color;
  final bool hasDot;
  final Color? backgroundColor;
  final Color? borderColor;

  const KpiMetricItem({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
    this.hasDot = false,
    this.backgroundColor,
    this.borderColor,
  });
}

/// Shared horizontal wrapping KPI bar used across Vehicles, Drivers, Documents, and Maintenance pages.
class FleetKpiBar extends StatelessWidget {
  final List<KpiMetricItem> items;

  const FleetKpiBar({super.key, required this.items});

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 14,
      runSpacing: 12,
      children: items.map((item) => _KpiCard(item: item)).toList(),
    );
  }
}

class _KpiCard extends StatelessWidget {
  final KpiMetricItem item;

  const _KpiCard({required this.item});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 205,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: item.backgroundColor ?? AppColors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: item.borderColor ?? AppColors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: item.color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Icon(item.icon, color: item.color, size: 20),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  item.label,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: AppColors.charcoalSecondary,
                  ),
                ),
                const SizedBox(height: 2),
                Row(
                  children: [
                    if (item.hasDot) ...[
                      Container(
                        width: 6,
                        height: 6,
                        decoration: BoxDecoration(color: item.color, shape: BoxShape.circle),
                      ),
                      const SizedBox(width: 6),
                    ],
                    Flexible(
                      child: Text(
                        item.value,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: item.color,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Shared server-side pagination footer matching all tabular management screens.
class ServerPaginationBar extends StatelessWidget {
  final String entityLabel;
  final int currentPage;
  final int totalPages;
  final int pageSize;
  final int totalElements;
  final ValueChanged<int> onPageChanged;

  const ServerPaginationBar({
    super.key,
    required this.entityLabel,
    required this.currentPage,
    required this.totalPages,
    required this.pageSize,
    required this.totalElements,
    required this.onPageChanged,
  });

  @override
  Widget build(BuildContext context) {
    final startCount = totalElements == 0 ? 0 : ((currentPage - 1) * pageSize) + 1;
    final endCount = (currentPage * pageSize > totalElements) ? totalElements : (currentPage * pageSize);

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
            'Showing $startCount–$endCount of $totalElements $entityLabel',
            style: const TextStyle(fontSize: 12, color: AppColors.charcoalSecondary),
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              OutlinedButton.icon(
                onPressed: currentPage > 1 ? () => onPageChanged(currentPage - 1) : null,
                icon: const Icon(Icons.chevron_left_rounded, size: 16),
                label: const Text('Previous'),
                style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8)),
              ),
              const SizedBox(width: 10),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: AppColors.corporateBlueTint,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  'Page $currentPage of $totalPages',
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.deepBlue),
                ),
              ),
              const SizedBox(width: 10),
              OutlinedButton.icon(
                onPressed: currentPage < totalPages ? () => onPageChanged(currentPage + 1) : null,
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
}

/// Shared sortable header cell for server-sorted management tables.
class SortableColumnHeader extends StatelessWidget {
  final String label;
  final bool isSelected;
  final bool ascending;
  final VoidCallback onTap;

  const SortableColumnHeader({
    super.key,
    required this.label,
    required this.isSelected,
    required this.ascending,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: isSelected ? AppColors.deepBlue : AppColors.charcoalSecondary,
            ),
          ),
          const SizedBox(width: 4),
          Icon(
            isSelected
                ? (ascending ? Icons.arrow_upward_rounded : Icons.arrow_downward_rounded)
                : Icons.unfold_more_rounded,
            size: 14,
            color: isSelected ? AppColors.deepBlue : AppColors.charcoalMuted,
          ),
        ],
      ),
    );
  }
}
