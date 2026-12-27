import 'package:flutter/material.dart';

import '../../theme/theme_toggle_button.dart';
import '../home/widgets/home_drawer.dart';
import '../home/widgets/menu_button.dart';

class AppScaffold extends StatelessWidget {
  const AppScaffold({
    super.key,
    required this.body,
    this.title,
    this.showBrandWatermark = false,
  });

  final Widget body;
  final String? title;
  final bool showBrandWatermark;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final width = MediaQuery.sizeOf(context).width;
    final desktop = width >= 960;
    final route = ModalRoute.of(context)?.settings.name;
    final scaffold = Scaffold(
      backgroundColor: showBrandWatermark ? Colors.transparent : null,
      drawer: const HomeDrawer(),
      appBar: AppBar(
        toolbarHeight: 64,
        leadingWidth: 56,
        leading: const Padding(
          padding: EdgeInsets.only(left: 8),
          child: MenuButton(),
        ),
        titleSpacing: 8,
        backgroundColor: showBrandWatermark
            ? Colors.transparent
            : theme.scaffoldBackgroundColor,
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
    if (!showBrandWatermark) return scaffold;
    return ColoredBox(
      color: theme.scaffoldBackgroundColor,
      child: Stack(
        fit: StackFit.expand,
        children: [
          IgnorePointer(
            child: ExcludeSemantics(
              child: Align(
                alignment: Alignment.topCenter,
                child: FractionallySizedBox(
                  widthFactor: 0.95,
                  heightFactor: 0.98,
                  child: FittedBox(
                    alignment: Alignment.topCenter,
                    fit: BoxFit.contain,
                    child: Opacity(
                      key: const ValueKey('portfolio-watermark-opacity'),
                      opacity: theme.brightness == Brightness.dark
                          ? 0.035
                          : 0.055,
                      child: ColorFiltered(
                        // Render the mark, not the opaque cream square around it.
                        // The source remains unchanged. Luminance becomes opacity;
                        // the ink follows the existing theme's foreground colour.
                        colorFilter: ColorFilter.matrix([
                          0,
                          0,
                          0,
                          0,
                          colors.onSurface.r * 255,
                          0,
                          0,
                          0,
                          0,
                          colors.onSurface.g * 255,
                          0,
                          0,
                          0,
                          0,
                          colors.onSurface.b * 255,
                          -0.266,
                          -0.894,
                          -0.09,
                          0,
                          275,
                        ]),
                        child: Image.asset(
                          'assets/projects/gaf_tech_watermark.png',
                          key: const ValueKey('portfolio-brand-watermark'),
                          width: 512,
                          height: 512,
                          fit: BoxFit.fill,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          scaffold,
        ],
      ),
    );
  }
}
