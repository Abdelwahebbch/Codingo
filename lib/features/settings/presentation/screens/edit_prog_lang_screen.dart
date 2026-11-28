<<<<<<< HEAD
import 'package:flutter/material.dart';
import 'package:pfe_test/core/presentation/animations/fade_slide_in.dart';
import 'package:pfe_test/core/presentation/widgets/app_widgets.dart';
import 'package:pfe_test/core/theme/app_theme.dart';
import 'package:pfe_test/features/profile/presentation/providers/progress_provider.dart';
import 'package:provider/provider.dart';
=======
import 'package:dropdown_button2/dropdown_button2.dart';
import 'package:flutter/material.dart';
import 'package:pfe_test/features/profile/presentation/providers/progress_provider.dart';
import 'package:provider/provider.dart';
import 'package:pfe_test/core/theme/app_theme.dart';
>>>>>>> e07e4b2ad482001b8beef722c8ab79cf8fa74042

class EditProgLangScreen extends StatefulWidget {
  const EditProgLangScreen({super.key});

  @override
  State<EditProgLangScreen> createState() => _EditProgLangScreenState();
}

class _EditProgLangScreenState extends State<EditProgLangScreen> {
<<<<<<< HEAD
  static const _icons = {
    'Python': Icons.data_object_rounded,
    'JavaScript': Icons.javascript_rounded,
    'Dart': Icons.flutter_dash,
    'Java': Icons.coffee_rounded,
    'C++': Icons.memory_rounded,
  };

  List<String> items = ['Python', 'JavaScript', 'Dart', 'Java', 'C++'];
  String? selectedLanguage;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final progress = context.read<ProgressProvider>();
    selectedLanguage = progress.progress.progLanguage;
    final userGoals = progress.userGoals;
    if (userGoals?["journey"] == "Self-Taught Explorer" &&
        userGoals?["explorer_objective"] == "Build my own apps or websites" &&
        userGoals?["student_objective_"] == "Learn the basics_") {
      items.removeAt(0);
    }
  }

  Future<void> _save() async {
    final language = selectedLanguage;
    if (language == null) return;
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _saving = true);
    try {
      await context.read<ProgressProvider>().updateLanguageSelected(language);
      navigator.pop();
    } catch (e) {
      messenger.showSnackBar(const SnackBar(
          content: Text('Could not change the language. Try again.')));
    } finally {
      if (mounted) setState(() => _saving = false);
=======
  List<String> items = ['Python', 'JavaScript', 'Dart', 'Java', 'C++'];
  String? selectedLanguage;
  @override
  void initState() {
    super.initState();
    final authService = Provider.of<ProgressProvider>(context, listen: false);
    selectedLanguage = authService.progress.progLanguage;
    final userGoals=authService.userGoals;
    if (userGoals?["journey"] == "Self-Taught Explorer") {
      if (userGoals?["explorer_objective"] ==
          "Build my own apps or websites") {
        if (userGoals?["student_objective_"] ==
            "Learn the basics_") {
          items.removeAt(0);
        }
      } 
>>>>>>> e07e4b2ad482001b8beef722c8ab79cf8fa74042
    }
  }

  @override
  Widget build(BuildContext context) {
<<<<<<< HEAD
    return Scaffold(
      appBar: AppBar(title: const Text('Learning language')),
      body: SafeArea(
        top: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: ListView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                children: [
                  FadeSlideIn(
                    child: Text(
                      'Missions and lessons will use the language you pick.',
                      style: context.theme.textTheme.bodyMedium,
                    ),
                  ),
                  const SizedBox(height: 20),
                  for (var i = 0; i < items.length; i++)
                    FadeSlideIn.staggered(
                      index: i + 1,
                      child: _LanguageTile(
                        name: items[i],
                        icon: _icons[items[i]] ?? Icons.code_rounded,
                        selected: items[i].toLowerCase() ==
                            selectedLanguage?.toLowerCase(),
                        onTap: () =>
                            setState(() => selectedLanguage = items[i]),
                      ),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
              child: GradientButton(
                label: 'SAVE',
                icon: Icons.check_rounded,
                isLoading: _saving,
                onPressed: _save,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A selectable row with an icon, used for picking one option from a list.
class _LanguageTile extends StatelessWidget {
  const _LanguageTile({
    required this.name,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String name;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppTheme.radiusLg),
        boxShadow: selected
            ? [
                BoxShadow(
                    color: AppTheme.primaryColor.withValues(alpha: 0.3),
                    blurRadius: 18,
                    offset: const Offset(0, 6))
              ]
            : const [],
      ),
      child: AppCard(
        onTap: onTap,
        borderColor: selected ? AppTheme.primaryColor : null,
        color: selected ? AppTheme.primaryColor.withValues(alpha: 0.12) : null,
        child: Row(
          children: [
            IconBadge(icon: icon, color: AppTheme.primaryColor),
            const SizedBox(width: 14),
            Expanded(
                child: Text(name, style: context.theme.textTheme.titleMedium)),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 300),
              transitionBuilder: (c, a) => ScaleTransition(
                  scale: CurvedAnimation(parent: a, curve: Curves.elasticOut),
                  child: c),
              child: selected
                  ? const Icon(Icons.check_circle_rounded,
                      key: ValueKey(true), color: AppTheme.primaryColor)
                  : Icon(Icons.circle_outlined,
                      key: const ValueKey(false),
                      color: context.colors.outline),
            ),
          ],
        ),
=======
    final authService = Provider.of<ProgressProvider>(context, listen: false);
    final themeManager = Provider.of<ThemeManager>(context);
    final isDark = themeManager.themeMode == ThemeMode.dark;
    return SafeArea(
      child: Scaffold(
        appBar: AppBar(
          title: const Text("Change Language"),
          actions: [
            TextButton(
              onPressed: () {
                authService.updateLanguageSelected(selectedLanguage!);
                Navigator.pop(context);
              },
              child: const Text("SAVE",
                  style: TextStyle(
                      color: AppTheme.primaryColor, fontWeight: FontWeight.bold)),
            ),
          ],
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 32),
              const Text("Programming Language",
                  style: TextStyle(
                      color: AppTheme.accentColor,
                      fontWeight: FontWeight.bold,
                      fontSize: 12)),
              const SizedBox(height: 8),
              DropdownButton2(
                isExpanded: true,
                underline: const SizedBox(),
                hint: Text(
                  selectedLanguage!,
                  style:  TextStyle(color: isDark ? Colors.white : Colors.black),
                ),
                items: items.map((lang) {
                  return DropdownMenuItem<String>(
                    value: lang,
                    child: lang == selectedLanguage
                        ? Text(
                            lang,
                            style: const TextStyle(color: AppTheme.primaryColor),
                          )
                        : Text(lang,style: TextStyle(color: isDark ? Colors.white : Colors.black),),
                  );
                }).toList(),
                onChanged: (value) {
                  setState(() {
                    selectedLanguage = value;
                  });
                },
              ),
            ],
          ),
        ),
>>>>>>> e07e4b2ad482001b8beef722c8ab79cf8fa74042
      ),
    );
  }
}
