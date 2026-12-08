import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';

enum HierarchyStatusType {
  notGenerated,
  pending,
  accepted,
  expired,
  revoked,
  failed,
  missingHod,
  completedHod,
}

class StatusPill extends StatelessWidget {
  final HierarchyStatusType status;
  final String? customText;

  const StatusPill({
    super.key,
    required this.status,
    this.customText,
  });

  @override
  Widget build(BuildContext context) {
    Color dotColor;
    Color bgColor;
    Color textColor;
    String label;

    switch (status) {
      case HierarchyStatusType.notGenerated:
        dotColor = Colors.grey.shade500;
        bgColor = Colors.grey.shade100;
        textColor = Colors.grey.shade700;
        label = 'Not generated';
        break;
      case HierarchyStatusType.pending:
        dotColor = AppColors.warning;
        bgColor = AppColors.warning.withValues(alpha: 0.12);
        textColor = const Color(0xFFB45309);
        label = 'Pending';
        break;
      case HierarchyStatusType.accepted:
        dotColor = AppColors.success;
        bgColor = AppColors.success.withValues(alpha: 0.12);
        textColor = const Color(0xFF15803D);
        label = 'Accepted';
        break;
      case HierarchyStatusType.expired:
        dotColor = Colors.deepOrange;
        bgColor = Colors.deepOrange.withValues(alpha: 0.12);
        textColor = Colors.deepOrange.shade800;
        label = 'Expired';
        break;
      case HierarchyStatusType.revoked:
        dotColor = AppColors.error;
        bgColor = AppColors.error.withValues(alpha: 0.08);
        textColor = AppColors.error;
        label = 'Revoked';
        break;
      case HierarchyStatusType.failed:
        dotColor = AppColors.error;
        bgColor = AppColors.error.withValues(alpha: 0.12);
        textColor = AppColors.error;
        label = 'Failed';
        break;
      case HierarchyStatusType.missingHod:
        dotColor = AppColors.warning;
        bgColor = AppColors.warning.withValues(alpha: 0.12);
        textColor = const Color(0xFFB45309);
        label = 'Missing HOD';
        break;
      case HierarchyStatusType.completedHod:
        dotColor = AppColors.success;
        bgColor = AppColors.success.withValues(alpha: 0.12);
        textColor = const Color(0xFF15803D);
        label = 'HOD Added';
        break;
    }

    final textToShow = customText ?? label;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(100),
        border: status == HierarchyStatusType.revoked ? Border.all(color: AppColors.error.withValues(alpha: 0.4)) : null,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              color: dotColor,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            textToShow,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.bold,
              color: textColor,
            ),
          ),
        ],
      ),
    );
  }
}
