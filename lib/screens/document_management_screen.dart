import 'package:flutter/material.dart';
import '../models/vehicle_document.dart';
import '../state/vms_state.dart';
import '../theme/app_colors.dart';
import 'package:flutter/services.dart';
import '../widgets/document_expiry_badge.dart';
import '../widgets/fleet_kpi_bar.dart';
import '../widgets/fleet_modals.dart';
import '../widgets/searchable_vehicle_dropdown.dart';
import '../widgets/skeleton_loader.dart';

/// Fleet Document Management Screen standardized with:
/// - Dedicated `/api/documents/summary` analytics cards
/// - Unified search, filter, table, and server-side pagination layout
/// - Top-right Upload Document action in AppShell header
class DocumentManagementScreen extends StatefulWidget {
  const DocumentManagementScreen({super.key});

  @override
  State<DocumentManagementScreen> createState() => _DocumentManagementScreenState();
}

class _DocumentManagementScreenState extends State<DocumentManagementScreen> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        final state = VmsScope.of(context);
        _searchController.text = state.docSearchQuery;
        state.fetchAllDocuments();
        state.fetchDocumentSummary();
        if (state.allVehicles.isEmpty) {
          state.fetchAllVehiclesRaw();
        }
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
    final docs = state.paginatedDocuments;
    final summary = state.documentSummary;
    final screenWidth = MediaQuery.of(context).size.width;
    final isCompact = screenWidth < 900;

    return RefreshIndicator(
      color: AppColors.corporateBlue,
      onRefresh: () async {
        await Future.wait([
          state.fetchAllDocuments(),
          state.fetchDocumentSummary(),
        ]);
      },
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.symmetric(horizontal: isCompact ? 16 : 28, vertical: 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Dedicated API KPI Summary Cards
            FleetKpiBar(
              items: [
                KpiMetricItem(
                  label: 'Total Documents',
                  value: summary.totalDocuments.toString(),
                  icon: Icons.folder_shared_rounded,
                  color: AppColors.deepBlue,
                ),
                KpiMetricItem(
                  label: 'Expired Documents',
                  value: summary.expiredDocuments.toString(),
                  icon: Icons.cancel_outlined,
                  color: AppColors.red,
                  hasDot: summary.expiredDocuments > 0,
                  backgroundColor: summary.expiredDocuments > 0 ? AppColors.redBackground : null,
                  borderColor: summary.expiredDocuments > 0 ? AppColors.redBorder : null,
                ),
                KpiMetricItem(
                  label: 'Expiring Soon (<30d)',
                  value: summary.expiringSoonDocuments.toString(),
                  icon: Icons.watch_later_outlined,
                  color: AppColors.amber,
                  hasDot: summary.expiringSoonDocuments > 0,
                  backgroundColor: summary.expiringSoonDocuments > 0 ? AppColors.amberBackground : null,
                  borderColor: summary.expiringSoonDocuments > 0 ? AppColors.amberBorder : null,
                ),
                KpiMetricItem(
                  label: 'Active & Valid',
                  value: summary.validDocuments.toString(),
                  icon: Icons.check_circle_outline_rounded,
                  color: AppColors.green,
                  hasDot: true,
                ),
                KpiMetricItem(
                  label: 'Permanent Docs',
                  value: summary.permanentDocuments.toString(),
                  icon: Icons.verified_user_outlined,
                  color: AppColors.corporateBlue,
                ),
              ],
            ),
            const SizedBox(height: 20),

            // Search & Filters Toolbar (Matching Vehicles, Drivers, Maintenance)
            _buildFilterBar(state, isCompact),
            const SizedBox(height: 16),

            // Documents Data Table & Server-Side Pagination
            if (state.isLoadingDocuments)
              const TableSkeletonLoader(rows: 6, columns: 6)
            else if (state.documentsError != null)
              _buildErrorState(state)
            else if (docs.isEmpty)
              _buildEmptyState(state)
            else ...[
              LayoutBuilder(
                builder: (context, constraints) {
                  const double minTableWidth = 740;
                  final double tableWidth = constraints.maxWidth > minTableWidth
                      ? constraints.maxWidth
                      : minTableWidth;
                  return SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: SizedBox(
                      width: tableWidth,
                      child: _buildDocumentsTable(context, state, docs),
                    ),
                  );
                },
              ),
              const SizedBox(height: 16),
              ServerPaginationBar(
                entityLabel: 'documents',
                currentPage: state.docCurrentPage,
                totalPages: state.docTotalPages,
                pageSize: state.docPageSize,
                totalElements: state.totalDocsCount,
                onPageChanged: state.setDocumentPage,
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildFilterBar(VmsState state, bool isCompact) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      child: Wrap(
        spacing: 12,
        runSpacing: 12,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          SizedBox(
            width: isCompact ? double.infinity : 270,
            child: TextField(
              controller: _searchController,
              onChanged: (val) => state.setDocumentSearchQuery(val),
              decoration: InputDecoration(
                hintText: 'Search Vehicle #, Ref #, Notes...',
                prefixIcon: const Icon(Icons.search_rounded, size: 18, color: AppColors.charcoalMuted),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear_rounded, size: 16),
                        onPressed: () {
                          _searchController.clear();
                          state.setDocumentSearchQuery('');
                        },
                      )
                    : null,
                contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(6),
                  borderSide: const BorderSide(color: AppColors.border),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(6),
                  borderSide: const BorderSide(color: AppColors.border),
                ),
              ),
            ),
          ),
          SizedBox(
            width: 195,
            child: DropdownButtonFormField<String>(
              isExpanded: true,
              value: state.docTypeFilter,
              decoration: const InputDecoration(
                labelText: 'Document Type',
                contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              ),
              items: [
                const DropdownMenuItem(value: 'ALL', child: Text('All Document Types')),
                ...VehicleDocument.standardTypes.map(
                  (t) => DropdownMenuItem(
                    value: t,
                    child: Text(VehicleDocument.formatDocumentType(t), overflow: TextOverflow.ellipsis),
                  ),
                ),
              ],
              onChanged: (val) => state.setDocumentTypeFilter(val ?? 'ALL'),
            ),
          ),
          SizedBox(
            width: 175,
            child: DropdownButtonFormField<String>(
              isExpanded: true,
              value: state.docStatusFilter,
              decoration: const InputDecoration(
                labelText: 'Compliance Status',
                contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              ),
              items: const [
                DropdownMenuItem(value: 'ALL', child: Text('All Statuses')),
                DropdownMenuItem(value: 'EXPIRED', child: Text('Expired')),
                DropdownMenuItem(value: 'EXPIRING_SOON', child: Text('Expiring Soon')),
                DropdownMenuItem(value: 'VALID', child: Text('Valid')),
                DropdownMenuItem(value: 'PERMANENT', child: Text('Permanent')),
              ],
              onChanged: (val) => state.setDocumentStatusFilter(val ?? 'ALL'),
            ),
          ),
          SizedBox(
            width: isCompact ? double.infinity : 250,
            child: SearchableVehicleDropdown(
              selectedVehicleId: state.docVehicleFilter,
              labelText: 'Vehicle Filter',
              hintText: 'All Fleet Vehicles',
              allowAll: true,
              allLabel: 'All Vehicles',
              onChanged: (val) => state.setDocumentVehicleFilter(val ?? 'ALL'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState(VmsState state) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.redBackground,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.redBorder),
      ),
      child: Column(
        children: [
          const Icon(Icons.error_outline_rounded, size: 36, color: AppColors.red),
          const SizedBox(height: 8),
          Text(state.documentsError!, style: const TextStyle(fontWeight: FontWeight.w600, color: AppColors.red)),
          const SizedBox(height: 12),
          ElevatedButton(
            onPressed: () => state.fetchAllDocuments(),
            child: const Text('Retry Connection'),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(VmsState state) {
    final hasFilters = state.docSearchQuery.isNotEmpty ||
        state.docTypeFilter != 'ALL' ||
        state.docStatusFilter != 'ALL' ||
        state.docVehicleFilter != 'ALL';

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
            const Icon(Icons.folder_open_rounded, size: 52, color: AppColors.charcoalMuted),
            const SizedBox(height: 14),
            const Text(
              'No documents found matching your active search or filters.',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: AppColors.charcoal),
            ),
            if (hasFilters) ...[
              const SizedBox(height: 10),
              TextButton(
                onPressed: () {
                  _searchController.clear();
                  state.resetDocumentFilters();
                },
                child: const Text('Reset All Filters'),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildDocumentsTable(BuildContext context, VmsState state, List<VehicleDocument> docs) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header Row
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: const BoxDecoration(
              color: Color(0xFFF9FAFB),
              borderRadius: BorderRadius.vertical(top: Radius.circular(10)),
              border: Border(bottom: BorderSide(color: AppColors.border)),
            ),
            child: Row(
              children: [
                Expanded(
                  flex: 2,
                  child: SortableColumnHeader(
                    label: 'VEHICLE #',
                    isSelected: state.docSortBy == 'vehicle.vehicleNumber',
                    ascending: state.docSortAscending,
                    onTap: () => state.setDocumentSorting('vehicle.vehicleNumber'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  flex: 3,
                  child: SortableColumnHeader(
                    label: 'DOCUMENT & REF #',
                    isSelected: state.docSortBy == 'documentType',
                    ascending: state.docSortAscending,
                    onTap: () => state.setDocumentSorting('documentType'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  flex: 2,
                  child: SortableColumnHeader(
                    label: 'ISSUE / RENEW',
                    isSelected: state.docSortBy == 'renewDate',
                    ascending: state.docSortAscending,
                    onTap: () => state.setDocumentSorting('renewDate'),
                  ),
                ),
                const SizedBox(width: 8),
                SizedBox(
                  width: 105,
                  child: SortableColumnHeader(
                    label: 'EXPIRY',
                    isSelected: state.docSortBy == 'expiryDate',
                    ascending: state.docSortAscending,
                    onTap: () => state.setDocumentSorting('expiryDate'),
                  ),
                ),
                const SizedBox(width: 8),
                const SizedBox(
                  width: 125,
                  child: Text(
                    'COMPLIANCE',
                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.charcoalSecondary),
                  ),
                ),
                const SizedBox(width: 68, child: Text('', textAlign: TextAlign.right)),
              ],
            ),
          ),

          // Rows (Tap opens unified View & Edit Modal)
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: docs.length,
            separatorBuilder: (_, __) => const Divider(height: 1, color: AppColors.border),
            itemBuilder: (context, idx) {
              final doc = docs[idx];
              return InkWell(
                onTap: () => FleetModals.showDocument(context, doc),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                  child: Row(
                    children: [
                      // Vehicle #
                      Expanded(
                        flex: 2,
                        child: Text(
                          doc.vehicleNumber ?? '#${doc.vehicleId}',
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: AppColors.deepBlue),
                        ),
                      ),
                      const SizedBox(width: 8),

                      // Document Type & Ref #
                      Expanded(
                        flex: 3,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              VehicleDocument.formatDocumentType(doc.documentType),
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.charcoal),
                            ),
                            if (doc.documentNumber != null && doc.documentNumber!.isNotEmpty)
                              Text(
                                'Ref: ${doc.documentNumber}',
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 11, color: AppColors.charcoalSecondary),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),

                      // Issue & Renew Dates
                      Expanded(
                        flex: 2,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Issued: ${doc.issueDate != null ? doc.issueDate!.toIso8601String().substring(0, 10) : '—'}',
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 11, color: AppColors.charcoalSecondary),
                            ),
                            if (!doc.isPermanentRegistration)
                              Text(
                                'Renewed: ${doc.renewDate != null ? doc.renewDate!.toIso8601String().substring(0, 10) : '—'}',
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 11, color: AppColors.charcoalSecondary),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),

                      // Expiry Date
                      SizedBox(
                        width: 105,
                        child: Text(
                          doc.isPermanentRegistration
                              ? 'Permanent'
                              : (doc.expiryDate != null ? doc.expiryDate!.toIso8601String().substring(0, 10) : '—'),
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: doc.isExpired
                                ? AppColors.red
                                : (doc.isExpiringSoon ? AppColors.amber : AppColors.charcoal),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),

                      // Status Badge
                      SizedBox(
                        width: 125,
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: doc.isPermanentRegistration
                              ? Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFEFF6FF),
                                    borderRadius: BorderRadius.circular(6),
                                    border: Border.all(color: const Color(0xFFBFDBFE)),
                                  ),
                                  child: const Text(
                                    'PERMANENT',
                                    style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: AppColors.deepBlue),
                                  ),
                                )
                              : DocumentExpiryBadge(
                                  status: doc.expiryStatus,
                                  daysUntilExpiry: doc.daysUntilExpiry,
                                ),
                        ),
                      ),

                      // Trailing Link Copy + Delete Actions
                      SizedBox(
                        width: 68,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            if (doc.fileUrl.isNotEmpty)
                              IconButton(
                                tooltip: 'Copy File Link',
                                icon: const Icon(Icons.link_rounded, size: 17, color: AppColors.deepBlue),
                                padding: EdgeInsets.zero,
                                constraints: const BoxConstraints(minWidth: 30, minHeight: 30),
                                onPressed: () {
                                  Clipboard.setData(ClipboardData(text: doc.fileUrl));
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(content: Text('Document link copied')),
                                  );
                                },
                              ),
                            IconButton(
                              tooltip: 'Delete',
                              icon: const Icon(Icons.delete_outline_rounded, size: 18, color: AppColors.red),
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(minWidth: 30, minHeight: 30),
                              onPressed: () => _confirmDeleteDocument(context, state, doc),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Future<void> _confirmDeleteDocument(BuildContext context, VmsState state, VehicleDocument doc) async {
    final messenger = ScaffoldMessenger.of(context);
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Document'),
        content: Text(
          'Delete ${VehicleDocument.formatDocumentType(doc.documentType)} (${doc.documentNumber ?? 'No Ref'}) for ${doc.vehicleNumber ?? 'vehicle'}?',
        ),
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
      if (mounted) {
        messenger.showSnackBar(
          const SnackBar(content: Text('Document removed')),
        );
      }
    }
  }
}
