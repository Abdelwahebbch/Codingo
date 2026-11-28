import 'package:flutter/material.dart';
import 'package:pfe_test/features/learning_path/domain/entities/learning_resource.dart';
import 'package:pfe_test/features/learning_path/presentation/utils/learning_resource_colors.dart';
import 'package:url_launcher/url_launcher.dart';
<<<<<<< HEAD
import 'package:pfe_test/core/presentation/animations/fade_slide_in.dart';
import 'package:pfe_test/core/presentation/widgets/app_widgets.dart';
import 'package:pfe_test/core/theme/app_theme.dart';
import 'package:pfe_test/features/learning_path/presentation/widgets/resource_browser.dart';
=======
import 'package:pfe_test/core/theme/app_theme.dart';
>>>>>>> e07e4b2ad482001b8beef722c8ab79cf8fa74042

class ResourceDetailScreen extends StatefulWidget {
  final LearningResource resource;

  const ResourceDetailScreen({
    super.key,
    required this.resource,
  });

  @override
  State<ResourceDetailScreen> createState() => _ResourceDetailScreenState();
}

class _ResourceDetailScreenState extends State<ResourceDetailScreen> {
  late bool _isBookmarked;
  late int _completionPercentage;

  @override
  void initState() {
    super.initState();
    _isBookmarked = widget.resource.isBookmarked;
    _completionPercentage = widget.resource.completionPercentage ?? 0;
  }

  Future<void> _launchUrl(String url) async {
    if (!await launchUrl(Uri.parse(url))) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not launch URL')),
        );
      }
    }
  }

