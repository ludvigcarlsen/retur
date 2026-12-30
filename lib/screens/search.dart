import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:retur/models/place.dart';
import 'package:retur/models/searchresponse.dart';
import 'package:retur/theme.dart';
import 'package:retur/utils/debouncer.dart';
import 'package:retur/utils/journey_store.dart';
import 'package:retur/utils/routine_permissions.dart';
import 'package:retur/utils/queries.dart';
import 'package:retur/widgets/brand_mark.dart';
import 'package:retur/widgets/location_glyph.dart';
import 'package:retur/widgets/locationitemcard.dart';
import 'package:retur/widgets/quick_return_header.dart';
import 'package:retur/widgets/shimmer.dart';

import '../models/journey.dart';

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

/// Stop picker body shared by the standalone [Search] page and the combined
/// journey setup. Empty query shows a pill row (your location + saved places)
/// over nearby stops; a typed query shows debounced Entur geocoder results.
class StopSearchResults extends StatefulWidget {
  const StopSearchResults({
    super.key,
    required this.query,
    required this.onPick,
    this.bottomInset = 0,
  });

  final String query;
  final void Function(StopPlace) onPick;
  final double bottomInset;

  @override
  State<StopSearchResults> createState() => _StopSearchResultsState();
}

class _StopSearchResultsState extends State<StopSearchResults> {
  static const _pillHeight = 38.0;
  static const _rowGap = 15.0;

  Future<SearchResponse>? _response;
  List<Place> _places = [];
  final _debouncer = Debouncer(milliseconds: 500);

  bool _locating = false;
  List<Feature>? _nearby;

  @override
  void initState() {
    super.initState();
    _loadPlaces();
    if (widget.query.isNotEmpty) {
      _response = _search(widget.query);
    } else {
      _autoNearby();
    }
  }

