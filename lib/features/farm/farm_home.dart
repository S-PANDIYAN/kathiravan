import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../core/reminders.dart';
import '../../core/theme.dart';
import '../../core/workspace.dart';
import '../services/services_page.dart';

part 'farm_editor.dart';

typedef _Row = Map<String, dynamic>;

String _iso(DateTime date) => date.toIso8601String().split('T').first;
DateTime _today() => DateUtils.dateOnly(DateTime.now());
String _date(DateTime date, bool tamil) {
  final months = tamil
      ? 'ஜனவரி பிப்ரவரி மார்ச் ஏப்ரல் மே ஜூன் ஜூலை ஆகஸ்ட் செப்டம்பர் அக்டோபர் நவம்பர் டிசம்பர்'
      : 'January February March April May June July August September October November December';
  return '${date.day} ${months.split(' ')[date.month - 1]} ${date.year}';
}

const _heading = TextStyle(
    fontSize: 19, fontWeight: FontWeight.w800, color: AppColors.deepTeal);
const _muted = TextStyle(color: AppColors.onSurfaceVariant, height: 1.5);

class FarmHome extends StatefulWidget {
  const FarmHome({super.key, required this.store, required this.onLogout});
  final Workspace store;
  final VoidCallback onLogout;

  @override
  State<FarmHome> createState() => _FarmHomeState();
}

