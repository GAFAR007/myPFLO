import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gafars_portfolio/data/api/models/project.dart';
import 'package:gafars_portfolio/data/api/models/site_profile.dart';
import 'package:gafars_portfolio/features/home/view/home_page.dart';
import 'package:gafars_portfolio/features/projects/view/projects_page.dart';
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
        expect(find.text('Open GafExpress'), findsOneWidget);
        expect(find.text('Open Focus Mission'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  }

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
    await tester.tap(find.text('Open GafExpress'));
    await tester.tap(find.text('Open Focus Mission'));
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
        expect(find.text('Open GafExpress'), findsOneWidget);
        expect(find.text('Open Focus Mission'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  }
}
