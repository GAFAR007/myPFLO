import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../data/api/models/project.dart';
import '../../../data/api/projects_repository.dart';
import '../../shell/app_scaffold.dart';
import '../../shell/public_page_frame.dart';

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
                    ProjectCard(project: project, featured: true),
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

class ProjectCard extends StatelessWidget {
  const ProjectCard({
    super.key,
    required this.project,
    this.featured = false,
    this.openLink,
  });

  final PortfolioProject project;
  final bool featured;
  final Future<bool> Function(Uri)? openLink;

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
    final label =
        project.title == 'GafExpress' || project.title == 'Focus Mission'
        ? 'Open ${project.title}'
        : 'View project';
    final compact = MediaQuery.sizeOf(context).width < 760;
    return Container(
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
                color: colors.primary,
                letterSpacing: 1.1,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 10),
          ],
          Text(
            project.title,
            style: featured
                ? (compact
                      ? theme.textTheme.headlineMedium
                      : theme.textTheme.headlineLarge)
                : theme.textTheme.titleLarge,
          ),
          if (project.subtitle?.isNotEmpty == true) ...[
            const SizedBox(height: 5),
            Text(
              project.subtitle!,
              style: theme.textTheme.bodySmall?.copyWith(
                color: colors.primary,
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
                        ?.copyWith(color: colors.onSurfaceVariant),
              ),
            ),
          ],
          if (project.tags.isNotEmpty) ...[
            const SizedBox(height: 14),
            Text(
              project.tags.take(5).join('  ·  '),
              style: theme.textTheme.bodySmall?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
          ],
          if (hasLink) ...[
            const SizedBox(height: 16),
            TextButton.icon(
              onPressed: () => _openUrl(context),
              iconAlignment: IconAlignment.end,
              icon: const Icon(Icons.north_east_rounded, size: 18),
              label: Text(label),
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(
                  horizontal: 4,
                  vertical: 12,
                ),
              ),
            ),
          ] else ...[
            const SizedBox(height: 12),
            Text('Private build', style: theme.textTheme.bodySmall),
          ],
        ],
      ),
    );
  }
}
