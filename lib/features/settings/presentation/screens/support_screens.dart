import 'package:flutter/material.dart';
<<<<<<< HEAD
import 'package:pfe_test/core/presentation/animations/fade_slide_in.dart';
import 'package:pfe_test/core/presentation/widgets/app_widgets.dart';
import 'package:pfe_test/core/theme/app_theme.dart';
import 'package:pfe_test/features/settings/presentation/providers/feedback_provider.dart';
=======
import 'package:pfe_test/features/settings/presentation/providers/feedback_provider.dart';
import 'package:pfe_test/core/theme/app_theme.dart';
>>>>>>> e07e4b2ad482001b8beef722c8ab79cf8fa74042
import 'package:provider/provider.dart';

class HelpCenterScreen extends StatelessWidget {
  const HelpCenterScreen({super.key});

<<<<<<< HEAD
  static const _faq = [
    (
      Icons.bolt_rounded,
      'How do I earn points?',
      'You earn points by completing missions and challenges. The harder the mission, the more points you get!'
    ),
    (
      Icons.emoji_events_outlined,
      'What are badges?',
      'Badges are special achievements you unlock by reaching specific milestones in your learning journey.'
    ),
    (
      Icons.psychology_outlined,
      'How does the AI Tutor work?',
      'The AI Tutor uses advanced Large Language Models to provide hints and explanations tailored to your current mission.'
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Help center')),
      body: ListView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        children: [
          const FadeSlideIn(
            child: _Banner(
              icon: Icons.support_agent_rounded,
              title: 'How can we help?',
              subtitle: 'Answers to the most common questions',
            ),
          ),
          const SizedBox(height: 20),
          for (var i = 0; i < _faq.length; i++)
            FadeSlideIn.staggered(
              index: i + 1,
              child: AppCard(
                margin: const EdgeInsets.only(bottom: 12),
                padding: EdgeInsets.zero,
                child: Theme(
                  data:
                      context.theme.copyWith(dividerColor: Colors.transparent),
                  child: ExpansionTile(
                    shape: const RoundedRectangleBorder(),
                    leading: IconBadge(
                        icon: _faq[i].$1,
                        color: AppTheme.primaryColor,
                        size: 38),
                    title: Text(_faq[i].$2,
                        style: context.theme.textTheme.titleSmall
                            ?.copyWith(fontWeight: FontWeight.w700)),
                    childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    expandedAlignment: Alignment.centerLeft,
                    children: [
                      Text(_faq[i].$3,
                          style: context.theme.textTheme.bodyMedium),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
=======
  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Scaffold(
        appBar: AppBar(title: const Text("Help Center")),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _buildFaqItem("How do I earn points?",
                "You earn points by completing missions and challenges. The harder the mission, the more points you get!"),
            _buildFaqItem("What are badges?",
                "Badges are special achievements you unlock by reaching specific milestones in your learning journey."),
            _buildFaqItem("How does the AI Tutor work?",
                "The AI Tutor uses advanced Large Language Models to provide hints and explanations tailored to your current mission."),
          ],
        ),
      ),
    );
  }

  Widget _buildFaqItem(String question, String answer) {
    return ExpansionTile(
      title:
          Text(question, style: const TextStyle(fontWeight: FontWeight.bold)),
      children: [
        Padding(padding: const EdgeInsets.all(16), child: Text(answer))
      ],
    );
  }
>>>>>>> e07e4b2ad482001b8beef722c8ab79cf8fa74042
}

class PrivacyPolicyScreen extends StatelessWidget {
  const PrivacyPolicyScreen({super.key});

<<<<<<< HEAD
  static const _sections = [
    (
      Icons.folder_open_rounded,
      'Data collection',
      'We collect information you provide during signup and your learning progress.'
    ),
    (
      Icons.tune_rounded,
      'Data usage',
      'Your data is used to personalize your learning experience and improve our AI Tutor.'
    ),
    (
      Icons.shield_outlined,
      'Security',
      'We implement industry-standard security measures to protect your information.'
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Privacy policy')),
      body: ListView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        children: [
          const FadeSlideIn(
            child: _Banner(
              icon: Icons.privacy_tip_outlined,
              title: 'Your privacy matters',
              subtitle:
                  'This policy explains how we collect, use, and protect your data.',
            ),
          ),
          const SizedBox(height: 20),
          for (var i = 0; i < _sections.length; i++)
            FadeSlideIn.staggered(
              index: i + 1,
              child: AppCard(
                margin: const EdgeInsets.only(bottom: 12),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    IconBadge(
                        icon: _sections[i].$1,
                        color: AppTheme.accentColor,
                        size: 38),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('${i + 1}. ${_sections[i].$2}',
                              style: context.theme.textTheme.titleSmall
                                  ?.copyWith(fontWeight: FontWeight.w700)),
                          const SizedBox(height: 4),
                          Text(_sections[i].$3,
                              style: context.theme.textTheme.bodyMedium),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
=======
  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Scaffold(
        appBar: AppBar(title: const Text("Privacy Policy")),
        body: const SingleChildScrollView(
          padding: EdgeInsets.all(24),
          child: Text(
            "Your privacy is important to us. This policy explains how we collect, use, and protect your data...\n\n"
            "1. Data Collection: We collect information you provide during signup and your learning progress.\n\n"
            "2. Data Usage: Your data is used to personalize your learning experience and improve our AI Tutor.\n\n"
            "3. Security: We implement industry-standard security measures to protect your information.",
            style: TextStyle(height: 1.5),
          ),
        ),
>>>>>>> e07e4b2ad482001b8beef722c8ab79cf8fa74042
      ),
    );
  }
}

class FeedbackBox extends StatefulWidget {
  const FeedbackBox({super.key});

  @override
  State<FeedbackBox> createState() => _FeedbackBoxState();
}

class _FeedbackBoxState extends State<FeedbackBox> {
  final TextEditingController _feedbackController = TextEditingController();
  bool _isSending = false;

<<<<<<< HEAD
  @override
  void dispose() {
    _feedbackController.dispose();
    super.dispose();
  }

  Future<void> _submitFeedback() async {
    final text = _feedbackController.text.trim();
    if (text.isEmpty) return;
    final messenger = ScaffoldMessenger.of(context);
    FocusScope.of(context).unfocus();
    setState(() => _isSending = true);
    try {
      await context.read<FeedbackProvider>().send(text);
      _feedbackController.clear();
      messenger.showSnackBar(const SnackBar(
          content: Text('Feedback sent! Thanks for helping Codingo grow <3')));
    } catch (e) {
      messenger.showSnackBar(const SnackBar(
          content: Text('Could not send your feedback. Try again.')));
    } finally {
      if (mounted) setState(() => _isSending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    const tips = [
      (Icons.bug_report_outlined, "Report any bugs you've encountered"),
      (
        Icons.lightbulb_outline,
        "Suggest new coding topics you'd like to master"
      ),
      (Icons.speed_rounded, "Tell us if a mission's difficulty felt off"),
    ];
    return Scaffold(
      appBar: AppBar(title: const Text('Feedback')),
      body: ListView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        children: [
          const FadeSlideIn(
            child: _Banner(
              icon: Icons.chat_bubble_outline_rounded,
              title: 'Help us patch the system!',
              subtitle:
                  'Whether it is a glitch or a brilliant idea, your intel helps us build a better experience.',
            ),
          ),
          const SizedBox(height: 20),
          FadeSlideIn(
            delay: const Duration(milliseconds: 80),
            child: TextField(
              controller: _feedbackController,
              maxLines: 5,
              minLines: 4,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                hintText: 'How can we improve your learning experience?',
              ),
            ),
          ),
          const SizedBox(height: 14),
          FadeSlideIn(
            delay: const Duration(milliseconds: 140),
            child: GradientButton(
              label: 'SEND FEEDBACK',
              icon: Icons.send_rounded,
              isLoading: _isSending,
              onPressed: _submitFeedback,
            ),
          ),
          const SizedBox(height: 28),
          Text('Use this field to', style: context.theme.textTheme.titleMedium),
          const SizedBox(height: 10),
          for (var i = 0; i < tips.length; i++)
            FadeSlideIn.staggered(
              index: i + 3,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  children: [
                    IconBadge(
                        icon: tips[i].$1,
                        color: AppTheme.accentColor,
                        size: 34),
                    const SizedBox(width: 12),
                    Expanded(
                        child: Text(tips[i].$2,
                            style: context.theme.textTheme.bodyMedium)),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _Banner extends StatelessWidget {
  const _Banner(
      {required this.icon, required this.title, required this.subtitle});

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      gradient: AppTheme.brandGradient,
      glowColor: AppTheme.primaryColor,
      padding: const EdgeInsets.all(20),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(icon, color: Colors.white, size: 30),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w800)),
                const SizedBox(height: 4),
                Text(subtitle,
                    style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.85),
                        height: 1.35)),
              ],
            ),
          ),
        ],
      ),
=======
  Future<void> _submitFeedback() async {
    final feedbackProvider =
        Provider.of<FeedbackProvider>(context, listen: false);
    if (_feedbackController.text.trim().isEmpty) return;

    setState(() => _isSending = true);

    feedbackProvider.send(_feedbackController.text);

    setState(() => _isSending = false);
    _feedbackController.clear();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
          content:
              Text("Feedback sent! Thanks for helping Codingo grow <3 ")),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Scaffold(
          appBar: AppBar(title: const Text("Feedback")),
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppTheme.cardColor,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                        color: AppTheme.primaryColor.withValues(alpha: 0.3)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        "Send Feedback",
                        style:
                            TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _feedbackController,
                        maxLines: 4,
                        decoration: InputDecoration(
                          hintText:
                              "How can we improve your learning experience?",
                          hintStyle: TextStyle(color: Colors.grey.shade600),
                          filled: true,
                          fillColor: Colors.black12,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide.none,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: _isSending ? null : _submitFeedback,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppTheme.primaryColor,
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12)),
                          ),
                          child: _isSending
                              ? const SizedBox(
                                  height: 20,
                                  width: 20,
                                  child:
                                      CircularProgressIndicator(strokeWidth: 2))
                              : const Text("Submit"),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(
                  height: 25,
                ),
                const Text(
                  "Help us patch the system ! \n \n" 
                  "Use this field to : \n\n"
                  "- Report any bugs you've encountered \n \n"
                  "- Suggest new coding topics you'd like to master \n \n"
                  "- Tell us if a mission's difficulty felt off.\n\n"
                  "Whether it's a technical glitch or a brilliant idea for a new feature, your intel helps us build a better experience for all users <3",
                 style: TextStyle(height: 1.5),
                )
              ],
            ),
          )),
>>>>>>> e07e4b2ad482001b8beef722c8ab79cf8fa74042
    );
  }
}
