import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gafars_portfolio/features/setup/widgets/avatar_upload_field.dart';
import 'package:gafars_portfolio/features/setup/widgets/cv_upload_field.dart';

void main() {
  testWidgets(
    'admin picks only approved owned media without upload or autosave',
    (tester) async {
      final avatar = TextEditingController(text: 'old-avatar');
      final cv = TextEditingController(text: 'old-cv');
      addTearDown(avatar.dispose);
      addTearDown(cv.dispose);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Column(
              children: [
                AvatarUploadField(controller: avatar),
                CvUploadField(controller: cv),
              ],
            ),
          ),
        ),
      );
      expect(find.text('Upload profile image'), findsOneWidget);
      expect(find.text('Upload CV'), findsOneWidget);
      await tester.tap(find.text('Use website logo'));
      await tester.pump();
      expect(
        avatar.text,
        'https://gafarstechnologies.com/icons/logo-512.png?v=gaftech-20261225',
      );
      expect(cv.text, 'old-cv');
      await tester.tap(find.text('Use website founder CV'));
      await tester.pump();
      expect(
        cv.text,
        'https://gafarstechnologies.com/media/Razak_Gafar_Founder_Technology_CV.pdf',
      );
    },
  );
}
