part of 'services_page.dart';

const _portals = {
  'PM-KISAN': 'https://pmkisan.gov.in/',
  'PMFBY': 'https://pmfby.gov.in/',
  'myScheme': 'https://www.myscheme.gov.in/'
};

class _Schemes extends StatelessWidget {
  const _Schemes(this.store);
  final Workspace store;
  @override
  Widget build(BuildContext context) => ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final t = store.tr;
        final progress =
            Map<String, dynamic>.from(store.data['schemeSteps'] ?? {});
        final steps = [
          t('தகுதி, கடைசி தேதி சரிபார்த்தேன்',
              'Checked eligibility and deadline'),
          t('ஆவணங்களைத் தயார் செய்தேன்', 'Prepared documents'),
          t('விண்ணப்ப நிலையைச் சரிபார்த்தேன்', 'Checked application status')
        ];
        Widget card(String name, String detail) {
          final checks =
              List<bool>.from(progress[name] ?? [false, false, false]);
          final due = progress['$name.date'] as String?;
          void save() => store.update({'schemeSteps': progress});
          return _panel([
            _heading(name),
            Text(detail),
            _link(store, t('அரசு இணையதளம்', 'Open official portal'),
                _portals[name]!),
            for (int i = 0; i < steps.length; i++)
              CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                  title: Text(steps[i]),
                  value: checks[i],
                  onChanged: (value) {
                    checks[i] = value == true;
                    progress[name] = checks;
                    save();
                  }),
            if (due != null)
              Text(
                  '${due.compareTo(_date(DateTime.now())) <= 0 ? t('கவனிக்க வேண்டியது', 'Due') : t('நினைவூட்டல்', 'Follow up')} · $due',
                  style: const TextStyle(fontWeight: FontWeight.bold)),
            Wrap(children: [
              OutlinedButton.icon(
                  icon: const Icon(Icons.event),
                  label: Text(t('தேதி தேர்வு', 'Set follow-up date')),
                  onPressed: () async {
                    final now = DateTime.now();
                    final date = await showDatePicker(
                        context: context,
                        initialDate: now,
                        firstDate: now,
                        lastDate: DateTime(now.year + 3));
                    if (date != null && context.mounted) {
                      progress['$name.date'] = _date(date);
                      save();
                    }
                  }),
              if (due != null)
                TextButton(
                    onPressed: () {
                      progress.remove('$name.date');
                      save();
                    },
                    child: Text(t('நீக்கு', 'Clear')))
            ]),
          ]);
        }

        return _stack([
          Text(t(
              'உங்கள் சொந்தப் பட்டியல். இது அரசு விண்ணப்ப நிலை அல்ல. நினைவூட்டல்கள் செயலியில் மட்டும்.',
              'Personal checklist only, not official application status. Reminders appear in Services, not as notifications.')),
          card('PM-KISAN',
              t('விவசாயிகளுக்கான வருமான உதவி', 'Income support for farmers')),
          card(
              'PMFBY',
              t('பயிர்க் காப்பீடு. சேதம் ஏற்பட்டால் உடனே காப்பீட்டு நிறுவனத்தைத் தொடர்பு கொள்ளவும்.',
                  'Crop insurance. Contact your insurer promptly about any loss.')),
          _link(
              store,
              t('மேலும் திட்டங்கள் · myScheme', 'Explore more on myScheme'),
              _portals['myScheme']!),
        ]);
      });
}

class _Concerns extends StatefulWidget {
  const _Concerns(this.store);
  final Workspace store;
  @override
  State<_Concerns> createState() => _ConcernsState();
}

class _ConcernsState extends State<_Concerns> {
  final note = TextEditingController();
  Uint8List? photo;
  bool picking = false;
  @override
  void dispose() {
    note.dispose();
    super.dispose();
  }

  Future<void> pick() async {
    setState(() => picking = true);
    try {
      final image = await ImagePicker().pickImage(
          source: ImageSource.gallery,
          maxWidth: 1024,
          maxHeight: 1024,
          requestFullMetadata: false);
      if (image == null) return;
      if (await image.length() > 8000000) throw const FormatException();
      photo = await image.readAsBytes();
    } catch (_) {
      if (mounted) {
        _notice(
            context,
            widget.store.tr('சிறிய படத்தைத் தேர்வு செய்யவும்',
                'Cannot open image. Try a smaller photo.'));
      }
    } finally {
      if (mounted) setState(() => picking = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    final t = store.tr;
    final notes = List<dynamic>.from(store.data['cropNotes'] ?? []);
    void save() => setState(() {
          store.update({'cropNotes': notes});
        });
    return _stack([
      Text(t(
          'பயிர், பாதித்த பகுதி, அறிகுறி தொடங்கிய நாள், பரவல் ஆகியவற்றைக் குறிக்கவும். தனிப்பட்ட தகவல் வேண்டாம்.',
          'Note crop, affected parts, onset and spread. Leave out personal details.')),
      TextField(
          controller: note,
          maxLength: 240,
          minLines: 3,
          maxLines: 5,
          decoration: _input(t('கவனித்தவை', 'Observations'))),
      if (photo != null)
        Image.memory(photo!,
            height: 210,
            errorBuilder: (_, error, stack) =>
                Text(t('படத்தைக் காட்ட முடியவில்லை', 'Cannot display photo'))),
      OutlinedButton.icon(
          icon: const Icon(Icons.photo_outlined),
          label: Text(photo == null
              ? t('படத்தைப் பார்க்க', 'Preview a photo')
              : t('படத்தை நீக்கு', 'Remove preview')),
          onPressed: picking
              ? null
              : photo == null
                  ? pick
                  : () => setState(() => photo = null)),
      Text(t(
          'படம் முன்னோட்டத்திற்கு மட்டுமே. சேமிக்கப்படாது. நோய் கண்டறியும் வசதி இல்லை.',
          'Preview only. The photo is not saved with the note or analysed.')),
      FilledButton(
          onPressed: picking
              ? null
              : () {
                  if (note.text.trim().isEmpty) {
                    _notice(context,
                        t('அறிகுறியை எழுதவும்', 'Describe the concern first'));
                    return;
                  }
                  if (notes.length >= 30) {
                    _notice(
                        context,
                        t('பழைய பதிவை நீக்கவும்',
                            'Remove an old note first (30 max)'));
                    return;
                  }
                  notes.insert(0, {
                    'date': _date(DateTime.now()),
                    'text': note.text.trim()
                  });
                  note.clear();
                  photo = null;
                  save();
                },
          child: Text(t('குறிப்பைச் சேமி', 'Save note'))),
      Text(t('சிகிச்சைக்கு முன் வேளாண் அலுவலரை அணுகவும்.',
          'Consult an agriculture officer before choosing treatment.')),
      _referral(store),
      for (int i = 0; i < notes.length; i++)
        ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(notes[i]['text']),
            subtitle: Text(notes[i]['date']),
            trailing: IconButton(
                tooltip: t('நீக்கு', 'Delete'),
                icon: const Icon(Icons.delete_outline),
                onPressed: () {
                  notes.removeAt(i);
                  save();
                })),
    ]);
  }
}
