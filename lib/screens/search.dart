import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:retur/theme.dart';
import 'package:http/http.dart' as http;
import 'package:retur/models/place.dart';
import 'package:retur/models/searchresponse.dart';
import 'package:retur/utils/debouncer.dart';
import 'package:retur/utils/journey_store.dart';
import 'package:retur/utils/queries.dart';
import 'package:retur/widgets/location_glyph.dart';
import 'package:retur/widgets/locationitemcard.dart';
import 'package:retur/widgets/quick_return_header.dart';

import '../models/journey.dart';

/// Full-page stop picker: a search bar that pops the chosen [StopPlace].
class Search extends StatefulWidget {
  final String? locationName;
  const Search({super.key, this.locationName});

  @override
  State<Search> createState() => _SearchState();
}

class _SearchState extends State<Search> {
  late final TextEditingController _controller =
      TextEditingController(text: widget.locationName);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(15.0),
          child: Column(
            children: [
              Row(
                children: [
                  IconButton(
                    alignment: Alignment.centerLeft,
                    onPressed: () => Navigator.pop(context, null),
                    icon: const Icon(Icons.arrow_back_ios_new),
                    iconSize: 20,
                  ),
                  Expanded(
                    child: TextField(
                      autofocus: true,
                      controller: _controller,
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(AppRadius.box),
                        ),
                        suffixIcon: IconButton(
                          onPressed: () {
                            _controller.clear();
                            setState(() {});
                          },
                          icon: const Icon(Icons.clear),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              Expanded(
                child: StopSearchResults(
                  query: _controller.text,
                  onPick: (stop) => Navigator.pop(context, stop),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Debounced Entur stop search: a row of saved-place suggestions above the
/// geocoder results, driven by [query] and reporting the pick via [onPick].
/// Shared by the standalone [Search] page and the combined journey setup.
class StopSearchResults extends StatefulWidget {
  const StopSearchResults({
    super.key,
    required this.query,
    required this.onPick,
  });

  final String query;
  final void Function(StopPlace) onPick;

  @override
  State<StopSearchResults> createState() => _StopSearchResultsState();
}

class _StopSearchResultsState extends State<StopSearchResults> {
  static const _suggestionHeight = 52.0;

  Future<SearchResponse>? _response;
  List<Place> _places = [];
  Map<String, PlaceKind> _kinds = {};
  final _debouncer = Debouncer(milliseconds: 500);

  @override
  void initState() {
    super.initState();
    _loadPlaces();
    if (widget.query.isNotEmpty) _response = _search(widget.query);
  }

  @override
  void didUpdateWidget(StopSearchResults old) {
    super.didUpdateWidget(old);
    if (old.query == widget.query) return;
    if (widget.query.isEmpty) {
      _debouncer.cancel();
      setState(() => _response = null);
      return;
    }
    _debouncer.run(() {
      if (!mounted) return;
      final response = _search(widget.query);
      setState(() {
        _response = response;
      });
    });
  }

  @override
  void dispose() {
    _debouncer.cancel();
    super.dispose();
  }

  Future<void> _loadPlaces() async {
    final places = await JourneyStore.places();
    final kinds = await JourneyStore.placeKinds();
    if (mounted) {
      setState(() {
        _places = places;
        _kinds = kinds;
      });
    }
  }

  Future<SearchResponse> _search(String text) async {
    final url =
        "${Queries.geocoderBaseUrl}/autocomplete?lang=no&text=$text&size=20";
    final response = await http.get(Uri.parse(url), headers: Queries.headers);
    return SearchResponse.fromJson(jsonDecode(utf8.decode(response.bodyBytes)));
  }

  @override
  Widget build(BuildContext context) {
    return QuickReturnHeader(
      // re-keyed on clear so a hidden header springs back when results go away
      key: ValueKey(widget.query.isEmpty),
      header: _places.isEmpty
          ? const SizedBox.shrink()
          : Padding(
              padding: const EdgeInsets.symmetric(vertical: 15),
              child:
                  SizedBox(height: _suggestionHeight, child: _suggestions()),
            ),
      builder: (context, topInset) =>
          widget.query.isEmpty ? const SizedBox.shrink() : _results(topInset),
    );
  }

  Widget _suggestions() {
    final items = [..._places]..sort((a, b) {
        final byLabel =
            (a.label == null ? 1 : 0).compareTo(b.label == null ? 1 : 0);
        return byLabel != 0 ? byLabel : a.id.compareTo(b.id);
      });
    return ListView.separated(
      scrollDirection: Axis.horizontal,
      padding: EdgeInsets.zero,
      itemCount: items.length,
      separatorBuilder: (_, __) => const SizedBox(width: 10),
      itemBuilder: (_, i) => _suggestionCard(items[i]),
    );
  }

  Widget _suggestionCard(Place p) {
    return ConstrainedBox(
      constraints: const BoxConstraints(minWidth: 96),
      child: Card(
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadius.box),
          onTap: () => widget.onPick(p.stop),
          child: SizedBox(
            height: _suggestionHeight,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  LocationGlyph(
                      id: p.stop.id,
                      category: p.stop.category,
                      size: 16,
                      showTransport: false,
                      kind: _kinds[p.id]),
                  const SizedBox(width: 8),
                  Text(p.displayName,
                      maxLines: 1, overflow: TextOverflow.ellipsis),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _results(double topInset) {
    return FutureBuilder(
      future: _response,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Padding(
            padding: const EdgeInsets.only(top: 24),
            child: Text("Couldn't search. Check your connection and try again.",
                textAlign: TextAlign.center,
                style: TextStyle(
                    color: Theme.of(context)
                        .colorScheme
                        .onSurface
                        .withValues(alpha: 0.5))),
          );
        }
        if (!snapshot.hasData) return const SizedBox.shrink();
        final features = snapshot.data!.features;
        return ListView.builder(
          padding: EdgeInsets.only(top: topInset),
          itemCount: features.length,
          itemBuilder: (context, index) => LocationCard(
            feature: features[index],
            onTap: () => widget.onPick(StopPlace.fromFeature(features[index])),
          ),
        );
      },
    );
  }
}
