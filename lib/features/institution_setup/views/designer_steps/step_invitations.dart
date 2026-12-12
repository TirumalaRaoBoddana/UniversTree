import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../models/course_model.dart';
import '../../../../widgets/app_button.dart';
import '../../controllers/campus_hierarchy_designer_controller.dart';

class StepInvitations extends StatefulWidget {
  final VoidCallback onNext;
  final VoidCallback onBack;

  const StepInvitations({
    super.key,
    required this.onNext,
    required this.onBack,
  });

  @override
  State<StepInvitations> createState() => _StepInvitationsState();
}

class _StepInvitationsState extends State<StepInvitations> {
  int _activeCourseIndex = 0;

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<CampusHierarchyDesignerController>();
    final courses = controller.courses;
    final departments = controller.departments;
    final stages = controller.stages;
    final hods = controller.hods;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (courses.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(32.0),
          child: Text('No courses available to generate invitations.', style: TextStyle(color: AppColors.textSecondaryLight)),
        ),
      );
    }

    if (_activeCourseIndex >= courses.length) {
      _activeCourseIndex = courses.length - 1;
    }
    if (_activeCourseIndex < 0) _activeCourseIndex = 0;

    final CourseModel activeCourse = courses[_activeCourseIndex];
    final courseStages = stages.where((s) => s.courseId == activeCourse.id).toList();
    courseStages.sort((a, b) => a.sequence.compareTo(b.sequence));

    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Step 6: Shareable Invitations',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
          ),
          AppSpacing.verticalXs,
          Text(
            'Generate secure, single-use invitation links for your Stage Coordinators and Department Heads. Links are cryptographically signed.',
            style: TextStyle(color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight, fontSize: 13.5),
          ),
          AppSpacing.verticalLg,

          if (controller.errorMessage != null)
            Container(
              margin: const EdgeInsets.only(bottom: 16),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.error.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.error.withValues(alpha: 0.3)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.error_outline_rounded, color: AppColors.error),
                  const SizedBox(width: 8),
                  Expanded(child: Text(controller.errorMessage!, style: const TextStyle(color: AppColors.error, fontSize: 13))),
                ],
              ),
            ),

          if (controller.successMessage != null)
            Container(
              margin: const EdgeInsets.only(bottom: 16),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.success.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.success.withValues(alpha: 0.3)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.check_circle_outline_rounded, color: AppColors.success),
                  const SizedBox(width: 8),
                  Expanded(child: Text(controller.successMessage!, style: const TextStyle(color: AppColors.success, fontSize: 13, fontWeight: FontWeight.bold))),
                ],
              ),
            ),

          // Horizontal Course Tabs Navigator
          SizedBox(
            height: 48,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: courses.length,
              itemBuilder: (context, index) {
                final course = courses[index];
                final isActive = index == _activeCourseIndex;

                return Padding(
                  padding: const EdgeInsets.only(right: 12.0),
                  child: InkWell(
                    onTap: () {
                      setState(() {
                        _activeCourseIndex = index;
                      });
                    },
                    borderRadius: BorderRadius.circular(100),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      decoration: BoxDecoration(
                        color: isActive ? AppColors.primary : Colors.transparent,
                        borderRadius: BorderRadius.circular(100),
                        border: Border.all(
                          color: isActive ? AppColors.primary : Colors.grey.shade300,
                        ),
                      ),
                      alignment: Alignment.center,
                      child: Row(
                        children: [
                          Icon(
                            Icons.school_rounded,
                            size: 16,
                            color: isActive ? Colors.white : Colors.grey.shade600,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            course.code,
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                              color: isActive ? Colors.white : Colors.grey.shade700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          
          AppSpacing.verticalLg,

          // Active Course Invitations Box
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: isDark ? AppColors.surfaceDark : Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.primary.withValues(alpha: 0.2), width: 1.5),
              boxShadow: [
                BoxShadow(color: Colors.black.withValues(alpha: 0.03), blurRadius: 16, offset: const Offset(0, 4)),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(Icons.mail_rounded, color: AppColors.primary, size: 24),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Active Program', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.textSecondaryLight)),
                          Text(
                            '${activeCourse.name} (${activeCourse.code})',
                            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    IconButton.filledTonal(
                      icon: const Icon(Icons.auto_awesome_rounded, size: 20),
                      tooltip: 'Generate All Links for Program',
                      style: IconButton.styleFrom(
                        backgroundColor: AppColors.primary.withValues(alpha: 0.1),
                        foregroundColor: AppColors.primary,
                      ),
                      onPressed: () => controller.generateBulkHodInvitations(activeCourse.id),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                const Divider(),
                const SizedBox(height: 20),

                if (courseStages.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(12.0),
                    child: Text('No stages configured. Please go back to Step 2.'),
                  )
                else
                  ...courseStages.map((stage) {
                    final stageDepts = departments.where((d) => d.stageId == stage.id).toList();

                    // DIRECT STAGE COORDINATOR
                    if (!stage.hasAcademicUnits || stageDepts.isEmpty) {
                      final hod = hods[stage.id];
                      final hasDetails = hod != null && hod.fullName.isNotEmpty && hod.email.isNotEmpty;
                      final isGenerated = hod?.invitationStatus == 'pending';

                      return Container(
                        margin: const EdgeInsets.only(bottom: 16),
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: AppColors.warning.withValues(alpha: 0.3)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const Icon(Icons.schema_rounded, color: AppColors.warning, size: 18),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(stage.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppColors.warning)),
                                      const Text('Stage / Program Coordinator', style: TextStyle(fontSize: 11, color: AppColors.textSecondaryLight)),
                                    ],
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: isGenerated ? AppColors.success.withValues(alpha: 0.1) : AppColors.warning.withValues(alpha: 0.1),
                                    borderRadius: BorderRadius.circular(100),
                                  ),
                                  child: Text(
                                    isGenerated ? 'SENT' : 'PENDING',
                                    style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: isGenerated ? AppColors.success : AppColors.warning),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            if (hasDetails) ...[
                              Text('Recipient: ${hod.fullName} (${hod.email})', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
                              const SizedBox(height: 14),
                              Row(
                                children: [
                                  Expanded(
                                    child: AppButton(
                                      label: isGenerated ? 'Resend' : 'Generate Link',
                                      icon: Icons.mark_email_read_rounded,
                                      height: 38,
                                      isLoading: controller.isLoading,
                                      onPressed: () => controller.generateHodInvitation(stage.id),
                                    ),
                                  ),
                                  if (isGenerated) ...[
                                    const SizedBox(width: 8),
                                    IconButton.filledTonal(
                                      icon: const Icon(Icons.copy_rounded, size: 18),
                                      tooltip: 'Copy Link',
                                      style: IconButton.styleFrom(
                                        backgroundColor: AppColors.success.withValues(alpha: 0.15),
                                        foregroundColor: AppColors.success,
                                      ),
                                      onPressed: () {
                                        final link = 'https://universtree-3d91e.web.app/auth/activate-faculty?dept=${stage.id}&email=${hod.email}';
                                        Clipboard.setData(ClipboardData(text: link));
                                        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Invitation link copied to clipboard!')));
                                      },
                                    ),
                                  ],
                                ],
                              ),
                            ] else
                              const Text('Please complete Coordinator details in Step 5 first.', style: TextStyle(fontSize: 12, color: AppColors.warning, fontStyle: FontStyle.italic)),
                          ],
                        ),
                      );
                    }

                    // DEPARTMENT HODs
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12.0),
                          child: Row(
                            children: [
                              const Icon(Icons.schema_rounded, color: AppColors.warning, size: 18),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text('Stage: ${stage.name}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppColors.warning)),
                              ),
                            ],
                          ),
                        ),
                        ...stageDepts.map((dept) {
                          final hod = hods[dept.id];
                          final hasDetails = hod != null && hod.fullName.isNotEmpty && hod.email.isNotEmpty;
                          final isGenerated = hod?.invitationStatus == 'pending';

                          return Container(
                            margin: const EdgeInsets.only(bottom: 16),
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: AppColors.secondary.withValues(alpha: 0.3)),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    const Icon(Icons.supervisor_account_rounded, color: AppColors.secondary, size: 18),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text('${dept.name} (${dept.code})', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppColors.secondary)),
                                          const Text('Department Head (HOD)', style: TextStyle(fontSize: 11, color: AppColors.textSecondaryLight)),
                                        ],
                                      ),
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                      decoration: BoxDecoration(
                                        color: isGenerated ? AppColors.success.withValues(alpha: 0.1) : AppColors.warning.withValues(alpha: 0.1),
                                        borderRadius: BorderRadius.circular(100),
                                      ),
                                      child: Text(
                                        isGenerated ? 'SENT' : 'PENDING',
                                        style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: isGenerated ? AppColors.success : AppColors.warning),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                if (hasDetails) ...[
                                  Text('Recipient: ${hod.fullName} (${hod.email})', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
                                  const SizedBox(height: 14),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: AppButton(
                                          label: isGenerated ? 'Resend' : 'Generate Link',
                                          icon: Icons.mark_email_read_rounded,
                                          height: 38,
                                          isLoading: controller.isLoading,
                                          onPressed: () => controller.generateHodInvitation(dept.id),
                                        ),
                                      ),
                                      if (isGenerated) ...[
                                        const SizedBox(width: 8),
                                        IconButton.filledTonal(
                                          icon: const Icon(Icons.copy_rounded, size: 18),
                                          tooltip: 'Copy Link',
                                          style: IconButton.styleFrom(
                                            backgroundColor: AppColors.success.withValues(alpha: 0.15),
                                            foregroundColor: AppColors.success,
                                          ),
                                          onPressed: () {
                                            final link = 'https://universtree-3d91e.web.app/auth/activate-faculty?dept=${dept.id}&email=${hod.email}';
                                            Clipboard.setData(ClipboardData(text: link));
                                            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Invitation link copied to clipboard!')));
                                          },
                                        ),
                                      ],
                                    ],
                                  ),
                                ] else
                                  const Text('Please complete HOD details in Step 5 first.', style: TextStyle(fontSize: 12, color: AppColors.warning, fontStyle: FontStyle.italic)),
                              ],
                            ),
                          );
                        }).toList(),
                      ],
                    );
                  }).toList(),
              ],
            ),
          ),

          AppSpacing.verticalXl,

          Row(
            children: [
              Expanded(
                child: AppButton(
                  label: 'Back',
                  variant: AppButtonVariant.outline,
                  height: 48,
                  onPressed: widget.onBack,
                ),
              ),
              AppSpacing.horizontalMd,
              Expanded(
                child: AppButton(
                  label: _activeCourseIndex < courses.length - 1 ? 'Next Program' : 'Continue to Final Review',
                  height: 48,
                  onPressed: () {
                    if (_activeCourseIndex < courses.length - 1) {
                      setState(() => _activeCourseIndex++);
                    } else {
                      widget.onNext();
                    }
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
