import 'dart:async';
import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import 'skeleton_loader.dart';

/// Shared minimal, DRY searchable selector + modal picker for fleet records (Vehicles, Drivers, etc.).
/// Visual chrome aligns with [UnifiedRecordModal]: crisp white dialog, 1px borders, subtle blue tint icon.
class SearchableEntitySelector<T> extends StatelessWidget {
  final String? selectedId;
  final ValueChanged<String?> onChanged;
  final String labelText;
  final String hintText;
  final String? errorText;

  final IconData icon;
  final String dialogTitle;
  final String dialogSubtitle;
  final String searchHint;
  final String countLabel;
  final String emptyMessage;

  final List<T> initialItems;
  final Future<List<T>> Function(String query) onSearch;
  final Future<void> Function()? onBeforeOpen;

  final String Function(T item) itemId;
  final String Function(T item) itemTitle;
  final String Function(T item) itemSubtitle;
  final Widget? Function(T item)? itemBadge;

  /// Optional currently assigned item not present in "available only" API results.
  final T? fallbackSelectedItem;
  final String? fallbackSelectedTitle;

  final bool allowAll;
  final String allLabel;
  final String allSubtitle;
  final bool allowClear;
  final String clearLabel;
  final String clearSubtitle;

  const SearchableEntitySelector({
    super.key,
    required this.selectedId,
    required this.onChanged,
    required this.labelText,
    required this.hintText,
    required this.icon,
    required this.dialogTitle,
    required this.dialogSubtitle,
    required this.searchHint,
    required this.countLabel,
    required this.emptyMessage,
    required this.initialItems,
    required this.onSearch,
    required this.itemId,
    required this.itemTitle,
    required this.itemSubtitle,
    this.itemBadge,
    this.onBeforeOpen,
    this.fallbackSelectedItem,
    this.fallbackSelectedTitle,
    this.errorText,
    this.allowAll = false,
    this.allLabel = 'All Records',
    this.allSubtitle = 'Include all records',
    this.allowClear = false,
    this.clearLabel = 'Unassigned (None)',
    this.clearSubtitle = 'Clear current assignment',
  });

  T? _findSelected() {
    if (selectedId == null || selectedId!.isEmpty || selectedId == 'ALL' || selectedId == '__NONE__') {
      return null;
    }
    for (final item in initialItems) {
      if (itemId(item) == selectedId) return item;
    }
    if (fallbackSelectedItem != null && itemId(fallbackSelectedItem as T) == selectedId) {
      return fallbackSelectedItem;
    }
    return null;
  }

  Future<void> _openDialog(BuildContext context) async {
    if (onBeforeOpen != null) {
      await onBeforeOpen!();
    }
    if (!context.mounted) return;

    final picked = await showDialog<String>(
      context: context,
      barrierDismissible: true,
      builder: (_) => _MinimalEntityPickerDialog<T>(
        title: dialogTitle,
        subtitle: dialogSubtitle,
        icon: icon,
        searchHint: searchHint,
        countLabel: countLabel,
        emptyMessage: emptyMessage,
        initialItems: initialItems,
        onSearch: onSearch,
        currentlySelectedId: selectedId,
        itemId: itemId,
        itemTitle: itemTitle,
        itemSubtitle: itemSubtitle,
        itemBadge: itemBadge,
        fallbackSelectedItem: fallbackSelectedItem,
        allowAll: allowAll,
        allLabel: allLabel,
        allSubtitle: allSubtitle,
        allowClear: allowClear,
        clearLabel: clearLabel,
        clearSubtitle: clearSubtitle,
      ),
    );

    if (picked != null) {
      onChanged(picked == '__NONE__' ? null : picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    final selected = _findSelected();
    final isAll = allowAll && selectedId == 'ALL';
    final hasSelectedId = selectedId != null && selectedId!.isNotEmpty && selectedId != 'ALL' && selectedId != '__NONE__';
    final hasValue = isAll || selected != null || (hasSelectedId && fallbackSelectedTitle != null);

    late final String displayText;
    late final IconData triggerIcon;
    late final Color triggerIconColor;
    Widget? trailingBadge;

    if (isAll) {
      displayText = allLabel;
      triggerIcon = icon;
      triggerIconColor = AppColors.deepBlue;
    } else if (selected != null) {
      displayText = '${itemTitle(selected)} — ${itemSubtitle(selected)}';
      triggerIcon = icon;
      triggerIconColor = AppColors.deepBlue;
      trailingBadge = itemBadge?.call(selected);
    } else if (hasSelectedId && fallbackSelectedTitle != null && fallbackSelectedTitle!.trim().isNotEmpty) {
      displayText = fallbackSelectedTitle!;
      triggerIcon = icon;
      triggerIconColor = AppColors.deepBlue;
    } else if (!hasSelectedId && allowClear) {
      displayText = clearLabel;
      triggerIcon = Icons.remove_circle_outline_rounded;
      triggerIconColor = AppColors.charcoalMuted;
    } else {
      displayText = hintText;
      triggerIcon = Icons.search_rounded;
      triggerIconColor = AppColors.charcoalMuted;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (labelText.isNotEmpty) ...[
          Text(
            labelText,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppColors.charcoalSecondary,
            ),
          ),
          const SizedBox(height: 6),
        ],
        InkWell(
          onTap: () => _openDialog(context),
          borderRadius: BorderRadius.circular(6),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
            decoration: BoxDecoration(
              color: AppColors.white,
              borderRadius: BorderRadius.circular(6),
              border: Border.all(
                color: errorText != null ? AppColors.redBorder : AppColors.border,
              ),
            ),
            child: Row(
              children: [
                Icon(triggerIcon, size: 18, color: triggerIconColor),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    displayText,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: hasValue ? FontWeight.w600 : FontWeight.w400,
                      color: hasValue ? AppColors.charcoal : AppColors.charcoalMuted,
                    ),
                  ),
                ),
                if (trailingBadge != null) ...[
                  const SizedBox(width: 8),
                  trailingBadge,
                ],
                const SizedBox(width: 6),
                const Icon(Icons.keyboard_arrow_down_rounded, size: 20, color: AppColors.charcoalSecondary),
              ],
            ),
          ),
        ),
        if (errorText != null) ...[
          const SizedBox(height: 4),
          Text(errorText!, style: const TextStyle(fontSize: 11, color: AppColors.red)),
        ],
      ],
    );
  }
}

