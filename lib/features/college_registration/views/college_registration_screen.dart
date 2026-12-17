import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../../models/registration_status.dart';
import '../../../models/institution_website.dart';
import '../../../models/registration_document.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../widgets/app_button.dart';
import '../../../widgets/app_text_field.dart';
import '../../../routing/app_routes.dart';
import '../controllers/college_registration_controller.dart';
import '../../../core/validators/website_validator.dart';
import '../../../core/widgets/exit_app_dialog.dart';

Future<void> _navigateToInstitutionSetup(BuildContext context, {String? preferredInstitutionId}) async {
  String instId = (preferredInstitutionId ?? '').trim();
  if (instId.isEmpty) {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        final userDoc = await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .get();
        final uData = userDoc.data();
        if (uData != null) {
          instId = (uData['collegeId'] ??
                  uData['college_id'] ??
                  uData['tenant_id'] ??
                  uData['institution_id'] ??
                  uData['institutionId'] ??
                  '')
              .toString()
              .trim();
        }
        if (instId.isEmpty) {
          final reqSnap = await FirebaseFirestore.instance
              .collection('college_registration_requests')
              .where('applicantUid', isEqualTo: user.uid)
              .limit(1)
              .get();
          if (reqSnap.docs.isNotEmpty) {
            final rData = reqSnap.docs.first.data();
            instId = (rData['collegeId'] ??
                    rData['college_id'] ??
                    rData['institutionId'] ??
                    rData['institution_id'] ??
                    '')
                .toString()
                .trim();
          }
        }
      }
    } catch (_) {}
  }
  if (!context.mounted) return;
  if (instId.isNotEmpty) {
    context.go('${AppRoutes.institutionSetup}?institutionId=${Uri.encodeComponent(instId)}');
  } else {
    context.go(AppRoutes.institutionSetup);
  }
}

class CollegeRegistrationScreen extends StatelessWidget {
  final String? initialPhoneNumber;
  final String? initialEmail;

  const CollegeRegistrationScreen({
    super.key,
    this.initialPhoneNumber,
    this.initialEmail,
  });

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => CollegeRegistrationController(
        initialPhoneNumber: initialPhoneNumber,
        initialEmail: initialEmail,
      ),
      child: const _CollegeRegistrationBody(),
    );
  }
}

class _CollegeRegistrationBody extends StatefulWidget {
  const _CollegeRegistrationBody();

  @override
  State<_CollegeRegistrationBody> createState() =>
      _CollegeRegistrationBodyState();
}

