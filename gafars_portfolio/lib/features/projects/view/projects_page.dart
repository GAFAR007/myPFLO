import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../data/api/models/project.dart';
import '../../../data/api/projects_repository.dart';
import '../../shell/app_scaffold.dart';
import '../../shell/public_page_frame.dart';
import 'project_showcase_page.dart';

class ProjectsPage extends StatefulWidget {
  const ProjectsPage({super.key, this.projects});

  /// Allows public states to be exercised without a live API in widget tests.
  final Future<List<PortfolioProject>>? projects;

  @override
  State<ProjectsPage> createState() => _ProjectsPageState();
}

class _ProjectsPageState extends State<ProjectsPage> {
  late final Future<List<PortfolioProject>> _projects =
      widget.projects ?? ProjectsRepository().fetchProjects();

  @override
  Widget build(BuildContext context) => AppScaffold(
    title: 'Projects • Gafars Technologies',
    showBrandWatermark: true,
    body: PublicPageFrame(
      badge: 'Gafars Technologies / Products',
      title: 'Products built for real work.',
      description:
          'From communication and business tools to learning systems, '
          'these are products we build, operate, and keep improving.',
      child: FutureBuilder<List<PortfolioProject>>(
        future: _projects,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return const SurfacePanel(
              child: Text('Could not load projects right now.'),
            );
          }
          final projects = snapshot.data ?? const <PortfolioProject>[];
          if (projects.isEmpty) {
            return const SurfacePanel(
              child: Text('No projects have been published yet.'),
            );
          }
          // Public API supplies sortOrder. Layout follows that order without
          // adding client-side records or reordering admin-managed data.
          return LayoutBuilder(
            builder: (context, constraints) {
              final wide = constraints.maxWidth >= 800;
              final featured = projects.take(2).toList();
              final remaining = projects.skip(2).toList();
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final project in featured) ...[
                    ProjectCard(
                      project: project,
                      featured: true,
                      onSelected: () => openProjectShowcase(context, project),
                    ),
                    const SizedBox(height: 14),
                  ],
                  if (remaining.isNotEmpty) ...[
                    const SizedBox(height: 22),
                    Text(
                      'More work',
                      style: Theme.of(context).textTheme.headlineMedium,
                    ),
                    const SizedBox(height: 16),
                    if (wide)
                      Wrap(
                        spacing: 14,
                        runSpacing: 14,
                        children: [
                          for (final project in remaining)
                            SizedBox(
                              width: (constraints.maxWidth - 14) / 2,
                              child: ProjectCard(project: project),
                            ),
                        ],
                      )
                    else
                      for (final project in remaining) ...[
                        ProjectCard(project: project),
                        const SizedBox(height: 12),
                      ],
                  ],
                ],
              );
            },
          );
        },
      ),
    ),
  );
}

class ProjectCard extends StatefulWidget {
  const ProjectCard({
    super.key,
    required this.project,
    this.featured = false,
    this.openLink,
    this.onSelected,
  });

  final PortfolioProject project;
  final bool featured;
  final Future<bool> Function(Uri)? openLink;
  final VoidCallback? onSelected;

  @override
  State<ProjectCard> createState() => _ProjectCardState();
}

class _ProjectCardState extends State<ProjectCard> {
  bool _hovered = false;
  bool _focused = false;

  PortfolioProject get project => widget.project;
  bool get featured => widget.featured;
  VoidCallback? get onSelected => widget.onSelected;
  Future<bool> Function(Uri)? get openLink => widget.openLink;

