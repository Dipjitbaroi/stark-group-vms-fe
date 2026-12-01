import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

/// Indicator badge for document expiration health:
/// - VALID (Green)
/// - EXPIRING_SOON (Amber / Warning)
/// - EXPIRED (Red / Error)
/// - NO_DOCUMENTS (Neutral gray)
class DocumentExpiryBadge extends StatelessWidget {
  final String status;
  final int? daysUntilExpiry;

  const DocumentExpiryBadge({
    super.key,
    required this.status,
    this.daysUntilExpiry,
  });

  @override
  Widget build(BuildContext context) {
    final s = status.toUpperCase();

    if (s == 'EXPIRED') {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: AppColors.redBackground,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.redBorder, width: 1),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline_rounded, size: 13, color: AppColors.red),
            const SizedBox(width: 4),
            Text(
              daysUntilExpiry != null ? 'Expired (${daysUntilExpiry!.abs()}d ago)' : 'Expired',
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: AppColors.red,
              ),
            ),
          ],
        ),
      );
    } else if (s == 'EXPIRING_SOON') {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: AppColors.amberBackground,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.amberBorder, width: 1),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.schedule_rounded, size: 13, color: AppColors.amber),
            const SizedBox(width: 4),
            Text(
              daysUntilExpiry != null ? 'Expiring in ${daysUntilExpiry}d' : 'Expiring Soon',
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: AppColors.amber,
              ),
            ),
          ],
        ),
      );
    } else if (s == 'VALID') {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: AppColors.greenBackground,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFFC8E6C9), width: 1),
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.check_circle_outline_rounded, size: 13, color: AppColors.green),
            SizedBox(width: 4),
            Text(
              'Valid',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: AppColors.green,
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: AppColors.neutralStatusBackground,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border, width: 1),
      ),
      child: const Text(
        'No Docs',
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w500,
          color: AppColors.neutralStatusText,
        ),
      ),
    );
  }
}
