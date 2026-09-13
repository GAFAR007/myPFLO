import 'package:flutter/material.dart';

/// Shared public-page rhythm; the introduction sits on the page, not in a card.
class PublicPageFrame extends StatelessWidget {
  const PublicPageFrame({
    super.key,
    required this.title,
    required this.description,
    required this.child,
    this.badge,
    this.maxWidth = 1120,
  });

  final String title;
  final String description;
  final String? badge;
  final double maxWidth;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final compact = MediaQuery.sizeOf(context).width < 760;
    return Center(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          compact ? 18 : 32,
          compact ? 28 : 48,
          compact ? 18 : 32,
          compact ? 48 : 72,
        ),
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxWidth),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (badge != null) ...[
                Text(
                  badge!.toUpperCase(),
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: colors.primary,
                    letterSpacing: 1.3,
                  ),
                ),
                const SizedBox(height: 12),
              ],
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 820),
                child: Text(
                  title,
                  style: compact
                      ? theme.textTheme.headlineLarge
                      : theme.textTheme.displaySmall,
                ),
              ),
              const SizedBox(height: 12),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 700),
                child: Text(
                  description,
                  style: theme.textTheme.bodyLarge?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ),
              const SizedBox(height: 28),
              Divider(color: colors.outlineVariant),
              const SizedBox(height: 28),
              child,
            ],
          ),
        ),
      ),
    );
  }
}

class SurfacePanel extends StatelessWidget {
  const SurfacePanel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
  });

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: child,
    );
  }
}