class _MinimalEntityPickerDialog<T> extends StatefulWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final String searchHint;
  final String countLabel;
  final String emptyMessage;
  final List<T> initialItems;
  final Future<List<T>> Function(String query) onSearch;
  final String? currentlySelectedId;
  final String Function(T item) itemId;
  final String Function(T item) itemTitle;
  final String Function(T item) itemSubtitle;
  final Widget? Function(T item)? itemBadge;
  final T? fallbackSelectedItem;
  final bool allowAll;
  final String allLabel;
  final String allSubtitle;
  final bool allowClear;
  final String clearLabel;
  final String clearSubtitle;

  const _MinimalEntityPickerDialog({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.searchHint,
    required this.countLabel,
    required this.emptyMessage,
    required this.initialItems,
    required this.onSearch,
    required this.currentlySelectedId,
    required this.itemId,
    required this.itemTitle,
    required this.itemSubtitle,
    required this.itemBadge,
    required this.fallbackSelectedItem,
    required this.allowAll,
    required this.allLabel,
    required this.allSubtitle,
    required this.allowClear,
    required this.clearLabel,
    required this.clearSubtitle,
  });

  @override
  State<_MinimalEntityPickerDialog<T>> createState() => _MinimalEntityPickerDialogState<T>();
}

class _MinimalEntityPickerDialogState<T> extends State<_MinimalEntityPickerDialog<T>> {
  final TextEditingController _searchCtrl = TextEditingController();
  Timer? _debounce;
  late List<T> _items;
  bool _isSearching = false;
  int _requestSeq = 0;

  @override
  void initState() {
    super.initState();
    _items = List<T>.from(widget.initialItems);
    _runQuery('');
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchCtrl.dispose();
    super.dispose();
  }

