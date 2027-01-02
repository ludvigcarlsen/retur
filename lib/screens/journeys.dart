import 'package:flutter/material.dart';
import 'package:retur/l10n/l10n.dart';
import 'package:retur/models/journey.dart';
import 'package:retur/models/place.dart';
import 'package:retur/models/trip_filter.dart';
import 'package:retur/models/tripresponse.dart';
import 'package:retur/screens/favorites.dart';
import 'package:retur/screens/journey_editor.dart';
import 'package:retur/screens/routine.dart';
import 'package:retur/theme.dart';
import 'package:retur/utils/journey_store.dart';
import 'package:retur/utils/routine_permissions.dart';
import 'package:retur/utils/routine_resolver.dart';
import 'package:retur/utils/transportmodes.dart';
import 'package:retur/utils/trip_time.dart';
import 'package:retur/walkthrough/walkthrough.dart';
import 'package:retur/widgets/app_banner.dart';
import 'package:retur/widgets/leg_card.dart';
import 'package:retur/widgets/rail_marks.dart';
import 'package:retur/widgets/shimmer.dart';
import 'package:retur/widgets/trip_builder.dart';

class Journeys extends StatefulWidget {
  const Journeys({super.key});

  @override
  State<Journeys> createState() => _JourneysState();
}

class _JourneysState extends State<Journeys> with WidgetsBindingObserver {
  List<Journey> _journeys = [];
  Map<String, Place> _places = {};
  String? _activeId;
  bool _routinePromoSeen = false;
  bool _placesNudgeSeen = false;
  bool _routineEnabled = false;
  ResolvedTrip? _resolved;
  RoutinePermissionState _perm = RoutinePermissionState.initial;
  bool _loading = true;
  bool _promptChecked = false;

