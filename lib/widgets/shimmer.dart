import 'package:flutter/material.dart';
import 'package:retur/theme.dart';

class Shimmer extends StatefulWidget {
  const Shimmer({super.key, required this.child});

  final Widget child;

  static ShimmerState? of(BuildContext context) =>
      context.findAncestorStateOfType<ShimmerState>();

  @override
  ShimmerState createState() => ShimmerState();
}

class ShimmerState extends State<Shimmer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller =
      AnimationController.unbounded(vsync: this)
        ..repeat(min: -0.6, max: 1.6, period: const Duration(milliseconds: 1500));

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Listenable get changes => _controller;

  bool get isSized =>
      (context.findRenderObject() as RenderBox?)?.hasSize ?? false;

  Size get size => (context.findRenderObject() as RenderBox).size;

  Offset offsetOf(RenderBox descendant) => descendant.localToGlobal(
      Offset.zero,
      ancestor: context.findRenderObject() as RenderBox);

  LinearGradient gradient(Color base) => sheenGradient(base, _controller.value);

  @override
  Widget build(BuildContext context) => widget.child;
}

LinearGradient sheenGradient(Color base, double slide, {double intensity = 0.1}) =>
    LinearGradient(
      colors: [base, Color.lerp(base, Colors.white, intensity)!, base],
      stops: const [0.3, 0.5, 0.7],
      begin: const Alignment(-1, -0.4),
      end: const Alignment(1, 0.4),
      transform: _SlideTransform(slide),
    );

class _SlideTransform extends GradientTransform {
  const _SlideTransform(this.slide);

  final double slide;

  @override
  Matrix4? transform(Rect bounds, {TextDirection? textDirection}) =>
      Matrix4.translationValues(bounds.width * slide, 0, 0);
}

class Bone extends StatelessWidget {
  const Bone(this.width, this.height, {super.key, this.radius = 6});

  final double width;
  final double height;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final base = AppColors.of(context).skeleton;
    final box = Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: base,
        borderRadius: BorderRadius.circular(radius),
      ),
    );
    final shimmer = Shimmer.of(context);
    return shimmer == null ? box : _Sheen(shimmer: shimmer, base: base, child: box);
  }
}

class _Sheen extends StatefulWidget {
  const _Sheen({required this.shimmer, required this.base, required this.child});

  final ShimmerState shimmer;
  final Color base;
  final Widget child;

  @override
  State<_Sheen> createState() => _SheenState();
}

class _SheenState extends State<_Sheen> {
  @override
  void initState() {
    super.initState();
    widget.shimmer.changes.addListener(_tick);
  }

  @override
  void dispose() {
    widget.shimmer.changes.removeListener(_tick);
    super.dispose();
  }

  void _tick() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final box = context.findRenderObject() as RenderBox?;
    if (!widget.shimmer.isSized || box == null || !box.hasSize) {
      return widget.child;
    }
    final size = widget.shimmer.size;
    final offset = widget.shimmer.offsetOf(box);
    return ShaderMask(
      blendMode: BlendMode.srcATop,
      shaderCallback: (bounds) => widget.shimmer.gradient(widget.base).createShader(
            Rect.fromLTWH(-offset.dx, -offset.dy, size.width, size.height),
          ),
      child: widget.child,
    );
  }
}
