import 'package:material_ui/material_ui.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:kathiravan/app/app.dart';

void main() {
  testWidgets('tap skips the tractor animation', (tester) async {
    await tester.pumpWidget(const KathiravanApp());
    await tester.tap(find.textContaining('Loading...'));
    await tester.pump();
    expect(find.text('Welcome Back'), findsOneWidget);
    expect(find.textContaining('Loading...'), findsNothing);
  });

  testWidgets('reduced motion goes straight to login', (tester) async {
    tester.binding.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(
        tester.binding.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await tester.pumpWidget(const KathiravanApp());
    expect(find.text('Welcome Back'), findsOneWidget);
    expect(find.textContaining('Loading...'), findsNothing);
  });

  testWidgets('intro leads to login with a password visibility toggle',
      (WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(const KathiravanApp());
    expect(find.text('உங்கள் விவசாய வழிகாட்டி'), findsOneWidget);

    await tester.runAsync(() => precacheImage(
        const AssetImage('assets/images/tractor.png'),
        tester.element(find.byType(Image).first)));
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(seconds: 3));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('Welcome Back'), findsOneWidget);

    await tester.ensureVisible(find.byTooltip('Show password'));
    await tester.tap(find.byTooltip('Show password'));
    await tester.pump();
    expect(find.byTooltip('Hide password'), findsOneWidget);

  });

  testWidgets('guest field and linked task survive app recreation',
      (tester) async {
    FlutterSecureStorage.setMockInitialValues({});
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    Future<void> tap(String text) async {
      final target = find.text(text);
      await tester.ensureVisible(target);
      await tester.tap(target);
      await tester.pumpAndSettle();
    }

    Future<void> enterGuest() async {
      await tester.pumpWidget(const KathiravanApp());
      await tester.tap(find.textContaining('Loading...'));
      await tester.pump();
      expect(find.text('Welcome Back'), findsOneWidget);
      await tap('Continue as guest');
      expect(find.text('Guest · Data saved only on this device'), findsOneWidget);
    }

    const field = 'North terrace';
    const crop = 'Millet';
    const task = 'Inspect drip lines';
    await enterGuest();
    await tap('Add field');
    await tester.enterText(find.widgetWithText(TextFormField, 'Field name'), field);
    await tester.enterText(find.widgetWithText(TextFormField, 'Crop'), crop);
    await tap('Save');
    await tap('Record sprouting'); // Start a task linked to this field.
    await tester.enterText(find.widgetWithText(TextFormField, 'Task title'), task);
    await tap('Save');

    // Dispose the session and its Workspace, but retain the storage mock.
    await tester.pumpWidget(const SizedBox.shrink());
    await enterGuest();
    final taskTile = find.widgetWithText(ListTile, task);
    expect(taskTile, findsOneWidget);
    expect(find.descendant(of: taskTile, matching: find.text(field)), findsOneWidget);
    expect(find.text('$field · $crop'), findsOneWidget);
  });
}
