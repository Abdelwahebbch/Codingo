import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Fades and slides [child] into place once, when first built.
///
/// The delay is part of the animation itself (no timers), so it is safe in
/// widget tests. It is skipped when the OS asks for reduced motion, and for
/// list items built while scrolling: those must be readable right away.
class FadeSlideIn extends StatefulWidget {
  const FadeSlideIn({
    super.key,
    required this.child,
    this.delay = Duration.zero,
    this.duration = const Duration(milliseconds: 280),
    this.offset = const Offset(0, 16),
    this.curve = Curves.easeOutCubic,
  });

  /// For list items: each [index] starts a little after the previous one.
  FadeSlideIn.staggered({
    super.key,
    required int index,
    required this.child,
    Duration step = const Duration(milliseconds: 30),
    this.duration = const Duration(milliseconds: 280),
    this.offset = const Offset(0, 16),
    this.curve = Curves.easeOutCubic,
  }) : delay = step * math.min(index, 8);

  final Widget child;
  final Duration delay;
  final Duration duration;

  /// Starting offset in logical pixels.
  final Offset offset;
  final Curve curve;

  @override
  State<FadeSlideIn> createState() => _FadeSlideInState();
}

class _FadeSlideInState extends State<FadeSlideIn>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final CurvedAnimation _progress;

  @override
  void initState() {
    super.initState();
    final total = widget.delay + widget.duration;
    _controller = AnimationController(vsync: this, duration: total);
    final start = total.inMicroseconds == 0
        ? 0.0
        : widget.delay.inMicroseconds / total.inMicroseconds;
    _progress = CurvedAnimation(
      parent: _controller,
      curve: Interval(start, 1, curve: widget.curve),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_controller.isAnimating || _controller.isCompleted) return;
    if ((MediaQuery.maybeDisableAnimationsOf(context) ?? false) ||
        _isScrolling) {
      _controller.value = 1;
    } else {
      _controller.forward();
    }
  }

  bool get _isScrolling =>
      context
          .findAncestorStateOfType<ScrollableState>()
          ?.position
          .isScrollingNotifier
          .value ??
      false;

  @override
  void dispose() {
    _progress.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _progress,
      child: AnimatedBuilder(
        animation: _progress,
        child: widget.child,
        builder: (context, child) => Transform.translate(
          offset: widget.offset * (1 - _progress.value),
          child: child,
        ),
      ),
    );
  }
}
