import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../widgets/app_button.dart';
import '../../../../widgets/app_card.dart';
import '../../../../widgets/app_text_field.dart';
import '../../controllers/campus_hierarchy_designer_controller.dart';

class StepCourses extends StatelessWidget {
  final VoidCallback onNext;

  const StepCourses({
    super.key,
    required this.onNext,
  });

  String _deriveCode(String name) {
    final clean = name.trim().replaceAll(RegExp(r'[^a-zA-Z0-9]'), '');
    if (clean.isEmpty) return 'CRS';
    if (clean.length <= 3) return clean.toUpperCase();
    return clean.substring(0, 3).toUpperCase();
  }

  void _showAddCourseDialog(BuildContext context, CampusHierarchyDesignerController controller, {String? defaultName, String? defaultCode}) {
    final nameCtrl = TextEditingController(text: defaultName ?? '');
    final codeCtrl = TextEditingController(text: defaultCode ?? '');
    final descCtrl = TextEditingController();
    String typeSelection = 'Independent';
    int durationYears = 4;
    final durCtrl = TextEditingController(text: '4');

    final suggestions = [
      {'name': 'Engineering', 'code': 'ENG'},
      {'name': 'Arts & Science', 'code': 'ARTS'},
      {'name': 'Pre-University', 'code': 'PUC'},
      {'name': 'Management', 'code': 'MGMT'},
      {'name': 'Pharmacy', 'code': 'PHARM'},
      {'name': 'Polytechnic', 'code': 'POLY'},
    ];

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setState) {
          final isDark = Theme.of(context).brightness == Brightness.dark;

          return Dialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
            backgroundColor: isDark ? AppColors.surfaceDark : Colors.white,
            insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Header Row
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: AppColors.primary.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: const Icon(Icons.school_rounded, color: AppColors.primary, size: 22),
                        ),
                        const SizedBox(width: 12),
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Create Academic Course',
                                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                                overflow: TextOverflow.ellipsis,
                              ),
                              Text(
                                'Define a degree stream or academic program',
                                style: TextStyle(fontSize: 11, color: AppColors.textSecondaryLight),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close_rounded, size: 20),
                          onPressed: () => Navigator.pop(ctx),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    const Divider(height: 1),
                    const SizedBox(height: 20),

                    // Quick Suggestion Chips
                    const Text('Quick Suggestions:', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.textSecondaryLight)),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: suggestions.map((s) {
                        final isSelected = nameCtrl.text == s['name'];
                        return InkWell(
                          onTap: () {
                            setState(() {
                              nameCtrl.text = s['name']!;
                              codeCtrl.text = s['code']!;
                            });
                          },
                          borderRadius: BorderRadius.circular(100),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 150),
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              color: isSelected ? AppColors.primary : AppColors.primary.withValues(alpha: 0.08),
                              borderRadius: BorderRadius.circular(100),
                              border: Border.all(
                                color: isSelected ? AppColors.primary : AppColors.primary.withValues(alpha: 0.2),
                              ),
                            ),
                            child: Text(
                              s['name']!,
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                color: isSelected ? Colors.white : AppColors.primary,
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),

                    AppSpacing.verticalLg,

                    // Form Fields
                    AppTextField(controller: nameCtrl, label: 'Course Name', hint: 'e.g. Engineering'),
                    AppSpacing.verticalMd,
                    AppTextField(controller: codeCtrl, label: 'Course Code', hint: 'e.g. ENG'),
                    AppSpacing.verticalMd,
                    AppTextField(controller: descCtrl, label: 'Description (Optional)', hint: 'Optional description'),

                    AppSpacing.verticalLg,

                    // Course Type Interactive Visual Selector Cards
                    const Text('Program Structure Type:', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.textSecondaryLight)),
                    const SizedBox(height: 10),

                    Row(
                      children: [
                        // Independent Card
                        Expanded(
                          child: InkWell(
                            onTap: () => setState(() => typeSelection = 'Independent'),
                            borderRadius: BorderRadius.circular(14),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 200),
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: typeSelection == 'Independent'
                                    ? AppColors.primary.withValues(alpha: 0.1)
                                    : (isDark ? Colors.white.withValues(alpha: 0.05) : const Color(0xFFF8FAFC)),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: typeSelection == 'Independent' ? AppColors.primary : (isDark ? Colors.white10 : Colors.grey.shade300),
                                  width: typeSelection == 'Independent' ? 2 : 1,
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Icon(Icons.school_outlined, size: 18, color: typeSelection == 'Independent' ? AppColors.primary : Colors.grey.shade600),
                                      const SizedBox(width: 6),
                                      Expanded(
                                        child: Text(
                                          'Independent',
                                          style: TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 13,
                                            color: typeSelection == 'Independent' ? AppColors.primary : null,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    'Direct admission, standalone degree stream.',
                                    style: TextStyle(fontSize: 10.5, color: isDark ? Colors.white60 : Colors.grey.shade600, height: 1.3),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),

                        // Integrated Card
                        Expanded(
                          child: InkWell(
                            onTap: () => setState(() => typeSelection = 'Integrated'),
                            borderRadius: BorderRadius.circular(14),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 200),
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: typeSelection == 'Integrated'
                                    ? AppColors.primary.withValues(alpha: 0.1)
                                    : (isDark ? Colors.white.withValues(alpha: 0.05) : const Color(0xFFF8FAFC)),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: typeSelection == 'Integrated' ? AppColors.primary : (isDark ? Colors.white10 : Colors.grey.shade300),
                                  width: typeSelection == 'Integrated' ? 2 : 1,
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Icon(Icons.schema_outlined, size: 18, color: typeSelection == 'Integrated' ? AppColors.primary : Colors.grey.shade600),
                                      const SizedBox(width: 6),
                                      Expanded(
                                        child: Text(
                                          'Integrated',
                                          style: TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 13,
                                            color: typeSelection == 'Integrated' ? AppColors.primary : null,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    'Multi-stage progression (e.g. PUC ➔ Engineering).',
                                    style: TextStyle(fontSize: 10.5, color: isDark ? Colors.white60 : Colors.grey.shade600, height: 1.3),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),

                    if (typeSelection == 'Independent') ...[
                      AppSpacing.verticalLg,
                      const Text('Program Duration (Years):', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.textSecondaryLight)),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          InkWell(
                            onTap: () {
                              if (durationYears > 1) {
                                setState(() {
                                  durationYears--;
                                  durCtrl.text = '$durationYears';
                                });
                              }
                            },
                            borderRadius: BorderRadius.circular(12),
                            child: Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                color: isDark ? Colors.white.withValues(alpha: 0.08) : Colors.grey.shade100,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: isDark ? Colors.white10 : Colors.grey.shade300),
                              ),
                              child: const Icon(Icons.remove_rounded, size: 20, color: AppColors.primary),
                            ),
                          ),
                          const SizedBox(width: 12),
                          SizedBox(
                            width: 70,
                            child: TextField(
                              controller: durCtrl,
                              keyboardType: TextInputType.number,
                              textAlign: TextAlign.center,
                              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                              onChanged: (val) {
                                final parsed = int.tryParse(val);
                                if (parsed != null && parsed > 0) {
                                  setState(() => durationYears = parsed);
                                }
                              },
                              decoration: InputDecoration(
                                contentPadding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
                                filled: true,
                                fillColor: isDark ? AppColors.surfaceDark : Colors.grey.shade50,
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: BorderSide(color: isDark ? Colors.white24 : Colors.grey.shade300),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          InkWell(
                            onTap: () {
                              setState(() {
                                durationYears++;
                                durCtrl.text = '$durationYears';
                              });
                            },
                            borderRadius: BorderRadius.circular(12),
                            child: Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                color: isDark ? Colors.white.withValues(alpha: 0.08) : Colors.grey.shade100,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: isDark ? Colors.white10 : Colors.grey.shade300),
                              ),
                              child: const Icon(Icons.add_rounded, size: 20, color: AppColors.primary),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Text(
                            durationYears == 1 ? 'Year' : 'Years',
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                          ),
                        ],
                      ),
                    ],

                    AppSpacing.verticalXl,

                    // Action Buttons
                    Row(
                      children: [
                        Expanded(
                          child: AppButton(
                            label: 'Cancel',
                            variant: AppButtonVariant.outline,
                            height: 46,
                            onPressed: () => Navigator.pop(ctx),
                          ),
                        ),
                        AppSpacing.horizontalMd,
                        Expanded(
                          child: AppButton(
                            label: 'Add Course',
                            icon: Icons.check_rounded,
                            height: 46,
                            onPressed: () {
                              if (nameCtrl.text.isNotEmpty) {
                                controller.addCourse(
                                  name: nameCtrl.text,
                                  code: codeCtrl.text.isNotEmpty ? codeCtrl.text : _deriveCode(nameCtrl.text),
                                  description: descCtrl.text,
                                  type: typeSelection,
                                  duration: '$durationYears ${durationYears == 1 ? 'year' : 'years'}',
                                );
                                Navigator.pop(ctx);
                              }
                            },
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    ),
  );
}

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<CampusHierarchyDesignerController>();
    final courses = controller.courses;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            "Step 1: Academic Courses",
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
          ),
          AppSpacing.verticalXs,
          Text(
            'Academic Courses represent top-level degree streams or program classifications in your university.',
            style: TextStyle(color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight, fontSize: 13.5),
          ),
          AppSpacing.verticalLg,

          // Educational Explanation Box
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.primary.withValues(alpha: 0.2)),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.info_outline_rounded, color: AppColors.primary, size: 20),
                    SizedBox(width: 8),
                    Text('What is an Academic Course?', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppColors.primary)),
                  ],
                ),
                SizedBox(height: 8),
                Text(
                  'An Academic Course groups related departments together. For example, "Engineering" houses Computer Science and ECE departments, whereas "Arts & Science" houses Mathematics and Physics departments.',
                  style: TextStyle(fontSize: 12.5, height: 1.4),
                ),
              ],
            ),
          ),

          AppSpacing.verticalLg,

          // Prominent Add Course Action Button
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Added Courses (${courses.length})',
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              AppButton(
                label: 'Add Course',
                icon: Icons.add_circle_rounded,
                height: 42,
                onPressed: () => _showAddCourseDialog(context, controller),
              ),
            ],
          ),

          AppSpacing.verticalMd,

          // Course List Cards
          if (courses.isEmpty)
            AppCard(
              child: Padding(
                padding: const EdgeInsets.all(24.0),
                child: Center(
                  child: Column(
                    children: [
                      const Icon(Icons.school_outlined, size: 48, color: AppColors.borderLight),
                      AppSpacing.verticalMd,
                      const Text('No courses added yet.', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                      AppSpacing.verticalXs,
                      const Text('Tap "Add Course" above to start building your hierarchy.'),
                    ],
                  ),
                ),
              ),
            )
          else
            ...courses.map((course) {
              final isSelected = controller.selectedNodeId == course.id;
              final deptCount = controller.departments.where((d) => d.courseId == course.id).length;

              return Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: isSelected ? AppColors.primary.withValues(alpha: 0.1) : (isDark ? AppColors.surfaceDark : Colors.white),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: isSelected ? AppColors.primary : (isDark ? Colors.white10 : Colors.grey.shade200), width: isSelected ? 2 : 1),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(color: AppColors.primary.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(12)),
                      child: const Icon(Icons.school_rounded, color: AppColors.primary, size: 22),
                    ),
                    AppSpacing.horizontalMd,
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('${course.name} (${course.code})', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                          Text('${course.type} • $deptCount Departments', style: const TextStyle(fontSize: 12, color: AppColors.textSecondaryLight)),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.delete_outline_rounded, color: AppColors.error),
                      onPressed: () {
                        showDialog(
                          context: context,
                          builder: (ctx) => AlertDialog(
                            title: Text('Remove ${course.name}?'),
                            content: const Text('Removing this course will also delete all its associated departments and sections.'),
                            actions: [
                              TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
                              ElevatedButton(
                                style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
                                onPressed: () {
                                  controller.removeCourse(course.id);
                                  Navigator.pop(ctx);
                                },
                                child: const Text('Remove', style: TextStyle(color: Colors.white)),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ],
                ),
              );
            }),

          AppSpacing.verticalXl,

          AppButton(
            label: 'Continue to Stages',
            icon: Icons.arrow_forward_rounded,
            isFullWidth: true,
            height: 50,
            onPressed: courses.isNotEmpty ? onNext : null,
          ),
        ],
      ),
    );
  }
}
