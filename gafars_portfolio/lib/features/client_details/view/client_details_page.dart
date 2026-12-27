import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../data/api/contact_repository.dart';
import '../../shell/app_scaffold.dart';
import '../../shell/public_page_frame.dart';
import 'international_phone_formatter.dart';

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
    'Business activities and services',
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
    'activities': 'Business activities and services',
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
    for (final key in _labels.keys.where(
      (key) => key != 'activities' && key != 'hours',
    ))
      key: TextEditingController(),
  };

  static const _maxActivities = 8;
  int _nextActivityId = 1;
  final _activities = <_ActivityEntry>[_ActivityEntry(0)];

  static const _dayNames = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  final _hours = <_HoursGroup>[_HoursGroup(0)];
  int _nextHoursId = 1;
  String? _hoursError;

  int _step = 0;
  bool _projectStarted = false;
  bool _busy = false;
  bool _accepted = false;
  String? _error;

  bool get _showModeChoice =>
      widget.onSendMessage != null &&
      (widget.generalMessage || (!_projectStarted && _step == 0 && !_accepted));

  void _markProjectStarted(String value) {
    if (!widget.generalMessage && !_projectStarted && value.trim().isNotEmpty) {
      setState(() => _projectStarted = true);
    }
  }

  @override
  void dispose() {
    for (final controller in _answers.values) {
      controller.dispose();
    }
    for (final entry in _activities) {
      entry.controller.dispose();
    }
    _scrollController.dispose();
    super.dispose();
  }

  String _value(String key) {
    if (key == 'hours') return _hoursValue;
    if (key == 'activities') {
      final values = _activityValues;
      return [
        for (var i = 0; i < values.length; i++) '${i + 1}. ${values[i]}',
      ].join('\n');
    }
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
      _hoursError = null;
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
    if (!widget.generalMessage && _step == 6 && !_validateHours()) return;
    if (!widget.generalMessage) _projectStarted = true;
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
        onChanged: _markProjectStarted,
        enabled: !_busy,
        maxLength: maxLength,
        minLines: lines,
        maxLines: lines == 1 ? 1 : lines + 2,
        inputFormatters: key == 'phone'
            ? const [InternationalPhoneFormatter()]
            : null,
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
        return _activityFields();
      case 6:
        return [
          _field(
            'areas',
            maxLength: 350,
            lines: 2,
            hint: 'Cities, districts or countries you cover.',
          ),
          ..._hoursFields(),
        ];
      case 7:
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
      case 8:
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
      case 9:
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

  List<Widget> _activityFields() => [
    Text(
      'List the activities or services your business offers. Add another if needed, or leave this step blank.',
      style: Theme.of(context).textTheme.bodyMedium,
    ),
    const SizedBox(height: 14),
    for (var index = 0; index < _activities.length; index++)
      Padding(
        key: ValueKey('client-activity-row-${_activities[index].id}'),
        padding: const EdgeInsets.only(bottom: 14),
        child: TextFormField(
          key: ValueKey('client-activity-${_activities[index].id}'),
          controller: _activities[index].controller,
          enabled: !_busy,
          maxLength: 600,
          minLines: 2,
          maxLines: 4,
          keyboardType: TextInputType.multiline,
          textInputAction: TextInputAction.newline,
          decoration: InputDecoration(
            labelText: 'Activity or service ${index + 1} (optional)',
            hintText: 'Describe what your business offers.',
            alignLabelWithHint: true,
            counterText: '',
            suffixIcon: _activities.length > 1
                ? IconButton(
                    tooltip: 'Remove activity ${index + 1}',
                    onPressed: _busy
                        ? null
                        : () => _removeActivity(_activities[index]),
                    icon: const Icon(Icons.close),
                  )
                : null,
          ),
        ),
      ),
    Align(
      alignment: Alignment.centerLeft,
      child: OutlinedButton.icon(
        key: const ValueKey('client-add-activity'),
        onPressed: _busy || _activities.length >= _maxActivities
            ? null
            : () {
                FocusScope.of(context).unfocus();
                setState(
                  () => _activities.add(_ActivityEntry(_nextActivityId++)),
                );
              },
        icon: const Icon(Icons.add),
        label: const Text('Add activity or service'),
      ),
    ),
    if (_activities.length >= _maxActivities)
      Text(
        'You can add up to $_maxActivities activities.',
        style: Theme.of(context).textTheme.bodySmall,
      ),
    const SizedBox(height: 8),
  ];

  void _removeActivity(_ActivityEntry entry) {
    if (_busy || _activities.length <= 1) return;
    FocusScope.of(context).unfocus();
    setState(() => _activities.remove(entry));
    WidgetsBinding.instance.addPostFrameCallback((_) {
      entry.controller.dispose();
    });
  }

  static String _timeText(TimeOfDay time) =>
      '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';

  static int _minutes(TimeOfDay time) => time.hour * 60 + time.minute;

  String _dayText(Set<int> days) {
    final sorted = days.toList()..sort();
    final result = <String>[];
    for (var index = 0; index < sorted.length; index++) {
      final first = sorted[index];
      var last = first;
      while (index + 1 < sorted.length && sorted[index + 1] == last + 1) {
        last = sorted[++index];
      }
      result.add(
        first == last
            ? _dayNames[first]
            : '${_dayNames[first]}–${_dayNames[last]}',
      );
    }
    return result.join(', ');
  }

  String get _hoursValue => [
    for (final group in _hours.where((group) => group.days.isNotEmpty))
      '${_dayText(group.days)}: ${switch (group.mode) {
        _HoursMode.closed => 'Closed',
        _HoursMode.alwaysOpen => 'Open 24 hours',
        _HoursMode.times => group.opens == null || group.closes == null ? 'Not provided' : '${_timeText(group.opens!)}–${_timeText(group.closes!)}${_minutes(group.closes!) < _minutes(group.opens!) ? ' (next day)' : ''}',
      }}',
  ].join('\n');

  bool _validateHours() {
    String? error;
    final used = <int>{};
    for (final group in _hours) {
      final touched =
          group.days.isNotEmpty ||
          group.opens != null ||
          group.closes != null ||
          group.mode != _HoursMode.times;
      if (!touched) continue;
      if (group.days.isEmpty) {
        error = 'Select at least one day for each hours group.';
        break;
      }
      if (group.days.any(used.contains)) {
        error = 'Choose each day in only one hours group.';
        break;
      }
      used.addAll(group.days);
      if (group.mode == _HoursMode.times) {
        if (group.opens == null || group.closes == null) {
          error =
              'Choose both opening and closing times, or select Open 24 hours or Closed.';
          break;
        }
        if (_minutes(group.opens!) == _minutes(group.closes!)) {
          error =
              'Opening and closing times must differ. For all-day hours choose Open 24 hours.';
          break;
        }
      }
    }
    setState(() => _hoursError = error);
    return error == null;
  }

  void _updateHours(VoidCallback change) {
    setState(() {
      change();
      _hoursError = null;
    });
  }

  Future<void> _pickHours(_HoursGroup group, {required bool opening}) async {
    if (_busy) return;
    FocusScope.of(context).unfocus();
    final selected = await showTimePicker(
      context: context,
      initialTime:
          (opening ? group.opens : group.closes) ??
          TimeOfDay(hour: opening ? 9 : 17, minute: 0),
      initialEntryMode: TimePickerEntryMode.dial,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
    if (!mounted || selected == null || !_hours.contains(group)) return;
    _updateHours(() {
      if (opening) {
        group.opens = selected;
      } else {
        group.closes = selected;
      }
    });
  }

  List<Widget> _hoursFields() => [
    Text(
      'Operating hours (optional)',
      style: Theme.of(context).textTheme.titleMedium,
    ),
    const SizedBox(height: 6),
    Text(
      'Select days and hours. Add another group if your hours differ, or leave blank.',
      style: Theme.of(context).textTheme.bodySmall,
    ),
    const SizedBox(height: 12),
    for (final group in _hours) ...[
      if (_hours.length > 1)
        Row(
          children: [
            Expanded(
              child: Text(
                'Hours group ${_hours.indexOf(group) + 1}',
                style: Theme.of(context).textTheme.labelLarge,
              ),
            ),
            IconButton(
              tooltip: 'Remove hours group ${_hours.indexOf(group) + 1}',
              onPressed: _busy
                  ? null
                  : () => _updateHours(() => _hours.remove(group)),
              icon: const Icon(Icons.close),
            ),
          ],
        ),
      Wrap(
        spacing: 6,
        runSpacing: 4,
        children: [
          for (var day = 0; day < _dayNames.length; day++)
            FilterChip(
              key: ValueKey('hours-day-${group.id}-$day'),
              label: Text(_dayNames[day]),
              selected: group.days.contains(day),
              onSelected:
                  _busy ||
                      _hours.any(
                        (other) => other != group && other.days.contains(day),
                      )
                  ? null
                  : (selected) => _updateHours(() {
                      if (selected) {
                        group.days.add(day);
                      } else {
                        group.days.remove(day);
                      }
                    }),
            ),
        ],
      ),
      const SizedBox(height: 10),
      DropdownButtonFormField<_HoursMode>(
        key: ValueKey('hours-mode-${group.id}'),
        initialValue: group.mode,
        isExpanded: true,
        decoration: const InputDecoration(labelText: 'Opening arrangement'),
        items: const [
          DropdownMenuItem(
            value: _HoursMode.times,
            child: Text('Opening and closing times'),
          ),
          DropdownMenuItem(
            value: _HoursMode.alwaysOpen,
            child: Text('Open 24 hours'),
          ),
          DropdownMenuItem(value: _HoursMode.closed, child: Text('Closed')),
        ],
        onChanged: _busy
            ? null
            : (mode) {
                if (mode == null) return;
                _updateHours(() => group.mode = mode);
              },
      ),
      if (group.mode == _HoursMode.times) ...[
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            OutlinedButton.icon(
              key: ValueKey('hours-open-${group.id}'),
              onPressed: _busy ? null : () => _pickHours(group, opening: true),
              icon: const Icon(Icons.schedule, size: 18),
              label: Text(
                group.opens == null
                    ? 'Open time'
                    : 'Open ${_timeText(group.opens!)}',
              ),
            ),
            OutlinedButton.icon(
              key: ValueKey('hours-close-${group.id}'),
              onPressed: _busy ? null : () => _pickHours(group, opening: false),
              icon: const Icon(Icons.schedule, size: 18),
              label: Text(
                group.closes == null
                    ? 'Close time'
                    : 'Close ${_timeText(group.closes!)}',
              ),
            ),
          ],
        ),
        if (group.opens != null &&
            group.closes != null &&
            _minutes(group.closes!) < _minutes(group.opens!))
          Text(
            'Closing time is the next day.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
      ],
      const SizedBox(height: 12),
      if (_hours.length > 1) const Divider(),
    ],
    Align(
      alignment: Alignment.centerLeft,
      child: OutlinedButton.icon(
        key: const ValueKey('hours-add-group'),
        onPressed:
            _busy ||
                _hours.length >= 7 ||
                _hours.expand((group) => group.days).toSet().length == 7
            ? null
            : () => _updateHours(() => _hours.add(_HoursGroup(_nextHoursId++))),
        icon: const Icon(Icons.add),
        label: const Text('Add hours group'),
      ),
    ),
    if (_hoursError != null)
      Semantics(
        liveRegion: true,
        child: Text(
          _hoursError!,
          style: TextStyle(color: Theme.of(context).colorScheme.error),
        ),
      ),
    const SizedBox(height: 8),
  ];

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

  List<String> get _activityValues => _activities
      .map((entry) => entry.controller.text.trim())
      .where((value) => value.isNotEmpty)
      .toList();

  List<Widget> _reviewFields() => [
    if (widget.generalMessage) ...[
      _reviewSection(
        title: 'Your contact details',
        editStep: 0,
        keys: const ['firstName', 'lastName', 'email'],
      ),
      _reviewSection(
        title: 'Your message',
        editStep: 2,
        keys: const ['subject', 'message'],
      ),
    ] else ...[
      _reviewSection(
        title: 'Business and contact details',
        editStep: 0,
        keys: const [
          'firstName',
          'lastName',
          'business',
          'registration',
          'address',
          'email',
          'phone',
        ],
      ),
      _reviewSection(
        title: 'Business activities and services',
        editStep: 5,
        hasAnswers: _activityValues.isNotEmpty,
        extra: [
          if (_activityValues.isEmpty)
            _reviewValue('Not provided', optionalEmpty: true),
          for (var i = 0; i < _activityValues.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                key: ValueKey('review-activity-$i'),
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 2, right: 10),
                    child: Text(
                      '${i + 1}.',
                      style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        color: Theme.of(context).colorScheme.primary,
                      ),
                    ),
                  ),
                  Expanded(child: _reviewValue(_activityValues[i])),
                ],
              ),
            ),
        ],
      ),
      _reviewSection(
        title: 'Operations and company',
        editStep: 6,
        keys: const ['areas', 'hours', 'description', 'language'],
      ),
      _reviewSection(
        title: 'Website, brand and media',
        editStep: 8,
        keys: const ['domain', 'brand', 'media'],
      ),
    ],
    const SizedBox(height: 8),
    Text(
      widget.generalMessage
          ? 'Submitting sends your message to the website contact service. Do not include passwords, bank details or sensitive personal information.'
          : 'Submitting sends these answers to the website’s contact service for this project inquiry. Only include business contact and project information. Do not include passwords, bank details, private documents or sensitive personal information. You can copy your answers instead without submitting.',
      style: Theme.of(context).textTheme.bodySmall,
    ),
  ];

  Widget _reviewValue(String value, {bool optionalEmpty = false}) =>
      SelectableText(
        value,
        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
          color: optionalEmpty
              ? Theme.of(context).colorScheme.onSurfaceVariant
              : null,
          fontWeight: optionalEmpty ? FontWeight.w400 : FontWeight.w500,
        ),
      );

  Widget _reviewSection({
    required String title,
    required int editStep,
    List<String> keys = const [],
    List<Widget> extra = const [],
    bool? hasAnswers,
  }) {
    final theme = Theme.of(context);
    final provided = hasAnswers ?? keys.any((key) => _value(key).isNotEmpty);
    final checkColor = theme.brightness == Brightness.dark
        ? const Color(0xFF75D9A2)
        : const Color(0xFF147D46);
    return Padding(
      key: ValueKey('review-section-$editStep'),
      padding: const EdgeInsets.only(bottom: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Tooltip(
                message: provided ? 'Answers provided' : 'No answers provided',
                child: Icon(
                  provided
                      ? Icons.check_circle_outline
                      : Icons.remove_circle_outline,
                  key: ValueKey('review-section-status-$editStep'),
                  color: provided
                      ? checkColor
                      : theme.colorScheme.onSurfaceVariant,
                  size: 21,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: theme.colorScheme.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              TextButton.icon(
                onPressed: _busy ? null : () => _changeStep(editStep),
                icon: const Icon(Icons.edit_outlined, size: 16),
                label: const Text('Edit'),
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          for (final key in keys) _reviewRow(key),
          ...extra,
          const Divider(height: 24),
        ],
      ),
    );
  }

  Widget _reviewRow(String key) {
    final theme = Theme.of(context);
    // Preserve a readable, already-validated phone format in the review.
    // Submission/copy still use the normalized international number.
    final value = key == 'phone' ? _answers[key]!.text.trim() : _value(key);
    final empty = value.isEmpty;
    final label = Text(
      _labels[key]!,
      style: theme.textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w700),
    );
    final answer = _reviewValue(
      empty ? 'Not provided' : value,
      optionalEmpty: empty,
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxWidth >= 520) {
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(width: constraints.maxWidth * .38, child: label),
                const SizedBox(width: 12),
                Expanded(child: answer),
              ],
            );
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [label, const SizedBox(height: 3), answer],
          );
        },
      ),
    );
  }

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
                      if (_showModeChoice)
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
                        icon: const Icon(Icons.assignment_outlined, size: 20),
                        label: const Text('Copy answers'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: colors.primary,
                          side: BorderSide(color: colors.primary),
                          backgroundColor: colors.primaryContainer.withValues(
                            alpha: .32,
                          ),
                        ),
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
                    if (_showModeChoice)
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

class _ActivityEntry {
  _ActivityEntry(this.id);

  final int id;
  final controller = TextEditingController();
}

enum _HoursMode { times, alwaysOpen, closed }

class _HoursGroup {
  _HoursGroup(this.id);

  final int id;
  final days = <int>{};
  _HoursMode mode = _HoursMode.times;
  TimeOfDay? opens;
  TimeOfDay? closes;
}
