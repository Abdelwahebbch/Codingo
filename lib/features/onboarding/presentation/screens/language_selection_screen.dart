import 'package:flutter/material.dart';
import 'package:pfe_test/features/profile/presentation/providers/progress_provider.dart';
import 'package:provider/provider.dart';
import 'package:pfe_test/core/presentation/animations/fade_slide_in.dart';
import 'package:pfe_test/core/presentation/animations/pressable.dart';
import 'package:pfe_test/core/presentation/widgets/app_widgets.dart';
import 'package:pfe_test/core/theme/app_theme.dart';
import 'package:pfe_test/features/dashboard/presentation/screens/dashboard_screen.dart';
import 'package:pfe_test/features/onboarding/domain/services/onboarding_flow.dart';

class LanguageSelectionScreen extends StatefulWidget {
  final Map<String, String> answers;
  final DateTime? startDate;
  final DateTime? endDate;
  const LanguageSelectionScreen(
      {super.key, required this.answers, this.startDate, this.endDate});

  @override
  State<LanguageSelectionScreen> createState() =>
      _LanguageSelectionScreenState();
}

class _LanguageSelectionScreenState extends State<LanguageSelectionScreen> {
  String? selectedLanguage;

  final List<Map<String, dynamic>> languages = [
    {
      'name': 'Python',
      'icon': Icons.data_object_rounded,
      'color': const Color(0xFF3B82F6)
    },
    {
      'name': 'JavaScript',
      'icon': Icons.javascript_rounded,
      'color': const Color(0xFFEAB308)
    },
    {
      'name': 'Dart',
      'icon': Icons.flutter_dash,
      'color': const Color(0xFF06B6D4)
    },
    {
      'name': 'Java',
      'icon': Icons.coffee_rounded,
      'color': const Color(0xFFF97316)
    },
    {
      'name': 'C++',
      'icon': Icons.memory_rounded,
      'color': const Color(0xFF6366F1)
    },
  ];
  bool isLoading = false;

  /// Suggested from the onboarding answers; preselected when present.
  late final LanguageRecommendation? _recommendation =
      recommendLanguage(widget.answers);

  @override
  void initState() {
    super.initState();
    selectedLanguage = _recommendation?.language;
  }

  Future<void> _start() async {
    final authService = context.read<ProgressProvider>();
    setState(() => isLoading = true);
    try {
      await authService.updateLanguageSelected(selectedLanguage!);
      await authService.completeOnboarding(
          widget.answers, widget.startDate, widget.endDate);
      await authService.getUserInfo();
    } catch (e) {
      debugPrint('LanguageSelection - error: $e');
      if (!mounted) return;
      setState(() => isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Something went wrong. Please try again.')));
      return;
    }
    if (!mounted) return;
    Navigator.pushReplacement(
        context, MaterialPageRoute(builder: (_) => const DashboardScreen()));
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = context.theme.textTheme;
    final recommendation = _recommendation;
    return Scaffold(
      body: AmbientBackground(
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                FadeSlideIn(
                  child: Text("Let's begin!", style: textTheme.headlineMedium),
                ),
                const SizedBox(height: 6),
                FadeSlideIn(
                  delay: const Duration(milliseconds: 60),
                  child: Text('Pick the language you want to learn with',
                      style: textTheme.bodyMedium),
                ),
                if (recommendation != null) ...[
                  const SizedBox(height: 16),
                  FadeSlideIn(
                    delay: const Duration(milliseconds: 120),
                    child: AppCard(
                      padding: const EdgeInsets.all(14),
                      borderColor: AppTheme.accentColor.withValues(alpha: 0.5),
                      child: Row(
                        children: [
                          const IconBadge(
                              icon: Icons.auto_awesome_rounded,
                              color: AppTheme.accentColor,
                              size: 38),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text.rich(
                              TextSpan(children: [
                                TextSpan(
                                    text:
                                        'We suggest ${recommendation.language}: ',
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w700)),
                                TextSpan(text: '${recommendation.reason}.'),
                              ]),
                              style: textTheme.bodyMedium,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 20),
                Expanded(
                  child: GridView.builder(
                    physics: const BouncingScrollPhysics(),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      crossAxisSpacing: 14,
                      mainAxisSpacing: 14,
                      childAspectRatio: 1.05,
                    ),
                    itemCount: languages.length,
                    itemBuilder: (context, index) {
                      final lang = languages[index];
                      final isSelected = selectedLanguage == lang['name'];
                      final Color color = lang['color'];
                      return FadeSlideIn.staggered(
                        index: index + 2,
                        child: Pressable(
                          onTap: () =>
                              setState(() => selectedLanguage = lang['name']),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 300),
                            curve: Curves.easeOutCubic,
                            decoration: BoxDecoration(
                              gradient:
                                  isSelected ? AppTheme.brandGradient : null,
                              color: isSelected ? null : context.colors.surface,
                              borderRadius:
                                  BorderRadius.circular(AppTheme.radiusLg),
                              border: Border.all(
                                color: isSelected
                                    ? Colors.transparent
                                    : context.colors.outlineVariant,
                              ),
                              boxShadow: isSelected
                                  ? [
                                      BoxShadow(
                                        color: AppTheme.primaryColor
                                            .withValues(alpha: 0.4),
                                        blurRadius: 20,
                                        offset: const Offset(0, 8),
                                      )
                                    ]
                                  : const [],
                            ),
                            child: Stack(
                              children: [
                                Center(
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      AnimatedScale(
                                        scale: isSelected ? 1.15 : 1,
                                        duration:
                                            const Duration(milliseconds: 300),
                                        curve: Curves.easeOutBack,
                                        child: Icon(lang['icon'],
                                            size: 42,
                                            color: isSelected
                                                ? Colors.white
                                                : color),
                                      ),
                                      const SizedBox(height: 12),
                                      Text(
                                        lang['name'],
                                        style: textTheme.titleMedium?.copyWith(
                                          fontWeight: FontWeight.w700,
                                          color:
                                              isSelected ? Colors.white : null,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                if (lang['name'] == recommendation?.language)
                                  Positioned(
                                    top: 10,
                                    left: 10,
                                    child: Pill(
                                      label: 'Recommended',
                                      icon: Icons.auto_awesome_rounded,
                                      color: isSelected
                                          ? Colors.white
                                          : AppTheme.accentColor,
                                    ),
                                  ),
                                if (isSelected)
                                  const Positioned(
                                    top: 10,
                                    right: 10,
                                    child: Icon(Icons.check_circle_rounded,
                                        color: Colors.white, size: 22),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 16),
                GradientButton(
                  label: 'START LEARNING',
                  icon: Icons.rocket_launch_rounded,
                  isLoading: isLoading,
                  onPressed: selectedLanguage == null ? null : _start,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
