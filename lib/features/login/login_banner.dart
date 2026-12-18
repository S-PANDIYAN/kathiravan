import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../core/theme.dart';

class LoginBanner extends StatefulWidget {
  const LoginBanner({super.key});
  @override
  State<LoginBanner> createState() => _LoginBannerState();
}

class _LoginBannerState extends State<LoginBanner>
    with SingleTickerProviderStateMixin {
  late final pulse =
      AnimationController(vsync: this, duration: const Duration(seconds: 2));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      pulse.reset();
    } else if (pulse.isDismissed) {
      pulse.forward();
    }
  }

  @override
  void dispose() {
    pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const branding =
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text.rich(
          TextSpan(text: 'Kathira', children: [
            TextSpan(text: 'van.', style: TextStyle(color: AppColors.seaFoam))
          ]),
          style: TextStyle(
              fontSize: 34,
              fontWeight: FontWeight.w800,
              height: 1.25,
              letterSpacing: -1,
              color: Colors.white)),
      SizedBox(height: 10),
      Text('உங்கள் விவசாய வழிகாட்டி',
          style: TextStyle(
              fontFamily: 'Tamil',
              fontSize: 14,
              color: AppColors.surfaceContainerLow,
              fontWeight: FontWeight.w600)),
      SizedBox(height: 4),
      Text('Smart farming, right in your hands.',
          style: TextStyle(fontSize: 13, color: AppColors.seaFoam)),
    ]);
    final portrait = AnimatedBuilder(
      animation: pulse,
      child: const ColorFiltered(
        colorFilter: ColorFilter.matrix([
          1.08,
          0,
          0,
          0,
          -6,
          0,
          1.08,
          0,
          0,
          -6,
          0,
          0,
          1.08,
          0,
          -6,
          0,
          0,
          0,
          1,
          0
        ]),
        child: ClipOval(
            child: Image(
                image: AssetImage('assets/images/portrait.png'),
                width: 80,
                height: 80,
                filterQuality: FilterQuality.high,
                fit: BoxFit.cover,
                excludeFromSemantics: true)),
      ),
      builder: (context, child) {
        final t = Curves.easeInOut.transform(pulse.value);
        return Container(
            padding: const EdgeInsets.all(2),
            decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xff398e7e),
                boxShadow: [
                  const BoxShadow(
                      color: Colors.black26,
                      offset: Offset(0, 10),
                      blurRadius: 16),
                  BoxShadow(
                      color: AppColors.seaFoam.withValues(alpha: .35 * (1 - t)),
                      spreadRadius: 6 * t),
                ]),
            child: child);
      },
    );
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: const BoxDecoration(
          borderRadius: BorderRadius.vertical(bottom: Radius.circular(32)),
          gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              stops: [
                0,
                .48,
                1
              ],
              colors: [
                AppColors.deepTeal,
                AppColors.primaryContainer,
                AppColors.primaryLight
              ])),
      child: CustomPaint(
          painter: const _Contours(),
          child: Padding(
            padding: EdgeInsets.fromLTRB(24,
                math.max(56.0, MediaQuery.paddingOf(context).top + 8), 24, 40),
            child: Row(children: [
              const Expanded(
                  child: FittedBox(
                      alignment: Alignment.centerLeft,
                      fit: BoxFit.scaleDown,
                      child: branding)),
              const SizedBox(width: 12),
              portrait
            ]),
          )),
    );
  }
}

class _Contours extends CustomPainter {
  const _Contours();
  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 430, size.height / 220);
    final pen = Paint()
      ..style = PaintingStyle.stroke
      ..color = const Color(0x33a0d0c6)
      ..strokeWidth = 1;
    const center = Offset(370, 30);
    canvas.drawCircle(center, 110, pen);
    canvas.drawCircle(center, 46, pen);
    for (var i = 0; i < 49; i++) {
      canvas.drawArc(Rect.fromCircle(center: center, radius: 78),
          i * 2 * math.pi / 49, .05, false, pen);
    }
    canvas.drawPath(
        Path()
          ..moveTo(-20, 185)
          ..cubicTo(80, 140, 180, 215, 290, 160)
          ..cubicTo(350, 130, 400, 145, 450, 120)
          ..moveTo(-20, 205)
          ..cubicTo(95, 160, 195, 230, 310, 175)
          ..cubicTo(365, 148, 410, 160, 450, 140),
        pen);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_Contours oldDelegate) => false;
}
