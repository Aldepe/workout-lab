import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'theme.dart';

/// Motion language shared by workout-web and workout-lab (ADR-0024).
///
/// Copied verbatim into both repos, like theme.dart. Every animation here
/// honours the system "reduce motion" setting: transitions fall back to a short
/// fade and decorative loops (float, shimmer, counters) stop.
abstract final class Motion {
  /// Fast start, long soft landing: the reference's `headline-rise` curve.
  static const rise = Cubic(0.22, 1, 0.36, 1);

  static const fast = Duration(milliseconds: 150);
  static const base = Duration(milliseconds: 350);
  static const slow = Duration(milliseconds: 600);

  /// Delay between items of a cascade.
  static const stagger = Duration(milliseconds: 50);

  /// Items beyond this index appear without a cascade (e.g. infinite scroll).
  static const maxStaggered = 10;

  static bool reduced(BuildContext context) => MediaQuery.disableAnimationsOf(context);
}

/// Cross-fade between children with a short rise; used for tab switches.
/// Give each child a distinct key.
class RiseSwitcher extends StatelessWidget {
  const RiseSwitcher({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final reduced = Motion.reduced(context);
    return AnimatedSwitcher(
      duration: reduced ? Motion.fast : Motion.base,
      switchInCurve: Motion.rise,
      switchOutCurve: Curves.easeOut,
      // The outgoing screen leaves at once: stacking both reads as a glitch.
      layoutBuilder: (current, previous) => current ?? const SizedBox.shrink(),
      transitionBuilder: (child, animation) => FadeTransition(
        opacity: animation,
        child: reduced
            ? child
            : SlideTransition(
                position: Tween(begin: const Offset(0, 0.025), end: Offset.zero).animate(animation),
                child: child,
              ),
      ),
      child: child,
    );
  }
}

/// Enters once with fade + rise, after `index × stagger`. With [animate] false
/// (or reduced motion) the child is shown as is.
class Rise extends StatefulWidget {
  const Rise({super.key, required this.child, this.index = 0, this.animate = true});

  final Widget child;
  final int index;
  final bool animate;

  @override
  State<Rise> createState() => _RiseState();
}

class _RiseState extends State<Rise> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: Motion.base,
  );
  late final Animation<double> _curve = CurvedAnimation(parent: _controller, curve: Motion.rise);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_controller.isAnimating || _controller.isCompleted) return;
    if (!widget.animate || Motion.reduced(context) || widget.index >= Motion.maxStaggered) {
      _controller.value = 1;
      return;
    }
    Future.delayed(Motion.stagger * widget.index, () {
      if (mounted) _controller.forward();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _curve,
      builder: (context, child) => Opacity(
        opacity: _curve.value,
        child: Transform.translate(offset: Offset(0, 16 * (1 - _curve.value)), child: child),
      ),
      child: widget.child,
    );
  }
}

/// A number that counts up to [value] the first time it is shown and
/// animates between values afterwards.
class CountUp extends StatelessWidget {
  const CountUp({super.key, required this.value, required this.format, this.style});

  final num value;
  final String Function(num value) format;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final style = (this.style ?? DefaultTextStyle.of(context).style).copyWith(
      fontFeatures: Tokens.tabular,
    );
    if (Motion.reduced(context)) return Text(format(value), style: style);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: value.toDouble()),
      duration: Motion.slow + Motion.base,
      curve: Motion.rise,
      builder: (context, v, _) => Text(format(value is int ? v.round() : v), style: style),
    );
  }
}

/// Counts every integer inside a label ("20 / 10", "319 ms") at once.
class CountUpText extends StatelessWidget {
  const CountUpText(this.text, {super.key, this.style});

  final String text;
  final TextStyle? style;

  static final _digits = RegExp(r'\d+');

  @override
  Widget build(BuildContext context) {
    final style = (this.style ?? DefaultTextStyle.of(context).style).copyWith(
      fontFeatures: Tokens.tabular,
    );
    if (Motion.reduced(context) || !_digits.hasMatch(text)) return Text(text, style: style);
    return TweenAnimationBuilder<double>(
      key: ValueKey(text),
      tween: Tween(begin: 0, end: 1),
      duration: Motion.slow + Motion.base,
      curve: Motion.rise,
      builder: (context, t, _) => Text(
        text.replaceAllMapped(_digits, (m) => '${(int.parse(m[0]!) * t).round()}'),
        style: style,
      ),
    );
  }
}

/// Shrinks its child a little while pressed, so a tap is felt.
class Pressable extends StatefulWidget {
  const Pressable({super.key, required this.child});

  final Widget child;

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _down = false;

  void _set(bool down) {
    if (_down != down) setState(() => _down = down);
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      onPointerDown: (_) => _set(true),
      onPointerUp: (_) => _set(false),
      onPointerCancel: (_) => _set(false),
      child: AnimatedScale(
        scale: _down && !Motion.reduced(context) ? 0.96 : 1,
        duration: Motion.fast,
        curve: Curves.easeOut,
        child: widget.child,
      ),
    );
  }
}

