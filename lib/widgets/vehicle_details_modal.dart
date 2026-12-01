import 'package:flutter/material.dart';
import '../models/driver.dart';
import '../models/maintenance_record.dart';
import '../models/vehicle.dart';
import '../models/vehicle_document.dart';
import '../state/vms_state.dart';
import '../theme/app_colors.dart';
import 'document_expiry_badge.dart';
import 'status_badge.dart';

/// Modal dialog for comprehensive vehicle management:
/// - Tab 1: Vehicle Overview & Driver Assignment
/// - Tab 2: Vehicle Documents (Cloudinary upload & Expiry tracking)
/// - Tab 3: Maintenance History (Previous records & New log)
class VehicleDetailsModal extends StatefulWidget {
  final Vehicle vehicle;

  const VehicleDetailsModal({
    super.key,
    required this.vehicle,
  });

  static Future<void> show(BuildContext context, Vehicle vehicle) {
    return showDialog(
      context: context,
      barrierDismissible: true,
      builder: (context) => VehicleDetailsModal(vehicle: vehicle),
    );
  }

  @override
  State<VehicleDetailsModal> createState() => _VehicleDetailsModalState();
}

class _VehicleDetailsModalState extends State<VehicleDetailsModal>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  late Vehicle _currentVehicle;

  String? _selectedDriverId;
  bool _isAssigningDriver = false;

  @override
  void initState() {
    super.initState();
    _currentVehicle = widget.vehicle;
    _tabController = TabController(length: 3, vsync: this);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        final state = VmsScope.of(context);
        state.fetchDocumentsForVehicle(_currentVehicle.id);
        state.fetchMaintenanceForVehicle(_currentVehicle.id);
        state.fetchAvailableDrivers();
      }
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _handleAssignDriver() async {
    if (_selectedDriverId == null || _selectedDriverId!.isEmpty) return;
    setState(() => _isAssigningDriver = true);
    final state = VmsScope.of(context);
    try {
      final updated = await state.assignDriver(_currentVehicle.id, _selectedDriverId!);
      if (mounted) {
        setState(() {
          _currentVehicle = updated;
          _selectedDriverId = null;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            backgroundColor: AppColors.green,
            content: Text('Driver assigned successfully!'),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(backgroundColor: AppColors.red, content: Text('Error: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isAssigningDriver = false);
    }
  }

  void _handleUnassignDriver() async {
    setState(() => _isAssigningDriver = true);
    final state = VmsScope.of(context);
    try {
      final updated = await state.unassignDriver(_currentVehicle.id);
      if (mounted) {
        setState(() => _currentVehicle = updated);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            backgroundColor: AppColors.charcoal,
            content: Text('Driver unassigned successfully.'),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(backgroundColor: AppColors.red, content: Text('Error: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isAssigningDriver = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = VmsScope.of(context);
    final screenWidth = MediaQuery.of(context).size.width;
    final isCompact = screenWidth < 700;

    return Dialog(
      backgroundColor: AppColors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      insetPadding: EdgeInsets.symmetric(
        horizontal: isCompact ? 16 : 40,
        vertical: 30,
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 900, maxHeight: 680),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Modal Header
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 18),
              decoration: const BoxDecoration(
                color: AppColors.deepBlue,
                borderRadius: BorderRadius.vertical(top: Radius.circular(12)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.directions_car_rounded, color: AppColors.white, size: 24),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _currentVehicle.vehicleNumber,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: AppColors.white,
                          ),
                        ),
                        Text(
                          '${_currentVehicle.brand} ${_currentVehicle.model} • ${_currentVehicle.company}',
                          style: const TextStyle(
                            fontSize: 12,
                            color: Color(0xFFD6E4F0),
                          ),
                        ),
                      ],
                    ),
                  ),
                  StatusBadge(status: _currentVehicle.status),
                  const SizedBox(width: 12),
                  IconButton(
                    icon: const Icon(Icons.close_rounded, color: AppColors.white),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),

            // Tab Bar
            Container(
              color: const Color(0xFFF0F4F8),
              child: TabBar(
                controller: _tabController,
                labelColor: AppColors.deepBlue,
                unselectedLabelColor: AppColors.charcoalSecondary,
                indicatorColor: AppColors.corporateBlue,
                indicatorWeight: 3,
                tabs: const [
                  Tab(icon: Icon(Icons.info_outline_rounded, size: 18), text: 'Overview & Driver'),
                  Tab(icon: Icon(Icons.folder_outlined, size: 18), text: 'Documents'),
                  Tab(icon: Icon(Icons.build_outlined, size: 18), text: 'Maintenance History'),
                ],
              ),
            ),

            // Tab Views
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  _buildOverviewTab(state),
                  _buildDocumentsTab(state),
                  _buildMaintenanceTab(state),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // --- TAB 1: OVERVIEW & DRIVER ---
  Widget _buildOverviewTab(VmsState state) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Vehicle Specifications Card
          const Text(
            'VEHICLE SPECIFICATIONS',
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.charcoalSecondary),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.softGray,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppColors.border),
            ),
            child: Wrap(
              spacing: 24,
              runSpacing: 16,
              children: [
                _specItem('Vehicle Number', _currentVehicle.vehicleNumber),
                _specItem('Operating Company', _currentVehicle.company),
                _specItem('Classification', _currentVehicle.type),
                _specItem('Manufacturer', _currentVehicle.brand),
                _specItem('Model Variant', _currentVehicle.model),
                _specItem('Operational Status', _currentVehicle.status),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // Driver Assignment Section
          const Text(
            'DRIVER ASSIGNMENT',
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.charcoalSecondary),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.white,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (_currentVehicle.hasDriver) ...[
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppColors.greenBackground,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Icon(Icons.badge_rounded, color: AppColors.green, size: 24),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _currentVehicle.driverName ?? 'Assigned Driver',
                              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.charcoal),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'License: ${_currentVehicle.driverLicenseNumber ?? 'N/A'} • Phone: ${_currentVehicle.driverPhone ?? 'N/A'}',
                              style: const TextStyle(fontSize: 12, color: AppColors.charcoalSecondary),
                            ),
                          ],
                        ),
                      ),
                      OutlinedButton.icon(
                        onPressed: _isAssigningDriver ? null : _handleUnassignDriver,
                        icon: const Icon(Icons.person_remove_rounded, size: 16, color: AppColors.red),
                        label: const Text('Unassign', style: TextStyle(color: AppColors.red)),
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: AppColors.redBorder),
                        ),
                      ),
                    ],
                  ),
                  const Divider(height: 28),
                ] else ...[
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.amberBackground,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: AppColors.amberBorder),
                    ),
                    child: const Row(
                      children: [
                        Icon(Icons.warning_amber_rounded, size: 18, color: AppColors.amber),
                        SizedBox(width: 8),
                        Text(
                          'No driver is currently assigned to this vehicle.',
                          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.amber),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                ],

                // Assign / Change Driver Form
                Text(
                  _currentVehicle.hasDriver ? 'Change Driver' : 'Assign a Driver',
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.charcoal),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        value: _selectedDriverId,
                        hint: const Text('Select an available driver...'),
                        decoration: InputDecoration(
                          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                          enabledBorder: const OutlineInputBorder(
                            borderSide: BorderSide(color: AppColors.border),
                          ),
                        ),
                        items: state.drivers.map((d) {
                          final isAssigned = d.assignedVehicleNumber != null &&
                              d.assignedVehicleNumber!.isNotEmpty &&
                              d.assignedVehicleNumber != _currentVehicle.vehicleNumber;
                          return DropdownMenuItem<String>(
                            value: d.id,
                            child: Text(
                              '${d.name} (${d.licenseNumber})${isAssigned ? ' [Assigned: ${d.assignedVehicleNumber}]' : ''}',
                              overflow: TextOverflow.ellipsis,
                            ),
                          );
                        }).toList(),
                        onChanged: (val) => setState(() => _selectedDriverId = val),
                      ),
                    ),
                    const SizedBox(width: 12),
                    ElevatedButton(
                      onPressed: (_selectedDriverId == null || _isAssigningDriver)
                          ? null
                          : _handleAssignDriver,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.corporateBlue,
                        foregroundColor: AppColors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                      child: _isAssigningDriver
                          ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.white))
                          : Text(_currentVehicle.hasDriver ? 'Reassign' : 'Assign'),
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

  Widget _specItem(String label, String value) {
    return SizedBox(
      width: 180,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontSize: 11, color: AppColors.charcoalSecondary)),
          const SizedBox(height: 2),
          Text(value, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.charcoal)),
        ],
      ),
    );
  }

  // --- TAB 2: DOCUMENTS (CLOUDINARY UPLOAD & EXPIRY) ---
  Widget _buildDocumentsTab(VmsState state) {
    if (state.isLoadingDocuments) {
      return const Center(child: CircularProgressIndicator(color: AppColors.corporateBlue));
    }

    final docs = state.currentVehicleDocuments;

    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'DOCUMENTS & PERMITS (${docs.length})',
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.charcoalSecondary),
              ),
              ElevatedButton.icon(
                onPressed: () => _showUploadDocumentDialog(state),
                icon: const Icon(Icons.cloud_upload_rounded, size: 16),
                label: const Text('Upload Document (Cloudinary)'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.corporateBlue,
                  foregroundColor: AppColors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          if (docs.isEmpty)
            Expanded(
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.folder_open_rounded, size: 48, color: AppColors.charcoalMuted),
                    const SizedBox(height: 12),
                    const Text('No documents uploaded yet for this vehicle.', style: TextStyle(color: AppColors.charcoalSecondary)),
                    const SizedBox(height: 12),
                    OutlinedButton(
                      onPressed: () => _showUploadDocumentDialog(state),
                      child: const Text('Upload First Document'),
                    ),
                  ],
                ),
              ),
            )
          else
            Expanded(
              child: ListView.separated(
                itemCount: docs.length,
                separatorBuilder: (_, __) => const SizedBox(height: 10),
                itemBuilder: (context, idx) {
                  final d = docs[idx];
                  return Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.white,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: AppColors.softGray,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: const Icon(Icons.description_rounded, color: AppColors.deepBlue, size: 22),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Text(
                                    VehicleDocument.formatDocumentType(d.documentType),
                                    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.charcoal),
                                  ),
                                  const SizedBox(width: 8),
                                  DocumentExpiryBadge(status: d.expiryStatus, daysUntilExpiry: d.daysUntilExpiry),
                                ],
                              ),
                              const SizedBox(height: 3),
                              Text(
                                'Doc #: ${d.documentNumber ?? 'N/A'} • Expiry: ${d.expiryDate != null ? d.expiryDate!.toIso8601String().substring(0, 10) : 'No Expiry'}',
                                style: const TextStyle(fontSize: 12, color: AppColors.charcoalSecondary),
                              ),
                              if (d.notes != null && d.notes!.isNotEmpty) ...[
                                const SizedBox(height: 2),
                                Text(d.notes!, style: const TextStyle(fontSize: 11, fontStyle: FontStyle.italic, color: AppColors.charcoalMuted)),
                              ],
                            ],
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.open_in_new_rounded, size: 18, color: AppColors.corporateBlue),
                          tooltip: 'View file on Cloudinary',
                          onPressed: () {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('Cloudinary URL: ${d.fileUrl}')),
                            );
                          },
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete_outline_rounded, size: 18, color: AppColors.red),
                          tooltip: 'Delete document',
                          onPressed: () async {
                            await state.deleteVehicleDocument(_currentVehicle.id, d.id);
                          },
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }

  void _showUploadDocumentDialog(VmsState state) {
    String docType = 'REGISTRATION';
    final docNumberCtrl = TextEditingController();
    final notesCtrl = TextEditingController();
    final fileUrlCtrl = TextEditingController(text: 'https://res.cloudinary.com/stark-vms/image/upload/v1/sample/document.pdf');
    DateTime? expiryDate = DateTime.now().plus(const Duration(days: 365));

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Upload Document (Cloudinary)'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                DropdownButtonFormField<String>(
                  value: docType,
                  decoration: const InputDecoration(labelText: 'Document Type *'),
                  items: VehicleDocument.standardTypes.map((t) => DropdownMenuItem(value: t, child: Text(VehicleDocument.formatDocumentType(t)))).toList(),
                  onChanged: (val) => setDialogState(() => docType = val ?? 'OTHER'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: docNumberCtrl,
                  decoration: const InputDecoration(labelText: 'Document Number / Certificate #'),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Expiry Date: ${expiryDate != null ? expiryDate!.toIso8601String().substring(0, 10) : 'None'}',
                        style: const TextStyle(fontSize: 13),
                      ),
                    ),
                    TextButton.icon(
                      icon: const Icon(Icons.calendar_month_rounded, size: 16),
                      label: const Text('Pick Date'),
                      onPressed: () async {
                        final picked = await showDatePicker(
                          context: ctx,
                          initialDate: expiryDate ?? DateTime.now().add(const Duration(days: 365)),
                          firstDate: DateTime(2020),
                          lastDate: DateTime(2035),
                        );
                        if (picked != null) setDialogState(() => expiryDate = picked);
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: fileUrlCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Cloudinary Asset URL',
                    helperText: 'Simulated or direct Cloudinary secure URL',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: notesCtrl,
                  decoration: const InputDecoration(labelText: 'Notes / Remarks'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Cancel')),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.corporateBlue, foregroundColor: AppColors.white),
              onPressed: () async {
                Navigator.of(ctx).pop();
                await state.uploadVehicleDocument(
                  vehicleId: _currentVehicle.id,
                  documentType: docType,
                  documentNumber: docNumberCtrl.text.trim(),
                  expiryDate: expiryDate,
                  notes: notesCtrl.text.trim(),
                  fileUrl: fileUrlCtrl.text.trim(),
                );
              },
              child: const Text('Upload'),
            ),
          ],
        ),
      ),
    );
  }

  // --- TAB 3: MAINTENANCE HISTORY ---
  Widget _buildMaintenanceTab(VmsState state) {
    if (state.isLoadingMaintenance) {
      return const Center(child: CircularProgressIndicator(color: AppColors.corporateBlue));
    }

    final records = state.currentVehicleMaintenance;

    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'SERVICE & MAINTENANCE HISTORY (${records.length})',
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.charcoalSecondary),
              ),
              ElevatedButton.icon(
                onPressed: () => _showAddMaintenanceDialog(state),
                icon: const Icon(Icons.add_rounded, size: 16),
                label: const Text('Record Service'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.corporateBlue,
                  foregroundColor: AppColors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          if (records.isEmpty)
            Expanded(
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.build_circle_outlined, size: 48, color: AppColors.charcoalMuted),
                    const SizedBox(height: 12),
                    const Text('No maintenance logs recorded for this vehicle.', style: TextStyle(color: AppColors.charcoalSecondary)),
                    const SizedBox(height: 12),
                    OutlinedButton(
                      onPressed: () => _showAddMaintenanceDialog(state),
                      child: const Text('Record First Service'),
                    ),
                  ],
                ),
              ),
            )
          else
            Expanded(
              child: ListView.separated(
                itemCount: records.length,
                separatorBuilder: (_, __) => const SizedBox(height: 10),
                itemBuilder: (context, idx) {
                  final m = records[idx];
                  return Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.white,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: AppColors.purpleBackground,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: const Icon(Icons.build_rounded, color: AppColors.purple, size: 22),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Text(
                                    m.maintenanceType,
                                    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.charcoal),
                                  ),
                                  const SizedBox(width: 8),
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
                              ),
                              const SizedBox(height: 3),
                              Text(
                                'Date: ${m.serviceDate.toIso8601String().substring(0, 10)} • Cost: \$${m.cost.toStringAsFixed(2)} • Vendor: ${m.workshopVendor}',
                                style: const TextStyle(fontSize: 12, color: AppColors.charcoalSecondary),
                              ),
                              if (m.notes != null && m.notes!.isNotEmpty) ...[
                                const SizedBox(height: 2),
                                Text(m.notes!, style: const TextStyle(fontSize: 11, color: AppColors.charcoalMuted)),
                              ],
                            ],
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete_outline_rounded, size: 18, color: AppColors.red),
                          onPressed: () async {
                            await state.deleteMaintenanceRecord(m.id);
                          },
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }

  void _showAddMaintenanceDialog(VmsState state) {
    String type = MaintenanceRecord.standardTypes.first;
    String status = 'COMPLETED';
    final costCtrl = TextEditingController(text: '350.00');
    final vendorCtrl = TextEditingController(text: 'Volvo Authorized Service Center');
    final notesCtrl = TextEditingController();
    DateTime serviceDate = DateTime.now();

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Record Maintenance / Service'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                DropdownButtonFormField<String>(
                  value: type,
                  decoration: const InputDecoration(labelText: 'Service Type *'),
                  items: MaintenanceRecord.standardTypes.map((t) => DropdownMenuItem(value: t, child: Text(t))).toList(),
                  onChanged: (val) => setDialogState(() => type = val ?? type),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: costCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Cost (\$ USD) *', prefixText: '\$ '),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: vendorCtrl,
                  decoration: const InputDecoration(labelText: 'Workshop / Vendor *'),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: status,
                  decoration: const InputDecoration(labelText: 'Maintenance Status *'),
                  items: MaintenanceRecord.standardStatuses.map((s) => DropdownMenuItem(value: s, child: Text(s))).toList(),
                  onChanged: (val) => setDialogState(() => status = val ?? status),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: notesCtrl,
                  decoration: const InputDecoration(labelText: 'Service Notes & Diagnosed Issues'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Cancel')),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.corporateBlue, foregroundColor: AppColors.white),
              onPressed: () async {
                Navigator.of(ctx).pop();
                final rec = MaintenanceRecord(
                  id: '',
                  vehicleId: _currentVehicle.id,
                  serviceDate: serviceDate,
                  maintenanceType: type,
                  cost: double.tryParse(costCtrl.text.trim()) ?? 0.0,
                  workshopVendor: vendorCtrl.text.trim(),
                  notes: notesCtrl.text.trim(),
                  status: status,
                  createdAt: DateTime.now(),
                );
                await state.addMaintenanceRecord(_currentVehicle.id, rec);
              },
              child: const Text('Save Record'),
            ),
          ],
        ),
      ),
    );
  }
}

extension DateTimeExt on DateTime {
  DateTime plus(Duration d) => add(d);
}
