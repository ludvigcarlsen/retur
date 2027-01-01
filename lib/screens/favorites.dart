import 'package:flutter/material.dart';
import 'package:retur/l10n/l10n.dart';
import 'package:retur/models/place.dart';
import 'package:retur/theme.dart';
import 'package:retur/utils/journey_store.dart';
import 'package:retur/widgets/location_glyph.dart';
import 'package:retur/widgets/shimmer.dart';

class FavoritesPage extends StatefulWidget {
  const FavoritesPage({super.key, this.autoEditFirst = false});

  final bool autoEditFirst;

  @override
  State<FavoritesPage> createState() => _FavoritesPageState();
}

class _FavoritesPageState extends State<FavoritesPage> {
  List<Place> _places = [];
  bool _loading = true;
  String? _editingId;
  TextEditingController? _controller;
  bool _autoEditDone = false;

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
    if (!mounted) return;
    setState(() {
      _places = places;
      _loading = false;
    });
    if (widget.autoEditFirst && !_autoEditDone) {
      _autoEditDone = true;
      for (final p in _ordered) {
        if (p.label == null) {
          _startEdit(p);
          break;
        }
      }
    }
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
    await JourneyStore.renamePlace(id, label.isEmpty ? null : label);
    final places = await JourneyStore.places();
    if (!mounted) return;
    controller.dispose();
    setState(() {
      _places = places;
      _editingId = null;
      _controller = null;
    });
  }

  List<Place> get _ordered => [
        ..._places.where((p) => p.label != null),
        ..._places.where((p) => p.label == null),
      ];

  @override
  Widget build(BuildContext context) {
    final ordered = _ordered;
    return Scaffold(
      appBar: AppBar(title: Text(context.l10n.yourPlacesTitle)),
      body: _loading
          ? _skeletonList()
          : ordered.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      context.l10n.yourPlacesEmpty,
                      textAlign: TextAlign.center,
                      style: const TextStyle(height: 1.4),
                    ),
                  ),
                )
              : SingleChildScrollView(
                  padding: const EdgeInsets.all(15),
                  child: SizedBox(
                    height: ordered.length * _rowStride - _rowGap,
                    child: Stack(
                      children: [
                        for (var i = 0; i < ordered.length; i++)
                          AnimatedPositioned(
                            key: ValueKey(ordered[i].id),
                            duration: _dur,
                            curve: _curve,
                            top: i * _rowStride,
                            left: 0,
                            right: 0,
                            height: _cardH,
                            child: _placeCard(ordered[i]),
                          ),
                      ],
                    ),
                  ),
                ),
    );
  }

  Widget _skeletonList() {
    return Shimmer(
      child: ListView.separated(
        padding: const EdgeInsets.all(15),
        itemCount: 5,
        itemBuilder: (_, __) => const _PlaceCardSkeleton(),
        separatorBuilder: (_, __) => const SizedBox(height: _rowGap),
      ),
    );
  }

  Widget _placeCard(Place p) {
    final scheme = Theme.of(context).colorScheme;
    final editing = _editingId == p.id;
    return Card(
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
                Expanded(child: _body(p)),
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
      );
  }

  static const _dur = Duration(milliseconds: 260);
  static const _curve = Curves.easeInOutCubic;
  static const _cardH = kCardMinHeight;
  static const _rowGap = 10.0;
  static const _rowStride = _cardH + _rowGap;
  static const _rowH = 24.0;
  static const _subH = 18.0;
  static const _gap = 2.0;
  static const _bodyH = _rowH + _gap + _subH;

  Widget _body(Place p) {
    final editing = _editingId == p.id;
    final demoted = editing || p.label != null;
    final theme = Theme.of(context);
    final titleStyle = theme.textTheme.bodyLarge ?? const TextStyle();
    final subStyle = titleStyle.copyWith(
      fontSize: 13,
      color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
    );

    return SizedBox(
      width: double.infinity,
      height: _bodyH,
      child: Stack(
        children: [
          if (editing)
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: _rowH,
              child: TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: 1),
                duration: _dur,
                curve: _curve,
                builder: (_, t, child) => Opacity(opacity: t, child: child),
                child: _slot(TextField(
                  controller: _controller,
                  autofocus: true,
                  textCapitalization: TextCapitalization.sentences,
                  onSubmitted: (_) => _commit(),
                  cursorColor: theme.colorScheme.primary,
                  style: titleStyle,
                  decoration: const InputDecoration(
                    isDense: true,
                    contentPadding: EdgeInsets.zero,
                    border: InputBorder.none,
                  ),
                )),
              ),
            )
          else if (p.label != null)
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: _rowH,
              child: _slot(Text(p.label!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: titleStyle)),
            ),
          AnimatedPositioned(
            duration: _dur,
            curve: _curve,
            left: 0,
            right: 0,
            top: demoted ? _rowH + _gap : (_bodyH - _rowH) / 2,
            height: demoted ? _subH : _rowH,
            child: AnimatedDefaultTextStyle(
              duration: _dur,
              curve: _curve,
              style: demoted ? subStyle : titleStyle,
              child: _slot(Text(p.stop.name,
                  maxLines: 1, overflow: TextOverflow.ellipsis)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _slot(Widget child) =>
      Align(alignment: Alignment.centerLeft, child: child);
}

class _PlaceCardSkeleton extends StatelessWidget {
  const _PlaceCardSkeleton();

  @override
  Widget build(BuildContext context) {
    return const Card(
      child: SizedBox(
        height: kCardMinHeight,
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: kCardPadding),
          child: Row(
            children: [
              Bone(22, 22, radius: 11),
              SizedBox(width: 12),
              Expanded(
                child: Align(
                    alignment: Alignment.centerLeft, child: Bone(150, 16)),
              ),
              SizedBox(width: 8),
              Bone(38, 38, radius: AppRadius.box),
            ],
          ),
        ),
      ),
    );
  }
}