  Future<void> _openUrl(BuildContext context) async {
    final uri = Uri.tryParse(project.url?.trim() ?? '');
    if (uri == null ||
        !{'https', 'http'}.contains(uri.scheme) ||
        uri.host.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No project link available')),
      );
      return;
    }
    if (!await (openLink?.call(uri) ??
            launchUrl(uri, mode: LaunchMode.externalApplication)) &&
        context.mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Could not open link')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final uri = Uri.tryParse(project.url?.trim() ?? '');
    final hasLink =
        uri != null &&
        {'https', 'http'}.contains(uri.scheme) &&
        uri.host.isNotEmpty;
    final label = 'View project';
    final compact = MediaQuery.sizeOf(context).width < 760;
    final brand = _ProjectBrand.forProject(project);
    final selectable = featured && brand != null && onSelected != null;
    final keyboardFocus =
        _focused &&
        FocusManager.instance.highlightMode == FocusHighlightMode.traditional;
    final active = selectable && (_hovered || keyboardFocus);
    final dark = theme.brightness == Brightness.dark;
    // Selection is a hint only: typography stays on the original portfolio palette.
    final secondary = colors.onSurfaceVariant;
    final accent = colors.primary;
    return Semantics(
      button: selectable ? true : null,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onHover: selectable
              ? (value) => setState(() => _hovered = value)
              : null,
          onFocusChange: selectable
              ? (value) => setState(() => _focused = value)
              : null,
          onTap: selectable ? onSelected : null,
          hoverColor: Colors.transparent,
          focusColor: Colors.transparent,
          highlightColor: Colors.transparent,
          splashColor: Colors.transparent,
          borderRadius: BorderRadius.circular(featured ? 12 : 9),
          child: Stack(
            children: [
              AnimatedContainer(
                key: ValueKey('project-card-${project.id}'),
                duration: const Duration(milliseconds: 220),
                padding: EdgeInsets.all(featured ? (compact ? 18 : 28) : 18),
                decoration: BoxDecoration(
                  color: featured ? theme.cardColor : Colors.transparent,
                  border: Border.all(color: colors.outlineVariant),
                  borderRadius: BorderRadius.circular(featured ? 12 : 9),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (featured) ...[
                      Text(
                        project.title == 'GafExpress'
                            ? 'FLAGSHIP PRODUCT'
                            : 'FEATURED PRODUCT',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: accent,
                          letterSpacing: 1.1,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 10),
                    ],
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Expanded(
                          child: Text(
                            project.title,
                            style: featured
                                ? (compact
                                      ? theme.textTheme.headlineMedium
                                      : theme.textTheme.headlineLarge)
                                : theme.textTheme.titleLarge,
                          ),
                        ),
                        if (selectable) ...[
                          const SizedBox(width: 12),
                          _ProjectImage(brand: brand, project: project),
                        ],
                      ],
                    ),
                    if (project.subtitle?.isNotEmpty == true) ...[
                      const SizedBox(height: 5),
                      Text(
                        project.subtitle!,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: accent,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                    if (project.description?.isNotEmpty == true) ...[
                      const SizedBox(height: 12),
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 720),
                        child: Text(
                          project.description!,
                          style:
                              (featured
                                      ? theme.textTheme.bodyLarge
                                      : theme.textTheme.bodyMedium)
                                  ?.copyWith(color: secondary),
                        ),
                      ),
                    ],
                    if (project.tags.isNotEmpty) ...[
                      const SizedBox(height: 14),
                      Text(
                        project.tags.take(5).join('  ·  '),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: secondary,
                        ),
                      ),
                    ],
                    if (hasLink) ...[
                      const SizedBox(height: 16),
                      Tooltip(
                        message: selectable
                            ? 'View ${project.title} showcase'
                            : 'Open ${project.title}',
                        child: TextButton.icon(
                          key: ValueKey('project-open-${project.id}'),
                          onPressed: selectable
                              ? onSelected
                              : () => _openUrl(context),
                          iconAlignment: IconAlignment.end,
                          icon: const Icon(Icons.north_east_rounded, size: 18),
                          label: Text(label),
                          style: TextButton.styleFrom(
                            foregroundColor: accent,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 4,
                              vertical: 12,
                            ),
                          ),
                        ),
                      ),
                    ] else ...[
                      const SizedBox(height: 12),
                      Text(
                        'Private build',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: secondary,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (selectable)
                Positioned(
                  left: 13,
                  right: 13,
                  bottom: 1,
                  child: IgnorePointer(
                    child: AnimatedContainer(
                      key: ValueKey('project-accent-${project.id}'),
                      duration: const Duration(milliseconds: 180),
                      height: 2,
                      decoration: BoxDecoration(
                        color: active ? brand.line(dark) : Colors.transparent,
                        borderRadius: BorderRadius.circular(1),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProjectBrand {
  const _ProjectBrand(this.asset, this.lightColor, this.darkColor);
  final String asset;
  final Color lightColor;
  final Color darkColor;

  static _ProjectBrand? forProject(PortfolioProject project) {
    final name = project.title.trim().toLowerCase();
    if (name == 'gafexpress') {
      return const _ProjectBrand(
        'assets/projects/gafexpress.png',
        Color(0xFF007A3D),
        Color(0xFF50D990),
      );
    }
    if (name == 'focus mission') {
      return const _ProjectBrand(
        'assets/projects/focus_mission.png',
        Color(0xFF6B8CFF),
        Color(0xFF8BC4FF),
      );
    }
    return null;
  }

  Color line(bool dark) => dark ? darkColor : lightColor;
}

class _ProjectImage extends StatelessWidget {
  const _ProjectImage({required this.brand, required this.project});
  final _ProjectBrand brand;
  final PortfolioProject project;
  @override
  Widget build(BuildContext context) {
    return Container(
      width: 52,
      height: 52,
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(8),
      ),
      padding: const EdgeInsets.all(3),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(5),
        child: Image.asset(
          brand.asset,
          key: ValueKey('project-image-${project.id}'),
          fit: BoxFit.contain,
          semanticLabel: project.title == 'Focus Mission'
              ? 'Focus Mission product preview with example learner data'
              : 'GafExpress approved app icon',
        ),
      ),
    );
  }
}
