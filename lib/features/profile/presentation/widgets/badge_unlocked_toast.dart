import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:pfe_test/core/theme/app_theme.dart';
import 'package:pfe_test/features/profile/presentation/utils/badge_catalog.dart';

/// Drops a "badge unlocked" banner from the top of the screen, and completes
/// once it has gone again (after a few seconds, or when tapped).
Future<void> showBadgeUnlocked(BuildContext context, String badgeName) async {
  final badge = badgeByName(badgeName);
  if (badge == null) return;
  final overlay = Overlay.maybeOf(context);
  if (overlay == null) return;

  final done = Completer<void>();
  late final OverlayEntry entry;
  entry = OverlayEntry(
    builder: (_) => _BadgeToast(
      badge: badge,
      onDismissed: () {
        entry.remove();
        if (!done.isCompleted) done.complete();
      },
    ),
  );
  overlay.insert(entry);
  HapticFeedback.mediumImpact();
  return done.future;
}

class _BadgeToast extends StatefulWidget {
  const _BadgeToast({required this.badge, required this.onDismissed});

  final BadgeInfo badge;
  final VoidCallback onDismissed;

  @override
  State<_BadgeToast> createState() => _BadgeToastState();
}

class _BadgeToastState extends State<_BadgeToast>
    with TickerProviderStateMixin {
  late final AnimationController _enter = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 650),
    reverseDuration: const Duration(milliseconds: 300),
  );
  late final AnimationController _shine = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  );
  Timer? _timer;
  bool _closing = false;

  @override
  void initState() {
    super.initState();
    _enter.forward().then((_) {
      if (mounted) _shine.forward();
    });
    _timer = Timer(const Duration(milliseconds: 3200), _close);
  }

  Future<void> _close() async {
    if (_closing) return;
    _closing = true;
    _timer?.cancel();
    await _enter.reverse();
    widget.onDismissed();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _enter.dispose();
    _shine.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final badge = widget.badge;
    final slide = CurvedAnimation(
        parent: _enter, curve: Curves.elasticOut, reverseCurve: Curves.easeIn);
    final fade = CurvedAnimation(
        parent: _enter, curve: const Interval(0, 0.4, curve: Curves.easeOut));
    final iconPop = CurvedAnimation(
        parent: _enter,
        curve: const Interval(0.3, 1, curve: Curves.elasticOut));

    return Positioned(
      top: MediaQuery.paddingOf(context).top + 12,
      left: 16,
      right: 16,
      child: SlideTransition(
        position: Tween(begin: const Offset(0, -1.6), end: Offset.zero)
            .animate(slide),
        child: FadeTransition(
          opacity: fade,
          child: GestureDetector(
            onTap: _close,
            onVerticalDragEnd: (_) => _close(),
            child: Material(
              color: Colors.transparent,
              child: Container(
                padding: const EdgeInsets.all(1.5),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(22),
                  gradient: LinearGradient(
                      colors: [badge.color, AppTheme.primaryColor]),
                  boxShadow: [
                    BoxShadow(
                      color: badge.color.withValues(alpha: 0.4),
                      blurRadius: 28,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(20.5),
                  child: Stack(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 14),
                        color: AppTheme.cardColor,
                        child: Row(
                          children: [
                            ScaleTransition(
                              scale: iconPop,
                              child: Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: badge.color.withValues(alpha: 0.18),
                                  border: Border.all(
                                      color: badge.color, width: 1.5),
                                ),
                                child: Icon(badge.icon,
                                    color: badge.color, size: 28),
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Text(
                                    'BADGE UNLOCKED',
                                    style: TextStyle(
                                      color: AppTheme.warningColor,
                                      fontSize: 11,
                                      letterSpacing: 1.4,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    badge.name,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 17,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  Text(
                                    badge.description,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                        color: Colors.white70, fontSize: 12),
                                  ),
                                ],
                              ),
                            ),
                            const Text('🏆', style: TextStyle(fontSize: 26)),
                          ],
                        ),
                      ),
                      // A light sweep across the card once it lands.
                      Positioned.fill(
                        child: IgnorePointer(
                          child: AnimatedBuilder(
                            animation: _shine,
                            builder: (context, _) {
                              final x = -1.5 + 3 * _shine.value;
                              return DecoratedBox(
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    begin: Alignment(x - 0.4, -1),
                                    end: Alignment(x + 0.4, 1),
                                    colors: [
                                      Colors.white.withValues(alpha: 0),
                                      Colors.white.withValues(alpha: 0.12),
                                      Colors.white.withValues(alpha: 0),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
