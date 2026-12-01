import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

/// Reusable Stark Group VMS Status Badge supporting:
/// - Active (Green)
/// - Inactive (Neutral Gray)
/// - Maintenance (Purple/Amber)
class StatusBadge extends StatelessWidget {
  final String status;

  const StatusBadge({
    super.key,
    required this.status,
  });

  @override
  Widget build(BuildContext context) {
    final s = status.trim().toLowerCase();
    final bool active = s == 'active';
    final bool maintenance = s == 'maintenance' || s == 'under maintenance';

    Color backgroundColor;
    Color textColor;
    Color dotColor;
    Color borderColor;

    if (active) {
      backgroundColor = AppColors.greenBackground;
      textColor = AppColors.green;
      dotColor = AppColors.green;
      borderColor = const Color(0xFFC8E6C9);
    } else if (maintenance) {
      backgroundColor = AppColors.purpleBackground;
      textColor = AppColors.purple;
      dotColor = AppColors.purple;
      borderColor = AppColors.purpleBorder;
    } else {
      backgroundColor = AppColors.neutralStatusBackground;
      textColor = AppColors.neutralStatusText;
      dotColor = AppColors.neutralStatusText;
      borderColor = const Color(0xFFE5E7EB);
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderColor, width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(
              color: dotColor,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            status,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: textColor,
              height: 1.2,
            ),
          ),
        ],
      ),
    );
  }
}