class _CollegeRegistrationBodyState extends State<_CollegeRegistrationBody> {
  bool _isNavigatingBack = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final controller =
      Provider.of<CollegeRegistrationController>(context, listen: false);
      if (controller.currentStep > 0 ||
          controller.nameController.text.isNotEmpty) {
        setState(() {});
      }
    });
  }

  static const List<String> _steps = [
    'Representative',
    'Institution',
    'Location',
    'Documents',
    'Review',
  ];

  static const List<IconData> _stepIcons = [
    Icons.person_outline_rounded,
    Icons.account_balance_rounded,
    Icons.location_on_rounded,
    Icons.description_rounded,
    Icons.check_circle_outline_rounded,
  ];

  Future<void> _handleTopBarBackNavigation(BuildContext context) async {
    if (_isNavigatingBack) return;

    setState(() {
      _isNavigatingBack = true;
    });

    try {
      final user = FirebaseAuth.instance.currentUser;

      if (user == null || user.isAnonymous) {
        if (context.mounted) context.go(AppRoutes.roleSelection);
        return;
      }

      final uid = user.uid;

      final activeDraft = await FirebaseFirestore.instance
          .collection('college_registration_requests')
          .where('applicantUid', isEqualTo: uid)
          .limit(1)
          .get();

      if (activeDraft.docs.isNotEmpty) {
        final docs = activeDraft.docs.toList();
        final latestData = docs.first.data();
        final status = latestData['status'];

        if (status == 'approved') {
          final approvedInstId = (latestData['collegeId'] ??
                  latestData['college_id'] ??
                  latestData['institutionId'] ??
                  latestData['institution_id'] ??
                  '')
              .toString()
              .trim();
          if (context.mounted) {
            await _navigateToInstitutionSetup(context, preferredInstitutionId: approvedInstId);
          }
          return;
        }
      }

      if (context.mounted) {
        await showExitAppDialog(context);
      }
    } catch (e) {
      if (context.mounted) {
        await showExitAppDialog(context);
      }
    } finally {
      if (mounted) {
        setState(() {
          _isNavigatingBack = false;
        });
      }
    }
  }



  void _showAddWebsiteDialog(
      BuildContext context, CollegeRegistrationController controller, bool isDark,
      {InstitutionWebsite? existingWeb}) {
    final typeController =
    TextEditingController(text: existingWeb?.type ?? '');
    final urlController = TextEditingController(text: existingWeb?.url ?? '');
    final descController =
    TextEditingController(text: existingWeb?.description ?? '');
    String? dialogError;
    bool isSaving = false;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
          shape:
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
          title: Text(
            existingWeb != null
                ? 'Edit Digital Platform'
                : 'Add Institutional Platform',
            style: TextStyle(
              fontWeight: FontWeight.w900,
              fontSize: 18,
              color: isDark ? Colors.white : const Color(0xFF0F172A),
            ),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (dialogError != null) ...[
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.warning
                          .withValues(alpha: isDark ? 0.12 : 0.08),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                          color: AppColors.warning.withValues(alpha: 0.4)),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.warning_amber_rounded,
                            color: AppColors.warning, size: 20),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            dialogError!,
                            style: TextStyle(
                              color: isDark
                                  ? AppColors.warning
                                  : const Color(0xFFB45309),
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              height: 1.4,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
                TextField(
                  controller: typeController,
                  enabled: !isSaving,
                  onChanged: (_) {
                    if (dialogError != null) {
                      setDialogState(() => dialogError = null);
                    }
                  },
                  decoration: InputDecoration(
                    labelText: 'Website Type *',
                    hintText: 'e.g. Student Management System, LMS',
                    filled: true,
                    fillColor: isDark
                        ? Colors.white.withValues(alpha: 0.03)
                        : Colors.grey.shade50,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(
                          color:
                          isDark ? Colors.white12 : Colors.grey.shade300),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(
                          color:
                          isDark ? Colors.white12 : Colors.grey.shade300),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: urlController,
                  enabled: !isSaving,
                  onChanged: (_) {
                    if (dialogError != null) {
                      setDialogState(() => dialogError = null);
                    }
                  },
                  decoration: InputDecoration(
                    labelText: 'Website Address (URL) *',
                    hintText: 'https://...',
                    filled: true,
                    fillColor: isDark
                        ? Colors.white.withValues(alpha: 0.03)
                        : Colors.grey.shade50,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(
                          color:
                          isDark ? Colors.white12 : Colors.grey.shade300),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(
                          color:
                          isDark ? Colors.white12 : Colors.grey.shade300),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: descController,
                  enabled: !isSaving,
                  onChanged: (_) {
                    if (dialogError != null) {
                      setDialogState(() => dialogError = null);
                    }
                  },
                  decoration: InputDecoration(
                    labelText: 'Description (Optional)',
                    filled: true,
                    fillColor: isDark
                        ? Colors.white.withValues(alpha: 0.03)
                        : Colors.grey.shade50,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(
                          color:
                          isDark ? Colors.white12 : Colors.grey.shade300),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(
                          color:
                          isDark ? Colors.white12 : Colors.grey.shade300),
                    ),
                  ),
                ),
              ],
            ),
          ),
          actionsPadding:
          const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
          actions: [
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: isSaving ? null : () => Navigator.of(ctx).pop(),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 48),
                      foregroundColor:
                      isDark ? Colors.white70 : const Color(0xFF64748B),
                      side: BorderSide(
                        color: isDark
                            ? Colors.white.withValues(alpha: 0.16)
                            : Colors.grey.shade300,
                        width: 1.2,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: const Text(
                      'Cancel',
                      style:
                      TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: AppButton(
                    label:
                    existingWeb != null ? 'Save Changes' : 'Add Platform',
                    height: 48,
                    isLoading: isSaving,
                    onPressed: isSaving
                        ? null
                        : () {
                      final typeText = typeController.text.trim();
                      final url = urlController.text.trim();

                      if (typeText.isEmpty) {
                        setDialogState(() => dialogError =
                        'Please tell us what kind of platform this is (like LMS or Portal).');
                        return;
                      }
                      if (url.isEmpty) {
                        setDialogState(() => dialogError =
                        'Please enter the website link for this platform.');
                        return;
                      }

                      final validation = WebsiteValidator.validate(url);
                      if (!validation.isValid) {
                        setDialogState(() =>
                        dialogError = validation.errorMessage);
                        return;
                      }

                      final uri = Uri.tryParse(validation.normalizedUrl);
                      if (uri == null || uri.host.endsWith('.')) {
                        setDialogState(() => dialogError =
                        'The website link looks a bit short or incomplete. Please check it again.');
                        return;
                      }
                      final extractedDomain = uri.host
                          .replaceFirst(RegExp(r'^www\.'), '')
                          .toLowerCase();
                      final domainRegex = RegExp(
                          r'^[a-z0-9]+([\-\.]{1}[a-z0-9]+)*\.[a-z]{2,}$');
                      if (!domainRegex.hasMatch(extractedDomain)) {
                        setDialogState(() => dialogError =
                        'Please make sure the link ends with a valid extension, like .com or .edu.');
                        return;
                      }

                      final verifiedEmail = controller
                          .activeRegistration?.representative.email ??
                          controller.emailController.text;
                      final emailDomain = verifiedEmail
                          .trim()
                          .split('@')
                          .last
                          .toLowerCase();

                      if (emailDomain.isNotEmpty) {
                        final matchStatus =
                        DomainMatchStatusExtension.evaluate(
                            emailDomain, extractedDomain);
                        if (matchStatus == DomainMatchStatus.mismatch) {
                          setDialogState(() => dialogError =
                          'For security, auxiliary platforms must share your official domain (@$emailDomain).');
                          return;
                        }
                      }

                      setDialogState(() => isSaving = true);
                      Navigator.of(ctx).pop();

                      if (existingWeb != null) {
                        controller.updateWebsite(
                          id: existingWeb.id,
                          type: typeText,
                          url: validation.normalizedUrl,
                          description: descController.text.trim(),
                        );
                      } else {
                        controller.addWebsite(
                          type: typeText,
                          url: validation.normalizedUrl,
                          description: descController.text.trim(),
                        );
                      }
                    },
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLoadingState(bool isDark, {required bool isInitialLoad}) {
    return _StepLoadingState(
      title: isInitialLoad
          ? 'We are setting up your college registration...'
          : 'Submitting Application...',
      subtitle: isInitialLoad
          ? 'Retrieving your secure session details.'
          : 'Sending your application for secure review.',
      icon: isInitialLoad
          ? Icons.account_balance_rounded
          : Icons.send_to_mobile_rounded,
      isDark: isDark,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<CollegeRegistrationController>(
      builder: (context, controller, _) {
        final isDark = Theme.of(context).brightness == Brightness.dark;

        return PopScope(
          canPop: false,
          onPopInvokedWithResult: (didPop, result) {
            if (didPop) return;
            if (!controller.isSubmitted && controller.currentStep > 0) {
              controller.previousStep();
              return;
            }
            showExitAppDialog(context);
          },
          child: Scaffold(
            backgroundColor:
            isDark ? const Color(0xFF0B1220) : const Color(0xFFF1F5F9),
            body: SafeArea(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final horizontalPadding =
                  constraints.maxWidth < 600 ? 16.0 : 32.0;
                  final maxWidth = constraints.maxWidth > 1200
                      ? 1120.0
                      : constraints.maxWidth;

                  return Center(
                    child: SingleChildScrollView(
                      padding: EdgeInsets.symmetric(
                          horizontal: horizontalPadding, vertical: 24.0),
                      physics: const BouncingScrollPhysics(),
                      child: ConstrainedBox(
                        constraints: BoxConstraints(maxWidth: maxWidth),
                        child: Builder(
                          builder: (context) {
                            if (controller.isLoading &&
                                !controller.isSubmitted &&
                                controller.nameController.text.isEmpty) {
                              return _buildLoadingState(isDark,
                                  isInitialLoad: true);
                            }
                            if (controller.isSubmitted) {
                              return _ApplicationTrackingView(
                                  controller: controller, isDark: isDark);
                            }
                            if (controller.isFinalSubmitting) {
                              return _buildLoadingState(isDark,
                                  isInitialLoad: false);
                            }

                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                _RegistrationTopBar(
                                  isDark: isDark,
                                  onBack: () =>
                                      _handleTopBarBackNavigation(context),
                                ),
                                const SizedBox(height: 28),
                                _TrackerContent(
                                  currentStep: controller.currentStep,
                                  steps: _steps,
                                  icons: _stepIcons,
                                  isDark: isDark,
                                ),
                                const SizedBox(height: 24),
                                if (controller.errorMessage != null &&
                                    !controller.errorMessage!.toLowerCase().contains('already registered') &&
                                    !controller.errorMessage!.toLowerCase().contains('domain uniqueness')) ...[
                                  _ErrorBanner(
                                    message: controller.errorMessage!,
                                    isDark: isDark,
                                    onRestart: () =>
                                        controller.restartRegistration(context),
                                  ),
                                  const SizedBox(height: 24),
                                ],
                                _buildStepHeader(context, controller, isDark),
                                const SizedBox(height: 20),
                                _buildContentSurface(
                                    context, controller, isDark),
                              ],
                            );
                          },
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildStepHeader(BuildContext context,
      CollegeRegistrationController controller, bool isDark) {
    const titles = [
      'Representative Information',
      'Institution Profile',
      'Campus Location',
      'Authorization Documents',
      'Review & Submit',
    ];

    const descriptions = [
      'Provide details of the official institutional representative.',
      'Provide core institution information and official digital portals.',
      'Search and verify your exact campus geographic location.',
      'Upload official verification and authorization documents.',
      'Review your complete information before final submission.',
    ];

    final index = controller.currentStep.clamp(0, titles.length - 1);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          titles[index],
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w900,
            letterSpacing: -0.5,
            color: isDark ? Colors.white : const Color(0xFF0F172A),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          descriptions[index],
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            color: isDark ? Colors.white60 : const Color(0xFF475569),
            height: 1.5,
          ),
        ),
      ],
    );
  }

  Widget _buildContentSurface(BuildContext context,
      CollegeRegistrationController controller, bool isDark) {
    return Container(
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : Colors.white,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(
          color: isDark
              ? Colors.white.withValues(alpha: 0.05)
              : Colors.grey.shade200,
        ),
        boxShadow: isDark
            ? [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.4),
            blurRadius: 20,
            offset: const Offset(0, 10),
          )
        ]
            : [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 20,
            offset: const Offset(0, 8),
          )
        ],
      ),
      padding:
      EdgeInsets.all(MediaQuery.of(context).size.width < 600 ? 20 : 32),
      child: _buildCurrentStep(context, controller, isDark),
    );
  }

  Widget _buildCurrentStep(BuildContext context,
      CollegeRegistrationController controller, bool isDark) {
    switch (controller.currentStep) {
      case 0:
        return _buildRepresentativeStep(context, controller, isDark);
      case 1:
        return _buildInstitutionStep(context, controller, isDark);
      case 2:
        return _buildLocationStep(context, controller, isDark);
      case 3:
        return _buildDocumentsStep(context, controller, isDark);
      case 4:
        return _buildReviewStep(context, controller, isDark);
      default:
        return const SizedBox.shrink();
    }
  }

  Widget _buildRepresentativeStep(BuildContext context,
      CollegeRegistrationController controller, bool isDark) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppTextField(
          controller: controller.nameController,
          label: 'Representative Full Name',
          hint: 'Enter your full name',
          prefixIcon: const Icon(Icons.person_outline_rounded),
          errorText: controller.nameError,
          maxLength: 60,
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp(r"[a-zA-ZÀ-ÿ\s\-\']"))
          ],
          onChanged: (_) => controller.clearNameError(),
        ),
        const SizedBox(height: 16),
        AppTextField(
          controller: controller.designationController,
          label: 'Official Designation',
          hint: 'e.g. Director, Principal, Registrar',
          prefixIcon: const Icon(Icons.badge_outlined),
          errorText: controller.designationError,
          maxLength: 80,
          inputFormatters: [
            FilteringTextInputFormatter.allow(
                RegExp(r"[a-zA-Z0-9\s\-\.\,\&]"))
          ],
          onChanged: (_) => controller.clearDesignationError(),
        ),
        const SizedBox(height: 20),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: isDark
                ? Colors.white.withValues(alpha: 0.03)
                : Colors.grey.shade50,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isDark
                  ? Colors.white.withValues(alpha: 0.08)
                  : Colors.grey.shade300,
            ),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.mark_email_read_rounded,
                    color: AppColors.primary, size: 20),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Official Institution Email',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: isDark ? Colors.white60 : Colors.grey.shade600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      controller.emailController.text.isNotEmpty
                          ? controller.emailController.text
                          : 'Not provided',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: isDark ? Colors.white : const Color(0xFF0F172A),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding:
                const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: AppColors.success.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: const [
                    Icon(Icons.verified_rounded,
                        color: AppColors.success, size: 14),
                    SizedBox(width: 4),
                    Text(
                      'Verified',
                      style: TextStyle(
                        color: AppColors.success,
                        fontWeight: FontWeight.w800,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        if (!controller.needsPhoneInput &&
            controller.phoneController.text
                    .replaceAll(RegExp(r'[^0-9]'), '')
                    .length >=
                7 &&
            controller.isPhoneVerified)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: isDark
                  ? Colors.white.withValues(alpha: 0.03)
                  : Colors.grey.shade50,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: isDark
                    ? Colors.white.withValues(alpha: 0.08)
                    : Colors.grey.shade300,
              ),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.phone_android_rounded,
                      color: AppColors.primary, size: 20),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Official Office Phone',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: isDark ? Colors.white60 : Colors.grey.shade600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${controller.countryCodeController.text} ${controller.phoneController.text}',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: isDark ? Colors.white : const Color(0xFF0F172A),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding:
                  const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: AppColors.success.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: const [
                      Icon(Icons.verified_rounded,
                          color: AppColors.success, size: 14),
                      SizedBox(width: 4),
                      Text(
                        'Verified',
                        style: TextStyle(
                          color: AppColors.success,
                          fontWeight: FontWeight.w800,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          )
        else
          AppTextField(
            controller: controller.phoneController,
            label: 'Official Office Phone (${controller.countryCodeController.text})',
            hint: 'Enter 10-digit mobile number',
            keyboardType: TextInputType.phone,
            prefixIcon: const Icon(Icons.phone_android_rounded),
            errorText: controller.phoneError,
            onChanged: controller.updateMissingPhoneNumber,
          ),
        const SizedBox(height: 32),
        _NavigationActionBar(
          controller: controller,
          continueLabel: 'Continue to Institution Profile',
          continueIcon: Icons.arrow_forward_rounded,
          isLoading: controller.isLoading,
          isDark: isDark,
          onContinue: () async {
            final success = await controller.nextStep();
            if (!mounted) return;
            if (!success && controller.errorMessage != null) {
              ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                  content: Text(controller.errorMessage!),
                  behavior: SnackBarBehavior.floating));
            }
          },
        ),
      ],
    );
  }

  Widget _buildInstitutionStep(BuildContext context,
      CollegeRegistrationController controller, bool isDark) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Core Information',
            style: Theme.of(context)
                .textTheme
                .titleMedium
                ?.copyWith(fontWeight: FontWeight.w900)),
        const SizedBox(height: 16),
        AppTextField(
          controller: controller.instNameController,
          label: 'Official Institution Name *',
          hint: 'e.g. Example Institute of Technology',
          prefixIcon: const Icon(Icons.account_balance_outlined),
          maxLength: 120,
          inputFormatters: [
            FilteringTextInputFormatter.allow(
                RegExp(r"[a-zA-Z0-9\s\-\.\,\&\(\)]"))
          ],
          onChanged: (_) => controller.clearGlobalError(),
        ),
        const SizedBox(height: 16),
        AppTextField(
          controller: controller.websiteController,
          label: 'Primary Official Website *',
          hint: 'https://www.example.edu',
          prefixIcon: const Icon(Icons.language_outlined),
          keyboardType: TextInputType.url,
          maxLength: 200,
          inputFormatters: [FilteringTextInputFormatter.deny(RegExp(r"\s"))],
          onChanged: (_) => controller.clearGlobalError(),
        ),
        const SizedBox(height: 32),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                'Digital Platforms',
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(fontWeight: FontWeight.w900),
              ),
            ),
            TextButton.icon(
              onPressed: () =>
                  _showAddWebsiteDialog(context, controller, isDark),
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('Add Platform',
                  style: TextStyle(fontWeight: FontWeight.bold)),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
            'Add auxiliary portals like LMS, SMS, admissions, or library platforms.',
            style: TextStyle(
                fontSize: 13,
                color: isDark ? Colors.white60 : Colors.grey.shade600)),
        const SizedBox(height: 16),
        ...controller.additionalWebsites.map((web) {
          return Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: isDark
                  ? Colors.white.withValues(alpha: 0.03)
                  : const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                  color: isDark
                      ? Colors.white.withValues(alpha: 0.1)
                      : Colors.grey.shade300),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        web.type,
                        style: const TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 14),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.edit_rounded,
                              color: AppColors.info, size: 20),
                          onPressed: () => _showAddWebsiteDialog(
                              context, controller, isDark,
                              existingWeb: web),
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete_outline_rounded,
                              color: AppColors.error, size: 20),
                          onPressed: () => controller.removeWebsite(web.id),
                        ),
                      ],
                    ),
                  ],
                ),
                Text(web.url,
                    style: const TextStyle(
                        color: AppColors.primary,
                        fontSize: 13,
                        fontWeight: FontWeight.w600)),
                if (web.description != null &&
                    web.description!.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(web.description!,
                      style: TextStyle(
                          fontSize: 12,
                          color:
                          isDark ? Colors.white60 : Colors.grey.shade600)),
                ],
              ],
            ),
          );
        }),
        const SizedBox(height: 32),
        if (controller.isDomainAlreadyRegistered)
          Container(
            padding: const EdgeInsets.all(28),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: isDark
                    ? [AppColors.warning.withValues(alpha: 0.18), const Color(0xFF1E293B)]
                    : [const Color(0xFFFFFBEB), Colors.white],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(
                color: AppColors.warning.withValues(alpha: 0.5),
                width: 1.5,
              ),
              boxShadow: [
                BoxShadow(
                  color: AppColors.warning.withValues(alpha: 0.1),
                  blurRadius: 24,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.warning.withValues(alpha: 0.2),
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.warning.withValues(alpha: 0.25),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.domain_disabled_rounded,
                    color: AppColors.warning,
                    size: 32,
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  'Institution Already Registered',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontWeight: FontWeight.w900,
                    color: isDark ? Colors.white : const Color(0xFF0F172A),
                    fontSize: 20,
                    letterSpacing: -0.4,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  'The domain @${controller.detectedDomain} is already claimed or currently undergoing verification. Each institution is permitted a single active workspace.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: isDark ? Colors.white70 : const Color(0xFF64748B),
                    fontSize: 13.5,
                    height: 1.6,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 28),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => controller.clearGlobalError(),
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(0, 52),
                          foregroundColor: isDark ? Colors.white70 : const Color(0xFF475569),
                          side: BorderSide(
                            color: isDark ? Colors.white.withValues(alpha: 0.2) : Colors.grey.shade300,
                            width: 1.5,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        child: const Text(
                          'Edit Details',
                          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: AppButton(
                        label: 'Return Home',
                        icon: Icons.home_rounded,
                        height: 52,
                        onPressed: () => context.go(AppRoutes.welcome),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          )
        else
          _NavigationActionBar(
            controller: controller,
            continueLabel: 'Continue to Campus Location',
            continueIcon: Icons.arrow_forward_rounded,
            isLoading: controller.isLoading,
            isDark: isDark,
            onContinue: () async {
              final success = await controller.nextStep();
              if (!mounted) return;
              if (!success && controller.errorMessage != null && !controller.isDomainAlreadyRegistered) {
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                    content: Text(controller.errorMessage!),
                    behavior: SnackBarBehavior.floating));
              }
            },
          ),
      ],
    );
  }

  Widget _buildLocationStep(BuildContext context,
      CollegeRegistrationController controller, bool isDark) {
    final double currentLat = controller.selectedLocation?.latitude ?? 13.0827;
    final double currentLng = controller.selectedLocation?.longitude ?? 80.2707;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Campus Location',
            style: Theme.of(context)
                .textTheme
                .titleMedium
                ?.copyWith(fontWeight: FontWeight.w900)),
        const SizedBox(height: 8),
        Text(
          'Search for your institution to securely identify its exact geographical boundaries.',
          style: TextStyle(
              fontSize: 13,
              color: isDark ? Colors.white60 : const Color(0xFF475569)),
        ),
        const SizedBox(height: 20),
        AppTextField(
          controller: controller.locationSearchController,
          hint: 'Search for campus...',
          prefixIcon: const Icon(Icons.search_rounded),
          suffixIcon: AnimatedSwitcher(
            duration: const Duration(milliseconds: 200),
            child: controller.isLocationLoading
                ? const Padding(
              padding: EdgeInsets.all(12.0),
              child: SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2)),
            )
                : const SizedBox.shrink(),
          ),
          onChanged: controller.onLocationSearchChanged,
        ),
        AnimatedSize(
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOutCubic,
          child: controller.searchResults.isNotEmpty
              ? Padding(
            padding: const EdgeInsets.only(top: 8.0),
            child: Container(
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF1E293B) : Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                    color: isDark
                        ? Colors.white.withValues(alpha: 0.1)
                        : Colors.grey.shade300),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.05),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  )
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: Material(
                  color: Colors.transparent,
                  child: Column(
                    children: controller.searchResults.map((result) {
                      return InkWell(
                        onTap: () async {
                          FocusScope.of(context).unfocus();
                          await controller.selectSearchResult(result);
                        },
                        child: Padding(
                          padding: const EdgeInsets.all(12.0),
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: AppColors.primary
                                      .withValues(alpha: 0.1),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: const Icon(
                                    Icons.location_on_rounded,
                                    color: AppColors.primary,
                                    size: 20),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment:
                                  CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      result.institutionName,
                                      style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 14),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      result.secondaryAddress,
                                      style: TextStyle(
                                          fontSize: 12,
                                          color: isDark
                                              ? Colors.white60
                                              : Colors.grey.shade600),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ),
            ),
          )
              : const SizedBox.shrink(),
        ),
        const SizedBox(height: 24),
        Container(
          height: 260,
          width: double.infinity,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
                color: AppColors.primary.withValues(alpha: 0.3), width: 1.5),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: _DeferredCampusMap(
              isDark: isDark,
              initialLat: currentLat,
              initialLng: currentLng,
              markers: controller.mapMarkers.isNotEmpty
                  ? controller.mapMarkers
                  : {
                Marker(
                  markerId: const MarkerId('default_marker'),
                  position: LatLng(currentLat, currentLng),
                  infoWindow:
                  const InfoWindow(title: 'Select campus above'),
                ),
              },
              onMapCreated: controller.onMapCreated,
            ),
          ),
        ),
        if (controller.selectedLocation != null) ...[
          const SizedBox(height: 32),
          Text('Review Postal Address',
              style: Theme.of(context)
                  .textTheme
                  .titleSmall
                  ?.copyWith(fontWeight: FontWeight.w900)),
          const SizedBox(height: 16),
          AppTextField(
            controller: controller.addressLine1Controller,
            label: 'Address Line 1 *',
            onChanged: (_) => controller.markAddressAsEdited(),
          ),
          const SizedBox(height: 16),
          AppTextField(
            controller: controller.addressLine2Controller,
            label: 'Address Line 2 (Optional)',
            onChanged: (_) => controller.markAddressAsEdited(),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: AppTextField(
                  controller: controller.cityController,
                  label: 'City / Town *',
                  onChanged: (_) => controller.markAddressAsEdited(),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: AppTextField(
                  controller: controller.districtController,
                  label: 'District *',
                  onChanged: (_) => controller.markAddressAsEdited(),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: AppTextField(
                  controller: controller.stateController,
                  label: 'State / Province *',
                  onChanged: (_) => controller.markAddressAsEdited(),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: AppTextField(
                  controller: controller.postalCodeController,
                  label: 'Postal / PIN Code *',
                  keyboardType: TextInputType.number,
                  onChanged: (_) => controller.markAddressAsEdited(),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          AppTextField(
            controller: controller.countryController,
            label: 'Country *',
            onChanged: (_) => controller.markAddressAsEdited(),
          ),
        ],
        const SizedBox(height: 32),
        _NavigationActionBar(
          controller: controller,
          continueLabel: 'Continue to Documents',
          continueIcon: Icons.arrow_forward_rounded,
          isLoading: controller.isLoading,
          isDark: isDark,
          onContinue: () async {
            final success = await controller.nextStep();
            if (!mounted) return;
            if (!success && controller.errorMessage != null) {
              ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                  content: Text(controller.errorMessage!),
                  behavior: SnackBarBehavior.floating));
            }
          },
        ),
      ],
    );
  }

  Widget _buildDocumentsStep(BuildContext context,
      CollegeRegistrationController controller, bool isDark) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _InfoBox(
          icon: Icons.shield_rounded,
          text:
          'Documents are safely stored and accessed only by authorized reviewers.',
          isDark: isDark,
        ),
        const SizedBox(height: 32),
        Text('Authorization Documents',
            style: Theme.of(context)
                .textTheme
                .titleMedium
                ?.copyWith(fontWeight: FontWeight.w900)),
        const SizedBox(height: 8),
        Text(
            'Upload official documents that prove you are authorized to represent the institution. PDF, JPG, PNG files up to 10 MB are accepted.',
            style: TextStyle(
                fontSize: 13,
                height: 1.5,
                color: isDark ? Colors.white60 : const Color(0xFF475569))),
        const SizedBox(height: 24),
        _DocumentUploadSection(
          controller: controller,
          sectionNumber: 1,
          title: 'Proof of Authority',
          isRequired: true,
          description: 'Official Appointment or Authorization Letter',
          documentType: 'Proof of Authority',
          isDark: isDark,
        ),
        const SizedBox(height: 24),
        _DocumentUploadSection(
          controller: controller,
          sectionNumber: 2,
          title: 'Institution Recognition',
          isRequired: true,
          description: 'Accreditation, Recognition, or Government Approval',
          documentType: 'Institution Recognition',
          isDark: isDark,
        ),
        const SizedBox(height: 24),
        _DocumentUploadSection(
          controller: controller,
          sectionNumber: 3,
          title: 'Supporting Document',
          isRequired: false,
          description: 'Optional additional evidence',
          documentType: 'Additional Supporting Document',
          isDark: isDark,
        ),
        const SizedBox(height: 32),
        _NavigationActionBar(
          controller: controller,
          continueLabel: 'Continue to Review',
          continueIcon: Icons.checklist_rtl_rounded,
          isLoading: controller.isLoading,
          isDark: isDark,
          onContinue: () async {
            final success = await controller.nextStep();
            if (!mounted) return;
            if (!success && controller.errorMessage != null) {
              ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                  content: Text(controller.errorMessage!),
                  behavior: SnackBarBehavior.floating));
            }
          },
        ),
      ],
    );
  }

  Widget _buildReviewStep(BuildContext context,
      CollegeRegistrationController controller, bool isDark) {
    final isResubmission = controller.activeRegistration?.status ==
        RegistrationStatus.additionalInformationRequired ||
        controller.isEditingResubmission;

    final requestedChanges =
        controller.activeRegistration?.review.requestedChanges;
    final showWarningBanner = isResubmission &&
        requestedChanges != null &&
        requestedChanges.isNotEmpty &&
        !controller.hasMadeCorrections;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (showWarningBanner)
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: isDark
                  ? AppColors.warning.withValues(alpha: 0.12)
                  : const Color(0xFFFFFBEB),
              borderRadius: BorderRadius.circular(16),
              border:
              Border.all(color: AppColors.warning.withValues(alpha: 0.5)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.edit_note_rounded,
                        color: AppColors.warning, size: 24),
                    const SizedBox(width: 8),
                    Text(
                      'Action Required by Reviewer',
                      style: TextStyle(
                        fontWeight: FontWeight.w900,
                        color: isDark
                            ? AppColors.warning
                            : const Color(0xFF92400E),
                        fontSize: 15,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  requestedChanges,
                  style: TextStyle(
                    color: isDark
                        ? Colors.orange.shade200
                        : const Color(0xFFB45309),
                    height: 1.4,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          )
        else if (isResubmission && controller.hasMadeCorrections)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: isDark
                  ? AppColors.success.withValues(alpha: 0.1)
                  : const Color(0xFFF0FDF4),
              borderRadius: BorderRadius.circular(14),
              border:
              Border.all(color: AppColors.success.withValues(alpha: 0.3)),
            ),
            child: Row(
              children: [
                const Icon(Icons.check_circle_outline_rounded,
                    color: AppColors.success, size: 22),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Corrections automatically registered. Please review your details and submit below.',
                    style: TextStyle(
                      color: isDark
                          ? Colors.green.shade300
                          : const Color(0xFF15803D),
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          )
        else
          _InfoBox(
            icon: Icons.fact_check_outlined,
            text:
            'Please review all information carefully. Once submitted, your application will enter the verification workflow.',
            isDark: isDark,
          ),
        const SizedBox(height: 32),
        _ReviewSection(
          title: 'Representative Details',
          icon: Icons.person_outline_rounded,
          isDark: isDark,
          onEdit: () => controller.startEditingStep(0),
          children: [
            _ReviewRow(label: 'Name', value: controller.nameController.text),
            _ReviewRow(
                label: 'Designation',
                value: controller.designationController.text),
            _ReviewRow(
                label: 'Email',
                value: controller.emailController.text,
                verified: controller.isEmailVerified),
            _ReviewRow(
                label: 'Phone',
                value:
                '${controller.countryCodeController.text} ${controller.phoneController.text}',
                verified: controller.isPhoneVerified),
          ],
        ),
        const SizedBox(height: 16),
        _ReviewSection(
          title: 'Institution Profile',
          icon: Icons.account_balance_outlined,
          isDark: isDark,
          onEdit: () => controller.startEditingStep(1),
          children: [
            _ReviewRow(
                label: 'Name', value: controller.instNameController.text),
            _ReviewRow(
                label: 'Website', value: controller.websiteController.text),
            _ReviewRow(
                label: 'Digital Portals',
                value:
                '${controller.additionalWebsites.length} platform(s) registered'),
            _ReviewRow(
                label: 'Domain',
                value: '@${controller.detectedDomain}',
                verified: true),
          ],
        ),
        const SizedBox(height: 16),
        _ReviewSection(
          title: 'Campus Location',
          icon: Icons.location_on_outlined,
          isDark: isDark,
          onEdit: () => controller.startEditingStep(2),
          children: [
            _ReviewRow(
                label: 'Address',
                value: controller.selectedLocation?.formattedAddress ??
                    'Not selected'),
            _ReviewRow(
                label: 'City',
                value: controller.selectedLocation?.city ?? 'Not available'),
            _ReviewRow(
                label: 'State',
                value: controller.selectedLocation?.state ?? 'Not available'),
            _ReviewRow(
                label: 'Country',
                value: controller.selectedLocation?.country ?? 'Not available'),
          ],
        ),
        const SizedBox(height: 16),
        _ReviewSection(
          title: 'Authorization',
          icon: Icons.description_outlined,
          isDark: isDark,
          onEdit: () => controller.startEditingStep(3),
          children: [
            _ReviewRow(
                label: 'Files',
                value:
                '${controller.uploadedDocuments.length} document(s) safely uploaded'),
          ],
        ),
        const SizedBox(height: 40),
        _NavigationActionBar(
          controller: controller,
          continueLabel: isResubmission
              ? 'Submit Corrections'
              : 'Submit Official Application',
          continueIcon: Icons.send_rounded,
          isLoading: controller.isFinalSubmitting,
          isDark: isDark,
          onContinue: () async {
            final success = await controller.submitFinalApplication();
            if (!mounted) return;
            if (!success && controller.errorMessage != null) {
              ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                  content: Text(controller.errorMessage!),
                  behavior: SnackBarBehavior.floating));
            }
          },
        ),
      ],
    );
  }
}

