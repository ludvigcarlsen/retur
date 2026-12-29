import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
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
  Map<String, PlaceKind> _kinds = {};
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final places = await JourneyStore.places();
    final kinds = await JourneyStore.placeKinds();
    places.sort((a, b) {
      final byRank = _rank(a, kinds).compareTo(_rank(b, kinds));
      return byRank != 0
          ? byRank
          : a.displayName.toLowerCase().compareTo(b.displayName.toLowerCase());
    });
    if (!mounted) return;
    setState(() {
      _places = places;
      _kinds = kinds;
      _loading = false;
    });
  }

  static int _rank(Place p, Map<String, PlaceKind> kinds) {
    switch (kinds[p.id]) {
      case PlaceKind.home:
        return 0;
      case PlaceKind.work:
        return 1;
      case null:
        return 2;
    }
  }

  Future<void> _edit(Place p) async {
    final result = await showModalBottomSheet<_PlaceEdit>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => ModalWrapper(
        child: _PlaceSheet(initialName: p.label, initialKind: _kinds[p.id]),
      ),
    );
    if (result == null) return;
    await JourneyStore.editPlace(p.id, label: result.name, kind: result.kind);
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
                    showTransport: false,
                    kind: _kinds[p.id]),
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

class _PlaceEdit {
  const _PlaceEdit(this.name, this.kind);

  final String? name;
  final PlaceKind? kind;
}

class _PlaceSheet extends StatefulWidget {
  const _PlaceSheet({this.initialName, this.initialKind});

  final String? initialName;
  final PlaceKind? initialKind;

  @override
  State<_PlaceSheet> createState() => _PlaceSheetState();
}

class _PlaceSheetState extends State<_PlaceSheet> {
  late final _controller =
      TextEditingController(text: widget.initialName ?? "");
  late PlaceKind? _kind = widget.initialKind;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _toggle(PlaceKind kind) {
    setState(() {
      if (_kind == kind) {
        _kind = null;
      } else {
        _kind = kind;
        if (_controller.text.trim().isEmpty) _controller.text = kind.label;
      }
    });
  }

  void _save() {
    final text = _controller.text.trim();
    Navigator.pop(context, _PlaceEdit(text.isEmpty ? null : text, _kind));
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
        const SizedBox(height: 12),
        Row(
          children: [
            for (final kind in PlaceKind.values) ...[
              if (kind != PlaceKind.values.first) const SizedBox(width: 8),
              _TagChip(
                kind: kind,
                selected: _kind == kind,
                onTap: () => _toggle(kind),
              ),
            ],
          ],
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

class _TagChip extends StatelessWidget {
  const _TagChip(
      {required this.kind, required this.selected, required this.onTap});

  final PlaceKind kind;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = selected ? scheme.primary : scheme.onSurface;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(100),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 9),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(100),
          border: Border.all(
              color: selected ? scheme.primary : scheme.outlineVariant),
          color: selected
              ? scheme.primary.withValues(alpha: 30 / 255)
              : Colors.transparent,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SvgPicture.asset(kind.glyph,
                height: 16,
                colorFilter: ColorFilter.mode(color, BlendMode.srcIn)),
            const SizedBox(width: 7),
            Text(kind.label, style: TextStyle(fontSize: 14, color: color)),
          ],
        ),
      ),
    );
  }
}