/// Primary pill button whose trailing arrow slides forward on hover.
class ArrowButton extends StatefulWidget {
  const ArrowButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.busy = false,
    this.icon,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool busy;
  final IconData? icon;

  @override
  State<ArrowButton> createState() => _ArrowButtonState();
}

class _ArrowButtonState extends State<ArrowButton> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final reduced = Motion.reduced(context);
    return MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: Pressable(
        child: FilledButton(
          onPressed: widget.busy ? null : widget.onPressed,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(widget.label),
              const SizedBox(width: 8),
              if (widget.busy)
                const SizedBox.square(
                  dimension: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              else
                AnimatedSlide(
                  offset: Offset(_hover && !reduced ? 0.25 : 0, 0),
                  duration: Motion.fast,
                  curve: Curves.easeOut,
                  child: Icon(widget.icon ?? _arrow, size: 18),
                ),
            ],
          ),
        ),
      ),
    );
  }

  // Each app passes its own icon (Lucide); this fallback keeps the file free of
  // icon packages so it can be copied as is.
  static const _arrow = Icons.arrow_forward_rounded;
}

/// Gentle endless bob with a slight tilt, like the reference's floating cards.
class Floating extends StatefulWidget {
  const Floating({super.key, required this.child});

  final Widget child;

  @override
  State<Floating> createState() => _FloatingState();
}

class _FloatingState extends State<Floating> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 3),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (Motion.reduced(context)) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final wave = math.sin(_controller.value * 2 * math.pi);
        return Transform.translate(
          offset: Offset(0, -3 - 3 * wave),
          child: Transform.rotate(angle: (1.5 + wave) * math.pi / 180, child: child),
        );
      },
      child: widget.child,
    );
  }
}

/// Scales in from 60 % with a small overshoot when first built.
class PopIn extends StatelessWidget {
  const PopIn({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (Motion.reduced(context)) return child;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Motion.base,
      curve: Curves.easeOutBack,
      builder: (context, t, child) => Opacity(
        opacity: t.clamp(0, 1),
        child: Transform.scale(scale: 0.6 + 0.4 * t, child: child),
      ),
      child: child,
    );
  }
}

/// Paints a light sweep across its child (skeleton placeholders).
class Shimmer extends StatefulWidget {
  const Shimmer({super.key, required this.child});

  final Widget child;

  @override
  State<Shimmer> createState() => _ShimmerState();
}

class _ShimmerState extends State<Shimmer> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1300),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (Motion.reduced(context)) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) => ShaderMask(
        blendMode: BlendMode.srcATop,
        shaderCallback: (bounds) {
          final dx = (_controller.value * 2 - 0.5) * bounds.width;
          return LinearGradient(
            colors: const [Tokens.surfaceHigh, Color(0xFF2E2E2E), Tokens.surfaceHigh],
            stops: const [0.3, 0.5, 0.7],
            transform: _Slide(dx),
          ).createShader(bounds);
        },
        child: child,
      ),
      child: widget.child,
    );
  }
}

class _Slide extends GradientTransform {
  const _Slide(this.dx);

  final double dx;

  @override
  Matrix4 transform(Rect bounds, {TextDirection? textDirection}) =>
      Matrix4.translationValues(dx - bounds.width / 2, 0, 0);
}

/// A placeholder block for skeletons; wrap a group of them in [Shimmer].
class SkeletonBox extends StatelessWidget {
  const SkeletonBox({super.key, this.width, required this.height, this.radius = 12});

  final double? width;
  final double height;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: Tokens.surfaceHigh,
        borderRadius: BorderRadius.circular(radius),
      ),
    );
  }
}

/// A check mark drawn stroke by stroke inside an accent circle.
class AnimatedCheck extends StatelessWidget {
  const AnimatedCheck({super.key, this.size = 72});

  final double size;

  @override
  Widget build(BuildContext context) {
    final reduced = Motion.reduced(context);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: reduced ? 1 : 0, end: 1),
      duration: Motion.slow,
      curve: Motion.rise,
      builder: (context, t, _) => Transform.scale(
        scale: 0.7 + 0.3 * Curves.easeOutBack.transform(t.clamp(0, 1)),
        child: Container(
          width: size,
          height: size,
          decoration: const BoxDecoration(color: Tokens.accent, shape: BoxShape.circle),
          child: CustomPaint(painter: _CheckPainter(progress: t)),
        ),
      ),
    );
  }
}

class _CheckPainter extends CustomPainter {
  const _CheckPainter({required this.progress});

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(size.width * 0.28, size.height * 0.52)
      ..lineTo(size.width * 0.44, size.height * 0.67)
      ..lineTo(size.width * 0.73, size.height * 0.36);
    final paint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * 0.08
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    for (final metric in path.computeMetrics()) {
      canvas.drawPath(metric.extractPath(0, metric.length * progress), paint);
    }
  }

  @override
  bool shouldRepaint(_CheckPainter old) => old.progress != progress;
}