  @override
  void didUpdateWidget(StopSearchResults old) {
    super.didUpdateWidget(old);
    if (old.query == widget.query) return;
    if (widget.query.isEmpty) {
      _debouncer.cancel();
      setState(() => _response = null);
      if (_nearby == null && !_locating) _autoNearby();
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
    if (mounted) setState(() => _places = places);
  }

  Future<void> _autoNearby() async {
    if ((await RoutinePermissions.read()).foregroundGranted) _resolveNearby();
  }

  Future<void> _resolveNearby() async {
    if (!(await RoutinePermissions.requestForeground()).foregroundGranted) {
      return;
    }
    if (!mounted) return;
    setState(() => _locating = true);
    try {
      final origin = await Geolocator.getCurrentPosition();
      final nearby = await _reverse(origin.latitude, origin.longitude);
      if (!mounted) return;
      setState(() {
        _nearby = nearby.features;
        _locating = false;
      });
    } catch (_) {
      if (mounted) setState(() => _locating = false);
    }
  }

  Future<SearchResponse> _search(String text) async {
    final url =
        "${Queries.geocoderBaseUrl}/autocomplete?lang=no&text=${Uri.encodeQueryComponent(text)}&size=20";
    final response = await http.get(Uri.parse(url), headers: Queries.headers);
    return SearchResponse.fromJson(jsonDecode(utf8.decode(response.bodyBytes)));
  }

  Future<SearchResponse> _reverse(double latitude, double longitude) async {
    final response = await http.get(
        Uri.parse(Queries.reverse(latitude, longitude)),
        headers: Queries.headers);
    return SearchResponse.fromJson(jsonDecode(utf8.decode(response.bodyBytes)));
  }

  @override
  Widget build(BuildContext context) {
    return QuickReturnHeader(
      key: ValueKey(widget.query.isEmpty),
      header: widget.query.isEmpty
          ? _suggestionRow()
          : const SizedBox.shrink(),
      builder: (context, topInset) => widget.query.isEmpty
          ? _resting(topInset)
          : _results(topInset),
    );
  }

  Widget _suggestionRow() {
    final showLocation = _nearby == null && !_locating;
    final places = [..._places]..sort((a, b) {
        final byLabel =
            (a.label == null ? 1 : 0).compareTo(b.label == null ? 1 : 0);
        return byLabel != 0 ? byLabel : a.id.compareTo(b.id);
      });
    final count = (showLocation ? 1 : 0) + places.length;
    if (count == 0) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: _rowGap),
      child: SizedBox(
        height: _pillHeight,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: EdgeInsets.zero,
          itemCount: count,
          separatorBuilder: (_, __) => const SizedBox(width: 8),
          itemBuilder: (_, i) {
            if (showLocation && i == 0) return _locationPill();
            return _placePill(places[i - (showLocation ? 1 : 0)]);
          },
        ),
      ),
    );
  }

  Widget _locationPill() {
    final scheme = Theme.of(context).colorScheme;
    return _pill(
      color: scheme.primary.withValues(alpha: 0.14),
      onTap: _resolveNearby,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.near_me, size: 16, color: scheme.primary),
          const SizedBox(width: 8),
          Text('Your location', style: TextStyle(color: scheme.primary)),
        ],
      ),
    );
  }

  Widget _placePill(Place p) {
    return _pill(
      onTap: () => widget.onPick(p.stop),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          LocationGlyph(
              id: p.stop.id,
              category: p.stop.category,
              size: 16,
              showTransport: false),
          const SizedBox(width: 8),
          Text(p.displayName, maxLines: 1, overflow: TextOverflow.ellipsis),
        ],
      ),
    );
  }

  Widget _pill(
      {required Widget child, required VoidCallback onTap, Color? color}) {
    return Material(
      color: color ?? Theme.of(context).colorScheme.surfaceContainerHighest,
      shape: const StadiumBorder(),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          height: _pillHeight,
          alignment: Alignment.center,
          constraints: const BoxConstraints(minWidth: 84),
          padding: const EdgeInsets.symmetric(horizontal: 15),
          child: child,
        ),
      ),
    );
  }

  double _bodyTop(double topInset) => topInset > 0 ? topInset : _rowGap;

  Widget _resting(double topInset) {
    if (_locating) return _skeletonList(topInset, header: 'Nearby');
    final nearby = _nearby;
    if (nearby != null && nearby.isNotEmpty) {
      return _nearbyList(topInset, nearby);
    }
    return _emptyMark();
  }

  Widget _emptyMark() {
    return Center(
      child: BrandMark(
        height: 44,
        color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.08),
      ),
    );
  }

  Widget _nearbyList(double topInset, List<Feature> nearby) {
    return ListView.builder(
      padding: EdgeInsets.only(top: _bodyTop(topInset), bottom: widget.bottomInset),
      itemCount: nearby.length + 1,
      itemBuilder: (context, i) {
        if (i == 0) return _sectionLabel('Nearby');
        final feature = nearby[i - 1];
        return LocationCard(
          feature: feature,
          onTap: () => widget.onPick(StopPlace.fromFeature(feature)),
        );
      },
    );
  }

  Widget _results(double topInset) {
    return FutureBuilder(
      future: _response,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return _skeletonList(topInset);
        }
        if (snapshot.hasError) {
          return _message(
              "Couldn't search. Check your connection and try again.");
        }
        if (!snapshot.hasData) return const SizedBox.shrink();
        final features = snapshot.data!.features;
        if (features.isEmpty) {
          return _message("We couldn't find anything for that search.");
        }
        return ListView.builder(
          padding: EdgeInsets.only(top: _bodyTop(topInset), bottom: widget.bottomInset),
          itemCount: features.length,
          itemBuilder: (context, index) => LocationCard(
            feature: features[index],
            onTap: () => widget.onPick(StopPlace.fromFeature(features[index])),
          ),
        );
      },
    );
  }

  Widget _skeletonList(double topInset, {String? header}) {
    return Shimmer(
      child: ListView(
        padding: EdgeInsets.only(top: _bodyTop(topInset), bottom: widget.bottomInset),
        children: [
          if (header != null) _sectionLabel(header),
          for (var i = 0; i < 5; i++) _skeletonRow(),
        ],
      ),
    );
  }

  Widget _skeletonRow() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: const [
        Padding(
          padding: EdgeInsets.symmetric(vertical: 10),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Bone(140, 15),
                  SizedBox(height: 8),
                  Bone(80, 12),
                ],
              ),
              Bone(22, 22, radius: AppRadius.pill),
            ],
          ),
        ),
        Divider(thickness: 1),
      ],
    );
  }

  Widget _sectionLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(top: 6, bottom: 2),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 12.5,
          fontWeight: FontWeight.w600,
          color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.5),
        ),
      ),
    );
  }

  Widget _message(String text) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Text(
          text,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.5),
          ),
        ),
      ),
    );
  }
}