  void _onSearchChanged(String value) {
    setState(() {});
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 220), () => _runQuery(value));
  }

  Future<void> _runQuery(String query) async {
    final seq = ++_requestSeq;
    if (mounted) {
      setState(() => _isSearching = true);
    }
    try {
      final results = await widget.onSearch(query);
      if (!mounted || seq != _requestSeq) return;
      setState(() {
        _items = results;
        _isSearching = false;
      });
    } catch (_) {
      if (!mounted || seq != _requestSeq) return;
      setState(() => _isSearching = false);
    }
  }

  List<T> _displayItems() {
    final fallback = widget.fallbackSelectedItem;
    final query = _searchCtrl.text.trim().toLowerCase();
    if (fallback == null) return _items;
    final fallbackId = widget.itemId(fallback);
    final alreadyIncluded = _items.any((e) => widget.itemId(e) == fallbackId);
    if (alreadyIncluded) return _items;
    if (query.isNotEmpty) {
      final titleMatches = widget.itemTitle(fallback).toLowerCase().contains(query);
      final subMatches = widget.itemSubtitle(fallback).toLowerCase().contains(query);
      if (!titleMatches && !subMatches) return _items;
    }
    return [fallback, ..._items];
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isCompact = screenWidth < 640;
    final items = _displayItems();
    final hasQuery = _searchCtrl.text.trim().isNotEmpty;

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
        constraints: const BoxConstraints(maxWidth: 520, maxHeight: 540),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Minimal white header matching UnifiedRecordModal
            Padding(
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
                  IconButton(
                    icon: const Icon(Icons.close_rounded, color: AppColors.charcoalSecondary, size: 20),
                    tooltip: 'Close',
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),
            const Divider(height: 1, color: AppColors.border),

            // Search bar & counter
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: _searchCtrl,
                    autofocus: true,
                    onChanged: _onSearchChanged,
                    decoration: InputDecoration(
                      hintText: widget.searchHint,
                      hintStyle: const TextStyle(fontSize: 13, color: AppColors.charcoalMuted),
                      prefixIcon: const Icon(Icons.search_rounded, size: 19, color: AppColors.deepBlue),
                      suffixIcon: hasQuery
                          ? IconButton(
                              icon: const Icon(Icons.clear_rounded, size: 17, color: AppColors.charcoalSecondary),
                              onPressed: () {
                                _searchCtrl.clear();
                                _runQuery('');
                                setState(() {});
                              },
                            )
                          : null,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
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
                        borderSide: const BorderSide(color: AppColors.deepBlue, width: 1.5),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '${widget.countLabel} (${items.length})',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: AppColors.charcoalMuted,
                          letterSpacing: 0.4,
                        ),
                      ),
                      if (_isSearching)
                        const SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.deepBlue),
                        ),
                    ],
                  ),
                ],
              ),
            ),

            // Minimal list rows
            Expanded(
              child: _isSearching && items.isEmpty
                  ? const ModalListSkeletonLoader(items: 4)
                  : items.isEmpty && !widget.allowAll && !widget.allowClear
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Text(
                              widget.emptyMessage,
                              style: const TextStyle(fontSize: 13, color: AppColors.charcoalMuted),
                            ),
                          ),
                        )
                      : ListView(
                          padding: const EdgeInsets.fromLTRB(20, 2, 20, 16),
                          children: [
                            if (widget.allowAll && !hasQuery)
                              _MinimalPickerTile(
                                title: widget.allLabel,
                                subtitle: widget.allSubtitle,
                                isSelected: widget.currentlySelectedId == 'ALL',
                                onTap: () => Navigator.of(context).pop('ALL'),
                              ),
                            if (widget.allowClear && !hasQuery)
                              _MinimalPickerTile(
                                title: widget.clearLabel,
                                subtitle: widget.clearSubtitle,
                                isSelected: widget.currentlySelectedId == null ||
                                    widget.currentlySelectedId!.isEmpty ||
                                    widget.currentlySelectedId == '__NONE__',
                                onTap: () => Navigator.of(context).pop('__NONE__'),
                              ),
                            ...items.map((item) {
                              final id = widget.itemId(item);
                              return _MinimalPickerTile(
                                title: widget.itemTitle(item),
                                subtitle: widget.itemSubtitle(item),
                                badge: widget.itemBadge?.call(item),
                                isSelected: id == widget.currentlySelectedId,
                                onTap: () => Navigator.of(context).pop(id),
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
}

class _MinimalPickerTile extends StatelessWidget {
  final String title;
  final String subtitle;
  final Widget? badge;
  final bool isSelected;
  final VoidCallback onTap;

  const _MinimalPickerTile({
    required this.title,
    required this.subtitle,
    required this.isSelected,
    required this.onTap,
    this.badge,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: isSelected ? AppColors.corporateBlueTint : AppColors.white,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: isSelected ? AppColors.deepBlue : AppColors.border,
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            title,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: isSelected ? AppColors.deepBlue : AppColors.charcoal,
                            ),
                          ),
                        ),
                        if (badge != null) ...[
                          const SizedBox(width: 8),
                          badge!,
                        ],
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 11, color: AppColors.charcoalSecondary),
                    ),
                  ],
                ),
              ),
              if (isSelected) ...[
                const SizedBox(width: 8),
                const Icon(Icons.check_circle_rounded, color: AppColors.deepBlue, size: 18),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
