import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../repositories/firebase_auth_repository.dart';
import '../../../routing/app_routes.dart';
import '../../../widgets/app_button.dart';
import '../../../widgets/app_scaffold.dart';
import '../../../core/widgets/exit_app_dialog.dart';
import '../controllers/campus_hierarchy_designer_controller.dart';
import '../widgets/hierarchy_progress_header.dart';
import '../widgets/live_hierarchy_preview.dart';

import 'designer_steps/step_courses.dart';
import 'designer_steps/step_stages.dart';
import 'designer_steps/step_departments.dart';
import 'designer_steps/step_sections.dart';
import 'designer_steps/step_hod_details.dart';
import 'designer_steps/step_invitations.dart';
import 'designer_steps/step_review_save.dart';

class CampusHierarchyDesignerPage extends StatefulWidget {
  final String institutionId;

  const CampusHierarchyDesignerPage({
    super.key,
    required this.institutionId,
  });

  @override
  State<CampusHierarchyDesignerPage> createState() => _CampusHierarchyDesignerPageState();
}

class _CampusHierarchyDesignerPageState extends State<CampusHierarchyDesignerPage> {
  CampusHierarchyDesignerController? _controller;
  String _collegeName = 'Campus Institution';
  bool _initializing = true;

  @override
  void initState() {
    super.initState();
    _initController();
  }

