import 'package:flutter/material.dart';
import '../models/driver.dart';
import '../models/vehicle.dart';
import '../services/api_exception.dart';
import '../state/vms_state.dart';
import '../theme/app_colors.dart';
import '../widgets/labeled_dropdown.dart';
import '../widgets/labeled_form_field.dart';
import '../widgets/primary_button.dart';

/// Screen for Registering a New Vehicle or Editing an Existing Vehicle.
/// Supports Status (Active, Inactive, Maintenance) & Driver Assignment.
class RegisterEditVehicleScreen extends StatefulWidget {
  final Vehicle? vehicleToEdit;
  final VoidCallback onFinished;
  final VoidCallback onCancel;

  const RegisterEditVehicleScreen({
    super.key,
    this.vehicleToEdit,
    required this.onFinished,
    required this.onCancel,
  });

  bool get isEditing => vehicleToEdit != null;

  @override
  State<RegisterEditVehicleScreen> createState() =>
      _RegisterEditVehicleScreenState();
}

class _RegisterEditVehicleScreenState extends State<RegisterEditVehicleScreen> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _vehicleNumberController;
  late final TextEditingController _companyController;
  late final TextEditingController _brandController;
  late final TextEditingController _modelController;

  String? _selectedType;
  String? _selectedStatus;
  String? _selectedDriverId;
  bool _isSaving = false;
  String? _serverErrorMessage;

  @override
  void initState() {
    super.initState();
    final v = widget.vehicleToEdit;

    _vehicleNumberController = TextEditingController(text: v?.vehicleNumber ?? '');
    _companyController = TextEditingController(text: v?.company ?? 'Stark Logistics');
    _brandController = TextEditingController(text: v?.brand ?? '');
    _modelController = TextEditingController(text: v?.model ?? '');

    _selectedType = v?.type ?? Vehicle.standardTypes.first;
    _selectedStatus = v?.status ?? 'Active';
    _selectedDriverId = v?.driverId;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      final state = VmsScope.of(context);
      if (state.drivers.isEmpty) {
        state.fetchDrivers();
      }
    });
  }

  @override
  void dispose() {
    _vehicleNumberController.dispose();
    _companyController.dispose();
    _brandController.dispose();
    _modelController.dispose();
    super.dispose();
  }

  void _handleSubmit() async {
    setState(() {
      _serverErrorMessage = null;
    });

    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() => _isSaving = true);

    final vmsState = VmsScope.of(context);

    try {
      if (widget.isEditing) {
        final updated = widget.vehicleToEdit!.copyWith(
          vehicleNumber: _vehicleNumberController.text.trim().toUpperCase(),
          company: _companyController.text.trim(),
          type: _selectedType ?? Vehicle.standardTypes.first,
          brand: _brandController.text.trim(),
          model: _modelController.text.trim(),
          status: _selectedStatus ?? 'Active',
          driverId: _selectedDriverId,
        );
        await vmsState.updateVehicle(updated);

        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: AppColors.charcoal,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            content: Text(
              'Vehicle ${updated.vehicleNumber} updated successfully',
              style: const TextStyle(color: AppColors.white),
            ),
            duration: const Duration(seconds: 3),
          ),
        );
      } else {
        final newVehicle = Vehicle(
          id: '',
          vehicleNumber: _vehicleNumberController.text.trim().toUpperCase(),
          company: _companyController.text.trim(),
          type: _selectedType ?? Vehicle.standardTypes.first,
          brand: _brandController.text.trim(),
          model: _modelController.text.trim(),
          status: _selectedStatus ?? 'Active',
          driverId: _selectedDriverId,
          createdAt: DateTime.now(),
        );
        final created = await vmsState.addVehicle(newVehicle);

        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: AppColors.charcoal,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            content: Text(
              'Vehicle ${created.vehicleNumber} registered successfully',
              style: const TextStyle(color: AppColors.white),
            ),
            duration: const Duration(seconds: 3),
          ),
        );
      }

      if (mounted) {
        widget.onFinished();
      }
    } on ApiException catch (e) {
      if (mounted) {
        setState(() {
          _serverErrorMessage = e.message;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _serverErrorMessage = 'An unexpected error occurred while saving.';
        });
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final vmsState = VmsScope.of(context);
    final isCompact = MediaQuery.of(context).size.width < 900;

    return SingleChildScrollView(
      padding: EdgeInsets.symmetric(
        horizontal: isCompact ? 16 : 32,
        vertical: 24,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 820),
          child: Container(
            decoration: BoxDecoration(
              color: AppColors.white,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.border, width: 1),
            ),
            padding: EdgeInsets.all(isCompact ? 20 : 32),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    widget.isEditing
                        ? 'Edit Vehicle Specifications'
                        : 'Register New Fleet Asset',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: AppColors.deepBlue,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    widget.isEditing
                        ? 'Modify transport asset specifications, status, and driver assignment.'
                        : 'Add a new transport asset to the corporate fleet registry.',
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.charcoalSecondary,
                    ),
                  ),
                  const Divider(height: 32, color: AppColors.border),

                  if (_serverErrorMessage != null) ...[
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.redBackground,
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: AppColors.redBorder),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.error_outline_rounded, color: AppColors.red, size: 20),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              _serverErrorMessage!,
                              style: const TextStyle(color: AppColors.red, fontSize: 13, fontWeight: FontWeight.w500),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                  ],

                  // Field 1: Vehicle Number
                  LabeledFormField(
                    label: 'Vehicle Registration Number',
                    controller: _vehicleNumberController,
                    hintText: 'e.g., STK-8421, TX-904-B',
                    isRequired: true,
                    textCapitalization: TextCapitalization.characters,
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Vehicle number is required';
                      }
                      if (value.trim().length > 50) {
                        return 'Vehicle number must not exceed 50 characters';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 20),

                  // Fields 2 & 3: Company & Type
                  if (isCompact) ...[
                    LabeledDropdown<String>(
                      label: 'Operating Subsidiary Company',
                      value: _companyController.text,
                      items: Vehicle.standardCompanies
                          .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                          .toList(),
                      isRequired: true,
                      onChanged: (val) {
                        if (val != null) _companyController.text = val;
                      },
                    ),
                    const SizedBox(height: 20),
                    LabeledDropdown<String>(
                      label: 'Vehicle Classification / Type',
                      value: _selectedType,
                      items: Vehicle.standardTypes
                          .map((t) => DropdownMenuItem(value: t, child: Text(t)))
                          .toList(),
                      isRequired: true,
                      onChanged: (val) => setState(() => _selectedType = val),
                    ),
                  ] else ...[
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: LabeledDropdown<String>(
                            label: 'Operating Subsidiary Company',
                            value: _companyController.text,
                            items: Vehicle.standardCompanies
                                .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                                .toList(),
                            isRequired: true,
                            onChanged: (val) {
                              if (val != null) _companyController.text = val;
                            },
                          ),
                        ),
                        const SizedBox(width: 20),
                        Expanded(
                          child: LabeledDropdown<String>(
                            label: 'Vehicle Classification / Type',
                            value: _selectedType,
                            items: Vehicle.standardTypes
                                .map((t) => DropdownMenuItem(value: t, child: Text(t)))
                                .toList(),
                            isRequired: true,
                            onChanged: (val) => setState(() => _selectedType = val),
                          ),
                        ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 20),

                  // Fields 4 & 5: Brand & Model
                  if (isCompact) ...[
                    LabeledFormField(
                      label: 'Manufacturer / Brand',
                      controller: _brandController,
                      hintText: 'e.g., Volvo, Scania, Mercedes-Benz',
                      isRequired: true,
                      validator: (v) => (v == null || v.trim().isEmpty) ? 'Brand is required' : null,
                    ),
                    const SizedBox(height: 20),
                    LabeledFormField(
                      label: 'Vehicle Model',
                      controller: _modelController,
                      hintText: 'e.g., FH16 750, Sprinter 314',
                      isRequired: true,
                      validator: (v) => (v == null || v.trim().isEmpty) ? 'Model is required' : null,
                    ),
                  ] else ...[
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: LabeledFormField(
                            label: 'Manufacturer / Brand',
                            controller: _brandController,
                            hintText: 'e.g., Volvo, Scania, Mercedes-Benz',
                            isRequired: true,
                            validator: (v) => (v == null || v.trim().isEmpty) ? 'Brand is required' : null,
                          ),
                        ),
                        const SizedBox(width: 20),
                        Expanded(
                          child: LabeledFormField(
                            label: 'Vehicle Model',
                            controller: _modelController,
                            hintText: 'e.g., FH16 750, Sprinter 314',
                            isRequired: true,
                            validator: (v) => (v == null || v.trim().isEmpty) ? 'Model is required' : null,
                          ),
                        ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 20),

                  // Field 6: Status & Driver Assignment
                  if (isCompact) ...[
                    LabeledDropdown<String>(
                      label: 'Operational Status',
                      value: _selectedStatus,
                      items: Vehicle.standardStatuses
                          .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                          .toList(),
                      isRequired: true,
                      onChanged: (val) => setState(() => _selectedStatus = val),
                    ),
                    const SizedBox(height: 20),
                    _buildDriverSelect(vmsState),
                  ] else ...[
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: LabeledDropdown<String>(
                            label: 'Operational Status',
                            value: _selectedStatus,
                            items: Vehicle.standardStatuses
                                .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                                .toList(),
                            isRequired: true,
                            onChanged: (val) => setState(() => _selectedStatus = val),
                          ),
                        ),
                        const SizedBox(width: 20),
                        Expanded(
                          child: _buildDriverSelect(vmsState),
                        ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 32),

                  // Actions: Save / Update & Cancel
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      OutlinedButton(
                        onPressed: _isSaving ? null : widget.onCancel,
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: AppColors.border),
                          foregroundColor: AppColors.charcoal,
                          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                        ),
                        child: const Text('Cancel'),
                      ),
                      const SizedBox(width: 14),
                      PrimaryButton(
                        label: widget.isEditing ? 'Save Changes' : 'Register Asset',
                        icon: widget.isEditing ? Icons.check_rounded : Icons.add_rounded,
                        isLoading: _isSaving,
                        onPressed: _handleSubmit,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDriverSelect(VmsState vmsState) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Assigned Fleet Driver',
          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.charcoal),
        ),
        const SizedBox(height: 6),
        DropdownButtonFormField<String?>(
          value: _selectedDriverId,
          decoration: InputDecoration(
            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: AppColors.border)),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: AppColors.border)),
          ),
          items: [
            const DropdownMenuItem<String?>(value: null, child: Text('No Driver Assigned (Unassigned)')),
            ...vmsState.drivers.map((d) => DropdownMenuItem<String?>(value: d.id, child: Text('${d.name} (${d.licenseNumber})'))),
          ],
          onChanged: (val) => setState(() => _selectedDriverId = val),
        ),
      ],
    );
  }
}
