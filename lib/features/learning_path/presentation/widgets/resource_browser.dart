import 'package:flutter/material.dart';
import 'package:pfe_test/core/presentation/animations/fade_slide_in.dart';
import 'package:pfe_test/core/presentation/animations/pressable.dart';
import 'package:pfe_test/core/presentation/widgets/app_widgets.dart';
import 'package:pfe_test/core/theme/app_theme.dart';
import 'package:pfe_test/features/learning_path/domain/entities/learning_resource.dart';
import 'package:pfe_test/features/learning_path/domain/usecases/learning_path_usecases.dart';
import 'package:pfe_test/features/learning_path/presentation/screens/resource_detail_screen.dart';
import 'package:pfe_test/features/learning_path/presentation/utils/learning_resource_colors.dart';
import 'package:pfe_test/injection_container.dart';

/// Searchable, filterable list of learning resources, shared by the
/// resources, courses and documentation screens.
class ResourceBrowser extends StatefulWidget {
  const ResourceBrowser({
    super.key,
    required this.title,
    required this.heading,
    required this.subtitle,
    required this.icon,
    required this.gradient,
    required this.noun,
    this.types,
  });

  final String title;
  final String heading;
  final String subtitle;
  final IconData icon;
  final Gradient gradient;

  /// Plural word used in the search hint and counts, e.g. "courses".
  final String noun;

  /// Resource types to include; all types when null. A type filter is shown
  /// when more than one type is included.
  final List<ResourceType>? types;

  @override
  State<ResourceBrowser> createState() => _ResourceBrowserState();
}

class _ResourceBrowserState extends State<ResourceBrowser> {
  late final List<LearningResource> _all;
  ResourceType? _type;
  DifficultyLevel? _difficulty;
  String _query = '';

  List<ResourceType> get _types => widget.types ?? ResourceType.values;

  @override
  void initState() {
    super.initState();
    _all = sl<GetLearningResources>()()
        .where((r) => _types.contains(r.type))
        .toList();
  }

  List<LearningResource> get _filtered {
    final q = _query.toLowerCase();
    return _all.where((r) {
      return (_type == null || r.type == _type) &&
          (_difficulty == null || r.difficulty == _difficulty) &&
          (q.isEmpty ||
              r.title.toLowerCase().contains(q) ||
              r.description.toLowerCase().contains(q));
    }).toList();
  }

  static String typeLabel(ResourceType type) {
    switch (type) {
      case ResourceType.video:
        return '🎥 Video';
      case ResourceType.documentation:
        return '📚 Docs';
      case ResourceType.exercise:
        return '💪 Exercise';
      case ResourceType.article:
        return '📄 Article';
      case ResourceType.tutorial:
        return '🎓 Tutorial';
      case ResourceType.webinar:
        return '🎤 Webinar';
      case ResourceType.book:
        return '📖 Book';
      case ResourceType.interactive:
        return '🎮 Interactive';
    }
  }

