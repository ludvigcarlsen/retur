part of 'walkthrough.dart';

// Palette — grouped so a future theme can drive these. The "app" group tracks
// Retur's own surfaces; the "iOS mock" group fakes the system UI (device,
// wallpaper, sheets) and is independent of the app theme.
const _accent = Color(0xFF519AFF);
const _surface = Color(0xFF212025); // Retur widget background
const _widgetDivider = Color(0xFF4D4E5B); // dot→pin connector
const _widgetTimePill = Color(0x4052535D); // departure-time chip

const _deviceFrame = Color(0xFF3C3C40); // titanium band
const _deviceEdge = Color(0xFF8E8E93); // bright outer edge
const _wallpaperTop = Color(0xFF66666B);
const _wallpaperBottom = Color(0xFF45454A);
const _sheetBg = Color(0xFF2C2C30); // bottom-sheet material
const _menuBg = Color(0xF0353537); // context-menu material
const _editPill = Color(0xB3D4D4D8); // frosted Edit button
const _editPillLabel = Color(0xFF1C1C1E); // dark label on light material

// Full-device width:height of a modern iPhone (e.g. 16 Pro Max ≈ 77.6/163).
const _kPhoneAspect = 0.478;

class _Span {
  const _Span(this.start, this.end);
  final double start;
  final double end;
}

class _Seg {
  const _Seg(this.name, this.from, this.to, this.isMove, this.dwellMs);
  final String name;
  final Offset from;
  final Offset to;
  final bool isMove; // move (duration ∝ distance) vs dwell (fixed dwellMs)
  final int dwellMs;
}

const _buttonBackground = Color(0xFF444F64);
const _maxBoardRows = 3;

List<_LegView> _legViews(TripPattern pattern) => pattern.legs
    .where((l) => l.mode != TransportMode.foot.name)
    .map((l) => _LegView(l.mode, l.line?.publicCode, l.frontText))
    .toList();

class _LegView {
  const _LegView(this.mode, [this.code, this.dest]);
  final String mode;
  final String? code;
  final String? dest;
}

class _DepView {
  const _DepView(this.legs, this.time);
  final List<_LegView> legs;
  final String time;
}

const _sampleBoard = [
  _DepView([_LegView('metro', '5', 'Vestli')], '08:36'),
  _DepView([_LegView('tram', '11', 'Majorstuen')], '08:42'),
  _DepView([_LegView('bus', '31', 'Tonsenhagen')], '08:48'),
];

List<_DepView> _boardDeps(List<TripPattern> patterns) {
  final deps = <_DepView>[];
  for (var i = 0; i < patterns.length; i++) {
    final p = patterns[i];
    final legs = _legViews(p);
    deps.add(_DepView(legs,
        i == 0 ? minutesUntil(p.expectedStartTime) : hhmm(p.expectedStartTime)));
  }
  return deps;
}

Widget _lineBadge(_LegView leg) {
  final hasCode = (leg.code ?? '').isNotEmpty;
  return Container(
    padding: const EdgeInsets.all(3),
    decoration: BoxDecoration(
        color: TransportMode.getColor(leg.mode),
        borderRadius: BorderRadius.circular(5)),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        SvgPicture.asset(
          TransportMode.transportAssetMap[leg.mode] ?? '',
          width: 13,
          height: 13,
          colorFilter: const ColorFilter.mode(Colors.white, BlendMode.srcIn),
        ),
        if (hasCode) ...[
          const SizedBox(width: 2),
          Text(leg.code!,
              style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                  decoration: TextDecoration.none)),
        ],
      ],
    ),
  );
}

Widget _legChip(_LegView leg, {bool showDest = false}) {
  final dest = showDest ? leg.dest : null;
  final hasDest = dest != null && dest.isNotEmpty;
  return Container(
    height: 24,
    padding: hasDest ? const EdgeInsets.only(right: 5) : null,
    decoration: BoxDecoration(
        color: _widgetTimePill, borderRadius: BorderRadius.circular(5)),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _lineBadge(leg),
        if (hasDest) ...[
          const SizedBox(width: 4),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 64),
            child: Text(dest,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    decoration: TextDecoration.none)),
          ),
        ],
      ],
    ),
  );
}

Widget _overflowChip(int count) {
  return Container(
    height: 24,
    padding: const EdgeInsets.symmetric(horizontal: 8),
    decoration: BoxDecoration(
        color: _buttonBackground, borderRadius: BorderRadius.circular(5)),
    child: Center(
      child: Text('+$count',
          style: const TextStyle(
              color: _accent,
              fontWeight: FontWeight.bold,
              fontSize: 11,
              decoration: TextDecoration.none)),
    ),
  );
}

Widget _legChipRow(List<_LegView> legs, double area) {
  final cap = (area / 44).floor().clamp(1, 4);
  final shown = legs.length <= cap ? legs.length : cap - 1;
  final hidden = legs.length - shown;
  return Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      for (var i = 0; i < shown; i++) ...[
        if (i > 0) const SizedBox(width: 4),
        _legChip(legs[i], showDest: shown == 1),
      ],
      if (hidden > 0) ...[
        const SizedBox(width: 4),
        _overflowChip(hidden),
      ],
    ],
  );
}

Widget _timePill(String time) {
  return Container(
    height: 24,
    padding: const EdgeInsets.symmetric(horizontal: 8),
    decoration: BoxDecoration(
        color: _widgetTimePill, borderRadius: BorderRadius.circular(5)),
    child: Center(
      child: Text(time,
          style: const TextStyle(
              color: Colors.white70,
              fontSize: 12,
              decoration: TextDecoration.none)),
    ),
  );
}

