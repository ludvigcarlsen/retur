import 'package:flutter/material.dart';
import 'package:retur/models/place.dart';
import 'package:retur/theme.dart';
import 'package:retur/utils/journey_store.dart';
import 'package:retur/widgets/location_glyph.dart';
import 'package:retur/widgets/modal_wrapper.dart';

class FavoritesPage extends StatefulWidget {
  const FavoritesPage({super.key});

  @override
  State<FavoritesPage> createState() => _FavoritesPageState();
}

class _FavoritesPageState extends State<FavoritesPage> {
  List<Place> _places = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final places = await JourneyStore.places();
    places.sort((a, b) =>
        a.displayName.toLowerCase().compareTo(b.displayName.toLowerCase()));
    if (!mounted) return;
    setState(() {
      _places = places;
      _loading = false;
    });
  }

  Future<void> _edit(Place p) async {
    final result = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => ModalWrapper(child: _NameSheet(initial: p.label)),
    );
    if (result == null) return;
    final label = result.trim();
    await JourneyStore.renamePlace(p.id, label.isEmpty ? null : label);
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("My places")),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _places.isEmpty
              ? const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Text(
                      "Places from your journeys show up here, so you can name them — like Home or Work.",
                      textAlign: TextAlign.center,
                      style: TextStyle(height: 1.4),
                    ),
                  ),
                )
              : ListView(
                  padding: const EdgeInsets.all(15),
                  children: [for (final p in _places) _placeCard(p)],
                ),
    );
  }

  Widget _placeCard(Place p) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Card(
        child: InkWell(
          onTap: () => _edit(p),
          borderRadius: BorderRadius.circular(AppRadius.box),
          child: Container(
            constraints: const BoxConstraints(minHeight: kCardMinHeight),
            padding: const EdgeInsets.symmetric(horizontal: kCardPadding),
            child: Row(
              children: [
                LocationGlyph(
                    id: p.stop.id,
                    category: p.stop.category,
                    showTransport: false),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(p.displayName,
                          style: Theme.of(context).textTheme.bodyLarge),
                      if (p.label != null)
                        Text(p.stop.name,
                            style: Theme.of(context)
                                .listTileTheme
                                .subtitleTextStyle),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                ElevatedButton(
                  onPressed: () => _edit(p),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.all(10),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: const Icon(Icons.edit, size: 18),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NameSheet extends StatefulWidget {
  const _NameSheet({this.initial});

  final String? initial;

  @override
  State<_NameSheet> createState() => _NameSheetState();
}

class _NameSheetState extends State<_NameSheet> {
  late final _controller = TextEditingController(text: widget.initial ?? "");

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _save() => Navigator.pop(context, _controller.text);

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text("Give your place a name",
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        const SizedBox(height: 14),
        TextField(
          controller: _controller,
          autofocus: true,
          textCapitalization: TextCapitalization.sentences,
          onSubmitted: (_) => _save(),
          decoration: InputDecoration(
            border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(AppRadius.box)),
            suffixIcon: IconButton(
              onPressed: () => setState(_controller.clear),
              icon: const Icon(Icons.clear),
            ),
          ),
        ),
        const SizedBox(height: 30),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: _save,
            child: const Padding(
              padding: EdgeInsets.all(15),
              child: Text("Save"),
            ),
          ),
        ),
      ],
    );
  }
}
