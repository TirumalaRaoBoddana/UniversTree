import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_colors.dart';
import '../controllers/campus_hierarchy_designer_controller.dart';

class CompactHierarchySummary extends StatelessWidget {
  final VoidCallback onViewHierarchy;

  const CompactHierarchySummary({
    super.key,
    required this.onViewHierarchy,
  });

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<CampusHierarchyDesignerController>();
    final courses = controller.courses.length;
    final depts = controller.departments.length;
    final sections = controller.sections.length;
    final hods = controller.hods.values.where((h) => h.fullName.isNotEmpty).length;

    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : AppColors.primary.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.15)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _buildSummaryItem('$courses', 'Courses'),
                  _buildDot(),
                  _buildSummaryItem('$depts', 'Depts'),
                  _buildDot(),
                  _buildSummaryItem('$sections', 'Sections'),
                  _buildDot(),
                  _buildSummaryItem('$hods', 'HODs'),
                ],
              ),
            ),
          ),
          InkWell(
            onTap: onViewHierarchy,
            borderRadius: BorderRadius.circular(8),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: AppColors.primary,
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.account_tree_rounded, size: 14, color: Colors.white),
                  SizedBox(width: 4),
                  Text('Preview', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.white)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryItem(String count, String label) {
    return Row(
      children: [
        Text(count, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppColors.primary)),
        const SizedBox(width: 3),
        Text(label, style: const TextStyle(fontSize: 11, color: AppColors.textSecondaryLight)),
      ],
    );
  }

  Widget _buildDot() {
    return const Padding(
      padding: EdgeInsets.symmetric(horizontal: 6.0),
      child: Text('·', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.textSecondaryLight)),
    );
  }
}
