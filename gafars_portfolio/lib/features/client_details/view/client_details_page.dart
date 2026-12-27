import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../data/api/contact_repository.dart';
import '../../shell/app_scaffold.dart';
import '../../shell/public_page_frame.dart';

typedef ClientDetailsSubmit =
    Future<void> Function({
      required String firstName,
      required String lastName,
      required String email,
      required String message,
      String? subject,
    });

/// A dedicated project intake link, separate from the ordinary contact page.
/// The portfolio contact API remains the sole persistence boundary.
class ClientDetailsPage extends StatefulWidget {
  const ClientDetailsPage({
    super.key,
    this.submitContact,
    this.embedded = false,
    this.onSendMessage,
    this.generalMessage = false,
  });

  final bool embedded;
  final bool generalMessage;
  final VoidCallback? onSendMessage;

  /// Allows widget tests to submit only to a synthetic fixture.
  final ClientDetailsSubmit? submitContact;

  static const route = '/client-details';

  @override
  State<ClientDetailsPage> createState() => _ClientDetailsPageState();
}

class _ClientDetailsPageState extends State<ClientDetailsPage> {
  static const _projectSections = [
    'Your name',
    'Business name',
    'Business registration and address',
    'Email address',
    'Phone number',
    'Cleaning services',
    'Logistics services',
    'Areas and opening hours',
    'Company and language',
    'Website and brand',
    'Photographs and logo',
    'Review your answers',
  ];

  static const _projectLabels = <String, String>{
    'firstName': 'First name',
    'lastName': 'Last name',
    'business': 'Registered business name / trading name',
    'registration': 'Public business registration number or details',
    'address': 'Business address',
    'phone': 'Business phone',
    'email': 'Email address',
    'cleaning': 'Cleaning services',
    'logistics': 'Logistics services',
    'areas': 'Areas served',
    'hours': 'Operating hours',
    'description': 'Company description',
    'language': 'Preferred website language(s)',
    'domain': 'Existing or preferred domain',
    'brand': 'Brand preferences',
    'media': 'Logo, photos and other materials',
  };

  static const _messageSections = [
    'Your name',
    'Email address',
    'Subject',
    'Your message',
    'Review your message',
  ];
  static const _messageLabels = <String, String>{
    'firstName': 'First name',
    'lastName': 'Last name',
    'email': 'Email address',
    'subject': 'Subject',
    'message': 'Message',
  };
  List<String> get _sections =>
      widget.generalMessage ? _messageSections : _projectSections;
  Map<String, String> get _labels =>
      widget.generalMessage ? _messageLabels : _projectLabels;

  final _formKey = GlobalKey<FormState>();
  final _wizardTopKey = GlobalKey();
  final _scrollController = ScrollController();
  late final _answers = <String, TextEditingController>{
    for (final key in _labels.keys) key: TextEditingController(),
  };

  int _step = 0;
  bool _busy = false;
  bool _accepted = false;
  String? _error;

  @override
  void dispose() {
    for (final controller in _answers.values) {
      controller.dispose();
    }
    _scrollController.dispose();
    super.dispose();
  }

  String _value(String key) {
    final value = _answers[key]!.text.trim();
    if (key == 'phone') return _normalizedPhone(value);
    return value;
  }

  String _normalizedPhone(String input) =>
      input.replaceAll(RegExp(r'[\s().-]'), '');

  String? _phone(String? value) {
    final input = value?.trim() ?? '';
    if (input.isEmpty) return null;
    if (!RegExp(r'^\+[1-9][0-9]{6,14}$').hasMatch(_normalizedPhone(input))) {
      return 'Enter an international number, including + and country code';
    }
    return null;
  }

  String _message() {
    if (widget.generalMessage) {
      final subject = _value('subject');
      return subject.isEmpty
          ? _value('message')
          : 'Subject: $subject\n\n${_value('message')}';
    }
    return [
      'Website project questionnaire',
      for (final entry in _labels.entries)
        '${entry.value}: ${_value(entry.key).isEmpty ? 'Not provided' : _value(entry.key)}',
    ].join('\n\n');
  }

