import 'package:flutter/material.dart';
import 'package:pfe_test/core/presentation/animations/fade_slide_in.dart';
import 'package:pfe_test/core/presentation/widgets/app_widgets.dart';
import 'package:pfe_test/core/theme/app_theme.dart';
import 'package:pfe_test/features/auth/presentation/providers/auth_provider.dart';
import 'package:pfe_test/features/auth/presentation/screens/login_screen.dart';
import 'package:pfe_test/features/auth/presentation/widgets/delete_account_dialog.dart';
import 'package:pfe_test/features/classes/presentation/providers/classes_provider.dart';
import 'package:pfe_test/features/profile/presentation/providers/progress_provider.dart';
import 'package:pfe_test/features/profile/presentation/screens/edit_profile_screen.dart';
import 'package:pfe_test/features/settings/presentation/screens/edit_prog_lang_screen.dart';
import 'package:provider/provider.dart';

import 'support_screens.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  void _push(BuildContext context, Widget screen) =>
      Navigator.push(context, MaterialPageRoute(builder: (_) => screen));

  Future<void> _logout(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: const Icon(Icons.logout_rounded, color: AppTheme.errorColor),
        title: const Text('Log out?'),
        content: const Text('You can sign back in at any time.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: AppTheme.errorColor),
            child: const Text('Log out'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    final auth = context.read<AuthProvider>();
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
    await auth.signOut();
  }

  Future<void> _deleteAccount(BuildContext context) async {
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final classes = context.read<ClassesProvider>();
    final userId = context.read<AuthProvider>().currentUser?.id;
    // Without an answer the deletion goes on: it is the player's right.
    final isInCentre = await classes
        .isInCentre()
        .timeout(const Duration(seconds: 5))
        .catchError((Object _) => false);
    if (!context.mounted) return;
    final deleted = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => DeleteAccountDialog(isInCentre: isInCentre),
    );
    if (deleted != true) return;
    if (userId != null) await classes.forgetAccount(userId);
    navigator.pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
    messenger.showSnackBar(
        const SnackBar(content: Text('Your account was deleted.')));
  }

  @override
  Widget build(BuildContext context) {
    final progress = context.watch<ProgressProvider>().progress;
    final user = context.watch<AuthProvider>().currentUser;
    final themeManager = context.watch<ThemeManager>();
    final isDark = themeManager.themeMode == ThemeMode.dark;
    var i = 0;
    Widget step(Widget child) =>
        FadeSlideIn.staggered(index: i++, child: child);

    return SafeArea(
      bottom: false,
      child: ListView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
        children: [
          step(Text('Settings', style: context.theme.textTheme.headlineMedium)),
          const SizedBox(height: 20),
          step(AppCard(
            gradient: AppTheme.brandGradient,
            glowColor: AppTheme.primaryColor,
            onTap: () => _push(context, const EditProfileScreen()),
            child: Row(
              children: [
                GradientAvatar(
                  imageUrl: progress.imageId.isEmpty ? null : progress.imageId,
                  radius: 26,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(user?.name ?? 'Guest',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.w800)),
                      Text(user?.email ?? '',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.8))),
                    ],
                  ),
                ),
                const Icon(Icons.edit_rounded, color: Colors.white),
              ],
            ),
          )),
          const SizedBox(height: 24),
          step(const _SectionLabel('ACCOUNT')),
          step(_Group(children: [
            _SettingTile(
              icon: Icons.person_outline_rounded,
              color: AppTheme.primaryColor,
              title: 'Edit profile',
              onTap: () => _push(context, const EditProfileScreen()),
            ),
            _SettingTile(
              icon: Icons.code_rounded,
              color: AppTheme.accentColor,
              title: 'Learning language',
              subtitle: progress.progLanguage,
              onTap: () => _push(context, const EditProgLangScreen()),
            ),
          ])),
          step(const _SectionLabel('PREFERENCES')),
          step(_Group(children: [
            const _NotificationsTile(),
            _SettingTile(
              icon: isDark ? Icons.dark_mode_rounded : Icons.light_mode_rounded,
              color: const Color(0xFFA855F7),
              title: 'Dark mode',
              onTap: () => themeManager.toggleTheme(!isDark),
              trailing: Switch(
                value: isDark,
                onChanged: themeManager.toggleTheme,
              ),
            ),
          ])),
          step(const _SectionLabel('SUPPORT')),
          step(_Group(children: [
            _SettingTile(
              icon: Icons.help_outline_rounded,
              color: const Color(0xFF3B82F6),
              title: 'Help center',
              onTap: () => _push(context, const HelpCenterScreen()),
            ),
            _SettingTile(
              icon: Icons.privacy_tip_outlined,
              color: const Color(0xFF14B8A6),
              title: 'Privacy policy',
              onTap: () => _push(context, const PrivacyPolicyScreen()),
            ),
            _SettingTile(
              icon: Icons.chat_bubble_outline_rounded,
              color: const Color(0xFFEC4899),
              title: 'Share your feedback',
              onTap: () => _push(context, const FeedbackBox()),
            ),
          ])),
          const SizedBox(height: 28),
          step(OutlinedButton.icon(
            onPressed: () => _logout(context),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppTheme.errorColor,
              side:
                  BorderSide(color: AppTheme.errorColor.withValues(alpha: 0.5)),
            ),
            icon: const Icon(Icons.logout_rounded),
            label: const Text('LOG OUT'),
          )),
          const SizedBox(height: 8),
          step(TextButton(
            onPressed: () => _deleteAccount(context),
            style: TextButton.styleFrom(foregroundColor: AppTheme.errorColor),
            child: const Text('Delete account'),
          )),
          const SizedBox(height: 16),
          Center(
            child:
                Text('Version 2.3.2', style: context.theme.textTheme.bodySmall),
          ),
        ],
      ),
    );
  }
}

