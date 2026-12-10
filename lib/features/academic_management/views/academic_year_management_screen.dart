import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../models/academic_period_model.dart';
import '../../../repositories/firebase_auth_repository.dart';
import '../../../widgets/app_button.dart';
import '../../../widgets/app_scaffold.dart';
import '../../../widgets/app_text_field.dart';

class AcademicYearManagementScreen extends StatefulWidget {
  final String institutionId;

  const AcademicYearManagementScreen({
    super.key,
    required this.institutionId,
  });

  @override
  State<AcademicYearManagementScreen> createState() => _AcademicYearManagementScreenState();
}

class _AcademicYearManagementScreenState extends State<AcademicYearManagementScreen> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  bool _loading = true;
  String _institutionId = '';
  List<AcademicPeriodModel> _academicYears = [];

  @override
  void initState() {
    super.initState();
    _loadAcademicYears();
  }

  Future<void> _loadAcademicYears() async {
    setState(() => _loading = true);
    try {
      final user = await FirebaseAuthRepository().getCurrentUser();
      _institutionId = widget.institutionId.isNotEmpty ? widget.institutionId : (user?.collegeId ?? '');

      if (_institutionId.isNotEmpty) {
        final snap = await _firestore
            .collection('colleges')
            .doc(_institutionId)
            .collection('academic_periods')
            .get();

        if (mounted) {
          setState(() {
            _academicYears = snap.docs.map((d) => AcademicPeriodModel.fromMap(d.data(), d.id)).toList();
          });
        }
      }
    } catch (e) {
      debugPrint('Error loading academic years: $e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _showAddYearDialog() {
    final nameCtrl = TextEditingController(text: '2027-2028');
    DateTime startDate = DateTime(2027, 6, 1);
    DateTime endDate = DateTime(2028, 5, 31);

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Row(
          children: [
            Icon(Icons.calendar_today_rounded, color: AppColors.primary),
            SizedBox(width: 8),
            Text('Add Academic Year'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AppTextField(controller: nameCtrl, label: 'Academic Year Name', hint: 'e.g. 2027-2028'),
            AppSpacing.verticalMd,
            Text('Start Date: ${startDate.toString().split(' ')[0]}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
            Text('End Date: ${endDate.toString().split(' ')[0]}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
            onPressed: () async {
              if (nameCtrl.text.isNotEmpty && _institutionId.isNotEmpty) {
                final yearRef = _firestore
                    .collection('colleges')
                    .doc(_institutionId)
                    .collection('academic_periods')
                    .doc();

                final newYear = AcademicPeriodModel(
                  id: yearRef.id,
                  institutionId: _institutionId,
                  name: nameCtrl.text.trim(),
                  startDate: startDate,
                  endDate: endDate,
                  status: 'upcoming',
                );

                await yearRef.set(newYear.toMap());
                if (!ctx.mounted) return;
                Navigator.pop(ctx);
                _loadAcademicYears();
              }
            },
            child: const Text('Create Year', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return AppScaffold(
      maxWidth: 1000,
      appBar: AppBar(
        title: const Text('Academic Year Management', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => context.pop(),
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Institutional Academic Calendars', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                      AppButton(
                        label: 'Add Academic Year',
                        icon: Icons.add_circle_rounded,
                        height: 42,
                        onPressed: _showAddYearDialog,
                      ),
                    ],
                  ),
                  AppSpacing.verticalMd,

                  if (_academicYears.isEmpty)
                    Container(
                      padding: const EdgeInsets.all(32),
                      decoration: BoxDecoration(
                        color: isDark ? AppColors.surfaceDark : Colors.white,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: isDark ? Colors.white10 : Colors.grey.shade200),
                      ),
                      child: const Center(
                        child: Text('No academic years configured yet. Tap "Add Academic Year" above.'),
                      ),
                    )
                  else
                    ..._academicYears.map((year) {
                      final isActive = year.status == 'active';

                      return Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: isDark ? AppColors.surfaceDark : Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: isActive ? AppColors.success : (isDark ? Colors.white10 : Colors.grey.shade200)),
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.calendar_month_rounded, color: isActive ? AppColors.success : AppColors.primary, size: 24),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(year.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                                  Text('Duration: ${year.startDate.toString().split(' ')[0]} to ${year.endDate.toString().split(' ')[0]}', style: const TextStyle(fontSize: 11, color: AppColors.textSecondaryLight)),
                                ],
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: isActive ? AppColors.success.withValues(alpha: 0.12) : AppColors.primary.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(100),
                              ),
                              child: Text(
                                year.status.toUpperCase(),
                                style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: isActive ? AppColors.success : AppColors.primary),
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                ],
              ),
            ),
    );
  }
}