class _FarmHomeState extends State<FarmHome> with WidgetsBindingObserver {
  Workspace get store => widget.store;
  String tr(String ta, String en) => store.tr(ta, en);
  List<_Row> rows(String key) => [
        for (final item in store.data[key] as List? ?? const [])
          Map<String, dynamic>.from(item as Map)
      ];
  int tab = 0;
  DateTime selected = _today();
  Timer? midnight;
  bool syncing = false;
  final busy = <String>{};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    watchDate();
  }

  void watchDate() {
    midnight?.cancel();
    final now = DateTime.now();
    midnight =
        Timer(DateTime(now.year, now.month, now.day + 1).difference(now), () {
      setState(watchDate);
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) setState(watchDate);
  }

  @override
  void dispose() {
    midnight?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  void message(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  Future<bool> confirm(String title, String detail, String action) async =>
      await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
                title: Text(title),
                content: Text(detail),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: Text(tr('ரத்து', 'Cancel'))),
                  FilledButton(
                      onPressed: () => Navigator.pop(context, true),
                      child: Text(action)),
                ],
              )) ??
      false;

  Future<void> sync([bool? cloud]) async {
    if (syncing) return;
    if (cloud != null &&
        !await confirm(
            tr('எந்தப் பதிவை வைத்துக்கொள்ள வேண்டும்?',
                'Which copy should be kept?'),
            cloud
                ? tr('சாதனத்தில் உள்ள பதிவுகள் மாற்றப்படும்.',
                    'Cloud data will replace your device records.')
                : tr('மேகத்தில் உள்ள பதிவுகள் மாற்றப்படும்.',
                    'Device data will replace your cloud records.'),
            tr('தொடரவும்', 'Continue'))) {
      return;
    }
    if (!mounted || (cloud != null && !store.conflict)) return;
    setState(() => syncing = true);
    try {
      if (cloud == null) {
        await store.sync();
      } else {
        await store.resolveConflict(useCloud: cloud);
      }
    } catch (_) {
      message(tr('ஒத்திசைக்க முடியவில்லை. மீண்டும் முயலவும்.',
          'Could not sync. Try again.'));
    } finally {
      if (mounted) setState(() => syncing = false);
    }
  }

  Future<void> edit(_Kind kind,
      {_Row? item, String? fieldId, String? title}) async {
    final result = await showModalBottomSheet<_Row>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        backgroundColor: Colors.white,
        builder: (_) => _Editor(
            store: store,
            kind: kind,
            fields: rows('fields'),
            initial: item ??
                (kind == _Kind.profile
                    ? store.data
                    : {'title': title ?? '', 'fieldId': fieldId ?? ''}),
            editing: item != null,
            day: tab == 2 ? selected : _today()));
    if (!mounted || result == null) return;
    if (kind == _Kind.profile) {
      store.update(result);
      return;
    }
    final deleting = result.isEmpty;
    final field = kind == _Kind.field;
    if (deleting &&
        !await confirm(
            field
                ? tr('வயலை நீக்கவா?', 'Delete field?')
                : tr('பணியை நீக்கவா?', 'Delete task?'),
            field
                ? tr('பணிகள் நீக்கப்படாது. வயலின் இணைப்பு மட்டும் நீங்கும்.',
                    'Tasks will be kept without a field.')
                : item!['title'],
            tr('நீக்கு', 'Delete'))) {
      return;
    }
    if (!mounted) return;
    final key = field ? 'fields' : 'tasks';
    final list = rows(key);
    final id = item?['id'] as String? ??
        DateTime.now().microsecondsSinceEpoch.toString();
    final index = list.indexWhere((e) => e['id'] == id);
    if (item != null && index < 0) {
      message(
          tr('இந்தப் பதிவு இப்போது இல்லை.', 'This record no longer exists.'));
      return;
    }
    final old = index < 0 ? null : list.removeAt(index);
    final next = <String, dynamic>{
      'id': id,
      if (!field) 'done': false,
      ...?old,
      ...result
    };
    if (field) {
      if (!deleting) list.insert(index < 0 ? list.length : index, next);
      store.update({
        'fields': list,
        if (deleting)
          'tasks': [
            for (final task in rows('tasks'))
              if (task['fieldId'] == id) {...task, 'fieldId': ''} else task
          ]
      });
    } else {
      if (!rows('fields').any((f) => f['id'] == next['fieldId'])) {
        next['fieldId'] = '';
      }
      if (!deleting && (tab == 2 || next['date'] != _iso(_today()))) {
        setState(() {
          selected = DateTime.parse(next['date']);
          tab = 2;
        });
      }
      await saveTask(old, deleting ? null : next);
    }
  }

  Future<void> saveTask(_Row? old, _Row? next) async {
    final String id = (next ?? old!)['id'];
    if (!busy.add(id)) return;
    final time = next?['reminderTime'] as String?;
    final when =
        time == null ? null : DateTime.tryParse('${next!['date']}T$time');
    final schedule =
        when != null && next!['done'] != true && when.isAfter(DateTime.now());
    final cancel = old?['reminderTime'] != null;
    if (next != null && !schedule) next.remove('reminderTime');
    store.update({
      'tasks': [
        for (final task in rows('tasks'))
          if (task['id'] != id) task,
        if (next != null) next
      ]
    });
    try {
      if (cancel) await cancelReminder(id);
      if (schedule && !await scheduleReminder(id, next['title'], when)) {
        throw StateError('Reminder unavailable');
      }
    } catch (_) {
      if (!mounted) return;
      if (schedule) {
        final tasks = rows('tasks');
        for (final task in tasks) {
          if (task['id'] == id &&
              task['reminderTime'] == time &&
              task['date'] == next['date']) {
            task.remove('reminderTime');
          }
        }
        store.update({'tasks': tasks});
      }
      message(tr(
          'பணி மாற்றப்பட்டது. நினைவூட்டலை மாற்ற முடியவில்லை. அறிவிப்பு அனுமதியைச் சரிபார்க்கவும்.',
          'Task updated, but the reminder could not be updated. Check notification permissions.'));
    } finally {
      busy.remove(id);
      if (mounted && (schedule || cancel)) setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final labels = [
          tr('இன்று', 'Today'),
          tr('வயல்கள்', 'Fields'),
          tr('நாட்காட்டி', 'Calendar'),
          tr('சேவைகள்', 'Services'),
          tr('சுயவிவரம்', 'Profile')
        ];
        const icons = [
          Icons.home_outlined,
          Icons.grass,
          Icons.calendar_month_outlined,
          Icons.grid_view_rounded,
          Icons.person_outline
        ];
        final fields = rows('fields');
        final tasks = rows('tasks')
          ..sort((a, b) => '${a['date']}${a['reminderTime'] ?? '99'}${a['id']}'
              .compareTo('${b['date']}${b['reminderTime'] ?? '99'}${b['id']}'));
        final today = _today();
        final day = tab == 2 ? selected : today;
        final daily = tasks.where((t) => t['date'] == _iso(day)).toList();
        final open = daily.where((t) => t['done'] != true).length;
        final overdue = tasks
            .where((t) =>
                t['done'] != true &&
                (t['date'] as String).compareTo(_iso(today)) < 0)
            .toList();
        final names = {for (final f in fields) f['id']: f['name']};
        final String name = store.data['name'] ?? '';
        final String village = store.data['village'] ?? '';
        return Scaffold(
          appBar: AppBar(
              backgroundColor: Colors.white,
              surfaceTintColor: Colors.transparent,
              toolbarHeight: 68,
              leading: IconButton(
                  tooltip: labels[4],
                  onPressed: () => setState(() => tab = 4),
                  icon: const CircleAvatar(
                      backgroundImage:
                          AssetImage('assets/images/portrait.png'))),
              titleSpacing: 4,
              title: Text(tab == 0 ? tr('கதிரவன்', 'Kathiravan.') : labels[tab],
                  style: _heading),
              actions: [
                TextButton.icon(
                    onPressed: () => store.update({'tamil': !store.tamil}),
                    icon: const Icon(Icons.translate, size: 19),
                    label: Text(tr('English', 'தமிழ்'))),
                const SizedBox(width: 6)
              ]),
          bottomNavigationBar: NavigationBar(
              backgroundColor: Colors.white,
              elevation: 2,
              indicatorColor: AppColors.seaFoam,
              selectedIndex: tab,
              labelBehavior:
                  NavigationDestinationLabelBehavior.onlyShowSelected,
              onDestinationSelected: (i) {
                if (i == 3) {
                  Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => ServicesPage(store: store)));
                  return;
                }
                setState(() => tab = i);
              },
              destinations: [
                for (int i = 0; i < labels.length; i++)
                  NavigationDestination(
                      icon: Icon(icons[i]),
                      label: labels[i],
                      tooltip: labels[i])
              ]),
          body: SafeArea(
              top: false,
              child: Center(
                  child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 760),
                      child: ListView(
                          key: ValueKey(tab),
                          padding: const EdgeInsets.fromLTRB(18, 8, 18, 36),
                          children: [
                            if (store.guest && (tab == 0 || tab == 4))
                              Padding(
                                  padding: const EdgeInsets.only(bottom: 12),
                                  child: Text(
                                      tr('விருந்தினர் · பதிவுகள் இந்தச் சாதனத்தில் மட்டும்',
                                          'Guest · Data saved only on this device'),
                                      style: _muted)),
                            if (!store.guest && store.conflict) conflictPanel(),
                            if (tab == 0) ...[
                              Container(
                                  padding: const EdgeInsets.all(20),
                                  decoration: BoxDecoration(
                                      color: AppColors.surfaceContainerLow,
                                      borderRadius: BorderRadius.circular(26)),
                                  child: Row(children: [
                                    Expanded(
                                        flex: 3,
                                        child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(_date(today, store.tamil),
                                                  style: _muted),
                                              const SizedBox(height: 8),
                                              Text(
                                                  '${tr('வணக்கம்', 'Hello')}${name.isEmpty ? '' : ', $name'}!',
                                                  style: _heading.copyWith(
                                                      fontSize: 24)),
                                              if (village.isNotEmpty)
                                                Text(village, style: _muted),
                                              const SizedBox(height: 12),
                                              Text(
                                                  daily.isEmpty
                                                      ? tr('இன்று பணிகள் இல்லை',
                                                          'No tasks today')
                                                      : tr(
                                                          '${daily.length} பணிகளில் ${daily.length - open} முடிந்தன',
                                                          '${daily.length - open} of ${daily.length} tasks done'),
                                                  style: const TextStyle(
                                                      color: AppColors.primary,
                                                      fontWeight:
                                                          FontWeight.w700)),
                                              if (daily.isNotEmpty)
                                                Padding(
                                                    padding:
                                                        const EdgeInsets.only(
                                                            top: 10),
                                                    child:
                                                        LinearProgressIndicator(
                                                            value: 1 -
                                                                open /
                                                                    daily
                                                                        .length,
                                                            color: AppColors
                                                                .primary,
                                                            backgroundColor:
                                                                AppColors
                                                                    .seaFoam,
                                                            borderRadius:
                                                                BorderRadius
                                                                    .circular(
                                                                        8)))
                                            ])),
                                    const SizedBox(width: 8),
                                    Flexible(
                                        flex: 2,
                                        child: Image.asset(
                                            'assets/images/tractor.png',
                                            height: 126,
                                            fit: BoxFit.contain,
                                            excludeFromSemantics: true))
                                  ])),
                              if (overdue.isNotEmpty) ...[
                                section(tr('தாமதமான பணிகள்', 'Overdue')),
                                for (final task in overdue)
                                  taskTile(task, names, late: true)
                              ],
                            ],
                            if (tab == 2) ...[
                              CalendarDatePicker(
                                  key: ValueKey(selected),
                                  initialDate: selected,
                                  firstDate: DateTime(1900),
                                  lastDate: DateTime(2200, 12, 31),
                                  onDateChanged: (d) =>
                                      setState(() => selected = d)),
                              for (final f in fields)
                                if (f['sown'] == _iso(day))
                                  Text(
                                      tr('${f['name']} · ${f['crop']} விதைப்பு',
                                          '${f['name']} · ${f['crop']} sowing'),
                                      style: _heading),
                            ],
                            if (tab == 0 || tab == 2) ...[
                              section(
                                  tab == 0
                                      ? tr(
                                          'இன்றைய பணிகள்', "Today's priorities")
                                      : _date(day, store.tamil),
                                  action: tr('பணி சேர்', 'Add task'),
                                  tap: () => edit(_Kind.task)),
                              if (daily.isEmpty)
                                Text(
                                    tr('புதிய பணியைச் சேர்த்து நினைவூட்டல் அமைக்கலாம்.',
                                        'Add a task and choose a reminder time.'),
                                    style: _muted),
                              for (final done in [false, true])
                                for (final task in daily)
                                  if ((task['done'] == true) == done)
                                    taskTile(task, names),
                            ],
                            if (tab == 0 || tab == 1) ...[
                              section(tr('என் வயல்கள்', 'My fields'),
                                  action: tr('வயல் சேர்', 'Add field'),
                                  tap: () => edit(_Kind.field)),
                              if (fields.isEmpty)
                                Text(
                                    tr('பயிரின் வயதைக் காண வயலையும் விதைத்த தேதியையும் சேர்க்கவும்.',
                                        'Add your first field and sowing date to track crop age.'),
                                    style: _muted),
                              for (final field in fields)
                                fieldCard(field, today),
                            ],
                            if (tab == 4) ...[
                              ListTile(
                                  contentPadding: EdgeInsets.zero,
                                  title: Text(name.isEmpty ? labels[4] : name,
                                      style: _heading),
                                  subtitle: Text(village),
                                  trailing: const Icon(Icons.edit_outlined),
                                  onTap: () => edit(_Kind.profile)),
                              OutlinedButton(
                                  onPressed: () => edit(_Kind.profile),
                                  child: Text(tr('சுயவிவரத்தைத் திருத்து',
                                      'Edit profile'))),
                              if (!store.guest) ...[
                                section(tr('ஒத்திசைவு', 'Sync')),
                                Text(store.status, style: _muted),
                                if (!store.conflict)
                                  FilledButton.icon(
                                      onPressed: syncing ? null : () => sync(),
                                      icon: const Icon(Icons.sync),
                                      label: Text(
                                          tr('இப்போது ஒத்திசை', 'Sync now'))),
                              ],
                              const SizedBox(height: 24),
                              TextButton.icon(
                                  onPressed: widget.onLogout,
                                  icon: const Icon(Icons.logout),
                                  label: Text(tr('வெளியேறு', 'Log out')))
                            ]
                          ])))),
        );
      });

  Widget section(String text, {String? action, VoidCallback? tap}) => Padding(
      padding: const EdgeInsets.only(top: 20, bottom: 8),
      child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(text, style: _heading),
            if (action != null)
              TextButton.icon(
                  onPressed: tap,
                  icon: const Icon(Icons.add),
                  label: Text(action))
          ]));

  Widget conflictPanel() => Container(
      color: const Color(0xfffff6df),
      padding: const EdgeInsets.all(12),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(
            tr('சாதனத்திலும் மேகத்திலும் வேறு பதிவுகள் உள்ளன.',
                'Device and cloud records differ.'),
            style: _muted),
        Wrap(children: [
          TextButton(
              onPressed: syncing ? null : () => sync(false),
              child: Text(tr('சாதனப் பதிவை வை', 'Keep device'))),
          TextButton(
              onPressed: syncing ? null : () => sync(true),
              child: Text(tr('மேகப் பதிவை வை', 'Use cloud')))
        ])
      ]));

  Widget taskTile(_Row task, Map<dynamic, dynamic> names, {bool late = false}) {
    final done = task['done'] == true;
    final disabled = busy.contains(task['id']);
    final info = [
      if (late) task['date'],
      if (names[task['fieldId']] != null) names[task['fieldId']],
      if (task['reminderTime'] != null)
        '${tr('நினைவூட்டல்', 'Reminder')} ${task['reminderTime']}'
    ].join(' · ');
    return ListTile(
        contentPadding: EdgeInsets.zero,
        horizontalTitleGap: 8,
        leading: Checkbox(
            value: done,
            semanticLabel: task['title'],
            onChanged:
                disabled ? null : (v) => saveTask(task, {...task, 'done': v})),
        title: Text(task['title'],
            style: TextStyle(
                fontWeight: FontWeight.w600,
                decoration: done ? TextDecoration.lineThrough : null)),
        subtitle: info.isEmpty
            ? null
            : Text(info,
                style:
                    late ? const TextStyle(color: Color(0xff985005)) : _muted),
        trailing: const Icon(Icons.chevron_right),
        onTap: disabled ? null : () => edit(_Kind.task, item: task));
  }

  Widget fieldCard(_Row field, DateTime today) {
    final sown = DateTime.tryParse(field['sown'] ?? '');
    final age = sown == null
        ? null
        : DateTime.utc(today.year, today.month, today.day)
            .difference(DateTime.utc(sown.year, sown.month, sown.day))
            .inDays;
    final details = [field['area'], field['soil'], field['irrigation']]
        .whereType<String>()
        .where((s) => s.isNotEmpty)
        .join(' · ');
    final suggestion = age == null || age < 0
        ? tr('விதைப்புத் தேதியைச் சரிபார்', 'Review sowing date')
        : age < 14
            ? tr('முளைப்பைப் பதிவு செய்', 'Record sprouting')
            : tr('பயிர் வளர்ச்சியைப் பதிவு செய்', 'Record crop growth');
    return Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.fromLTRB(16, 8, 10, 8),
        decoration: BoxDecoration(
            border: Border.all(color: const Color(0xffdce6e2)),
            borderRadius: BorderRadius.circular(20)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            const Icon(Icons.eco_outlined, color: AppColors.primary),
            const SizedBox(width: 10),
            Expanded(
                child: Text('${field['name']} · ${field['crop']}',
                    style: _heading.copyWith(fontSize: 16))),
            IconButton(
                tooltip: tr('வயலைத் திருத்து', 'Edit field'),
                onPressed: () => edit(_Kind.field, item: field),
                icon: const Icon(Icons.edit_outlined, size: 20))
          ]),
          if (details.isNotEmpty) Text(details, style: _muted),
          if (sown != null && age != null)
            Text(
                '${tr('விதைப்பு', 'Sowing')} · ${_date(sown, store.tamil)}\n${age < 0 ? tr('இன்னும் ${-age} நாட்கள்', '${-age} days to go') : age == 0 ? tr('இன்று விதைப்பு', 'Sowing today') : tr('விதைத்து $age நாட்கள்', '$age days since sowing')}',
                style: _muted),
          TextButton.icon(
              onPressed: () =>
                  edit(_Kind.task, fieldId: field['id'], title: suggestion),
              icon: const Icon(Icons.add_alert_outlined, size: 19),
              label: Text(suggestion)),
        ]));
  }
}
