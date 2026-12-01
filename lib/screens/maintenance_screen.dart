import 'package:flutter/material.dart';
import '../models/maintenance_record.dart';
import '../models/vehicle.dart';
import '../state/vms_state.dart';
import '../theme/app_colors.dart';

/// Screen for fleet-wide maintenance logs & recording services (Feature #3, #4).
class MaintenanceScreen extends StatefulWidget {
  const MaintenanceScreen({super.key});

  @override
  State<MaintenanceScreen> createState() => _MaintenanceScreenState();
}

class _MaintenanceScreenState extends State<MaintenanceScreen> {
  final _searchController = TextEditingController();
  String _selectedStatus = 'All';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final state = VmsScope.of(context);
      state.fetchAllMaintenance();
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
    final allRecords = state.allMaintenanceRecords;
    final screenWidth = MediaQuery.of(context).size.width;
    final isCompact = screenWidth < 900;

    // Filter locally
    final filtered = allRecords.where((m) {
      if (_selectedStatus != 'All' && m.status.toUpperCase() != _selectedStatus.toUpperCase()) {
        return false;
      }
      if (_searchController.text.trim().isNotEmpty) {
        final q = _searchController.text.trim().toLowerCase();
        final matchVehicle = (m.vehicleNumber ?? '').toLowerCase().contains(q);
        final matchType = m.maintenanceType.toLowerCase().contains(q);
        final matchVendor = m.workshopVendor.toLowerCase().contains(q);
        if (!matchVehicle && !matchType && !matchVendor) return false;
      }
      return true;
    }).toList();

