import 'package:flutter/material.dart';
import 'package:pfe_test/core/presentation/animations/fade_slide_in.dart';
import 'package:pfe_test/core/presentation/animations/pressable.dart';
import 'package:pfe_test/core/presentation/widgets/app_widgets.dart';
import 'package:pfe_test/core/theme/app_theme.dart';

import 'party_create_screen.dart';
import 'party_join_screen.dart';

class PartyHomeScreen extends StatelessWidget {
  const PartyHomeScreen({super.key, required this.username});

  final String username;

  @override
  Widget build(BuildContext context) {
    final textTheme = context.theme.textTheme;
    return AmbientBackground(
      child: SafeArea(
        bottom: false,
        child: ListView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 28, 20, 24),
          children: [
            FadeSlideIn(
              child: Column(
                children: [
                  const _FloatingIcon(),
                  const SizedBox(height: 18),
                  Text('Party Mode',
                      textAlign: TextAlign.center,
                      style: textTheme.headlineLarge),
                  const SizedBox(height: 6),
                  Text(
                    username.isEmpty
                        ? 'Challenge your friends in a live quiz'
                        : 'Ready, $username? Challenge your friends in a live quiz',
                    textAlign: TextAlign.center,
                    style: textTheme.bodyMedium,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 32),
            FadeSlideIn(
              delay: const Duration(milliseconds: 50),
              child: _ModeCard(
                title: 'Create Party',
                subtitle: 'Host a new game and invite friends with a code',
                icon: Icons.add_rounded,
                gradient: AppTheme.brandGradient,
                glow: AppTheme.primaryColor,
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => PartyCreateScreen(username: username)),
                ),
              ),
            ),
            const SizedBox(height: 18),
            FadeSlideIn(
              delay: const Duration(milliseconds: 100),
              child: _ModeCard(
                title: 'Join Party',
                subtitle: 'Enter a code or pick a public party',
                icon: Icons.group_add_rounded,
                gradient: AppTheme.accentGradient,
                glow: AppTheme.accentColor,
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const PartyJoinScreen()),
                ),
              ),
            ),
            const SizedBox(height: 28),
            const FadeSlideIn(
              delay: Duration(milliseconds: 150),
              child: _HowItWorks(),
            ),
          ],
        ),
      ),
    );
  }
}

class _ModeCard extends StatelessWidget {
  const _ModeCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.gradient,
    required this.glow,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final Gradient gradient;
  final Color glow;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(26);
    return Pressable(
      child: Container(
        decoration: BoxDecoration(
          gradient: gradient,
          borderRadius: radius,
          boxShadow: [
            BoxShadow(
              color: glow.withValues(alpha: 0.38),
              blurRadius: 26,
              offset: const Offset(0, 12),
            ),
          ],
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: radius,
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(22),
              child: Row(
                children: [
                  Container(
                    height: 64,
                    width: 64,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                          color: Colors.white.withValues(alpha: 0.25)),
                    ),
                    child: Icon(icon, size: 34, color: Colors.white),
                  ),
                  const SizedBox(width: 18),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(title,
                            style: const TextStyle(
                                color: Colors.white,
                                fontSize: 20,
                                fontWeight: FontWeight.w800)),
                        const SizedBox(height: 4),
                        Text(subtitle,
                            style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.88),
                                fontSize: 13,
                                height: 1.3)),
                      ],
                    ),
                  ),
                  const Icon(Icons.arrow_forward_rounded, color: Colors.white),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _HowItWorks extends StatelessWidget {
  const _HowItWorks();

  @override
  Widget build(BuildContext context) {
    const steps = [
      (Icons.qr_code_2_rounded, 'Share the 6-character party code'),
      (Icons.check_circle_outline_rounded, 'Everyone taps Ready in the lobby'),
      (Icons.timer_outlined, 'Answer each round before the timer ends'),
      (Icons.emoji_events_outlined, 'The best score wins the podium'),
    ];
    return AppCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('How it works', style: context.theme.textTheme.titleMedium),
          const SizedBox(height: 12),
          for (final (icon, label) in steps)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                children: [
                  IconBadge(icon: icon, color: AppTheme.accentColor, size: 34),
                  const SizedBox(width: 12),
                  Expanded(
                    child:
                        Text(label, style: context.theme.textTheme.bodyMedium),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// The controller icon. It bobs gently a few times, then rests: moving it
/// forever would redraw the whole screen every frame.
class _FloatingIcon extends StatefulWidget {
  const _FloatingIcon();

  @override
  State<_FloatingIcon> createState() => _FloatingIconState();
}

class _FloatingIconState extends State<_FloatingIcon>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2400),
  );
  late final CurvedAnimation _curve =
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat(reverse: true, count: 4);
    }
  }

  @override
  void dispose() {
    _curve.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _curve,
      builder: (context, child) => Transform.translate(
        offset: Offset(0, -6 * _curve.value),
        child:
            Transform.rotate(angle: 0.05 * (_curve.value - 0.5), child: child),
      ),
      child: Container(
        height: 84,
        width: 84,
        decoration: BoxDecoration(
          gradient: AppTheme.brandGradient,
          borderRadius: BorderRadius.circular(28),
          boxShadow: [
            BoxShadow(
              color: AppTheme.primaryColor.withValues(alpha: 0.45),
              blurRadius: 30,
              offset: const Offset(0, 12),
            ),
          ],
        ),
        child: const Icon(Icons.sports_esports_rounded,
            size: 44, color: Colors.white),
      ),
    );
  }
}
