import 'dart:typed_data';

import 'package:flutter_tts/flutter_tts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:speech_to_text/speech_to_text.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/theme.dart';
import '../../core/workspace.dart';

part 'weather.dart';
part 'market.dart';
part 'tracking.dart';
part 'questions.dart';

typedef _Json = Map<String, dynamic>;

class ServicesPage extends StatelessWidget {
  const ServicesPage({super.key, required this.store});
  final Workspace store;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final t = store.tr;
        final steps = store.data['schemeSteps'] as Map?;
        final reminders = [
          for (final name in _portals.keys)
            if (steps?['$name.date'] != null) '$name · ${steps!['$name.date']}'
        ];
        Widget entry(IconData icon, String title, String hint, Widget page) =>
            ListTile(
              contentPadding: const EdgeInsets.symmetric(vertical: 6),
              leading: CircleAvatar(
                  backgroundColor: AppColors.surfaceContainerLow,
                  child: Icon(icon, color: AppColors.primary)),
              title: Text(title,
                  style: const TextStyle(fontWeight: FontWeight.w700)),
              subtitle: Text(hint),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
                  builder: (_) => Scaffold(
                      appBar: AppBar(
                          title: Text(title,
                              maxLines: 2,
                              style: const TextStyle(fontSize: 18))),
                      body: SafeArea(child: _body([page]))))),
            );
        return _body([
          _heading(t('வேளாண் சேவைகள்', 'Farm services')),
          _Weather(store),
          entry(
              Icons.storefront_outlined,
              t('சந்தை விலை', 'Market prices'),
              t('செலவு போகக் கிடைக்கும் தொகை', 'Compare returns after costs'),
              _Market(store)),
          entry(
              Icons.assignment_outlined,
              t('திட்டங்கள் மற்றும் காப்பீடு', 'Schemes & insurance'),
              reminders.isEmpty
                  ? t('அரசு இணையதளங்கள், நினைவூட்டல்கள்',
                      'Official portals and follow-ups')
                  : reminders.join('\n'),
              _Schemes(store)),
          entry(
              Icons.mic_none,
              t('கேள்வி கேளுங்கள்', 'Ask a farm question'),
              t('பேசுங்கள் அல்லது எழுதுங்கள்', 'Speak or type for guidance'),
              _Questions(store)),
          entry(
              Icons.grass,
              t('பயிர் பதிவேடு', 'Crop concerns'),
              t('அறிகுறிகள், படம் மற்றும் நிபுணர் உதவி',
                  'Note symptoms and find expert help'),
              _Concerns(store)),
        ]);
      });
}

Widget _body(List<Widget> children) => SingleChildScrollView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 40),
      child: Center(
          child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 680),
              child: _stack(children))),
    );

Widget _stack(List<Widget> children) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final child in children)
            Padding(padding: const EdgeInsets.only(bottom: 12), child: child)
        ]);
Widget _heading(String text) => Text(text,
    style: const TextStyle(
        fontFamily: 'Outfit',
        fontFamilyFallback: ['Tamil'],
        fontWeight: FontWeight.w700,
        fontSize: 21,
        color: AppColors.deepTeal));
Widget _panel(List<Widget> children) => Container(
    padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
    decoration: BoxDecoration(
        color: AppColors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(22)),
    child: _stack(children));
InputDecoration _input(String label) => InputDecoration(
    labelText: label,
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14));
String _date(DateTime value) => value.toIso8601String().substring(0, 10);
void _notice(BuildContext context, String text) =>
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

Widget _link(Workspace store, String title, String url) => Builder(
    builder: (context) => TextButton.icon(
        icon: const Icon(Icons.open_in_new, size: 18),
        label: Text(title),
        onPressed: () async {
          try {
            if (await launchUrl(Uri.parse(url),
                mode: LaunchMode.externalApplication)) {
              return;
            }
          } catch (_) {/* Show a copyable address below. */}
          if (context.mounted) {
            showDialog<void>(
                context: context,
                builder: (ctx) => AlertDialog(
                        title: Text(store.tr(
                            'திறக்க முடியவில்லை', 'Could not open link')),
                        content: SelectableText(url),
                        actions: [
                          TextButton(
                              onPressed: () => Navigator.pop(ctx),
                              child: Text(store.tr('மூடு', 'Close')))
                        ]));
          }
        }));

Widget _referral(Workspace store) => _link(
    store,
    store.tr('கிசான் அழைப்பு மையம் · 1800 180 1551',
        'Kisan Call Centre · 1800 180 1551'),
    'tel:18001801551');
