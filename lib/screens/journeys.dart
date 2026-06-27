import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:retur/models/journey.dart';
import 'package:retur/models/place.dart';
import 'package:retur/screens/journey_editor.dart';
import 'package:retur/screens/routine.dart';
import 'package:retur/theme.dart';
import 'package:retur/utils/journey_store.dart';
import 'package:retur/walkthrough/walkthrough.dart';

/// Lists the saved journeys, lets the user pick which one drives the widget,
/// and opens the editor to create/edit one.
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
  Place? _home;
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
    Place? home;
    try {
      journeys = await JourneyStore.load();
      places = await JourneyStore.placesById();
      active = await JourneyStore.activeId();
      routineEnabled = await JourneyStore.routineEnabled();
      promoDismissed = await JourneyStore.routinePromoDismissed();
      home = await JourneyStore.homePlace();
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
      _home = home;
      _loading = false;
    });
  }

  Future<JourneyDraft?> _openEditor(JourneyEditor editor) =>
      Navigator.push<JourneyDraft>(
          context, MaterialPageRoute(builder: (_) => editor));

  JourneyDraft _draftFor(Journey j) => JourneyDraft(
        id: j.id,
        from: _places[j.fromPlaceId]?.stop,
        to: _places[j.toPlaceId]?.stop,
        filter: j.filter,
        settings: j.settings,
      );

  Future<void> _edit(Journey journey) async {
    final draft = await _openEditor(JourneyEditor(draft: _draftFor(journey)));
    if (draft == null) return;
    final updated = await JourneyStore.updateJourney(journey.id!, draft);
    // only take over "active" if nothing is active yet, or we edited the
    // active one (re-push its updated data); otherwise switching is manual
    if (updated != null && (_noneActive() || updated.id == _activeId)) {
      await JourneyStore.activate(updated);
    }
    await _load();
  }

  Future<void> _create() async {
    final draft = await _openEditor(const JourneyEditor(isNew: true));
    if (draft == null) return;
    final created = await JourneyStore.createJourney(draft);
    if (_noneActive()) await JourneyStore.activate(created);
    // first-ever journey for a new user → nudge them to add the widget (once)
    if (!await JourneyStore.widgetPromptShown()) {
      await JourneyStore.setWidgetPromptShown(true);
      if (mounted) showAddWidgetSheet(context);
    }
    await _load();
  }

  bool _noneActive() =>
      _activeId == null || !_journeys.any((j) => j.id == _activeId);

  Future<void> _setActive(Journey journey) async {
    await JourneyStore.activate(journey);
    await _load();
  }

  Future<void> _delete(Journey journey) async {
    await JourneyStore.delete(journey);
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Journeys")),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                Expanded(
                  child: _journeys.isEmpty
                      ? _intro()
                      : ListView(
                          padding: const EdgeInsets.all(15),
                          children: [
                            _routineCard(),
                            ..._journeys.map(_journeyCard),
                          ],
                        ),
                ),
                if (_journeys.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(15, 0, 15, 15),
                    child: SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: _create,
                        child: const Padding(
                          padding: EdgeInsets.all(15),
                          child: Text("New journey"),
                        ),
                      ),
                    ),
                  ),
              ],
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

  Widget _pill(String text, Color color) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.18),
          borderRadius: BorderRadius.circular(AppRadius.pill),
        ),
        child: Text(text,
            style: TextStyle(
                color: color, fontWeight: FontWeight.bold, fontSize: 12)),
      );

  Future<void> _dismissRoutinePromo() async {
    await JourneyStore.setRoutinePromoDismissed(true);
    await _load();
  }

  Widget _routineCard() {
    final scheme = Theme.of(context).colorScheme;
    // Active card stays; the not-set-up promo can be dismissed (then Routine
    // lives in Settings).
    if (!_routineEnabled && _routinePromoDismissed) {
      return const SizedBox.shrink();
    }
    final active = _routineEnabled;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Card(
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadius.box),
          onTap: () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const RoutinePage()))
              .then((_) => _load()),
          child: Padding(
            padding: const EdgeInsets.all(kCardPadding),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Text("Routine",
                              style: TextStyle(
                                  fontSize: 16, fontWeight: FontWeight.bold)),
                          const SizedBox(width: 8),
                          active
                              ? _pill("On", scheme.primary)
                              : _pill("New", scheme.primary),
                          if (!active) ...[
                            const Spacer(),
                            GestureDetector(
                              onTap: _dismissRoutinePromo,
                              behavior: HitTestBehavior.opaque,
                              child: Icon(Icons.close,
                                  size: 16,
                                  color:
                                      scheme.onSurface.withValues(alpha: 0.4)),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 4),
                      if (active)
                        Row(
                          children: [
                            SvgPicture.asset('assets/house.svg', width: 10),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(_home?.stop.name ?? "",
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: Theme.of(context)
                                      .listTileTheme
                                      .subtitleTextStyle),
                            ),
                          ],
                        )
                      else
                        Text("Show the right journey based on your location",
                            style: Theme.of(context)
                                .listTileTheme
                                .subtitleTextStyle),
                    ],
                  ),
                ),
                if (active) ...[
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: scheme.primary.withValues(alpha: 0.18),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(Icons.chevron_right,
                        size: 18, color: scheme.primary),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _journeyCard(Journey journey) {
    final isActive = journey.id != null && journey.id == _activeId;
    final scheme = Theme.of(context).colorScheme;
    final accent = scheme.primary;

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Dismissible(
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
        child: Card(
          color: isActive
              ? AppColors.of(context).accentFill.withValues(alpha: 50 / 255)
              : null,
          child: InkWell(
            borderRadius: BorderRadius.circular(AppRadius.box),
            onTap: () => _edit(journey),
            child: Stack(
              children: [
                Padding(
                  padding: const EdgeInsets.all(kCardPadding),
                  child: Row(
                    children: [
                      _stopsRail(),
                      const SizedBox(width: 12),
                      Expanded(child: _stops(journey)),
                    ],
                  ),
                ),
                Positioned(
                  right: kCardPadding,
                  bottom: kCardPadding,
                  child: isActive
                      ? Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: accent.withValues(alpha: 0.18),
                            borderRadius: BorderRadius.circular(AppRadius.pill),
                          ),
                          child: Text("Active",
                              style: TextStyle(
                                  color: accent,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12)),
                        )
                      : TextButton(
                          onPressed: () => _setActive(journey),
                          style: TextButton.styleFrom(
                            minimumSize: Size.zero,
                            padding: const EdgeInsets.symmetric(
                                horizontal: 6, vertical: 4),
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            foregroundColor:
                                Theme.of(context).colorScheme.onSurfaceVariant,
                          ),
                          child: const Text("Set active",
                              style: TextStyle(
                                  fontSize: 12, fontWeight: FontWeight.w600)),
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _stopsRail() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SvgPicture.asset('assets/dot.svg', height: 10),
        Container(
            width: 2,
            height: 10,
            color: Theme.of(context).colorScheme.outlineVariant),
        SvgPicture.asset('assets/pin.svg', height: 14),
      ],
    );
  }

  Widget _stops(Journey journey) {
    const style = TextStyle(fontSize: 15);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(_places[journey.fromPlaceId]?.displayName ?? "?",
            maxLines: 1, overflow: TextOverflow.ellipsis, style: style),
        const SizedBox(height: 4),
        Text(_places[journey.toPlaceId]?.displayName ?? "?",
            maxLines: 1, overflow: TextOverflow.ellipsis, style: style),
      ],
    );
  }
}
