import 'package:flutter/material.dart';

import '../../../data/api/models/project.dart';
import '../../../data/api/models/site_profile.dart';
import '../../../data/api/profile_repository.dart';
import '../../../data/api/projects_repository.dart';
import '../../projects/view/projects_page.dart';
import '../../projects/view/project_showcase_page.dart';
import '../../shell/app_scaffold.dart';
import '../widgets/app_avatar.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key, this.profile, this.projects});

  final Future<SiteProfile?>? profile;
  final Future<List<PortfolioProject>>? projects;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  late final Future<SiteProfile?> _profile =
      widget.profile ?? ProfileRepository().fetchProfile();
  late final Future<List<PortfolioProject>> _projects =
      widget.projects ?? ProjectsRepository().fetchProjects();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return AppScaffold(
      showBrandWatermark: true,
      body: Center(
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            MediaQuery.sizeOf(context).width < 760 ? 18 : 32,
            MediaQuery.sizeOf(context).width < 760 ? 30 : 58,
            MediaQuery.sizeOf(context).width < 760 ? 18 : 32,
            72,
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1120),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                FutureBuilder<SiteProfile?>(
                  future: _profile,
                  builder: (context, snapshot) {
                    final profile = snapshot.data;
                    final name = profile?.fullName.trim().isNotEmpty == true
                        ? profile!.fullName.trim()
                        : 'Gafar Temitayo Razak';
                    return LayoutBuilder(
                      builder: (context, constraints) {
                        final wide = constraints.maxWidth >= 850;
                        final copy = Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'GAFARS TECHNOLOGIES / PRODUCT ENGINEERING',
                              style: theme.textTheme.labelLarge?.copyWith(
                                color: colors.primary,
                                letterSpacing: 1.1,
                              ),
                            ),
                            const SizedBox(height: 16),
                            Text(
                              'Building useful products with care and conviction.',
                              style: wide
                                  ? theme.textTheme.displayMedium
                                  : theme.textTheme.headlineLarge,
                            ),
                            const SizedBox(height: 18),
                            Text(
                              '$name builds and leads Gafars Technologies. We create '
                              'digital products that bring communication, business, and '
                              'learning workflows together.',
                              style: theme.textTheme.bodyLarge?.copyWith(
                                color: colors.onSurfaceVariant,
                              ),
                            ),
                            FutureBuilder<List<PortfolioProject>>(
                              future: _projects,
                              builder: (context, snapshot) {
                                final featured =
                                    snapshot.data?.take(2).toList() ?? [];
                                if (featured.isEmpty)
                                  return const SizedBox.shrink();
                                return Padding(
                                  padding: const EdgeInsets.only(top: 14),
                                  child: Text(
                                    'Featured products: ${featured.map((project) => project.title).join('  ·  ')}',
                                    style: theme.textTheme.bodyMedium?.copyWith(
                                      color: colors.primary,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                );
                              },
                            ),
                            if (profile?.title.trim().isNotEmpty == true) ...[
                              const SizedBox(height: 10),
                              Text(
                                profile!.title,
                                style: theme.textTheme.bodyMedium,
                              ),
                            ],
                            const SizedBox(height: 22),
                            Wrap(
                              spacing: 10,
                              runSpacing: 8,
                              children: [
                                FilledButton.icon(
                                  onPressed: () =>
                                      Navigator.pushNamed(context, '/projects'),
                                  icon: const Icon(
                                    Icons.work_outline,
                                    size: 18,
                                  ),
                                  label: const Text('Explore products'),
                                ),
                                OutlinedButton(
                                  onPressed: () =>
                                      Navigator.pushNamed(context, '/contact'),
                                  child: const Text('Get in touch'),
                                ),
                              ],
                            ),
                          ],
                        );
                        if (!wide) return copy;
                        return Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Expanded(flex: 7, child: copy),
                            const SizedBox(width: 60),
                            Expanded(
                              flex: 3,
                              child: Column(
                                children: [
                                  Align(
                                    alignment: Alignment.centerRight,
                                    child: AppAvatar(
                                      avatarUrl: profile?.avatarUrl,
                                      fullName: name,
                                      email: profile?.email,
                                      size: 160,
                                    ),
                                  ),
                                  const SizedBox(height: 18),
                                  Divider(color: colors.outlineVariant),
                                  Align(
                                    alignment: Alignment.centerLeft,
                                    child: Text(
                                      'Founder · Engineer · Product builder',
                                      style: theme.textTheme.bodySmall,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        );
                      },
                    );
                  },
                ),
                const SizedBox(height: 52),
                Divider(color: colors.outlineVariant),
                const SizedBox(height: 28),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Products in focus',
                        style: theme.textTheme.headlineMedium,
                      ),
                    ),
                    TextButton(
                      onPressed: () =>
                          Navigator.pushNamed(context, '/projects'),
                      child: const Text('All projects'),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  'Explore the products currently published by Gafars Technologies.',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 20),
                FutureBuilder<List<PortfolioProject>>(
                  future: _projects,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState != ConnectionState.done) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    if (snapshot.hasError) {
                      return const Text(
                        'Products are temporarily unavailable.',
                      );
                    }
                    final projects =
                        snapshot.data ?? const <PortfolioProject>[];
                    if (projects.isEmpty) {
                      return const Text('No products have been published yet.');
                    }
                    return LayoutBuilder(
                      builder: (context, constraints) {
                        final wide = constraints.maxWidth >= 800;
                        final leading = projects.take(2).toList();
                        if (!wide) {
                          return Column(
                            children: [
                              for (final project in leading) ...[
                                ProjectCard(
                                  project: project,
                                  featured: true,
                                  onSelected: () =>
                                      openProjectShowcase(context, project),
                                ),
                                const SizedBox(height: 12),
                              ],
                            ],
                          );
                        }
                        return Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            for (var i = 0; i < leading.length; i++) ...[
                              if (i > 0) const SizedBox(width: 14),
                              Expanded(
                                child: ProjectCard(
                                  project: leading[i],
                                  featured: true,
                                  onSelected: () =>
                                      openProjectShowcase(context, leading[i]),
                                ),
                              ),
                            ],
                          ],
                        );
                      },
                    );
                  },
                ),
                const SizedBox(height: 38),
                Divider(color: colors.outlineVariant),
                const SizedBox(height: 24),
                Text(
                  'Engineering from idea to operation',
                  style: theme.textTheme.headlineMedium,
                ),
                const SizedBox(height: 12),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 780),
                  child: Text(
                    'Flutter interfaces, Node.js APIs, MongoDB-backed '
                    'services, thoughtful integrations, and the product decisions '
                    'needed to make them dependable. I welcome hiring and '
                    'collaboration conversations alongside building our products.',
                    style: theme.textTheme.bodyLarge?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                TextButton.icon(
                  onPressed: () => Navigator.pushNamed(context, '/profile'),
                  iconAlignment: IconAlignment.end,
                  icon: const Icon(Icons.arrow_forward, size: 18),
                  label: const Text('About the founder'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