  @override
  Widget build(BuildContext context) {
    final results = _filtered;
    final textTheme = context.theme.textTheme;
    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
            sliver: SliverList.list(children: [
              FadeSlideIn(
                child: AppCard(
                  gradient: widget.gradient,
                  padding: const EdgeInsets.all(18),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Icon(widget.icon, color: Colors.white, size: 28),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(widget.heading,
                                style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 18,
                                    fontWeight: FontWeight.w800)),
                            const SizedBox(height: 2),
                            Text(widget.subtitle,
                                style: TextStyle(
                                    color:
                                        Colors.white.withValues(alpha: 0.85))),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                onChanged: (v) => setState(() => _query = v),
                decoration: InputDecoration(
                  hintText: 'Search ${widget.noun}…',
                  prefixIcon: const Icon(Icons.search_rounded),
                ),
              ),
              const SizedBox(height: 14),
              if (_types.length > 1) ...[
                _ChipRow<ResourceType>(
                  values: _types,
                  selected: _type,
                  label: typeLabel,
                  onSelected: (t) => setState(() => _type = t),
                ),
                const SizedBox(height: 8),
              ],
              _ChipRow<DifficultyLevel>(
                values: DifficultyLevel.values,
                selected: _difficulty,
                label: (d) => d.name[0].toUpperCase() + d.name.substring(1),
                color: (d) => d.color,
                onSelected: (d) => setState(() => _difficulty = d),
              ),
              const SizedBox(height: 16),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 200),
                child: Text(
                  'Found ${results.length} ${widget.noun}',
                  key: ValueKey(results.length),
                  style: textTheme.bodySmall,
                ),
              ),
              const SizedBox(height: 10),
            ]),
          ),
          if (results.isEmpty)
            const SliverToBoxAdapter(
              child: EmptyState(
                icon: Icons.search_off_rounded,
                title: 'Nothing found',
                message: 'Try adjusting your search or filters',
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
              sliver: SliverList.builder(
                itemCount: results.length,
                itemBuilder: (context, i) => FadeSlideIn.staggered(
                  key: ValueKey(results[i].id),
                  index: i,
                  child: ResourceCard(resource: results[i]),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Horizontally scrolling single-select chips; tapping again clears.
class _ChipRow<T> extends StatelessWidget {
  const _ChipRow({
    required this.values,
    required this.selected,
    required this.label,
    required this.onSelected,
    this.color,
  });

  final List<T> values;
  final T? selected;
  final String Function(T) label;
  final Color Function(T)? color;
  final ValueChanged<T?> onSelected;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 38,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        itemCount: values.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, i) {
          final value = values[i];
          final isSelected = value == selected;
          final c = color?.call(value) ?? AppTheme.primaryColor;
          return Pressable(
            onTap: () => onSelected(isSelected ? null : value),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              padding: const EdgeInsets.symmetric(horizontal: 14),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: isSelected ? c : context.colors.surface,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                    color: isSelected ? c : context.colors.outlineVariant),
              ),
              child: Text(
                label(value),
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                  color: isSelected ? Colors.white : context.colors.onSurface,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// A resource summary that opens [ResourceDetailScreen].
class ResourceCard extends StatelessWidget {
  const ResourceCard({super.key, required this.resource});

  final LearningResource resource;

  @override
  Widget build(BuildContext context) {
    final textTheme = context.theme.textTheme;
    return AppCard(
      margin: const EdgeInsets.only(bottom: 14),
      padding: EdgeInsets.zero,
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(
            builder: (_) => ResourceDetailScreen(resource: resource)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (resource.thumbnailUrl != null)
            ClipRRect(
              borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(AppTheme.radiusLg)),
              child: Hero(
                tag: 'resource-${resource.id}',
                child:
                    ResourceThumbnail(url: resource.thumbnailUrl!, height: 150),
              ),
            ),
          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    Pill(
                        label: resource.typeLabel,
                        color: AppTheme.primaryColor),
                    Pill(
                        label: resource.difficultyLabel,
                        color: resource.difficultyColor),
                    if (resource.isPremium)
                      const Pill(label: '👑 Premium', color: Color(0xFFF59E0B)),
                  ],
                ),
                const SizedBox(height: 10),
                Text(resource.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.titleMedium),
                const SizedBox(height: 4),
                Text(resource.description,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.bodySmall),
                const SizedBox(height: 10),
                Row(
                  children: [
                    const Icon(Icons.star_rounded,
                        size: 16, color: Color(0xFFF59E0B)),
                    const SizedBox(width: 3),
                    Text('${resource.rating}',
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text('by ${resource.author}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.bodySmall),
                    ),
                    if (resource.durationLabel.isNotEmpty) ...[
                      Icon(Icons.schedule_rounded,
                          size: 14, color: context.colors.onSurfaceVariant),
                      const SizedBox(width: 3),
                      Text(resource.durationLabel, style: textTheme.bodySmall),
                    ],
                  ],
                ),
                if (resource.tags.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final tag in resource.tags.take(3))
                        Text('#$tag',
                            style: textTheme.bodySmall
                                ?.copyWith(color: AppTheme.accentColor)),
                      if (resource.tags.length > 3)
                        Text('+${resource.tags.length - 3}',
                            style: textTheme.bodySmall),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Network thumbnail with a shimmer-free placeholder and error fallback.
class ResourceThumbnail extends StatelessWidget {
  const ResourceThumbnail({super.key, required this.url, required this.height});
  final String url;
  final double height;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      color: context.colors.surfaceContainerHigh,
      child: Image.network(
        url,
        fit: BoxFit.cover,
        frameBuilder: (context, child, frame, sync) => AnimatedOpacity(
          opacity: sync || frame != null ? 1 : 0,
          duration: const Duration(milliseconds: 400),
          child: child,
        ),
        errorBuilder: (_, __, ___) => Center(
          child: Icon(Icons.image_not_supported_outlined,
              color: context.colors.onSurfaceVariant),
        ),
      ),
    );
  }
}
