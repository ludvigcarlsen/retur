import 'dart:async';

import 'package:flutter/material.dart';
import 'package:retur/constants.dart';
import 'package:retur/models/journey.dart';
import 'package:retur/screens/search.dart';
import 'package:retur/widgets/brand_mark.dart';
import 'package:retur/widgets/tripinputcard.dart';

class FirstRunWelcome extends StatefulWidget {
  const FirstRunWelcome(
      {super.key, required this.onPersist, required this.onFinish});

  final Future<void> Function(StopPlace from, StopPlace to) onPersist;
  final VoidCallback onFinish;

  @override
  State<FirstRunWelcome> createState() => _FirstRunWelcomeState();
}

class _FirstRunWelcomeState extends State<FirstRunWelcome>
    with SingleTickerProviderStateMixin {
  static const double _headerOpen = 108;
  static const double _headerSearch = 0;
  static const double _cardHeight = 109;
  static const double _restLeadFraction = 0.22;

  late final AnimationController _rise = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 360));
  final _query = TextEditingController();
  StopPlace? _from;
  StopPlace? _to;
  bool _pickingFrom = true;
  bool _searching = false;
  bool _finishing = false;

  bool get _complete => _from != null && _to != null;
  bool get _editing => _searching && !_complete;

  @override
  void dispose() {
    _rise.dispose();
    _query.dispose();
    super.dispose();
  }

  void _open(bool pickingFrom) {
    setState(() {
      _pickingFrom = pickingFrom;
      _searching = true;
      _query.clear();
    });
    _rise.forward();
  }

  void _edit(bool pickingFrom) {
    setState(() {
      if (pickingFrom) {
        _from = null;
      } else {
        _to = null;
      }
      _pickingFrom = pickingFrom;
      _query.clear();
    });
  }

  void _onPick(StopPlace stop) {
    setState(() {
      if (_pickingFrom) {
        _from = stop;
      } else {
        _to = stop;
      }
      _query.clear();
      if (!_complete) _pickingFrom = !_pickingFrom;
    });
    if (_complete) _finish();
  }

  Future<void> _finish() async {
    if (_finishing) return;
    _finishing = true;
    await widget.onPersist(_from!, _to!);
    if (mounted) widget.onFinish();
  }

  void _cancel() {
    _rise.reverse();
    setState(() {
      _searching = false;
      _from = null;
      _to = null;
      _query.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final card = _card(scheme);
    final below = _below();
    return PopScope(
      canPop: !_searching,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _cancel();
      },
      child: Scaffold(
        resizeToAvoidBottomInset: false,
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: AnimatedBuilder(
              animation: _rise,
              builder: (context, _) {
                final t = Curves.easeInOutCubic.transform(_rise.value);
                return LayoutBuilder(
                  builder: (context, c) {
                    final headerH =
                        _headerOpen + (_headerSearch - _headerOpen) * t;
                    final free =
                        (c.maxHeight - headerH - _cardHeight).clamp(0.0, 1e9);
                    final lead = free * _restLeadFraction * (1 - t);
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        SizedBox(height: lead),
                        _header(scheme, t),
                        card,
                        Expanded(child: Opacity(opacity: t, child: below)),
                      ],
                    );
                  },
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _header(ColorScheme scheme, double t) {
    return SizedBox(
      height: _headerOpen + (_headerSearch - _headerOpen) * t,
      child: ClipRect(
        child: Stack(
          children: [
            Positioned(
              left: 0,
              right: 0,
              top: -20 * t,
              child: Opacity(
                opacity: (1 - t * 1.4).clamp(0.0, 1.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        const Baseline(
                          baseline: 30,
                          baselineType: TextBaseline.alphabetic,
                          child: BrandMark(height: 30),
                        ),
                        const SizedBox(width: 12),
                        Text(kAppName,
                            style: const TextStyle(
                                fontSize: 26, fontWeight: FontWeight.w700)),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text("See your everyday journeys on your Home Screen",
                        maxLines: 2,
                        style: TextStyle(
                            fontSize: 15,
                            height: 1.4,
                            color: scheme.onSurface.withValues(alpha: 0.6))),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _card(ColorScheme scheme) {
    return TripInputHeader(
      fromName: _from?.name,
      toName: _to?.name,
      activeTag: _complete ? null : (_pickingFrom ? "From" : "To"),
      ghostTag: _ghostTag(),
      fromPlaceholder: _searching
          ? const Text("Starting point", style: TextStyle(fontSize: 15))
          : const _CyclingHint(_kFromHints),
      toPlaceholder: _searching
          ? const Text("Destination", style: TextStyle(fontSize: 15))
          : const _CyclingHint(_kToHints),
      activeInput: _editing ? _input(scheme) : null,
      onFromTap: _searching ? () => _edit(true) : () => _open(true),
      onToTap: _searching ? () => _edit(false) : () => _open(false),
    );
  }

  String? _ghostTag() {
    if (_complete) return null;
    if (_pickingFrom) return _to == null ? "To" : null;
    return _from == null ? "From" : null;
  }

  Widget _input(ColorScheme scheme) => TextField(
        key: ValueKey(_pickingFrom),
        controller: _query,
        autofocus: true,
        onChanged: (_) => setState(() {}),
        cursorColor: scheme.primary,
        style: const TextStyle(fontSize: 15),
        decoration: const InputDecoration(
          isDense: true,
          contentPadding: EdgeInsets.zero,
          border: InputBorder.none,
        ),
      );

  Widget _below() {
    final child = _editing
        ? StopSearchResults(
            key: const ValueKey('results'),
            query: _query.text,
            onPick: _onPick,
            bottomInset: MediaQuery.viewInsetsOf(context).bottom)
        : const SizedBox.shrink(key: ValueKey('empty'));
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 300),
      transitionBuilder: (c, anim) => FadeTransition(
        opacity: anim,
        child: SlideTransition(
          position:
              Tween(begin: const Offset(0, 0.06), end: Offset.zero).animate(anim),
          child: c,
        ),
      ),
      child: child,
    );
  }
}

const _kFromHints = ["Home", "Work", "Home", "Gym", "Home", "School", "Home", "Mom's"];
const _kToHints = ["Work", "Home", "Gym", "Home", "School", "Home", "Mom's", "Home"];

class _CyclingHint extends StatefulWidget {
  const _CyclingHint(this.places);

  final List<String> places;

  @override
  State<_CyclingHint> createState() => _CyclingHintState();
}

class _CyclingHintState extends State<_CyclingHint>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 420));
  Timer? _timer;
  int _i = 0;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(milliseconds: 2200), (_) {
      if (!mounted) return;
      _c.forward(from: 0).whenComplete(() {
        if (!mounted) return;
        _c.reset();
        setState(() => _i = (_i + 1) % widget.places.length);
      });
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _c.dispose();
    super.dispose();
  }

  String _at(int i) => widget.places[i % widget.places.length];

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(
        fontSize: 15,
        color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.4));
    return ClipRect(
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, _) {
          final t = Curves.easeInOut.transform(_c.value);
          return Stack(
            children: [
              Opacity(
                opacity: 1 - t,
                child: Transform.translate(
                    offset: Offset(0, -6 * t),
                    child: Text(_at(_i), maxLines: 1, style: style)),
              ),
              Opacity(
                opacity: t,
                child: Transform.translate(
                    offset: Offset(0, 6 * (1 - t)),
                    child: Text(_at(_i + 1), maxLines: 1, style: style)),
              ),
            ],
          );
        },
      ),
    );
  }
}