    return SingleChildScrollView(
      padding: EdgeInsets.symmetric(horizontal: isCompact ? 16 : 28, vertical: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Top Control Bar: Search, Status Filter & Add Service Button
          Row(
            children: [
              Expanded(
                flex: 3,
                child: TextField(
                  controller: _searchController,
                  onChanged: (v) => setState(() {}),
                  decoration: InputDecoration(
                    hintText: 'Search by vehicle #, service type, or vendor...',
                    prefixIcon: const Icon(Icons.search_rounded, color: AppColors.charcoalMuted),
                    filled: true,
                    fillColor: AppColors.white,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: AppColors.border)),
                    enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: AppColors.border)),
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                flex: 2,
                child: DropdownButtonFormField<String>(
                  value: _selectedStatus,
                  decoration: InputDecoration(
                    labelText: 'Status Filter',
                    filled: true,
                    fillColor: AppColors.white,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: AppColors.border)),
                    enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: AppColors.border)),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'All', child: Text('All Statuses')),
                    DropdownMenuItem(value: 'COMPLETED', child: Text('Completed')),
                    DropdownMenuItem(value: 'IN_PROGRESS', child: Text('In Progress')),
                    DropdownMenuItem(value: 'SCHEDULED', child: Text('Scheduled')),
                  ],
                  onChanged: (val) => setState(() => _selectedStatus = val ?? 'All'),
                ),
              ),
              const SizedBox(width: 14),
              ElevatedButton.icon(
                onPressed: () => _showRecordMaintenanceDialog(context, state),
                icon: const Icon(Icons.add_rounded, size: 18),
                label: const Text('Record Service'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.corporateBlue,
                  foregroundColor: AppColors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // Maintenance Logs Table
          if (state.isLoadingMaintenance)
            const Center(child: Padding(padding: EdgeInsets.all(40), child: CircularProgressIndicator(color: AppColors.corporateBlue)))
          else if (filtered.isEmpty)
            _buildEmptyState()
          else
            _buildMaintenanceTable(context, state, filtered),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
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
            const Text('No maintenance records found matching your filters.', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: AppColors.charcoal)),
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
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
            decoration: const BoxDecoration(
              color: Color(0xFFF9FAFB),
              borderRadius: BorderRadius.vertical(top: Radius.circular(10)),
              border: Border(bottom: BorderSide(color: AppColors.border)),
            ),
            child: const Row(
              children: [
                Expanded(flex: 2, child: Text('VEHICLE #', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.charcoalSecondary))),
                Expanded(flex: 3, child: Text('SERVICE TYPE & NOTES', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.charcoalSecondary))),
                Expanded(flex: 2, child: Text('SERVICE DATE', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.charcoalSecondary))),
                Expanded(flex: 3, child: Text('WORKSHOP / VENDOR', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.charcoalSecondary))),
                Expanded(flex: 2, child: Text('COST', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.charcoalSecondary))),
                Expanded(flex: 2, child: Text('STATUS', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.charcoalSecondary))),
                SizedBox(width: 50, child: Text('DELETE', textAlign: TextAlign.right, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.charcoalSecondary))),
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
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                child: Row(
                  children: [
                    // Vehicle #
                    Expanded(
                      flex: 2,
                      child: Text(
                        m.vehicleNumber ?? 'Vehicle #${m.vehicleId}',
                        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: AppColors.deepBlue),
                      ),
                    ),

                    // Service Type & Notes
                    Expanded(
                      flex: 3,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(m.maintenanceType, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.charcoal)),
                          if (m.notes != null && m.notes!.isNotEmpty)
                            Text(m.notes!, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11, color: AppColors.charcoalSecondary)),
                        ],
                      ),
                    ),

                    // Service Date
                    Expanded(
                      flex: 2,
                      child: Text(m.serviceDate.toIso8601String().substring(0, 10), style: const TextStyle(fontSize: 12, color: AppColors.charcoal)),
                    ),

                    // Workshop Vendor
                    Expanded(
                      flex: 3,
                      child: Text(m.workshopVendor, style: const TextStyle(fontSize: 12, color: AppColors.charcoal)),
                    ),

                    // Cost
                    Expanded(
                      flex: 2,
                      child: Text('\$${m.cost.toStringAsFixed(2)}', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.deepBlue)),
                    ),

                    // Status
                    Expanded(
                      flex: 2,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: m.isCompleted
                              ? AppColors.greenBackground
                              : (m.isInProgress ? AppColors.purpleBackground : AppColors.amberBackground),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          m.status,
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

                    // Delete
                    SizedBox(
                      width: 50,
                      child: IconButton(
                        icon: const Icon(Icons.delete_outline_rounded, size: 18, color: AppColors.red),
                        onPressed: () async {
                          await state.deleteMaintenanceRecord(m.id);
                        },
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  void _showRecordMaintenanceDialog(BuildContext context, VmsState state) {
    if (state.allVehicles.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('No vehicles available to service.')));
      return;
    }

    String selectedVehicleId = state.allVehicles.first.id;
    String serviceType = MaintenanceRecord.standardTypes.first;
    String status = 'COMPLETED';
    final costCtrl = TextEditingController(text: '450.00');
    final vendorCtrl = TextEditingController(text: 'Stark Logistics Technical Depot');
    final notesCtrl = TextEditingController();
    DateTime serviceDate = DateTime.now();

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Record Fleet Vehicle Service'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                DropdownButtonFormField<String>(
                  value: selectedVehicleId,
                  decoration: const InputDecoration(labelText: 'Target Vehicle *'),
                  items: state.allVehicles.map((v) => DropdownMenuItem(value: v.id, child: Text('${v.vehicleNumber} (${v.brand} ${v.model})'))).toList(),
                  onChanged: (val) => setDialogState(() => selectedVehicleId = val ?? selectedVehicleId),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: serviceType,
                  decoration: const InputDecoration(labelText: 'Service Type *'),
                  items: MaintenanceRecord.standardTypes.map((t) => DropdownMenuItem(value: t, child: Text(t))).toList(),
                  onChanged: (val) => setDialogState(() => serviceType = val ?? serviceType),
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
                  decoration: const InputDecoration(labelText: 'Status *'),
                  items: MaintenanceRecord.standardStatuses.map((s) => DropdownMenuItem(value: s, child: Text(s))).toList(),
                  onChanged: (val) => setDialogState(() => status = val ?? status),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: notesCtrl,
                  decoration: const InputDecoration(labelText: 'Service Notes'),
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
                  vehicleId: selectedVehicleId,
                  serviceDate: serviceDate,
                  maintenanceType: serviceType,
                  cost: double.tryParse(costCtrl.text.trim()) ?? 0.0,
                  workshopVendor: vendorCtrl.text.trim(),
                  notes: notesCtrl.text.trim(),
                  status: status,
                  createdAt: DateTime.now(),
                );
                await state.addMaintenanceRecord(selectedVehicleId, rec);
              },
              child: const Text('Save Record'),
            ),
          ],
        ),
      ),
    );
  }
}
