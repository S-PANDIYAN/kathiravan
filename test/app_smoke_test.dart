import 'package:flutter_test/flutter_test.dart';

import 'package:kathiravan/app/app.dart';

void main() {
  testWidgets('renders language selection entry screen', (WidgetTester tester) async {
    await tester.pumpWidget(const KathiravanApp());
    expect(find.text('கதிரவன்'), findsOneWidget);
  });
}
