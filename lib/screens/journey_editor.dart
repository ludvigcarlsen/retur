import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:retur/theme.dart';
import 'package:flutter_svg/svg.dart';
import 'package:retur/models/trip_settings.dart';
import 'package:retur/models/journey.dart';
import 'package:retur/models/tripresponse.dart';
import 'package:retur/screens/search.dart';
import 'package:retur/utils/journey_store.dart';
import 'package:http/http.dart' as http;
import 'package:home_widget/home_widget.dart';
import 'package:retur/widgets/pull_refresh_state.dart';
import 'package:retur/widgets/quick_return_header.dart';
import 'package:retur/widgets/trip_settings_view.dart';
import 'package:retur/widgets/modal_wrapper.dart';

import '../models/trip_filter.dart';
import '../utils/queries.dart';
import '../widgets/trip_filter_view.dart';
import '../widgets/tripinputcard.dart';

class JourneyEditor extends StatefulWidget {
  /// Edits an existing journey via [draft], or starts blank when [isNew]. Pops
  /// with a [JourneyDraft] so the caller (the Journeys list) can persist it.
  const JourneyEditor({super.key, this.draft, this.isNew = false});

  final JourneyDraft? draft;
  final bool isNew;

  @override
  State<JourneyEditor> createState() => _JourneyEditorState();
}

class _JourneyEditorState extends State<JourneyEditor> {
  Future<TripResponse?>? tripResponse;
  TripFilter filter = TripFilter.def();
  TripSettings settings = TripSettings.def();
  StopPlace? from, to;
  String? _id; // carried through so the journey keeps its identity
  Map<String, String> _labels = {}; // stop id -> favorite label

  @override
  void initState() {
    HomeWidget.setAppGroupId('group.returwidget');
    super.initState();
    _loadLabels();
    final draft = widget.draft;
    if (draft != null) {
      _id = draft.id;
      from = draft.from;
      to = draft.to;
      filter = draft.filter;
      settings = draft.settings;
      tripResponse = getTrip();
    }
  }

  Future<void> _loadLabels() async {
    final places = await JourneyStore.places();
    if (!mounted) return;
    setState(() {
      _labels = {
        for (final p in places)
          if (p.label != null && p.stop.id != null) p.stop.id!: p.label!
      };
    });
  }

  String? _labelFor(StopPlace? s) => s?.id == null ? null : _labels[s!.id];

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
  }

  JourneyDraft? _currentData() {
    if (from == null || to == null) return null;
    return JourneyDraft(
        id: _id, from: from, to: to, settings: settings, filter: filter);
  }

  Future<TripResponse?> getTrip() async {
    if (from == null || to == null) return null;
    final String baseUrl = Queries.journeyPlannerV3BaseUrl;
    final headers = Queries.headers;
    final String query = Queries.trip(from!, to!, filter);
    final response = await http.post(
      Uri.parse(baseUrl),
      headers: headers,
      body: json.encode({'query': query}),
    );

    return TripResponse.fromJson(jsonDecode(utf8.decode(response.bodyBytes)));
  }

  void onFilterUpdate(TripFilter? newFilter) {
    if (newFilter == null || filter.equals(newFilter)) return;

    setState(() {
      filter = newFilter;
      tripResponse = getTrip();
    });
  }

  void onSettingsUpdate(TripSettings? newSettings) {
    if (newSettings == null || settings.equals(newSettings)) {
      return;
    }

    setState(() => settings = newSettings);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar:
          AppBar(title: Text(widget.isNew ? "New journey" : "Edit journey")),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(15.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Stack(
                alignment: Alignment.center,
                children: [
                  TripInputCard(
                    fromName: _labelFor(from) ?? from?.name,
                    toName: _labelFor(to) ?? to?.name,
                    onFromTap: () => _pick(isFrom: true),
                    onToTap: () => _pick(isFrom: false),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(10),
                    child: Row(
                      children: [
                        Column(
                          children: [
                            SvgPicture.asset('assets/dot.svg', height: 13),
                            Container(
                              width: 2,
                              height: 32, // TODO dynamic solution
                              color:
                                  Theme.of(context).colorScheme.outlineVariant,
                            ),
                            SvgPicture.asset(
                              'assets/pin.svg',
                              height: 18,
                            )
                          ],
                        ),
                        const Spacer(),
                        SwapButton(
                          onPressed: () {
                            StopPlace? temp = from;
                            setState(() {
                              from = to;
                              to = temp;
                              tripResponse = getTrip();
                            });
                          },
                        ),
                      ],
                    ),
                  ),
                ],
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
                              builder: (BuildContext context) {
                                return ModalWrapper(
                                  child: TripFilterView(
                                      current: TripFilter.from(filter)),
                                );
                              },
                            ).then((newFilter) {
                              onFilterUpdate(newFilter);
                            });
                          },
                          text: "Filter",
                          child: const Icon(Icons.tune, size: 20),
                        ),
                        const SizedBox(width: 15.0),
                        FlexButton(
                          onPressed: () {
                            showModalBottomSheet(
                              isScrollControlled: true,
                              useSafeArea: true,
                              context: context,
                              builder: (BuildContext context) {
                                return ModalWrapper(
                                  child: TripSettingsView(
                                    settings: TripSettings.from(settings),
                                  ),
                                );
                              },
                            ).then((value) => onSettingsUpdate(value));
                          },
                          text: "Settings",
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
              const SizedBox(height: 15.0),
              SaveButton(
                onPressed: () {
                  final data = _currentData();
                  if (data == null) return;
                  Navigator.pop(context, data);
                },
              ),
            ],
          ),
        ),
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

class SaveButton extends StatelessWidget {
  final Function()? onPressed;

  const SaveButton({super.key, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return ElevatedButton(
      onPressed: onPressed,
      child: const Padding(
        padding: EdgeInsets.all(15),
        child: Text("Save"),
      ),
    );
  }
}

class SwapButton extends StatelessWidget {
  final Function()? onPressed;
  const SwapButton({super.key, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return ElevatedButton(
      style: ButtonStyle(
          padding: const WidgetStatePropertyAll(EdgeInsets.all(8)),
          minimumSize: const WidgetStatePropertyAll(Size.zero),
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadius.box),
            ),
          ),
          backgroundColor: WidgetStatePropertyAll(
              Theme.of(context).colorScheme.secondaryContainer)),
      onPressed: onPressed,
      child: const RotatedBox(quarterTurns: 1, child: Icon(Icons.sync_alt)),
    );
  }
}
