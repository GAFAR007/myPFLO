import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/services.dart';
import 'package:gafars_portfolio/features/client_details/view/international_phone_formatter.dart';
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
    await tester.pumpAndSettle();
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
    for (var i = 0; i < 5; i++) {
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
        expect(find.text('Step 1 of 11'), findsOneWidget);
        await fillFirst(tester);
        expect(find.byKey(const ValueKey('client-activity-0')), findsOneWidget);
        expect(find.text('Business activities and services'), findsOneWidget);
        expect(find.text('Cleaning services'), findsNothing);
        expect(find.text('Logistics services'), findsNothing);
        await tap(tester, 'Add activity or service');
        expect(find.byKey(const ValueKey('client-activity-1')), findsOneWidget);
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
        expect(find.text('Send a message'), findsOneWidget);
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
        expect(find.text('Step 1 of 11'), findsOneWidget);
        expect(find.text('Message'), findsNothing);
        expect(find.text('Send a message'), findsOneWidget);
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

  for (final width in [390.0, 1200.0]) {
    for (final brightness in [Brightness.light, Brightness.dark]) {
      testWidgets(
        'business mode choice is initial-only and review is grouped at $width in $brightness',
        (tester) async {
          tester.view.physicalSize = Size(width, 900);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);
          await tester.pumpWidget(
            MaterialApp(
              theme: ThemeData(brightness: brightness, useMaterial3: true),
              home: ContactPage(
                profileFuture: Future.value(null),
                submitClientDetails:
                    ({
                      required firstName,
                      required lastName,
                      required email,
                      required message,
                      subject,
                    }) async {
                      fail('Review and edit must never submit.');
                    },
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(find.text('Send a message'), findsOneWidget);
          await enter(tester, 'firstName', 'Alex');
          expect(find.text('Send a message'), findsNothing);
          await enter(tester, 'firstName', '');
          expect(find.text('Send a message'), findsNothing);
          await enter(tester, 'firstName', 'Alex');
          await enter(tester, 'lastName', 'Example');
          await advance(tester);
          await tap(tester, 'Back');
          expect(find.text('Send a message'), findsNothing);
          expect(find.text('Alex'), findsOneWidget);
          await advance(tester);
          await enter(tester, 'business', 'Example Company');
          await advance(tester);
          await advance(tester);
          await enter(tester, 'email', 'alex@example.com');
          await advance(tester);
          await advance(tester);
          await enter(tester, 'activity-0', 'Design');
          await tap(tester, 'Add activity or service');
          await enter(tester, 'activity-1', 'Consulting');
          await advanceToReview(tester);
          expect(find.text('Review your answers'), findsOneWidget);
          expect(find.text('Business and contact details'), findsOneWidget);
          expect(find.text('Business activities and services'), findsOneWidget);
          expect(find.text('Operations and company'), findsOneWidget);
          expect(find.text('Website, brand and media'), findsOneWidget);
          expect(
            find.byKey(const ValueKey('review-activity-0')),
            findsOneWidget,
          );
          expect(
            find.byKey(const ValueKey('review-activity-1')),
            findsOneWidget,
          );
          expect(find.text('Design'), findsOneWidget);
          expect(find.text('Consulting'), findsOneWidget);
          expect(find.text('Not provided'), findsWidgets);
          final statusProvided = tester.widget<Icon>(
            find.byKey(const ValueKey('review-section-status-5')),
          );
          final statusEmpty = tester.widget<Icon>(
            find.byKey(const ValueKey('review-section-status-6')),
          );
          expect(statusProvided.icon, Icons.check_circle_outline);
          expect(
            statusProvided.color,
            brightness == Brightness.dark
                ? const Color(0xFF75D9A2)
                : const Color(0xFF147D46),
          );
          expect(statusEmpty.icon, Icons.remove_circle_outline);
          expect(find.text('Send a message'), findsNothing);
          expect(find.text('Copy answers'), findsOneWidget);
          expect(find.byIcon(Icons.assignment_outlined), findsOneWidget);
          expect(find.text('Submit details'), findsOneWidget);
          expect(find.text('Edit'), findsNWidgets(4));
          final edit = find.descendant(
            of: find.byKey(const ValueKey('review-section-5')),
            matching: find.text('Edit'),
          );
          await tester.ensureVisible(edit);
          await tester.tap(edit);
          await tester.pumpAndSettle();
          expect(find.text('Step 6 of 11'), findsOneWidget);
          expect(find.text('Design'), findsOneWidget);
          expect(find.text('Consulting'), findsOneWidget);
          expect(find.text('Send a message'), findsNothing);
          expect(tester.takeException(), isNull);
        },
      );
    }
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
    expect(find.text('Step 1 of 11'), findsOneWidget);
    await enter(tester, 'firstName', 'Example');
    await enter(tester, 'lastName', 'Person');
    await advance(tester);
    await enter(tester, 'business', 'Example Business');
    await advance(tester);
    await advance(tester);
    final emailField = tester.widget<TextFormField>(
      find.byKey(const ValueKey('client-email')),
    );
    final emailTextField = tester.widget<TextField>(
      find.descendant(
        of: find.byKey(const ValueKey('client-email')),
        matching: find.byType(TextField),
      ),
    );
    expect(emailField.enabled, isTrue);
    expect(emailTextField.keyboardType, TextInputType.emailAddress);
    expect(emailTextField.autocorrect, isFalse);
    expect(emailTextField.enableSuggestions, isFalse);
    await enter(tester, 'email', 'invalid-email');
    await advance(tester);
    expect(find.text('Please enter a valid email address'), findsOneWidget);
    expect(find.text('Step 4 of 11'), findsOneWidget);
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
    final phoneTextField = tester.widget<TextField>(
      find.descendant(
        of: find.byKey(const ValueKey('client-phone')),
        matching: find.byType(TextField),
      ),
    );
    expect(phoneTextField.keyboardType, TextInputType.phone);
    expect(phoneTextField.autocorrect, isFalse);
    expect(phoneTextField.enableSuggestions, isFalse);
    await enter(tester, 'phone', '01234 ab567');
    await advance(tester);
    expect(
      find.text('Enter an international number, including + and country code'),
      findsOneWidget,
    );
    await enter(tester, 'phone', '+44 7700 900123');
    await advance(tester);
    expect(find.text('Step 6 of 11'), findsOneWidget);
  });

  testWidgets('review preserves repeatable activities, Back and one submission', (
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
    await enter(tester, 'activity-0', 'Website development');
    await tap(tester, 'Add activity or service');
    await enter(tester, 'activity-1', 'Local deliveries');
    await tap(tester, 'Add activity or service');
    await enter(tester, 'activity-2', 'Temporary activity to remove');
    await tester.ensureVisible(find.byTooltip('Remove activity 3'));
    await tester.tap(find.byTooltip('Remove activity 3'));
    await tester.pumpAndSettle();
    await advance(tester);
    await tap(tester, 'Back');
    expect(find.text('Website development'), findsOneWidget);
    expect(find.text('Local deliveries'), findsOneWidget);
    expect(find.text('Temporary activity to remove'), findsNothing);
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
    expect(find.text('+49 (30) 123-4567'), findsOneWidget);
    await tap(tester, 'Submit details');
    expect(calls, hasLength(1));
    expect(calls.single['firstName'], 'Example');
    expect(calls.single['lastName'], 'Person');
    expect(calls.single['email'], 'example@example.test');
    expect(calls.single['subject'], 'Website project questionnaire');
    expect(calls.single['message'], contains('Business phone: +49301234567'));
    expect(
      calls.single['message'],
      contains(
        'Business activities and services: 1. Website development\n2. Local deliveries',
      ),
    );
    expect(
      calls.single['message'],
      isNot(contains('Temporary activity to remove')),
    );
    expect(calls.single['message'], isNot(contains('Cleaning services:')));
    expect(calls.single['message'], isNot(contains('Logistics services:')));
    expect(
      calls.single['message'],
      contains('Preferred website language(s): German and English'),
    );
    expect(find.text('Submission accepted'), findsOneWidget);
    expect(find.text('Copy answers'), findsOneWidget);
    expect(find.text('Submit details'), findsNothing);
  });

  testWidgets('activity entries cap at eight, removing an entry keeps others', (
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
            fail('No message should be submitted by editing activities');
          },
    );
    await fillFirst(tester);
    await enter(tester, 'activity-0', 'Training');
    await tap(tester, 'Add activity or service');
    await enter(tester, 'activity-1', 'Design');
    await tap(tester, 'Add activity or service');
    await enter(tester, 'activity-2', 'Consulting');
    for (var i = 3; i < 8; i++) {
      await tap(tester, 'Add activity or service');
    }
    final add = find.byKey(const ValueKey('client-add-activity'));
    expect(tester.widget<OutlinedButton>(add).onPressed, isNull);
    await tester.ensureVisible(find.byTooltip('Remove activity 2'));
    await tester.tap(find.byTooltip('Remove activity 2'));
    await tester.pumpAndSettle();
    expect(find.text('Training'), findsOneWidget);
    expect(find.text('Design'), findsNothing);
    expect(find.text('Consulting'), findsOneWidget);
    expect(tester.widget<OutlinedButton>(add).onPressed, isNotNull);
    await tap(tester, 'Add activity or service');
    expect(find.byKey(const ValueKey('client-activity-8')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test(
    'international phone spacing preserves every digit, paste and caret',
    () {
      const formatter = InternationalPhoneFormatter();
      TextEditingValue typing(String digits) {
        var value = TextEditingValue.empty;
        for (final char in digits.split('')) {
          final text = value.text + char;
          value = formatter.formatEditUpdate(
            value,
            TextEditingValue(
              text: text,
              selection: TextSelection.collapsed(offset: text.length),
            ),
          );
        }
        return value;
      }

      expect(typing('+447700900123').text, '+44 7700 900123');
      expect(typing('+2348031234567').text, '+234 803 123 4567');
      expect(typing('+12025550123').text, '+1 202 555 0123');
      expect(typing('07700900123').text, '07700900123');
      const paste = TextEditingValue(
        text: '+49 (30) 123-4567',
        selection: TextSelection.collapsed(offset: 17),
      );
      expect(
        formatter.formatEditUpdate(TextEditingValue.empty, paste).text,
        paste.text,
      );
      const invalid = TextEditingValue(text: '+44abc');
      expect(
        formatter.formatEditUpdate(TextEditingValue.empty, invalid).text,
        invalid.text,
      );
      final prior = typing('+447700900123');
      final noSpace = TextEditingValue(
        text: '+447700 900123',
        selection: const TextSelection.collapsed(offset: 3),
      );
      final formatted = formatter.formatEditUpdate(prior, noSpace);
      expect(formatted.text, prior.text);
      expect(formatted.selection.baseOffset, 3);
      final deleted = formatter.formatEditUpdate(
        formatted,
        const TextEditingValue(
          text: '+47 700 900123',
          selection: TextSelection.collapsed(offset: 2),
        ),
      );
      expect(deleted.text.replaceAll(RegExp(r'[^+0-9]'), ''), '+47700900123');
      expect(
        formatter.formatEditUpdate(prior, TextEditingValue.empty).text,
        '',
      );
    },
  );

  Future<void> keyTap(WidgetTester tester, String key) async {
    final target = find.byKey(ValueKey(key));
    await tester.ensureVisible(target);
    await tester.pumpAndSettle();
    await tester.tap(target);
    await tester.pumpAndSettle();
  }

  Future<void> pickTime(
    WidgetTester tester,
    String key,
    int hour,
    int minute,
  ) async {
    await keyTap(tester, key);
    final dialog = find.byType(TimePickerDialog);
    expect(dialog, findsOneWidget);
    expect(
      tester.widget<TimePickerDialog>(dialog).initialEntryMode,
      TimePickerEntryMode.dial,
    );
    await tester.tap(find.byIcon(Icons.keyboard_outlined));
    await tester.pumpAndSettle();
    final fields = find.descendant(
      of: dialog,
      matching: find.byType(TextField),
    );
    expect(fields, findsNWidgets(2));
    await tester.enterText(fields.at(0), hour.toString().padLeft(2, '0'));
    await tester.enterText(fields.at(1), minute.toString().padLeft(2, '0'));
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
  }

  for (final mode in [Brightness.light, Brightness.dark]) {
    testWidgets(
      'structured hours select days, real clock, overnight, closed and 24h in $mode',
      (tester) async {
        final calls = <String>[];
        await open(
          tester,
          width: mode == Brightness.light ? 390 : 1200,
          brightness: mode,
          submit:
              ({
                required firstName,
                required lastName,
                required email,
                required message,
                subject,
              }) async {
                calls.add(message);
              },
        );
        await fillFirst(tester);
        await advance(tester); // optional activities
        expect(find.text('Areas and opening hours'), findsOneWidget);
        for (var day = 0; day < 4; day++) {
          await keyTap(tester, 'hours-day-0-$day');
        }
        await advance(tester);
        expect(
          find.textContaining('Choose both opening and closing times'),
          findsOneWidget,
        );
        await pickTime(tester, 'hours-open-0', 9, 0);
        await pickTime(tester, 'hours-close-0', 9, 0);
        await advance(tester);
        expect(
          find.textContaining('Opening and closing times must differ'),
          findsOneWidget,
        );
        await pickTime(tester, 'hours-close-0', 17, 0);
        await keyTap(tester, 'hours-add-group');
        expect(
          tester
              .widget<FilterChip>(find.byKey(const ValueKey('hours-day-1-0')))
              .onSelected,
          isNull,
        );
        await keyTap(tester, 'hours-day-1-4');
        await pickTime(tester, 'hours-open-1', 20, 0);
        await pickTime(tester, 'hours-close-1', 2, 30);
        expect(find.text('Closing time is the next day.'), findsOneWidget);
        await keyTap(tester, 'hours-add-group');
        await keyTap(tester, 'hours-day-2-5');
        await keyTap(tester, 'hours-mode-2');
        await tester.tap(find.text('Closed').last);
        await tester.pumpAndSettle();
        await keyTap(tester, 'hours-add-group');
        await keyTap(tester, 'hours-day-3-6');
        await keyTap(tester, 'hours-mode-3');
        await tester.tap(find.text('Open 24 hours').last);
        await tester.pumpAndSettle();
        expect(
          tester
              .widget<OutlinedButton>(
                find.byKey(const ValueKey('hours-add-group')),
              )
              .onPressed,
          isNull,
        );
        await advance(tester);
        await tap(tester, 'Back');
        expect(find.text('Open 09:00'), findsOneWidget);
        expect(find.text('Close 17:00'), findsOneWidget);
        expect(find.text('Closing time is the next day.'), findsOneWidget);
        for (var i = 0; i < 4; i++) await advance(tester);
        const expected =
            'Mon–Thu: 09:00–17:00\nFri: 20:00–02:30 (next day)\nSat: Closed\nSun: Open 24 hours';
        expect(find.text(expected), findsOneWidget);
        expect(calls, isEmpty);
        await tap(tester, 'Submit details');
        expect(calls, hasLength(1));
        expect(calls.single, contains('Operating hours: $expected'));
        expect(tester.takeException(), isNull);
      },
    );
  }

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
