import 'package:flutter/widgets.dart';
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

  testWidgets('intro leads to login and guest access stays on the same page',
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

    await tester.ensureVisible(find.text('Log In / உள்நுழைக'));
    await tester.tap(find.text('Log In / உள்நுழைக'));
    await tester.pump();
    expect(
      find.text('Enter a 10-digit mobile number or email'),
      findsOneWidget,
    );
    expect(find.text('Enter your password'), findsOneWidget);

    await tester.tap(find.byTooltip('Show password'));
    await tester.pump();
    expect(find.byTooltip('Hide password'), findsOneWidget);

    await tester.ensureVisible(find.text('Continue as guest'));
    await tester.tap(find.text('Continue as guest'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Guest access is not available yet.'), findsOneWidget);
    expect(find.text('Welcome Back'), findsOneWidget);
  });
}
