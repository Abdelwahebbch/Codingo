import 'package:flutter/material.dart';
import 'package:pfe_test/core/constants/appwrite_constants.dart';
import 'package:pfe_test/core/presentation/animations/fade_slide_in.dart';
import 'package:pfe_test/core/presentation/widgets/app_widgets.dart';
import 'package:pfe_test/core/theme/app_theme.dart';
import 'package:pfe_test/features/auth/presentation/providers/auth_provider.dart';
import 'package:pfe_test/features/auth/presentation/screens/login_screen.dart';
import 'package:pfe_test/features/profile/presentation/providers/progress_provider.dart';
import 'package:pfe_test/features/profile/presentation/screens/edit_profile_screen.dart';
import 'package:pfe_test/features/profile/presentation/widgets/rank_widget.dart';
import 'package:provider/provider.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final progress = context.watch<ProgressProvider>().progress;
    final auth = context.watch<AuthProvider>();
    final user = auth.currentUser;
    final textTheme = context.theme.textTheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Profile'),
        actions: [
          IconButton(
            tooltip: 'Edit profile',
            icon: const Icon(Icons.edit_outlined),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const EditProfileScreen()),
            ),
          ),
          IconButton(
            tooltip: 'Log out',
            icon: const Icon(Icons.logout_rounded),
            onPressed: () async {
              Navigator.of(context).pushAndRemoveUntil(
                MaterialPageRoute(builder: (_) => const LoginScreen()),
                (route) => false,
              );
              await auth.signOut();
            },
          ),
        ],
      ),
      body: ListView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          Center(
            child: Hero(
              tag: userAvatarHeroTag,
              child: GradientAvatar(
                imageUrl: progress.imageId.isEmpty
                    ? null
                    : AppwriteConstants.avatarUrl(progress.imageId),
                radius: 56,
                ringWidth: 3.5,
              ),
            ),
          ),
          const SizedBox(height: 16),
          FadeSlideIn(
            child: Column(
              children: [
                Text(user?.name ?? 'Guest',
                    textAlign: TextAlign.center,
                    style: textTheme.headlineSmall),
                const SizedBox(height: 2),
                Text(user?.email ?? '',
                    textAlign: TextAlign.center, style: textTheme.bodyMedium),
                if (progress.bio.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Text(progress.bio,
                      textAlign: TextAlign.center,
                      style: textTheme.bodyMedium
                          ?.copyWith(color: AppTheme.accentColor)),
                ],
                const SizedBox(height: 12),
                Pill(
                  label: progress.progLanguage,
                  icon: Icons.code_rounded,
                  color: AppTheme.primaryColor,
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          FadeSlideIn(
            delay: const Duration(milliseconds: 100),
            child: Row(
              children: [
                _StatCard(
                    icon: Icons.task_alt_rounded,
                    color: AppTheme.successColor,
                    label: 'Missions',
                    value: progress.nbMissions),
                const SizedBox(width: 12),
                _StatCard(
                    icon: Icons.diamond_outlined,
                    color: AppTheme.accentColor,
                    label: 'Points',
                    value: progress.totalPoints),
                const SizedBox(width: 12),
                _StatCard(
                    icon: Icons.leaderboard_rounded,
                    color: AppTheme.warningColor,
                    label: 'Rank',
                    value: progress.rank,
                    prefix: '#'),
              ],
            ),
          ),
          const SizedBox(height: 24),
          FadeSlideIn(
            delay: const Duration(milliseconds: 200),
            child: AppCard(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Elo rank', style: textTheme.titleLarge),
                  const SizedBox(height: 16),
                  Center(
                    child: RankWidget(
                      elo: progress.elo,
                      rank: progress.rank,
                      showBar: true,
                      height: 110,
                      width: 110,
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

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.icon,
    required this.color,
    required this.label,
    required this.value,
    this.prefix = '',
  });

  final IconData icon;
  final Color color;
  final String label;
  final int value;
  final String prefix;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: AppCard(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
        child: Column(
          children: [
            IconBadge(icon: icon, color: color, size: 38),
            const SizedBox(height: 10),
            TweenAnimationBuilder<int>(
              tween: IntTween(begin: 0, end: value),
              duration: const Duration(milliseconds: 1100),
              curve: Curves.easeOutCubic,
              builder: (context, v, _) => FittedBox(
                child: Text('$prefix$v',
                    style: context.theme.textTheme.titleLarge
                        ?.copyWith(fontWeight: FontWeight.w800)),
              ),
            ),
            Text(label, style: context.theme.textTheme.bodySmall),
          ],
        ),
      ),
    );
  }
}