class _ApplicationTrackingView extends StatelessWidget {
  final CollegeRegistrationController controller;
  final bool isDark;

  const _ApplicationTrackingView({
    required this.controller,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final status =
        controller.activeRegistration?.status ?? RegistrationStatus.submitted;
    final institutionName =
        controller.activeRegistration?.institution.name ??
            controller.instNameController.text.trim();
    final submittedDate =
        controller.activeRegistration?.review.submittedAt ??
            controller.activeRegistration?.createdAt ??
            DateTime.now();
    final formattedDate =
    DateFormat('MMMM d, yyyy • h:mm a').format(submittedDate);

    final rejectionReason =
        controller.activeRegistration?.review.rejectionReason ??
            controller.activeRegistration?.review.reviewerNotes ??
            'No specific reason provided by platform operations.';
    final requestedChanges =
        controller.activeRegistration?.review.requestedChanges ??
            controller.activeRegistration?.review.reviewerNotes ??
            'Please review your application details and supporting documents.';

    final isApproved = status == RegistrationStatus.approved;
    final isRejected = status == RegistrationStatus.rejected;
    final isChangesRequired =
        status == RegistrationStatus.additionalInformationRequired;

    final primaryColor = isApproved
        ? AppColors.success
        : isRejected
        ? AppColors.error
        : isChangesRequired
        ? Colors.purple
        : AppColors.primary;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 600),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                padding: const EdgeInsets.all(32),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: isDark
                        ? [
                      primaryColor.withValues(alpha: 0.20),
                      const Color(0xFF1E293B)
                    ]
                        : [primaryColor.withValues(alpha: 0.08), Colors.white],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(
                    color: primaryColor.withValues(alpha: 0.3),
                    width: 1.5,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: primaryColor.withValues(alpha: 0.08),
                      blurRadius: 24,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: primaryColor,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: primaryColor.withValues(alpha: 0.4),
                            blurRadius: 16,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: Icon(
                        isApproved
                            ? Icons.verified_rounded
                            : isRejected
                            ? Icons.cancel_rounded
                            : isChangesRequired
                            ? Icons.edit_note_rounded
                            : Icons.mark_email_read_rounded,
                        color: Colors.white,
                        size: 38,
                      ),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      isApproved
                          ? 'Institution Approved!'
                          : isRejected
                          ? 'Application Not Approved'
                          : isChangesRequired
                          ? 'Action Required'
                          : 'Application Submitted!',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -0.5,
                        color: isDark ? Colors.white : const Color(0xFF0F172A),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      institutionName.isNotEmpty
                          ? institutionName
                          : 'Your Institution Workspace',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: primaryColor,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      isApproved
                          ? 'Your college workspace has been successfully provisioned on Universtree.'
                          : isRejected
                          ? 'Unfortunately, your request to register this institution has been declined.'
                          : isChangesRequired
                          ? 'The platform review team has requested corrections to your application.'
                          : 'Your application is securely recorded and pending review by the Universtree Governance Team.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 14,
                        height: 1.5,
                        color:
                        isDark ? Colors.white70 : const Color(0xFF64748B),
                      ),
                    ),
                    if (isRejected) ...[
                      const SizedBox(height: 20),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: isDark
                              ? Colors.red.shade900.withValues(alpha: 0.4)
                              : Colors.red.shade50,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: Colors.red.shade300),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Administrator Notes / Reason:',
                              style: TextStyle(
                                color: isDark
                                    ? Colors.red.shade300
                                    : Colors.red.shade900,
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              rejectionReason,
                              style: TextStyle(
                                color: isDark
                                    ? Colors.red.shade100
                                    : Colors.red.shade800,
                                fontSize: 14,
                                height: 1.4,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    if (isChangesRequired) ...[
                      const SizedBox(height: 20),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: isDark
                              ? Colors.purple.shade900.withValues(alpha: 0.35)
                              : Colors.purple.shade50,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: Colors.purple.shade300),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Requested Corrections from Reviewer:',
                              style: TextStyle(
                                color: isDark
                                    ? Colors.purple.shade200
                                    : Colors.purple.shade900,
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              requestedChanges,
                              style: TextStyle(
                                color: isDark
                                    ? Colors.purple.shade100
                                    : Colors.purple.shade800,
                                fontSize: 14,
                                height: 1.4,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 24),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 8),
                      decoration: BoxDecoration(
                        color: isDark
                            ? Colors.black26
                            : Colors.white.withValues(alpha: 0.8),
                        borderRadius: BorderRadius.circular(20),
                        border:
                        Border.all(color: primaryColor.withValues(alpha: 0.2)),
                      ),
                      child: Text(
                        'Submitted on $formattedDate',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color:
                          isDark ? Colors.white70 : const Color(0xFF475569),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              Container(
                padding: const EdgeInsets.all(28),
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF1E293B) : Colors.white,
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(
                    color: isDark
                        ? Colors.white.withValues(alpha: 0.06)
                        : Colors.grey.shade200,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: isDark
                          ? Colors.black26
                          : Colors.black.withValues(alpha: 0.02),
                      blurRadius: 16,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Verification Workflow',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -0.3,
                        color: isDark ? Colors.white : const Color(0xFF0F172A),
                      ),
                    ),
                    const SizedBox(height: 28),
                    _TimelineStep(
                      title: 'Application Received',
                      subtitle:
                      'All documents, location, and details successfully logged.',
                      isCompleted: true,
                      isActive: false,
                      isDark: isDark,
                      date: submittedDate,
                    ),
                    _TimelineDivider(
                      isCompleted: status.value != 'submitted' &&
                          status.value != 'resubmitted',
                      isDark: isDark,
                    ),
                    _TimelineStep(
                      title: 'Administrative Review',
                      subtitle:
                      'Governance team verifies institutional credentials & ownership.',
                      isCompleted: isApproved || isRejected,
                      isActive: status.value == 'submitted' ||
                          status.value == 'under_review' ||
                          status.value == 'resubmitted' ||
                          isChangesRequired,
                      isDark: isDark,
                      icon: isChangesRequired
                          ? Icons.edit_note_rounded
                          : Icons.rate_review_rounded,
                      color:
                      isChangesRequired ? Colors.purple : AppColors.primary,
                    ),
                    _TimelineDivider(
                      isCompleted: isApproved || isRejected,
                      color: isRejected ? AppColors.error : AppColors.primary,
                      isDark: isDark,
                    ),
                    _TimelineStep(
                      title: isRejected
                          ? 'Application Rejected'
                          : 'Workspace Activation',
                      subtitle: isRejected
                          ? 'Review the rejection note above for details.'
                          : 'Instant provisioning of college portal & admin privileges.',
                      isCompleted: isApproved || isRejected,
                      isActive: isApproved || isRejected,
                      isDark: isDark,
                      icon: isRejected
                          ? Icons.cancel_rounded
                          : Icons.domain_verification_rounded,
                      color: isRejected ? AppColors.error : AppColors.primary,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 28),
              if (isApproved) ...[
                AppButton(
                  label: 'Design Your Campus',
                  icon: Icons.account_tree_rounded,
                  variant: AppButtonVariant.primary,
                  isFullWidth: true,
                  height: 56,
                  onPressed: () => _navigateToInstitutionSetup(context),
                ),
              ] else if (isRejected) ...[
                AppButton(
                  label: 'Start New Application',
                  icon: Icons.refresh_rounded,
                  variant: AppButtonVariant.primary,
                  isFullWidth: true,
                  height: 56,
                  isLoading: controller.isLoading,
                  onPressed: () async {
                    await controller.startFreshAfterRejection();
                  },
                ),
                const SizedBox(height: 12),
                AppButton(
                  label: 'Sign Out',
                  icon: Icons.logout_rounded,
                  variant: AppButtonVariant.outline,
                  isFullWidth: true,
                  height: 52,
                  onPressed: () async {
                    await FirebaseAuth.instance.signOut();
                    if (context.mounted) context.go(AppRoutes.welcome);
                  },
                ),
              ] else if (isChangesRequired) ...[
                AppButton(
                  label: 'Edit & Resubmit Application',
                  icon: Icons.edit_note_rounded,
                  variant: AppButtonVariant.primary,
                  isFullWidth: true,
                  height: 56,
                  onPressed: () {
                    controller.unlockForEditing();
                  },
                ),
                const SizedBox(height: 16),
                AppButton(
                  label: 'Refresh Status',
                  icon: Icons.refresh_rounded,
                  variant: AppButtonVariant.outline,
                  isFullWidth: true,
                  height: 56,
                  isLoading: controller.isLoading,
                  onPressed: () async {
                    await controller.loadActiveRegistration();
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Status refreshed successfully.'),
                          behavior: SnackBarBehavior.floating,
                        ),
                      );
                    }
                  },
                ),
              ] else ...[
                AppButton(
                  label: 'Refresh Status',
                  icon: Icons.refresh_rounded,
                  variant: AppButtonVariant.primary,
                  isFullWidth: true,
                  height: 56,
                  isLoading: controller.isLoading,
                  onPressed: () async {
                    await controller.loadActiveRegistration();
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Status refreshed successfully.'),
                          behavior: SnackBarBehavior.floating,
                        ),
                      );
                    }
                  },
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _TimelineStep extends StatelessWidget {
  final String title;
  final String? subtitle;
  final DateTime? date;
  final bool isCompleted;
  final bool isActive;
  final bool isDark;
  final IconData icon;
  final Color color;

  const _TimelineStep({
    required this.title,
    this.subtitle,
    this.date,
    required this.isCompleted,
    required this.isActive,
    required this.isDark,
    this.icon = Icons.radio_button_unchecked_rounded,
    this.color = AppColors.primary,
  });

  @override
  Widget build(BuildContext context) {
    final displayColor = isCompleted || isActive
        ? color
        : (isDark ? Colors.white38 : Colors.grey.shade400);
    final cardBgColor = isActive
        ? color.withValues(alpha: isDark ? 0.12 : 0.05)
        : Colors.transparent;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Column(
          children: [
            const SizedBox(height: 12),
            AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: isCompleted
                    ? displayColor
                    : (isDark ? const Color(0xFF1E293B) : Colors.white),
                shape: BoxShape.circle,
                border: Border.all(
                  color: isCompleted ? Colors.transparent : displayColor,
                  width: isActive ? 3 : 2,
                ),
                boxShadow: isActive
                    ? [
                  BoxShadow(
                    color: displayColor.withValues(alpha: 0.35),
                    blurRadius: 14,
                    spreadRadius: 2,
                  )
                ]
                    : [],
              ),
              child: Center(
                child: isCompleted
                    ? const Icon(Icons.check_rounded,
                    size: 18, color: Colors.white)
                    : (isActive
                    ? Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    color: displayColor,
                    shape: BoxShape.circle,
                  ),
                )
                    : Icon(icon,
                    size: 16,
                    color: displayColor.withValues(alpha: 0.5))),
              ),
            ),
          ],
        ),
        const SizedBox(width: 18),
        Expanded(
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: cardBgColor,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color:
                isActive ? color.withValues(alpha: 0.2) : Colors.transparent,
                width: 1.5,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        title,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: isActive || isCompleted
                              ? FontWeight.w900
                              : FontWeight.w600,
                          color: isActive || isCompleted
                              ? (isDark
                              ? Colors.white
                              : const Color(0xFF0F172A))
                              : (isDark
                              ? Colors.white60
                              : Colors.grey.shade600),
                          letterSpacing: -0.2,
                        ),
                      ),
                    ),
                    if (date != null) ...[
                      const SizedBox(width: 12),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: isDark ? Colors.black26 : Colors.grey.shade100,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                              color: isDark
                                  ? Colors.white10
                                  : Colors.grey.shade300),
                        ),
                        child: Text(
                          DateFormat('MMM d').format(date!),
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color:
                            isDark ? Colors.white70 : Colors.grey.shade700,
                          ),
                        ),
                      ),
                    ]
                  ],
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 6),
                  Text(
                    subtitle!,
                    style: TextStyle(
                      fontSize: 13,
                      height: 1.5,
                      color: isActive
                          ? (isDark ? Colors.white70 : const Color(0xFF475569))
                          : (isDark ? Colors.white54 : const Color(0xFF64748B)),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _TimelineDivider extends StatelessWidget {
  final bool isCompleted;
  final Color color;
  final bool isDark;

  const _TimelineDivider({
    required this.isCompleted,
    this.color = AppColors.primary,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 36,
      margin: const EdgeInsets.only(left: 15, top: 2, bottom: 2),
      alignment: Alignment.centerLeft,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        width: 2.5,
        decoration: BoxDecoration(
          color: isCompleted
              ? color
              : (isDark ? Colors.white12 : Colors.grey.shade300),
          borderRadius: BorderRadius.circular(2),
        ),
      ),
    );
  }
}

class _RegistrationTopBar extends StatelessWidget {
  final bool isDark;
  final bool isLoading;
  final VoidCallback onBack;

  const _RegistrationTopBar({
    required this.isDark,
    this.isLoading = false,
    required this.onBack,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          decoration: BoxDecoration(
            color:
            isDark ? Colors.white.withValues(alpha: 0.05) : Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isDark
                  ? Colors.white.withValues(alpha: 0.1)
                  : Colors.grey.shade300,
            ),
            boxShadow: isDark
                ? []
                : [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 8,
                offset: const Offset(0, 2),
              )
            ],
          ),
          child: IconButton(
            onPressed: onBack,
            tooltip: 'Back',
            icon: isLoading
                ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.arrow_back_rounded, size: 20),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Text(
            'Institution Registration',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w900,
              letterSpacing: -0.3,
              color: isDark ? Colors.white : const Color(0xFF0F172A),
            ),
          ),
        ),
      ],
    );
  }
}

