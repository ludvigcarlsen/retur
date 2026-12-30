import 'package:flutter/material.dart';
import 'package:retur/l10n/l10n.dart';
import 'package:retur/models/trip_settings.dart';
import 'package:retur/models/journey.dart';
import 'package:retur/models/tripresponse.dart';
import 'package:retur/screens/search.dart';
import 'package:retur/theme.dart';
import 'package:retur/utils/journey_store.dart';
import 'package:retur/utils/trip_service.dart';
import 'package:home_widget/home_widget.dart';
import 'package:retur/widgets/pull_refresh_state.dart';
import 'package:retur/widgets/quick_return_header.dart';
import 'package:retur/widgets/trip_settings_view.dart';
import 'package:retur/widgets/modal_wrapper.dart';

import '../models/trip_filter.dart';
import '../widgets/trip_filter_view.dart';
import '../widgets/tripinputcard.dart';

class JourneyEditor extends StatefulWidget {
  const JourneyEditor({super.key, this.journeyId, this.isNew = false});

  final String? journeyId;
  final bool isNew;

  @override
  State<JourneyEditor> createState() => _JourneyEditorState();
}

class _JourneyEditorState extends State<JourneyEditor> {
  Future<TripResponse?>? tripResponse;
  TripFilter filter = TripFilter.def();
  TripSettings settings = TripSettings.def();
  StopPlace? from, to;
  bool _isActive = false;
  bool _loading = true;
  bool _adding = false;
  Map<String, String> _labels = {};

  @override
  void initState() {
    HomeWidget.setAppGroupId('group.returwidget');
    super.initState();
    _init();
  }

