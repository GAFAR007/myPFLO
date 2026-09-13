import 'package:flutter/material.dart';

import '../../theme/theme_toggle_button.dart';
import '../home/widgets/home_drawer.dart';
import '../home/widgets/menu_button.dart';

class AppScaffold extends StatelessWidget {
  const AppScaffold({super.key, required this.body, this.title});

  final Widget body;
  final String? title;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final width = MediaQuery.sizeOf(context).width;
    final desktop = width >= 960;
    final route = ModalRoute.of(context)?.settings.name;
    return Scaffold(
      drawer: const HomeDrawer(),
      appBar: AppBar(
        toolbarHeight: 64,
        leadingWidth: 56,
        leading: const Padding(
          padding: EdgeInsets.only(left: 8),
          child: MenuButton(),
        ),
        titleSpacing: 8,
        backgroundColor: theme.scaffoldBackgroundColor,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        shape: Border(bottom: BorderSide(color: colors.outlineVariant)),
        title: Text(
          'Gafars Technologies',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        actions: [
          if (desktop) ...[
            for (final (label, path) in const [
              ('Overview', '/'),
              ('Projects', '/projects'),
              ('About', '/about'),
              ('Contact', '/contact'),
            ])
              TextButton(
                onPressed: route == path
                    ? null
                    : () => Navigator.pushNamed(context, path),
                style: TextButton.styleFrom(
                  foregroundColor: route == path
                      ? colors.primary
                      : colors.onSurface,
                  disabledForegroundColor: colors.primary,
                ),
                child: Text(label),
              ),
            const SizedBox(width: 12),
          ],
          const ThemeToggleButton(),
          SizedBox(width: width < 390 ? 8 : 16),
        ],
      ),
      body: body,
    );
  }
}