  bool get _permissionGap => _perm.needsBackground(_routineEnabled);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _load();
    JourneyStore.revision.addListener(_load);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    JourneyStore.revision.removeListener(_load);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _routineEnabled) _resolveLive();
  }

  Future<void> _load() async {
    var journeys = <Journey>[];
    var places = <String, Place>{};
    String? active;
    var promoSeen = false;
    var nudgeSeen = false;
    var enabled = false;
    var perm = RoutinePermissionState.initial;
    try {
      journeys = await JourneyStore.load();
      places = await JourneyStore.placesById();
      active = await JourneyStore.activeId();
      promoSeen = await JourneyStore.routinePromoSeen();
      nudgeSeen = await JourneyStore.placesNudgeSeen();
      enabled = await JourneyStore.routineEnabled();
      perm = await RoutinePermissions.read();
    } catch (e) {
      debugPrint("Error loading journeys. $e");
    }
    if (!mounted) return;
    setState(() {
      _journeys = journeys;
      _places = places;
      _activeId = active;
      _routinePromoSeen = promoSeen;
      _placesNudgeSeen = nudgeSeen;
      _routineEnabled = enabled;
      _perm = perm;
      _loading = false;
      if (!enabled) _resolved = null;
    });
    if (enabled) _resolveLive();
    _maybePromptWidget();
  }

  Future<void> _resolveLive() async {
    final resolved = await RoutineResolver.resolve();
    if (!mounted || !_routineEnabled) return;
    setState(() => _resolved = resolved);
  }

  Future<void> _maybePromptWidget() async {
    if (_promptChecked || _journeys.isEmpty) return;
    _promptChecked = true;
    if (await JourneyStore.widgetPromptShown()) return;
    await JourneyStore.setWidgetPromptShown(true);
    if (mounted) showAddWidgetSheet(context, firstRun: true);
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
  }

  Future<void> _open(Journey journey) async {
    await Navigator.push(
        context,
        MaterialPageRoute(
            builder: (_) => JourneyEditor(journeyId: journey.id)));
    await _load();
  }

  PreferredSizeWidget _appBar() => AppBar(
        title: Text(context.l10n.journeysTitle),
        actions: [
          IconButton(
            onPressed: _create,
            icon: const Icon(Icons.add),
            color: Theme.of(context).colorScheme.primary,
            iconSize: 28,
          ),
        ],
      );

  @override
  Widget build(BuildContext context) {
    final live = _routineEnabled ? _resolved : null;
    final active = _active;
    final others = _journeys.where((j) => j.id != active?.id).toList();
    if (_loading) {
      return Scaffold(
        appBar: _appBar(),
        body: Shimmer(
          child: ListView(
            padding: const EdgeInsets.all(15),
            children: const [
              _JourneyCardSkeleton(),
              SizedBox(height: 10),
              _JourneyCardSkeleton(),
              SizedBox(height: 10),
              _JourneyCardSkeleton(),
            ],
          ),
        ),
      );
    }
    return Scaffold(
      appBar: _appBar(),
      body: ListView(
        padding: const EdgeInsets.all(15),
        children: [
          if (_permissionGap) ...[
            AppBanner(
              tone: AppTone.warning,
              icon: Icons.error_outline,
              title: context.l10n.liveJourneyGapTitle,
              subtitle: context.l10n.liveJourneyGapBannerSubtitle,
              onTap: _openLiveJourney,
            ),
            const SizedBox(height: 14),
          ] else if (_showPromo) ...[
            AppBanner(
              tone: AppTone.info,
              svgIcon: 'assets/sparkle.svg',
              title: context.l10n.liveJourneyTitle,
              subtitle: context.l10n.liveJourneySubtitle,
              onTap: _openLiveJourney,
            ),
            const SizedBox(height: 14),
          ] else if (_showPlacesNudge) ...[
            AppBanner(
              tone: AppTone.info,
              icon: Icons.draw,
              title: context.l10n.namePlacesBannerTitle,
              subtitle: context.l10n.namePlacesBannerSubtitle,
              onTap: _openNamePlaces,
            ),
            const SizedBox(height: 14),
          ],
          if (live != null) ...[
            _liveCard(live),
            const SizedBox(height: 10),
            for (final j in _journeys.where((j) => j.id != live.journeyId)) ...[
              _journeyCard(j),
              const SizedBox(height: 10),
            ],
          ] else
            for (final j in [if (active != null) active, ...others]) ...[
              _journeyCard(j, active: j.id == active?.id),
              const SizedBox(height: 10),
            ],
        ],
      ),
    );
  }

  Widget _liveCard(ResolvedTrip trip) => _JourneyCard(
        fromName: trip.wayHome ? context.l10n.yourLocation : trip.from.name,
        toName: trip.to.name,
        from: trip.from,
        to: trip.to,
        filter: trip.filter,
        active: true,
        onTap: _openLiveJourney,
      );

  bool get _showPromo => !_routinePromoSeen;

  bool get _showPlacesNudge =>
      !_placesNudgeSeen && _places.values.any((p) => p.label == null);

  void _openNamePlaces() {
    JourneyStore.setPlacesNudgeSeen(true);
    Navigator.push(
            context,
            MaterialPageRoute(
                builder: (_) => const FavoritesPage(autoEditFirst: true)))
        .then((_) => _load());
  }

  Widget _journeyCard(Journey journey, {bool active = false}) => _JourneyCard(
        fromName: _displayName(journey.fromPlaceId),
        toName: _displayName(journey.toPlaceId),
        from: _stop(journey.fromPlaceId),
        to: _stop(journey.toPlaceId),
        filter: journey.filter,
        active: active,
        onTap: () => _open(journey),
      );

  void _openLiveJourney() => Navigator.push(
          context, MaterialPageRoute(builder: (_) => const RoutinePage()))
      .then((_) => _load());
}

Widget _chevron(ColorScheme scheme) => Transform.translate(
      offset: const Offset(4, 0),
      child: Icon(Icons.chevron_right,
          size: 18, color: scheme.onSurface.withValues(alpha: 0.35)),
    );

class _JourneyCardSkeleton extends StatelessWidget {
  const _JourneyCardSkeleton();