  Future<void> _initController() async {
    try {
      final user = await FirebaseAuthRepository().getCurrentUser();
      String targetId = widget.institutionId.isNotEmpty ? widget.institutionId : (user?.collegeId ?? '');

      if (targetId.isEmpty && user != null) {
        final regQuery = await FirebaseFirestore.instance
            .collection('college_registration_requests')
            .where('applicantUid', isEqualTo: user.uid)
            .get();

        if (regQuery.docs.isNotEmpty) {
          final docs = regQuery.docs.toList();
          docs.sort((a, b) {
            DateTime parseTime(dynamic val) {
              if (val is Timestamp) return val.toDate();
              if (val is int) return DateTime.fromMillisecondsSinceEpoch(val);
              return DateTime.fromMillisecondsSinceEpoch(0);
            }

            final aTime = parseTime(a.data()['updatedAt'] ?? a.data()['updated_at']);
            final bTime = parseTime(b.data()['updatedAt'] ?? b.data()['updated_at']);
            return bTime.compareTo(aTime);
          });

          final regData = docs.first.data();
          final approvedCollegeId = (regData['collegeId'] as String?)?.trim() ?? '';
          if (approvedCollegeId.isNotEmpty) {
            targetId = approvedCollegeId;
          } else {
            final domain = (regData['institution']?['officialDomain'] as String?)?.trim().toLowerCase();
            if (domain != null && domain.isNotEmpty) {
              targetId = domain.replaceAll('.', '_');
            } else {
              targetId = docs.first.id;
            }
          }
        }
      }

      if (targetId.isNotEmpty) {
        String resolvedName = 'Campus Institution';
        bool alreadyCompleted = false;
        try {
          final collegeDoc = await FirebaseFirestore.instance.collection('colleges').doc(targetId).get();
          if (collegeDoc.exists && collegeDoc.data() != null) {
            final cData = collegeDoc.data()!;
            resolvedName = cData['name'] as String? ?? 'Campus Institution';
            alreadyCompleted = cData['setup_completed'] == true;
          } else if (user?.displayName != null && user!.displayName.isNotEmpty) {
            resolvedName = user.displayName;
          }
        } catch (_) {}

        if (alreadyCompleted && mounted) {
          context.go(AppRoutes.collegeAdminDashboard);
          return;
        }

        if (mounted) {
          setState(() {
            _collegeName = resolvedName;
            _controller = CampusHierarchyDesignerController(targetId);
            _initializing = false;
          });
        }
      } else {
        if (mounted) setState(() => _initializing = false);
      }
    } catch (_) {
      if (mounted) setState(() => _initializing = false);
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  void _showMobilePreviewModal(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return ChangeNotifierProvider.value(
          value: _controller!,
          child: Container(
            height: MediaQuery.of(context).size.height * 0.84,
            decoration: BoxDecoration(
              color: Theme.of(context).brightness == Brightness.dark ? AppColors.surfaceDark : Colors.white,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
            ),
            child: Column(
              children: [
                Container(
                  margin: const EdgeInsets.only(top: 12, bottom: 8),
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(100)),
                ),
                Expanded(
                  child: LiveHierarchyPreview(institutionName: _collegeName, isMobile: true),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_initializing) {
      return const AppScaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    if (_controller == null) {
      return AppScaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.account_balance_outlined, size: 48, color: AppColors.error),
                const SizedBox(height: 12),
                const Text(
                  'Could not resolve your approved campus workspace.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                ),
                const SizedBox(height: 16),
                AppButton(
                  label: 'Sign Out',
                  icon: Icons.logout_rounded,
                  onPressed: () async {
                    await FirebaseAuth.instance.signOut();
                    if (context.mounted) {
                      context.go(AppRoutes.welcome);
                    }
                  },
                ),
              ],
            ),
          ),
        ),
      );
    }

    return ChangeNotifierProvider.value(
      value: _controller!,
      child: Consumer<CampusHierarchyDesignerController>(
        builder: (context, controller, child) {
          return PopScope(
            canPop: false,
            onPopInvokedWithResult: (didPop, result) {
              if (didPop) return;
              if (controller.currentStep > 0) {
                controller.setStep(controller.currentStep - 1);
                return;
              }
              showExitAppDialog(context);
            },
            child: Builder(
              builder: (context) {
          if (!controller.isDraftLoaded) {
            return AppScaffold(
              maxWidth: 1280,
              appBar: AppBar(
                title: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('Campus Hierarchy Designer', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                    Text(
                      _collegeName,
                      style: const TextStyle(fontSize: 11, color: AppColors.textSecondaryLight, fontWeight: FontWeight.normal),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
                automaticallyImplyLeading: false,
              ),
              body: const Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    CircularProgressIndicator(),
                    SizedBox(height: 16),
                    Text('Restoring your workspace...', style: TextStyle(color: AppColors.textSecondaryLight, fontWeight: FontWeight.bold, fontSize: 13)),
                  ],
                ),
              ),
            );
          }

          return AppScaffold(
            maxWidth: 1280,
            appBar: AppBar(
              title: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Campus Hierarchy Designer', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  Text(
                    _collegeName,
                    style: const TextStyle(fontSize: 11, color: AppColors.textSecondaryLight, fontWeight: FontWeight.normal),
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
              automaticallyImplyLeading: false,
              actions: [
                IconButton(
                  icon: const Icon(Icons.account_tree_rounded, size: 20, color: AppColors.primary),
                  tooltip: 'Live Hierarchy Preview',
                  onPressed: () => _showMobilePreviewModal(context),
                ),
                const SizedBox(width: 8),
              ],
            ),
            body: LayoutBuilder(
              builder: (context, constraints) {
                final isWide = constraints.maxWidth >= 800;

                return Column(
                  children: [
                    const HierarchyProgressHeader(),
                    Expanded(
                      child: isWide
                          ? Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  flex: 58,
                                  child: _buildCurrentStepView(controller),
                                ),
                                const SizedBox(width: 16),
                                Expanded(
                                  flex: 42,
                                  child: Padding(
                                    padding: const EdgeInsets.only(right: 8.0, top: 16.0, bottom: 16.0),
                                    child: LiveHierarchyPreview(institutionName: _collegeName),
                                  ),
                                ),
                              ],
                            )
                          : _buildCurrentStepView(controller),
                    ),
                  ],
                );
              },
            ),
          );
              },
            ),
          );
        },
      ),
    );
  }

  Widget _buildCurrentStepView(CampusHierarchyDesignerController controller) {
    switch (controller.currentStep) {
      case 0:
        return StepCourses(onNext: () => controller.setStep(1));
      case 1:
        return StepStages(onNext: () => controller.setStep(2), onBack: () => controller.setStep(0));
      case 2:
        return StepDepartments(onNext: () => controller.setStep(3), onBack: () => controller.setStep(1));
      case 3:
        return StepSections(onNext: () => controller.setStep(4), onBack: () => controller.setStep(2));
      case 4:
        return StepHodDetails(onNext: () => controller.setStep(5), onBack: () => controller.setStep(3));
      case 5:
        return StepInvitations(onNext: () => controller.setStep(6), onBack: () => controller.setStep(4));
      case 6:
        return StepReviewSave(onBack: () => controller.setStep(5));
      default:
        return StepCourses(onNext: () => controller.setStep(1));
    }
  }
}
