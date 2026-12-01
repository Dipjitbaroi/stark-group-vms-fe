import 'package:flutter/material.dart';
import '../models/vehicle_document.dart';
import '../state/vms_state.dart';
import '../theme/app_colors.dart';
import '../widgets/document_expiry_badge.dart';
import '../widgets/fleet_modals.dart';
import '../widgets/searchable_vehicle_dropdown.dart';
import '../widgets/skeleton_loader.dart';

/// Screen for comprehensive, organized fleet document & permit management.
///
/// Features:
/// - Regulatory Compliance tracking (Tax Token, Commercial Insurance, Fitness, Registration)
/// - Expiry and Renewal warning indicators and alert banner
/// - Search by vehicle number, document number, notes
/// - Filter by Document Type, Expiry Status, Vehicle
/// - Device file upload and support for Google Drive / cloud URLs
/// - Quick document upload with vehicle selection
class DocumentManagementScreen extends StatefulWidget {
  const DocumentManagementScreen({super.key});

  @override
  State<DocumentManagementScreen> createState() => _DocumentManagementScreenState();
}

class _DocumentManagementScreenState extends State<DocumentManagementScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _selectedType = 'ALL';
  String _selectedStatus = 'ALL';
  String _selectedVehicleId = 'ALL';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        final state = VmsScope.of(context);
        state.fetchAllDocuments();
        state.fetchExpiringDocuments();
        state.fetchVehicles();
      }
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<VehicleDocument> _filterDocuments(List<VehicleDocument> docs) {
    return docs.where((d) {
      // Type Filter
      if (_selectedType != 'ALL' && d.documentType != _selectedType) {
        return false;
      }

      // Status Filter
      if (_selectedStatus == 'EXPIRED' && !d.isExpired) return false;
      if (_selectedStatus == 'EXPIRING_SOON' && !d.isExpiringSoon) return false;
      if (_selectedStatus == 'VALID' && !d.isValid) return false;
      if (_selectedStatus == 'PERMANENT' && !d.isPermanentRegistration) return false;

      // Vehicle Filter
      if (_selectedVehicleId != 'ALL' && d.vehicleId != _selectedVehicleId) {
        return false;
      }

      // Search Query
      final query = _searchController.text.trim().toLowerCase();
      if (query.isNotEmpty) {
        final matchesVehicle = d.vehicleNumber?.toLowerCase().contains(query) ?? false;
        final matchesNumber = d.documentNumber?.toLowerCase().contains(query) ?? false;
        final matchesType = d.documentType.toLowerCase().contains(query);
        final matchesNotes = d.notes?.toLowerCase().contains(query) ?? false;
        if (!matchesVehicle && !matchesNumber && !matchesType && !matchesNotes) {
          return false;
        }
      }

      return true;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final state = VmsScope.of(context);
    final allDocs = state.allDocuments;
    final filtered = _filterDocuments(allDocs);

    final expiredCount = allDocs.where((d) => d.isExpired).length;
    final expiringSoonCount = allDocs.where((d) => d.isExpiringSoon).length;
    final validCount = allDocs.where((d) => d.isValid).length;
    final permanentCount = allDocs.where((d) => d.isPermanentRegistration).length;

    return RefreshIndicator(
      color: AppColors.corporateBlue,
      onRefresh: () async {
        await state.fetchAllDocuments();
        await state.fetchExpiringDocuments();
      },
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // --- TOP COMPLIANCE WARNING BANNER ---
            if (expiredCount > 0 || expiringSoonCount > 0) ...[
              _buildComplianceWarningBanner(expiredCount, expiringSoonCount),
              const SizedBox(height: 20),
            ],

            // --- KPI CARDS ROW ---
            _buildKpiSummary(
              totalCount: allDocs.length,
              expiredCount: expiredCount,
              expiringSoonCount: expiringSoonCount,
              validCount: validCount,
              permanentCount: permanentCount,
            ),
            const SizedBox(height: 24),

            // --- FILTER & ACTION CONTROLS ---
            _buildFilterBar(state),
            const SizedBox(height: 20),

            // --- DOCUMENTS LIST / GRID ---
            if (state.isLoadingDocuments) ...[
              const DocumentListSkeletonLoader(items: 4),
            ] else if (filtered.isEmpty) ...[
              _buildEmptyState(state),
            ] else ...[
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'FLEET DOCUMENTS (${filtered.length})',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppColors.charcoalSecondary,
                      letterSpacing: 0.5,
                    ),
                  ),
                  Text(
                    'Showing ${filtered.length} of ${allDocs.length} total records',
                    style: const TextStyle(fontSize: 12, color: AppColors.charcoalSecondary),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: filtered.length,
                separatorBuilder: (_, __) => const SizedBox(height: 12),
                itemBuilder: (context, index) {
                  final doc = filtered[index];
                  return _buildDocumentCard(context, state, doc);
                },
              ),
            ],
          ],
        ),
      ),
    );
  }

  // --- URGENT COMPLIANCE WARNING BANNER ---
  Widget _buildComplianceWarningBanner(int expired, int expiringSoon) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: expired > 0 ? AppColors.redBackground : AppColors.amberBackground,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: expired > 0 ? AppColors.redBorder : AppColors.amberBorder,
          width: 1.2,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            expired > 0 ? Icons.error_outline_rounded : Icons.warning_amber_rounded,
            color: expired > 0 ? AppColors.red : AppColors.amber,
            size: 24,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  expired > 0
                      ? 'COMPLIANCE ALERT: $expired DOCUMENT(S) EXPIRED!'
                      : 'RENEWAL NOTICE: $expiringSoon DOCUMENT(S) EXPIRING SOON',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: expired > 0 ? AppColors.red : AppColors.amber,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Vehicles operating with expired documents face immediate fines, regulatory penalties, and operational downtime. Please arrange renewals promptly.',
                  style: TextStyle(
                    fontSize: 12,
                    color: expired > 0 ? AppColors.charcoal : AppColors.charcoal,
                  ),
                ),
              ],
            ),
          ),
          OutlinedButton(
            onPressed: () {
              setState(() {
                _selectedStatus = expired > 0 ? 'EXPIRED' : 'EXPIRING_SOON';
              });
            },
            style: OutlinedButton.styleFrom(
              side: BorderSide(color: expired > 0 ? AppColors.red : AppColors.amber),
              foregroundColor: expired > 0 ? AppColors.red : AppColors.amber,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            ),
            child: Text(expired > 0 ? 'View Expired' : 'View Expiring'),
          ),
        ],
      ),
    );
  }

  // --- SUMMARY KPIS ---
  Widget _buildKpiSummary({
    required int totalCount,
    required int expiredCount,
    required int expiringSoonCount,
    required int validCount,
    required int permanentCount,
  }) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isNarrow = constraints.maxWidth < 800;
        return Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            _kpiCard(
              title: 'Total Documents',
              count: totalCount,
              icon: Icons.folder_shared_rounded,
              iconColor: AppColors.corporateBlue,
              width: isNarrow ? constraints.maxWidth / 2 - 8 : (constraints.maxWidth - 48) / 5,
            ),
            _kpiCard(
              title: 'Expired Documents',
              count: expiredCount,
              icon: Icons.cancel_outlined,
              iconColor: AppColors.red,
              bgColor: expiredCount > 0 ? AppColors.redBackground : null,
              borderColor: expiredCount > 0 ? AppColors.redBorder : null,
              width: isNarrow ? constraints.maxWidth / 2 - 8 : (constraints.maxWidth - 48) / 5,
            ),
            _kpiCard(
              title: 'Expiring Soon (<30d)',
              count: expiringSoonCount,
              icon: Icons.watch_later_outlined,
              iconColor: AppColors.amber,
              bgColor: expiringSoonCount > 0 ? AppColors.amberBackground : null,
              borderColor: expiringSoonCount > 0 ? AppColors.amberBorder : null,
              width: isNarrow ? constraints.maxWidth / 2 - 8 : (constraints.maxWidth - 48) / 5,
            ),
            _kpiCard(
              title: 'Active & Valid',
              count: validCount,
              icon: Icons.check_circle_outline_rounded,
              iconColor: AppColors.green,
              width: isNarrow ? constraints.maxWidth / 2 - 8 : (constraints.maxWidth - 48) / 5,
            ),
            _kpiCard(
              title: 'Permanent Documents',
              count: permanentCount,
              icon: Icons.verified_user_outlined,
              iconColor: AppColors.deepBlue,
              width: isNarrow ? constraints.maxWidth / 2 - 8 : (constraints.maxWidth - 48) / 5,
            ),
          ],
        );
      },
    );
  }

  Widget _kpiCard({
    required String title,
    required int count,
    required IconData icon,
    required Color iconColor,
    Color? bgColor,
    Color? borderColor,
    required double width,
  }) {
    return Container(
      width: width,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: bgColor ?? AppColors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: borderColor ?? AppColors.border, width: 1),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: iconColor.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Icon(icon, color: iconColor, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  count.toString(),
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.charcoal),
                ),
                Text(
                  title,
                  style: const TextStyle(fontSize: 11, color: AppColors.charcoalSecondary),
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // --- FILTER BAR ---
  Widget _buildFilterBar(VmsState state) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: 12,
            runSpacing: 12,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              SizedBox(
                width: MediaQuery.of(context).size.width < 700 ? double.infinity : 400,
                child: TextField(
                  controller: _searchController,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    hintText: 'Search documents by vehicle #, certificate #, notes...',
                    prefixIcon: const Icon(Icons.search_rounded, size: 20, color: AppColors.charcoalSecondary),
                    suffixIcon: _searchController.text.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear, size: 16),
                            onPressed: () {
                              _searchController.clear();
                              setState(() {});
                            },
                          )
                        : null,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  ),
                ),
              ),
              ElevatedButton.icon(
                onPressed: () => FleetModals.showDocument(
                  context,
                  null,
                  presetVehicleId: _selectedVehicleId != 'ALL' ? _selectedVehicleId : null,
                ),
                icon: const Icon(Icons.add_rounded, size: 18),
                label: const Text('Upload Document'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.corporateBlue,
                  foregroundColor: AppColors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 12,
            runSpacing: 10,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              // Document Type Filter
              SizedBox(
                width: 220,
                child: DropdownButtonFormField<String>(
                  value: _selectedType,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Document Type',
                    contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                    border: OutlineInputBorder(),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'ALL', child: Text('All Document Types')),
                    DropdownMenuItem(value: 'TAX_TOKEN', child: Text('Tax Token')),
                    DropdownMenuItem(value: 'INSURANCE', child: Text('Commercial Insurance')),
                    DropdownMenuItem(value: 'FITNESS_CERTIFICATE', child: Text('Fitness Certificate')),
                    DropdownMenuItem(value: 'REGISTRATION', child: Text('Registration Certificate')),
                    DropdownMenuItem(value: 'OTHER', child: Text('General Document')),
                  ],
                  onChanged: (val) => setState(() => _selectedType = val ?? 'ALL'),
                ),
              ),

              // Status Filter
              SizedBox(
                width: 190,
                child: DropdownButtonFormField<String>(
                  value: _selectedStatus,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Compliance Status',
                    contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                    border: OutlineInputBorder(),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'ALL', child: Text('All Statuses')),
                    DropdownMenuItem(value: 'EXPIRED', child: Text('Expired (Urgent)')),
                    DropdownMenuItem(value: 'EXPIRING_SOON', child: Text('Expiring Soon (<30d)')),
                    DropdownMenuItem(value: 'VALID', child: Text('Valid / Active')),
                    DropdownMenuItem(value: 'PERMANENT', child: Text('Permanent Document')),
                  ],
                  onChanged: (val) => setState(() => _selectedStatus = val ?? 'ALL'),
                ),
              ),

              // Searchable Vehicle Filter
              SizedBox(
                width: 220,
                child: SearchableVehicleDropdown(
                  selectedVehicleId: _selectedVehicleId,
                  labelText: '',
                  hintText: 'Filter by vehicle...',
                  allowAll: true,
                  allLabel: 'All Vehicles',
                  onChanged: (val) => setState(() => _selectedVehicleId = val ?? 'ALL'),
                ),
              ),

              // Reset Filters
              if (_selectedType != 'ALL' || _selectedStatus != 'ALL' || _selectedVehicleId != 'ALL' || _searchController.text.isNotEmpty)
                TextButton.icon(
                  onPressed: () {
                    setState(() {
                      _selectedType = 'ALL';
                      _selectedStatus = 'ALL';
                      _selectedVehicleId = 'ALL';
                      _searchController.clear();
                    });
                  },
                  icon: const Icon(Icons.refresh_rounded, size: 16),
                  label: const Text('Reset Filters'),
                ),
            ],
          ),
        ],
      ),
    );
  }

  // --- DOCUMENT CARD ITEM ---
  Widget _buildDocumentCard(BuildContext context, VmsState state, VehicleDocument doc) {
    final isGoogleDrive = doc.fileUrl.contains('drive.google.com');
    final isCloudStorage = doc.fileUrl.contains('cloud') || doc.fileUrl.contains('storage');

    return InkWell(
      onTap: () => FleetModals.showDocument(context, doc),
      borderRadius: BorderRadius.circular(8),
      child: Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: doc.isExpired
              ? AppColors.redBorder
              : (doc.isExpiringSoon ? AppColors.amberBorder : AppColors.border),
          width: doc.isExpired || doc.isExpiringSoon ? 1.5 : 1,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Document Type Icon
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: doc.isExpired
                  ? AppColors.redBackground
                  : (doc.isExpiringSoon
                      ? AppColors.amberBackground
                      : (doc.isPermanentRegistration ? AppColors.corporateBlueTint : AppColors.softGray)),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(
              doc.isPermanentRegistration
                  ? Icons.verified_rounded
                  : (doc.isExpired
                      ? Icons.warning_rounded
                      : (doc.isExpiringSoon ? Icons.alarm_rounded : Icons.description_rounded)),
              color: doc.isExpired
                  ? AppColors.red
                  : (doc.isExpiringSoon
                      ? AppColors.amber
                      : (doc.isPermanentRegistration ? AppColors.deepBlue : AppColors.corporateBlue)),
              size: 26,
            ),
          ),
          const SizedBox(width: 16),

          // Main Details
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Top Row: Type and Expiry Badge
                Row(
                  children: [
                    Text(
                      VehicleDocument.formatDocumentType(doc.documentType),
                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: AppColors.charcoal),
                    ),
                    const SizedBox(width: 10),
                    if (doc.isPermanentRegistration)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: AppColors.corporateBlueTint,
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: AppColors.corporateBlue),
                        ),
                        child: const Text(
                          'Permanent (No Expiry)',
                          style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.deepBlue),
                        ),
                      )
                    else
                      DocumentExpiryBadge(
                        status: doc.expiryStatus,
                        daysUntilExpiry: doc.daysUntilExpiry,
                      ),
                  ],
                ),
                const SizedBox(height: 6),

                // Vehicle & Cert #
                Wrap(
                  spacing: 16,
                  runSpacing: 4,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.directions_car_rounded, size: 14, color: AppColors.corporateBlue),
                        const SizedBox(width: 4),
                        Text(
                          'Vehicle: ${doc.vehicleNumber ?? 'ID #${doc.vehicleId}'}',
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.charcoal),
                        ),
                      ],
                    ),
                    if (doc.documentNumber != null && doc.documentNumber!.isNotEmpty)
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.tag_rounded, size: 14, color: AppColors.charcoalSecondary),
                          const SizedBox(width: 4),
                          Text(
                            'Cert #: ${doc.documentNumber!}',
                            style: const TextStyle(fontSize: 12, color: AppColors.charcoalSecondary),
                          ),
                        ],
                      ),
                  ],
                ),
                const SizedBox(height: 8),

                // --- ORDER: RENEW DATE DIV FIRST, EXPIRE DATE DIV SECOND ---
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: AppColors.softGray,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Wrap(
                    spacing: 20,
                    runSpacing: 6,
                    children: [
                      // 1. RENEW DATE (COMES FIRST)
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.update_rounded, size: 15, color: AppColors.corporateBlue),
                          const SizedBox(width: 6),
                          Text(
                            doc.isPermanentRegistration ? 'Registration Date: ' : 'Renewed / Issued: ',
                            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.charcoal),
                          ),
                          Text(
                            doc.renewDate != null
                                ? doc.renewDate!.toIso8601String().substring(0, 10)
                                : (doc.issueDate != null ? doc.issueDate!.toIso8601String().substring(0, 10) : 'N/A'),
                            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.deepBlue),
                          ),
                        ],
                      ),

                      // 2. EXPIRE DATE (COMES SECOND)
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            doc.isPermanentRegistration ? Icons.all_inclusive_rounded : Icons.event_busy_rounded,
                            size: 15,
                            color: doc.isPermanentRegistration
                                ? AppColors.green
                                : (doc.isExpired ? AppColors.red : (doc.isExpiringSoon ? AppColors.amber : AppColors.charcoalSecondary)),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            doc.isPermanentRegistration ? 'Validity: ' : 'Expiry Date: ',
                            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.charcoal),
                          ),
                          Text(
                            doc.isPermanentRegistration
                                ? 'Permanent (Vehicle Lifespan)'
                                : (doc.expiryDate != null ? doc.expiryDate!.toIso8601String().substring(0, 10) : 'None'),
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: doc.isPermanentRegistration
                                  ? AppColors.green
                                  : (doc.isExpired ? AppColors.red : (doc.isExpiringSoon ? AppColors.amber : AppColors.charcoal)),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                if (doc.notes != null && doc.notes!.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(
                    'Notes: ${doc.notes!}',
                    style: const TextStyle(fontSize: 11, fontStyle: FontStyle.italic, color: AppColors.charcoalMuted),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 16),

          // File Link Source Badge & Actions
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              // Cloud source badge
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: isGoogleDrive
                      ? const Color(0xFFE8F0FE)
                      : (isCloudStorage ? const Color(0xFFE6F4EA) : AppColors.softGray),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      isGoogleDrive ? Icons.cloud_outlined : Icons.link_rounded,
                      size: 12,
                      color: isGoogleDrive ? const Color(0xFF1A73E8) : AppColors.charcoalSecondary,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      isGoogleDrive ? 'Google Drive' : (isCloudStorage ? 'Cloud Storage' : 'External Link'),
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: isGoogleDrive ? const Color(0xFF1A73E8) : AppColors.charcoalSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    icon: const Icon(Icons.open_in_new_rounded, size: 18, color: AppColors.corporateBlue),
                    tooltip: 'View & Edit Document',
                    onPressed: () => FleetModals.showDocument(context, doc),
                  ),
                  IconButton(
                    icon: const Icon(Icons.delete_outline_rounded, size: 18, color: AppColors.red),
                    tooltip: 'Delete Document',
                    onPressed: () async {
                      final confirm = await showDialog<bool>(
                        context: context,
                        builder: (ctx) => AlertDialog(
                          title: const Text('Delete Document'),
                          content: Text('Are you sure you want to delete ${doc.documentType} (${doc.documentNumber ?? ''}) for vehicle ${doc.vehicleNumber ?? ''}?'),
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
                      if (confirm == true) {
                        await state.deleteVehicleDocument(doc.vehicleId, doc.id);
                      }
                    },
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    ),
    );
  }

  Widget _buildEmptyState(VmsState state) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 40),
        child: Column(
          children: [
            const Icon(Icons.folder_open_rounded, size: 54, color: AppColors.charcoalMuted),
            const SizedBox(height: 12),
            const Text(
              'No documents found matching the selected filters.',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.charcoal),
            ),
            const SizedBox(height: 6),
            const Text(
              'Try adjusting your search query, compliance status, or upload a new file.',
              style: TextStyle(fontSize: 12, color: AppColors.charcoalSecondary),
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: () => FleetModals.showDocument(
                context,
                null,
                presetVehicleId: _selectedVehicleId != 'ALL' ? _selectedVehicleId : null,
              ),
              icon: const Icon(Icons.add_rounded, size: 16),
              label: const Text('Upload Document Now'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.corporateBlue,
                foregroundColor: AppColors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
