import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/driver.dart';
import '../models/maintenance_record.dart';
import '../models/vehicle.dart';
import '../models/vehicle_document.dart';
import '../state/vms_state.dart';
import '../theme/app_colors.dart';
import 'skeleton_loader.dart';
import 'status_badge.dart';
import 'unified_details_modal.dart';

/// Shared DRY modal entry points for all fleet entities built on top of [UnifiedRecordModal].
class FleetModals {
  const FleetModals._();

  static Future<R?> _showScopedModal<R>(
    BuildContext context,
    Widget Function(BuildContext ctx, VmsState state, StateSetter setModalState) builder,
  ) {
    final state = VmsScope.of(context);
    return showDialog<R>(
      context: context,
      barrierDismissible: true,
      builder: (_) => VmsScope(
        state: state,
        child: AnimatedBuilder(
          animation: state,
          builder: (_, __) => StatefulBuilder(
            builder: (modalCtx, setModalState) => builder(modalCtx, state, setModalState),
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 1. VEHICLE MODAL (View/Edit + Driver Assignment + Documents & Maintenance Tabs)
  // ---------------------------------------------------------------------------
  static Future<void> showVehicle(BuildContext context, Vehicle vehicle) {
    Vehicle current = vehicle;
    bool initialized = false;
    bool isAssigningDriver = false;

    return _showScopedModal<void>(context, (ctx, state, setModalState) {
          if (!initialized) {
            initialized = true;
            WidgetsBinding.instance.addPostFrameCallback((_) {
              state.fetchDocumentsForVehicle(current.id);
              state.fetchMaintenanceForVehicle(current.id);
              if (state.drivers.isEmpty) {
                state.fetchAvailableDrivers();
              }
            });
          }

          // Keep `current` synchronized with latest list item when e.g. driver assigned or doc added
          final matched = [...state.paginatedVehicles, ...state.allVehicles]
              .where((v) => v.id == current.id)
              .toList();
          if (matched.isNotEmpty) {
            current = matched.first;
          }

          return UnifiedRecordModal(
            title: current.vehicleNumber,
            subtitle: '${current.brand} ${current.model} · ${current.company}',
            icon: Icons.directions_car_filled_rounded,
            statusBadge: StatusBadge(status: current.status),
            fieldsBuilder: (_) => [
              ModalField(
                key: 'vehicleNumber',
                label: 'Vehicle Number',
                value: current.vehicleNumber,
                required: true,
                uppercase: true,
              ),
              ModalField(
                key: 'company',
                label: 'Company',
                type: ModalFieldType.dropdown,
                value: current.company,
                options: _withExisting(Vehicle.standardCompanies, current.company),
                required: true,
              ),
              ModalField(
                key: 'type',
                label: 'Vehicle Type',
                type: ModalFieldType.dropdown,
                value: current.type,
                options: _withExisting(Vehicle.standardTypes, current.type),
                required: true,
              ),
              ModalField(
                key: 'status',
                label: 'Operational Status',
                type: ModalFieldType.dropdown,
                value: current.status,
                options: _withExisting(Vehicle.standardStatuses, current.status),
                required: true,
              ),
              ModalField(
                key: 'brand',
                label: 'Brand',
                value: current.brand,
                required: true,
              ),
              ModalField(
                key: 'model',
                label: 'Model',
                value: current.model,
                required: true,
              ),
              ModalField(
                key: 'createdAt',
                label: 'Registered On',
                value: _formatDate(current.createdAt),
                visibleInEdit: false,
              ),
            ],
            onSave: (values, _) async {
              final updated = current.copyWith(
                vehicleNumber: (values['vehicleNumber'] ?? '').toString().toUpperCase(),
                company: (values['company'] ?? current.company).toString(),
                type: (values['type'] ?? current.type).toString(),
                status: (values['status'] ?? current.status).toString(),
                brand: (values['brand'] ?? current.brand).toString(),
                model: (values['model'] ?? current.model).toString(),
              );
              final saved = await state.updateVehicle(updated);
              setModalState(() => current = saved);
              return 'Vehicle ${saved.vehicleNumber} updated';
            },
            viewExtraSection: (context) => _VehicleDriverAssignmentCard(
              vehicle: current,
              isBusy: isAssigningDriver,
              onAssign: (driverId) async {
                setModalState(() => isAssigningDriver = true);
                try {
                  final updated = await state.assignDriver(current.id, driverId);
                  if (context.mounted) {
                    setModalState(() => current = updated);
                  }
                } finally {
                  if (context.mounted) {
                    setModalState(() => isAssigningDriver = false);
                  }
                }
              },
              onUnassign: () async {
                setModalState(() => isAssigningDriver = true);
                try {
                  final updated = await state.unassignDriver(current.id);
                  if (context.mounted) {
                    setModalState(() => current = updated);
                  }
                } finally {
                  if (context.mounted) {
                    setModalState(() => isAssigningDriver = false);
                  }
                }
              },
            ),
            subTabs: [
              ModalTab(
                label: 'Docs (${state.currentVehicleDocuments.length})',
                icon: Icons.description_outlined,
                builder: (tabCtx) => _buildVehicleDocumentsTab(tabCtx, state, current),
              ),
              ModalTab(
                label: 'Service (${state.currentVehicleMaintenance.length})',
                icon: Icons.build_outlined,
                builder: (tabCtx) => _buildVehicleMaintenanceTab(tabCtx, state, current),
              ),
            ],
          );
    });
  }

  // ---------------------------------------------------------------------------
  // 2. DRIVER MODAL (View / Edit / Create)
  // ---------------------------------------------------------------------------
  static Future<bool?> showDriver(BuildContext context, Driver? driver) {
    Driver? current = driver;
    final isCreate = current == null;

    return _showScopedModal<bool>(context, (ctx, state, setModalState) {
          final d = current;

          return UnifiedRecordModal(
            title: isCreate ? 'Register Driver' : d!.name,
            subtitle: isCreate
                ? 'Add driver details, license dates, and optional file'
                : 'License ${d!.licenseNumber}${d.assignedVehicleNumber != null ? ' · ${d.assignedVehicleNumber}' : ''}',
            icon: Icons.badge_outlined,
            statusBadge: isCreate ? null : _driverStatusBadge(d!.status),
            isCreateMode: isCreate,
            createButtonLabel: 'Register Driver',
            fieldsBuilder: (_) => [
              ModalField(
                key: 'name',
                label: 'Full Name',
                value: d?.name ?? '',
                required: true,
              ),
              ModalField(
                key: 'phone',
                label: 'Phone Number',
                value: d?.phone ?? '',
                required: true,
                hint: '+880 1XXX-XXXXXX',
              ),
              ModalField(
                key: 'licenseNumber',
                label: 'License Number',
                value: d?.licenseNumber ?? '',
                required: true,
                uppercase: true,
              ),
              ModalField(
                key: 'status',
                label: 'Driver Status',
                type: ModalFieldType.dropdown,
                value: d?.status ?? 'ACTIVE',
                options: _withExisting(Driver.standardStatuses, d?.status),
                optionLabelFormatter: _formatEnumLabel,
                required: true,
              ),
              ModalField(
                key: 'licenseRenewDate',
                label: 'Issue / Renew Date',
                type: ModalFieldType.date,
                value: d?.licenseRenewDate,
              ),
              ModalField(
                key: 'licenseExpiryDate',
                label: 'License Expiry Date',
                type: ModalFieldType.date,
                value: d?.licenseExpiryDate,
                valueColor: d?.isLicenseExpired == true
                    ? AppColors.red
                    : (d?.isLicenseExpiringSoon == true ? AppColors.amber : null),
              ),
              ModalField(
                key: 'assignedVehicleId',
                label: 'Assigned Vehicle',
                type: ModalFieldType.vehiclePicker,
                value: d?.assignedVehicleId,
                displayValue: d?.assignedVehicleNumber ?? 'Unassigned',
              ),
              ModalField(
                key: 'email',
                label: 'Email Address',
                value: d?.email ?? '',
                hint: 'driver@starkgroup.com',
              ),
              ModalField(
                key: 'documentUrl',
                label: 'License File / Document URL',
                type: ModalFieldType.fileOrUrl,
                value: d?.documentUrl ?? '',
              ),
            ],
            onSave: (values, file) async {
              final renew = values['licenseRenewDate'] as DateTime?;
              final expiry = values['licenseExpiryDate'] as DateTime?;
              _validateDateOrder(renew, expiry, 'License Expiry Date', 'Issue / Renew Date');

              final rawVehicleId = values['assignedVehicleId']?.toString().trim();
              final emailText = (values['email'] ?? '').toString().trim();
              final urlText = (values['documentUrl'] ?? '').toString().trim();

              final payload = Driver(
                id: d?.id ?? '',
                name: (values['name'] ?? '').toString(),
                phone: (values['phone'] ?? '').toString(),
                licenseNumber: (values['licenseNumber'] ?? '').toString().toUpperCase(),
                status: (values['status'] ?? 'ACTIVE').toString(),
                licenseRenewDate: renew,
                licenseExpiryDate: expiry,
                email: emailText.isEmpty ? null : emailText,
                documentUrl: file != null ? d?.documentUrl : (urlText.isEmpty ? null : urlText),
                assignedVehicleId: (rawVehicleId == null || rawVehicleId.isEmpty) ? null : rawVehicleId,
                createdAt: d?.createdAt ?? DateTime.now(),
              );

              if (isCreate) {
                final created = await state.addDriver(
                  payload,
                  fileBytes: file?.bytes,
                  fileName: file?.name,
                );
                return 'Driver ${created.name} registered';
              } else {
                final saved = await state.updateDriver(
                  payload,
                  fileBytes: file?.bytes,
                  fileName: file?.name,
                );
                setModalState(() => current = saved);
                return 'Driver ${saved.name} updated';
              }
            },
            viewExtraSection: (!isCreate && d!.documentUrl != null && d.documentUrl!.isNotEmpty)
                ? (c) => _DocumentLinkRow(url: d.documentUrl!, label: 'License Document')
                : null,
          );
    });
  }

  // ---------------------------------------------------------------------------
  // 3. MAINTENANCE MODAL (View / Edit / Create)
  // ---------------------------------------------------------------------------
  static Future<bool?> showMaintenance(
    BuildContext context,
    MaintenanceRecord? record, {
    String? presetVehicleId,
  }) {
    MaintenanceRecord? current = record;
    final isCreate = current == null;

    return _showScopedModal<bool>(context, (ctx, state, setModalState) {
          final m = current;
          final effectiveVehicleId = m?.vehicleId ?? presetVehicleId;

          return UnifiedRecordModal(
            title: isCreate ? 'Log Maintenance' : m!.maintenanceType,
            subtitle: isCreate
                ? 'Schedule or record vehicle workshop service'
                : '${m!.vehicleNumber ?? 'Vehicle'} · \$${m.cost.toStringAsFixed(2)}',
            icon: Icons.build_outlined,
            statusBadge: isCreate ? null : _maintStatusBadge(m!.status),
            isCreateMode: isCreate,
            createButtonLabel: 'Save Service Log',
            fieldsBuilder: (_) => [
              if (isCreate)
                ModalField(
                  key: 'vehicleId',
                  label: 'Vehicle',
                  type: ModalFieldType.vehiclePicker,
                  value: effectiveVehicleId,
                  required: true,
                )
              else
                ModalField(
                  key: 'vehicleNumber',
                  label: 'Vehicle',
                  value: m!.vehicleNumber ?? m.vehicleId,
                  readOnlyInEdit: true,
                ),
              ModalField(
                key: 'maintenanceType',
                label: 'Service Type',
                type: ModalFieldType.dropdown,
                value: m?.maintenanceType ?? MaintenanceRecord.standardTypes.first,
                options: _withExisting(MaintenanceRecord.standardTypes, m?.maintenanceType),
                required: true,
              ),
              ModalField(
                key: 'status',
                label: 'Service Status',
                type: ModalFieldType.dropdown,
                value: m?.status ?? 'COMPLETED',
                options: _withExisting(MaintenanceRecord.standardStatuses, m?.status),
                optionLabelFormatter: _formatEnumLabel,
                required: true,
              ),
              ModalField(
                key: 'serviceDate',
                label: 'Service Date',
                type: ModalFieldType.date,
                value: m?.serviceDate ?? DateTime.now(),
                required: true,
              ),
              ModalField(
                key: 'cost',
                label: 'Cost',
                type: ModalFieldType.number,
                value: m != null ? m.cost.toStringAsFixed(2) : '',
                prefixText: '\$ ',
                required: true,
              ),
              ModalField(
                key: 'workshopVendor',
                label: 'Workshop / Vendor',
                value: m?.workshopVendor ?? '',
                required: true,
              ),
              ModalField(
                key: 'notes',
                label: 'Technician Notes',
                type: ModalFieldType.multiline,
                value: m?.notes ?? '',
              ),
            ],
            onSave: (values, _) async {
              final targetVehicleId = isCreate
                  ? values['vehicleId']?.toString().trim()
                  : m!.vehicleId;
              if (targetVehicleId == null || targetVehicleId.isEmpty) {
                throw Exception('Please select a vehicle.');
              }
              final serviceDate = values['serviceDate'] as DateTime?;
              if (serviceDate == null) {
                throw Exception('Please select a service date.');
              }
              final parsedCost = double.tryParse((values['cost'] ?? '0').toString()) ?? 0.0;
              final notesText = (values['notes'] ?? '').toString().trim();

              final payload = MaintenanceRecord(
                id: m?.id ?? '',
                vehicleId: targetVehicleId,
                vehicleNumber: m?.vehicleNumber,
                serviceDate: serviceDate,
                maintenanceType: (values['maintenanceType'] ?? MaintenanceRecord.standardTypes.first).toString(),
                cost: parsedCost,
                workshopVendor: (values['workshopVendor'] ?? '').toString(),
                status: (values['status'] ?? 'COMPLETED').toString(),
                notes: notesText.isEmpty ? null : notesText,
                createdAt: m?.createdAt ?? DateTime.now(),
              );

              if (isCreate) {
                await state.addMaintenanceRecord(targetVehicleId, payload);
                return 'Maintenance log saved';
              } else {
                final saved = await state.updateMaintenanceRecord(m!.id, payload);
                setModalState(() => current = saved);
                return 'Maintenance record updated';
              }
            },
          );
    });
  }

  // ---------------------------------------------------------------------------
  // 4. DOCUMENT MODAL (View / Edit / Create)
  // ---------------------------------------------------------------------------
  static Future<bool?> showDocument(
    BuildContext context,
    VehicleDocument? document, {
    String? presetVehicleId,
  }) {
    VehicleDocument? current = document;
    final isCreate = current == null;

    return _showScopedModal<bool>(context, (ctx, state, setModalState) {
          final doc = current;
          final effectiveVehicleId = doc?.vehicleId ?? presetVehicleId;

          return UnifiedRecordModal(
            title: isCreate
                ? 'Upload Document'
                : VehicleDocument.formatDocumentType(doc!.documentType),
            subtitle: isCreate
                ? 'Upload vehicle document or attach cloud link'
                : '${doc!.vehicleNumber ?? 'Vehicle'} · ${doc.documentNumber ?? 'No Ref #'}',
            icon: Icons.description_outlined,
            statusBadge: isCreate ? null : _docStatusBadge(doc!),
            isCreateMode: isCreate,
            createButtonLabel: 'Upload Document',
            fieldsBuilder: (draft) {
              final activeType = (draft['documentType'] ?? doc?.documentType ?? 'REGISTRATION')
                  .toString()
                  .toUpperCase();
              final isPermanent = activeType == 'REGISTRATION';
              final requiresDates = activeType == 'TAX_TOKEN' ||
                  activeType == 'INSURANCE' ||
                  activeType == 'FITNESS_CERTIFICATE';

              return [
                if (isCreate)
                  ModalField(
                    key: 'vehicleId',
                    label: 'Vehicle',
                    type: ModalFieldType.vehiclePicker,
                    value: effectiveVehicleId,
                    required: true,
                  )
                else
                  ModalField(
                    key: 'vehicleNumber',
                    label: 'Vehicle',
                    value: doc!.vehicleNumber ?? doc.vehicleId,
                    readOnlyInEdit: true,
                  ),
                ModalField(
                  key: 'documentType',
                  label: 'Document Category',
                  type: ModalFieldType.dropdown,
                  value: doc?.documentType ?? 'REGISTRATION',
                  options: _withExisting(VehicleDocument.standardTypes, doc?.documentType),
                  optionLabelFormatter: VehicleDocument.formatDocumentType,
                  required: true,
                ),
                ModalField(
                  key: 'documentNumber',
                  label: 'Document Reference #',
                  value: doc?.documentNumber ?? '',
                  uppercase: true,
                ),
                ModalField(
                  key: 'issueDate',
                  label: 'Issue Date',
                  type: ModalFieldType.date,
                  value: doc?.issueDate,
                ),
                ModalField(
                  key: 'renewDate',
                  label: 'Renew Date',
                  type: ModalFieldType.date,
                  value: doc?.renewDate,
                  required: requiresDates,
                  visibleInView: !isPermanent,
                  visibleInEdit: !isPermanent,
                ),
                ModalField(
                  key: 'expiryDate',
                  label: 'Expiry Date',
                  type: ModalFieldType.date,
                  value: doc?.expiryDate,
                  required: requiresDates,
                  visibleInView: !isPermanent,
                  visibleInEdit: !isPermanent,
                  valueColor: doc?.isExpired == true
                      ? AppColors.red
                      : (doc?.isExpiringSoon == true ? AppColors.amber : null),
                ),
                ModalField(
                  key: 'notes',
                  label: 'Notes',
                  type: ModalFieldType.multiline,
                  value: doc?.notes ?? '',
                ),
                ModalField(
                  key: 'fileUrl',
                  label: 'Document File / Cloud URL',
                  type: ModalFieldType.fileOrUrl,
                  value: doc?.fileUrl ?? '',
                ),
              ];
            },
            onSave: (values, file) async {
              final targetVehicleId = isCreate
                  ? values['vehicleId']?.toString().trim()
                  : doc!.vehicleId;
              if (targetVehicleId == null || targetVehicleId.isEmpty) {
                throw Exception('Please select a vehicle.');
              }

              final docType = (values['documentType'] ?? 'REGISTRATION').toString().toUpperCase();
              final isPermanent = docType == 'REGISTRATION';
              final requiresDates = docType == 'TAX_TOKEN' ||
                  docType == 'INSURANCE' ||
                  docType == 'FITNESS_CERTIFICATE';

              final issueDate = values['issueDate'] as DateTime?;
              final renewDate = isPermanent ? null : values['renewDate'] as DateTime?;
              final expiryDate = isPermanent ? null : values['expiryDate'] as DateTime?;

              if (requiresDates && (renewDate == null || expiryDate == null)) {
                throw Exception('${VehicleDocument.formatDocumentType(docType)} requires both Renew Date and Expiry Date.');
              }
              _validateDateOrder(renewDate, expiryDate, 'Expiry Date', 'Renew Date');

              final urlText = (values['fileUrl'] ?? '').toString().trim();
              if (isCreate && file == null && urlText.isEmpty) {
                throw Exception('Please upload a file or enter a Document URL.');
              }

              final docNum = (values['documentNumber'] ?? '').toString().trim();
              final notesText = (values['notes'] ?? '').toString().trim();

              if (isCreate) {
                await state.uploadVehicleDocument(
                  vehicleId: targetVehicleId,
                  documentType: docType,
                  documentNumber: docNum.isEmpty ? null : docNum,
                  issueDate: issueDate,
                  renewDate: renewDate,
                  expiryDate: expiryDate,
                  notes: notesText.isEmpty ? null : notesText,
                  fileUrl: file != null ? null : urlText,
                  fileBytes: file?.bytes,
                  fileName: file?.name,
                );
                return 'Document uploaded';
              } else {
                final saved = await state.updateVehicleDocument(
                  vehicleId: targetVehicleId,
                  docId: doc!.id,
                  documentType: docType,
                  documentNumber: docNum.isEmpty ? null : docNum,
                  issueDate: issueDate,
                  renewDate: renewDate,
                  expiryDate: expiryDate,
                  notes: notesText.isEmpty ? null : notesText,
                  fileUrl: file != null ? null : (urlText.isEmpty ? doc.fileUrl : urlText),
                  fileBytes: file?.bytes,
                  fileName: file?.name,
                );
                setModalState(() => current = saved);
                return 'Document updated';
              }
            },
            viewExtraSection: (!isCreate && doc!.fileUrl.isNotEmpty)
                ? (c) => _DocumentLinkRow(url: doc.fileUrl, label: 'Stored File')
                : null,
          );
    });
  }

  // ---------------------------------------------------------------------------
  // VEHICLE SUB-TABS (Minimal DRY Lists with Skeleton Loader)
  // ---------------------------------------------------------------------------
  static Widget _buildVehicleDocumentsTab(
    BuildContext context,
    VmsState state,
    Vehicle vehicle,
  ) {
    if (state.isLoadingDocuments) {
      return const ModalListSkeletonLoader(items: 3);
    }

    final docs = state.currentVehicleDocuments;
    return _SubResourceTabShell(
      headerLabel: '${docs.length} document${docs.length == 1 ? '' : 's'} attached',
      addButtonLabel: 'Add Document',
      onAdd: () => showDocument(context, null, presetVehicleId: vehicle.id),
      emptyIcon: Icons.description_outlined,
      emptyText: 'No documents uploaded for ${vehicle.vehicleNumber}.',
      itemCount: docs.length,
      itemBuilder: (ctx, idx) {
        final d = docs[idx];
        return _MinimalListTile(
          icon: Icons.description_outlined,
          title: VehicleDocument.formatDocumentType(d.documentType),
          subtitle: d.isPermanentRegistration
              ? 'Permanent · Ref ${d.documentNumber ?? '—'}'
              : 'Expires ${d.expiryDate != null ? _formatDate(d.expiryDate!) : '—'} · Ref ${d.documentNumber ?? '—'}',
          trailingBadge: _docStatusBadge(d),
          onTap: () => showDocument(ctx, d),
          onDelete: () async {
            final ok = await _confirmDelete(
              ctx,
              title: 'Delete Document',
              message: 'Remove ${VehicleDocument.formatDocumentType(d.documentType)}?',
            );
            if (ok == true) {
              await state.deleteVehicleDocument(vehicle.id, d.id);
            }
          },
        );
      },
    );
  }

  static Widget _buildVehicleMaintenanceTab(
    BuildContext context,
    VmsState state,
    Vehicle vehicle,
  ) {
    if (state.isLoadingMaintenance) {
      return const ModalListSkeletonLoader(items: 3);
    }

    final records = state.currentVehicleMaintenance;
    return _SubResourceTabShell(
      headerLabel: '${records.length} service record${records.length == 1 ? '' : 's'}',
      addButtonLabel: 'Log Service',
      onAdd: () => showMaintenance(context, null, presetVehicleId: vehicle.id),
      emptyIcon: Icons.build_outlined,
      emptyText: 'No maintenance history recorded for ${vehicle.vehicleNumber}.',
      itemCount: records.length,
      itemBuilder: (ctx, idx) {
        final m = records[idx];
        return _MinimalListTile(
          icon: Icons.build_outlined,
          title: m.maintenanceType,
          subtitle: '${_formatDate(m.serviceDate)} · ${m.workshopVendor} · \$${m.cost.toStringAsFixed(2)}',
          trailingBadge: _maintStatusBadge(m.status),
          onTap: () => showMaintenance(ctx, m),
          onDelete: () async {
            final ok = await _confirmDelete(
              ctx,
              title: 'Delete Service Record',
              message: 'Delete "${m.maintenanceType}" record?',
            );
            if (ok == true) {
              await state.deleteMaintenanceRecord(m.id);
            }
          },
        );
      },
    );
  }

  // ---------------------------------------------------------------------------
  // SHARED DRY HELPERS & BADGES
  // ---------------------------------------------------------------------------
  static List<String> _withExisting(List<String> base, String? current) {
    final trimmed = current?.trim() ?? '';
    if (trimmed.isEmpty || base.contains(trimmed)) return base;
    return [trimmed, ...base];
  }

  static void _validateDateOrder(DateTime? start, DateTime? end, String endLabel, String startLabel) {
    if (start != null && end != null && end.isBefore(start)) {
      throw Exception('$endLabel cannot be earlier than $startLabel.');
    }
  }

  static String _formatDate(DateTime d) => d.toIso8601String().substring(0, 10);

  static String _formatEnumLabel(String raw) {
    return raw
        .replaceAll('_', ' ')
        .toLowerCase()
        .split(' ')
        .map((w) => w.isEmpty ? '' : '${w[0].toUpperCase()}${w.substring(1)}')
        .join(' ');
  }

  static Widget _docStatusBadge(VehicleDocument doc) {
    if (doc.isPermanentRegistration) {
      return _pill('PERMANENT', AppColors.deepBlue, const Color(0xFFEFF6FF), const Color(0xFFBFDBFE));
    }
    if (doc.isExpired) {
      return _pill('EXPIRED', AppColors.red, AppColors.redBackground, AppColors.redBorder);
    }
    if (doc.isExpiringSoon) {
      return _pill('EXPIRING', AppColors.amber, AppColors.amberBackground, AppColors.amberBorder);
    }
    return _pill('VALID', AppColors.green, AppColors.greenBackground, AppColors.greenBorder);
  }

  static Widget _maintStatusBadge(String status) {
    switch (status.toUpperCase()) {
      case 'COMPLETED':
        return _pill('COMPLETED', AppColors.green, AppColors.greenBackground, AppColors.greenBorder);
      case 'IN_PROGRESS':
        return _pill('IN PROGRESS', AppColors.purple, AppColors.purpleBackground, AppColors.purpleBorder);
      case 'SCHEDULED':
        return _pill('SCHEDULED', AppColors.amber, AppColors.amberBackground, AppColors.amberBorder);
      default:
        return _pill(_formatEnumLabel(status).toUpperCase(), AppColors.charcoalSecondary, const Color(0xFFF3F4F6), AppColors.border);
    }
  }

  static Widget _driverStatusBadge(String status) {
    switch (status.toUpperCase()) {
      case 'ACTIVE':
        return _pill('ACTIVE', AppColors.green, AppColors.greenBackground, AppColors.greenBorder);
      case 'ON_LEAVE':
        return _pill('ON LEAVE', AppColors.amber, AppColors.amberBackground, AppColors.amberBorder);
      default:
        return _pill(status.toUpperCase(), AppColors.charcoalSecondary, const Color(0xFFF3F4F6), AppColors.border);
    }
  }

  static Widget _pill(String label, Color text, Color bg, Color border) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: border),
      ),
      child: Text(
        label,
        style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: text),
      ),
    );
  }

