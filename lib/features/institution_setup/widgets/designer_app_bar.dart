import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../routing/app_routes.dart';
import '../controllers/campus_hierarchy_designer_controller.dart';

class DesignerAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String institutionName;

  const DesignerAppBar({
    super.key,
    required this.institutionName,
  });

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<CampusHierarchyDesignerController>();

    return AppBar(
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('Campus Hierarchy Designer', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          Text(
            institutionName.isNotEmpty ? institutionName : 'Campus Institution',
            style: const TextStyle(fontSize: 11, color: AppColors.textSecondaryLight, fontWeight: FontWeight.normal),
          ),
        ],
      ),
      automaticallyImplyLeading: false,
      actions: [
        // Save State Status Pill
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: controller.isSavingDraft
                ? AppColors.primary.withValues(alpha: 0.1)
                : AppColors.success.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(100),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (controller.isSavingDraft)
                const SizedBox(width: 12, height: 12, child: CircularProgressIndicator(strokeWidth: 2))
              else
                Container(width: 6, height: 6, decoration: const BoxDecoration(color: AppColors.success, shape: BoxShape.circle)),
              const SizedBox(width: 6),
              Text(
                controller.isSavingDraft ? 'Saving...' : 'Saved',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: controller.isSavingDraft ? AppColors.primary : AppColors.success,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        IconButton(
          icon: const Icon(Icons.save_outlined, size: 20, color: AppColors.primary),
          tooltip: 'Save Draft',
          onPressed: () => controller.saveDraft(),
        ),
        IconButton(
          icon: const Icon(Icons.close_rounded, size: 20, color: AppColors.textSecondaryLight),
          tooltip: 'Exit Designer',
          onPressed: () => context.go(AppRoutes.welcome),
        ),
        const SizedBox(width: 8),
      ],
    );
  }
}
