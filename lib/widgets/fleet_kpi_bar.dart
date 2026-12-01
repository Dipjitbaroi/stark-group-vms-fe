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

/// Shared responsive KPI bar:
/// - Mobile (`< 640px`): clean 2-column grid (last odd card spans full width if odd count)
/// - Tablet/Desktop (`>= 640px`): proportional multi-column grid filling available width
class FleetKpiBar extends StatelessWidget {
  final List<KpiMetricItem> items;

  const FleetKpiBar({super.key, required this.items});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final maxW = constraints.maxWidth;
        final isMobile = maxW < 640;
        final double spacing = isMobile ? 10 : 14;

        if (isMobile) {
          final int cols = maxW < 260 ? 1 : 2;
          final double baseW = cols == 1 ? maxW : (maxW - spacing) / 2;

          return Wrap(
            spacing: spacing,
            runSpacing: spacing,
            children: [
              for (int i = 0; i < items.length; i++)
                SizedBox(
                  width: (cols == 2 && items.length.isOdd && i == items.length - 1)
                      ? maxW
                      : baseW,
                  child: _KpiCard(item: items[i], compact: true),
                ),
            ],
          );
        }

        final int cols = maxW >= 1060
            ? items.length.clamp(2, 5)
            : (maxW >= 760 ? 3 : 2);
        final double cardW = (maxW - (cols - 1) * spacing) / cols;

        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: items
              .map(
                (item) => SizedBox(
                  width: cardW,
                  child: _KpiCard(item: item, compact: false),
                ),
              )
              .toList(),
        );
      },
    );
  }
}

class _KpiCard extends StatelessWidget {
  final KpiMetricItem item;
  final bool compact;

  const _KpiCard({required this.item, required this.compact});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 10 : 14,
        vertical: compact ? 10 : 12,
      ),
      decoration: BoxDecoration(
        color: item.backgroundColor ?? AppColors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: item.borderColor ?? AppColors.border),
      ),
      child: Row(
        children: [
          Container(
            padding: EdgeInsets.all(compact ? 7 : 8),
            decoration: BoxDecoration(
              color: item.color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Icon(item.icon, color: item.color, size: compact ? 17 : 20),
          ),
          SizedBox(width: compact ? 8 : 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  item.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: compact ? 10 : 11,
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
                      const SizedBox(width: 5),
                    ],
                    Flexible(
                      child: Text(
                        item.value,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: compact ? 16 : 18,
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

/// Configuration descriptor for a dropdown filter inside [FleetFilterBar].
class FilterDropdownConfig {
  final String label;
  final String value;
  final List<DropdownMenuItem<String>> items;
  final ValueChanged<String?> onChanged;

  const FilterDropdownConfig({
    required this.label,
    required this.value,
    required this.items,
    required this.onChanged,
  });
}

/// Shared responsive Search + Filter toolbar across Vehicles, Drivers, Documents, and Maintenance:
/// - Mobile (`< 640px`): full-width search bar stacked cleanly above evenly sized 1- or 2-column dropdowns
/// - Tablet/Desktop (`>= 640px`): clean inline horizontal row/wrap
class FleetFilterBar extends StatelessWidget {
  final TextEditingController searchController;
  final String searchHint;
  final ValueChanged<String> onSearchChanged;
  final VoidCallback onClearSearch;
  final List<FilterDropdownConfig> filters;

  const FleetFilterBar({
    super.key,
    required this.searchController,
    required this.searchHint,
    required this.onSearchChanged,
    required this.onClearSearch,
    required this.filters,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final maxW = constraints.maxWidth;
        final isMobile = maxW < 640;

        final searchField = TextField(
          controller: searchController,
          onChanged: onSearchChanged,
          style: const TextStyle(fontSize: 13),
          decoration: InputDecoration(
            hintText: searchHint,
            hintStyle: const TextStyle(fontSize: 13, color: AppColors.charcoalMuted),
            prefixIcon: const Icon(Icons.search_rounded, size: 18, color: AppColors.charcoalMuted),
            suffixIcon: searchController.text.isNotEmpty
                ? IconButton(
                    icon: const Icon(Icons.clear_rounded, size: 16),
                    onPressed: onClearSearch,
                  )
                : null,
            isDense: true,
            filled: true,
            fillColor: AppColors.white,
            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(color: AppColors.border),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(color: AppColors.border),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(color: AppColors.deepBlue, width: 1.5),
            ),
          ),
        );

        Widget buildDropdown(FilterDropdownConfig f) {
          return DropdownButtonFormField<String>(
            isExpanded: true,
            value: f.value,
            style: const TextStyle(fontSize: 13, color: AppColors.charcoal, fontWeight: FontWeight.w500),
            decoration: InputDecoration(
              labelText: f.label,
              labelStyle: const TextStyle(fontSize: 12, color: AppColors.charcoalSecondary),
              isDense: true,
              filled: true,
              fillColor: AppColors.white,
              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: const BorderSide(color: AppColors.border),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: const BorderSide(color: AppColors.border),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: const BorderSide(color: AppColors.deepBlue, width: 1.5),
              ),
            ),
            items: f.items,
            onChanged: f.onChanged,
          );
        }

        return Container(
          padding: EdgeInsets.all(isMobile ? 12 : 14),
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppColors.border),
          ),
          child: isMobile
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    searchField,
                    if (filters.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      LayoutBuilder(
                        builder: (ctx, inner) {
                          final w = inner.maxWidth;
                          final bool twoCols = filters.length >= 2 && w >= 300;
                          final double itemW = twoCols ? (w - 10) / 2 : w;
                          return Wrap(
                            spacing: 10,
                            runSpacing: 10,
                            children: filters
                                .map((f) => SizedBox(width: itemW, child: buildDropdown(f)))
                                .toList(),
                          );
                        },
                      ),
                    ],
                  ],
                )
              : Row(
                  children: [
                    Expanded(flex: 3, child: searchField),
                    for (final f in filters) ...[
                      const SizedBox(width: 12),
                      SizedBox(width: 195, child: buildDropdown(f)),
                    ],
                  ],
                ),
        );
      },
    );
  }
}

