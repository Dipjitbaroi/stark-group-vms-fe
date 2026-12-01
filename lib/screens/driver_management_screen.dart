import 'package:flutter/material.dart';
import '../models/driver.dart';
import '../state/vms_state.dart';
import '../theme/app_colors.dart';

/// Screen for managing drivers across the fleet (Feature #8: Driver Management CRUD).
class DriverManagementScreen extends StatefulWidget {
  const DriverManagementScreen({super.key});

  @override
  State<DriverManagementScreen> createState() => _DriverManagementScreenState();
}

class _DriverManagementScreenState extends State<DriverManagementScreen> {
  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final state = VmsScope.of(context);
      if (state.drivers.isEmpty) {
        state.fetchDrivers();
      }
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
    final drivers = state.filteredDrivers;
    final screenWidth = MediaQuery.of(context).size.width;
    final isCompact = screenWidth < 900;

    return SingleChildScrollView(
      padding: EdgeInsets.symmetric(horizontal: isCompact ? 16 : 28, vertical: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header Actions & Search Bar
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _searchController,
                  onChanged: (val) => state.setDriverSearchQuery(val),
                  decoration: InputDecoration(
                    hintText: 'Search by driver name, license number, or phone...',
                    prefixIcon: const Icon(Icons.search_rounded, color: AppColors.charcoalMuted),
                    suffixIcon: _searchController.text.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear_rounded),
                            onPressed: () {
                              _searchController.clear();
                              state.setDriverSearchQuery('');
                            },
                          )
                        : null,
                    filled: true,
                    fillColor: AppColors.white,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: AppColors.border)),
                    enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: AppColors.border)),
                  ),
                ),
              ),
              const SizedBox(width: 14),
              ElevatedButton.icon(
                onPressed: () => _showAddEditDriverDialog(context, null),
                icon: const Icon(Icons.person_add_rounded, size: 18),
                label: const Text('Add Driver'),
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

          // Drivers Table / Cards
          if (state.isLoadingDrivers)
            const Center(child: Padding(padding: EdgeInsets.all(40), child: CircularProgressIndicator(color: AppColors.corporateBlue)))
          else if (drivers.isEmpty)
            _buildEmptyState()
          else
            _buildDriversTable(drivers, isCompact),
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
            const Icon(Icons.badge_outlined, size: 56, color: AppColors.charcoalMuted),
            const SizedBox(height: 16),
            const Text('No drivers found matching your search.', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: AppColors.charcoal)),
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: () => _showAddEditDriverDialog(context, null),
              child: const Text('Add New Driver'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDriversTable(List<Driver> drivers, bool isCompact) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Table Header
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
            decoration: const BoxDecoration(
              color: Color(0xFFF9FAFB),
              borderRadius: BorderRadius.vertical(top: Radius.circular(10)),
              border: Border(bottom: BorderSide(color: AppColors.border)),
            ),
            child: Row(
              children: [
                const Expanded(flex: 3, child: Text('DRIVER NAME & CONTACT', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.charcoalSecondary))),
                const Expanded(flex: 2, child: Text('LICENSE #', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.charcoalSecondary))),
                const Expanded(flex: 2, child: Text('LICENSE EXPIRY', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.charcoalSecondary))),
                const Expanded(flex: 2, child: Text('ASSIGNED VEHICLE', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.charcoalSecondary))),
                const Expanded(flex: 2, child: Text('STATUS', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.charcoalSecondary))),
                const SizedBox(width: 80, child: Text('ACTIONS', textAlign: TextAlign.right, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.charcoalSecondary))),
              ],
            ),
          ),

          // Table Rows
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: drivers.length,
            separatorBuilder: (_, __) => const Divider(height: 1, color: AppColors.border),
            itemBuilder: (context, idx) {
              final d = drivers[idx];
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                child: Row(
                  children: [
                    // Driver Name & Phone
                    Expanded(
                      flex: 3,
                      child: Row(
                        children: [
                          CircleAvatar(
                            backgroundColor: AppColors.corporateBlueTint,
                            child: Text(
                              d.name.isNotEmpty ? d.name[0].toUpperCase() : 'D',
                              style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.deepBlue),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(d.name, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.charcoal)),
                                Text('${d.phone}${d.email != null ? ' • ${d.email}' : ''}', style: const TextStyle(fontSize: 12, color: AppColors.charcoalSecondary)),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),

                    // License Number
                    Expanded(
                      flex: 2,
                      child: Text(d.licenseNumber, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.deepBlue)),
                    ),

                    // License Expiry with alert
                    Expanded(
                      flex: 2,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            d.licenseExpiryDate != null ? d.licenseExpiryDate!.toIso8601String().substring(0, 10) : 'N/A',
                            style: const TextStyle(fontSize: 12, color: AppColors.charcoal),
                          ),
                          if (d.isLicenseExpired)
                            const Text('EXPIRED', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: AppColors.red))
                          else if (d.isLicenseExpiringSoon)
                            const Text('EXPIRING SOON', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: AppColors.amber)),
                        ],
                      ),
                    ),

                    // Assigned Vehicle
                    Expanded(
                      flex: 2,
                      child: d.hasAssignedVehicle
                          ? Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(color: AppColors.corporateBlueTint, borderRadius: BorderRadius.circular(6)),
                              child: Text(d.assignedVehicleNumber!, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.deepBlue)),
                            )
                          : const Text('Unassigned', style: TextStyle(fontSize: 12, color: AppColors.charcoalMuted)),
                    ),

                    // Status
                    Expanded(
                      flex: 2,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: d.isActive ? AppColors.greenBackground : AppColors.neutralStatusBackground,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          d.status,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: d.isActive ? AppColors.green : AppColors.neutralStatusText,
                          ),
                        ),
                      ),
                    ),

                    // Actions
                    SizedBox(
                      width: 80,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          IconButton(
                            icon: const Icon(Icons.edit_outlined, size: 18, color: AppColors.charcoalSecondary),
                            tooltip: 'Edit Driver',
                            onPressed: () => _showAddEditDriverDialog(context, d),
                          ),
                          IconButton(
                            icon: const Icon(Icons.delete_outline_rounded, size: 18, color: AppColors.red),
                            tooltip: 'Delete Driver',
                            onPressed: () => _confirmDeleteDriver(context, d),
                          ),
                        ],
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

  void _showAddEditDriverDialog(BuildContext context, Driver? existing) {
    final state = VmsScope.of(context);
    final isEditing = existing != null;
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final licenseCtrl = TextEditingController(text: existing?.licenseNumber ?? '');
    final phoneCtrl = TextEditingController(text: existing?.phone ?? '');
    final emailCtrl = TextEditingController(text: existing?.email ?? '');
    String status = existing?.status ?? 'ACTIVE';
    DateTime? expiry = existing?.licenseExpiryDate ?? DateTime.now().add(const Duration(days: 730));

    final formKey = GlobalKey<FormState>();

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(isEditing ? 'Edit Driver: ${existing.name}' : 'Register New Fleet Driver'),
          content: Form(
            key: formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextFormField(
                    controller: nameCtrl,
                    decoration: const InputDecoration(labelText: 'Full Name *'),
                    validator: (v) => (v == null || v.trim().isEmpty) ? 'Name is required' : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: licenseCtrl,
                    decoration: const InputDecoration(labelText: 'Commercial Driver License (CDL) # *'),
                    validator: (v) => (v == null || v.trim().isEmpty) ? 'License # is required' : null,
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'License Expiry: ${expiry != null ? expiry!.toIso8601String().substring(0, 10) : 'None'}',
                          style: const TextStyle(fontSize: 13),
                        ),
                      ),
                      TextButton.icon(
                        icon: const Icon(Icons.calendar_today_rounded, size: 16),
                        label: const Text('Pick Expiry'),
                        onPressed: () async {
                          final picked = await showDatePicker(
                            context: ctx,
                            initialDate: expiry ?? DateTime.now().add(const Duration(days: 365)),
                            firstDate: DateTime(2020),
                            lastDate: DateTime(2040),
                          );
                          if (picked != null) setDialogState(() => expiry = picked);
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: phoneCtrl,
                    decoration: const InputDecoration(labelText: 'Mobile Phone *'),
                    validator: (v) => (v == null || v.trim().isEmpty) ? 'Phone number is required' : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: emailCtrl,
                    decoration: const InputDecoration(labelText: 'Email Address'),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    value: status,
                    decoration: const InputDecoration(labelText: 'Employment Status *'),
                    items: Driver.standardStatuses.map((s) => DropdownMenuItem(value: s, child: Text(s))).toList(),
                    onChanged: (val) => setDialogState(() => status = val ?? status),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Cancel')),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.corporateBlue, foregroundColor: AppColors.white),
              onPressed: () async {
                if (!formKey.currentState!.validate()) return;
                Navigator.of(ctx).pop();

                final driverData = Driver(
                  id: existing?.id ?? '',
                  name: nameCtrl.text.trim(),
                  licenseNumber: licenseCtrl.text.trim().toUpperCase(),
                  licenseExpiryDate: expiry,
                  phone: phoneCtrl.text.trim(),
                  email: emailCtrl.text.trim().isEmpty ? null : emailCtrl.text.trim(),
                  status: status,
                  createdAt: existing?.createdAt ?? DateTime.now(),
                );

                try {
                  if (isEditing) {
                    await state.updateDriver(driverData);
                  } else {
                    await state.addDriver(driverData);
                  }
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      backgroundColor: AppColors.green,
                      content: Text(isEditing ? 'Driver updated successfully' : 'Driver registered successfully'),
                    ),
                  );
                } catch (e) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(backgroundColor: AppColors.red, content: Text('Error: $e')),
                  );
                }
              },
              child: Text(isEditing ? 'Update Driver' : 'Save Driver'),
            ),
          ],
        ),
      ),
    );
  }

  void _confirmDeleteDriver(BuildContext context, Driver driver) async {
    final state = VmsScope.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Delete Driver: ${driver.name}?'),
        content: Text('Are you sure you want to remove driver ${driver.name} (${driver.licenseNumber}) from the fleet registry? Any assigned vehicle will be unassigned.'),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.red, foregroundColor: AppColors.white),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        await state.deleteDriver(driver.id);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(backgroundColor: AppColors.charcoal, content: Text('Driver ${driver.name} removed successfully.')),
        );
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(backgroundColor: AppColors.red, content: Text('Failed to delete driver: $e')),
        );
      }
    }
  }
}
