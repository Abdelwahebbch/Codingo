import 'package:dropdown_button2/dropdown_button2.dart';
import 'package:flutter/material.dart';
import 'package:pfe_test/features/profile/presentation/providers/progress_provider.dart';
import 'package:provider/provider.dart';
import 'package:pfe_test/core/theme/app_theme.dart';

class EditProgLangScreen extends StatefulWidget {
  const EditProgLangScreen({super.key});

  @override
  State<EditProgLangScreen> createState() => _EditProgLangScreenState();
}

class _EditProgLangScreenState extends State<EditProgLangScreen> {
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
    }
  }

  @override
  Widget build(BuildContext context) {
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
      ),
    );
  }
}