  Future<void> _init() async {
    await _loadLabels();
    final id = widget.journeyId;
    if (id != null) {
      final draft = await JourneyStore.draftById(id);
      final activeId = await JourneyStore.activeId();
      if (draft != null) {
        from = draft.from;
        to = draft.to;
        filter = draft.filter;
        settings = draft.settings;
        _isActive = activeId == id;
        tripResponse = getTrip();
      }
    }
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _loadLabels() async {
    final places = await JourneyStore.places();
    if (!mounted) return;
    _labels = {
      for (final p in places)
        if (p.label != null) p.stop.id: p.label!
    };
  }

  String? _labelFor(StopPlace? s) => s?.id == null ? null : _labels[s!.id];

  bool get _bothSet => from != null && to != null;

  Future<void> _pick({required bool isFrom}) async {
    final current = isFrom ? from : to;
    final stop = await Navigator.push<StopPlace>(
      context,
      MaterialPageRoute(builder: (_) => Search(locationName: current?.name)),
    );
    if (stop == null) return;
    setState(() {
      if (isFrom) {
        from = stop;
      } else {
        to = stop;
      }
      tripResponse = getTrip();
    });
    _autosave();
  }

  Future<void> _autosave() async {
    if (widget.isNew || widget.journeyId == null || !_bothSet) return;
    await JourneyStore.updateJourney(
        widget.journeyId!,
        JourneyDraft(
            id: widget.journeyId,
            from: from,
            to: to,
            filter: filter,
            settings: settings));
    if (_isActive) await JourneyStore.activateById(widget.journeyId!);
  }

  Future<TripResponse?> getTrip() async {
    if (!_bothSet) return null;
    return fetchTrip(from!, to!, filter);
  }

  void onFilterUpdate(TripFilter? newFilter) {
    if (newFilter == null || filter.equals(newFilter)) return;
    setState(() {
      filter = newFilter;
      tripResponse = getTrip();
    });
    _autosave();
  }

  void onSettingsUpdate(TripSettings? newSettings) {
    if (newSettings == null || settings.equals(newSettings)) return;
    setState(() => settings = newSettings);
    _autosave();
  }

  Future<void> _addJourney() async {
    if (_adding) return;
    setState(() => _adding = true);
    try {
      final created = await JourneyStore.createJourney(
          JourneyDraft(from: from, to: to, filter: filter, settings: settings));
      await JourneyStore.activateIfNone(created);
      if (mounted) Navigator.pop(context);
    } finally {
      if (mounted) setState(() => _adding = false);
    }
  }

  Future<void> _showOnWidget() async {
    if (widget.journeyId != null) {
      await JourneyStore.activateById(widget.journeyId!);
    }
    if (mounted) Navigator.pop(context);
  }

  Future<void> _delete() async {
    final l10n = context.l10n;
    final fromLabel = _labelFor(from) ?? from?.name;
    final toLabel = _labelFor(to) ?? to?.name;
    final body = (fromLabel != null && toLabel != null)
        ? l10n.deleteJourneyBodyNamed(fromLabel, toLabel)
        : l10n.deleteJourneyBodyGeneric;
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.deleteJourneyTitle),
        content: Text(body),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(l10n.cancel)),
          ElevatedButton(
              style: destructiveButtonStyle(context),
              onPressed: () => Navigator.pop(context, true),
              child: Text(l10n.delete)),
        ],
      ),
    );
    if (confirm != true) return;
    final journey = await JourneyStore.byId(widget.journeyId!);
    if (journey != null) await JourneyStore.delete(journey);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.isNew
            ? context.l10n.journeyNewTitle
            : context.l10n.journeyEditTitle),
        actions: [
          if (!widget.isNew && widget.journeyId != null)
            PopupMenuButton<String>(
              enabled: !_loading,
              icon: const Icon(Icons.more_vert),
              offset: const Offset(0, 8),
              constraints: const BoxConstraints(minWidth: 200),
              onSelected: (value) {
                if (value == 'delete') _delete();
              },
              itemBuilder: (context) {
                final error = Theme.of(context).colorScheme.error;
                return [
                  PopupMenuItem(
                    value: 'delete',
                    child: Row(
                      children: [
                        Icon(Icons.delete_outline, size: 20, color: error),
                        const SizedBox(width: 12),
                        Text(context.l10n.deleteJourneyAction,
                            style: TextStyle(color: error)),
                      ],
                    ),
                  ),
                ];
              },
            ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(15.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TripInputHeader(
                      fromName: _labelFor(from) ?? from?.name,
                      toName: _labelFor(to) ?? to?.name,
                      onFromTap: () => _pick(isFrom: true),
                      onToTap: () => _pick(isFrom: false),
                      onSwap: () {
                        final temp = from;
                        setState(() {
                          from = to;
                          to = temp;
                          tripResponse = getTrip();
                        });
                        _autosave();
                      },
                    ),
                    const SizedBox(height: 10.0),
                    Expanded(
                      child: QuickReturnHeader(
                        header: Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              FlexButton(
                                onPressed: () {
                                  showModalBottomSheet(
                                    isScrollControlled: true,
                                    useSafeArea: true,
                                    context: context,
                                    builder: (context) => ModalWrapper(
                                      child: TripFilterView(
                                          current: TripFilter.from(filter)),
                                    ),
                                  ).then((v) => onFilterUpdate(v));
                                },
                                text: context.l10n.filter,
                                child: const Icon(Icons.tune, size: 20),
                              ),
                              const SizedBox(width: 15.0),
                              FlexButton(
                                onPressed: () {
                                  showModalBottomSheet(
                                    isScrollControlled: true,
                                    useSafeArea: true,
                                    context: context,
                                    builder: (context) => ModalWrapper(
                                      child: TripSettingsView(
                                        settings: TripSettings.from(settings),
                                      ),
                                    ),
                                  ).then((v) => onSettingsUpdate(v));
                                },
                                text: context.l10n.settingsTitle,
                                child: const Icon(Icons.settings, size: 20),
                              ),
                            ],
                          ),
                        ),
                        builder: (context, topInset) => tripResponse == null
                            ? const SizedBox.shrink()
                            : PullRefreshPage(
                                futureNumbersList: tripResponse!,
                                getTrip: getTrip,
                                includeFirstWalk: settings.includeFirstWalk,
                                topPadding: topInset,
                              ),
                      ),
                    ),
                    _cta(),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _cta() {
    if (widget.isNew) {
      return Padding(
        padding: const EdgeInsets.only(top: 15),
        child: _CtaButton(
          label: context.l10n.addJourney,
          onPressed: _bothSet && !_adding ? _addJourney : null,
        ),
      );
    }
    if (_isActive) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 15),
      child: _CtaButton(
          label: context.l10n.showOnWidget, onPressed: _showOnWidget),
    );
  }
}

class _CtaButton extends StatelessWidget {
  const _CtaButton({required this.label, this.onPressed});

  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return ElevatedButton(
      onPressed: onPressed,
      child: Padding(
        padding: const EdgeInsets.all(15),
        child: Text(label),
      ),
    );
  }
}

class FlexButton extends StatelessWidget {
  final String text;
  final Widget child;
  final Function()? onPressed;
  final int flex;

  const FlexButton(
      {super.key,
      this.flex = 1,
      required this.onPressed,
      required this.text,
      required this.child});

  @override
  Widget build(BuildContext context) {
    return Flexible(
      flex: flex,
      child: ElevatedButton(
        onPressed: onPressed,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            child,
            const SizedBox(width: 5.0),
            Text(text),
          ],
        ),
      ),
    );
  }
}
