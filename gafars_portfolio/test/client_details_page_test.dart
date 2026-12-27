import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gafars_portfolio/features/client_details/view/client_details_page.dart';
import 'package:gafars_portfolio/features/contact/view/contact_page.dart';

void main() {
  Future<void> open(
    WidgetTester tester, {
    required ClientDetailsSubmit submit,
    double width = 390,
    Brightness brightness = Brightness.light,
  }) async {
    tester.view.physicalSize = Size(width, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(brightness: brightness, useMaterial3: true),
        initialRoute: ClientDetailsPage.route,
        routes: {
          '/': (_) => const Scaffold(body: Text('Portfolio')),
          ClientDetailsPage.route: (_) =>
              ClientDetailsPage(submitContact: submit),
        },
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> enter(WidgetTester tester, String name, String value) async {
    final field = find.byKey(ValueKey('client-$name'));
    await tester.ensureVisible(field);
    await tester.pumpAndSettle();
    await tester.enterText(field, value);
  }

  Future<void> tap(WidgetTester tester, String text) async {
    final target = find.text(text);
    await tester.ensureVisible(target);
    await tester.pumpAndSettle();
    await tester.tap(target);
    await tester.pumpAndSettle();
  }

  Future<void> advance(WidgetTester tester) async {
    await tap(tester, 'Next');
  }

  Future<void> fillFirst(
    WidgetTester tester, {
    String firstName = 'Example',
    String lastName = 'Person',
    String phone = '',
  }) async {
    await enter(tester, 'firstName', firstName);
    await enter(tester, 'lastName', lastName);
    await advance(tester);
    await enter(tester, 'business', 'Example Business');
    await advance(tester);
    await advance(tester); // Optional registration and address.
    await enter(tester, 'email', 'example@example.test');
    await advance(tester);
    if (phone.isNotEmpty) await enter(tester, 'phone', phone);
    await advance(tester);
  }

  Future<void> advanceToReview(WidgetTester tester) async {
    for (var i = 0; i < 6; i++) {
      await advance(tester);
    }
  }

  for (final width in [360.0, 390.0, 430.0, 768.0, 1200.0]) {
    for (final mode in [Brightness.light, Brightness.dark]) {
      testWidgets('deep-linked form fits $width in $mode', (tester) async {
        await open(
          tester,
          width: width,
          brightness: mode,
          submit:
              ({
                required firstName,
                required lastName,
                required email,
                required message,
                subject,
              }) async {
                fail('Opening a public route must never submit');
              },
        );
        expect(find.text('Tell us about your business'), findsOneWidget);
        expect(find.text('Step 1 of 12'), findsOneWidget);
        await fillFirst(tester);
        expect(find.byKey(const ValueKey('client-cleaning')), findsOneWidget);
        expect(find.byKey(const ValueKey('client-logistics')), findsNothing);
        await advance(tester);
        expect(find.byKey(const ValueKey('client-logistics')), findsOneWidget);
        for (var i = 0; i < 5; i++) {
          await advance(tester);
        }
        expect(find.text('Review your answers'), findsOneWidget);
        expect(find.text('Example'), findsOneWidget);
        expect(find.text('Person'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  }

  for (final width in [390.0, 1200.0]) {
    testWidgets(
      'contact route switches independent wizard modes in place at $width',
      (tester) async {
        final calls = <Map<String, String?>>[];
        tester.view.physicalSize = Size(width, 844);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        await tester.pumpWidget(
          MaterialApp(
            initialRoute: '/contact',
            routes: {
              '/': (_) => const Scaffold(body: Text('Portfolio')),
              '/contact': (_) => ContactPage(
                profileFuture: Future.value(null),
                submitClientDetails:
                    ({
                      required firstName,
                      required lastName,
                      required email,
                      required message,
                      subject,
                    }) async {
                      calls.add({
                        'firstName': firstName,
                        'lastName': lastName,
                        'email': email,
                        'message': message,
                        'subject': subject,
                      });
                    },
              ),
            },
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Tell us about your business'), findsOneWidget);
        expect(find.byKey(const ValueKey('client-firstName')), findsOneWidget);
        expect(find.text('razak@gafarstechnologies.com'), findsOneWidget);
        await enter(tester, 'firstName', 'Project');
        await enter(tester, 'lastName', 'Person');
        await tap(tester, 'Send a message');
        expect(find.text('Step 1 of 5'), findsOneWidget);
        expect(find.text('Send a message'), findsOneWidget);
        expect(find.text('Project'), findsNothing);
        await enter(tester, 'firstName', 'Message');
        await enter(tester, 'lastName', 'Person');
        await advance(tester);
        await enter(tester, 'email', 'bad-email');
        await advance(tester);
        expect(find.text('Please enter a valid email address'), findsOneWidget);
        await enter(tester, 'email', 'message@example.test');
        await advance(tester);
        await enter(tester, 'subject', 'General enquiry');
        await tap(tester, 'Tell us about your business');
        expect(find.text('Step 1 of 12'), findsOneWidget);
        expect(find.text('Project'), findsOneWidget);
        expect(calls, isEmpty);
        await tap(tester, 'Send a message');
        expect(find.text('Step 3 of 5'), findsOneWidget);
        expect(find.text('General enquiry'), findsOneWidget);
        await advance(tester);
        await advance(tester);
        expect(find.text('Step 4 of 5'), findsOneWidget);
        await enter(tester, 'message', 'Please tell me about your services.');
        await advance(tester);
        expect(find.text('Review your message'), findsOneWidget);
        expect(calls, isEmpty);
        await tap(tester, 'Send message');
        expect(calls, hasLength(1));
        expect(calls.single, {
          'firstName': 'Message',
          'lastName': 'Person',
          'email': 'message@example.test',
          'message':
              'Subject: General enquiry\n\nPlease tell me about your services.',
          'subject': 'General enquiry',
        });
        expect(find.text('Submission accepted'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('requires identity and a valid email before proceeding', (
    tester,
  ) async {
    await open(
      tester,
      submit:
          ({
            required firstName,
            required lastName,
            required email,
            required message,
            subject,
          }) async {
            fail('Validation must not submit');
          },
    );
    await advance(tester);
    expect(find.text('Step 1 of 12'), findsOneWidget);
    await enter(tester, 'firstName', 'Example');
    await enter(tester, 'lastName', 'Person');
    await advance(tester);
    await enter(tester, 'business', 'Example Business');
    await advance(tester);
    await advance(tester);
    await enter(tester, 'email', 'invalid-email');
    await advance(tester);
    expect(find.text('Please enter a valid email address'), findsOneWidget);
    expect(find.text('Step 4 of 12'), findsOneWidget);
    for (final invalid in [
      'a..b@example.com',
      'name@-example.com',
      ' name@example.com',
      'name@example.',
    ]) {
      await enter(tester, 'email', invalid);
      await advance(tester);
      expect(find.text('Please enter a valid email address'), findsOneWidget);
    }
    await enter(tester, 'email', 'name+project@example.com');
    await advance(tester);
    await enter(tester, 'phone', '01234 ab567');
    await advance(tester);
    expect(
      find.text('Enter an international number, including + and country code'),
      findsOneWidget,
    );
    await enter(tester, 'phone', '+44 7700 900123');
    await advance(tester);
    expect(find.text('Step 6 of 12'), findsOneWidget);
  });

  testWidgets('review preserves separate services, Back and one submission', (
    tester,
  ) async {
    final calls = <Map<String, String?>>[];
    await open(
      tester,
      submit:
          ({
            required firstName,
            required lastName,
            required email,
            required message,
            subject,
          }) async {
            calls.add({
              'firstName': firstName,
              'lastName': lastName,
              'email': email,
              'message': message,
              'subject': subject,
            });
          },
    );
    await fillFirst(
      tester,
      firstName: ' Example ',
      lastName: ' Person ',
      phone: '+49 (30) 123-4567',
    );
    await enter(tester, 'cleaning', 'Office cleaning\nDeep cleaning');
    await advance(tester);
    await enter(tester, 'logistics', 'Local deliveries');
    await tap(tester, 'Back');
    expect(find.text('Office cleaning\nDeep cleaning'), findsOneWidget);
    await advance(tester);
    expect(find.text('Local deliveries'), findsOneWidget);
    await advance(tester);
    await advance(tester);
    await enter(tester, 'language', 'German and English');
    await advance(tester);
    await tap(tester, 'Back');
    expect(find.text('German and English'), findsOneWidget);
    await advance(tester);
    await advance(tester);
    await advance(tester);
    expect(calls, isEmpty);
    await tap(tester, 'Submit details');
    expect(calls, hasLength(1));
    expect(calls.single['firstName'], 'Example');
    expect(calls.single['lastName'], 'Person');
    expect(calls.single['email'], 'example@example.test');
    expect(calls.single['subject'], 'Website project questionnaire');
    expect(calls.single['message'], contains('Business phone: +49301234567'));
    expect(
      calls.single['message'],
      contains('Cleaning services: Office cleaning\nDeep cleaning'),
    );
    expect(
      calls.single['message'],
      contains('Logistics services: Local deliveries'),
    );
    expect(
      calls.single['message'],
      contains('Preferred website language(s): German and English'),
    );
    expect(find.text('Submission accepted'), findsOneWidget);
    expect(find.text('Copy answers'), findsOneWidget);
    expect(find.text('Submit details'), findsNothing);
  });

  testWidgets(
    'failed submission preserves entered information and copy fallback',
    (tester) async {
      var calls = 0;
      await open(
        tester,
        submit:
            ({
              required firstName,
              required lastName,
              required email,
              required message,
              subject,
            }) async {
              calls++;
              throw StateError('Synthetic failure');
            },
      );
      await fillFirst(tester);
      await advanceToReview(tester);
      await tap(tester, 'Submit details');
      expect(calls, 1);
      expect(
        find.textContaining('We could not confirm your submission'),
        findsOneWidget,
      );
      expect(find.text('Example Business'), findsOneWidget);
      expect(find.text('Copy answers'), findsOneWidget);
      expect(find.text('Submit details'), findsOneWidget);
      expect(find.text('Submission accepted'), findsNothing);
    },
  );
}
