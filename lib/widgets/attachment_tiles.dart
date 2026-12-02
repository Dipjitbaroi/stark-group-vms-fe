import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/app_colors.dart';
import '../utils/download_file.dart';
import '../utils/open_external_url.dart';

/// Descriptor for an attached document or local picked file rendered inside [AttachmentTileGrid].
class AttachmentItem {
  final String? url;
  final Uint8List? localBytes;
  final String? fileName;

  const AttachmentItem({
    this.url,
    this.localBytes,
    this.fileName,
  });

  bool get hasLocalBytes => localBytes != null && localBytes!.isNotEmpty;
  bool get hasUrl => url != null && url!.trim().isNotEmpty;

  String get displayName {
    if (fileName != null && fileName!.trim().isNotEmpty) {
      return _cleanName(fileName!.trim());
    }
    if (hasUrl) {
      final parsed = Uri.tryParse(url!.trim());
      if (parsed != null && parsed.pathSegments.isNotEmpty) {
        final last = Uri.decodeComponent(parsed.pathSegments.last);
        if (last.isNotEmpty) return _cleanName(last);
      }
      if (parsed != null && parsed.host.isNotEmpty) {
        return parsed.host;
      }
      return 'External Document';
    }
    return 'Attached File';
  }

  String get formatLabel {
    final name = displayName.toLowerCase();
    final dotIdx = name.lastIndexOf('.');
    if (dotIdx != -1 && dotIdx < name.length - 1) {
      final ext = name.substring(dotIdx + 1).toUpperCase();
      if (ext.length <= 5) return ext;
    }
    if (hasUrl) {
      final lower = url!.toLowerCase();
      if (lower.contains('/image/upload/') && !lower.contains('.pdf')) return 'IMG';
      if (lower.contains('drive.google.com')) return 'DRIVE';
      return 'LINK';
    }
    return 'FILE';
  }

  bool get isImage {
    final lowerName = displayName.toLowerCase();
    if (_imageExts.any((ext) => lowerName.endsWith(ext))) {
      return true;
    }
    if (hasUrl) {
      final lowerUrl = url!.toLowerCase().split('?').first;
      if (_imageExts.any((ext) => lowerUrl.endsWith(ext))) return true;
      // Cloudinary image uploads with no extension default to image, unless pdf/raw doc
      if (lowerUrl.contains('/image/upload/') &&
          !_docExts.any((ext) => lowerUrl.endsWith(ext))) {
        return true;
      }
    }
    return false;
  }

  static const _imageExts = ['.png', '.jpg', '.jpeg', '.webp', '.gif', '.bmp'];
  static const _docExts = ['.pdf', '.doc', '.docx', '.xls', '.xlsx', '.txt', '.csv'];

  static String _cleanName(String raw) {
    // Strip leading UUID_ prefix added by Cloudinary upload folder naming
    final uuidPrefix = RegExp(r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}_');
    return raw.replaceFirst(uuidPrefix, '');
  }
}

/// Clean minimal tile list for attached documents & images:
/// - Images show inline preview thumbnail
/// - Other file types show file name + format badge
/// - Clicking a tile opens a full-size preview dialog
/// - Top-right cross icon removes the attachment cleanly
class AttachmentTileGrid extends StatefulWidget {
  final List<AttachmentItem> items;
  final Future<void> Function(AttachmentItem item)? onRemove;

  const AttachmentTileGrid({
    super.key,
    required this.items,
    this.onRemove,
  });

  @override
  State<AttachmentTileGrid> createState() => _AttachmentTileGridState();
}

class _AttachmentTileGridState extends State<AttachmentTileGrid> {
  int? _removingIndex;

  Future<void> _handleRemove(int index, AttachmentItem item) async {
    if (widget.onRemove == null || _removingIndex != null) return;
    setState(() => _removingIndex = index);
    try {
      await widget.onRemove!(item);
    } finally {
      if (mounted) {
        setState(() => _removingIndex = null);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.items.isEmpty) {
      return const Text(
        'No document attached',
        style: TextStyle(fontSize: 12, color: AppColors.charcoalMuted),
      );
    }

    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: [
        for (int i = 0; i < widget.items.length; i++)
          _AttachmentTileCard(
            item: widget.items[i],
            isRemoving: _removingIndex == i,
            onTap: () => FullSizeAttachmentDialog.show(context, widget.items[i]),
            onRemove: widget.onRemove != null ? () => _handleRemove(i, widget.items[i]) : null,
          ),
      ],
    );
  }
}

