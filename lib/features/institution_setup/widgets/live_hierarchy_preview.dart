import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../controllers/campus_hierarchy_designer_controller.dart';

class LiveHierarchyPreview extends StatefulWidget {
  final String institutionName;
  final bool isMobile;

  const LiveHierarchyPreview({
    super.key,
    required this.institutionName,
    this.isMobile = false,
  });

  @override
  State<LiveHierarchyPreview> createState() => _LiveHierarchyPreviewState();
}

class _LiveHierarchyPreviewState extends State<LiveHierarchyPreview> {
  final Set<String> _collapsedNodes = {};

  void _toggleNode(String nodeId) {
    setState(() {
      if (_collapsedNodes.contains(nodeId)) {
        _collapsedNodes.remove(nodeId);
      } else {
        _collapsedNodes.add(nodeId);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<CampusHierarchyDesignerController>();
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final courses = controller.courses;
    final departments = controller.departments;
    final sections = controller.sections;
    final hods = controller.hods;

    final totalCourses = courses.length;
    final totalDepts = departments.length;
    final totalSections = sections.length;
    final totalHods = hods.values.where((h) => h.fullName.isNotEmpty).length;

    return Container(
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: isDark ? Colors.white.withValues(alpha: 0.1) : Colors.grey.shade200,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 20,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header Bar
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF001F3F), Color(0xFF0A2540)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.account_tree_rounded, color: Colors.white, size: 20),
                        SizedBox(width: 8),
                        Text(
                          'Live Hierarchy Preview',
                          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15),
                        ),
                      ],
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: AppColors.success.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(100),
                        border: Border.all(color: AppColors.success.withValues(alpha: 0.4)),
                      ),
                      child: const Row(
                        children: [
                          Icon(Icons.sync_rounded, color: AppColors.success, size: 12),
                          SizedBox(width: 4),
                          Text(
                            'REAL-TIME',
                            style: TextStyle(color: AppColors.success, fontSize: 9, fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                // Statistics Summary Row
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _buildStatChip('Courses', '$totalCourses'),
                    _buildStatChip('Depts', '$totalDepts'),
                    _buildStatChip('Sections', '$totalSections'),
                    _buildStatChip('HODs', '$totalHods'),
                  ],
                ),
              ],
            ),
          ),

          // Scrollable Tree Content
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              physics: const BouncingScrollPhysics(),
              child: courses.isEmpty
                  ? Padding(
                      padding: const EdgeInsets.symmetric(vertical: 48.0),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.schema_outlined, size: 56, color: AppColors.borderLight),
                          AppSpacing.verticalMd,
                          const Text(
                            'Your campus hierarchy will appear here',
                            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                          ),
                          AppSpacing.verticalXs,
                          const Text(
                            'Start by adding your academic courses in Step 1.',
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 12, color: AppColors.textSecondaryLight),
                          ),
                        ],
                      ),
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Root Institution Node
                        _buildRootNode(widget.institutionName.isNotEmpty ? widget.institutionName : 'University / Campus', isDark),

                        const SizedBox(height: 10),

                        // Render Courses
                        ...courses.asMap().entries.map((entry) {
                          final course = entry.value;
                          final isCourseCollapsed = _collapsedNodes.contains(course.id);
                          final isSelected = controller.selectedNodeId == course.id;
                          final isIntegrated = course.type == 'Integrated';

                          final courseStages = controller.stages.where((s) => s.courseId == course.id).toList();
                          courseStages.sort((a, b) => a.sequence.compareTo(b.sequence));

                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _buildCourseNode(
                                course: course,
                                isCollapsed: isCourseCollapsed,
                                isSelected: isSelected,
                                stageCount: courseStages.length,
                                onToggle: () => _toggleNode(course.id),
                                onSelect: () => controller.selectNode(course.id),
                                isDark: isDark,
                              ),

                              // Render Stages and Departments if not collapsed
                              if (!isCourseCollapsed)
                                ...courseStages.asMap().entries.map((sEntry) {
                                  final stage = sEntry.value;
                                  final isStageCollapsed = _collapsedNodes.contains(stage.id);
                                  final isStageSelected = controller.selectedNodeId == stage.id;

                                  final stageDepts = departments.where((d) => d.stageId == stage.id).toList();

                                  return Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      if (isIntegrated)
                                        _buildStageNode(
                                          stage: stage,
                                          isCollapsed: isStageCollapsed,
                                          isSelected: isStageSelected,
                                          deptCount: stageDepts.length,
                                          onToggle: () => _toggleNode(stage.id),
                                          onSelect: () => controller.selectNode(stage.id),
                                          isDark: isDark,
                                        ),

                                      if (!isStageCollapsed || !isIntegrated)
                                        ...stageDepts.asMap().entries.map((dEntry) {
                                          final dept = dEntry.value;
                                          final isDeptCollapsed = _collapsedNodes.contains(dept.id);
                                          final isDeptSelected = controller.selectedNodeId == dept.id;

                                          final deptSecs = sections.where((s) => s.departmentId == dept.id).toList();
                                          final hod = hods[dept.id];

                                          return Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              _buildDepartmentNode(
                                                dept: dept,
                                                isCollapsed: isDeptCollapsed,
                                                isSelected: isDeptSelected,
                                                secCount: deptSecs.length,
                                                hodName: hod?.fullName,
                                                onToggle: () => _toggleNode(dept.id),
                                                onSelect: () => controller.selectNode(dept.id),
                                                isDark: isDark,
                                                isIntegrated: isIntegrated,
                                              ),

                                              // Render Sections & HOD if not collapsed
                                              if (!isDeptCollapsed) ...[
                                                ...deptSecs.map((sec) {
                                                  final isSecSelected = controller.selectedNodeId == sec.id;
                                                  return _buildSectionNode(
                                                    sec: sec,
                                                    isSelected: isSecSelected,
                                                    onSelect: () => controller.selectNode(sec.id),
                                                    isDark: isDark,
                                                    isIntegrated: isIntegrated,
                                                  );
                                                }),

                                                if (hod != null && hod.fullName.isNotEmpty)
                                                  _buildHodNode(
                                                    hod: hod,
                                                    isDark: isDark,
                                                    isIntegrated: isIntegrated,
                                                  ),
                                              ],
                                            ],
                                          );
                                        }),
                                    ],
                                  );
                                }),
                            ],
                          );
                        }),
                      ],
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatChip(String label, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.white.withValues(alpha: 0.15)),
      ),
      child: Column(
        children: [
          Text(value, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 14)),
          Text(label, style: TextStyle(color: Colors.white.withValues(alpha: 0.7), fontSize: 10, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }

  Widget _buildRootNode(String name, bool isDark) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.25),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          const Icon(Icons.account_balance_rounded, color: Colors.white, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              name,
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14, color: Colors.white),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCourseNode({
    required dynamic course,
    required bool isCollapsed,
    required bool isSelected,
    required int stageCount,
    required VoidCallback onToggle,
    required VoidCallback onSelect,
    required bool isDark,
  }) {
    final isIntegrated = course.type == 'Integrated';

    return Padding(
      padding: const EdgeInsets.only(left: 12.0, top: 8.0, bottom: 4.0),
      child: InkWell(
        onTap: onSelect,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: isSelected
                ? AppColors.primary.withValues(alpha: 0.12)
                : (isDark ? const Color(0xFF1E293B) : const Color(0xFFF8FAFC)),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isSelected ? AppColors.primary : (isDark ? Colors.white10 : Colors.grey.shade300),
              width: isSelected ? 1.5 : 1,
            ),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(Icons.school_rounded, color: AppColors.primary, size: 16),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${course.name} (${course.code})',
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: isIntegrated ? AppColors.warning.withValues(alpha: 0.12) : AppColors.success.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  isIntegrated ? 'INTEGRATED' : 'INDEPENDENT',
                  style: TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.bold,
                    color: isIntegrated ? AppColors.warning : AppColors.success,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              GestureDetector(
                onTap: onToggle,
                child: Icon(
                  isCollapsed ? Icons.add_circle_outline_rounded : Icons.remove_circle_outline_rounded,
                  size: 18,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStageNode({
    required dynamic stage,
    required bool isCollapsed,
    required bool isSelected,
    required int deptCount,
    required VoidCallback onToggle,
    required VoidCallback onSelect,
    required bool isDark,
  }) {
    return Padding(
      padding: const EdgeInsets.only(left: 28.0, top: 4.0, bottom: 2.0),
      child: InkWell(
        onTap: onSelect,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: isSelected
                ? AppColors.warning.withValues(alpha: 0.15)
                : (isDark ? Colors.white.withValues(alpha: 0.04) : Colors.amber.shade50.withValues(alpha: 0.5)),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: isSelected ? AppColors.warning : (isDark ? Colors.white10 : Colors.amber.shade200),
              width: isSelected ? 1.5 : 1,
            ),
          ),
          child: Row(
            children: [
              const Icon(Icons.schema_rounded, color: AppColors.warning, size: 14),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  '${stage.name}',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                decoration: BoxDecoration(
                  color: AppColors.warning.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  'STAGE ${stage.sequence}',
                  style: const TextStyle(fontSize: 8.5, fontWeight: FontWeight.w800, color: AppColors.warning),
                ),
              ),
              const SizedBox(width: 4),
              GestureDetector(
                onTap: onToggle,
                child: Icon(
                  isCollapsed ? Icons.expand_more_rounded : Icons.expand_less_rounded,
                  size: 16,
                  color: AppColors.warning,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDepartmentNode({
    required dynamic dept,
    required bool isCollapsed,
    required bool isSelected,
    required int secCount,
    required String? hodName,
    required VoidCallback onToggle,
    required VoidCallback onSelect,
    required bool isDark,
    required bool isIntegrated,
  }) {
    final double paddingLeft = isIntegrated ? 44.0 : 28.0;

    return Padding(
      padding: EdgeInsets.only(left: paddingLeft, top: 4.0, bottom: 2.0),
      child: InkWell(
        onTap: onSelect,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: isSelected
                ? AppColors.secondary.withValues(alpha: 0.15)
                : (isDark ? Colors.white.withValues(alpha: 0.04) : Colors.grey.shade50),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: isSelected ? AppColors.secondary : (isDark ? Colors.white10 : Colors.grey.shade300),
              width: isSelected ? 1.5 : 1,
            ),
          ),
          child: Row(
            children: [
              const Icon(Icons.domain_rounded, color: AppColors.secondary, size: 14),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  '${dept.name} (${dept.code})',
                  style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (secCount > 0 || (hodName != null && hodName.isNotEmpty))
                GestureDetector(
                  onTap: onToggle,
                  child: Icon(
                    isCollapsed ? Icons.expand_more_rounded : Icons.expand_less_rounded,
                    size: 16,
                    color: AppColors.secondary,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionNode({
    required dynamic sec,
    required bool isSelected,
    required VoidCallback onSelect,
    required bool isDark,
    required bool isIntegrated,
  }) {
    final double paddingLeft = isIntegrated ? 60.0 : 44.0;

    return Padding(
      padding: EdgeInsets.only(left: paddingLeft, top: 2.0, bottom: 2.0),
      child: InkWell(
        onTap: onSelect,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: isSelected ? AppColors.primary.withValues(alpha: 0.1) : Colors.transparent,
            borderRadius: BorderRadius.circular(6),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.class_rounded, color: AppColors.primary, size: 12),
              const SizedBox(width: 6),
              Text(
                '${sec.name} (${sec.academicYear})',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                  color: isSelected ? AppColors.primary : null,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHodNode({
    required dynamic hod,
    required bool isDark,
    required bool isIntegrated,
  }) {
    final double paddingLeft = isIntegrated ? 60.0 : 44.0;

    return Padding(
      padding: EdgeInsets.only(left: paddingLeft, top: 2.0, bottom: 2.0),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: AppColors.warning.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(6),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.supervisor_account_rounded, color: AppColors.warning, size: 12),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                'HOD: ${hod.fullName} (${hod.email})',
                style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.warning),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
