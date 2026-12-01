import 'package:flutter/material.dart';
import '../models/vehicle.dart';
import '../state/vms_state.dart';
import '../theme/app_colors.dart';
import 'status_badge.dart';

/// Reusable searchable vehicle selector that dynamically loads fleet vehicles
/// from the VMS API and provides real-time search by vehicle #, brand, model, and company.
class SearchableVehicleDropdown extends StatefulWidget {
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
  State<SearchableVehicleDropdown> createState() => _SearchableVehicleDropdownState();
}

class _SearchableVehicleDropdownState extends State<SearchableVehicleDropdown> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final state = VmsScope.of(context);
      if (state.allVehicles.isEmpty && !state.isLoadingVehicles) {
        state.fetchVehicles();
      }
    });
  }

  void _openSelectionDialog(BuildContext context, VmsState state) async {
    // Ensure fresh vehicles if empty
    if (state.allVehicles.isEmpty) {
      await state.fetchVehicles();
    }

    if (!context.mounted) return;

    final selectedId = await showDialog<String>(
      context: context,
      builder: (ctx) => _VehiclePickerDialog(
        vehicles: state.allVehicles,
        currentlySelectedId: widget.selectedVehicleId,
        allowAll: widget.allowAll,
        allLabel: widget.allLabel,
        allowClear: widget.allowClear,
        clearLabel: widget.clearLabel,
        title: widget.labelText.replaceAll('*', '').trim(),
      ),
    );

    if (selectedId != null) {
      widget.onChanged(selectedId == '__NONE__' ? null : selectedId);
    }
  }

  Vehicle? _findSelectedVehicle(List<Vehicle> vehicles) {
    if (widget.selectedVehicleId == null || widget.selectedVehicleId == 'ALL' || widget.selectedVehicleId == '__NONE__') {
      return null;
    }
    return vehicles.cast<Vehicle?>().firstWhere(
          (v) => v?.id == widget.selectedVehicleId,
          orElse: () => null,
        );
  }

  @override
  Widget build(BuildContext context) {
    final state = VmsScope.of(context);
    final vehicles = state.allVehicles;
    final selectedVehicle = _findSelectedVehicle(vehicles);
    final isAll = widget.allowAll && widget.selectedVehicleId == 'ALL';
    final isNone = widget.selectedVehicleId == null || widget.selectedVehicleId == '__NONE__';

    String displayText;
    Widget? leadingIcon;
    Widget? statusBadge;

    if (isAll) {
      displayText = widget.allLabel;
      leadingIcon = const Icon(Icons.directions_car_filled_rounded, size: 18, color: AppColors.corporateBlue);
    } else if (selectedVehicle != null) {
      displayText = '${selectedVehicle.vehicleNumber} — ${selectedVehicle.brand} ${selectedVehicle.model}';
      leadingIcon = const Icon(Icons.directions_car_rounded, size: 18, color: AppColors.corporateBlue);
      statusBadge = StatusBadge(status: selectedVehicle.status);
    } else if (isNone && widget.allowClear) {
      displayText = widget.clearLabel;
      leadingIcon = const Icon(Icons.remove_circle_outline_rounded, size: 18, color: AppColors.charcoalMuted);
    } else {
      displayText = widget.hintText;
      leadingIcon = const Icon(Icons.search_rounded, size: 18, color: AppColors.charcoalMuted);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (widget.labelText.isNotEmpty) ...[
          Text(
            widget.labelText,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppColors.charcoalSecondary,
            ),
          ),
          const SizedBox(height: 6),
        ],
        InkWell(
          onTap: () => _openSelectionDialog(context, state),
          borderRadius: BorderRadius.circular(6),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
            decoration: BoxDecoration(
              color: AppColors.white,
              borderRadius: BorderRadius.circular(6),
              border: Border.all(
                color: widget.errorText != null ? AppColors.redBorder : AppColors.border,
                width: 1,
              ),
            ),
            child: Row(
              children: [
                if (leadingIcon != null) ...[
                  leadingIcon,
                  const SizedBox(width: 8),
                ],
                Expanded(
                  child: Text(
                    displayText,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: selectedVehicle != null || isAll ? FontWeight.w600 : FontWeight.w400,
                      color: selectedVehicle != null || isAll ? AppColors.charcoal : AppColors.charcoalMuted,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (statusBadge != null) ...[
                  const SizedBox(width: 8),
                  statusBadge,
                ],
                const SizedBox(width: 8),
                const Icon(Icons.arrow_drop_down_rounded, size: 20, color: AppColors.charcoalSecondary),
              ],
            ),
          ),
        ),
        if (widget.errorText != null) ...[
          const SizedBox(height: 4),
          Text(
            widget.errorText!,
            style: const TextStyle(fontSize: 11, color: AppColors.red),
          ),
        ],
      ],
    );
  }
}

