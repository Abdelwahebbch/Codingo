import 'package:flutter/material.dart';
import 'package:pfe_test/features/missions/domain/entities/mission.dart';
import 'package:pfe_test/core/theme/app_theme.dart';

class OrderingChallenge extends StatefulWidget {
  final Mission mission;
  final Function(List<String>) onOrderChanged;

  const OrderingChallenge(
      {super.key, required this.mission, required this.onOrderChanged});

  @override
  State<OrderingChallenge> createState() => _OrderingChallengeState();
}

class _OrderingChallengeState extends State<OrderingChallenge> {
  late List<String> _currentOrder;

  @override
  void initState() {
    super.initState();
    _currentOrder = List.from(widget.mission.options ?? [])..shuffle();
    widget.onOrderChanged(_currentOrder);
  }

  @override
  Widget build(BuildContext context) {
    return ReorderableListView(
      buildDefaultDragHandles: false,
      proxyDecorator: (child, index, animation) => AnimatedBuilder(
        animation: animation,
        builder: (context, child) => Transform.scale(
          scale: 1 + 0.04 * Curves.easeOut.transform(animation.value),
          child: Material(
            color: Colors.transparent,
            elevation: 8 * animation.value,
            shadowColor: AppTheme.primaryColor.withValues(alpha: 0.5),
            borderRadius: BorderRadius.circular(AppTheme.radiusMd),
            child: child,
          ),
        ),
        child: child,
      ),
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      // onReorderItem already adjusts newIndex for the removed item.
      onReorderItem: (oldIndex, newIndex) {
        setState(() {
          final item = _currentOrder.removeAt(oldIndex);
          _currentOrder.insert(newIndex, item);
          widget.onOrderChanged(_currentOrder);
        });
      },
      children: [
        for (int i = 0; i < _currentOrder.length; i++)
          ReorderableDelayedDragStartListener(
            key: ValueKey(_currentOrder[i]),
            index: i,
            child: Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
              decoration: BoxDecoration(
                color: context.colors.surface,
                borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                border: Border.all(color: context.colors.outlineVariant),
              ),
              child: Row(
                children: [
                  Container(
                    height: 28,
                    width: 28,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: AppTheme.primaryColor.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text('${i + 1}',
                        style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            color: AppTheme.primaryColor)),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      _currentOrder[i],
                      style: const TextStyle(
                          fontFamily: 'monospace', fontSize: 14),
                    ),
                  ),
                  ReorderableDragStartListener(
                    index: i,
                    child: Icon(Icons.drag_indicator_rounded,
                        color: context.colors.onSurfaceVariant),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
