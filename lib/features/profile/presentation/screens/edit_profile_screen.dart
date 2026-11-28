import 'dart:io';
import 'package:dropdown_button2/dropdown_button2.dart';
<<<<<<< HEAD
import 'package:cached_network_image/cached_network_image.dart';
=======
>>>>>>> e07e4b2ad482001b8beef722c8ab79cf8fa74042
import 'package:flutter/material.dart';
import 'package:pfe_test/core/constants/appwrite_constants.dart';
import 'package:image_picker/image_picker.dart';
import 'package:pfe_test/features/onboarding/domain/entities/onboarding_question.dart';
import 'package:pfe_test/features/onboarding/domain/usecases/onboarding_usecases.dart';
import 'package:pfe_test/injection_container.dart';
import 'package:pfe_test/features/profile/presentation/providers/progress_provider.dart';
import 'package:provider/provider.dart';

<<<<<<< HEAD
import 'package:pfe_test/core/presentation/animations/fade_slide_in.dart';
import 'package:pfe_test/core/presentation/animations/pressable.dart';
import 'package:pfe_test/core/presentation/widgets/app_widgets.dart';
import 'package:pfe_test/core/theme/app_theme.dart';

=======
import 'package:pfe_test/core/theme/app_theme.dart';


>>>>>>> e07e4b2ad482001b8beef722c8ab79cf8fa74042
class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final List<OnboardingQuestion> questions = sl<GetOnboardingQuestions>()();
  late String userName = "";
  late String email = "";
  late String bio = "";
  FileImage? image;
  ImageProvider? backgroundImage;
  Icon? icon;
  String pickedPath = "";
  String dataBasePickedPath = "";
  List<String> profile = [];
<<<<<<< HEAD
  ImageProvider? dataBaseImage;
=======
  NetworkImage? dataBaseImage;
>>>>>>> e07e4b2ad482001b8beef722c8ab79cf8fa74042
  bool isPickedPath = true;
  bool isDataBasePickedPath = true;
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _userNameController = TextEditingController();
  final TextEditingController _bioController = TextEditingController();
  List<String> userGoalsKeys = [];
  List<String> userGoalsValues = [];
  List<String> newUserGoalsValues = [];
  List<String> newUserGoalsKeys = [];
  String? nextQestionQuestion;
  DateTime? startDate;
  DateTime? endDate;
  String? language;
  List<OnboardingOption>? nextQuestionOptions;
  void _pickImage() async {
    final picked = await ImagePicker().pickImage(source: ImageSource.gallery);
    if (picked != null) {
      setState(() {
        pickedPath = picked.path;
      });
    }
  }

  @override
  void initState() {
    super.initState();
    final authService = Provider.of<ProgressProvider>(context, listen: false);
    dataBasePickedPath = authService.progress.imageId;
    _userNameController.text = authService.progress.username;
    _emailController.text = authService.progress.email;
    _bioController.text = authService.progress.bio;
<<<<<<< HEAD
    final goals = authService.userGoals ?? const {};
    for (var element in goals.values) {
      userGoalsValues.add(element.toString());
    }
    userGoalsKeys = goals.keys.toList();
  }

  bool _saving = false;

  @override
  void dispose() {
    _emailController.dispose();
    _userNameController.dispose();
    _bioController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (newUserGoalsKeys.isNotEmpty &&
        !newUserGoalsKeys.contains("commitment")) {
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          icon: const Icon(Icons.info_outline_rounded),
          title: const Text("Incomplete changes"),
          content: const Text(
              "Please complete all questions before saving your changes."),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("OK"),
            ),
          ],
        ),
      );
      return;
    }
    final authService = context.read<ProgressProvider>();
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _saving = true);
    try {
      if (newUserGoalsKeys.isNotEmpty) {
        final data = {
          for (int i = 0; i < newUserGoalsKeys.length; i++)
            newUserGoalsKeys[i]: newUserGoalsValues[i]
        };
        await authService.updateUserGoals(data);
        await authService.fixEducationTime(startDate, endDate);
      }
      await authService.updateProfile(
          pickedPath, _userNameController.text, _bioController.text);
      if (language != null) {
        await authService.updateLanguageSelected(language!);
      }
      navigator.pop();
    } catch (e) {
      debugPrint('EditProfile - save failed: $e');
      messenger.showSnackBar(const SnackBar(
          content: Text('Could not save your changes. Please try again.')));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  /// Rounded, theme-aware styling for the goal dropdowns.
  ButtonStyleData get _dropdownButtonStyle => ButtonStyleData(
        height: 54,
        padding: const EdgeInsets.only(left: 4, right: 12),
        decoration: BoxDecoration(
          color: context.colors.surface,
          borderRadius: BorderRadius.circular(AppTheme.radiusMd),
          border: Border.all(color: context.colors.outlineVariant),
        ),
      );

  DropdownStyleData get _dropdownMenuStyle => DropdownStyleData(
        maxHeight: 320,
        offset: const Offset(0, -6),
        decoration: BoxDecoration(
          color: context.colors.surface,
          borderRadius: BorderRadius.circular(AppTheme.radiusMd),
          border: Border.all(color: context.colors.outlineVariant),
        ),
      );

  Widget _label(String text) => Padding(
        padding: const EdgeInsets.only(left: 4, bottom: 8),
        child: Text(text,
            style: const TextStyle(
                color: AppTheme.accentColor,
                fontWeight: FontWeight.w700,
                fontSize: 12,
                letterSpacing: 0.4)),
      );

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
=======
    for (var element in authService.userGoals!.values) {
      userGoalsValues.add(element.toString());
    }
    userGoalsKeys = authService.userGoals!.keys.toList();
  }

  void builAlert(context) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return Center(
            child: Container(
                height: 50,
                width: 50,
                decoration: BoxDecoration(
                  color: AppTheme.secondaryColor,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Padding(
                  padding: EdgeInsets.all(20.0),
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                  ),
                )));
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final themeManager = Provider.of<ThemeManager>(context);
    final isDark = themeManager.themeMode == ThemeMode.dark;
    final authService = Provider.of<ProgressProvider>(context, listen: false);
