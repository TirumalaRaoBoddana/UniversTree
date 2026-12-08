import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';

class SuggestionChipRow extends StatelessWidget {
  final List<String> suggestions;
  final Set<String> usedSuggestions;
  final ValueChanged<String> onSelected;

  const SuggestionChipRow({
    super.key,
    required this.suggestions,
    this.usedSuggestions = const {},
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      physics: const BouncingScrollPhysics(),
      child: Row(
        children: [
          ...suggestions.map((suggestion) {
            final isUsed = usedSuggestions.contains(suggestion.toLowerCase());

            return Padding(
              padding: const EdgeInsets.only(right: 6.0),
              child: ActionChip(
                avatar: isUsed ? const Icon(Icons.check_rounded, size: 14, color: AppColors.success) : null,
                label: Text(
                  suggestion,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: isUsed ? FontWeight.bold : FontWeight.normal,
                    color: isUsed ? AppColors.success : null,
                  ),
                ),
                backgroundColor: isUsed ? AppColors.success.withValues(alpha: 0.12) : AppColors.primary.withValues(alpha: 0.08),
                side: BorderSide(
                  color: isUsed ? AppColors.success.withValues(alpha: 0.4) : AppColors.primary.withValues(alpha: 0.2),
                ),
                onPressed: () => onSelected(suggestion),
              ),
            );
          }),
          Padding(
            padding: const EdgeInsets.only(right: 6.0),
            child: ActionChip(
              avatar: const Icon(Icons.edit_note_rounded, size: 14, color: AppColors.primary),
              label: const Text('Other...', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.primary)),
              backgroundColor: AppColors.primary.withValues(alpha: 0.08),
              onPressed: () => onSelected(''),
            ),
          ),
        ],
      ),
    );
  }
}
