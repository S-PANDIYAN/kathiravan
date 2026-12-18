part of 'services_page.dart';

class _Weather extends StatefulWidget {
  const _Weather(this.store);
  final Workspace store;
  @override
  State<_Weather> createState() => _WeatherState();
}

class _WeatherState extends State<_Weather> {
  late final place = TextEditingController(
      text: widget.store.data['forecastTown'] ??
          widget.store.data['village'] ??
          '');
  bool busy = false;
  bool failed = false;
  String? error;
  _Json? fresh;

  @override
  void dispose() {
    place.dispose();
    super.dispose();
  }

  Future<void> load() async {
    final town = place.text.trim();
    final store = widget.store;
    if (town.length < 2) {
      setState(() =>
          error = store.tr('நகரின் பெயரை உள்ளிடவும்', 'Enter a town name'));
      return;
    }
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final data = await store.getApi('/advisory/weather', {'place': town});
      if (!mounted) return;
      if (data['days'] is! List ||
          data['place'] is! String ||
          DateTime.tryParse('${data['fetched']}') == null) {
        throw const FormatException();
      }
      store.update({'forecastTown': town, 'forecastCache': data});
      fresh = data;
      failed = false;
    } catch (_) {
      if (!mounted) return;
      failed = true;
      error = store.tr(
          'தகவல் கிடைக்கவில்லை. இணைய இணைப்பைச் சரிபார்க்கவும் அல்லது அருகிலுள்ள நகரை முயலவும்.',
          'No update. Check your connection or try a nearby town.');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    final t = store.tr;
    final data = store.data['forecastCache'] as _Json?;
    final time = DateTime.tryParse('${data?['fetched']}')?.toLocal();
    final today = _date(
        DateTime.now().toUtc().add(const Duration(hours: 5, minutes: 30)));
    final show = data != null &&
        time != null &&
        DateTime.now().difference(time) < const Duration(hours: 24) &&
        store.data['forecastTown'] == place.text.trim();
    return _panel([
      _heading(t('ஐந்து நாள் வானிலை', 'Five-day forecast')),
      Text(t('இந்திய நகரின் பெயர் மட்டும் Open-Meteo தேடலுக்கு அனுப்பப்படும்.',
          'Enter an Indian town for Open-Meteo lookup. Check the matched district.')),
      TextField(
          controller: place,
          enabled: !busy,
          maxLength: 80,
          decoration: _input(t('நகரம்', 'Town')).copyWith(counterText: ''),
          onSubmitted: (_) => load(),
          onChanged: (_) => setState(() {
                error = null;
                failed = false;
              })),
      FilledButton.icon(
          onPressed: busy ? null : load,
          icon: const Icon(Icons.cloud_outlined),
          label: Text(busy
              ? t('தேடுகிறது…', 'Looking up…')
              : t('வானிலை பெறுக', 'Get forecast'))),
      if (error != null)
        Text(error!,
            style: TextStyle(color: Theme.of(context).colorScheme.error)),
      if (show) ...[
        Text('${data['place']} · IST',
            style: const TextStyle(fontWeight: FontWeight.bold)),
        Text(
            '${failed || fresh != data || data['stale'] == true ? t('சேமித்த கணிப்பு', 'Saved forecast') : t('பெற்ற நேரம்', 'Retrieved')} · ${time.toString().substring(0, 16)} ${time.timeZoneName}'),
        Text(t('தேதி · குறைந்த / அதிக வெப்பம் · மழை வாய்ப்பு / அளவு',
            'Date · Low / high · Rain chance / total')),
        for (final day in data['days'])
          if ((day['date'] as String).compareTo(today) >= 0)
            Wrap(alignment: WrapAlignment.spaceBetween, spacing: 10, children: [
              Text(day['date']),
              Text('${day['low']}° / ${day['high']}°C'),
              Text(
                  '${day['chance'] == null ? '–' : '${day['chance'].round()}%'} · ${day['mm']} mm')
            ]),
      ],
      _link(store, 'Open-Meteo · GeoNames', 'https://open-meteo.com/'),
    ]);
  }
}
