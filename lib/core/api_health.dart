import 'dart:convert';
import 'dart:io';

/// Development probe only. No credentials or farmer data are sent.
Future<bool> checkApi(Uri origin) async {
  final client = HttpClient()..connectionTimeout = const Duration(seconds: 3);
  try {
    final request = await client.getUrl(origin.resolve('/ready'));
    final response = await request.close().timeout(const Duration(seconds: 5));
    if (response.statusCode != HttpStatus.ok) return false;
    final body = await response.transform(utf8.decoder).join().timeout(
          const Duration(seconds: 3),
        );
    final data = jsonDecode(body);
    return data is Map &&
        data['status'] == 'ok' &&
        data['database'] == 'connected';
  } on Exception {
    return false;
  } finally {
    client.close(force: true);
  }
}
