import 'package:flutter/material.dart';
import 'package:pfe_test/core/presentation/animations/fade_slide_in.dart';
import 'package:pfe_test/core/presentation/widgets/app_widgets.dart';
import 'package:pfe_test/core/theme/app_theme.dart';
import 'package:pfe_test/features/settings/presentation/providers/feedback_provider.dart';
import 'package:provider/provider.dart';

class HelpCenterScreen extends StatelessWidget {
  const HelpCenterScreen({super.key});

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
}

class PrivacyPolicyScreen extends StatelessWidget {
  const PrivacyPolicyScreen({super.key});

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
    (
      Icons.delete_outline_rounded,
      'Deleting your data',
      'You can permanently delete your account and its data at any time in Settings > Delete account.'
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
            delay: const Duration(milliseconds: 40),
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
            delay: const Duration(milliseconds: 70),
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
    );
  }
}