>>>>>>> e07e4b2ad482001b8beef722c8ab79cf8fa74042
    if (pickedPath.isNotEmpty) {
      backgroundImage = FileImage(File(pickedPath));
      icon = null;
      isPickedPath = true;
      isDataBasePickedPath = false;
    } else if (dataBasePickedPath.isNotEmpty) {
<<<<<<< HEAD
      dataBaseImage = CachedNetworkImageProvider(
=======
      dataBaseImage = NetworkImage(
>>>>>>> e07e4b2ad482001b8beef722c8ab79cf8fa74042
          AppwriteConstants.avatarUrl(dataBasePickedPath));
      icon = null;
      isDataBasePickedPath = true;
      isPickedPath = false;
    } else {
      icon = const Icon(Icons.person, size: 50, color: Colors.white);
      isPickedPath = false;
      isDataBasePickedPath = false;
    }
<<<<<<< HEAD
    return Scaffold(
      appBar: AppBar(
        title: const Text("Edit profile"),
        actions: [
          TextButton(
            onPressed: _saving ? null : _save,
            child: const Text("SAVE"),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
          child: GradientButton(
            label: 'SAVE CHANGES',
            icon: Icons.check_rounded,
            isLoading: _saving,
            onPressed: _save,
          ),
        ),
      ),
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            FadeSlideIn(
              child: Center(
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(3.5),
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: AppTheme.brandGradient,
                      ),
                      child: Container(
                        padding: const EdgeInsets.all(3.5),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: context.theme.scaffoldBackgroundColor,
                        ),
                        child: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 300),
                          child: CircleAvatar(
                            key: ValueKey(pickedPath),
                            radius: 54,
                            backgroundColor: AppTheme.primaryColor,
                            backgroundImage: isPickedPath
                                ? backgroundImage
                                : (isDataBasePickedPath ? dataBaseImage : null),
                            child: (isDataBasePickedPath && isPickedPath)
                                ? null
                                : icon,
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      bottom: 2,
                      right: 2,
                      child: Pressable(
                        onTap: _pickImage,
                        child: Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            gradient: AppTheme.accentGradient,
                            shape: BoxShape.circle,
                            border: Border.all(
                                color: context.theme.scaffoldBackgroundColor,
                                width: 3),
                          ),
                          child: const Icon(Icons.camera_alt_rounded,
                              size: 18, color: Colors.white),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),
            Center(
              child: TextButton(
                onPressed: _pickImage,
                child: const Text('Change photo'),
              ),
            ),
            const SizedBox(height: 12),
            FadeSlideIn(
              delay: const Duration(milliseconds: 80),
              child: AppCard(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text('Account', style: context.theme.textTheme.titleMedium),
                    const SizedBox(height: 14),
                    _buildEditField(
                        context, "Username", _userNameController, true),
                    const SizedBox(height: 14),
                    _buildEditField(context, "Email", _emailController, true),
                    const SizedBox(height: 14),
                    _buildEditField(context, "Bio", _bioController, false),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            if (userGoalsValues.isNotEmpty)
              FadeSlideIn(
                delay: const Duration(milliseconds: 160),
                child: AppCard(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text('Learning goals',
                          style: context.theme.textTheme.titleMedium),
                      const SizedBox(height: 4),
                      Text('Changing an answer updates your learning path.',
                          style: context.theme.textTheme.bodySmall),
                      const SizedBox(height: 14),
                      ListView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: newUserGoalsValues.isEmpty
                              ? userGoalsValues.length
                              : newUserGoalsValues.length,
                          itemBuilder: (context, index) {
                            var items = [];
                            String question = "";
                            if (newUserGoalsValues.isEmpty) {
                              var condition = questions.firstWhere(
                                  (onboardingQuestions) => onboardingQuestions
                                      .options
                                      .any((labels) =>
                                          labels.label ==
                                          userGoalsValues[index]));
                              items = condition.options;
                              question = condition.question;
                            } else {
=======
    return SafeArea(
      child: Scaffold(
        appBar: AppBar(
          title: const Text("Edit Profile"),
          actions: [
            TextButton(
              onPressed: () async {
                if (newUserGoalsKeys.isNotEmpty &&
                    !newUserGoalsKeys.contains("commitment")) {
                  showDialog(
                      context: context,
                      builder: (context) {
                        return AlertDialog(
                          title: const Text("Incomplete Changes"),
                          content: const Text(
                              "Please complete all questions before saving your changes."),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(context),
                              child: const Text("OK"),
                            ),
                          ],
                        );
                      });
                } else {
                  builAlert(context);
                  final navigator = Navigator.of(context);
                  final messenger = ScaffoldMessenger.of(context);
                  try {
                    if (newUserGoalsKeys.isNotEmpty) {
                      final data = {
                        for (int i = 0; i < newUserGoalsKeys.length; i++)
                          newUserGoalsKeys[i]: newUserGoalsValues[i]
                      };
                      await authService.updateUserGoals(data);
                      await authService.fixEducationTime(startDate, endDate);
                    }
                    await authService.updateProfile(pickedPath,
                        _userNameController.text, _bioController.text);
                    if (language != null) {
                      await authService.updateLanguageSelected(language!);
                    }
                    navigator
                      ..pop() // progress dialog
                      ..pop(); // this screen
                  } catch (e) {
                    debugPrint('EditProfile - save failed: $e');
                    navigator.pop(); // progress dialog
                    messenger.showSnackBar(const SnackBar(
                        content: Text(
                            'Could not save your changes. Please try again.')));
                  }
                }
              },
              child: const Text("SAVE",
                  style: TextStyle(
                      color: AppTheme.primaryColor,
                      fontWeight: FontWeight.bold)),
            ),
          ],
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              Stack(
                alignment: Alignment.center,
                children: [
                  CircleAvatar(
                    radius: 50,
                    backgroundColor: AppTheme.primaryColor,
                    backgroundImage: isPickedPath
                        ? backgroundImage
                        : (isDataBasePickedPath ? dataBaseImage : null),
                    child: (isDataBasePickedPath && isPickedPath) ? null : icon,
                  ),
                  Positioned(
                    bottom: 0,
                    right: 0,
                    child: Container(
                      width: 35,
                      height: 35,
                      padding: const EdgeInsets.all(0),
                      decoration: const BoxDecoration(
                          color: AppTheme.accentColor, shape: BoxShape.circle),
                      child: IconButton(
                          onPressed: () {
                            _pickImage();
                          },
                          icon: const Icon(Icons.camera_alt,
                              size: 20, color: Colors.white)),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 32),
              _buildEditField(context, "Username", _userNameController, true),
              const SizedBox(height: 16),
              _buildEditField(context, "Email", _emailController, true),
              const SizedBox(height: 16),
              _buildEditField(context, "Bio", _bioController, false),
              const SizedBox(height: 16),
              ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: newUserGoalsValues.isEmpty
                      ? userGoalsValues.length
                      : newUserGoalsValues.length,
                  itemBuilder: (context, index) {
                    var items = [];
                    String question = "";
                    if (newUserGoalsValues.isEmpty) {
                      var condition = questions.firstWhere(
                          (onboardingQuestions) => onboardingQuestions.options
                              .any((labels) =>
                                  labels.label == userGoalsValues[index]));
                      items = condition.options;
                      question = condition.question;
                    } else {
                      for (int i = 0; i < questions.length; i++) {
                        for (int j = 0; j < questions[i].options.length; j++) {
                          if (newUserGoalsValues[index] ==
                              questions[i].options[j].label) {
                            items = questions[i].options;
                            question = questions[i].question;
                          }
                        }
                      }
                    }
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(question,
                            style: const TextStyle(
                                color: AppTheme.accentColor,
                                fontWeight: FontWeight.bold,
                                fontSize: 12)),
                        const SizedBox(height: 8),
                        DropdownButton2(
                          isExpanded: true,
                          underline: const SizedBox(),
                          hint: newUserGoalsValues.isEmpty
                              ? Text(
                                  userGoalsValues[index],
                                  style:  TextStyle(color: isDark ? Colors.white : Colors.black),
                                )
                              : Text(
                                  newUserGoalsValues[index],
                                  style:  TextStyle(color: isDark ? Colors.white : Colors.black),
                                ),
                          items: items.map((option) {
                            return DropdownMenuItem<String>(
                              value: option.label,
                              child: (newUserGoalsValues.isEmpty
                                      ? option.label == userGoalsValues[index]
                                      : option.label ==
                                          newUserGoalsValues[index])
                                  ? Text(
                                      option.label,
                                      style: const TextStyle(
                                          color: AppTheme.primaryColor),
                                    )
                                  : Text(option.label,style: TextStyle(color: isDark ? Colors.white : Colors.black),),
                            );
                          }).toList(),
                          onChanged: (value) async {
                            if (value == "Select range") {
                              final DateTimeRange? selectedRange =
                                  await showDateRangePicker(
                                context: context,
                                firstDate: DateTime(2025),
                                lastDate: DateTime(2027),
                              );
                              if (selectedRange == null) {
                                return;
                              }
                              startDate = selectedRange.start;
                              endDate = selectedRange.end;
                            }
                            if (value == "Build my own apps or websites") {
                              language = "JavaScript";
                            }
                            setState(() {
                              String? nextQuestionId;
                              
                              if (newUserGoalsValues.isEmpty) {
                                String id = questions
                                    .firstWhere((onboardingQuestions) =>
                                        onboardingQuestions.options.any(
                                            (labels) => labels.label == value))
                                    .id;
                                int indexValue = userGoalsKeys.indexOf(id);
                                if (indexValue > 0) {
                                  newUserGoalsKeys.addAll(userGoalsKeys
                                      .getRange(0, indexValue + 1));
                                  newUserGoalsValues.addAll(
                                      userGoalsValues.getRange(0, indexValue));
                                } else if (indexValue == 0) {
                                  newUserGoalsKeys.add(userGoalsKeys[0]);
                                  newUserGoalsValues = [];
                                }
                              } else {
                                String id = questions
                                    .firstWhere((onboardingQuestions) =>
                                        onboardingQuestions.options.any(
                                            (labels) => labels.label == value))
                                    .id;
                                
                                int indexValue = newUserGoalsKeys.indexOf(id);
                                if (indexValue > 0) {
                                  int end = newUserGoalsKeys.length;
                                  newUserGoalsKeys.removeRange(
                                      indexValue + 1, end);
                                  newUserGoalsValues.removeRange(
                                      indexValue, end);
                                } else if (indexValue == 0) {
                                  newUserGoalsKeys = [];
                                  newUserGoalsKeys.add(userGoalsKeys[0]);
                                  newUserGoalsValues = [];
                                }
                              }
                              newUserGoalsValues.add(value!);
>>>>>>> e07e4b2ad482001b8beef722c8ab79cf8fa74042
                              for (int i = 0; i < questions.length; i++) {
                                for (int j = 0;
                                    j < questions[i].options.length;
                                    j++) {
<<<<<<< HEAD
                                  if (newUserGoalsValues[index] ==
                                      questions[i].options[j].label) {
                                    items = questions[i].options;
                                    question = questions[i].question;
                                  }
                                }
                              }
                            }
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 14),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  _label(question),
                                  DropdownButton2(
                                    isExpanded: true,
                                    underline: const SizedBox(),
                                    buttonStyleData: _dropdownButtonStyle,
                                    dropdownStyleData: _dropdownMenuStyle,
                                    hint: newUserGoalsValues.isEmpty
                                        ? Text(
                                            userGoalsValues[index],
                                            style: TextStyle(
                                                color: isDark
                                                    ? Colors.white
                                                    : Colors.black),
                                          )
                                        : Text(
                                            newUserGoalsValues[index],
                                            style: TextStyle(
                                                color: isDark
                                                    ? Colors.white
                                                    : Colors.black),
                                          ),
                                    items: items.map((option) {
                                      return DropdownMenuItem<String>(
                                        value: option.label,
                                        child: (newUserGoalsValues.isEmpty
                                                ? option.label ==
                                                    userGoalsValues[index]
                                                : option.label ==
                                                    newUserGoalsValues[index])
                                            ? Text(
                                                option.label,
                                                style: const TextStyle(
                                                    color:
                                                        AppTheme.primaryColor),
                                              )
                                            : Text(
                                                option.label,
                                                style: TextStyle(
                                                    color: isDark
                                                        ? Colors.white
                                                        : Colors.black),
                                              ),
                                      );
                                    }).toList(),
                                    onChanged: (value) async {
                                      if (value == "Select range") {
                                        final DateTimeRange? selectedRange =
                                            await showDateRangePicker(
                                          context: context,
                                          firstDate: DateTime(2025),
                                          lastDate: DateTime(2027),
                                        );
                                        if (selectedRange == null) {
                                          return;
                                        }
                                        startDate = selectedRange.start;
                                        endDate = selectedRange.end;
                                      }
                                      if (value ==
                                          "Build my own apps or websites") {
                                        language = "JavaScript";
                                      }
                                      setState(() {
                                        String? nextQuestionId;

                                        if (newUserGoalsValues.isEmpty) {
                                          String id = questions
                                              .firstWhere(
                                                  (onboardingQuestions) =>
                                                      onboardingQuestions
                                                          .options
                                                          .any((labels) =>
                                                              labels.label ==
                                                              value))
                                              .id;
                                          int indexValue =
                                              userGoalsKeys.indexOf(id);
                                          if (indexValue > 0) {
                                            newUserGoalsKeys.addAll(
                                                userGoalsKeys.getRange(
                                                    0, indexValue + 1));
                                            newUserGoalsValues.addAll(
                                                userGoalsValues.getRange(
                                                    0, indexValue));
                                          } else if (indexValue == 0) {
                                            newUserGoalsKeys
                                                .add(userGoalsKeys[0]);
                                            newUserGoalsValues = [];
                                          }
                                        } else {
                                          String id = questions
                                              .firstWhere(
                                                  (onboardingQuestions) =>
                                                      onboardingQuestions
                                                          .options
                                                          .any((labels) =>
                                                              labels.label ==
                                                              value))
                                              .id;

                                          int indexValue =
                                              newUserGoalsKeys.indexOf(id);
                                          if (indexValue > 0) {
                                            int end = newUserGoalsKeys.length;
                                            newUserGoalsKeys.removeRange(
                                                indexValue + 1, end);
                                            newUserGoalsValues.removeRange(
                                                indexValue, end);
                                          } else if (indexValue == 0) {
                                            newUserGoalsKeys = [];
                                            newUserGoalsKeys
                                                .add(userGoalsKeys[0]);
                                            newUserGoalsValues = [];
                                          }
                                        }
                                        newUserGoalsValues.add(value!);
                                        for (int i = 0;
                                            i < questions.length;
                                            i++) {
                                          for (int j = 0;
                                              j < questions[i].options.length;
                                              j++) {
                                            if (value ==
                                                questions[i].options[j].label) {
                                              nextQuestionId = questions[i]
                                                  .options[j]
                                                  .nextQuestionId;
                                              break;
                                            }
                                          }
                                          if (nextQuestionId != null) break;
                                        }
                                        if (nextQuestionId != null) {
                                          for (int i = 0;
                                              i < questions.length;
                                              i++) {
                                            if (questions[i].id ==
                                                nextQuestionId) {
                                              nextQuestionOptions =
                                                  questions[i].options;
                                              nextQestionQuestion =
                                                  questions[i].question;
                                            }
                                          }
                                        } else {
                                          nextQuestionOptions = null;
                                        }
                                      });
                                    },
                                  ),
                                ],
                              ),
                            );
                          }),
                      if (nextQuestionOptions != null)
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _label(nextQestionQuestion!),
                            DropdownButton2(
                              isExpanded: true,
                              underline: const SizedBox(),
                              buttonStyleData: _dropdownButtonStyle,
                              dropdownStyleData: _dropdownMenuStyle,
                              hint: Text(
                                "Select Option",
                                style: TextStyle(
                                    color:
                                        isDark ? Colors.white : Colors.black),
                              ),
                              items: nextQuestionOptions!.map((option) {
                                return DropdownMenuItem<String>(
                                  value: option.label,
                                  child: Text(
                                    option.label,
                                    style: TextStyle(
                                        color: isDark
                                            ? Colors.white
                                            : Colors.black),
                                  ),
                                );
                              }).toList(),
                              onChanged: (value) async {
                                if (value == "Select range") {
                                  final DateTimeRange? selectedRange =
                                      await showDateRangePicker(
                                    context: context,
                                    firstDate: DateTime(2025),
                                    lastDate: DateTime(2027),
                                  );
                                  if (selectedRange == null) {
                                    return;
                                  }

                                  startDate = selectedRange.start;
                                  endDate = selectedRange.end;
                                }
                                if (value == "Build my own apps or websites") {
                                  language = "JavaScript";
                                }
                                setState(() {
                                  String id = questions
                                      .firstWhere((onboardingQuestions) =>
                                          onboardingQuestions.options.any(
                                              (labels) =>
                                                  labels.label == value))
                                      .id;
                                  String? nextQuestionId;
                                  newUserGoalsKeys.add(id);

                                  newUserGoalsValues.add(value!);
                                  for (int i = 0; i < questions.length; i++) {
                                    for (int j = 0;
                                        j < questions[i].options.length;
                                        j++) {
                                      if (value ==
                                          questions[i].options[j].label) {
                                        nextQuestionId = questions[i]
                                            .options[j]
                                            .nextQuestionId;
                                        break;
                                      } else {
                                        nextQuestionId = null;
                                      }
                                    }
                                    if (nextQuestionId != null) break;
                                  }
                                  if (nextQuestionId != null) {
                                    for (int i = 0; i < questions.length; i++) {
                                      if (questions[i].id == nextQuestionId) {
                                        nextQuestionOptions =
                                            questions[i].options;
                                        nextQestionQuestion =
                                            questions[i].question;
                                      }
                                    }
                                  } else {
                                    nextQuestionOptions = null;
                                  }
                                });
                              },
                            ),
                          ],
                        ),
                    ],
                  ),
                ),
              ),
          ],
=======
                                  if (value == questions[i].options[j].label) {
                                    nextQuestionId =
                                        questions[i].options[j].nextQuestionId;
                                    break;
                                  }
                                }
                                if (nextQuestionId != null) break;
                              }
                              if (nextQuestionId != null) {
                                for (int i = 0; i < questions.length; i++) {
                                  if (questions[i].id == nextQuestionId) {
                                    nextQuestionOptions = questions[i].options;
                                    nextQestionQuestion = questions[i].question;
                                  }
                                }
                              } else {
                                nextQuestionOptions = null;
                              }
                            });
                          },
                        ),
                      ],
                    );
                  }),
              if (nextQuestionOptions != null)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(nextQestionQuestion!,
                        style: const TextStyle(
                            color: AppTheme.accentColor,
                            fontWeight: FontWeight.bold,
                            fontSize: 12)),
                    const SizedBox(height: 8),
                    DropdownButton2(
                      isExpanded: true,
                      underline: const SizedBox(),
                      hint:  Text(
                        "Select Option",
                        style: TextStyle(color: isDark ? Colors.white : Colors.black),
                      ),
                      items: nextQuestionOptions!.map((option) {
                        return DropdownMenuItem<String>(
                          value: option.label,
                          child: Text(
                            option.label,
                            style: TextStyle(color: isDark ? Colors.white : Colors.black),
                          ),
                        );
                      }).toList(),
                      onChanged: (value) async {
                        if (value == "Select range") {
                          final DateTimeRange? selectedRange =
                              await showDateRangePicker(
                            context: context,
                            firstDate: DateTime(2025),
                            lastDate: DateTime(2027),
                          );
                          if (selectedRange == null) {
                            return;
                          }

                          startDate = selectedRange.start;
                          endDate = selectedRange.end;
                        }
                        if (value == "Build my own apps or websites") {
                          language = "JavaScript";
                        }
                        setState(() {
                       
                          String id = questions
                              .firstWhere((onboardingQuestions) =>
                                  onboardingQuestions.options
                                      .any((labels) => labels.label == value))
                              .id;
                          String? nextQuestionId;
                          newUserGoalsKeys.add(id);
                       
                          newUserGoalsValues.add(value!);
                          for (int i = 0; i < questions.length; i++) {
                            for (int j = 0;
                                j < questions[i].options.length;
                                j++) {
                              if (value == questions[i].options[j].label) {
                                nextQuestionId =
                                    questions[i].options[j].nextQuestionId;
                                break;
                              } else {
                                nextQuestionId = null;
                              }
                            }
                            if (nextQuestionId != null) break;
                          }
                          if (nextQuestionId != null) {
                            for (int i = 0; i < questions.length; i++) {
                              if (questions[i].id == nextQuestionId) {
                                nextQuestionOptions = questions[i].options;
                                nextQestionQuestion = questions[i].question;
                              }
                            }
                          } else {
                            nextQuestionOptions = null;
                          }
                        });
                      },
                    ),
                  ],
                ),
            ],
          ),