class _TrackerContent extends StatelessWidget {
  final int currentStep;
  final List<String> steps;
  final List<IconData> icons;
  final bool isDark;

  const _TrackerContent({
    required this.currentStep,
    required this.steps,
    required this.icons,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 750;

        final content = Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: List.generate(
            steps.length * 2 - 1,
                (i) {
              if (i % 2 == 0) {
                final index = i ~/ 2;
                return _TrackerStep(
                  label: steps[index],
                  icon: icons[index],
                  active: index == currentStep,
                  completed: index < currentStep,
                  isDark: isDark,
                );
              } else {
                final index = i ~/ 2;
                if (compact) {
                  return _TrackerLine(
                    active: index < currentStep,
                    isDark: isDark,
                    compact: true,
                  );
                }
                return Expanded(
                  child: _TrackerLine(
                    active: index < currentStep,
                    isDark: isDark,
                    compact: false,
                  ),
                );
              }
            },
          ),
        );

        return Container(
          width: double.infinity,
          padding: EdgeInsets.symmetric(
            horizontal: compact ? 0 : AppSpacing.xl,
            vertical: AppSpacing.xl,
          ),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF1E293B) : Colors.white,
            borderRadius: BorderRadius.circular(28),
            border: Border.all(
              color: isDark
                  ? Colors.white.withValues(alpha: 0.05)
                  : Colors.grey.shade200,
            ),
            boxShadow: isDark
                ? [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.4),
                blurRadius: 20,
                offset: const Offset(0, 10),
              )
            ]
                : [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.03),
                blurRadius: 20,
                offset: const Offset(0, 8),
              )
            ],
          ),
          child: compact
              ? SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: content,
          )
              : content,
        );
      },
    );
  }
}