<<<<<<< HEAD
  void _toggleBookmark() {
    setState(() => _isBookmarked = !_isBookmarked);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
          content: Text(_isBookmarked
              ? 'Added to bookmarks'
              : 'Removed from bookmarks')));
  }

  @override
  Widget build(BuildContext context) {
    final resource = widget.resource;
    final textTheme = context.theme.textTheme;
    final hasThumb = resource.thumbnailUrl != null;
    final showProgress = resource.isCompleted || _completionPercentage > 0;

    final info = <(IconData, String, String)>[
      (Icons.person_outline_rounded, 'Author', resource.author),
      (Icons.link_rounded, 'Source', resource.source),
      (Icons.translate_rounded, 'Language', resource.language.toUpperCase()),
      if (resource.duration != null)
        (Icons.schedule_rounded, 'Duration', resource.durationLabel),
      if (resource.pageCount != null)
        (Icons.description_outlined, 'Pages', '${resource.pageCount}'),
      (
        Icons.calendar_today_rounded,
        'Published',
        _formatDate(resource.publishedDate)
      ),
    ];

    return Scaffold(
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
          child: Row(
            children: [
              IconButton.outlined(
                tooltip: 'Share',
                onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Resource shared!'))),
                icon: const Icon(Icons.share_rounded),
                style: IconButton.styleFrom(minimumSize: const Size(52, 52)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: GradientButton(
                  label: 'OPEN RESOURCE',
                  icon: Icons.open_in_new_rounded,
                  onPressed: () => _launchUrl(resource.url),
                ),
              ),
            ],
          ),
        ),
      ),
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          SliverAppBar(
            pinned: true,
            stretch: true,
            expandedHeight: hasThumb ? 230 : null,
            foregroundColor: hasThumb ? Colors.white : null,
            backgroundColor:
                hasThumb ? AppTheme.primaryColor : Colors.transparent,
            actions: [
              IconButton(
                tooltip: 'Bookmark',
                onPressed: _toggleBookmark,
                icon: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 250),
                  transitionBuilder: (c, a) => ScaleTransition(
                      scale:
                          CurvedAnimation(parent: a, curve: Curves.elasticOut),
                      child: c),
                  child: Icon(
                    _isBookmarked
                        ? Icons.bookmark_rounded
                        : Icons.bookmark_border_rounded,
                    key: ValueKey(_isBookmarked),
                  ),
                ),
              ),
            ],
            flexibleSpace: hasThumb
                ? FlexibleSpaceBar(
                    stretchModes: const [StretchMode.zoomBackground],
                    background: Stack(
                      fit: StackFit.expand,
                      children: [
                        Hero(
                          tag: 'resource-${resource.id}',
                          child: ResourceThumbnail(
                              url: resource.thumbnailUrl!, height: 230),
                        ),
                        const DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [Colors.black54, Colors.transparent],
                              stops: [0, 0.5],
                            ),
                          ),
                        ),
                      ],
                    ),
                  )
                : null,
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
            sliver: SliverList.list(children: [
              FadeSlideIn(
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
                          const Pill(
                              label: '👑 Premium', color: Color(0xFFF59E0B)),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(resource.title, style: textTheme.headlineSmall),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        for (var i = 1; i <= 5; i++)
                          Icon(
                            resource.rating >= i
                                ? Icons.star_rounded
                                : resource.rating >= i - 0.5
                                    ? Icons.star_half_rounded
                                    : Icons.star_outline_rounded,
                            size: 20,
                            color: const Color(0xFFF59E0B),
                          ),
                        const SizedBox(width: 8),
                        Text('${resource.rating}',
                            style:
                                const TextStyle(fontWeight: FontWeight.w800)),
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text('(${resource.reviewCount} reviews)',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: textTheme.bodySmall),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),
              FadeSlideIn(
                delay: const Duration(milliseconds: 80),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('About this resource', style: textTheme.titleLarge),
                    const SizedBox(height: 8),
                    Text(resource.description,
                        style: textTheme.bodyLarge?.copyWith(
                            height: 1.5,
                            color: context.colors.onSurfaceVariant)),
                    if (resource.tags.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final tag in resource.tags)
                            Pill(label: '#$tag', color: AppTheme.accentColor),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 22),
              FadeSlideIn(
                delay: const Duration(milliseconds: 140),
                child: AppCard(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Column(
                    children: [
                      for (var i = 0; i < info.length; i++) ...[
                        if (i > 0) const Divider(indent: 62, endIndent: 16),
                        ListTile(
                          dense: true,
                          leading: IconBadge(
                              icon: info[i].$1,
                              color: AppTheme.primaryColor,
                              size: 34),
                          title: Text(info[i].$2, style: textTheme.bodySmall),
                          subtitle: Text(info[i].$3,
                              style: textTheme.titleSmall
                                  ?.copyWith(fontWeight: FontWeight.w700)),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              if (showProgress) ...[
                const SizedBox(height: 22),
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Expanded(
                              child: Text('Your progress',
                                  style: textTheme.titleMedium)),
                          Text('$_completionPercentage%',
                              style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  color: _completionPercentage == 100
                                      ? AppTheme.successColor
                                      : AppTheme.primaryColor)),
                        ],
                      ),
                      const SizedBox(height: 10),
                      TweenAnimationBuilder<double>(
                        tween: Tween(end: _completionPercentage / 100),
                        duration: const Duration(milliseconds: 700),
                        curve: Curves.easeOutCubic,
                        builder: (context, v, _) => ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: LinearProgressIndicator(
                            value: v,
                            minHeight: 10,
                            color: _completionPercentage == 100
                                ? AppTheme.successColor
                                : AppTheme.primaryColor,
                          ),
                        ),
                      ),
                      AnimatedSize(
                        duration: const Duration(milliseconds: 300),
                        child: _completionPercentage < 100
                            ? Padding(
                                padding: const EdgeInsets.only(top: 14),
                                child: OutlinedButton.icon(
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: AppTheme.successColor,
                                    side: BorderSide(
                                        color: AppTheme.successColor
                                            .withValues(alpha: 0.6)),
                                  ),
                                  onPressed: () {
                                    setState(() => _completionPercentage = 100);
                                    ScaffoldMessenger.of(context).showSnackBar(
                                        const SnackBar(
                                            content: Text(
                                                'Resource marked as completed!')));
                                  },
                                  icon: const Icon(Icons.check_rounded),
                                  label: const Text('Mark as completed'),
                                ),
                              )
                            : const SizedBox(width: double.infinity),
                      ),
                    ],
                  ),
                ),
              ],
            ]),
