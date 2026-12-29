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
import 'package:retur/utils/trip_time.dart';
import 'package:retur/walkthrough/walkthrough.dart';
import 'package:retur/widgets/leg_card.dart';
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
  bool _loading = true;
  bool _promptChecked = false;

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
    try {
      journeys = await JourneyStore.load();
      places = await JourneyStore.placesById();
      active = await JourneyStore.activeId();
      promoSeen = await JourneyStore.routinePromoSeen();
    } catch (e) {
      debugPrint("Error loading journeys. $e");
    }
    if (!mounted) return;
    setState(() {
      _journeys = journeys;
      _places = places;
      _activeId = active;
      _routinePromoSeen = promoSeen;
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
    await Navigator.push(context,
        MaterialPageRoute(builder: (_) => JourneyEditor(journeyId: journey.id)));
    await _load();
  }

  Future<void> _delete(Journey journey) async {
    await JourneyStore.delete(journey);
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
        title: const Text("Journeys"),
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
          if (_showPromo) ...[
            _promoBanner(),
            const SizedBox(height: 14),
          ],
          for (final j in [if (active != null) active, ...others]) ...[
            _dismissibleCard(j, active: j.id == active?.id),
            const SizedBox(height: 10),
          ],
        ],
      ),
    );
  }

  bool get _showPromo => !_routinePromoSeen;

  Widget _dismissibleCard(Journey journey, {bool active = false}) => Dismissible(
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
          active: active,
          onTap: () => _open(journey),
        ),
      );

  Widget _promoBanner() {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: Colors.transparent,
      shape: RoundedRectangleBorder(
        side: BorderSide(color: scheme.primary.withValues(alpha: 0.32)),
        borderRadius: BorderRadius.circular(AppRadius.box),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.box),
        onTap: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => const RoutinePage()))
            .then((_) => _load()),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 13, 10, 13),
          child: Row(
            children: [
              SvgPicture.asset('assets/sparkle.svg',
                  height: 22,
                  colorFilter:
                      ColorFilter.mode(scheme.primary, BlendMode.srcIn)),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text("Live journey",
                        style: TextStyle(
                            fontWeight: FontWeight.w700, fontSize: 15)),
                    const SizedBox(height: 2),
                    Text("Updates your widget on the move",
                        style: TextStyle(
                            fontSize: 13,
                            color: scheme.onSurface.withValues(alpha: 0.55))),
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

  static const double _iconSlot = 16;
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
    final colors = AppColors.of(context);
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
              if (active) return _hero(scheme, colors, waiting, pattern);
              return _names(
                scheme,
                fromContent: _fromText(),
                toContent: _toText(scheme),
                toTrailing: _trailing(scheme, waiting, pattern),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _hero(
      ColorScheme scheme, AppColors colors, bool waiting, TripPattern? p) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _names(
          scheme,
          fromContent: waiting ? _skeleton(colors, 90) : _fromText(),
          toContent: waiting ? _skeleton(colors, 130) : _toText(scheme),
        ),
        const SizedBox(height: 11),
        Container(height: 1, color: scheme.outlineVariant),
        const SizedBox(height: 11),
        _departure(scheme, colors, waiting, p),
      ],
    );
  }

  Widget _names(
    ColorScheme scheme, {
    required Widget fromContent,
    required Widget toContent,
    Widget? toTrailing,
  }) {
    return Stack(
      children: [
        Positioned(
          left: _iconSlot / 2 - 0.75,
          top: _lineHeight / 2,
          bottom: _lineHeight / 2,
          child: Container(width: 1.5, color: scheme.outlineVariant),
        ),
        Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _node(SvgPicture.asset('assets/dot.svg', height: 7), fromContent),
            const SizedBox(height: _rowGap),
            _node(SvgPicture.asset('assets/pin.svg', height: 10), toContent,
                trailing: toTrailing),
          ],
        ),
      ],
    );
  }

  Widget _node(Widget icon, Widget content, {Widget? trailing}) {
    return SizedBox(
      height: _lineHeight,
      child: Row(
        children: [
          SizedBox(width: _iconSlot, child: Center(child: icon)),
          const SizedBox(width: 11),
          Expanded(child: content),
          if (trailing != null) ...[const SizedBox(width: 10), trailing],
        ],
      ),
    );
  }

  Widget _departure(
      ColorScheme scheme, AppColors colors, bool waiting, TripPattern? p) {
    Widget left;
    Widget timer;
    if (waiting) {
      left = _skeleton(colors, 84, 16);
      timer = _skeleton(colors, 48, 14);
    } else if (p == null) {
      final muted = scheme.onSurface.withValues(alpha: 0.45);
      left = Text("No departures", style: TextStyle(fontSize: 14, color: muted));
      timer = Text("—", style: TextStyle(fontSize: 13, color: muted));
    } else {
      final leg =
          p.legs.where((l) => l.mode != TransportMode.foot.name).firstOrNull;
      left = _boarding(scheme, leg);
      timer = Text(_timerLabel(p),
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

  Widget _trailing(ColorScheme scheme, bool waiting, TripPattern? p) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (!waiting) ...[
            Text(p == null ? "—" : _timerLabel(p),
                style: TextStyle(
                    fontSize: 13,
                    color: scheme.onSurface.withValues(alpha: 0.5))),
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
          color: TransportMode.getColor(TransportMode.foot.name)
              .withValues(alpha: 0.2),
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
                        fontSize: 13,
                        color: scheme.onSurface.withValues(alpha: 0.55))),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _timerLabel(TripPattern p) {
    final until = minutesUntil(p.expectedStartTime);
    return until == "Now" ? "Now" : "in $until";
  }

  Widget _fromText() => Text(fromName,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600));

  Widget _toText(ColorScheme scheme) => Text(toName,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style:
          TextStyle(fontSize: 15, color: scheme.onSurface.withValues(alpha: 0.6)));

  Widget _skeleton(AppColors colors, double width, [double height = 15]) =>
      Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: colors.skeleton,
          borderRadius: BorderRadius.circular(6),
        ),
      );
}