class _TrackerStep extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool active;
  final bool completed;
  final bool isDark;

  const _TrackerStep({
    required this.label,
    required this.icon,
    required this.active,
    required this.completed,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 96,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _ProgressBadge(
            icon: icon,
            active: active,
            completed: completed,
            isDark: isDark,
          ),
          const SizedBox(height: 10),
          AnimatedDefaultTextStyle(
            duration: const Duration(milliseconds: 300),
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12,
              height: 1.25,
              letterSpacing: -0.2,
              fontWeight: active
                  ? FontWeight.w900
                  : (completed ? FontWeight.w700 : FontWeight.w600),
              color: active
                  ? (isDark ? Colors.white : const Color(0xFF0F172A))
                  : (completed
                  ? AppColors.success
                  : (isDark ? Colors.white38 : Colors.grey.shade400)),
            ),
            child: Text(label),
          ),
        ],
      ),
    );
  }
}

class _TrackerLine extends StatelessWidget {
  final bool active;
  final bool isDark;
  final bool compact;

  const _TrackerLine({
    required this.active,
    required this.isDark,
    required this.compact,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 44,
      alignment: Alignment.center,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeInOutCubic,
        height: 3,
        width: compact ? 36 : double.infinity,
        margin: const EdgeInsets.symmetric(horizontal: 8),
        decoration: BoxDecoration(
          color: isDark
              ? Colors.white.withValues(alpha: 0.05)
              : Colors.grey.shade200,
          borderRadius: BorderRadius.circular(2),
        ),
        child: LayoutBuilder(
          builder: (context, constraints) {
            return AnimatedContainer(
              duration: const Duration(milliseconds: 500),
              curve: Curves.easeInOutCubic,
              alignment: Alignment.centerLeft,
              width: active ? constraints.maxWidth : 0,
              height: 3,
              decoration: BoxDecoration(
                color: AppColors.success,
                borderRadius: BorderRadius.circular(2),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _ProgressBadge extends StatelessWidget {
  final IconData icon;
  final bool active;
  final bool completed;
  final bool isDark;

  const _ProgressBadge({
    required this.icon,
    required this.active,
    required this.completed,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    Color badgeColor;
    Color iconColor;

    if (completed) {
      badgeColor = AppColors.success;
      iconColor = Colors.white;
    } else if (active) {
      badgeColor = AppColors.primary;
      iconColor = Colors.white;
    } else {
      badgeColor =
      isDark ? Colors.white.withValues(alpha: 0.05) : Colors.grey.shade200;
      iconColor = isDark ? Colors.white38 : Colors.grey.shade400;
    }

    return AnimatedContainer(
      duration: const Duration(milliseconds: 400),
      curve: Curves.easeOutCubic,
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        color: badgeColor,
        shape: BoxShape.circle,
        boxShadow: active
            ? [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.3),
            blurRadius: 12,
            spreadRadius: 2,
            offset: const Offset(0, 4),
          )
        ]
            : [],
        border: !completed && !active
            ? Border.all(
          color: isDark ? Colors.white12 : Colors.grey.shade300,
          width: 1.5,
        )
            : null,
      ),
      child: Center(
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 300),
          transitionBuilder: (child, anim) =>
              ScaleTransition(scale: anim, child: child),
          child: Icon(
            completed ? Icons.check_rounded : icon,
            key: ValueKey<String>('${completed}_$active'),
            size: completed ? 24 : 20,
            color: iconColor,
          ),
        ),
      ),
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  final String message;
  final bool isDark;
  final VoidCallback? onRestart;

  const _ErrorBanner({
    required this.message,
    required this.isDark,
    this.onRestart,
  });

  @override
  Widget build(BuildContext context) {
    const baseColor = AppColors.warning;
    final isSessionExpired = message.contains('Security session expired');

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: baseColor.withValues(alpha: isDark ? 0.12 : 0.08),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: baseColor.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.warning_amber_rounded,
                  color: baseColor, size: 22),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  message,
                  style: TextStyle(
                    color: isDark ? baseColor : const Color(0xFF92400E),
                    fontWeight: FontWeight.w600,
                    fontSize: 13.5,
                    height: 1.4,
                  ),
                ),
              ),
            ],
          ),
          if (isSessionExpired && onRestart != null) ...[
            const SizedBox(height: 16),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: baseColor,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: onRestart,
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: const Text('Restart Registration',
                  style: TextStyle(fontWeight: FontWeight.bold)),
            )
          ]
        ],
      ),
    );
  }
}

