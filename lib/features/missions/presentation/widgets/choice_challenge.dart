import 'package:flutter/material.dart';
import 'package:pfe_test/core/presentation/animations/fade_slide_in.dart';
import 'package:pfe_test/core/presentation/animations/pressable.dart';
import 'package:pfe_test/features/missions/domain/entities/mission.dart';
import 'package:pfe_test/core/theme/app_theme.dart';

class ChoiceChallenge extends StatefulWidget {
  final Mission mission;
  final Function(dynamic) onAnswerChanged;

  const ChoiceChallenge(
      {super.key, required this.mission, required this.onAnswerChanged});

  @override
  State<ChoiceChallenge> createState() => _ChoiceChallengeState();
}

class _ChoiceChallengeState extends State<ChoiceChallenge> {
  final List<String> _selectedOptions = [];
  String? _selectedSingleOption;

  @override
  Widget build(BuildContext context) {
    final options = widget.mission.options ?? [];
    final isMultiple = widget.mission.type == MissionType.multipleChoice;

    return Column(
      children: [
        for (var index = 0; index < options.length; index++)
          FadeSlideIn.staggered(
            index: index,
            child: _OptionCard(
              text: options[index].toString(),
              isMultiple: isMultiple,
              isSelected: isMultiple
                  ? _selectedOptions.contains(options[index])
                  : _selectedSingleOption == options[index],
              onTap: () => _handleTap(options[index], isMultiple),
            ),
          ),
      ],
    );
  }

  void _handleTap(String option, bool isMultiple) {
    setState(() {
      if (isMultiple) {
        if (_selectedOptions.contains(option)) {
          _selectedOptions.remove(option);
        } else {
          _selectedOptions.add(option);
        }
        widget.onAnswerChanged(_selectedOptions);
      } else {
        _selectedSingleOption = option;
        widget.onAnswerChanged(_selectedSingleOption);
      }
    });
  }
}

class _OptionCard extends StatelessWidget {
  const _OptionCard({
    required this.text,
    required this.isMultiple,
    required this.isSelected,
    required this.onTap,
  });

  final String text;
  final bool isMultiple;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(AppTheme.radiusMd);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Pressable(
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOutCubic,
          decoration: BoxDecoration(
            color: isSelected
                ? AppTheme.primaryColor.withValues(alpha: 0.14)
                : context.colors.surface,
            borderRadius: radius,
            border: Border.all(
              color: isSelected
                  ? AppTheme.primaryColor
                  : context.colors.outlineVariant,
              width: isSelected ? 2 : 1.2,
            ),
          ),
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              borderRadius: radius,
              onTap: onTap,
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                child: Row(
                  children: [
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 250),
                      transitionBuilder: (child, a) => ScaleTransition(
                          scale: CurvedAnimation(
                              parent: a, curve: Curves.easeOutBack),
                          child: child),
                      child: Icon(
                        isMultiple
                            ? (isSelected
                                ? Icons.check_box_rounded
                                : Icons.check_box_outline_blank_rounded)
                            : (isSelected
                                ? Icons.radio_button_checked_rounded
                                : Icons.radio_button_off_rounded),
                        key: ValueKey(isSelected),
                        color: isSelected
                            ? AppTheme.primaryColor
                            : context.colors.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: AnimatedDefaultTextStyle(
                        duration: const Duration(milliseconds: 200),
                        style: context.theme.textTheme.bodyLarge!.copyWith(
                          color: isSelected
                              ? context.colors.onSurface
                              : context.colors.onSurfaceVariant,
                          fontWeight:
                              isSelected ? FontWeight.w700 : FontWeight.w500,
                        ),
                        child: Text(text),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