class _AttachmentTileCard extends StatelessWidget {
  final AttachmentItem item;
  final bool isRemoving;
  final VoidCallback onTap;
  final VoidCallback? onRemove;

  const _AttachmentTileCard({
    required this.item,
    required this.isRemoving,
    required this.onTap,
    this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    final format = item.formatLabel;

    return SizedBox(
      width: 158,
      height: 124,
      child: Stack(
        children: [
          Material(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(8),
            child: InkWell(
              onTap: isRemoving ? null : onTap,
              borderRadius: BorderRadius.circular(8),
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppColors.border),
                ),
                clipBehavior: Clip.antiAlias,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: item.isImage
                          ? _buildImageThumb()
                          : _buildFileIconPreview(format),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                      decoration: const BoxDecoration(
                        color: Color(0xFFF9FAFB),
                        border: Border(top: BorderSide(color: AppColors.border)),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              item.displayName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: AppColors.charcoal,
                              ),
                            ),
                          ),
                          const SizedBox(width: 4),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                            decoration: BoxDecoration(
                              color: AppColors.corporateBlueTint,
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              format,
                              style: const TextStyle(
                                fontSize: 9,
                                fontWeight: FontWeight.w700,
                                color: AppColors.deepBlue,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Top-right remove (×) icon button
          if (onRemove != null)
            Positioned(
              top: 5,
              right: 5,
              child: Material(
                color: Colors.black.withValues(alpha: 0.65),
                shape: const CircleBorder(),
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: isRemoving ? null : onRemove,
                  child: SizedBox(
                    width: 24,
                    height: 24,
                    child: Center(
                      child: isRemoving
                          ? const SizedBox(
                              width: 12,
                              height: 12,
                              child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.white),
                            )
                          : const Icon(Icons.close_rounded, size: 15, color: AppColors.white),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildImageThumb() {
    if (item.hasLocalBytes) {
      return Image.memory(
        item.localBytes!,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => _buildFileIconPreview(item.formatLabel),
      );
    }
    if (item.hasUrl) {
      return Image.network(
        item.url!,
        fit: BoxFit.cover,
        loadingBuilder: (context, child, progress) {
          if (progress == null) return child;
          return const Center(
            child: SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.deepBlue),
            ),
          );
        },
        errorBuilder: (_, __, ___) => _buildFileIconPreview(item.formatLabel),
      );
    }
    return _buildFileIconPreview(item.formatLabel);
  }

  Widget _buildFileIconPreview(String format) {
    final isPdf = format == 'PDF';
    return Container(
      color: const Color(0xFFF3F6FA),
      padding: const EdgeInsets.symmetric(horizontal: 10),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            isPdf
                ? Icons.picture_as_pdf_rounded
                : (format == 'LINK' || format == 'DRIVE'
                    ? Icons.link_rounded
                    : Icons.insert_drive_file_outlined),
            size: 30,
            color: isPdf ? AppColors.red : AppColors.deepBlue,
          ),
          const SizedBox(height: 4),
          Text(
            '$format FILE',
            style: const TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              color: AppColors.charcoalSecondary,
              letterSpacing: 0.4,
            ),
          ),
        ],
      ),
    );
  }
}

/// Minimal full-size document / image viewer opened when tapping an attachment tile.
class FullSizeAttachmentDialog extends StatelessWidget {
  final AttachmentItem item;

  const FullSizeAttachmentDialog({super.key, required this.item});

  static Future<void> show(BuildContext context, AttachmentItem item) {
    return showDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (_) => FullSizeAttachmentDialog(item: item),
    );
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final isCompact = size.width < 640;

    return Dialog(
      backgroundColor: AppColors.white,
      elevation: 6,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: AppColors.border),
      ),
      insetPadding: EdgeInsets.symmetric(
        horizontal: isCompact ? 12 : 36,
        vertical: 20,
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 880,
          maxHeight: size.height * 0.88,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Header
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 12, 10, 12),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                    decoration: BoxDecoration(
                      color: AppColors.corporateBlueTint,
                      borderRadius: BorderRadius.circular(5),
                    ),
                    child: Text(
                      item.formatLabel,
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: AppColors.deepBlue,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      item.displayName,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppColors.charcoal,
                      ),
                    ),
                  ),
                  if (item.hasUrl || item.hasLocalBytes)
                    _DownloadAttachmentButton(item: item),
                  if (item.hasUrl)
                    IconButton(
                      tooltip: 'Open in New Tab',
                      icon: const Icon(Icons.open_in_new_rounded, size: 19, color: AppColors.deepBlue),
                      onPressed: () => openExternalUrl(item.url!),
                    ),
                  IconButton(
                    tooltip: 'Close',
                    icon: const Icon(Icons.close_rounded, size: 20, color: AppColors.charcoalSecondary),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),
            const Divider(height: 1, color: AppColors.border),

            // Body
            Flexible(
              child: Container(
                color: const Color(0xFFF8FAFC),
                child: item.isImage ? _buildFullImage(context) : _buildFullFileFallback(context),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFullImage(BuildContext context) {
    final Widget imageWidget = item.hasLocalBytes
        ? Image.memory(
            item.localBytes!,
            fit: BoxFit.contain,
            errorBuilder: (_, __, ___) => _buildFullFileFallback(context),
          )
        : Image.network(
            item.url ?? '',
            fit: BoxFit.contain,
            loadingBuilder: (context, child, progress) {
              if (progress == null) return child;
              return const SizedBox(
                height: 260,
                child: Center(
                  child: CircularProgressIndicator(color: AppColors.deepBlue),
                ),
              );
            },
            errorBuilder: (_, __, ___) => _buildFullFileFallback(context),
          );

    return InteractiveViewer(
      minScale: 0.5,
      maxScale: 4.0,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: imageWidget,
        ),
      ),
    );
  }

  Widget _buildFullFileFallback(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              item.formatLabel == 'PDF'
                  ? Icons.picture_as_pdf_rounded
                  : Icons.insert_drive_file_outlined,
              size: 56,
              color: item.formatLabel == 'PDF' ? AppColors.red : AppColors.deepBlue,
            ),
            const SizedBox(height: 12),
            Text(
              item.displayName,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.charcoal),
            ),
            const SizedBox(height: 4),
            Text(
              'Format: ${item.formatLabel}',
              style: const TextStyle(fontSize: 12, color: AppColors.charcoalSecondary),
            ),
            if (item.hasUrl) ...[
              const SizedBox(height: 10),
              SelectableText(
                item.url!,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 11, color: AppColors.charcoalMuted),
              ),
              const SizedBox(height: 18),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                alignment: WrapAlignment.center,
                children: [
                  ElevatedButton.icon(
                    onPressed: () {
                      final opened = openExternalUrl(item.url!);
                      if (!opened) {
                        Clipboard.setData(ClipboardData(text: item.url!));
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('File link copied to clipboard')),
                        );
                      }
                    },
                    icon: const Icon(Icons.open_in_new_rounded, size: 17),
                    label: const Text('Open Full Document'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.deepBlue,
                      foregroundColor: AppColors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _DownloadAttachmentButton extends StatefulWidget {
  final AttachmentItem item;

  const _DownloadAttachmentButton({required this.item});

  @override
  State<_DownloadAttachmentButton> createState() => _DownloadAttachmentButtonState();
}

class _DownloadAttachmentButtonState extends State<_DownloadAttachmentButton> {
  bool _isDownloading = false;

  Future<void> _handleDownload() async {
    if (_isDownloading) return;
    setState(() => _isDownloading = true);
    try {
      final downloaded = await downloadAttachmentFile(
        url: widget.item.url,
        localBytes: widget.item.localBytes,
        fileName: widget.item.displayName,
      );
      if (!downloaded && widget.item.hasUrl) {
        final opened = openExternalUrl(widget.item.url!);
        if (!opened && mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Download not supported on this platform')),
          );
        }
      }
    } finally {
      if (mounted) {
        setState(() => _isDownloading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: 'Download',
      icon: _isDownloading
          ? const SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: AppColors.deepBlue,
              ),
            )
          : const Icon(Icons.download_rounded, size: 19, color: AppColors.deepBlue),
      onPressed: _isDownloading ? null : _handleDownload,
    );
  }
}