/// Turns the notifications about class missions on and off.
class _NotificationsTile extends StatefulWidget {
  const _NotificationsTile();

  @override
  State<_NotificationsTile> createState() => _NotificationsTileState();
}

class _NotificationsTileState extends State<_NotificationsTile> {
  bool _isOn = false;
  bool _isBusy = false;

  @override
  void initState() {
    super.initState();
    context.read<ClassesProvider>().areNotificationsOn().then((isOn) {
      if (mounted) setState(() => _isOn = isOn);
    }, onError: (Object e) => debugPrint('Settings - notifications: $e'));
  }

  Future<void> _change(bool wanted) async {
    if (_isBusy) return;
    final messenger = ScaffoldMessenger.of(context);
    final before = _isOn;
    setState(() {
      _isOn = wanted;
      _isBusy = true;
    });
    var isOn = before;
    String? problem;
    try {
      isOn = await context.read<ClassesProvider>().setNotifications(wanted);
      if (wanted && !isOn) {
        problem = 'Allow notifications for Codingo in the Android settings.';
      }
    } catch (e) {
      debugPrint('Settings - notifications: $e');
      problem = 'This could not be changed. Check your connection.';
    }
    if (problem != null) {
      messenger.showSnackBar(SnackBar(content: Text(problem)));
    }
    if (!mounted) return;
    setState(() {
      _isOn = isOn;
      _isBusy = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return _SettingTile(
      icon: Icons.notifications_none_rounded,
      color: AppTheme.primaryColor,
      title: 'Class notifications',
      subtitle: 'New missions and due dates',
      onTap: () => _change(!_isOn),
      trailing: Switch(value: _isOn, onChanged: _change),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
      child: Text(text,
          style: const TextStyle(
              color: AppTheme.accentColor,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.4,
              fontSize: 12)),
    );
  }
}

class _Group extends StatelessWidget {
  const _Group({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      margin: const EdgeInsets.only(bottom: 20),
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) const Divider(indent: 64, endIndent: 16),
            children[i],
          ],
        ],
      ),
    );
  }
}

class _SettingTile extends StatelessWidget {
  const _SettingTile({
    required this.icon,
    required this.color,
    required this.title,
    this.subtitle,
    this.trailing,
    this.onTap,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onTap,
      leading: IconBadge(icon: icon, color: color, size: 38),
      title: Text(title, style: context.theme.textTheme.titleMedium),
      subtitle: subtitle == null
          ? null
          : Text(subtitle!, style: context.theme.textTheme.bodySmall),
      trailing: trailing ??
          Icon(Icons.chevron_right_rounded,
              color: context.colors.onSurfaceVariant),
    );
  }
}
