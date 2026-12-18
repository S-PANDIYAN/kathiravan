import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../core/theme.dart';

class SplashPage extends StatefulWidget {
  const SplashPage({required this.child, super.key});
  final Widget child;

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage> {
  static const tractor = AssetImage('assets/images/tractor.png');
  static const fadeStart = 2.6;
  bool ready = false;
  bool skipped = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted || skipped || MediaQuery.disableAnimationsOf(context)) {
        return;
      }
      await precacheImage(tractor, context);
      if (!mounted || skipped) return;
      precacheImage(const AssetImage('assets/images/portrait.png'), context);
      setState(() => ready = true);
    });
  }

  @override
  Widget build(BuildContext context) {
    if (skipped || MediaQuery.disableAnimationsOf(context)) return widget.child;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: ready ? 3 : 0),
      duration: const Duration(seconds: 3),
      child: widget.child,
      builder: (context, seconds, next) {
        const fade = Interval(fadeStart / 3, 1, curve: Curves.easeInOut);
        return Stack(fit: StackFit.expand, children: [
          if (seconds >= fadeStart) next!,
          if (seconds < 3)
            GestureDetector(
              onTap: () => setState(() => skipped = true),
              child: Opacity(
                  opacity: 1 - fade.transform(seconds / 3),
                  child: intro(seconds)),
            ),
        ]);
      },
    );
  }

  Widget intro(double seconds) {
    final drive = (1 - math.cos(2 * math.pi * seconds / .6)) / 2;
    final progress =
        Curves.easeInOut.transform((seconds / fadeStart).clamp(0.0, 1.0));
    const grey = Color(0xff6b7280);
    final artwork = Transform.translate(
      offset: Offset(1.5 * drive, -1.2 * drive),
      child: Transform.scale(
        scale: 1 + .006 * drive,
        child: const Image(
            image: tractor,
            width: 185,
            height: 167,
            filterQuality: FilterQuality.high,
            excludeFromSemantics: true),
      ),
    );
    final branding = Column(mainAxisSize: MainAxisSize.min, children: [
      SizedBox(
          width: 288,
          height: 208,
          child: ClipRect(
            child: CustomPaint(
                foregroundPainter: _SpeedLines(seconds),
                child: Center(child: artwork)),
          )),
      const SizedBox(height: 24),
      const Text('கதிரவன்',
          style: TextStyle(
              fontFamily: 'Tamil',
              fontSize: 18,
              height: 1.4,
              color: AppColors.primary)),
      const SizedBox(height: 4),
      const Text.rich(
          TextSpan(text: 'Kathir', children: [
            TextSpan(text: 'avan.', style: TextStyle(color: Color(0xff22c55e))),
          ]),
          style: TextStyle(
              fontFamily: 'Outfit',
              fontWeight: FontWeight.w700,
              letterSpacing: -.8,
              fontSize: 32,
              height: 1.25,
              color: AppColors.primary)),
      const SizedBox(height: 12),
      const Text('உங்கள் விவசாய வழிகாட்டி',
          style: TextStyle(fontFamily: 'Tamil', fontSize: 14, color: grey)),
    ]);
    return Scaffold(
        body: Stack(alignment: Alignment.center, children: [
      Positioned.fill(
          child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 90),
              child: FittedBox(fit: BoxFit.scaleDown, child: branding))),
      Positioned(
          bottom: math.max(40.0, MediaQuery.paddingOf(context).bottom + 12),
          child: Column(children: [
            Container(
              width: 176,
              height: 4,
              alignment: Alignment.centerLeft,
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                  color: const Color(0xffd1fae5),
                  borderRadius: BorderRadius.circular(4)),
              child: Container(
                  width: 176 * (.16 + .84 * progress),
                  decoration: const BoxDecoration(
                      gradient: LinearGradient(
                          colors: [Color(0xff059669), Color(0xff34d399)]))),
            ),
            const SizedBox(height: 12),
            const Text('வயல் தயாராகிறது... • Loading...',
                style: TextStyle(fontSize: 12, color: grey)),
          ])),
    ]));
  }
}

class _SpeedLines extends CustomPainter {
  const _SpeedLines(this.seconds);
  final double seconds;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    for (final side in [-1, 1]) {
      for (var i = 0; i < 4; i++) {
        final t = (seconds / .65 + i * .25 + side * .125) % 1;
        final x = size.width / 2 + side * (86 + 62 * t);
        final y = const [40.0, 58.0, 88.0, 120.0][i] + 36 * t;
        paint.color =
            (i < 2 ? AppColors.primaryAccent : const Color(0xff94a3b8))
                .withValues(alpha: .32 * math.sin(math.pi * t));
        canvas.drawLine(
            Offset(x, y), Offset(x + side * (16 + 32 * t), y), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_SpeedLines oldDelegate) => seconds != oldDelegate.seconds;
}
