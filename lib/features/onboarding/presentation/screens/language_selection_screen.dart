import 'package:flutter/material.dart';
import 'package:pfe_test/features/profile/presentation/providers/progress_provider.dart';
import 'package:provider/provider.dart';
<<<<<<< HEAD
import 'package:pfe_test/core/presentation/animations/fade_slide_in.dart';
import 'package:pfe_test/core/presentation/animations/pressable.dart';
import 'package:pfe_test/core/presentation/widgets/app_widgets.dart';
=======
>>>>>>> e07e4b2ad482001b8beef722c8ab79cf8fa74042
import 'package:pfe_test/core/theme/app_theme.dart';
import 'package:pfe_test/features/dashboard/presentation/screens/dashboard_screen.dart';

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
<<<<<<< HEAD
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
=======
    {'name': 'Python', 'icon': Icons.code, 'color': Colors.blue},
    {'name': 'JavaScript', 'icon': Icons.javascript, 'color': Colors.yellow},
    {'name': 'Dart', 'icon': Icons.computer, 'color': Colors.cyan},
    {'name': 'Java', 'icon': Icons.coffee, 'color': Colors.orange},
    {'name': 'C++', 'icon': Icons.terminal, 'color': Colors.blueAccent},
>>>>>>> e07e4b2ad482001b8beef722c8ab79cf8fa74042
  ];
  bool isLoading = false;

  @override
  void initState() {
    super.initState();
    if (widget.answers["journey"] == "High School Student") {
      if (widget.answers["student_objective_"] == "Learn the basics") {
        selectedLanguage = "Python";
      }
    }
    if (widget.answers["journey"] == "Self-Taught Explorer") {
      if (widget.answers["explorer_objective"] ==
          "Build my own apps or websites") {
        if (widget.answers["student_objective_"] == "Learn the basics_") {
          languages.removeAt(0);
          selectedLanguage = "JavaScript";
        }
      } else if (widget.answers["explorer_objective"] ==
          "Start a career in tech") {
        widget.answers["student_objective_"] = "Learn the basics";
        selectedLanguage = "Python";
      } else {
        if (widget.answers["student_objective_"] == "Learn the basics") {
          selectedLanguage = "Python";
        }
      }
    }
  }

<<<<<<< HEAD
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
                const SizedBox(height: 28),
                Expanded(
                  child: GridView.builder(
                    physics: const BouncingScrollPhysics(),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      crossAxisSpacing: 14,
                      mainAxisSpacing: 14,
                      childAspectRatio: 1.05,
=======
  @override
  Widget build(BuildContext context) {
    final authService = Provider.of<ProgressProvider>(context, listen: false);
    return SafeArea(
      child: Scaffold(
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 40),
                Text(
                  "Let's begin !",
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                const SizedBox(height: 8),
                const Text(
                  "Select the language you familiar with",
                  style: TextStyle(color: Colors.grey),
                ),
                const SizedBox(height: 32),
                Expanded(
                  child: GridView.builder(
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      crossAxisSpacing: 16,
                      mainAxisSpacing: 16,
                      childAspectRatio: 1.1,
>>>>>>> e07e4b2ad482001b8beef722c8ab79cf8fa74042
                    ),
                    itemCount: languages.length,
                    itemBuilder: (context, index) {
                      final lang = languages[index];
                      final isSelected = selectedLanguage == lang['name'];
<<<<<<< HEAD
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
                                if (isSelected)
                                  const Positioned(
                                    top: 10,
                                    right: 10,
                                    child: Icon(Icons.check_circle_rounded,
                                        color: Colors.white, size: 22),
                                  ),
                              ],
                            ),
=======
                      return GestureDetector(
                        onTap: () {
                          setState(() {
                            selectedLanguage = lang['name'];
                          });
                        },
                        child: Container(
                          decoration: BoxDecoration(
                            color: isSelected
                                ? AppTheme.primaryColor
                                : AppTheme.cardColor,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: isSelected
                                  ? Colors.white
                                  : Colors.transparent,
                              width: 2,
                            ),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                lang['icon'],
                                size: 40,
                                color:
                                    isSelected ? Colors.white : lang['color'],
                              ),
                              const SizedBox(height: 12),
                              Text(
                                lang['name'],
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: isSelected
                                      ? Colors.white
                                      : Colors.white70,
                                ),
                              ),
                            ],
>>>>>>> e07e4b2ad482001b8beef722c8ab79cf8fa74042
                          ),
                        ),
                      );
                    },
                  ),
                ),
<<<<<<< HEAD
                const SizedBox(height: 16),
                GradientButton(
                  label: 'START LEARNING',
                  icon: Icons.rocket_launch_rounded,
                  isLoading: isLoading,
                  onPressed: selectedLanguage == null ? null : _start,
=======
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: selectedLanguage == null
                        ? null
                        : () async {
                            setState(() {
                              isLoading = true;
                            });
                            try {
                              await authService
                                  .updateLanguageSelected(selectedLanguage!);
                              await authService.completeOnboarding(
                                  widget.answers,
                                  widget.startDate,
                                  widget.endDate);
                              await authService.getUserInfo();
                            } catch (e) {
                              debugPrint('LanguageSelection - error: $e');
                              if (!context.mounted) return;
                              setState(() => isLoading = false);
                              ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                      content: Text(
                                          'Something went wrong. Please try again.')));
                              return;
                            }
                            if (!context.mounted) return;
                            Navigator.pushReplacement(
                                context,
                                MaterialPageRoute(
                                    builder: (context) =>
                                        const DashboardScreen()));
                          },
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                    child: isLoading
                        ? const Center(
                            child: SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.grey,
                                ),
                              )
                          )
                        : const Text("START LEARNING"),
                  ),
>>>>>>> e07e4b2ad482001b8beef722c8ab79cf8fa74042
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
