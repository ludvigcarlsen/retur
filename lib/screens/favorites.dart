import 'package:flutter/material.dart';
import 'package:retur/models/place.dart';
import 'package:retur/theme.dart';
import 'package:retur/utils/journey_store.dart';
import 'package:retur/widgets/location_glyph.dart';

class FavoritesPage extends StatefulWidget {
  const FavoritesPage({super.key});

  @override
  State<FavoritesPage> createState() => _FavoritesPageState();
}

class _FavoritesPageState extends State<FavoritesPage> {
  List<Place> _places = [];
  bool _loading = true;
  String? _editingId;
  TextEditingController? _controller;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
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

  Future<void> _startEdit(Place p) async {
    if (_editingId == p.id) return;
    if (_editingId != null) await _commit();
    setState(() {
      _editingId = p.id;
      _controller = TextEditingController(text: p.label ?? "");
    });
  }

  Future<void> _commit() async {
    final id = _editingId;
    final controller = _controller;
    if (id == null || controller == null) return;
    final label = controller.text.trim();
    setState(() {
      _editingId = null;
      _controller = null;
    });
    controller.dispose();
    await JourneyStore.renamePlace(id, label.isEmpty ? null : label);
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
    final scheme = Theme.of(context).colorScheme;
    final editing = _editingId == p.id;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Card(
        shape: editing
            ? RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadius.box),
                side: BorderSide(color: scheme.primary, width: 1.5),
              )
            : null,
        child: InkWell(
          onTap: editing ? null : () => _startEdit(p),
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
                Expanded(child: editing ? _editBody(p) : _nameBody(p)),
                const SizedBox(width: 8),
                ElevatedButton(
                  onPressed: editing ? _commit : () => _startEdit(p),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.all(10),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: Icon(editing ? Icons.check : Icons.edit, size: 18),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _nameBody(Place p) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(p.displayName, style: Theme.of(context).textTheme.bodyLarge),
        if (p.label != null)
          Text(p.stop.name,
              style: Theme.of(context).listTileTheme.subtitleTextStyle),
      ],
    );
  }

  Widget _editBody(Place p) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: _controller,
          autofocus: true,
          textCapitalization: TextCapitalization.sentences,
          onSubmitted: (_) => _commit(),
          cursorColor: Theme.of(context).colorScheme.primary,
          style: Theme.of(context).textTheme.bodyLarge,
          decoration: const InputDecoration(
            isDense: true,
            contentPadding: EdgeInsets.zero,
            border: InputBorder.none,
            hintText: "Name",
          ),
        ),
        Text(p.stop.name,
            style: Theme.of(context).listTileTheme.subtitleTextStyle),
      ],
    );
  }
}
