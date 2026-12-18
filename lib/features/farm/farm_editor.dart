part of 'farm_home.dart';

enum _Kind { profile, field, task }

class _Editor extends StatefulWidget {
  const _Editor(
      {required this.store,
      required this.kind,
      required this.initial,
      required this.fields,
      required this.editing,
      required this.day});
  final Workspace store;
  final _Kind kind;
  final _Row initial;
  final List<_Row> fields;
  final bool editing;
  final DateTime day;

  @override
  State<_Editor> createState() => _EditorState();
}

class _EditorState extends State<_Editor> {
  final form = GlobalKey<FormState>();
  final values = <String, dynamic>{};
  String tr(String ta, String en) => widget.store.tr(ta, en);
  bool get task => widget.kind == _Kind.task;
  String get dateKey => task ? 'date' : 'sown';
  late DateTime day =
      DateTime.tryParse(widget.initial[dateKey] ?? '') ?? widget.day;
  late String fieldId =
      widget.fields.any((f) => f['id'] == widget.initial['fieldId'])
          ? widget.initial['fieldId']
          : '';
  late String? time = widget.initial['reminderTime'];
  String? error;

  void submit() {
    if (!form.currentState!.validate()) return;
    form.currentState!.save();
    if (widget.kind != _Kind.profile) values[dateKey] = _iso(day);
    if (task) {
      if (time != null &&
          !DateTime.parse('${_iso(day)}T$time').isAfter(DateTime.now())) {
        setState(() => error = tr('வரவிருக்கும் நேரத்தைத் தேர்ந்தெடுக்கவும்.',
            'Choose a future date and time.'));
        return;
      }
      values['reminderTime'] = time;
      values['fieldId'] = fieldId;
    }
    Navigator.pop(context, values);
  }

  Future<void> pickDate() async {
    final date = await showDatePicker(
        context: context,
        initialDate: day,
        firstDate: DateTime(1900),
        lastDate: DateTime(2200, 12, 31));
    if (mounted && date != null) {
      setState(() {
        day = date;
        error = null;
      });
    }
  }

  Future<void> pickTime() async {
    final chosen = await showTimePicker(
        context: context,
        initialTime: TimeOfDay.fromDateTime(time == null
            ? DateTime.now().add(const Duration(hours: 1))
            : DateTime.parse('${_iso(day)}T$time')));
    if (mounted && chosen != null) {
      setState(() {
        time =
            '${chosen.hour.toString().padLeft(2, '0')}:${chosen.minute.toString().padLeft(2, '0')}';
        error = null;
      });
    }
  }

  InputDecoration decoration(String label) => InputDecoration(
      labelText: label,
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16));

  Widget input(String key, String label, {bool optional = false}) => Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: TextFormField(
        initialValue: widget.initial[key] ?? '',
        textCapitalization: TextCapitalization.sentences,
        textInputAction: TextInputAction.next,
        decoration: decoration(label),
        validator: (v) => !optional && (v ?? '').trim().isEmpty
            ? tr('நிரப்பவும்', 'Required')
            : null,
        onSaved: (v) => values[key] = v!.trim(),
      ));

  @override
  Widget build(BuildContext context) {
    final title = switch (widget.kind) {
      _Kind.profile => tr('சுயவிவரத்தைத் திருத்து', 'Edit profile'),
      _Kind.field => widget.editing
          ? tr('வயலைத் திருத்து', 'Edit field')
          : tr('வயல் சேர்', 'Add field'),
      _Kind.task => widget.editing
          ? tr('பணியைத் திருத்து', 'Edit task')
          : tr('பணி சேர்', 'Add task'),
    };
    return SafeArea(
        top: false,
        child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
                20, 12, 20, 20 + MediaQuery.viewInsetsOf(context).bottom),
            child: Form(
                key: form,
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(children: [
                        Expanded(child: Text(title, style: _heading)),
                        IconButton(
                            tooltip: tr('மூடு', 'Close'),
                            onPressed: () => Navigator.pop(context),
                            icon: const Icon(Icons.close))
                      ]),
                      const SizedBox(height: 14),
                      if (widget.kind == _Kind.profile) ...[
                        input('name', tr('பெயர்', 'Name')),
                        input('village', tr('கிராமம்', 'Village'),
                            optional: true),
                      ] else ...[
                        if (task) ...[
                          input('title', tr('பணி', 'Task title')),
                          if (widget.fields.isNotEmpty)
                            DropdownButtonFormField<String>(
                                initialValue: fieldId,
                                isExpanded: true,
                                decoration: decoration(tr('வயல்', 'Field')),
                                items: [
                                  DropdownMenuItem(
                                      value: '',
                                      child:
                                          Text(tr('பொதுப் பணி', 'No field'))),
                                  for (final f in widget.fields)
                                    DropdownMenuItem<String>(
                                        value: f['id'],
                                        child: Text(
                                            '${f['name']} · ${f['crop']}',
                                            overflow: TextOverflow.ellipsis))
                                ],
                                onChanged: (v) =>
                                    setState(() => fieldId = v ?? '')),
                        ] else ...[
                          input('name', tr('வயலின் பெயர்', 'Field name')),
                          input('crop', tr('பயிர்', 'Crop')),
                          input('area',
                              tr('பரப்பளவு (அலகுடன்)', 'Area (include unit)'),
                              optional: true),
                          input('soil', tr('மண் வகை', 'Soil type'),
                              optional: true),
                          input('irrigation', tr('பாசன முறை', 'Irrigation'),
                              optional: true),
                        ],
                        ListTile(
                            leading: const Icon(Icons.calendar_today_outlined),
                            title: Text(task
                                ? tr('தேதி', 'Date')
                                : tr('விதைத்த தேதி', 'Sowing date')),
                            subtitle: Text(_date(day, widget.store.tamil)),
                            onTap: pickDate),
                        if (task && widget.initial['done'] != true)
                          ListTile(
                              leading: const Icon(Icons.alarm),
                              title: Text(
                                  tr('நினைவூட்டல் நேரம்', 'Reminder time')),
                              subtitle: Text(time ?? tr('இல்லை', 'None')),
                              onTap: pickTime,
                              trailing: time == null
                                  ? null
                                  : IconButton(
                                      tooltip: tr('நினைவூட்டலை நீக்கு',
                                          'Remove reminder'),
                                      onPressed: () => setState(() {
                                            time = null;
                                            error = null;
                                          }),
                                      icon: const Icon(Icons.close))),
                        if (error != null)
                          Text(error!,
                              style: TextStyle(
                                  color: Theme.of(context).colorScheme.error)),
                      ],
                      const SizedBox(height: 12),
                      FilledButton(
                          style: FilledButton.styleFrom(
                              minimumSize: const Size(0, 50)),
                          onPressed: submit,
                          child: Text(tr('சேமி', 'Save'))),
                      if (widget.editing)
                        TextButton(
                            onPressed: () =>
                                Navigator.pop(context, <String, dynamic>{}),
                            child: Text(tr('நீக்கு', 'Delete'),
                                style: TextStyle(
                                    color:
                                        Theme.of(context).colorScheme.error))),
                    ]))));
  }
}
