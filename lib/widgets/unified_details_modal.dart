import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import 'attachment_tiles.dart';
import 'searchable_driver_dropdown.dart';
import 'searchable_vehicle_dropdown.dart';

/// Field input/display variants supported by [ModalField].
enum ModalFieldType {
  text,
  number,
  multiline,
  dropdown,
  date,
  vehiclePicker,
  driverPicker,
  fileOrUrl,
}

/// Declarative field definition used to render both View and Edit modes (DRY + OCP).
class ModalField {
  final String key;
  final String label;
  final ModalFieldType type;
  final dynamic value;
  final bool required;
  final bool uppercase;
  final bool readOnlyInEdit;
  final bool visibleInView;
  final bool visibleInEdit;
  final List<String> options;
  final String Function(String)? optionLabelFormatter;
  final String? hint;
  final String? prefixText;
  final Color? valueColor;
  final String? displayValue;
  final Future<void> Function()? onRemoveAttachment;

  const ModalField({
    required this.key,
    required this.label,
    this.type = ModalFieldType.text,
    this.value,
    this.required = false,
    this.uppercase = false,
    this.readOnlyInEdit = false,
    this.visibleInView = true,
    this.visibleInEdit = true,
    this.options = const [],
    this.optionLabelFormatter,
    this.hint,
    this.prefixText,
    this.valueColor,
    this.displayValue,
    this.onRemoveAttachment,
  });
}

/// Optional extra tab descriptor for [UnifiedRecordModal] (e.g., Vehicle sub-resources).
class ModalTab {
  final String label;
  final IconData icon;
  final WidgetBuilder builder;

  const ModalTab({
    required this.label,
    required this.icon,
    required this.builder,
  });
}

/// Captured file selection payload returned alongside field values on save.
class PickedFilePayload {
  final Uint8List bytes;
  final String name;
  const PickedFilePayload(this.bytes, this.name);
}

/// Clean, minimal, schema-driven View Details & Inline Edit Modal (DRY & SOLID).
/// Supports:
/// - Minimal white card chrome (no heavy banner)
/// - Automatic View Grid & Inline Edit Form generated from [fieldsBuilder]
/// - Optional pinned bottom action bar in Edit/Create mode (never clips off-screen)
/// - Optional [subTabs] and [viewExtraSection] via composition
class UnifiedRecordModal extends StatefulWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final Widget? statusBadge;
  final bool isCreateMode;
  final String createButtonLabel;
  final List<ModalField> Function(Map<String, dynamic> currentDraft) fieldsBuilder;
  final Future<String> Function(Map<String, dynamic> values, PickedFilePayload? file) onSave;
  final WidgetBuilder? viewExtraSection;
  final List<ModalTab> subTabs;

  const UnifiedRecordModal({
    super.key,
    required this.title,
    required this.subtitle,
    required this.icon,
    this.statusBadge,
    this.isCreateMode = false,
    this.createButtonLabel = 'Create',
    required this.fieldsBuilder,
    required this.onSave,
    this.viewExtraSection,
    this.subTabs = const [],
  });

  @override
  State<UnifiedRecordModal> createState() => _UnifiedRecordModalState();
}

