import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:retur/l10n/l10n.dart';
import 'package:retur/models/journey.dart';
import 'package:retur/models/place.dart';
import 'package:retur/models/trip_filter.dart';
import 'package:retur/models/tripresponse.dart';
import 'package:retur/screens/journey_editor.dart';
import 'package:retur/screens/routine.dart';
import 'package:retur/theme.dart';
import 'package:retur/utils/journey_store.dart';
import 'package:retur/utils/routine_permissions.dart';
import 'package:retur/utils/transportmodes.dart';
import 'package:retur/utils/trip_time.dart';
import 'package:retur/walkthrough/walkthrough.dart';
import 'package:retur/widgets/leg_card.dart';
import 'package:retur/widgets/rail_marks.dart';
import 'package:retur/widgets/shimmer.dart';
import 'package:retur/widgets/trip_builder.dart';

class Journeys extends StatefulWidget {
  const Journeys({super.key});

  @override
  State<Journeys> createState() => _JourneysState();
}

class _JourneysState extends State<Journeys> {
  List<Journey> _journeys = [];
  Map<String, Place> _places = {};
  String? _activeId;
  bool _routinePromoSeen = false;
  bool _routineEnabled = false;
  RoutinePermissionState _perm = RoutinePermissionState.initial;
  bool _loading = true;
  bool _promptChecked = false;

  bool get _permissionGap => _perm.needsBackground(_routineEnabled);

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
    var promoSeen = false;
    var enabled = false;
    var perm = RoutinePermissionState.initial;
    try {
      journeys = await JourneyStore.load();
      places = await JourneyStore.placesById();
      active = await JourneyStore.activeId();
      promoSeen = await JourneyStore.routinePromoSeen();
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
      _routineEnabled = enabled;
      _perm = perm;
      _loading = false;
    });
    _maybePromptWidget();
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

  @override
  Widget build(BuildContext context) {
    final active = _active;
    final others = _journeys.where((j) => j.id != active?.id).toList();
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    return Scaffold(
      appBar: AppBar(
        title: Text(context.l10n.journeysTitle),
        actions: [
          IconButton(
            onPressed: _create,
            icon: const Icon(Icons.add),
            color: Theme.of(context).colorScheme.primary,
            iconSize: 28,
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(15),
        children: [
          if (_permissionGap) ...[
            _gapBanner(),
            const SizedBox(height: 14),
          ] else if (_showPromo) ...[
            _discoveryBanner(),
            const SizedBox(height: 14),
          ],
          for (final j in [if (active != null) active, ...others]) ...[
            _journeyCard(j, active: j.id == active?.id),
            const SizedBox(height: 10),
          ],
        ],
      ),
    );
  }

  bool get _showPromo => !_routinePromoSeen;

  Widget _journeyCard(Journey journey, {bool active = false}) => _JourneyCard(
        fromName: _displayName(journey.fromPlaceId),
        toName: _displayName(journey.toPlaceId),
        from: _stop(journey.fromPlaceId),
        to: _stop(journey.toPlaceId),
        filter: journey.filter,
        active: active,
        onTap: () => _open(journey),
      );

  Widget _discoveryBanner() => _liveJourneyBanner(
        fill: AppColors.of(context).liveBannerFill,
        icon: SvgPicture.asset('assets/sparkle.svg',
            height: 22,
            colorFilter: ColorFilter.mode(
                Theme.of(context).colorScheme.primary, BlendMode.srcIn)),
        title: context.l10n.liveJourneyTitle,
        subtitle: context.l10n.liveJourneySubtitle,
      );

  Widget _gapBanner() => _liveJourneyBanner(
        fill: AppColors.of(context).warningFill,
        borderColor: AppColors.of(context).warning.withValues(alpha: 0.35),
        icon: Icon(Icons.error_outline,
            size: 22, color: AppColors.of(context).warning),
        title: context.l10n.liveJourneyGapTitle,
        subtitle: context.l10n.liveJourneyGapBannerSubtitle,
      );

  Widget _liveJourneyBanner(
      {required Color fill,
      Color? borderColor,
      required Widget icon,
      required String title,
      required String subtitle}) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: fill,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.box),
        side: borderColor == null
            ? BorderSide.none
            : BorderSide(color: borderColor),
      ),
      child: InkWell(
        onTap: () => Navigator.push(
                context, MaterialPageRoute(builder: (_) => const RoutinePage()))
            .then((_) => _load()),
        child: Padding(
          padding: const EdgeInsets.all(kCardPadding),
          child: Row(
            children: [
              icon,
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(title,
                        style: const TextStyle(
                            fontWeight: FontWeight.w700, fontSize: 15)),
                    const SizedBox(height: 2),
                    Text(subtitle,
                        style: TextStyle(
                            fontSize: 13, color: scheme.onSurfaceVariant)),
                  ],
                ),
              ),
              _chevron(scheme),
            ],
          ),
        ),
      ),
    );
  }
}

Widget _chevron(ColorScheme scheme) => Transform.translate(
      offset: const Offset(4, 0),
      child: Icon(Icons.chevron_right,
          size: 18, color: scheme.onSurface.withValues(alpha: 0.35)),
    );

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

  String _timerLabel(AppLocalizations l10n, TripPattern p) {
    final mins = minutesUntilNow(p.expectedStartTime);
    return mins <= 0 ? l10n.countdownNow : l10n.countdownInMinutes(mins);
  }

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