class _StepLoadingState extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final bool isDark;

  const _StepLoadingState({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 80),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Stack(
              alignment: Alignment.center,
              children: [
                Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: isDark
                          ? [
                        AppColors.primary.withValues(alpha: 0.2),
                        AppColors.primary.withValues(alpha: 0.05)
                      ]
                          : [
                        AppColors.primary.withValues(alpha: 0.1),
                        AppColors.primary.withValues(alpha: 0.02)
                      ],
                    ),
                    border: Border.all(
                      color: AppColors.primary.withValues(alpha: 0.3),
                      width: 2,
                    ),
                  ),
                ),
                const SizedBox(
                  width: 56,
                  height: 56,
                  child: CircularProgressIndicator(
                    strokeWidth: 3.5,
                    valueColor:
                    AlwaysStoppedAnimation<Color>(AppColors.primary),
                  ),
                ),
                Icon(icon, color: AppColors.primary, size: 28),
              ],
            ),
            const SizedBox(height: 32),
            Text(
              title,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w900,
                letterSpacing: -0.5,
                color: isDark ? Colors.white : const Color(0xFF0F172A),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13.5,
                height: 1.5,
                color: isDark ? Colors.white60 : const Color(0xFF475569),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoBox extends StatelessWidget {
  final IconData icon;
  final String text;
  final bool isDark;

  const _InfoBox({
    required this.icon,
    required this.text,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: isDark ? 0.12 : 0.08),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.3)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: AppColors.primary, size: 22),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                color:
                isDark ? AppColors.primaryLight : const Color(0xFF1E3A8A),
                fontWeight: FontWeight.w600,
                fontSize: 13.5,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DocumentUploadSection extends StatelessWidget {
  final CollegeRegistrationController controller;
  final int sectionNumber;
  final String title;
  final bool isRequired;
  final String description;
  final String documentType;
  final bool isDark;

  const _DocumentUploadSection({
    required this.controller,
    required this.sectionNumber,
    required this.title,
    required this.isRequired,
    required this.description,
    required this.documentType,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final existingDocIndex = controller.uploadedDocuments
        .indexWhere((d) => d.type == documentType);
    final hasDocument = existingDocIndex != -1;
    final doc =
    hasDocument ? controller.uploadedDocuments[existingDocIndex] : null;

    final progress = controller.uploadProgress[documentType];
    final isUploading = progress != null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              '$sectionNumber. $title',
              style: TextStyle(
                  fontWeight: FontWeight.w900,
                  fontSize: 15,
                  color: isDark ? Colors.white : const Color(0xFF0F172A)),
            ),
            const SizedBox(width: 6),
            if (isRequired)
              const Text('*',
                  style: TextStyle(
                      color: AppColors.warning,
                      fontWeight: FontWeight.bold,
                      fontSize: 16)),
            const Spacer(),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: isDark
                    ? Colors.white.withValues(alpha: 0.05)
                    : Colors.grey.shade200,
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                isRequired ? 'Required' : 'Optional',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: isDark ? Colors.white60 : Colors.grey.shade700,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          description,
          style: TextStyle(
            fontSize: 13,
            color: isDark ? Colors.white60 : const Color(0xFF475569),
          ),
        ),
        const SizedBox(height: 14),
        if (isUploading)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: isDark
                  ? Colors.white.withValues(alpha: 0.03)
                  : Colors.grey.shade50,
              borderRadius: BorderRadius.circular(14),
              border:
              Border.all(color: AppColors.primary.withValues(alpha: 0.3)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Uploading document...',
                        style: TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 13)),
                    Text('${(progress * 100).toInt()}%',
                        style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: AppColors.primary)),
                  ],
                ),
                const SizedBox(height: 10),
                LinearProgressIndicator(
                  value: progress,
                  backgroundColor: AppColors.primary.withValues(alpha: 0.1),
                  valueColor:
                  const AlwaysStoppedAnimation<Color>(AppColors.primary),
                  borderRadius: BorderRadius.circular(4),
                ),
              ],
            ),
          )
        else if (hasDocument && doc != null)
          _UploadedDocumentCard(
            document: doc,
            isDark: isDark,
            onReplace: () {
              controller.pickAndUploadDocument(documentType);
            },
            onDelete: () {
              controller.removeDocument(documentType);
            },
          )
        else
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: controller.isLoading
                  ? null
                  : () => controller.pickAndUploadDocument(documentType),
              icon: const Icon(Icons.upload_file_rounded, size: 18),
              label: const Padding(
                padding: EdgeInsets.symmetric(vertical: 14),
                child: Text('Upload Document',
                    style:
                    TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
              ),
              style: OutlinedButton.styleFrom(
                foregroundColor:
                isDark ? AppColors.primaryLight : AppColors.primary,
                side: BorderSide(
                  color: isDark
                      ? Colors.white.withValues(alpha: 0.16)
                      : Colors.grey.shade300,
                  width: 1.2,
                ),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
              ),
            ),
          ),
      ],
    );
  }
}

