import 'package:flutter/material.dart';

import '../../../data/api/models/site_profile.dart';
import '../../../data/api/profile_repository.dart';
import '../../shell/app_scaffold.dart';
import '../../client_details/view/client_details_page.dart';
import '../../shell/public_page_frame.dart';

class ContactPage extends StatefulWidget {
  const ContactPage({super.key, this.profileFuture, this.submitClientDetails});

  final Future<SiteProfile?>? profileFuture;
  final ClientDetailsSubmit? submitClientDetails;

  @override
  State<ContactPage> createState() => _ContactPageState();
}

class _ContactPageState extends State<ContactPage> {
  bool _messageMode = false;
  late final _profileFuture =
      widget.profileFuture ?? ProfileRepository().fetchProfile();

  void _switchMode() {
    FocusScope.of(context).unfocus();
    setState(() => _messageMode = !_messageMode);
  }

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      title: 'Contact • Gafars Technologies',
      body: PublicPageFrame(
        badge: 'Contact',
        title: 'If the work fits, let’s talk.',
        description:
            'The best outreach is simple: what you are hiring for, what problem needs solving, and what kind of timeline you are working with.',
        maxWidth: 1080,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Offstage(
              offstage: _messageMode,
              child: ExcludeFocus(
                excluding: _messageMode,
                child: ClientDetailsPage(
                  embedded: true,
                  submitContact: widget.submitClientDetails,
                  onSendMessage: _switchMode,
                ),
              ),
            ),
            Offstage(
              offstage: !_messageMode,
              child: ExcludeFocus(
                excluding: !_messageMode,
                child: ClientDetailsPage(
                  embedded: true,
                  generalMessage: true,
                  submitContact: widget.submitClientDetails,
                  onSendMessage: _switchMode,
                ),
              ),
            ),
            const SizedBox(height: 32),
            const Divider(),
            const SizedBox(height: 24),
            FutureBuilder<SiteProfile?>(
              future: _profileFuture,
              builder: (context, snapshot) =>
                  _ContactInfoPanel(profile: snapshot.data),
            ),
          ],
        ),
      ),
    );
  }
}

class _ContactInfoPanel extends StatelessWidget {
  const _ContactInfoPanel({required this.profile});

  final SiteProfile? profile;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textTheme = theme.textTheme;

    final email = _valueOr(profile?.email, 'razak@gafarstechnologies.com');
    final phone = _valueOr(
      profile?.phoneE164 ?? profile?.phone,
      'Not published',
    );
    final location = _valueOr(profile?.location, 'United Kingdom');

    return SurfacePanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Contact details', style: textTheme.titleLarge),
          const SizedBox(height: 10),
          Text(
            'You can use the form, or reach out directly if you already know the role or project scope.',
            style: textTheme.bodyMedium,
          ),
          const SizedBox(height: 20),
          _InfoLine(icon: Icons.email_outlined, label: 'Email', value: email),
          const SizedBox(height: 14),
          _InfoLine(icon: Icons.phone_outlined, label: 'Phone', value: phone),
          const SizedBox(height: 14),
          _InfoLine(
            icon: Icons.place_outlined,
            label: 'Location',
            value: location,
          ),
          const SizedBox(height: 24),
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(22),
              color: theme.colorScheme.primaryContainer.withValues(alpha: 0.42),
            ),
            child: Text(
              'I usually reply within 24 to 48 hours when the message clearly explains the opportunity.',
              style: textTheme.bodyMedium,
            ),
          ),
        ],
      ),
    );
  }

  static String _valueOr(String? raw, String fallback) {
    final value = raw?.trim();
    if (value == null || value.isEmpty) {
      return fallback;
    }
    return value;
  }
}

class _InfoLine extends StatelessWidget {
  const _InfoLine({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: theme.colorScheme.primary),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: theme.textTheme.bodySmall),
              const SizedBox(height: 4),
              Text(value, style: theme.textTheme.bodyMedium),
            ],
          ),
        ),
      ],
    );
  }
}
