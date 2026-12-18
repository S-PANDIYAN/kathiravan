import 'package:flutter_test/flutter_test.dart';
import 'package:kathiravan/core/api_health.dart';

void main() {
  const api = String.fromEnvironment('API_BASE_URL');
  test('FastAPI can query Firestore', () async {
    expect(await checkApi(Uri.parse(api)), isTrue);
  }, skip: api.isEmpty ? 'Set API_BASE_URL to run the live check' : false);
}