class _UploadedDocumentCard extends StatelessWidget {
  final RegistrationDocument document;
  final VoidCallback onReplace;
  final VoidCallback onDelete;
  final bool isDark;

  const _UploadedDocumentCard({
    required this.document,
    required this.onReplace,
    required this.onDelete,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final fileName = document.originalFileName;
    final sizeKb = (document.sizeBytes / 1024).toStringAsFixed(1);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color:
        isDark ? Colors.white.withValues(alpha: 0.03) : Colors.grey.shade50,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: AppColors.success.withValues(alpha: 0.4),
          width: 1.5,
        ),
      ),
      child: Row(
        children: [
          const Icon(Icons.check_circle_rounded,
              color: AppColors.success, size: 22),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  fileName,
                  style: const TextStyle(
                      fontWeight: FontWeight.w800, fontSize: 13.5),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  '$sizeKb KB • Uploaded successfully',
                  style: TextStyle(
                    fontSize: 11.5,
                    color: isDark ? Colors.white60 : Colors.grey.shade600,
                  ),
                ),
              ],
            ),
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                onPressed: onReplace,
                icon: const Icon(Icons.refresh_rounded, size: 18),
                color: AppColors.primary,
                tooltip: 'Replace',
              ),
              IconButton(
                onPressed: onDelete,
                icon: const Icon(Icons.delete_outline_rounded, size: 18),
                color: AppColors.error,
                tooltip: 'Delete',
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ReviewSection extends StatelessWidget {
  final String title;
  final IconData icon;
  final bool isDark;
  final VoidCallback? onEdit;
  final List<Widget> children;

  const _ReviewSection({
    required this.title,
    required this.icon,
    required this.isDark,
    this.onEdit,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color:
        isDark ? Colors.white.withValues(alpha: 0.03) : Colors.grey.shade50,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark
              ? Colors.white.withValues(alpha: 0.08)
              : Colors.grey.shade300,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Icon(
                    icon,
                    size: 20,
                    color: AppColors.primary,
                  ),
                  const SizedBox(width: 10),
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w900,
                      color: isDark ? Colors.white : const Color(0xFF0F172A),
                    ),
                  ),
                ],
              ),
              if (onEdit != null)
                TextButton.icon(
                  onPressed: onEdit,
                  icon: const Icon(Icons.edit_rounded, size: 16),
                  label: const Text('Edit',
                      style: TextStyle(
                          fontWeight: FontWeight.w800, fontSize: 12.5)),
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    foregroundColor: AppColors.primary,
                  ),
                )
            ],
          ),
          const SizedBox(height: 12),
          ...children,
        ],
      ),
    );
  }
}

