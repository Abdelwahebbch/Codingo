import 'package:flutter/material.dart';
import 'package:pfe_test/features/profile/presentation/providers/progress_provider.dart';
import 'package:provider/provider.dart';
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
    {'name': 'Python', 'icon': Icons.code, 'color': Colors.blue},
    {'name': 'JavaScript', 'icon': Icons.javascript, 'color': Colors.yellow},
    {'name': 'Dart', 'icon': Icons.computer, 'color': Colors.cyan},
    {'name': 'Java', 'icon': Icons.coffee, 'color': Colors.orange},
    {'name': 'C++', 'icon': Icons.terminal, 'color': Colors.blueAccent},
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
                    ),
                    itemCount: languages.length,
                    itemBuilder: (context, index) {
                      final lang = languages[index];
                      final isSelected = selectedLanguage == lang['name'];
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
                          ),
                        ),
                      );
                    },
                  ),
                ),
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
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
