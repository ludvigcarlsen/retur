import 'package:flutter/material.dart';
import 'package:retur/models/place.dart';
import 'package:retur/theme.dart';
import 'package:retur/utils/journey_store.dart';
import 'package:retur/widgets/location_glyph.dart';
import 'package:retur/widgets/modal_wrapper.dart';

const presetLabels = ['Home', 'Work'];

/// Places come from journey endpoints; this page only labels them.
class FavoritesPage extends StatefulWidget {
  const FavoritesPage({super.key});

  @override
  State<FavoritesPage> createState() => _FavoritesPageState();
}

class _FavoritesPageState extends State<FavoritesPage> {
  List<Place> _places = [];
  Set<String> _usedIds = {};
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final places = await JourneyStore.places();
    final used = await JourneyStore.usedPlaceIds();
    places.sort((a, b) {
      final byRank = _rank(a, used).compareTo(_rank(b, used));
      return byRank != 0 ? byRank : a.id.compareTo(b.id);
    });

    if (!mounted) return;
    setState(() {
      _places = places;
      _usedIds = used;
      _loading = false;
    });
  }

  // labeled-in-use (0) → unlabeled-in-use/address (1) → orphaned (2)
  static int _rank(Place p, Set<String> used) {
    if (!used.contains(p.id)) return 2;
    return p.label != null ? 0 : 1;
  }

  Future<void> _delete(Place p) async {
    await JourneyStore.deletePlace(p.id);
    await _load();
  }

  Future<void> _rename(Place p) async {
    final taken = _places.map((q) => q.label).whereType<String>().toSet();
    final suggestions =
        presetLabels.where((l) => l == p.label || !taken.contains(l)).toList();
    final result = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => ModalWrapper(
        child: _NameSheet(initial: p.label, suggestions: suggestions),
      ),
    );
    if (result == null) return;
    final label = result.trim();
    await JourneyStore.updatePlace(p.id, label: label.isEmpty ? null : label);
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
    final orphaned = !_usedIds.contains(p.id);
    Widget dim(Widget child) =>
        orphaned ? Opacity(opacity: 0.4, child: child) : child;

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Card(
        child: InkWell(
          onTap: orphaned ? null : () => _rename(p),
          borderRadius: BorderRadius.circular(AppRadius.box),
          child: Container(
            constraints: const BoxConstraints(minHeight: kCardMinHeight),
            padding: const EdgeInsets.symmetric(horizontal: kCardPadding),
            child: Row(
              children: [
                dim(LocationGlyph(
                    id: p.stop.id,
                    category: p.stop.category,
                    showTransport: false)),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      dim(Text(p.displayName,
                          style: Theme.of(context).textTheme.bodyLarge)),
                      if (p.label != null)
                        dim(Text(p.stop.name,
                            style: Theme.of(context)
                                .listTileTheme
                                .subtitleTextStyle)),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                orphaned
                    ? _iconButton(Icons.delete_outline, () => _delete(p),
                        destructive: true)
                    : _iconButton(Icons.edit, () => _rename(p)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  ElevatedButton _iconButton(IconData icon, VoidCallback onPressed,
      {bool destructive = false}) {
    final base = ElevatedButton.styleFrom(
      padding: const EdgeInsets.all(10),
      minimumSize: Size.zero,
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
    );
    return ElevatedButton(
      onPressed: onPressed,
      style: destructive ? base.merge(destructiveButtonStyle) : base,
      child: Icon(icon, size: 18),
    );
  }
}

class _NameSheet extends StatefulWidget {
  const _NameSheet({this.initial, required this.suggestions});

  final String? initial;
  final List<String> suggestions;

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
          decoration: InputDecoration(
            border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(AppRadius.box)),
            suffixIcon: IconButton(
              onPressed: _controller.clear,
              icon: const Icon(Icons.clear),
            ),
          ),
          onSubmitted: (v) => Navigator.pop(context, v),
        ),
        if (widget.suggestions.isNotEmpty) ...[
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            children: [
              for (final s in widget.suggestions)
                ActionChip(
                  label: Text(s),
                  onPressed: () => Navigator.pop(context, s),
                ),
            ],
          ),
        ],
        const SizedBox(height: 14),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: () => Navigator.pop(context, _controller.text),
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