class _ReviewRow extends StatelessWidget {
  final String label;
  final String value;
  final bool verified;

  const _ReviewRow({
    required this.label,
    required this.value,
    this.verified = false,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Text(
              label,
              style: TextStyle(
                fontSize: 12.5,
                color: isDark ? Colors.white60 : Colors.grey.shade600,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Expanded(
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    value.isEmpty ? 'Not provided' : value,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: isDark ? Colors.white : const Color(0xFF0F172A),
                    ),
                  ),
                ),
                if (verified)
                  const Padding(
                    padding: EdgeInsets.only(left: 6),
                    child: Icon(
                      Icons.verified_rounded,
                      color: AppColors.success,
                      size: 18,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _NavigationActionBar extends StatelessWidget {
  final CollegeRegistrationController controller;
  final String continueLabel;
  final IconData continueIcon;
  final VoidCallback? onContinue;
  final bool isLoading;
  final bool isDark;

  const _NavigationActionBar({
    required this.controller,
    this.continueLabel = 'Continue',
    this.continueIcon = Icons.arrow_forward_rounded,
    this.onContinue,
    this.isLoading = false,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final isEditingReview = controller.isEditingFromReview;

    final handleNextStep = onContinue ?? () async {
      final success = await controller.nextStep();
      if (!context.mounted) return;
      if (!success && controller.errorMessage != null) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(controller.errorMessage!),
            behavior: SnackBarBehavior.floating));
      }
    };

    final showBack = controller.currentStep > 0;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppButton(
          label: continueLabel,
          icon: continueIcon,
          isFullWidth: true,
          height: 54,
          isLoading: isLoading,
          onPressed: handleNextStep,
        ),

        if (isEditingReview) ...[
          const SizedBox(height: 12),
          AppButton(
            label: 'Save & Return to Review',
            icon: Icons.fact_check_rounded,
            isFullWidth: true,
            height: 54,
            isLoading: isLoading,
            onPressed: () async {
              final success = await controller.saveChangesAndReturnToReview();
              if (!context.mounted) return;
              if (!success && controller.errorMessage != null) {
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                    content: Text(controller.errorMessage!),
                    behavior: SnackBarBehavior.floating));
              }
            },
          ),
        ],

        if (showBack) ...[
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: isLoading ? null : () async {
              final success = await controller.previousStep();
              if (!context.mounted) return;
              if (!success && controller.errorMessage != null) {
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                    content: Text(controller.errorMessage!),
                    behavior: SnackBarBehavior.floating));
              }
            },
            icon: const Icon(Icons.arrow_back_rounded, size: 18),
            label: const Text(
              'Back to Previous Step',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5),
            ),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(double.infinity, 54),
              foregroundColor:
              isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
              side: BorderSide(
                color: isDark
                    ? Colors.white.withValues(alpha: 0.16)
                    : Colors.grey.shade300,
                width: 1.2,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 18),
            ),
          ),
        ],
      ],
    );
  }
}
class _DeferredCampusMap extends StatefulWidget {
  final bool isDark;
  final double initialLat;
  final double initialLng;
  final Set<Marker> markers;
  final void Function(GoogleMapController) onMapCreated;

  const _DeferredCampusMap({
    required this.isDark,
    required this.initialLat,
    required this.initialLng,
    required this.markers,
    required this.onMapCreated,
  });

  @override
  State<_DeferredCampusMap> createState() => _DeferredCampusMapState();
}

class _DeferredCampusMapState extends State<_DeferredCampusMap> {
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    Future<void>.delayed(const Duration(milliseconds: 180), () {
      if (mounted) setState(() => _ready = true);
    });
  }

  @override
  Widget build(BuildContext context) {
    if (!_ready) {
      return Container(
        color: widget.isDark ? const Color(0xFF1E293B) : const Color(0xFFF1F5F9),
        alignment: Alignment.center,
        child: const SizedBox(
          width: 24,
          height: 24,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
      );
    }
    return GoogleMap(
      onMapCreated: widget.onMapCreated,
      initialCameraPosition: CameraPosition(
        target: LatLng(widget.initialLat, widget.initialLng),
        zoom: 14.0,
      ),
      markers: widget.markers,
      myLocationEnabled: false,
      myLocationButtonEnabled: false,
      zoomControlsEnabled: true,
    );
  }
}