/// Dialog containing dynamic API vehicle list with live search bar
class _VehiclePickerDialog extends StatefulWidget {
  final List<Vehicle> vehicles;
  final String? currentlySelectedId;
  final bool allowAll;
  final String allLabel;
  final bool allowClear;
  final String clearLabel;
  final String title;

  const _VehiclePickerDialog({
    required this.vehicles,
    required this.currentlySelectedId,
    required this.allowAll,
    required this.allLabel,
    required this.allowClear,
    required this.clearLabel,
    required this.title,
  });

  @override
  State<_VehiclePickerDialog> createState() => _VehiclePickerDialogState();
}

class _VehiclePickerDialogState extends State<_VehiclePickerDialog> {
  final TextEditingController _searchCtrl = TextEditingController();
  String _searchQuery = '';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  List<Vehicle> _filterVehicles() {
    if (_searchQuery.trim().isEmpty) return widget.vehicles;
    final q = _searchQuery.trim().toLowerCase();
    return widget.vehicles.where((v) {
      final vNum = v.vehicleNumber.toLowerCase();
      final brand = v.brand.toLowerCase();
      final model = v.model.toLowerCase();
      final comp = v.company.toLowerCase();
      final type = v.type.toLowerCase();
      return vNum.contains(q) || brand.contains(q) || model.contains(q) || comp.contains(q) || type.contains(q);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _filterVehicles();

    return AlertDialog(
      titlePadding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
      contentPadding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      title: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              const Icon(Icons.directions_car_rounded, color: AppColors.corporateBlue, size: 22),
              const SizedBox(width: 8),
              Text(
                widget.title.isNotEmpty ? widget.title : 'Select Fleet Vehicle',
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
              ),
            ],
          ),
          IconButton(
            icon: const Icon(Icons.close_rounded, size: 20),
            onPressed: () => Navigator.of(context).pop(),
            splashRadius: 18,
          ),
        ],
      ),
      content: SizedBox(
        width: 520,
        height: 480,
        child: Column(
          children: [
            // --- LIVE SEARCH BAR ---
            TextField(
              controller: _searchCtrl,
              autofocus: true,
              onChanged: (val) => setState(() => _searchQuery = val),
              decoration: InputDecoration(
                hintText: 'Search by vehicle #, brand, model, company...',
                prefixIcon: const Icon(Icons.search_rounded, size: 20, color: AppColors.corporateBlue),
                suffixIcon: _searchCtrl.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear_rounded, size: 18),
                        onPressed: () {
                          _searchCtrl.clear();
                          setState(() => _searchQuery = '');
                        },
                      )
                    : null,
                filled: true,
                fillColor: AppColors.softGray,
                contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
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
                  borderSide: const BorderSide(color: AppColors.corporateBlue, width: 1.5),
                ),
              ),
            ),
            const SizedBox(height: 12),

