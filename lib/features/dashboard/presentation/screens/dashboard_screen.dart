import 'package:flutter/material.dart';
import 'package:pfe_test/core/ads/app_banner_ad.dart';
import 'package:pfe_test/core/presentation/animations/fade_slide_in.dart';
import 'package:pfe_test/core/presentation/animations/pressable.dart';
import 'package:pfe_test/core/presentation/widgets/app_widgets.dart';
import 'package:pfe_test/core/theme/app_theme.dart';
import 'package:pfe_test/features/auth/presentation/providers/auth_provider.dart';
import 'package:pfe_test/features/classes/presentation/providers/classes_provider.dart';
import 'package:pfe_test/features/classes/presentation/screens/class_screen.dart';
import 'package:pfe_test/features/classes/presentation/screens/join_class_screen.dart';
import 'package:pfe_test/features/classes/presentation/widgets/classes_card.dart';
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

  /// Tabs opened so far. A tab is built on first use, then kept, so going
  /// back to it is instant and keeps its scroll position.
  final _opened = {0};

  late final ClassesProvider _classes = context.read<ClassesProvider>();
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: _classes.onResumed);
    _classes.addListener(_openDestination);
    _openDestination();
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
  void dispose() {
    _classes.removeListener(_openDestination);
    _lifecycle.dispose();
    super.dispose();
  }

  /// Opens what a link or a notification asked for. The player is signed in
  /// and past the onboarding once the dashboard shows.
  void _openDestination() {
    final destination = _classes.takeDestination();
    if (destination == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      Navigator.push(
          context,
          MaterialPageRoute(
              builder: (_) => switch (destination) {
                    JoinDestination(:final code) => JoinClassScreen(code: code),
                    ClassPageDestination(:final classId) =>
                      ClassScreen(classId: classId),
                  }));
    });
    WidgetsBinding.instance.scheduleFrame();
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
      body: IndexedStack(
        index: _currentIndex,
        sizing: StackFit.expand,
        children: [
          for (var i = 0; i < screens.length; i++)
            if (_opened.contains(i))
              _Tab(isActive: i == _currentIndex, child: screens[i])
            else
              const SizedBox.shrink(),
        ],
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
              animationDuration: const Duration(milliseconds: 250),
              onDestinationSelected: (value) => setState(() {
                _currentIndex = value;
                _opened.add(value);
              }),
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

/// One dashboard tab. Fades in when it is shown again; its animations stop
/// while it is hidden.
class _Tab extends StatelessWidget {
  const _Tab({required this.isActive, required this.child});

  final bool isActive;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return TickerMode(
      enabled: isActive,
      child: AnimatedOpacity(
        opacity: isActive ? 1 : 0,
        duration: Duration(milliseconds: isActive ? 160 : 0),
        curve: Curves.easeOut,
        // The tabs are all alive at once, so they cannot share the route's
        // scroll controller.
        child: PrimaryScrollController.none(child: child),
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
                            imageUrl:
                                user.imageId.isEmpty ? null : user.imageId,
                            radius: 24,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                FadeSlideIn(
                  delay: const Duration(milliseconds: 40),
                  child: ProgressCard(user: user),
                ),
                const SizedBox(height: 16),
                const FadeSlideIn(
                  delay: Duration(milliseconds: 60),
                  child: ClassesCard(),
                ),
                const SizedBox(height: 28),
                FadeSlideIn(
                  delay: const Duration(milliseconds: 80),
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
                  delay: Duration(milliseconds: 110),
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
