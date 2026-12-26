import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:retur/models/journey.dart';
import 'package:retur/models/place.dart';
import 'package:retur/models/trip_filter.dart';
import 'package:retur/models/tripresponse.dart';
import 'package:retur/screens/journey_editor.dart';
import 'package:retur/screens/routine.dart';
import 'package:retur/theme.dart';
import 'package:retur/utils/journey_store.dart';
import 'package:retur/utils/transportmodes.dart';
import 'package:retur/utils/trip_service.dart';
import 'package:retur/utils/trip_time.dart';
import 'package:retur/walkthrough/walkthrough.dart';
import 'package:retur/widgets/leg_card.dart';
import 'package:retur/widgets/medium_widget_preview.dart';

class Journeys extends StatefulWidget {
  const Journeys({super.key});

  @override
  State<Journeys> createState() => _JourneysState();
}

class _JourneysState extends State<Journeys> {
  List<Journey> _journeys = [];
  Map<String, Place> _places = {};
  String? _activeId;
  bool _routineEnabled = false;
  bool _routinePromoDismissed = false;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
    JourneyStore.revision.addListener(_load);
  }

  @override
  void dispose() {
    JourneyStore.revision.removeListener(_load);
    super.dispose();
  }

  Future<void> _load() async {
    var journeys = <Journey>[];
    var places = <String, Place>{};
    String? active;
    var routineEnabled = false;
    var promoDismissed = false;
    try {
      journeys = await JourneyStore.load();
      places = await JourneyStore.placesById();
      active = await JourneyStore.activeId();
      routineEnabled = await JourneyStore.routineEnabled();
      promoDismissed = await JourneyStore.routinePromoDismissed();
    } catch (e) {
      debugPrint("Error loading journeys. $e");
    }
    if (!mounted) return;
    setState(() {
      _journeys = journeys;
      _places = places;
      _activeId = active;
      _routineEnabled = routineEnabled;
      _routinePromoDismissed = promoDismissed;
      _loading = false;
    });
  }

  Journey? get _active {
    if (_journeys.isEmpty) return null;
    return _journeys.firstWhere((j) => j.id == _activeId,
        orElse: () => _journeys.first);
  }

  String _displayName(String placeId) => _places[placeId]?.displayName ?? "?";
  StopPlace? _stop(String placeId) => _places[placeId]?.stop;

  Future<void> _create() async {
    await Navigator.push(context,
        MaterialPageRoute(builder: (_) => const JourneyEditor(isNew: true)));
    await _load();
    if (_journeys.isNotEmpty && !await JourneyStore.widgetPromptShown()) {
      await JourneyStore.setWidgetPromptShown(true);
      if (mounted) showAddWidgetSheet(context);
    }
  }

  Future<void> _open(Journey journey) async {
    await Navigator.push(context,
        MaterialPageRoute(builder: (_) => JourneyEditor(journeyId: journey.id)));
    await _load();
  }

  Future<void> _delete(Journey journey) async {
    await JourneyStore.delete(journey);
    await _load();
  }

  Future<void> _dismissPromo() async {
    await JourneyStore.setRoutinePromoDismissed(true);
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final active = _active;
    final others = _journeys.where((j) => j.id != active?.id).toList();
    return Scaffold(
      appBar: AppBar(
        title: const Text("Journeys"),
        actions: [
          if (_journeys.isNotEmpty)
            IconButton(
              onPressed: _create,
              icon: const Icon(Icons.add),
              color: Theme.of(context).colorScheme.primary,
              iconSize: 28,
            ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _journeys.isEmpty
              ? _intro()
              : ListView(
                  padding: const EdgeInsets.all(15),
                  children: [
                    if (active != null) _hero(active),
                    if (_showPromo) ...[
                      const SizedBox(height: 10),
                      _promoBanner(),
                    ],
                    if (others.isNotEmpty) const SizedBox(height: 20),
                    for (final j in others) ...[
                      _dismissibleCard(j),
                      const SizedBox(height: 10),
                    ],
                  ],
                ),
    );
  }

  bool get _showPromo => !_routineEnabled && !_routinePromoDismissed;

  Widget _hero(Journey active) => _JourneyHero(
        key: ValueKey('hero-${active.id}'),
        fromName: _displayName(active.fromPlaceId),
        toName: _displayName(active.toPlaceId),
        from: _stop(active.fromPlaceId),
        to: _stop(active.toPlaceId),
        filter: active.filter,
        includeFirstWalk: active.settings.includeFirstWalk,
        onTap: () => _open(active),
      );

  Widget _dismissibleCard(Journey journey) => Dismissible(
        key: ValueKey(journey.id),
        direction: DismissDirection.endToStart,
        onDismissed: (_) => _delete(journey),
        background: Container(
          alignment: Alignment.centerRight,
          padding: const EdgeInsets.only(right: 20),
          decoration: BoxDecoration(
            color: Colors.red.withValues(alpha: 0.2),
            borderRadius: BorderRadius.circular(AppRadius.box),
          ),
          child: const Icon(Icons.delete_outline),
        ),
        child: _JourneyCard(
          fromName: _displayName(journey.fromPlaceId),
          toName: _displayName(journey.toPlaceId),
          from: _stop(journey.fromPlaceId),
          to: _stop(journey.toPlaceId),
          filter: journey.filter,
          onTap: () => _open(journey),
        ),
      );

  Widget _promoBanner() {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.box),
        onTap: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => const RoutinePage()))
            .then((_) => _load()),
        child: Padding(
          padding: const EdgeInsets.all(kCardPadding),
          child: Row(
            children: [
              SvgPicture.asset('assets/house.svg', width: 20),
              const SizedBox(width: 12),
              const Expanded(
                child: Text("Let your widget follow you",
                    style: TextStyle(fontWeight: FontWeight.w600)),
              ),
              Text("Set up",
                  style: TextStyle(
                      color: scheme.primary, fontWeight: FontWeight.w600)),
              GestureDetector(
                onTap: _dismissPromo,
                behavior: HitTestBehavior.opaque,
                child: Padding(
                  padding: const EdgeInsets.only(left: 12),
                  child: Icon(Icons.close,
                      size: 18,
                      color: scheme.onSurface.withValues(alpha: 0.4)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _intro() {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text("Welcome to Retur!",
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
          const SizedBox(height: 6),
          const Text(
            "See your favorite journeys right on your Home Screen",
            style: TextStyle(height: 1.4),
          ),
          const SizedBox(height: 28),
          ElevatedButton(
            onPressed: _create,
            child: const Padding(
              padding: EdgeInsets.all(15),
              child: Text("Get started"),
            ),
          ),
        ],
      ),
    );
  }
}

TripPattern? _firstPattern(TripResponse? resp, {bool includeFirstWalk = true}) {
  final patterns = resp?.data.trip.tripPatterns ?? const [];
  if (patterns.isEmpty) return null;
  final first = patterns.first;
  return includeFirstWalk ? first : (first.withoutAccessWalk() ?? first);
}

class _JourneyHero extends StatefulWidget {
  const _JourneyHero({
    super.key,
    required this.fromName,
    required this.toName,
    required this.from,
    required this.to,
    required this.filter,
    required this.includeFirstWalk,
    required this.onTap,
  });

  final String fromName;
  final String toName;
  final StopPlace? from;
  final StopPlace? to;
  final TripFilter filter;
  final bool includeFirstWalk;
  final VoidCallback onTap;

  @override
  State<_JourneyHero> createState() => _JourneyHeroState();
}

class _JourneyHeroState extends State<_JourneyHero> {
  Future<TripResponse?>? _trip;

  @override
  void initState() {
    super.initState();
    _fetch();
  }

  void _fetch() {
    if (widget.from != null && widget.to != null) {
      _trip = fetchTrip(widget.from!, widget.to!, widget.filter);
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: widget.onTap,
      behavior: HitTestBehavior.opaque,
      child: FutureBuilder<TripResponse?>(
        future: _trip,
        builder: (context, snap) => MediumWidgetPreview(
          fromName: widget.fromName,
          toName: widget.toName,
          loading: snap.connectionState == ConnectionState.waiting,
          pattern: _firstPattern(snap.data,
              includeFirstWalk: widget.includeFirstWalk),
        ),
      ),
    );
  }
}

class _JourneyCard extends StatefulWidget {
  const _JourneyCard({
    required this.fromName,
    required this.toName,
    required this.from,
    required this.to,
    required this.filter,
    required this.onTap,
  });

  final String fromName;
  final String toName;
  final StopPlace? from;
  final StopPlace? to;
  final TripFilter filter;
  final VoidCallback onTap;

  @override
  State<_JourneyCard> createState() => _JourneyCardState();
}

class _JourneyCardState extends State<_JourneyCard> {
  Future<TripResponse?>? _trip;

  @override
  void initState() {
    super.initState();
    if (widget.from != null && widget.to != null) {
      _trip = fetchTrip(widget.from!, widget.to!, widget.filter);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.box),
        onTap: widget.onTap,
        child: Padding(
          padding: const EdgeInsets.all(kCardPadding),
          child: Row(
            children: [
              _rail(scheme),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(widget.fromName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: 15, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 4),
                    Text(widget.toName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            fontSize: 15,
                            color: scheme.onSurface.withValues(alpha: 0.55))),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              _nextDeparture(scheme),
              const SizedBox(width: 8),
              Icon(Icons.chevron_right,
                  size: 18, color: scheme.onSurface.withValues(alpha: 0.33)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _rail(ColorScheme scheme) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SvgPicture.asset('assets/dot.svg', height: 7),
          Container(width: 1, height: 15, color: scheme.outlineVariant),
          SvgPicture.asset('assets/pin.svg', height: 10),
        ],
      );

  Widget _nextDeparture(ColorScheme scheme) {
    return FutureBuilder<TripResponse?>(
      future: _trip,
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const SizedBox.shrink();
        }
        final pattern = _firstPattern(snap.data);
        final leg = pattern?.legs
            .where((l) => l.mode != TransportMode.foot.name)
            .firstOrNull;
        if (pattern == null) {
          return Text("No departures",
              style: TextStyle(
                  fontSize: 13,
                  color: scheme.onSurface.withValues(alpha: 0.55)));
        }
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (leg != null) ...[
              LegCard.forLeg(leg, height: 20, padding: 4),
              const SizedBox(width: 8),
            ],
            Text(minutesUntil(pattern.expectedStartTime),
                style: TextStyle(
                    fontSize: 13,
                    color: scheme.onSurface.withValues(alpha: 0.55))),
          ],
        );
      },
    );
  }
}
