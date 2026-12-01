import 'package:flutter/material.dart';
import '../models/vehicle.dart';
import '../state/vms_state.dart';
import 'searchable_entity_picker.dart';
import 'status_badge.dart';

/// Reusable searchable vehicle selector that dynamically queries `/api/vehicles?search=...`
/// and renders inside a minimal modal matching [UnifiedRecordModal].
class SearchableVehicleDropdown extends StatelessWidget {
  final String? selectedVehicleId;
  final ValueChanged<String?> onChanged;
  final String labelText;
  final String hintText;
  final bool allowAll;
  final String allLabel;
  final bool allowClear;
  final String clearLabel;
  final bool isRequired;
  final String? errorText;

  const SearchableVehicleDropdown({
    super.key,
    required this.selectedVehicleId,
    required this.onChanged,
    this.labelText = 'Select Target Vehicle *',
    this.hintText = 'Click to search & select vehicle...',
    this.allowAll = false,
    this.allLabel = 'All Vehicles',
    this.allowClear = false,
    this.clearLabel = 'Unassigned / None',
    this.isRequired = false,
    this.errorText,
  });

  @override
  Widget build(BuildContext context) {
    final state = VmsScope.of(context);
    final vehicles = state.allVehicles;

    return SearchableEntitySelector<Vehicle>(
      selectedId: selectedVehicleId,
      onChanged: onChanged,
      labelText: labelText,
      hintText: hintText,
      errorText: errorText,
      icon: Icons.directions_car_outlined,
      dialogTitle: labelText.isNotEmpty ? labelText.replaceAll('*', '').trim() : 'Select Vehicle',
      dialogSubtitle: 'Search fleet vehicles by number, brand, model, or company',
      searchHint: 'Search by vehicle #, brand, model, company...',
      countLabel: 'FLEET VEHICLES',
      emptyMessage: 'No vehicles match your search query.',
      initialItems: vehicles,
      onBeforeOpen: () async {
        if (state.allVehicles.isEmpty) {
          await state.fetchAllVehiclesRaw();
        }
      },
      onSearch: (query) => state.searchVehiclesForPicker(query),
      itemId: (v) => v.id,
      itemTitle: (v) => v.vehicleNumber,
      itemSubtitle: (v) => '${v.brand} ${v.model} · ${v.company}',
      itemBadge: (v) => StatusBadge(status: v.status),
      allowAll: allowAll,
      allLabel: allLabel,
      allSubtitle: 'Show data for all registered fleet vehicles',
      allowClear: allowClear,
      clearLabel: clearLabel,
      clearSubtitle: 'Leave vehicle unassigned',
    );
  }
}
