import 'package:flutter/material.dart';

import '../../../data/api/models/site_profile.dart';
import '../../../data/api/profile_repository.dart';
import 'app_avatar.dart';

class HomeDrawer extends StatefulWidget {
  const HomeDrawer({super.key});

  @override
  State<HomeDrawer> createState() => _HomeDrawerState();
}

class _HomeDrawerState extends State<HomeDrawer> {
  late final Future<SiteProfile?> _profile = ProfileRepository().fetchProfile();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final current = ModalRoute.of(context)?.settings.name;
    return Drawer(
      width: MediaQuery.sizeOf(context).width < 420 ? 280 : 304,
      shape: const RoundedRectangleBorder(),
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 18),
              child: FutureBuilder<SiteProfile?>(
                future: _profile,
                builder: (context, snapshot) {
                  final profile = snapshot.data;
                  final name = profile?.fullName.trim().isNotEmpty == true
                      ? profile!.fullName.trim()
                      : 'Gafars Technologies';
                  return Row(
                    children: [
                      AppAvatar(
                        avatarUrl: profile?.avatarUrl,
                        fullName: name,
                        email: profile?.email,
                        size: 44,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.titleMedium,
                            ),
                            Text(
                              'Product engineering',
                              style: theme.textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
            Divider(height: 1, color: colors.outlineVariant),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 12,
                ),
                children: [
                  for (final (label, icon, path) in const [
                    ('Overview', Icons.space_dashboard_outlined, '/'),
                    ('Profile', Icons.person_outline, '/profile'),
                    ('Projects', Icons.work_outline, '/projects'),
                    ('About', Icons.info_outline, '/about'),
                    ('Contact', Icons.mail_outline, '/contact'),
                    ('CV / Resume', Icons.article_outlined, '/resume'),
                  ])
                    _item(context, label, icon, path, current),
                  const SizedBox(height: 12),
                  Divider(color: colors.outlineVariant),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
                    child: Text(
                      'MORE',
                      style: theme.textTheme.bodySmall?.copyWith(
                        letterSpacing: 1.1,
                      ),
                    ),
                  ),
                  _item(
                    context,
                    'Admin',
                    Icons.settings_outlined,
                    '/admin',
                    current,
                  ),
                  _item(context, 'Help', Icons.help_outline, '/help', current),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _item(
    BuildContext context,
    String label,
    IconData icon,
    String path,
    String? current,
  ) {
    final colors = Theme.of(context).colorScheme;
    final active = current == path;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: ListTile(
        dense: true,
        minTileHeight: 46,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        selected: active,
        selectedTileColor: colors.primary.withValues(alpha: 0.09),
        selectedColor: colors.primary,
        leading: Icon(icon, size: 21),
        title: Text(label),
        onTap: () {
          Navigator.pop(context);
          if (!active) Navigator.pushNamed(context, path);
        },
      ),
    );
  }
}
