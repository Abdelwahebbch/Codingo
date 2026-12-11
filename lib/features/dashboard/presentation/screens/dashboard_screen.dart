import 'package:flutter/material.dart';
import 'package:pfe_test/core/ads/app_banner_ad.dart';
import 'package:pfe_test/core/constants/appwrite_constants.dart';
import 'package:pfe_test/core/presentation/animations/fade_slide_in.dart';
import 'package:pfe_test/core/presentation/animations/pressable.dart';
import 'package:pfe_test/core/presentation/widgets/app_widgets.dart';
import 'package:pfe_test/core/theme/app_theme.dart';
import 'package:pfe_test/features/auth/presentation/providers/auth_provider.dart';
import 'package:pfe_test/features/missions/presentation/widgets/mission_tile.dart';
import 'package:pfe_test/features/party/presentation/screens/party_home_screen.dart';
import 'package:pfe_test/features/profile/presentation/providers/progress_provider.dart';
import 'package:pfe_test/features/profile/presentation/screens/badges_screen.dart';
import 'package:pfe_test/features/profile/presentation/screens/profile_screen.dart';
import 'package:pfe_test/features/profile/presentation/widgets/badge_unlocked_toast.dart';
import 'package:pfe_test/features/profile/presentation/widgets/progress_card.dart';
import 'package:pfe_test/features/settings/presentation/screens/settings_screen.dart';
import 'package:provider/provider.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    final progress = context.read<ProgressProvider>();
    final badges = List.of(progress.progress.showingBadges);
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      progress.emptyShowingBadges();
      for (final badge in badges) {
        if (!mounted) return;
        await showBadgeUnlocked(context, badge);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final firstName =
        context.read<AuthProvider>().currentUser?.name.split(' ').first ?? '';
    final screens = [
      const DashboardHome(),
      PartyHomeScreen(username: firstName),
      const BadgesScreen(),
      const SettingsScreen(),
    ];

    return Scaffold(
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 320),
        switchInCurve: Curves.easeOutCubic,
        switchOutCurve: Curves.easeInCubic,
        transitionBuilder: (child, animation) => FadeTransition(
          opacity: animation,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.97, end: 1).animate(animation),
            child: child,
          ),
        ),
        child: KeyedSubtree(
          key: ValueKey(_currentIndex),
          child: screens[_currentIndex],
        ),
      ),
      bottomNavigationBar: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const AppBannerAd(),
          DecoratedBox(
            decoration: BoxDecoration(
              border:
                  Border(top: BorderSide(color: context.colors.outlineVariant)),
            ),
            child: NavigationBar(
              selectedIndex: _currentIndex,
              onDestinationSelected: (value) =>
                  setState(() => _currentIndex = value),
              destinations: const [
                NavigationDestination(
                    icon: Icon(Icons.home_outlined),
                    selectedIcon: Icon(Icons.home_rounded),
                    label: 'Home'),
                NavigationDestination(
                    icon: Icon(Icons.sports_esports_outlined),
                    selectedIcon: Icon(Icons.sports_esports),
                    label: 'Party'),
                NavigationDestination(
                    icon: Icon(Icons.emoji_events_outlined),
                    selectedIcon: Icon(Icons.emoji_events),
                    label: 'Badges'),
                NavigationDestination(
                    icon: Icon(Icons.settings_outlined),
                    selectedIcon: Icon(Icons.settings),
                    label: 'Settings'),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class DashboardHome extends StatelessWidget {
  const DashboardHome({super.key});

  String _greeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good morning';
    if (hour < 18) return 'Good afternoon';
    return 'Good evening';
  }

  @override
  Widget build(BuildContext context) {
    final dataService = context.watch<ProgressProvider>();
    final user = dataService.progress;
    final missions = user.missions;
    final done = missions.where((m) => m.isCompleted).length;
    final name =
        context.watch<AuthProvider>().currentUser?.name.split(' ').first ??
            'Guest';
    final textTheme = context.theme.textTheme;

    return SafeArea(
      bottom: false,
      child: RefreshIndicator(
        color: AppTheme.primaryColor,
        onRefresh: () async {
          try {
            await dataService.refresh();
          } catch (e) {
            if (!context.mounted) return;
            ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('No Internet connection !')));
          }
        },
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(
              parent: BouncingScrollPhysics()),
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
              sliver: SliverList.list(children: [
                FadeSlideIn(
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('${_greeting()} 👋',
                                style: textTheme.bodyMedium),
                            const SizedBox(height: 2),
                            Text(name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: textTheme.headlineMedium),
                          ],
                        ),
                      ),
                      Pressable(
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (_) => const ProfileScreen()),
                        ),
                        child: Hero(
                          tag: userAvatarHeroTag,
                          child: GradientAvatar(
                            imageUrl: user.imageId.isEmpty
                                ? null
                                : AppwriteConstants.avatarUrl(user.imageId),
                            radius: 24,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                FadeSlideIn(
                  delay: const Duration(milliseconds: 80),
                  child: ProgressCard(user: user),
                ),
                const SizedBox(height: 28),
                FadeSlideIn(
                  delay: const Duration(milliseconds: 160),
                  child: SectionHeader(
                    "Today's missions",
                    trailing: missions.isEmpty
                        ? null
                        : Pill(
                            label: '$done / ${missions.length} done',
                            icon: Icons.check_circle,
                            color: done == missions.length
                                ? AppTheme.successColor
                                : AppTheme.accentColor,
                          ),
                  ),
                ),
                const SizedBox(height: 12),
              ]),
            ),
            if (missions.isEmpty)
              const SliverToBoxAdapter(
                child: FadeSlideIn(
                  delay: Duration(milliseconds: 220),
                  child: EmptyState(
                    icon: Icons.rocket_launch_outlined,
                    title: 'No missions at the moment',
                    message: 'Pull down to refresh, or check back later.',
                  ),
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                sliver: SliverList.builder(
                  itemCount: missions.length,
                  itemBuilder: (context, index) => FadeSlideIn.staggered(
                    index: index + 3,
                    child: MissionTile(mission: missions[index]),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
