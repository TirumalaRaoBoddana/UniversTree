import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';

class ConfigCardShell extends StatefulWidget {
  final String title;
  final String? subtitle;
  final IconData icon;
  final Color iconColor;
  final Widget? statusWidget;
  final bool isSelected;
  final bool hasError;
  final String? errorMessage;
  final VoidCallback? onRemove;
  final VoidCallback? onDuplicate;
  final Widget child;
  final bool initialExpanded;

  const ConfigCardShell({
    super.key,
    required this.title,
    this.subtitle,
    required this.icon,
    this.iconColor = AppColors.primary,
    this.statusWidget,
    this.isSelected = false,
    this.hasError = false,
    this.errorMessage,
    this.onRemove,
    this.onDuplicate,
    required this.child,
    this.initialExpanded = true,
  });

  @override
  State<ConfigCardShell> createState() => _ConfigCardShellState();
}

class _ConfigCardShellState extends State<ConfigCardShell> {
  late bool _isExpanded;

  @override
  void initState() {
    super.initState();
    _isExpanded = widget.initialExpanded;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeInOut,
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: widget.isSelected
            ? AppColors.primary.withValues(alpha: isDark ? 0.15 : 0.05)
            : (isDark ? AppColors.surfaceDark : Colors.white),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: widget.hasError
              ? AppColors.error
              : (widget.isSelected ? AppColors.primary : (isDark ? Colors.white10 : Colors.grey.shade200)),
          width: widget.isSelected || widget.hasError ? 2 : 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: Column(
          children: [
            // Header Row
            InkWell(
              onTap: () => setState(() => _isExpanded = !_isExpanded),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                color: widget.isSelected ? AppColors.primary.withValues(alpha: 0.08) : Colors.transparent,
                child: Row(
                  children: [
                    Icon(widget.icon, color: widget.iconColor, size: 20),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  widget.title.isNotEmpty ? widget.title : 'Untitled Record',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14,
                                    fontStyle: widget.title.isEmpty ? FontStyle.italic : FontStyle.normal,
                                    color: widget.title.isEmpty ? AppColors.textSecondaryLight : null,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              if (widget.hasError) ...[
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: AppColors.error.withValues(alpha: 0.12),
                                    borderRadius: BorderRadius.circular(100),
                                  ),
                                  child: const Text('Needs attention', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: AppColors.error)),
                                ),
                              ],
                            ],
                          ),
                          if (widget.subtitle != null && widget.subtitle!.isNotEmpty)
                            Text(
                              widget.subtitle!,
                              style: const TextStyle(fontSize: 12, color: AppColors.textSecondaryLight),
                            ),
                        ],
                      ),
                    ),
                    if (widget.statusWidget != null) ...[
                      widget.statusWidget!,
                      const SizedBox(width: 8),
                    ],
                    PopupMenuButton<String>(
                      icon: const Icon(Icons.more_vert_rounded, size: 18),
                      onSelected: (val) {
                        if (val == 'remove' && widget.onRemove != null) {
                          widget.onRemove!();
                        } else if (val == 'duplicate' && widget.onDuplicate != null) {
                          widget.onDuplicate!();
                        }
                      },
                      itemBuilder: (ctx) => [
                        if (widget.onDuplicate != null)
                          const PopupMenuItem(value: 'duplicate', child: Text('Duplicate')),
                        if (widget.onRemove != null)
                          const PopupMenuItem(value: 'remove', child: Text('Remove', style: TextStyle(color: AppColors.error))),
                      ],
                    ),
                    Icon(_isExpanded ? Icons.expand_less_rounded : Icons.expand_more_rounded, size: 20, color: AppColors.textSecondaryLight),
                  ],
                ),
              ),
            ),

            // Animated Collapsible Body
            AnimatedCrossFade(
              firstChild: const SizedBox(width: double.infinity, height: 0),
              secondChild: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Divider(height: 1),
                    const SizedBox(height: 16),
                    widget.child,
                  ],
                ),
              ),
              crossFadeState: _isExpanded ? CrossFadeState.showSecond : CrossFadeState.showFirst,
              duration: const Duration(milliseconds: 220),
            ),
          ],
        ),
      ),
    );
  }
}