/// Shared responsive server-side pagination footer matching all tabular management screens.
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
    final isMobile = MediaQuery.of(context).size.width < 600;

    return Container(
      padding: EdgeInsets.symmetric(horizontal: isMobile ? 12 : 18, vertical: isMobile ? 9 : 12),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(
            child: Text(
              isMobile
                  ? '$startCount–$endCount of $totalElements'
                  : 'Showing $startCount–$endCount of $totalElements $entityLabel',
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 12, color: AppColors.charcoalSecondary),
            ),
          ),
          const SizedBox(width: 8),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              OutlinedButton.icon(
                onPressed: currentPage > 1 ? () => onPageChanged(currentPage - 1) : null,
                icon: const Icon(Icons.chevron_left_rounded, size: 16),
                label: Text(isMobile ? 'Prev' : 'Previous', style: const TextStyle(fontSize: 12)),
                style: OutlinedButton.styleFrom(
                  padding: EdgeInsets.symmetric(horizontal: isMobile ? 8 : 12, vertical: 7),
                  minimumSize: Size.zero,
                ),
              ),
              SizedBox(width: isMobile ? 6 : 10),
              Container(
                padding: EdgeInsets.symmetric(horizontal: isMobile ? 8 : 12, vertical: 6),
                decoration: BoxDecoration(
                  color: AppColors.corporateBlueTint,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  isMobile ? '$currentPage/$totalPages' : 'Page $currentPage of $totalPages',
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.deepBlue),
                ),
              ),
              SizedBox(width: isMobile ? 6 : 10),
              OutlinedButton.icon(
                onPressed: currentPage < totalPages ? () => onPageChanged(currentPage + 1) : null,
                icon: const Icon(Icons.chevron_right_rounded, size: 16),
                label: const Text('Next', style: TextStyle(fontSize: 12)),
                style: OutlinedButton.styleFrom(
                  padding: EdgeInsets.symmetric(horizontal: isMobile ? 8 : 12, vertical: 7),
                  minimumSize: Size.zero,
                ),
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
