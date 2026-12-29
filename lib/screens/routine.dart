import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:retur/models/journey.dart' show StopPlace;
import 'package:retur/models/place.dart';
import 'package:retur/screens/routine_onboarding.dart';
import 'package:retur/screens/search.dart';
import 'package:retur/theme.dart';
import 'package:retur/utils/journey_store.dart';
import 'package:retur/utils/routine_permissions.dart';
import 'package:retur/widgets/app_switch.dart';

class RoutinePage extends StatefulWidget {
  const RoutinePage({super.key});

  @override
  State<RoutinePage> createState() => _RoutinePageState();
}

class _RoutinePageState extends State<RoutinePage> with WidgetsBindingObserver {
  Place? _home;
  bool _enabled = false;
  bool _busy = false;
  bool _loading = true;
  RoutinePermissionState _perm = RoutinePermissionState.initial;

  bool get _isSetUp => _home != null;

  bool get _permissionGap => _enabled && !_perm.alwaysGranted;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refresh();
    JourneyStore.setRoutinePromoSeen(true);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _refresh();
  }

  Future<void> _refresh() async {
    final home = await JourneyStore.homePlace();
    final enabled = await JourneyStore.routineEnabled();
    final perm = await RoutinePermissions.read();
    if (!mounted) return;
    setState(() {
      _home = home;
      _enabled = enabled;
      _perm = perm;
      _loading = false;
    });
  }

  Future<void> _startSetup() async {
    await Navigator.push<bool>(
        context, MaterialPageRoute(builder: (_) => const RoutineOnboarding()));
    await _refresh();
  }

  Future<void> _toggle(bool value) async {
    setState(() => _enabled = value);
    await JourneyStore.setRoutineEnabled(value);
  }

  Future<void> _changeHome() async {
    final stop = await Navigator.push<StopPlace>(
        context, MaterialPageRoute(builder: (_) => const Search()));
    if (stop == null || !mounted) return;
    setState(() => _busy = true);
    try {
      await JourneyStore.setHome(stop);
    } finally {
      if (mounted) {
        setState(() => _busy = false);
        await _refresh();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Live journey"),
        actions: (_loading || !_isSetUp)
            ? null
            : [
                Padding(
                  padding: const EdgeInsets.only(right: 16),
                  child: AppSwitch(
                    value: _enabled,
                    onChanged: _busy ? null : _toggle,
                  ),
                ),
              ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : (_isSetUp ? _management() : _promo()),
    );
  }

  Widget _promo() {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const SizedBox(height: 24),
        const _PromoCarousel(states: _kStates),
        const SizedBox(height: 36),
        const Text(
            "Your widget updates on the move, showing the journey from your current place or your way home from anywhere else.",
            style: TextStyle(fontSize: 16, height: 1.5)),
        const SizedBox(height: 28),
        ElevatedButton(
          onPressed: _busy ? null : _startSetup,
          child: const Padding(
            padding: EdgeInsets.all(15),
            child: Text("Set up"),
          ),
        ),
      ],
    );
  }

  Future<void> _reRequestLocation() async {
    setState(() => _busy = true);
    try {
      await RoutinePermissions.requestForeground();
      await RoutinePermissions.requestBackground();
    } finally {
      if (mounted) {
        setState(() => _busy = false);
        await _refresh();
      }
    }
  }

  Widget _permissionWarning() {
    final scheme = Theme.of(context).colorScheme;
    final canReask = !_perm.foregroundGranted && !_perm.foregroundBlocked;
    return Container(
      padding: const EdgeInsets.all(kCardPadding),
      decoration: BoxDecoration(
        color: scheme.error.withValues(alpha: 30 / 255),
        borderRadius: BorderRadius.circular(AppRadius.box),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.info_outline, size: 20, color: scheme.error),
              const SizedBox(width: 10),
              Expanded(
                child: Text("Your widget isn't updating",
                    style: TextStyle(
                        fontWeight: FontWeight.w600, color: scheme.error)),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text("It needs access to your location in the background.",
              style: TextStyle(
                  height: 1.4, color: scheme.onSurface.withValues(alpha: 0.7))),
          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              onPressed: _busy
                  ? null
                  : (canReask
                      ? _reRequestLocation
                      : RoutinePermissions.openSettings),
              style: TextButton.styleFrom(
                  padding: EdgeInsets.zero,
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap),
              child: Text(canReask ? "Enable location" : "Open Settings"),
            ),
          ),
        ],
      ),
    );
  }

  Widget _management() {
    final body = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_permissionGap) ...[
          _permissionWarning(),
          const SizedBox(height: 16),
        ],
        _homeCard(_home!),
      ],
    );
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        _enabled
            ? body
            : Opacity(opacity: 0.4, child: IgnorePointer(child: body)),
      ],
    );
  }

  Widget _homeCard(Place home) {
    return Card(
      child: InkWell(
        onTap: _busy ? null : _changeHome,
        borderRadius: BorderRadius.circular(AppRadius.box),
        child: Container(
          constraints: const BoxConstraints(minHeight: kCardMinHeight),
          padding: const EdgeInsets.symmetric(horizontal: kCardPadding),
          child: Row(
            children: [
              SizedBox(
                width: 24,
                height: 24,
                child: SvgPicture.asset('assets/house.svg', fit: BoxFit.contain),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(home.displayName,
                        style: Theme.of(context).textTheme.bodyLarge),
                    if (home.label != null)
                      Text(home.stop.name,
                          style:
                              Theme.of(context).listTileTheme.subtitleTextStyle),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              ElevatedButton(
                onPressed: _busy ? null : _changeHome,
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.all(10),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: const Icon(Icons.edit, size: 18),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

const List<(String, String)> _kStates = [
  ('Home', 'Work'),
  ('Work', 'Home'),
  ('Your location', 'Home'),
];

class _PromoCarousel extends StatefulWidget {
  const _PromoCarousel({required this.states});

  final List<(String, String)> states;

  @override
  State<_PromoCarousel> createState() => _PromoCarouselState();
}

class _PromoCarouselState extends State<_PromoCarousel>
    with TickerProviderStateMixin {
  static const _dwell = Duration(milliseconds: 2000);

  int _index = 0;
  int _shown = 0;
  Timer? _timer;

  late final AnimationController _trace = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1200))
    ..addListener(_maybeSwap);

  void _maybeSwap() {
    if (_trace.value >= 0.5 && _shown != _index) {
      setState(() => _shown = _index);
    }
  }

  @override
  void initState() {
    super.initState();
    _queue();
  }

  void _queue() {
    if (!mounted) return;
    _timer?.cancel();
    _timer = Timer(_dwell, _advance);
  }

  void _advance() {
    if (!mounted) return;
    _timer?.cancel();
    _index = (_index + 1) % widget.states.length;
    if (MediaQuery.of(context).disableAnimations) {
      setState(() => _shown = _index);
      _queue();
    } else {
      _trace.forward(from: 0).whenComplete(_queue);
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _trace.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.of(context).disableAnimations;
    final (origin, dest) = widget.states[_shown];
    return GestureDetector(
      onTap: _advance,
      behavior: HitTestBehavior.opaque,
      child: _AdaptPreview(
          origin: origin,
          dest: dest,
          reduceMotion: reduceMotion,
          trace: _trace),
    );
  }
}

class _AdaptPreview extends StatelessWidget {
  const _AdaptPreview(
      {required this.origin,
      required this.dest,
      required this.reduceMotion,
      required this.trace});

  final String origin;
  final String dest;
  final bool reduceMotion;
  final Animation<double> trace;

  static const _refWidth = 361.0;
  static const _aspect = 2.146;
  static const _contentWidthFactor = 0.7;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, constraints) {
      final w = constraints.maxWidth;
      final s = w / _refWidth;
      final h = w / _aspect;
      final scheme = Theme.of(context).colorScheme;
      final content = Align(
        alignment: const Alignment(-0.35, 0),
        child: SizedBox(
          height: h * 0.5,
          width: (w - 30 * s) * _contentWidthFactor,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.start,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _skeletonTimes(context, s),
              _rail(s),
              Expanded(child: _names(s)),
            ],
          ),
        ),
      );
      return AnimatedBuilder(
        animation: trace,
        child: content,
        builder: (context, child) {
          return Stack(
            children: [
              Container(
                height: h,
                padding: EdgeInsets.all(15 * s),
                decoration: BoxDecoration(
                  color: scheme.surface,
                  borderRadius: BorderRadius.circular(22 * s),
                  border:
                      Border.all(color: Colors.white.withValues(alpha: 0.12)),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.35),
                      blurRadius: 18 * s,
                      offset: Offset(0, 8 * s),
                    ),
                  ],
                ),
                child: child,
              ),
              Positioned.fill(
                child: IgnorePointer(
                  child: CustomPaint(
                    painter: _BorderTracer(
                      t: trace.value,
                      color: scheme.primary,
                      radius: 22 * s,
                      stroke: 2 * s,
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      );
    });
  }

  Widget _skeletonTimes(BuildContext context, double s) {
    final c = AppColors.of(context).skeleton;
    Widget bar(double wd, double ht) => Container(
          width: wd,
          height: ht,
          decoration: BoxDecoration(
              color: c, borderRadius: BorderRadius.circular(6 * s)),
        );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          mainAxisSize: MainAxisSize.min,
          children: [
            bar(78 * s, 30 * s),
            SizedBox(height: 5 * s),
            bar(42 * s, 16 * s),
          ],
        ),
        bar(48 * s, 18 * s),
      ],
    );
  }

  Widget _rail(double s) => Padding(
        padding: EdgeInsets.symmetric(horizontal: 10 * s, vertical: 4 * s),
        child: Column(
          children: [
            SvgPicture.asset('assets/dot.svg', height: 8 * s),
            Expanded(child: Container(width: 1 * s, color: Colors.grey)),
            SvgPicture.asset('assets/pin.svg', height: 10 * s),
          ],
        ),
      );

  Widget _names(double s) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          _slot(origin, s, fromBelow: true),
          _slot(dest, s, fromBelow: false),
        ],
      );

  Widget _slot(String text, double s, {required bool fromBelow}) {
    final begin = Offset(0, fromBelow ? 0.9 : -0.9);
    return AnimatedSwitcher(
      duration: Duration(milliseconds: reduceMotion ? 0 : 480),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      layoutBuilder: (current, previous) => Stack(
        alignment: Alignment.centerLeft,
        children: [...previous, if (current != null) current],
      ),
      transitionBuilder: (child, anim) => FadeTransition(
        opacity: anim,
        child: SlideTransition(
          position: Tween(begin: begin, end: Offset.zero).animate(anim),
          child: child,
        ),
      ),
      child: Text(text,
          key: ValueKey(text),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(fontSize: 15 * s, fontWeight: FontWeight.bold)),
    );
  }
}

class _BorderTracer extends CustomPainter {
  _BorderTracer(
      {required this.t,
      required this.color,
      required this.radius,
      required this.stroke});

  final double t;
  final Color color;
  final double radius;
  final double stroke;

  @override
  void paint(Canvas canvas, Size size) {
    if (t <= 0 || t >= 1) return;
    final env = sin(pi * t);
    final pos = Curves.easeInOut.transform(t);
    final rect = Offset.zero & size;
    final rrect = RRect.fromRectAndRadius(
        rect.deflate(stroke / 2), Radius.circular(radius - stroke / 2));

    Shader arc(double alpha) => SweepGradient(
          transform: GradientRotation(2 * pi * pos),
          colors: [
            color.withValues(alpha: 0),
            color.withValues(alpha: 0),
            color.withValues(alpha: alpha),
            color.withValues(alpha: 0),
            color.withValues(alpha: 0),
          ],
          stops: const [0.0, 0.38, 0.5, 0.62, 1.0],
        ).createShader(rect);

    canvas.drawRRect(
        rrect,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke * 2.6
          ..shader = arc(0.16 * env)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, stroke * 1.4));
    canvas.drawRRect(
        rrect,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke
          ..shader = arc(0.55 * env));
  }

  @override
  bool shouldRepaint(_BorderTracer old) => old.t != t || old.color != color;
}
