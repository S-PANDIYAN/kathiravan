import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

const apiBase = String.fromEnvironment('API_BASE_URL');

class Workspace extends ChangeNotifier {
  Workspace({required String? uid, required bool tamil, this.token,
      String origin = apiBase, http.Client? client})
      : guest = uid == null,
        _key = uid == null ? 'guest' : 'account:$uid',
        _base = Uri.tryParse(origin),
        _client = client ?? http.Client(),
        data = {'tamil': tamil};

  static const storage = FlutterSecureStorage();
  final String _key;
  final bool guest;
  final Future<String?> Function()? token;
  final Uri? _base;
  final http.Client _client;
  Map<String, dynamic> data;
  int _revision = 0;
  bool _dirty = false, _disposed = false, _busy = false;
  int? _otherRevision;
  Map<String, dynamic>? _other;
  Future<void> _writes = Future.value();
  Timer? _retry;
  String status = '';
  bool get tamil => data['tamil'] == true;
  bool get conflict => _other != null;
  String tr(String ta, String en) => tamil ? ta : en;

  Future<void> load() async {
    final saved = await storage.read(key: _key);
    if (saved != null) {
      final snapshot = jsonDecode(saved) as Map;
      data = snapshot['data'] as Map<String, dynamic>;
      _revision = snapshot['revision'] as int;
      _dirty = snapshot['dirty'] as bool;
    }
    if (!_disposed && !guest) unawaited(sync());
  }

  void update(Map<String, dynamic> changes) {
    if (_disposed) return;
    data = {...data, ...changes};
    _dirty = !guest;
    _save();
    notifyListeners();
    if (!guest && !conflict) unawaited(sync());
  }

  // Serialize writes so an older snapshot cannot overtake a newer edit.
  void _save() {
    final value = jsonEncode({'revision': _revision, 'data': data, 'dirty': _dirty});
    _writes = _writes.then((_) => storage.write(key: _key, value: value)).catchError((Object _) {
      if (_disposed) return;
      status = tr('சாதனத்தில் சேமிக்க முடியவில்லை', 'Could not save on device');
      notifyListeners();
    });
  }

  Future<void> get flushed => _writes;

  Uri _url(String path) {
    final base = _base;
    if (base == null || base.host.isEmpty || base.userInfo.isNotEmpty ||
        !(base.scheme == 'https' || (kDebugMode && base.scheme == 'http' &&
          const ['localhost','127.0.0.1','10.0.2.2'].contains(base.host)))) {
      throw StateError('Configure an HTTPS API_BASE_URL');
    }
    return base.resolve(path);
  }

  Future<Map<String,dynamic>> getApi(String path, Map<String,String> query) async {
    final response = await _client.get(_url(path).replace(queryParameters: query))
        .timeout(const Duration(seconds: 12));
    if (response.statusCode != 200) throw StateError('Service unavailable');
    return jsonDecode(utf8.decode(response.bodyBytes)) as Map<String,dynamic>;
  }

  Future<void> sync() async {
    if (_disposed || guest || conflict || _busy) return;
    _busy = true;
    _retry?.cancel();
    status = tr('ஒத்திசைகிறது', 'Syncing');
    notifyListeners();
    try {
      final url = _url('/v1/workspace');
      final idToken = await token!().timeout(const Duration(seconds: 10));
      if (_disposed || idToken == null) throw StateError('Sign in required');
      final headers = {'Authorization':'Bearer $idToken','Content-Type':'application/json'};
      const timeout = Duration(seconds: 12);
      do {
        final snapshot = data;
        final sending = _dirty;
        final response = await (sending
          ? _client.put(url, headers:headers, body:utf8.encode(jsonEncode({'revision': _revision,'data':snapshot})))
          : _client.get(url,headers:headers)).timeout(timeout);
        if (_disposed) return;
        if (response.statusCode == 409) {
          final latest = await _client.get(url,headers:headers).timeout(timeout);
          if (latest.statusCode != 200) throw StateError('Refresh failed');
          final other = jsonDecode(utf8.decode(latest.bodyBytes));
          _otherRevision = other['revision'] as int;
          _other = other['data'] as Map<String,dynamic>;
          status = tr('இரண்டு பதிவுகளும் மாறியுள்ளன','Both copies changed');
          return;
        }
        if (response.statusCode == 413) {
          status = tr('சேமிப்பு வரம்பு மீறப்பட்டது','Cloud size limit reached');
          return;
        }
        if (response.statusCode != 200) throw StateError('Sync failed');
        final result = jsonDecode(utf8.decode(response.bodyBytes));
        // An edit during a read must still use the original revision.
        if (!sending && !identical(data,snapshot)) continue;
        _revision = result['revision'] as int;
        if (!sending && _revision > 0) data = result['data'] as Map<String,dynamic>;
        _dirty = !identical(snapshot,data) && sending;
        _save();
      } while (_dirty && !_disposed);
      status = tr('ஒத்திசைக்கப்பட்டது','Synced');
    } on Exception {
      status = tr('இணைப்பு இல்லை. மீண்டும் முயலவும்.','Offline. Retry sync.');
      if (!_disposed && _dirty) {
        _retry = Timer(const Duration(minutes: 2), sync);
      }
    } finally {
      _busy = false;
      if (!_disposed) notifyListeners();
    }
  }

  Future<void> resolveConflict({required bool useCloud}) async {
    if (!conflict || _disposed) return;
    if (useCloud) data = _other!;
    _revision = _otherRevision!;
    _other = null;
    _dirty = !useCloud;
    _save();
    notifyListeners();
    await sync();
  }

  @override
  void dispose() {
    _disposed = true;
    _retry?.cancel();
    _client.close();
    super.dispose();
  }
}
