import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gafars_portfolio/data/api/models/project.dart';
import 'package:gafars_portfolio/data/api/models/site_profile.dart';
import 'package:gafars_portfolio/features/home/view/home_page.dart';
import 'package:gafars_portfolio/features/projects/view/projects_page.dart';
import 'package:gafars_portfolio/features/projects/view/project_showcase_page.dart';
import 'package:gafars_portfolio/theme/app_theme.dart';

const projects = [
  PortfolioProject(
    id: 'express',
    title: 'GafExpress',
    sortOrder: -4,
    subtitle: 'Communication • Social • Business Platform',
    description: 'Communication and business tools.',
    url: 'https://gafarsexpress.gafarstechnologies.com/',
    tags: ['Flutter', 'Node.js'],
  ),
  PortfolioProject(
    id: 'focus',
    title: 'Focus Mission',
    sortOrder: -3,
    description: 'Learning platform.',
    url: 'https://flexiblelearning.gafarstechnologies.com/',
  ),
  PortfolioProject(id: 'farm', title: 'Farm Research Platform', sortOrder: -2),
];

void main() {
  Future<void> render(
    WidgetTester tester,
    double width,
    Brightness brightness,
    Future<List<PortfolioProject>> data,
  ) async {
    tester.view.physicalSize = Size(width, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        darkTheme: AppTheme.dark(),
        themeMode: brightness == Brightness.dark
            ? ThemeMode.dark
            : ThemeMode.light,
        home: ProjectsPage(key: ValueKey(data), projects: data),
        routes: {
          '/profile': (_) => const Scaffold(body: Text('Profile destination')),
          ProjectShowcasePage.expressRoute: (_) =>
              const ProjectShowcasePage(projectName: 'GafExpress'),
          ProjectShowcasePage.focusRoute: (_) =>
              const ProjectShowcasePage(projectName: 'Focus Mission'),
        },
      ),
    );
  }

  for (final width in [360.0, 390.0, 430.0, 768.0, 1200.0]) {
    for (final brightness in [Brightness.light, Brightness.dark]) {
      testWidgets('projects at $width in $brightness', (tester) async {
        await render(tester, width, brightness, Future.value(projects));
        await tester.pumpAndSettle();
        expect(find.text('GafExpress'), findsOneWidget);
        expect(find.text('Focus Mission'), findsOneWidget);
        expect(
          find.byKey(const ValueKey('project-open-express')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey('project-open-focus')),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
      });
    }
  }

  for (final brightness in [Brightness.light, Brightness.dark]) {
    testWidgets(
      'card opens its own showcase with no inline expansion in $brightness',
      (tester) async {
        await render(tester, 390, brightness, Future.value(projects));
        await tester.pumpAndSettle();
        final express = find.byKey(const ValueKey('project-card-express'));
        final focus = find.byKey(const ValueKey('project-card-focus'));
        final expressSize = tester.getSize(express);
        final focusSize = tester.getSize(focus);
        expect(find.byTooltip('View GafExpress showcase'), findsOneWidget);
        expect(find.byTooltip('View Focus Mission showcase'), findsOneWidget);
        await tester.ensureVisible(find.text('GafExpress'));
        await tester.tap(find.text('GafExpress'));
        await tester.pumpAndSettle();
        expect(
          find.text('A closer look at the customer journey'),
          findsOneWidget,
        );
        expect(find.text('Click here'), findsOneWidget);
        expect(
          find.byKey(const ValueKey('project-card-express')),
          findsNothing,
        );
        await tester.ensureVisible(find.text('Back to projects'));
        await tester.tap(find.text('Back to projects'));
        await tester.pumpAndSettle();
        expect(tester.getSize(express), expressSize);
        expect(tester.getSize(focus), focusSize);
        await tester.ensureVisible(
          find.byKey(const ValueKey('project-open-focus')),
        );
        await tester.tap(find.byKey(const ValueKey('project-open-focus')));
        await tester.pumpAndSettle();
        expect(find.text('Guided questions across devices'), findsOneWidget);
        expect(find.text('Phone practice'), findsOneWidget);
        await tester.ensureVisible(
          find.byKey(const ValueKey('project-showcase-carousel')),
        );
        await tester.drag(
          find.byKey(const ValueKey('project-showcase-carousel')),
          const Offset(-330, 0),
        );
        await tester.pumpAndSettle();
        expect(find.text('Tablet practice'), findsOneWidget);
        expect(find.text('2 / 3'), findsOneWidget);
        expect(find.text('Click here'), findsOneWidget);
        await tester.ensureVisible(find.text('Back to projects'));
        await tester.tap(find.text('Back to projects'));
        await tester.pumpAndSettle();
        expect(tester.getSize(express), expressSize);
        expect(tester.getSize(focus), focusSize);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('desktop hover only shows 2px accent in $brightness', (
      tester,
    ) async {
      await render(tester, 1200, brightness, Future.value(projects));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('portfolio-brand-watermark')),
        findsOneWidget,
      );
      final watermark = find.byKey(const ValueKey('portfolio-brand-watermark'));
      expect(tester.getTopLeft(watermark).dy, 0);
      expect(tester.getSize(watermark).height, greaterThan(500));
      final opacity = tester.widget<Opacity>(
        find.byKey(const ValueKey('portfolio-watermark-opacity')),
      );
      expect(opacity.opacity, brightness == Brightness.dark ? 0.035 : 0.055);
      expect(
        find.ancestor(of: watermark, matching: find.byType(ColorFiltered)),
        findsOneWidget,
      );
      final card = find.byKey(const ValueKey('project-card-express'));
      final line = find.byKey(const ValueKey('project-accent-express'));
      final theme = Theme.of(tester.element(card));
      final size = tester.getSize(card);
      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await mouse.addPointer(location: const Offset(2, 2));
      await mouse.moveTo(tester.getCenter(card));
      await tester.pumpAndSettle();
      expect(
        (tester.widget<AnimatedContainer>(line).decoration as BoxDecoration)
            .color,
        brightness == Brightness.dark
            ? const Color(0xFF50D990)
            : const Color(0xFF007A3D),
      );
      expect(tester.getSize(line).height, 2);
      expect(
        (tester.widget<AnimatedContainer>(card).decoration as BoxDecoration)
            .color,
        theme.cardColor,
      );
      expect(tester.getSize(card), size);
      await mouse.moveTo(const Offset(2, 2));
      await tester.pumpAndSettle();
      expect(
        (tester.widget<AnimatedContainer>(line).decoration as BoxDecoration)
            .color,
        Colors.transparent,
      );
      expect(tester.getSize(card), size);
      await mouse.removePointer();
    });
  }

  testWidgets('showcase Click here opens only the actual project URL', (
    tester,
  ) async {
    final opened = <Uri>[];
    for (final item in projects.take(2)) {
      await tester.pumpWidget(
        MaterialApp(
          home: ProjectShowcasePage(
            key: ValueKey(item.id),
            projectName: item.title,
            project: item,
            openLink: (uri) async {
              opened.add(uri);
              return true;
            },
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(
        find.byKey(const ValueKey('showcase-open-product')),
      );
      await tester.tap(find.byKey(const ValueKey('showcase-open-product')));
      await tester.pumpAndSettle();
    }
    expect(opened.map((uri) => uri.toString()), [
      'https://gafarsexpress.gafarstechnologies.com/',
      'https://flexiblelearning.gafarstechnologies.com/',
    ]);
  });

  testWidgets('loading, empty and error states', (tester) async {
    final pending = Completer<List<PortfolioProject>>();
    await render(tester, 390, Brightness.light, pending.future);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    pending.complete([]);
    await tester.pumpAndSettle();
    expect(find.text('No projects have been published yet.'), findsOneWidget);
    final failed = Completer<List<PortfolioProject>>();
    await render(tester, 390, Brightness.light, failed.future);
    failed.completeError(Exception('offline'));
    await tester.pumpAndSettle();
    expect(find.text('Could not load projects right now.'), findsOneWidget);
  });

  testWidgets('drawer retains public and admin routes', (tester) async {
    await render(tester, 390, Brightness.light, Future.value(projects));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Open navigation'));
    await tester.pumpAndSettle();
    for (final label in [
      'Overview',
      'Profile',
      'Projects',
      'About',
      'Contact',
      'CV / Resume',
      'Admin',
      'Help',
    ]) {
      expect(find.text(label), findsWidgets);
    }
    await tester.tap(find.text('Profile').last);
    await tester.pumpAndSettle();
    expect(find.text('Profile destination'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('featured links pass exact product URLs to external launcher', (
    tester,
  ) async {
    final opened = <Uri>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              for (final project in projects.take(2))
                ProjectCard(
                  project: project,
                  featured: true,
                  openLink: (uri) async {
                    opened.add(uri);
                    return true;
                  },
                ),
            ],
          ),
        ),
      ),
    );
    await tester.tap(find.byKey(const ValueKey('project-open-express')));
    await tester.tap(find.byKey(const ValueKey('project-open-focus')));
    expect(opened.map((uri) => uri.toString()), [
      'https://gafarsexpress.gafarstechnologies.com/',
      'https://flexiblelearning.gafarstechnologies.com/',
    ]);
  });

  for (final width in [360.0, 390.0, 430.0, 768.0, 1200.0]) {
    for (final brightness in [Brightness.light, Brightness.dark]) {
      testWidgets('home at $width in $brightness', (tester) async {
        tester.view.physicalSize = Size(width, 900);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light(),
            darkTheme: AppTheme.dark(),
            themeMode: brightness == Brightness.dark
                ? ThemeMode.dark
                : ThemeMode.light,
            home: HomePage(
              profile: Future.value(
                const SiteProfile(
                  id: 'person',
                  fullName: 'Gafar Temitayo Razak',
                  title: 'Product Engineer',
                  email: 'test@example.com',
                ),
              ),
              projects: Future.value(projects),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.textContaining('Gafar Temitayo Razak'), findsOneWidget);
        expect(find.text('Products in focus'), findsOneWidget);
        expect(
          find.byKey(const ValueKey('project-open-express')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey('project-open-focus')),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
      });
    }
  }
}
