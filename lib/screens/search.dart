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

class Search extends StatefulWidget {
  final String? locationName;
  const Search({super.key, this.locationName});

  @override
  State<Search> createState() => _SearchState();
}

class _SearchState extends State<Search> {
  static const _suggestionHeight = 52.0;

  late TextEditingController textController;
  Future<SearchResponse>? searchResponse;
  List<Place> _places = [];
  final _debouncer = Debouncer(milliseconds: 500);

  @override
  void initState() {
    super.initState();

    textController = TextEditingController(text: widget.locationName);
    textController.addListener(_onTextChanged);
    _loadPlaces();
  }

  Future<void> _loadPlaces() async {
    final places = await JourneyStore.places();
    if (mounted) setState(() => _places = places);
  }

  void _onTextChanged() {
    // rebuild so the body swaps between suggestions-only and results
    setState(() {});
    if (textController.text.isEmpty) return;

    _debouncer.run(
      () {
        if (mounted) {
          setState(() {
            searchResponse = _search(textController.text);
          });
        }
      },
    );
  }

  @override
  void dispose() {
    _debouncer.cancel();
    textController.removeListener(_onTextChanged);
    textController.dispose();
    super.dispose();
  }

  String getURL(String text, {String lang = "no", int size = 20}) {
    return "${Queries.geocoderBaseUrl}/autocomplete?lang=$lang&text=$text&size=$size";
  }

  Future<SearchResponse> _search(String text) async {
    final url = getURL(text);
    final headers = Queries.headers;

    final response = await http.get(Uri.parse(url), headers: headers);
    return SearchResponse.fromJson(jsonDecode(utf8.decode(response.bodyBytes)));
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
                      controller: textController,
                      decoration: InputDecoration(
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(AppRadius.box),
                        ),
                        suffixIcon: IconButton(
                          onPressed: textController.clear,
                          icon: const Icon(Icons.clear),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              Expanded(
                child: QuickReturnHeader(
                  // re-keyed on clear so a hidden header springs back when the
                  // results go away
                  key: ValueKey(textController.text.isEmpty),
                  header: _places.isEmpty
                      ? const SizedBox.shrink()
                      : Padding(
                          padding: const EdgeInsets.symmetric(vertical: 15),
                          child: SizedBox(
                              height: _suggestionHeight, child: _suggestions()),
                        ),
                  builder: (context, topInset) => textController.text.isEmpty
                      ? const SizedBox.shrink()
                      : _results(topInset),
                ),
              ),
            ],
          ),
        ),
      ),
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
          onTap: () => Navigator.pop(context, p.stop),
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
                      showTransport: false),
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
      future: searchResponse,
      builder: (context, snapshot) {
        if (snapshot.hasError) return Text(snapshot.error.toString());
        if (!snapshot.hasData) return const SizedBox.shrink();
        final features = snapshot.data!.features;
        return ListView.builder(
          padding: EdgeInsets.only(top: topInset),
          itemCount: features.length,
          itemBuilder: (context, index) => LocationCard(
            feature: features[index],
            onTap: () =>
                Navigator.pop(context, StopPlace.fromFeature(features[index])),
          ),
        );
      },
    );
  }
}
