import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:retur/models/journey.dart' show StopPlace;
import 'package:retur/models/place.dart';
import 'package:retur/models/tripresponse.dart';
import 'package:retur/screens/routine_onboarding.dart';
import 'package:retur/screens/search.dart';
import 'package:retur/theme.dart';
import 'package:retur/utils/journey_store.dart';
import 'package:retur/utils/routine_permissions.dart';
import 'package:retur/utils/sample_trip.dart';
import 'package:retur/utils/trip_service.dart';
import 'package:retur/widgets/journey_widget_preview.dart';
import 'package:retur/widgets/medium_widget_preview.dart';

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
  List<_PromoSlide> _slides = _sampleSlides();

  bool get _isSetUp => _home != null;

  // iOS grants Always provisionally and confirms later, so a real gap only
  // shows once foreground is held but Always still isn't.
  bool get _permissionGap =>
      _enabled && _perm.foregroundGranted && !_perm.alwaysGranted;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refresh();
    _loadRealSlides();
  }

  /// Replaces the illustrative slides with the user's own journeys (live) when
  /// they have any, so the promo shows their real places rather than samples.
  Future<void> _loadRealSlides() async {
    final journeys = await JourneyStore.load();
    if (journeys.isEmpty) return;
    final byId = await JourneyStore.placesById();
    final slides = <_PromoSlide>[];
    for (final j in journeys.take(3)) {
      final from = byId[j.fromPlaceId];
      final to = byId[j.toPlaceId];
      if (from == null || to == null) continue;
      final resp = await fetchTrip(from.stop, to.stop, j.filter);
      slides.add(_PromoSlide(from.displayName, to.displayName,
          firstPattern(resp, includeFirstWalk: j.settings.includeFirstWalk)));
    }
    if (mounted && slides.isNotEmpty) setState(() => _slides = slides);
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
      appBar: AppBar(title: const Text("Routine")),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : (_isSetUp ? _management() : _promo()),
    );
  }

  Widget _promo() {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const SizedBox(height: 8),
        _PromoCarousel(slides: _slides),
        const SizedBox(height: 28),
        const Text("Your widget follows you",
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
        const SizedBox(height: 12),
        Text(
          "Routine shows the right journey as you move between your places. No tapping.",
          textAlign: TextAlign.center,
          style: TextStyle(
              height: 1.5,
              color:
                  Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.6)),
        ),
        const SizedBox(height: 28),
        ElevatedButton(
          onPressed: _busy ? null : _startSetup,
          child: const Padding(
            padding: EdgeInsets.all(15),
            child: Text("Set up Routine"),
          ),
        ),
      ],
    );
  }

  Widget _permissionWarning() {
    final scheme = Theme.of(context).colorScheme;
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
              Icon(Icons.error_outline, size: 20, color: scheme.error),
              const SizedBox(width: 10),
              const Expanded(
                child: Text("Always-on location is off",
                    style: TextStyle(fontWeight: FontWeight.w600)),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            "Routine needs Always location access to update your widget in the background.",
            style: TextStyle(
                height: 1.4,
                color: scheme.onSurface.withValues(alpha: 0.7)),
          ),
          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              onPressed: RoutinePermissions.openSettings,
              style: TextButton.styleFrom(
                  padding: EdgeInsets.zero,
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap),
              child: const Text("Open Settings"),
            ),
          ),
        ],
      ),
    );
  }

  Widget _management() {
    final home = _home!;
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        if (_permissionGap) ...[
          _permissionWarning(),
          const SizedBox(height: 16),
        ],
        Card(
          child: SwitchListTile(
            contentPadding:
                const EdgeInsets.symmetric(horizontal: kCardPadding),
            title: const Text("Routine"),
            value: _enabled,
            onChanged: _busy ? null : _toggle,
          ),
        ),
        const SizedBox(height: 16),
        Card(
          child: ListTile(
            contentPadding:
                const EdgeInsets.symmetric(horizontal: kCardPadding),
            titleAlignment: ListTileTitleAlignment.center,
            leading: SizedBox(
              width: 22,
              height: 22,
              child: SvgPicture.asset('assets/house.svg', fit: BoxFit.contain),
            ),
            title: const Text("Home"),
            subtitle: Text(home.stop.name),
            trailing: TextButton(
              onPressed: _busy ? null : _changeHome,
              child: const Text("Change"),
            ),
          ),
        ),
      ],
    );
  }
}

class _PromoSlide {
  const _PromoSlide(this.from, this.to, this.pattern);
  final String from;
  final String to;
  final TripPattern? pattern;
}

/// Illustrative slides when the user has no journeys yet. Varied times/lines so
/// the carousel doesn't look like the same trip three times.
List<_PromoSlide> _sampleSlides() => [
      _PromoSlide(
          "Home",
          "Work",
          sampleTripPattern([sampleLeg("metro", "M2"), sampleLeg("bus", "21")],
              startInMin: 3, durationMin: 21)),
      _PromoSlide("Work", "Home",
          sampleTripPattern([sampleLeg("tram", "17")], startInMin: 8, durationMin: 24)),
      _PromoSlide(
          "Majorstuen",
          "Home",
          sampleTripPattern([sampleLeg("metro", "M1"), sampleLeg("bus", "54")],
              startInMin: 1, durationMin: 18)),
    ];

class _PromoCarousel extends StatefulWidget {
  const _PromoCarousel({required this.slides});

  final List<_PromoSlide> slides;

  @override
  State<_PromoCarousel> createState() => _PromoCarouselState();
}

class _PromoCarouselState extends State<_PromoCarousel> {
  List<_PromoSlide> get _slides => widget.slides;
  int _index = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _start();
  }

  void _start() {
    _timer?.cancel();
    _timer = Timer.periodic(
        const Duration(milliseconds: 3200), (_) => _advance());
  }

  void _advance() {
    if (!mounted || _slides.isEmpty) return;
    setState(() => _index = (_index + 1) % _slides.length);
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.of(context).disableAnimations;
    final idx = _slides.isEmpty ? 0 : _index % _slides.length;
    final slide = _slides[idx];
    return GestureDetector(
      onTap: () {
        _advance();
        if (!reduceMotion) _start();
      },
      behavior: HitTestBehavior.opaque,
      child: Column(
        children: [
          AnimatedSwitcher(
            duration: Duration(milliseconds: reduceMotion ? 0 : 400),
            child: MediumWidgetPreview(
              key: ValueKey(idx),
              fromName: slide.from,
              toName: slide.to,
              pattern: slide.pattern,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 0; i < _slides.length; i++)
                _dot(context, i == idx),
            ],
          ),
        ],
      ),
    );
  }

  Widget _dot(BuildContext context, bool on) {
    final scheme = Theme.of(context).colorScheme;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      margin: const EdgeInsets.symmetric(horizontal: 3.5),
      width: on ? 20 : 7,
      height: 7,
      decoration: BoxDecoration(
        color: on ? scheme.primary : scheme.onSurface.withValues(alpha: 0.25),
        borderRadius: BorderRadius.circular(4),
      ),
    );
  }
}
