part of 'services_page.dart';

class _Market extends StatefulWidget {
  const _Market(this.store);
  final Workspace store;
  @override
  State<_Market> createState() => _MarketState();
}

class _MarketState extends State<_Market> {
  final state = TextEditingController(),
      crop = TextEditingController(),
      market = TextEditingController(),
      price = TextEditingController(),
      cost = TextEditingController();
  final offers = <({String name, double price, double cost})>[];
  double? quantity;
  bool loading = false;
  String? message;
  List quotes = [];

  @override
  void dispose() {
    for (final c in [state, crop, market, price, cost]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> search() async {
    final t = widget.store.tr;
    if (state.text.trim().length < 2 || crop.text.trim().length < 2) {
      _notice(
          context, t('மாநிலம், விளைபொருள் தேவை', 'Enter state and commodity'));
      return;
    }
    setState(() {
      loading = true;
      quotes = [];
      message = null;
    });
    try {
      final data = await widget.store.getApi('/advisory/markets',
          {'state': state.text.trim(), 'commodity': crop.text.trim()});
      quotes = data['quotes'] as List;
      if (data['configured'] == false) {
        message = t('சேவையகத்தில் API சாவி இல்லை. விலையை உள்ளிடவும்.',
            'No server API key. Enter prices manually.');
      } else if (quotes.isEmpty) {
        message = t('பொருந்தும் விலைகள் இல்லை', 'No matching prices');
      }
    } catch (_) {
      message = t('சந்தைத் தகவல் கிடைக்கவில்லை', 'Market feed unavailable');
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  double? amount(String text, {bool zero = false}) {
    if (!RegExp(r'^\d{1,9}(\.\d{1,3})?$').hasMatch(text.trim())) return null;
    final value = double.parse(text.trim());
    return zero || value > 0 ? value : null;
  }

  void add() {
    final p = amount(price.text), c = amount(cost.text, zero: true);
    if (market.text.trim().isEmpty ||
        p == null ||
        c == null ||
        quantity == null) {
      _notice(
          context,
          widget.store.tr(
              'அளவு, சந்தை, விலை மற்றும் செலவைச் சரிபார்க்கவும். செலவு இல்லையெனில் 0.',
              'Check load, market, price and costs. Enter 0 for no costs.'));
      return;
    }
    setState(() {
      offers.add((name: market.text.trim(), price: p, cost: c));
      market.clear();
      price.clear();
      cost.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.store.tr;
    final load = quantity;
    final ranked = [
      if (load != null)
        for (final o in offers) (offer: o, net: o.price * load - o.cost)
    ]..sort((a, b) => b.net.compareTo(a.net));
    const decimal = TextInputType.numberWithOptions(decimal: true);
    return _stack([
      Text(t(
          'ஒரே விளைபொருள், தரம் மற்றும் அளவிற்கு ஒப்பிடவும். 1 குவிண்டால் = 100 கிலோ.',
          'Use one commodity and grade for all offers. 1 quintal = 100 kg.')),
      TextField(
          decoration: _input(t('மொத்த அளவு (குவிண்டால்)', 'Load (quintals)')),
          keyboardType: decimal,
          onChanged: (s) => setState(() => quantity = amount(s))),
      ExpansionTile(
          tilePadding: EdgeInsets.zero,
          title: Text(t('அக்மார்க்நெட் விலைகள்', 'Look up AGMARKNET prices')),
          children: [
            _stack([
              Text(t(
                  'ஆங்கிலத்தில் தேடவும். தேதி, ரகம் மற்றும் விலையை சந்தையில் உறுதி செய்யவும்.',
                  'Search in English. Check date and variety. Modal prices are not guaranteed offers.')),
              for (final entry in [
                (state, t('மாநிலம்', 'State')),
                (crop, t('விளைபொருள்', 'Commodity'))
              ])
                TextField(
                    controller: entry.$1,
                    enabled: !loading,
                    decoration: _input(entry.$2),
                    onChanged: (_) => setState(() {
                          quotes = [];
                          message = null;
                        })),
              OutlinedButton(
                  onPressed: loading ? null : search,
                  child: Text(loading
                      ? t('தேடுகிறது…', 'Searching…')
                      : t('விலை தேடு', 'Find prices'))),
              if (message != null) Text(message!),
              if (quotes.isNotEmpty)
                SizedBox(
                    height: 220,
                    child: ListView.builder(
                        primary: false,
                        itemCount: quotes.length,
                        itemBuilder: (context, i) {
                          final q = quotes[i];
                          return ListTile(
                              contentPadding: EdgeInsets.zero,
                              title: Text('${q['market']} · ₹${q['price']}/q'),
                              subtitle: Text(
                                  '${q['district']} · ${q['variety']} · ${q['date']}'),
                              trailing: const Icon(Icons.south),
                              onTap: () {
                                market.text =
                                    '${q['market']} · ${crop.text.trim()} · ${q['variety']} · ${q['date']}';
                                price.text = '${q['price']}';
                                cost.clear();
                                _notice(
                                    context,
                                    t('விலை சேர்க்கப்பட்டது. செலவை உள்ளிடவும்.',
                                        'Price filled below. Enter costs.'));
                              });
                        })),
              _link(widget.store, 'AGMARKNET · data.gov.in',
                  'https://www.data.gov.in/resource/current-daily-price-various-commodities-various-markets-mandi'),
            ])
          ]),
      _panel([
        TextField(
            controller: market,
            decoration:
                _input(t('சந்தை அல்லது வாங்குபவர்', 'Market or buyer'))),
        TextField(
            controller: price,
            keyboardType: decimal,
            decoration:
                _input(t('விலை (₹ / குவிண்டால்)', 'Price (₹ / quintal)'))),
        TextField(
            controller: cost,
            keyboardType: decimal,
            decoration: _input(t('மொத்தச் செலவு (₹)', 'Total costs (₹)'))),
        Text(t('போக்குவரத்து, கமிஷன், ஏற்றுக் கூலி உள்ளிட்ட செலவுகள்.',
            'Include transport, commission and handling for the entire load.')),
        FilledButton.icon(
            onPressed: add,
            icon: const Icon(Icons.add),
            label: Text(t('விலை சேர்க்கவும்', 'Add offer'))),
      ]),
      if (offers.isNotEmpty) _heading(t('நிகரத் தொகை', 'Net proceeds')),
      if (offers.isNotEmpty && load == null)
        Text(t('அளவை உள்ளிடவும்', 'Enter a positive load')),
      for (final r in ranked)
        ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text('${r.offer.name} · ₹${r.net.toStringAsFixed(2)}'),
            subtitle: Text('₹${r.offer.price} × $load − ₹${r.offer.cost}'),
            trailing: IconButton(
                tooltip: t('நீக்கு', 'Remove'),
                icon: const Icon(Icons.close),
                onPressed: () => setState(() => offers.remove(r.offer)))),
    ]);
  }
}