Widget _skeletonBox(double width, double height) {
  return Container(
    width: width,
    height: height,
    decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(5)),
  );
}

Widget _noDepartures() {
  return const Text("No departures",
      style: TextStyle(
          color: Colors.white70, fontSize: 13, decoration: TextDecoration.none));
}

Widget _fromToHeader(String? from, String? to) {
  return Row(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SvgPicture.asset('assets/dot.svg', width: 8, height: 8),
          Container(width: 1, height: 8, color: _widgetDivider),
          SvgPicture.asset('assets/pin.svg', width: 8, height: 11),
        ],
      ),
      const SizedBox(width: 8),
      Flexible(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(from ?? "Jernbanetorget",
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    height: 1.4,
                    fontWeight: FontWeight.bold,
                    decoration: TextDecoration.none)),
            const SizedBox(height: 2),
            Text(to ?? "Nationaltheatret",
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 12,
                    height: 1.4,
                    decoration: TextDecoration.none)),
          ],
        ),
      ),
    ],
  );
}

class _WidgetFrame extends StatelessWidget {
  const _WidgetFrame({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return FittedBox(
      fit: BoxFit.contain,
      child: Container(
        width: 220,
        height: 200,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
            color: _surface, borderRadius: BorderRadius.circular(20)),
        child: child,
      ),
    );
  }
}

class _ReturMock extends StatelessWidget {
  const _ReturMock(
      {this.from,
      this.to,
      this.patterns = const [],
      this.loading = false,
      this.sample = false});

  final String? from;
  final String? to;
  final List<TripPattern> patterns;
  final bool loading;
  final bool sample;

  @override
  Widget build(BuildContext context) {
    return _WidgetFrame(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _fromToHeader(from, to),
          const SizedBox(height: 8),
          const Spacer(),
          ..._rows(),
          const Spacer(),
        ],
      ),
    );
  }

  List<Widget> _rows() {
    if (loading) {
      return [
        for (var i = 0; i < 3; i++) ...[
          if (i > 0) const SizedBox(height: 8),
          Row(children: [
            _skeletonBox(48, 24),
            const Spacer(),
            _skeletonBox(44, 24),
          ]),
        ],
      ];
    }
    final deps =
        (sample ? _sampleBoard : _boardDeps(patterns)).take(_maxBoardRows).toList();
    if (deps.isEmpty) return [Center(child: _noDepartures())];
    return [
      for (var i = 0; i < deps.length; i++) ...[
        if (i > 0) const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
                child: Align(
                    alignment: Alignment.centerLeft,
                    child: _legChipRow(deps[i].legs, 136))),
            const SizedBox(width: 4),
            _timePill(deps[i].time),
          ],
        ),
      ],
    ];
  }
}

class _CompactMock extends StatelessWidget {
  const _CompactMock({this.from, this.to, this.pattern, this.loading = false});

  final String? from;
  final String? to;
  final TripPattern? pattern;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    return _WidgetFrame(
      child: Column(
        children: [
          _fromToHeader(from, to),
          const Spacer(),
          _time(),
          const Spacer(),
          _legs(),
        ],
      ),
    );
  }

  Widget _time() {
    if (loading) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _skeletonBox(96, 34),
          const SizedBox(height: 4),
          _skeletonBox(48, 12),
        ],
      );
    }
    if (pattern == null) return _noDepartures();
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(hhmm(pattern!.expectedStartTime),
            style: const TextStyle(
                color: Colors.white,
                fontSize: 34,
                height: 1,
                fontWeight: FontWeight.bold,
                decoration: TextDecoration.none)),
        Text(minutesUntil(pattern!.expectedStartTime),
            style: const TextStyle(
                color: Colors.white70,
                fontSize: 12,
                height: 1,
                fontWeight: FontWeight.bold,
                decoration: TextDecoration.none)),
      ],
    );
  }

  Widget _legs() {
    if (loading) return _skeletonBox(48, 24);
    final p = pattern;
    if (p == null) return const SizedBox.shrink();
    final legs = _legViews(p);
    if (legs.isEmpty) return const SizedBox.shrink();
    return _legChipRow(legs, 196);
  }
}

/// Fingertip: soft dot + fill ring while holding + expanding tap ripple.
class _PointerPainter extends CustomPainter {
  _PointerPainter({required this.hold, required this.ripple});

  final double hold;
  final double ripple;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final r = size.width / 2;

    if (ripple > 0) {
      canvas.drawCircle(
          center,
          r + ripple * r * 1.8,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2
            ..color = Colors.white.withValues(alpha: (1 - ripple) * 0.9));
    }

    canvas.drawCircle(
        center, r, Paint()..color = Colors.white.withValues(alpha: 0.85));
    canvas.drawCircle(
        center,
        r,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5
          ..color = Colors.black.withValues(alpha: 0.15));

    if (hold > 0) {
      canvas.drawArc(
          Rect.fromCircle(center: center, radius: r + 5),
          -math.pi / 2,
          hold * 2 * math.pi,
          false,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3
            ..strokeCap = StrokeCap.round
            ..color = _accent);
    }
  }

  @override
  bool shouldRepaint(_PointerPainter old) =>
      old.hold != hold || old.ripple != ripple;
}