  static Future<bool?> _confirmDelete(
    BuildContext context, {
    required String title,
    required String message,
  }) {
    return showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.white,
        title: Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.deepBlue)),
        content: Text(message, style: const TextStyle(fontSize: 13, color: AppColors.charcoal)),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.red, foregroundColor: AppColors.white),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }
}

/// Minimal Driver Assignment card embedded cleanly inside Vehicle overview.
class _VehicleDriverAssignmentCard extends StatelessWidget {
  final Vehicle vehicle;
  final bool isBusy;
  final Future<void> Function(String driverId) onAssign;
  final Future<void> Function() onUnassign;

  const _VehicleDriverAssignmentCard({
    required this.vehicle,
    required this.isBusy,
    required this.onAssign,
    required this.onUnassign,
  });

  @override
  Widget build(BuildContext context) {
    final state = VmsScope.of(context);
    final selectableDrivers = state.drivers
        .where((d) => d.id == vehicle.driverId || d.assignedVehicleId == null || d.assignedVehicleId!.isEmpty)
        .toList();

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFF9FAFB),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.person_outline_rounded, size: 16, color: AppColors.deepBlue),
              const SizedBox(width: 6),
              const Expanded(
                child: Text(
                  'Assigned Driver',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.deepBlue),
                ),
              ),
              if (vehicle.hasDriver)
                TextButton(
                  onPressed: isBusy ? null : onUnassign,
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.red,
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: const Text('Unassign', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
                ),
            ],
          ),
          const SizedBox(height: 8),
          if (vehicle.hasDriver)
            Text(
              '${vehicle.driverName}${vehicle.driverPhone != null ? ' · ${vehicle.driverPhone}' : ''}',
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.charcoal),
            )
          else
            const Text(
              'No driver currently assigned',
              style: TextStyle(fontSize: 12, color: AppColors.charcoalMuted),
            ),
          if (selectableDrivers.isNotEmpty) ...[
            const SizedBox(height: 10),
            DropdownButtonFormField<String>(
              value: selectableDrivers.any((d) => d.id == vehicle.driverId) ? vehicle.driverId : null,
              isExpanded: true,
              decoration: const InputDecoration(
                isDense: true,
                labelText: 'Reassign Driver',
                border: OutlineInputBorder(),
                contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 9),
              ),
              items: selectableDrivers
                  .map((d) => DropdownMenuItem(
                        value: d.id,
                        child: Text('${d.name} (${d.licenseNumber})', overflow: TextOverflow.ellipsis),
                      ))
                  .toList(),
              onChanged: isBusy
                  ? null
                  : (id) {
                      if (id != null && id != vehicle.driverId) {
                        onAssign(id);
                      }
                    },
            ),
          ],
        ],
      ),
    );
  }
}