            // --- VEHICLE COUNT HEADER ---
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'MATCHED VEHICLES (${filtered.length})',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: AppColors.charcoalSecondary,
                    letterSpacing: 0.5,
                  ),
                ),
                Text(
                  '${widget.vehicles.length} total in fleet',
                  style: const TextStyle(fontSize: 11, color: AppColors.charcoalSecondary),
                ),
              ],
            ),
            const SizedBox(height: 8),

            // --- LIST OF VEHICLES ---
            Expanded(
              child: filtered.isEmpty && !widget.allowAll && !widget.allowClear
                  ? const Center(
                      child: Padding(
                        padding: EdgeInsets.all(32),
                        child: Text(
                          'No vehicles match your search query.',
                          style: TextStyle(color: AppColors.charcoalSecondary, fontSize: 13),
                        ),
                      ),
                    )
                  : ListView(
                      children: [
                        // Option: ALL VEHICLES
                        if (widget.allowAll && _searchQuery.isEmpty) ...[
                          _buildSpecialOption(
                            context: context,
                            title: widget.allLabel,
                            subtitle: 'Show data for all registered fleet vehicles',
                            icon: Icons.directions_car_filled_rounded,
                            isSelected: widget.currentlySelectedId == 'ALL',
                            onTap: () => Navigator.of(context).pop('ALL'),
                          ),
                          const Divider(height: 1),
                        ],

                        // Option: UNASSIGNED / NONE
                        if (widget.allowClear && _searchQuery.isEmpty) ...[
                          _buildSpecialOption(
                            context: context,
                            title: widget.clearLabel,
                            subtitle: 'Remove vehicle assignment / leave unassigned',
                            icon: Icons.remove_circle_outline_rounded,
                            isSelected: widget.currentlySelectedId == null || widget.currentlySelectedId == '__NONE__',
                            onTap: () => Navigator.of(context).pop('__NONE__'),
                          ),
                          const Divider(height: 1),
                        ],

                        // VEHICLES LIST
                        ...filtered.map((v) {
                          final isSelected = v.id == widget.currentlySelectedId;
                          return Container(
                            margin: const EdgeInsets.only(bottom: 6),
                            decoration: BoxDecoration(
                              color: isSelected ? AppColors.corporateBlueTint : AppColors.white,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: isSelected ? AppColors.corporateBlue : AppColors.border,
                                width: isSelected ? 1.5 : 1,
                              ),
                            ),
                            child: ListTile(
                              dense: true,
                              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                              leading: Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: isSelected ? AppColors.white : AppColors.softGray,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: const Icon(
                                  Icons.directions_car_rounded,
                                  size: 20,
                                  color: AppColors.corporateBlue,
                                ),
                              ),
                              title: Row(
                                children: [
                                  Text(
                                    v.vehicleNumber,
                                    style: TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 13,
                                      color: isSelected ? AppColors.deepBlue : AppColors.charcoal,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  StatusBadge(status: v.status),
                                ],
                              ),
                              subtitle: Padding(
                                padding: const EdgeInsets.only(top: 2),
                                child: Text(
                                  '${v.brand} ${v.model} • ${v.company} • ${v.type}',
                                  style: const TextStyle(fontSize: 11, color: AppColors.charcoalSecondary),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              trailing: isSelected
                                  ? const Icon(Icons.check_circle_rounded, color: AppColors.corporateBlue, size: 20)
                                  : const Icon(Icons.chevron_right_rounded, color: AppColors.charcoalMuted, size: 18),
                              onTap: () => Navigator.of(context).pop(v.id),
                            ),
                          );
                        }),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSpecialOption({
    required BuildContext context,
    required String title,
    required String subtitle,
    required IconData icon,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: isSelected ? AppColors.corporateBlueTint : AppColors.softGray,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: isSelected ? AppColors.corporateBlue : AppColors.border,
          width: isSelected ? 1.5 : 1,
        ),
      ),
      child: ListTile(
        dense: true,
        leading: Icon(icon, color: AppColors.corporateBlue, size: 20),
        title: Text(
          title,
          style: TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 13,
            color: isSelected ? AppColors.deepBlue : AppColors.charcoal,
          ),
        ),
        subtitle: Text(subtitle, style: const TextStyle(fontSize: 11, color: AppColors.charcoalSecondary)),
        trailing: isSelected
            ? const Icon(Icons.check_circle_rounded, color: AppColors.corporateBlue, size: 20)
            : null,
        onTap: onTap,
      ),
    );
  }
}
