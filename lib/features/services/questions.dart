part of 'services_page.dart';

String _guidance(String question, Workspace store) {
  final t = store.tr;
  bool has(String words) =>
      RegExp(words, caseSensitive: false).hasMatch(question);
  if (has(
      'spray|dose|pesticide|fertili|pest|disease|yellow|spot|wilt|insect|பூச்சி|மருந்து|உரம்|தெளி|நோய்|மஞ்சள்|புள்ளி|வாட')) {
    return t(
        'பயிர், வயது, அறிகுறிகள், பரவலைப் பதிவு செய்யுங்கள். காரணத்தை உறுதி செய்ய வேளாண் அலுவலரை அணுகவும். இந்தப் பதிலின் அடிப்படையில் மருந்து அல்லது உரம் பயன்படுத்த வேண்டாம்.',
        'Log crop age, symptoms and spread in Crop concerns. Ask an agriculture officer to confirm the cause. Do not choose a chemical or dose from this guidance.');
  }
  if (has('rain|weather|water|irrigat|மழை|வானிலை|நீர்|பாசன')) {
    return t(
        'வானிலையில் ஊர், தேதி, மழை வாய்ப்பு மற்றும் மழை அளவைப் பாருங்கள். பாசன முடிவுக்கு வயல் ஈரப்பதம், பயிரின் வளர்ச்சி நிலையையும் சரிபார்க்கவும்.',
        'Check the matched town, date, rain chance and amount in the forecast. Check actual soil moisture and crop stage before making irrigation decisions.');
  }
  if (has('insurance|scheme|pmfby|kisan|loss|காப்பீ|திட்ட|இழப்')) {
    return t(
        'திட்டங்கள் பகுதியில் அரசு இணையதளத்தில் தகுதி, கடைசி தேதியை உறுதி செய்யுங்கள். சேதத்தை தேதியுடன் பதிவு செய்து காப்பீட்டு நிறுவனத்திடம் உடனே தெரிவிக்கவும்.',
        'Check eligibility and deadlines on the official portal under Schemes. For a crop loss, document the date and contact your insurer immediately.');
  }
  if (has('price|sell|market|mandi|விலை|சந்தை|விற்')) {
    return t(
        'ஒரே தரம் மற்றும் அளவிற்கு விலைகளைப் பெறுங்கள். சந்தை விலையில் போக்குவரத்து, கமிஷன் கழித்த தொகைகளை ஒப்பிடுங்கள்.',
        'Get quotes for the same grade and weight. Use Market prices to compare the amounts left after transport and commission.');
  }
  return t(
      'இதற்கு உறுதியான பதில் இல்லை. பயிர், வளர்ச்சி நிலை, அறிகுறிகளைக் குறித்து வேளாண் அலுவலர் அல்லது கிசான் மையத்தை அணுகவும்.',
      'I cannot answer that reliably. Note the crop, growth stage and observations, then ask an agriculture officer or the Kisan Call Centre.');
}

class _Questions extends StatefulWidget {
  const _Questions(this.store);
  final Workspace store;
  @override
  State<_Questions> createState() => _QuestionsState();
}

class _QuestionsState extends State<_Questions> {
  final question = TextEditingController();
  final speech = SpeechToText();
  final tts = FlutterTts();
  String? answer;
  bool listening = false;
  String get locale => widget.store.tamil ? 'ta-IN' : 'en-IN';

  @override
  void dispose() {
    speech.errorListener = null;
    speech.statusListener = null;
    speech.cancel();
    tts.stop();
    question.dispose();
    super.dispose();
  }

  void unavailable() {
    if (!mounted) return;
    setState(() => listening = false);
    _notice(
        context,
        widget.store.tr(
            'குரல் வசதி கிடைக்கவில்லை. மொழி மற்றும் அனுமதிகளைச் சரிபார்க்கவும்.',
            'Voice unavailable. Check permissions and installed languages.'));
  }

  Future<void> listen() async {
    try {
      if (listening) {
        await speech.stop();
        if (mounted) setState(() => listening = false);
        return;
      }
      await tts.stop();
      if (!mounted) return;
      if (!await speech.initialize()) {
        unavailable();
        return;
      }
      if (!mounted) return;
      speech.errorListener = (_) => unavailable();
      speech.statusListener = (status) {
        if (mounted) setState(() => listening = status == 'listening');
      };
      final available = await speech.locales();
      if (!mounted) return;
      final id = available.map((l) => l.localeId).firstWhere((id) =>
          id.replaceAll('_', '-').toLowerCase() == locale.toLowerCase());
      await speech.listen(
          listenOptions: SpeechListenOptions(
              onDevice: true,
              localeId: id,
              cancelOnError: true,
              listenFor: const Duration(seconds: 25)),
          onResult: (result) {
            if (!mounted) return;
            question.text = result.recognizedWords;
            setState(() => answer = null);
          });
    } catch (_) {
      unavailable();
    }
  }

  Future<void> read() async {
    try {
      final text = answer;
      if (text == null) return;
      await tts.stop();
      if (await tts.isLanguageAvailable(locale) != true) {
        unavailable();
        return;
      }
      await tts.setLanguage(locale);
      if (mounted && await tts.speak(text) != 1) unavailable();
    } catch (_) {
      unavailable();
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.store.tr;
    return _stack([
      Text(t(
          'மழை, சந்தை, காப்பீடு அல்லது பயிர் பற்றி கேளுங்கள். விதிகளின் அடிப்படையில் பொதுவான வழிகாட்டுதல் மட்டும். தனிப்பட்ட தகவல் வேண்டாம்.',
          'Ask about rain, markets, insurance or crop concerns. Rule-based guidance only. Leave out personal information.')),
      TextField(
          controller: question,
          minLines: 2,
          maxLines: 5,
          maxLength: 300,
          onChanged: (_) => setState(() => answer = null),
          decoration: _input(t('உங்கள் கேள்வி', 'Your question'))),
      Wrap(spacing: 12, runSpacing: 8, children: [
        OutlinedButton.icon(
            onPressed: listen,
            icon: Icon(listening ? Icons.stop : Icons.mic_none),
            label: Text(listening
                ? t('நிறுத்து', 'Stop')
                : t('தமிழில் பேசவும்', 'Speak English'))),
        FilledButton(
            onPressed: listening
                ? null
                : () {
                    if (question.text.trim().isEmpty) {
                      _notice(
                          context, t('கேள்வியை எழுதவும்', 'Enter a question'));
                      return;
                    }
                    setState(
                        () => answer = _guidance(question.text, widget.store));
                  },
            child: Text(t('வழிகாட்டுதல்', 'Get guidance'))),
      ]),
      if (answer != null)
        _panel([
          Text(answer!),
          TextButton.icon(
              onPressed: read,
              icon: const Icon(Icons.volume_up_outlined),
              label: Text(t('கேளுங்கள்', 'Read aloud')))
        ]),
      _referral(widget.store),
    ]);
  }
}
