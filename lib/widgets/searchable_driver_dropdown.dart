import 'package:flutter/material.dart';
import '../models/driver.dart';
import '../state/vms_state.dart';
import '../theme/app_colors.dart';
import 'searchable_entity_picker.dart';

/// Reusable searchable available-driver selector backed by `GET /api/drivers/available?search=...`.
class SearchableDriverDropdown extends StatelessWidget {
  final String? selectedDriverId;
  final String? fallbackDriverLabel;
  final ValueChanged<String?> onChanged;
  final String labelText;
  final String hintText;
  final bool allowClear;
  final String clearLabel;
  final String? errorText;

  const SearchableDriverDropdown({
    super.key,
    required this.selectedDriverId,
    required this.onChanged,
    this.fallbackDriverLabel,
    this.labelText = 'Assigned Driver',
    this.hintText = 'Search available drivers...',
    this.allowClear = true,
    this.clearLabel = 'Unassigned (None)',
    this.errorText,
  });

  @override
  Widget build(BuildContext context) {
    final state = VmsScope.of(context);
    final available = state.availableDrivers;

    Driver? fallbackDriver;
    if (selectedDriverId != null &&
        selectedDriverId!.isNotEmpty &&
        !available.any((d) => d.id == selectedDriverId)) {
      final fromAll = state.drivers.where((d) => d.id == selectedDriverId).firstOrNull;
      fallbackDriver = fromAll ??
          (fallbackDriverLabel != null && fallbackDriverLabel!.trim().isNotEmpty
              ? Driver(
                  id: selectedDriverId!,
                  name: fallbackDriverLabel!.trim(),
                  licenseNumber: 'Current',
                  phone: '',
                  status: 'ACTIVE',
                  createdAt: DateTime.now(),
                )
              : null);
    }

    return SearchableEntitySelector<Driver>(
      selectedId: selectedDriverId,
      onChanged: onChanged,
      labelText: labelText,
      hintText: hintText,
      errorText: errorText,
      icon: Icons.badge_outlined,
      dialogTitle: 'Select Driver',
      dialogSubtitle: 'Search available drivers by name, license #, or phone',
      searchHint: 'Search by driver name, license #, phone...',
      countLabel: 'AVAILABLE DRIVERS',
      emptyMessage: 'No available drivers match your search query.',
      initialItems: available,
      fallbackSelectedItem: fallbackDriver,
      fallbackSelectedTitle: fallbackDriverLabel,
      onBeforeOpen: () => state.fetchAvailableDrivers(),
      onSearch: (query) => state.searchAvailableDrivers(query),
      itemId: (d) => d.id,
      itemTitle: (d) => d.name,
      itemSubtitle: (d) =>
          d.phone.isNotEmpty ? 'License ${d.licenseNumber} · ${d.phone}' : 'License ${d.licenseNumber}',
      itemBadge: (d) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
        decoration: BoxDecoration(
          color: AppColors.greenBackground,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: AppColors.greenBorder),
        ),
        child: Text(
          d.id == selectedDriverId ? 'SELECTED' : 'AVAILABLE',
          style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: AppColors.green),
        ),
      ),
      allowClear: allowClear,
      clearLabel: clearLabel,
      clearSubtitle: 'Remove driver assignment from this vehicle',
    );
  }
}