class _UnifiedRecordModalState extends State<UnifiedRecordModal>
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  TabController? _tabController;

  late bool _isEditing;
  bool _isSaving = false;
  String? _errorMessage;

  final Map<String, dynamic> _draft = {};
  final Map<String, TextEditingController> _controllers = {};
  PickedFilePayload? _pickedFile;

  @override
  void initState() {
    super.initState();
    _isEditing = widget.isCreateMode;
    _initDraftFromFields();

    if (!widget.isCreateMode && widget.subTabs.isNotEmpty) {
      _tabController = TabController(
        length: 1 + widget.subTabs.length,
        vsync: this,
      );
    }
  }

  void _initDraftFromFields() {
    _draft.clear();
    _pickedFile = null;
    final initialFields = widget.fieldsBuilder(_draft);
    for (final f in initialFields) {
      _draft[f.key] = f.value;
      if (f.type == ModalFieldType.text ||
          f.type == ModalFieldType.number ||
          f.type == ModalFieldType.multiline ||
          f.type == ModalFieldType.fileOrUrl) {
        _controllers.putIfAbsent(f.key, () => TextEditingController());
        _controllers[f.key]!.text = f.value?.toString() ?? '';
      }
    }
  }

  @override
  void dispose() {
    _tabController?.dispose();
    for (final c in _controllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  void _toggleEdit() {
    setState(() {
      if (_isEditing) {
        _isEditing = false;
        _errorMessage = null;
      } else {
        _initDraftFromFields();
        _isEditing = true;
        _errorMessage = null;
        _tabController?.animateTo(0);
      }
    });
  }

  Future<void> _submit() async {
    if (_formKey.currentState != null && !_formKey.currentState!.validate()) {
      return;
    }

    // Sync controller text back into _draft
    for (final entry in _controllers.entries) {
      final text = entry.value.text.trim();
      _draft[entry.key] = text;
    }

    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });

    try {
      final message = await widget.onSave(Map<String, dynamic>.from(_draft), _pickedFile);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(backgroundColor: AppColors.green, content: Text(message)),
      );
      if (widget.isCreateMode) {
        Navigator.of(context).pop(true);
      } else {
        setState(() {
          _isSaving = false;
          _isEditing = false;
          _pickedFile = null;
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isSaving = false;
        _errorMessage = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isCompact = screenWidth < 640;
    final hasTabs = !widget.isCreateMode && widget.subTabs.isNotEmpty;

    return Dialog(
      backgroundColor: AppColors.white,
      elevation: 4,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: AppColors.border),
      ),
      insetPadding: EdgeInsets.symmetric(
        horizontal: isCompact ? 14 : 32,
        vertical: 24,
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: hasTabs ? 760 : 560,
          maxHeight: 620,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildMinimalHeader(),
            const Divider(height: 1, color: AppColors.border),

            if (hasTabs && _tabController != null) ...[
              TabBar(
                controller: _tabController,
                labelColor: AppColors.deepBlue,
                unselectedLabelColor: AppColors.charcoalSecondary,
                indicatorColor: AppColors.deepBlue,
                indicatorWeight: 2,
                tabs: [
                  const Tab(text: 'Details'),
                  ...widget.subTabs.map((t) => Tab(text: t.label)),
                ],
              ),
              const Divider(height: 1, color: AppColors.border),
              Expanded(
                child: TabBarView(
                  controller: _tabController,
                  children: [
                    _buildMainBody(isCompact),
                    ...widget.subTabs.map((t) => t.builder(context)),
                  ],
                ),
              ),
            ] else
              Flexible(child: _buildMainBody(isCompact)),

            if (_isEditing) _buildPinnedFooter(),
          ],
        ),
      ),
    );
  }

  Widget _buildMinimalHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 14, 12, 14),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AppColors.corporateBlueTint,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(widget.icon, color: AppColors.deepBlue, size: 19),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.title,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: AppColors.charcoal,
                  ),
                ),
                Text(
                  widget.subtitle,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 12, color: AppColors.charcoalSecondary),
                ),
              ],
            ),
          ),
          if (widget.statusBadge != null && !widget.isCreateMode) ...[
            const SizedBox(width: 8),
            widget.statusBadge!,
          ],
          if (!widget.isCreateMode) ...[
            const SizedBox(width: 4),
            IconButton(
              icon: Icon(
                _isEditing ? Icons.visibility_outlined : Icons.edit_outlined,
                color: AppColors.deepBlue,
                size: 19,
              ),
              tooltip: _isEditing ? 'View Details' : 'Edit',
              onPressed: _isSaving ? null : _toggleEdit,
            ),
          ],
          IconButton(
            icon: const Icon(Icons.close_rounded, color: AppColors.charcoalSecondary, size: 20),
            tooltip: 'Close',
            onPressed: _isSaving ? null : () => Navigator.of(context).pop(),
          ),
        ],
      ),
    );
  }

  Widget _buildMainBody(bool isCompact) {
    final fields = widget.fieldsBuilder(_draft);
    return SingleChildScrollView(
      padding: EdgeInsets.all(isCompact ? 16 : 20),
      child: _isEditing ? _buildEditForm(fields) : _buildViewGrid(fields),
    );
  }

  Widget _buildViewGrid(List<ModalField> fields) {
    final visibleFields = fields.where((f) => f.visibleInView).toList();
    final regularFields = visibleFields.where((f) => f.type != ModalFieldType.fileOrUrl).toList();
    final attachmentFields = visibleFields.where((f) => f.type == ModalFieldType.fileOrUrl).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            final cols = constraints.maxWidth < 380 ? 1 : 2;
            const spacing = 16.0;
            final itemW = cols == 1 ? constraints.maxWidth : (constraints.maxWidth - spacing) / 2;
            return Wrap(
              spacing: spacing,
              runSpacing: 14,
              children: regularFields.map((f) {
                final textVal = f.displayValue ?? _formatFieldValue(f);
                return SizedBox(
                  width: itemW,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        f.label,
                        style: const TextStyle(fontSize: 11, color: AppColors.charcoalMuted, fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 3),
                      SelectableText(
                        textVal,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: f.valueColor ?? AppColors.charcoal,
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            );
          },
        ),
        for (final af in attachmentFields) ...[
          const SizedBox(height: 18),
          const Divider(height: 1, color: AppColors.border),
          const SizedBox(height: 14),
          Text(
            af.label,
            style: const TextStyle(fontSize: 11, color: AppColors.charcoalMuted, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 8),
          _buildAttachmentGridForField(af),
        ],
        if (widget.viewExtraSection != null) ...[
          const SizedBox(height: 18),
          const Divider(height: 1, color: AppColors.border),
          const SizedBox(height: 16),
          widget.viewExtraSection!(context),
        ],
      ],
    );
  }

  Widget _buildAttachmentGridForField(ModalField f) {
    final rawUrl = (_isEditing ? (_controllers[f.key]?.text ?? f.value?.toString() ?? '') : (f.value?.toString() ?? '')).trim();
    final items = <AttachmentItem>[
      if (_pickedFile != null)
        AttachmentItem(localBytes: _pickedFile!.bytes, fileName: _pickedFile!.name)
      else if (rawUrl.isNotEmpty)
        AttachmentItem(url: rawUrl),
    ];

    return AttachmentTileGrid(
      items: items,
      onRemove: (item) async {
        if (item.hasLocalBytes) {
          if (mounted) setState(() => _pickedFile = null);
          return;
        }
        if (f.onRemoveAttachment != null) {
          await f.onRemoveAttachment!();
        }
        if (!mounted) return;
        setState(() {
          _controllers[f.key]?.clear();
          _draft[f.key] = '';
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Attached file removed')),
        );
      },
    );
  }

  Widget _buildEditForm(List<ModalField> fields) {
    final editableFields = fields.where((f) => f.visibleInEdit).toList();
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_errorMessage != null) ...[
            Container(
              padding: const EdgeInsets.all(10),
              margin: const EdgeInsets.only(bottom: 14),
              decoration: BoxDecoration(
                color: AppColors.redBackground,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppColors.redBorder),
              ),
              child: Text(
                _errorMessage!,
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.red),
              ),
            ),
          ],
          ...editableFields.map((f) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _buildInputForField(f),
              )),
        ],
      ),
    );
  }

  Widget _buildInputForField(ModalField f) {
    switch (f.type) {
      case ModalFieldType.text:
      case ModalFieldType.number:
      case ModalFieldType.multiline:
        final ctrl = _controllers.putIfAbsent(
          f.key,
          () => TextEditingController(text: f.value?.toString() ?? ''),
        );
        return TextFormField(
          controller: ctrl,
          enabled: !f.readOnlyInEdit,
          maxLines: f.type == ModalFieldType.multiline ? 3 : 1,
          keyboardType: f.type == ModalFieldType.number ? TextInputType.number : TextInputType.text,
          textCapitalization: f.uppercase ? TextCapitalization.characters : TextCapitalization.none,
          decoration: InputDecoration(
            labelText: f.required ? '${f.label} *' : f.label,
            hintText: f.hint,
            prefixText: f.prefixText,
            border: const OutlineInputBorder(),
            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
          ),
          validator: (v) {
            if (f.required && (v == null || v.trim().isEmpty)) {
              return '${f.label} is required';
            }
            if (f.type == ModalFieldType.number && v != null && v.trim().isNotEmpty && double.tryParse(v.trim()) == null) {
              return 'Enter a valid number';
            }
            return null;
          },
        );

      case ModalFieldType.dropdown:
        final val = _draft[f.key]?.toString();
        final current = (val != null && f.options.contains(val))
            ? val
            : (f.options.isNotEmpty ? f.options.first : null);
        return DropdownButtonFormField<String>(
          value: current,
          isExpanded: true,
          decoration: InputDecoration(
            labelText: f.required ? '${f.label} *' : f.label,
            border: const OutlineInputBorder(),
            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
          ),
          items: f.options.map((opt) {
            final label = f.optionLabelFormatter != null ? f.optionLabelFormatter!(opt) : opt;
            return DropdownMenuItem(value: opt, child: Text(label, overflow: TextOverflow.ellipsis));
          }).toList(),
          onChanged: f.readOnlyInEdit
              ? null
              : (newVal) => setState(() => _draft[f.key] = newVal),
        );

      case ModalFieldType.date:
        final dateVal = _draft[f.key] as DateTime?;
        return InkWell(
          onTap: () async {
            final picked = await showDatePicker(
              context: context,
              initialDate: dateVal ?? DateTime.now(),
              firstDate: DateTime(1995),
              lastDate: DateTime(2045),
            );
            if (picked != null) setState(() => _draft[f.key] = picked);
          },
          child: InputDecorator(
            decoration: InputDecoration(
              labelText: f.required ? '${f.label} *' : f.label,
              border: const OutlineInputBorder(),
              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
              suffixIcon: (!f.required && dateVal != null)
                  ? IconButton(
                      icon: const Icon(Icons.clear_rounded, size: 16),
                      onPressed: () => setState(() => _draft[f.key] = null),
                    )
                  : const Icon(Icons.calendar_today_rounded, size: 16),
            ),
            child: Text(
              dateVal != null ? dateVal.toIso8601String().substring(0, 10) : 'Select date',
              style: TextStyle(
                fontSize: 13,
                color: dateVal != null ? AppColors.charcoal : AppColors.charcoalMuted,
              ),
            ),
          ),
        );

      case ModalFieldType.vehiclePicker:
        return SearchableVehicleDropdown(
          selectedVehicleId: _draft[f.key]?.toString(),
          labelText: f.required ? '${f.label} *' : f.label,
          hintText: f.hint ?? 'Search vehicle #...',
          allowClear: !f.required,
          clearLabel: 'Unassigned',
          onChanged: (val) => setState(() => _draft[f.key] = val),
        );

      case ModalFieldType.driverPicker:
        return SearchableDriverDropdown(
          selectedDriverId: _draft[f.key]?.toString(),
          fallbackDriverLabel: f.displayValue,
          labelText: f.required ? '${f.label} *' : f.label,
          hintText: f.hint ?? 'Search available drivers...',
          allowClear: !f.required,
          onChanged: (val) => setState(() => _draft[f.key] = val),
        );

      case ModalFieldType.fileOrUrl:
        final ctrl = _controllers.putIfAbsent(
          f.key,
          () => TextEditingController(text: f.value?.toString() ?? ''),
        );
        final hasExistingUrl = ctrl.text.trim().isNotEmpty;
        final hasAttachment = _pickedFile != null || hasExistingUrl;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              f.label,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.charcoalSecondary),
            ),
            const SizedBox(height: 8),
            if (hasAttachment) ...[
              _buildAttachmentGridForField(f),
              const SizedBox(height: 10),
            ],
            OutlinedButton.icon(
              onPressed: () async {
                final file = await FilePicker.pickFile(
                  type: FileType.custom,
                  allowedExtensions: ['pdf', 'png', 'jpg', 'jpeg', 'docx', 'doc', 'webp'],
                );
                if (file != null) {
                  final bytes = await file.readAsBytes();
                  if (bytes.isEmpty) {
                    if (mounted) {
                      setState(() => _errorMessage = 'Selected file appears to be empty.');
                    }
                    return;
                  }
                  const maxUploadBytes = 10 * 1024 * 1024;
                  if (bytes.length > maxUploadBytes) {
                    if (mounted) {
                      setState(() => _errorMessage = 'File size exceeds the 10MB upload limit.');
                    }
                    return;
                  }
                  setState(() {
                    _errorMessage = null;
                    _pickedFile = PickedFilePayload(bytes, file.name);
                  });
                }
              },
              icon: const Icon(Icons.upload_file_rounded, size: 17),
              label: Text(hasAttachment ? 'Replace File from Device' : 'Upload File from Device'),
            ),
            if (!hasAttachment) ...[
              const SizedBox(height: 8),
              TextFormField(
                controller: ctrl,
                decoration: InputDecoration(
                  labelText: 'Or Cloud / External URL',
                  hintText: f.hint ?? 'https://...',
                  border: const OutlineInputBorder(),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                ),
              ),
            ],
          ],
        );
    }
  }

  Widget _buildPinnedFooter() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      decoration: const BoxDecoration(
        color: Color(0xFFF9FAFB),
        border: Border(top: BorderSide(color: AppColors.border)),
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(12)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          TextButton(
            onPressed: _isSaving
                ? null
                : () {
                    if (widget.isCreateMode) {
                      Navigator.of(context).pop();
                    } else {
                      _toggleEdit();
                    }
                  },
            child: const Text('Cancel'),
          ),
          const SizedBox(width: 10),
          ElevatedButton(
            onPressed: _isSaving ? null : _submit,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.deepBlue,
              foregroundColor: AppColors.white,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 11),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            child: Text(
              _isSaving
                  ? 'Saving...'
                  : (widget.isCreateMode ? widget.createButtonLabel : 'Save Changes'),
            ),
          ),
        ],
      ),
    );
  }

  String _formatFieldValue(ModalField f) {
    final v = f.value;
    if (v == null) return '—';
    if (v is DateTime) return v.toIso8601String().substring(0, 10);
    final str = v.toString().trim();
    if (str.isEmpty) return '—';
    if (f.optionLabelFormatter != null) return f.optionLabelFormatter!(str);
    return str;
  }
}