>>>>>>> e07e4b2ad482001b8beef722c8ab79cf8fa74042
        ),
      ),
    );
  }

  Widget _buildEditField(BuildContext context, String label,
<<<<<<< HEAD
      TextEditingController controller, bool readOnly) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _label(label),
        TextField(
          readOnly: readOnly,
          controller: controller,
          maxLines: label == 'Bio' ? 3 : 1,
          minLines: 1,
          style: TextStyle(
              color: readOnly
                  ? context.colors.onSurfaceVariant
                  : context.colors.onSurface),
          decoration: InputDecoration(
            hintText: label == 'Bio' ? 'Tell others a bit about you' : null,
            suffixIcon: readOnly
                ? Icon(Icons.lock_outline_rounded,
                    size: 18, color: context.colors.onSurfaceVariant)
                : null,
=======
      TextEditingController userNameController, bool editable) {
        final themeManager = Provider.of<ThemeManager>(context);
    final isDark = themeManager.themeMode == ThemeMode.dark;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: const TextStyle(
                color: AppTheme.accentColor,
                fontWeight: FontWeight.bold,
                fontSize: 12)),
        const SizedBox(height: 8),
        TextField(
          style: TextStyle(
            color: isDark ? Colors.white : Colors.black
          ),
          readOnly: editable,
          controller: userNameController,
          decoration: InputDecoration(
            filled: true,
            fillColor: Theme.of(context).cardColor,
            border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none),
>>>>>>> e07e4b2ad482001b8beef722c8ab79cf8fa74042
          ),
        ),
      ],
    );
  }
}
