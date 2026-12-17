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
    final totalHods = controller.configuredLeadersCount;

    return Container(
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: isDark ? Colors.white.withValues(alpha: 0.1) : Colors.grey.shade200,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Light Modern Header Bar
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC),
              borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
              border: Border(
                bottom: BorderSide(color: isDark ? Colors.white10 : Colors.grey.shade200),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.account_tree_rounded, color: AppColors.primary, size: 20),
                    SizedBox(width: 8),
                    Text(
                      'Live Hierarchy Preview',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                // Light Modern Statistics Summary Row
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _buildStatChip('Courses', '$totalCourses', isDark),
                    _buildStatChip('Depts', '$totalDepts', isDark),
                    _buildStatChip('Sections', '$totalSections', isDark),
                    _buildStatChip('HODs', '$totalHods', isDark),
                  ],
                ),
              ],
            ),
          ),

          // Scrollable Tree Content with Visual Hierarchy Connector Lines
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
                        // Root Institution Node (Light Accent Card)
                        _buildRootNode(widget.institutionName.isNotEmpty ? widget.institutionName : 'University / Campus', isDark),

                        const SizedBox(height: 12),

                        // Render Courses & Tree Branches
                        ...courses.asMap().entries.map((entry) {
                          final course = entry.value;
                          final isCourseCollapsed = _collapsedNodes.contains(course.id);
                          final isSelected = controller.selectedNodeId == course.id;
                          final isIntegrated = course.type == 'Integrated';

                          final courseStages = controller.stages.where((s) => s.courseId == course.id).toList();
                          courseStages.sort((a, b) => a.sequence.compareTo(b.sequence));

                          return Container(
                            margin: const EdgeInsets.only(bottom: 12),
                            child: Column(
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

                                // Render Stages and Departments with Connected Tree Lines if not collapsed
                                if (!isCourseCollapsed)
                                  Padding(
                                    padding: const EdgeInsets.only(left: 18.0),
                                    child: IntrinsicHeight(
                                      child: Row(
                                        crossAxisAlignment: CrossAxisAlignment.stretch,
                                        children: [
                                          // Vertical Accent Hierarchy Line
                                          Container(
                                            width: 2,
                                            margin: const EdgeInsets.only(top: 4, bottom: 4),
                                            decoration: BoxDecoration(
                                              color: isIntegrated ? AppColors.warning.withValues(alpha: 0.3) : AppColors.success.withValues(alpha: 0.3),
                                              borderRadius: BorderRadius.circular(100),
                                            ),
                                          ),
                                          const SizedBox(width: 12),

                                          // Sub-Tree Branches
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: courseStages.map((stage) {
                                                final isStageCollapsed = _collapsedNodes.contains(stage.id);
                                                final isStageSelected = controller.selectedNodeId == stage.id;
                                                final stageDepts = departments.where((d) => d.stageId == stage.id).toList();
                                                final stageSecs = sections.where((s) => s.stageId == stage.id).toList();

                                                List<String> academicYears = stageSecs.map((s) => s.academicYear).toSet().toList()..sort();
                                                if (academicYears.isEmpty) {
                                                  academicYears = ['${DateTime.now().year}-${DateTime.now().year + 1}'];
                                                }

                                                int stageDuration = 1;
                                                final match = RegExp(r'\d+').firstMatch(stage.duration);
                                                if (match != null) {
                                                  stageDuration = int.parse(match.group(0)!);
                                                }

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
                                                      Padding(
                                                        padding: EdgeInsets.only(left: isIntegrated ? 14.0 : 0.0),
                                                        child: Column(
                                                          crossAxisAlignment: CrossAxisAlignment.start,
                                                          children: academicYears.map((ay) {
                                                            final ayId = '${stage.id}_ay_$ay';
                                                            final isAyCollapsed = _collapsedNodes.contains(ayId);

                                                            return Column(
                                                              crossAxisAlignment: CrossAxisAlignment.start,
                                                              children: [
                                                                _buildAcademicYearNode(
                                                                  yearStr: ay,
                                                                  isDark: isDark,
                                                                  isCollapsed: isAyCollapsed,
                                                                  onToggle: () => _toggleNode(ayId),
                                                                ),
                                                                
                                                                if (!isAyCollapsed)
                                                                  Padding(
                                                                    padding: const EdgeInsets.only(left: 14.0),
                                                                    child: Column(
                                                                      crossAxisAlignment: CrossAxisAlignment.start,
                                                                      children: [
                                                                        if (stageDepts.isNotEmpty)
                                                                          ...stageDepts.map((dept) {
                                                                            final isDeptCollapsed = _collapsedNodes.contains(dept.id);
                                                                            final isDeptSelected = controller.selectedNodeId == dept.id;
                                                                            final hod = hods[dept.id];

                                                                            return Column(
                                                                              crossAxisAlignment: CrossAxisAlignment.start,
                                                                              children: [
                                                                                _buildDepartmentNode(
                                                                                  dept: dept,
                                                                                  isCollapsed: isDeptCollapsed,
                                                                                  isSelected: isDeptSelected,
                                                                                  secCount: stageSecs.where((s) => s.departmentId == dept.id && s.academicYear == ay).length,
                                                                                  hodName: hod?.fullName,
                                                                                  onToggle: () => _toggleNode(dept.id),
                                                                                  onSelect: () => controller.selectNode(dept.id),
                                                                                  isDark: isDark,
                                                                                ),

                                                                                if (!isDeptCollapsed)
                                                                                  Padding(
                                                                                    padding: const EdgeInsets.only(left: 14.0),
                                                                                    child: Column(
                                                                                      crossAxisAlignment: CrossAxisAlignment.start,
                                                                                      children: [
                                                                                        if (hod != null && hod.fullName.isNotEmpty)
                                                                                          _buildHodNode(hod: hod, isDark: isDark),

                                                                                        ...List.generate(stageDuration, (index) {
                                                                                          final year = index + 1;
                                                                                          final yrId = '${dept.id}_ay_${ay}_yr_$year';
                                                                                          final isYrCollapsed = _collapsedNodes.contains(yrId);
                                                                                          final yearSecs = stageSecs.where((s) => s.departmentId == dept.id && s.academicYear == ay && s.stageStudyYear == year).toList();
                                                                                          
                                                                                          return Column(
                                                                                            crossAxisAlignment: CrossAxisAlignment.start,
                                                                                            children: [
                                                                                              _buildYearBlockNode(
                                                                                                year: year,
                                                                                                isDark: isDark,
                                                                                                isCollapsed: isYrCollapsed,
                                                                                                onToggle: () => _toggleNode(yrId),
                                                                                              ),
                                                                                              if (!isYrCollapsed)
                                                                                                Padding(
                                                                                                  padding: const EdgeInsets.only(left: 14.0, bottom: 4.0),
                                                                                                  child: yearSecs.isEmpty 
                                                                                                    ? Padding(
                                                                                                        padding: const EdgeInsets.symmetric(vertical: 2.0),
                                                                                                        child: Text('No sections added', style: TextStyle(fontSize: 10, fontStyle: FontStyle.italic, color: isDark ? Colors.white60 : Colors.grey.shade500)),
                                                                                                      )
                                                                                                    : Wrap(
                                                                                                        spacing: 6,
                                                                                                        runSpacing: 4,
                                                                                                        children: yearSecs.map((sec) {
                                                                                                          final isSecSelected = controller.selectedNodeId == sec.id;
                                                                                                          return _buildSectionNode(
                                                                                                            sec: sec,
                                                                                                            isSelected: isSecSelected,
                                                                                                            onSelect: () => controller.selectNode(sec.id),
                                                                                                            isDark: isDark,
                                                                                                          );
                                                                                                        }).toList(),
                                                                                                      ),
                                                                                                ),
                                                                                            ],
                                                                                          );
                                                                                        }),
                                                                                      ],
                                                                                    ),
                                                                                  ),
                                                                              ],
                                                                            );
                                                                          })
                                                                        else ...[
                                                                          if (hods[stage.id] != null && hods[stage.id]!.fullName.isNotEmpty)
                                                                            _buildHodNode(hod: hods[stage.id], isDark: isDark, roleLabel: 'Coordinator'),
                                                                          ...List.generate(stageDuration, (index) {
                                                                            final year = index + 1;
                                                                            final yrId = '${stage.id}_ay_${ay}_yr_$year';
                                                                            final isYrCollapsed = _collapsedNodes.contains(yrId);
                                                                            final yearSecs = stageSecs.where((s) => s.departmentId.isEmpty && s.academicYear == ay && s.stageStudyYear == year).toList();
                                                                            
                                                                            return Column(
                                                                              crossAxisAlignment: CrossAxisAlignment.start,
                                                                              children: [
                                                                                _buildYearBlockNode(
                                                                                  year: year,
                                                                                  isDark: isDark,
                                                                                  isCollapsed: isYrCollapsed,
                                                                                  onToggle: () => _toggleNode(yrId),
                                                                                ),
                                                                                if (!isYrCollapsed)
                                                                                  Padding(
                                                                                    padding: const EdgeInsets.only(left: 14.0, bottom: 4.0),
                                                                                    child: yearSecs.isEmpty 
                                                                                      ? Padding(
                                                                                          padding: const EdgeInsets.symmetric(vertical: 2.0),
                                                                                          child: Text('No sections added', style: TextStyle(fontSize: 10, fontStyle: FontStyle.italic, color: isDark ? Colors.white60 : Colors.grey.shade500)),
                                                                                        )
                                                                                      : Wrap(
                                                                                          spacing: 6,
                                                                                          runSpacing: 4,
                                                                                          children: yearSecs.map((sec) {
                                                                                            final isSecSelected = controller.selectedNodeId == sec.id;
                                                                                            return _buildSectionNode(
                                                                                              sec: sec,
                                                                                              isSelected: isSecSelected,
                                                                                              onSelect: () => controller.selectNode(sec.id),
                                                                                              isDark: isDark,
                                                                                            );
                                                                                          }).toList(),
                                                                                        ),
                                                                                  ),
                                                                              ],
                                                                            );
                                                                          }),
                                                                        ],
                                                                      ],
                                                                    ),
                                                                  ),
                                                              ],
                                                            );
                                                          }).toList(),
                                                        ),
                                                      ),
                                                  ],
                                                );
                                              }).toList(),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                              ],
                            ),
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

  Widget _buildStatChip(String label, String value, bool isDark) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      decoration: BoxDecoration(
        color: isDark ? Colors.white.withValues(alpha: 0.05) : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: isDark ? Colors.white10 : Colors.grey.shade200),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 4,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: Column(
        children: [
          Text(value, style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.w900, fontSize: 14)),
          Text(label, style: const TextStyle(color: AppColors.textSecondaryLight, fontSize: 10, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  Widget _buildRootNode(String name, bool isDark) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E1B4B) : const Color(0xFFEFF6FF),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.3), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.08),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.account_balance_rounded, color: AppColors.primary, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('INSTITUTION / UNIVERSITY', style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.bold, color: AppColors.primary, letterSpacing: 0.5)),
                const SizedBox(height: 2),
                Text(
                  name,
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5, color: AppColors.primary),
                  overflow: TextOverflow.ellipsis,
                ),
              ],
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

    return InkWell(
      onTap: onSelect,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.primary.withValues(alpha: 0.12)
              : (isDark ? const Color(0xFF1E293B) : Colors.white),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isSelected ? AppColors.primary : (isDark ? Colors.white10 : Colors.grey.shade200),
            width: isSelected ? 1.5 : 1,
          ),
          boxShadow: [
            BoxShadow(color: Colors.black.withValues(alpha: 0.02), blurRadius: 6, offset: const Offset(0, 2)),
          ],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: isIntegrated ? AppColors.warning.withValues(alpha: 0.12) : AppColors.success.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                Icons.school_rounded,
                color: isIntegrated ? AppColors.warning : AppColors.success,
                size: 18,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${course.name} (${course.code})',
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5),
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: isIntegrated ? AppColors.warning.withValues(alpha: 0.12) : AppColors.success.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(100),
              ),
              child: Text(
                isIntegrated ? 'INTEGRATED' : 'INDEPENDENT',
                style: TextStyle(
                  fontSize: 9.5,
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
                color: isIntegrated ? AppColors.warning : AppColors.success,
              ),
            ),
          ],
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
      padding: const EdgeInsets.only(top: 6.0, bottom: 4.0),
      child: InkWell(
        onTap: onSelect,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            color: isSelected
                ? AppColors.warning.withValues(alpha: 0.15)
                : (isDark ? Colors.white.withValues(alpha: 0.04) : Colors.amber.shade50.withValues(alpha: 0.4)),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isSelected ? AppColors.warning : (isDark ? Colors.white10 : Colors.amber.shade200),
              width: isSelected ? 1.5 : 1,
            ),
          ),
          child: Row(
            children: [
              const Icon(Icons.schema_rounded, color: AppColors.warning, size: 15),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '${stage.name}',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.warning.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  'STAGE ${stage.sequence}',
                  style: const TextStyle(fontSize: 8.5, fontWeight: FontWeight.bold, color: AppColors.warning),
                ),
              ),
              const SizedBox(width: 6),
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
  }) {
    return Padding(
      padding: const EdgeInsets.only(top: 4.0, bottom: 4.0),
      child: InkWell(
        onTap: onSelect,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
          decoration: BoxDecoration(
            color: isSelected
                ? AppColors.secondary.withValues(alpha: 0.15)
                : (isDark ? Colors.white.withValues(alpha: 0.04) : const Color(0xFFF8FAFC)),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: isSelected ? AppColors.secondary : (isDark ? Colors.white10 : Colors.grey.shade200),
              width: isSelected ? 1.5 : 1,
            ),
          ),
          child: Row(
            children: [
              const Icon(Icons.domain_rounded, color: AppColors.secondary, size: 15),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '${dept.name} (${dept.code})',
                  style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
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
  }) {
    return Padding(
      padding: const EdgeInsets.only(top: 2.0, bottom: 2.0),
      child: InkWell(
        onTap: onSelect,
        borderRadius: BorderRadius.circular(6),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: isSelected ? AppColors.primary.withValues(alpha: 0.1) : Colors.transparent,
            borderRadius: BorderRadius.circular(6),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.class_rounded, color: AppColors.primary, size: 13),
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

  Widget _buildYearBlockNode({
    required int year,
    required bool isDark,
    required VoidCallback onToggle,
    required bool isCollapsed,
  }) {
    return Padding(
      padding: const EdgeInsets.only(top: 4.0, bottom: 2.0),
      child: InkWell(
        onTap: onToggle,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: isDark ? Colors.white.withValues(alpha: 0.05) : Colors.grey.shade100,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.calendar_view_week_rounded, color: isDark ? Colors.white60 : Colors.grey.shade600, size: 14),
              const SizedBox(width: 8),
              Text('Year $year', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11, color: isDark ? Colors.white70 : Colors.grey.shade800)),
              const SizedBox(width: 8),
              Icon(isCollapsed ? Icons.expand_more_rounded : Icons.expand_less_rounded, size: 14, color: isDark ? Colors.white60 : Colors.grey.shade600),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAcademicYearNode({
    required String yearStr,
    required bool isDark,
    required VoidCallback onToggle,
    required bool isCollapsed,
  }) {
    return Padding(
      padding: const EdgeInsets.only(top: 6.0, bottom: 6.0),
      child: InkWell(
        onTap: onToggle,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            color: isDark ? AppColors.primary.withValues(alpha: 0.1) : AppColors.primary.withValues(alpha: 0.05),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppColors.primary.withValues(alpha: 0.2)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.event_note_rounded, color: AppColors.primary, size: 16),
              const SizedBox(width: 8),
              Text('Academic Year: $yearStr', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: AppColors.primary)),
              const SizedBox(width: 8),
              Icon(isCollapsed ? Icons.expand_more_rounded : Icons.expand_less_rounded, size: 16, color: AppColors.primary),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHodNode({
    required dynamic hod,
    required bool isDark,
    String roleLabel = 'HOD',
  }) {
    return Padding(
      padding: const EdgeInsets.only(top: 2.0, bottom: 2.0),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: AppColors.warning.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(6),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.supervisor_account_rounded, color: AppColors.warning, size: 13),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                '$roleLabel: ${hod.fullName} (${hod.email})',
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