  void _changeStep(int step) {
    FocusScope.of(context).unfocus();
    setState(() {
      _step = step;
      _error = null;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (widget.embedded && _wizardTopKey.currentContext != null) {
        Scrollable.ensureVisible(_wizardTopKey.currentContext!);
      } else if (_scrollController.hasClients) {
        _scrollController.jumpTo(0);
      }
    });
  }

  void _next() {
    if (_busy || !_formKey.currentState!.validate()) return;
    _changeStep(_step + 1);
  }

  Future<void> _copy() async {
    try {
      await Clipboard.setData(ClipboardData(text: _message()));
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Answers copied. You can share them directly.'),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Could not copy the answers. Please select the review text instead.',
          ),
        ),
      );
    }
  }

  Future<void> _submit() async {
    if (_busy || _accepted || _step != _sections.length - 1) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final submit = widget.submitContact ?? ContactRepository().submitContact;
    try {
      await submit(
        firstName: _value('firstName'),
        lastName: _value('lastName'),
        email: _value('email'),
        subject: widget.generalMessage
            ? (_value('subject').isEmpty ? null : _value('subject'))
            : 'Website project questionnaire',
        message: _message(),
      );
      if (!mounted) return;
      setState(() => _accepted = true);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error =
            'We could not confirm your submission. Your answers are still here. '
            'Copy them to share directly, or try again if you know the first request did not go through.';
      });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String? _required(String? value) =>
      (value?.trim().isEmpty ?? true) ? 'Please enter this information' : null;

  String? _email(String? value) {
    final input = value ?? '';
    if (input.trim().isEmpty) return 'Please enter your email address';
    final parts = input.split('@');
    final local = parts.first;
    final domain = parts.length == 2 ? parts.last : '';
    final localValid =
        RegExp(r"^[A-Za-z0-9.!#$%&'*+/=?^_`{|}~-]+$").hasMatch(local) &&
        local.length <= 64 &&
        !local.startsWith('.') &&
        !local.endsWith('.') &&
        !local.contains('..');
    final labels = domain.split('.');
    final domainValid =
        labels.length >= 2 &&
        labels.every(
          (label) => RegExp(
            r'^[A-Za-z0-9](?:[A-Za-z0-9-]{0,61}[A-Za-z0-9])?$',
          ).hasMatch(label),
        ) &&
        RegExp(r'^[A-Za-z]{2,63}$').hasMatch(labels.last);
    if (input.length > 254 || !localValid || !domainValid) {
      return 'Please enter a valid email address';
    }
    return null;
  }

  Widget _field(
    String key, {
    bool required = false,
    int maxLength = 150,
    int lines = 1,
    String? hint,
    TextInputType? keyboard,
    String? Function(String?)? validator,
    Iterable<String>? autofillHints,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: TextFormField(
        key: ValueKey('client-$key'),
        controller: _answers[key],
        enabled: !_busy,
        maxLength: maxLength,
        minLines: lines,
        maxLines: lines == 1 ? 1 : lines + 2,
        keyboardType:
            keyboard ??
            (lines > 1 ? TextInputType.multiline : TextInputType.text),
        textInputAction: lines > 1
            ? TextInputAction.newline
            : TextInputAction.next,
        autofillHints: autofillHints,
        autocorrect: key != 'email' && key != 'phone',
        enableSuggestions: key != 'email' && key != 'phone',
        decoration: InputDecoration(
          labelText: '${_labels[key]}${required ? ' *' : ' (optional)'}',
          hintText: hint,
          alignLabelWithHint: lines > 1,
          counterText: '',
        ),
        validator: validator ?? (required ? _required : null),
      ),
    );
  }

  List<Widget> _fields() {
    if (widget.generalMessage) return _generalFields();
    switch (_step) {
      case 0:
        return [
          _field(
            'firstName',
            required: true,
            maxLength: 80,
            autofillHints: const [AutofillHints.givenName],
          ),
          _field(
            'lastName',
            required: true,
            maxLength: 80,
            autofillHints: const [AutofillHints.familyName],
          ),
        ];
      case 1:
        return [_field('business', required: true, maxLength: 180)];
      case 2:
        return [
          _field('registration', hint: 'Public registration information only.'),
          _field(
            'address',
            maxLength: 300,
            lines: 2,
            autofillHints: const [AutofillHints.streetAddressLine1],
          ),
        ];
      case 3:
        return [
          _field(
            'email',
            required: true,
            maxLength: 254,
            hint: 'name@example.com',
            keyboard: TextInputType.emailAddress,
            validator: _email,
            autofillHints: const [AutofillHints.email],
          ),
        ];
      case 4:
        return [
          _field(
            'phone',
            maxLength: 40,
            hint: '+ country code and number',
            validator: _phone,
            keyboard: TextInputType.phone,
            autofillHints: const [AutofillHints.telephoneNumber],
          ),
        ];
      case 5:
        return [
          _field(
            'cleaning',
            maxLength: 800,
            lines: 4,
            hint: 'Describe each cleaning service you offer.',
          ),
        ];
      case 6:
        return [
          _field(
            'logistics',
            maxLength: 800,
            lines: 4,
            hint: 'Describe each logistics or delivery service you offer.',
          ),
        ];
      case 7:
        return [
          _field(
            'areas',
            maxLength: 350,
            lines: 2,
            hint: 'Cities, districts or countries you cover.',
          ),
          _field(
            'hours',
            maxLength: 250,
            lines: 2,
            hint: 'Days, opening times or by appointment.',
          ),
        ];
      case 8:
        return [
          _field(
            'description',
            maxLength: 800,
            lines: 4,
            hint: 'A short introduction to your company.',
          ),
          _field(
            'language',
            maxLength: 120,
            hint: 'For example, German, English or both.',
          ),
        ];
      case 9:
        return [
          _field(
            'domain',
            maxLength: 200,
            keyboard: TextInputType.url,
            hint: 'Existing or preferred website address.',
          ),
          _field(
            'brand',
            maxLength: 600,
            lines: 3,
            hint: 'Colours, style, examples or existing brand guidelines.',
          ),
        ];
      case 10:
        return [
          _field(
            'media',
            maxLength: 600,
            lines: 3,
            hint:
                'Describe available logos/photos, or provide a public link. No file upload or private links.',
          ),
        ];
      default:
        return _reviewFields();
    }
  }

  List<Widget> _generalFields() {
    switch (_step) {
      case 0:
        return [
          _field(
            'firstName',
            required: true,
            maxLength: 80,
            autofillHints: const [AutofillHints.givenName],
          ),
          _field(
            'lastName',
            required: true,
            maxLength: 80,
            autofillHints: const [AutofillHints.familyName],
          ),
        ];
      case 1:
        return [
          _field(
            'email',
            required: true,
            maxLength: 254,
            hint: 'name@example.com',
            keyboard: TextInputType.emailAddress,
            validator: _email,
            autofillHints: const [AutofillHints.email],
          ),
        ];
      case 2:
        return [_field('subject', maxLength: 180)];
      case 3:
        return [
          _field(
            'message',
            required: true,
            maxLength: 4000,
            lines: 5,
            hint: 'How can we help?',
          ),
        ];
      default:
        return _reviewFields();
    }
  }

  List<Widget> _reviewFields() => [
    for (final entry in _labels.entries)
      if (_value(entry.key).isNotEmpty)
        Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(entry.value, style: Theme.of(context).textTheme.labelLarge),
              const SizedBox(height: 4),
              SelectableText(_value(entry.key)),
            ],
          ),
        ),
    const Divider(),
    const SizedBox(height: 8),
    Text(
      widget.generalMessage
          ? 'Submitting sends your message to the website contact service. Do not include passwords, bank details or sensitive personal information.'
          : 'Submitting sends these answers to the website’s contact service for this project inquiry. Only include business contact and project information. Do not include passwords, bank details, private documents or sensitive personal information. You can copy your answers instead without submitting.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final finalStep = _step == _sections.length - 1;
    final content = Center(
      child: Padding(
        padding: widget.embedded
            ? const EdgeInsets.symmetric(vertical: 8)
            : const EdgeInsets.symmetric(horizontal: 18, vertical: 28),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: Column(
            key: _wizardTopKey,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.generalMessage ? 'GENERAL ENQUIRY' : 'WEBSITE PROJECT',
                style: theme.textTheme.labelLarge?.copyWith(
                  color: colors.primary,
                  letterSpacing: 1.2,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                widget.generalMessage
                    ? 'Send a message'
                    : 'Tell us about your business',
                style: theme.textTheme.headlineLarge,
              ),
              const SizedBox(height: 8),
              Text(
                widget.generalMessage
                    ? 'A simple way to get in touch. We’ll ask one thing at a time.'
                    : 'A short questionnaire to help us understand your website requirements. We’ll ask one thing at a time. You can go back to make changes.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 24),
              if (_accepted) ...[
                SurfacePanel(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.check_circle_outline,
                        color: colors.primary,
                        size: 32,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Submission accepted',
                        style: theme.textTheme.titleLarge,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        widget.generalMessage
                            ? 'The contact service accepted your message.'
                            : 'The contact service accepted your answers. You can keep a copy for your records.',
                      ),
                      const SizedBox(height: 20),
                      OutlinedButton.icon(
                        onPressed: _copy,
                        icon: const Icon(Icons.content_copy),
                        label: const Text('Copy answers'),
                      ),
                      if (widget.onSendMessage != null)
                        TextButton(
                          onPressed: widget.onSendMessage,
                          child: Text(
                            widget.generalMessage
                                ? 'Tell us about your business'
                                : 'Send a message',
                          ),
                        ),
                    ],
                  ),
                ),
              ] else ...[
                Text(
                  'Step ${_step + 1} of ${_sections.length}',
                  style: theme.textTheme.bodySmall,
                ),
                const SizedBox(height: 8),
                LinearProgressIndicator(value: (_step + 1) / _sections.length),
                const SizedBox(height: 20),
                Text(_sections[_step], style: theme.textTheme.titleLarge),
                const SizedBox(height: 16),
                Form(
                  key: _formKey,
                  child: AutofillGroup(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: _fields(),
                    ),
                  ),
                ),
                if (_error != null) ...[
                  Semantics(
                    liveRegion: true,
                    child: Text(_error!, style: TextStyle(color: colors.error)),
                  ),
                  const SizedBox(height: 12),
                ],
                const SizedBox(height: 12),
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    if (_step > 0)
                      OutlinedButton.icon(
                        onPressed: _busy ? null : () => _changeStep(_step - 1),
                        icon: const Icon(Icons.arrow_back, size: 18),
                        label: const Text('Back'),
                      ),
                    if (finalStep)
                      OutlinedButton.icon(
                        onPressed: _busy ? null : _copy,
                        icon: const Icon(Icons.content_copy, size: 18),
                        label: const Text('Copy answers'),
                      ),
                    FilledButton.icon(
                      onPressed: _busy
                          ? null
                          : finalStep
                          ? _submit
                          : _next,
                      icon: _busy
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Icon(
                              finalStep
                                  ? Icons.send_outlined
                                  : Icons.arrow_forward,
                              size: 18,
                            ),
                      label: Text(
                        _busy
                            ? 'Submitting…'
                            : finalStep
                            ? (widget.generalMessage
                                  ? 'Send message'
                                  : 'Submit details')
                            : 'Next',
                      ),
                    ),
                    if (widget.onSendMessage != null)
                      OutlinedButton.icon(
                        onPressed: _busy ? null : widget.onSendMessage,
                        icon: const Icon(Icons.chat_bubble_outline, size: 18),
                        label: Text(
                          widget.generalMessage
                              ? 'Tell us about your business'
                              : 'Send a message',
                        ),
                      ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
    if (widget.embedded) return content;
    return AppScaffold(
      title: 'Client details • Gafars Technologies',
      body: Scrollbar(
        controller: _scrollController,
        child: SingleChildScrollView(
          controller: _scrollController,
          child: content,
        ),
      ),
    );
  }
}