=======
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Resource Details'),
        backgroundColor: AppTheme.primaryColor,
        elevation: 0,
        actions: [
          IconButton(
            icon: Icon(
              _isBookmarked ? Icons.bookmark : Icons.bookmark_border,
              color: Colors.white,
            ),
            onPressed: () {
              setState(() {
                _isBookmarked = !_isBookmarked;
              });
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    _isBookmarked ? 'Added to bookmarks' : 'Removed from bookmarks',
                  ),
                ),
              );
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Thumbnail
            if (widget.resource.thumbnailUrl != null)
              Container(
                width: double.infinity,
                height: 200,
                color: Colors.grey.withValues(alpha: 0.2),
                child: Image.network(
                  widget.resource.thumbnailUrl!,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) {
                    return const Center(
                      child: Icon(
                        Icons.image_not_supported,
                        size: 64,
                        color: Colors.grey,
                      ),
                    );
                  },
                ),
              ),

            // Header Section
            Container(
              color: AppTheme.primaryColor.withValues(alpha: 0.1),
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Type Badge
                  Container(
                    decoration: BoxDecoration(
                      color: AppTheme.primaryColor,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    child: Text(
                      widget.resource.typeLabel,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                  ),

                  const SizedBox(height: 12),

                  // Title
                  Text(
                    widget.resource.title,
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),

                  const SizedBox(height: 12),

                  // Meta Row
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      // Rating
                      Row(
                        children: [
                          const Icon(Icons.star, color: Colors.amber, size: 18),
                          const SizedBox(width: 4),
                          Text(
                            '${widget.resource.rating}',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '(${widget.resource.reviewCount} reviews)',
                            style: TextStyle(
                              color: Colors.grey[600],
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),

                      // Difficulty
                      Container(
                        decoration: BoxDecoration(
                          color: widget.resource.difficultyColor.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        child: Text(
                          widget.resource.difficultyLabel,
                          style: TextStyle(
                            color: widget.resource.difficultyColor,
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // Description
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'About This Resource',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    widget.resource.description,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ],
              ),
            ),

            // Resource Information
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Resource Information',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                  const SizedBox(height: 12),
                  _buildInfoTile('Author', widget.resource.author, Icons.person),
                  _buildInfoTile('Source', widget.resource.source, Icons.link),
                  _buildInfoTile(
                    'Language',
                    widget.resource.language.toUpperCase(),
                    Icons.language,
                  ),
                  if (widget.resource.duration != null)
                    _buildInfoTile(
                      'Duration',
                      widget.resource.durationLabel,
                      Icons.schedule,
                    ),
                  if (widget.resource.pageCount != null)
                    _buildInfoTile(
                      'Pages',
                      '${widget.resource.pageCount}',
                      Icons.description,
                    ),
                  _buildInfoTile(
                    'Published',
                    _formatDate(widget.resource.publishedDate),
                    Icons.calendar_today,
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // Progress Section (if started)
            if (widget.resource.isCompleted || _completionPercentage > 0)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Your Progress',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Completion'),
                        Text(
                          '$_completionPercentage%',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: LinearProgressIndicator(
                        value: _completionPercentage / 100,
                        minHeight: 12,
                        backgroundColor: Colors.grey.withValues(alpha: 0.2),
                        valueColor: AlwaysStoppedAnimation<Color>(
                          _completionPercentage == 100
                              ? Colors.green
                              : AppTheme.primaryColor,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    if (_completionPercentage < 100)
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: () {
                            setState(() {
                              _completionPercentage = 100;
                            });
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Resource marked as completed!'),
                              ),
                            );
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.green,
                          ),
                          child: const Text('Mark as Completed'),
                        ),
                      ),
                  ],
                ),
              ),


            const SizedBox(height: 24),

            // Action Buttons
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                children: [
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton.icon(
                      onPressed: () {
                        _launchUrl(widget.resource.url);
                      },
                      icon: const Icon(Icons.open_in_new),
                      label: const Text('Open Resource'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.primaryColor,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: OutlinedButton.icon(
                      onPressed: () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Resource shared!'),
                          ),
                        );
                      },
                      icon: const Icon(Icons.share),
                      label: const Text('Share Resource'),
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(
                          color: AppTheme.primaryColor,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoTile(String label, String value, IconData icon) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Icon(icon, color: AppTheme.primaryColor, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    color: Colors.grey[600],
                    fontSize: 12,
                  ),
                ),
                Text(
                  value,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
>>>>>>> e07e4b2ad482001b8beef722c8ab79cf8fa74042
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }
}
