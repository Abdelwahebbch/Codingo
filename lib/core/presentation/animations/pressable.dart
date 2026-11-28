import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Shrinks [child] slightly while a finger is on it, for tactile feedback.
///
/// It listens to raw pointer events, so it never competes with buttons,
/// ink wells or scrolling inside [child]. Pass [onTap] to make the whole
/// area tappable.
class Pressable extends StatefulWidget {
  const Pressable({
    super.key,
    required this.child,
    this.onTap,
    this.pressedScale = 0.97,
    this.haptic = true,
    this.enabled = true,
  });

  final Widget child;
  final VoidCallback? onTap;
  final double pressedScale;
  final bool haptic;
  final bool enabled;

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _pressed = false;
  Offset? _downAt;

  void _set(bool value) {
    if (_pressed != value && mounted) setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.enabled) return widget.child;
    Widget child = widget.child;
    if (widget.onTap != null) {
      child = GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          if (widget.haptic) HapticFeedback.selectionClick();
          widget.onTap!();
        },
        child: child,
      );
    }
    return Listener(
      onPointerDown: (e) {
        _downAt = e.position;
        _set(true);
      },
      onPointerMove: (e) {
        // A drag (scrolling) cancels the pressed look.
        if (_downAt != null && (e.position - _downAt!).distance > 12) {
          _set(false);
        }
      },
      onPointerUp: (_) => _set(false),
      onPointerCancel: (_) => _set(false),
      child: AnimatedScale(
        scale: _pressed ? widget.pressedScale : 1,
        duration: Duration(milliseconds: _pressed ? 90 : 200),
        curve: _pressed ? Curves.easeOut : Curves.easeOutBack,
        child: child,
      ),
    );
  }
}