/// Minimal clickable/copyable file URL strip shown in View mode.
class _DocumentLinkRow extends StatelessWidget {
  final String url;
  final String label;

  const _DocumentLinkRow({required this.url, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFF9FAFB),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          const Icon(Icons.link_rounded, size: 17, color: AppColors.deepBlue),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.charcoalMuted)),
                Text(
                  url,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.deepBlue),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Copy Link',
            onPressed: () {
              Clipboard.setData(ClipboardData(text: url));
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('File link copied to clipboard')),
              );
            },
            icon: const Icon(Icons.copy_rounded, size: 16, color: AppColors.charcoalSecondary),
          ),
        ],
      ),
    );
  }
}

/// Shared DRY shell for Vehicle sub-tabs (Documents & Service History).
class _SubResourceTabShell extends StatelessWidget {
  final String headerLabel;
  final String addButtonLabel;
  final VoidCallback onAdd;
  final IconData emptyIcon;
  final String emptyText;
  final int itemCount;
  final IndexedWidgetBuilder itemBuilder;

  const _SubResourceTabShell({
    required this.headerLabel,
    required this.addButtonLabel,
    required this.onAdd,
    required this.emptyIcon,
    required this.emptyText,
    required this.itemCount,
    required this.itemBuilder,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 8),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  headerLabel,
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.charcoalMuted),
                ),
              ),
              OutlinedButton.icon(
                onPressed: onAdd,
                icon: const Icon(Icons.add_rounded, size: 16),
                label: Text(addButtonLabel, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  side: const BorderSide(color: AppColors.border),
                  foregroundColor: AppColors.deepBlue,
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: itemCount == 0
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(emptyIcon, size: 32, color: AppColors.charcoalMuted),
                      const SizedBox(height: 8),
                      Text(emptyText, style: const TextStyle(fontSize: 13, color: AppColors.charcoalMuted)),
                    ],
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
                  itemCount: itemCount,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: itemBuilder,
                ),
        ),
      ],
    );
  }
}

/// Shared DRY compact row card inside Vehicle sub-tabs.
class _MinimalListTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Widget trailingBadge;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  const _MinimalListTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.trailingBadge,
    required this.onTap,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            Icon(icon, size: 18, color: AppColors.deepBlue),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.deepBlue)),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 11, color: AppColors.charcoalMuted),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            trailingBadge,
            IconButton(
              tooltip: 'Delete',
              onPressed: onDelete,
              icon: const Icon(Icons.delete_outline_rounded, size: 18, color: AppColors.red),
            ),
          ],
        ),
      ),
    );
  }
}
