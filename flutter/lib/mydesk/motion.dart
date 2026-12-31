import 'package:flutter/material.dart';

/// Zero when the phone is set to reduce motion, so every animation simply lands.
Duration dkTime(BuildContext context, int ms) =>
    MediaQuery.maybeDisableAnimationsOf(context) == true
        ? Duration.zero
        : Duration(milliseconds: ms);

/// Fades and lifts its child into place once. [order] staggers neighbours.
class DkAppear extends StatelessWidget {
  const DkAppear({Key? key, this.order = 0, required this.child})
      : super(key: key);
  final int order;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final wait = order.clamp(0, 6) * 45;
    final total = 260 + wait;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: dkTime(context, total),
      curve: Interval(wait / total, 1, curve: Curves.easeOutCubic),
      child: child,
      builder: (_, t, child) => Opacity(
          opacity: t,
          child: Transform.translate(
              offset: Offset(0, 14 * (1 - t)), child: child)),
    );
  }
}

/// A status dot. Going online it sends out three rings and then rests, to save the battery.
class DkDot extends StatefulWidget {
  const DkDot({Key? key, required this.on, required this.color})
      : super(key: key);
  final bool on;
  final Color color;

  @override
  State<DkDot> createState() => _DkDotState();
}

class _DkDotState extends State<DkDot> with SingleTickerProviderStateMixin {
  late final _ring = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 3600));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (widget.on && !_ring.isAnimating && _ring.value == 0) _play();
  }

  @override
  void didUpdateWidget(DkDot old) {
    super.didUpdateWidget(old);
    if (widget.on && !old.on) _play();
  }

  void _play() {
    if (MediaQuery.maybeDisableAnimationsOf(context) != true) {
      _ring.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _ring.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SizedBox(
        width: 10,
        height: 10,
        child: CustomPaint(painter: _DotPainter(_ring, widget.color)),
      );
}

class _DotPainter extends CustomPainter {
  _DotPainter(this.ring, this.color) : super(repaint: ring);
  final Animation<double> ring;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final at = size.center(Offset.zero);
    if (ring.isAnimating) {
      final t = (ring.value * 3) % 1;
      canvas.drawCircle(
          at, 5 + 9 * t, Paint()..color = color.withOpacity(0.35 * (1 - t)));
    }
    canvas.drawCircle(at, 5, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_DotPainter old) => old.color != color;
}

/// AnimatedSize cannot run in zero time, so with reduced motion the child is shown as it is.
class DkSize extends StatelessWidget {
  const DkSize({Key? key, required this.alignment, required this.child})
      : super(key: key);
  final Alignment alignment;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final time = dkTime(context, 200);
    if (time == Duration.zero) return child;
    return AnimatedSize(
        duration: time,
        curve: Curves.easeOutCubic,
        alignment: alignment,
        child: child);
  }
}