  @override
  Widget build(BuildContext context) {
    return const Card(
      child: Padding(
        padding: EdgeInsets.all(kCardPadding),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            RailMarks(
                rowHeight: _JourneyCard._lineHeight,
                gap: _JourneyCard._rowGap,
                fontSize: 15,
                size: 12),
            SizedBox(width: 11),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    height: _JourneyCard._lineHeight,
                    child: Align(
                        alignment: Alignment.centerLeft, child: Bone(120, 15)),
                  ),
                  SizedBox(height: _JourneyCard._rowGap),
                  SizedBox(
                    height: _JourneyCard._lineHeight,
                    child: Align(
                        alignment: Alignment.centerLeft, child: Bone(90, 15)),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _JourneyCard extends StatelessWidget {
  const _JourneyCard({
    required this.fromName,
    required this.toName,
    required this.from,
    required this.to,
    required this.filter,
    required this.onTap,
    this.active = false,
  });

  static const double _lineHeight = 20;
  static const double _rowGap = 4;

  final String fromName;
  final String toName;
  final StopPlace? from;
  final StopPlace? to;
  final TripFilter filter;
  final VoidCallback onTap;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final l10n = context.l10n;
    return Card(
      shape: active
          ? RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadius.box),
              side: BorderSide(color: scheme.primary, width: 1.5),
            )
          : null,
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.box),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(kCardPadding),
          child: TripBuilder(
            from: from,
            to: to,
            filter: filter,
            builder: (context, snap) {
              final waiting = snap.connectionState == ConnectionState.waiting;
              final pattern = firstPattern(snap.data);
              if (active) return _hero(l10n, scheme, waiting, pattern);
              return _names(
                fromContent: _fromText(),
                toContent: _toText(scheme),
                toTrailing: _trailing(l10n, scheme, waiting, pattern),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _hero(
      AppLocalizations l10n, ColorScheme scheme, bool waiting, TripPattern? p) {
    final hero = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _names(
          fromContent: waiting ? _skeleton(90) : _fromText(),
          toContent: waiting ? _skeleton(130) : _toText(scheme),
        ),
        const SizedBox(height: 11),
        Container(height: 1, color: scheme.outlineVariant),
        const SizedBox(height: 11),
        _departure(l10n, scheme, waiting, p),
      ],
    );
    return waiting ? Shimmer(child: hero) : hero;
  }

  Widget _names({
    required Widget fromContent,
    required Widget toContent,
    Widget? toTrailing,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const RailMarks(
            rowHeight: _lineHeight, gap: _rowGap, fontSize: 15, size: 12),
        const SizedBox(width: 11),
        Expanded(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                  height: _lineHeight,
                  child: Align(
                      alignment: Alignment.centerLeft, child: fromContent)),
              const SizedBox(height: _rowGap),
              SizedBox(
                height: _lineHeight,
                child: Row(children: [
                  Expanded(child: toContent),
                  if (toTrailing != null) ...[
                    const SizedBox(width: 10),
                    toTrailing
                  ],
                ]),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _departure(
      AppLocalizations l10n, ColorScheme scheme, bool waiting, TripPattern? p) {
    Widget left;
    Widget timer;
    if (waiting) {
      left = _skeleton(84, 16);
      timer = _skeleton(48, 14);
    } else if (p == null) {
      left = Text(l10n.noDepartures,
          style: TextStyle(fontSize: 14, color: scheme.onSurfaceVariant));
      timer = const SizedBox.shrink();
    } else {
      final leg =
          p.legs.where((l) => l.mode != TransportMode.foot.name).firstOrNull;
      left = _boarding(scheme, leg);
      timer = Text(_timerLabel(l10n, p),
          style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: scheme.onSurface.withValues(alpha: 0.7)));
    }
    return Row(
      children: [
        Expanded(child: left),
        const SizedBox(width: 10),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [timer, const SizedBox(width: 4), _chevron(scheme)],
        ),
      ],
    );
  }

  Widget _trailing(AppLocalizations l10n, ColorScheme scheme, bool waiting,
          TripPattern? p) =>
      Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (!waiting && p != null) ...[
            Text(_timerLabel(l10n, p),
                style: TextStyle(fontSize: 13, color: scheme.onSurfaceVariant)),
            const SizedBox(width: 4),
          ],
          _chevron(scheme),
        ],
      );

  Widget _boarding(ColorScheme scheme, Leg? leg) {
    if (leg == null) return const SizedBox.shrink();
    final badge = LegCard.forLeg(leg, height: 20, padding: 4);
    final dest = leg.frontText;
    if (dest == null || dest.isEmpty) {
      return Align(alignment: Alignment.centerLeft, child: badge);
    }
    return Align(
      alignment: Alignment.centerLeft,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: scheme.onSurface.withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(AppRadius.pill),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            badge,
            Flexible(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Text(dest,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        fontSize: 13, color: scheme.onSurfaceVariant)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _timerLabel(AppLocalizations l10n, TripPattern p) =>
      departureLabel(l10n, p.expectedStartTime);

  Widget _fromText() => Text(fromName,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600));

  Widget _toText(ColorScheme scheme) => Text(toName,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(
          fontSize: 15, color: scheme.onSurface.withValues(alpha: 0.6)));

  Widget _skeleton(double width, [double height = 15]) =>
      Align(alignment: Alignment.centerLeft, child: Bone(width, height));
}
