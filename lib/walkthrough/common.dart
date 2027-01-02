part of 'walkthrough.dart';


class _Chrome {
  const _Chrome({
    required this.frame,
    required this.edge,
    required this.wallpaperTop,
    required this.wallpaperBottom,
    required this.sheet,
    required this.menu,
    required this.editPill,
    required this.editPillLabel,
    required this.ink,
  });

  final Color frame;
  final Color edge;
  final Color wallpaperTop;
  final Color wallpaperBottom;
  final Color sheet;
  final Color menu;
  final Color editPill;
  final Color editPillLabel;
  final Color ink;

  Color on(double alpha) => ink.withValues(alpha: alpha);
}

const _chromeDark = _Chrome(
  frame: Color(0xFF3C3C40),
  edge: Color(0xFF8E8E93),
  wallpaperTop: Color(0xFF66666B),
  wallpaperBottom: Color(0xFF45454A),
  sheet: Color(0xFF2C2C30),
  menu: Color(0xF0353537),
  editPill: Color(0xB3D4D4D8),
  editPillLabel: Color(0xFF1C1C1E),
  ink: Colors.white,
);

const _chromeLight = _Chrome(
  frame: Color(0xFFDDDDE2),
  edge: Color(0xFFBCBCC2),
  wallpaperTop: Color(0xFFE6E9F0),
  wallpaperBottom: Color(0xFFCCD1DC),
  sheet: Color(0xFFF3F3F7),
  menu: Color(0xF2FAFAFC),
  editPill: Color(0xB32C2C30),
  editPillLabel: Colors.white,
  ink: Colors.black,
);

_Chrome _chromeOf(Brightness b) =>
    b == Brightness.dark ? _chromeDark : _chromeLight;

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
  final bool isMove;
  final int dwellMs;
}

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

List<_DepView> _boardDeps(List<TripPattern> patterns, AppLocalizations l10n) {
  final deps = <_DepView>[];
  for (var i = 0; i < patterns.length; i++) {
    final p = patterns[i];
    final legs = _legViews(p);
    final mins = minutesUntilNow(p.expectedStartTime);
    deps.add(_DepView(
        legs,
        i == 0
            ? (mins <= 0 ? l10n.countdownNow : l10n.minutesShort(mins))
            : hhmm(p.expectedStartTime)));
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

Widget _legChip(ColorScheme scheme, _LegView leg, {bool showDest = false}) {
  final dest = showDest ? leg.dest : null;
  final hasDest = dest != null && dest.isNotEmpty;
  return Container(
    height: 24,
    padding: hasDest ? const EdgeInsets.only(right: 5) : null,
    decoration: BoxDecoration(
        color: scheme.onSurface.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(5)),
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
                style: TextStyle(
                    color: scheme.onSurface,
                    fontSize: 11,
                    decoration: TextDecoration.none)),
          ),
        ],
      ],
    ),
  );
}

Widget _overflowChip(ColorScheme scheme, int count) {
  return Container(
    height: 24,
    padding: const EdgeInsets.symmetric(horizontal: 8),
    decoration: BoxDecoration(
        color: scheme.onSurface.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(5)),
    child: Center(
      child: Text('+$count',
          style: TextStyle(
              color: scheme.primary,
              fontWeight: FontWeight.bold,
              fontSize: 11,
              decoration: TextDecoration.none)),
    ),
  );
}

Widget _legChipRow(ColorScheme scheme, List<_LegView> legs, double area) {
  final cap = (area / 44).floor().clamp(1, 4);
  final shown = legs.length <= cap ? legs.length : cap - 1;
  final hidden = legs.length - shown;
  return Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      for (var i = 0; i < shown; i++) ...[
        if (i > 0) const SizedBox(width: 4),
        _legChip(scheme, legs[i], showDest: shown == 1),
      ],
      if (hidden > 0) ...[
        const SizedBox(width: 4),
        _overflowChip(scheme, hidden),
      ],
    ],
  );
}

Widget _timePill(ColorScheme scheme, String time) {
  return Container(
    height: 24,
    padding: const EdgeInsets.symmetric(horizontal: 8),
    decoration: BoxDecoration(
        color: scheme.onSurface.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(5)),
    child: Center(
      child: Text(time,
          style: TextStyle(
              color: scheme.onSurfaceVariant,
              fontSize: 12,
              decoration: TextDecoration.none)),
    ),
  );
}

Widget _skeletonBox(ColorScheme scheme, double width, double height) {
  return Container(
    width: width,
    height: height,
    decoration: BoxDecoration(
        color: scheme.onSurface.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(5)),
  );
}

Widget _noDepartures(ColorScheme scheme, AppLocalizations l10n) {
  return Text(l10n.noDepartures,
      style: TextStyle(
          color: scheme.onSurfaceVariant,
          fontSize: 13,
          decoration: TextDecoration.none));
}

Widget _fromToHeader(ColorScheme scheme, String? from, String? to) {
  return Row(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SvgPicture.asset('assets/dot.svg', width: 8, height: 8),
          Container(
              width: 1,
              height: 8,
              color: scheme.onSurface.withValues(alpha: 0.35)),
          SvgPicture.asset('assets/pin.svg',
              width: 8,
              height: 11,
              colorFilter:
                  ColorFilter.mode(scheme.onSurfaceVariant, BlendMode.srcIn)),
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
                style: TextStyle(
                    color: scheme.onSurface,
                    fontSize: 12,
                    height: 1.4,
                    fontWeight: FontWeight.bold,
                    decoration: TextDecoration.none)),
            const SizedBox(height: 2),
            Text(to ?? "Nationaltheatret",
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                    color: scheme.onSurfaceVariant,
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
    final scheme = Theme.of(context).colorScheme;
    return FittedBox(
      fit: BoxFit.contain,
      child: Container(
        width: 220,
        height: 200,
        padding: const EdgeInsets.all(12),
        decoration: widgetPreviewDecoration(scheme, 220, 20),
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
    final scheme = Theme.of(context).colorScheme;
    return _WidgetFrame(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _fromToHeader(scheme, from, to),
          const SizedBox(height: 8),
          const Spacer(),
          ..._rows(context),
          const Spacer(),
        ],
      ),
    );
  }

  List<Widget> _rows(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    if (loading) {
      return [
        for (var i = 0; i < 3; i++) ...[
          if (i > 0) const SizedBox(height: 8),
          Row(children: [
            _skeletonBox(scheme, 48, 24),
            const Spacer(),
            _skeletonBox(scheme, 44, 24),
          ]),
        ],
      ];
    }
    final deps = (sample ? _sampleBoard : _boardDeps(patterns, context.l10n))
        .take(_maxBoardRows)
        .toList();
    if (deps.isEmpty) {
      return [Center(child: _noDepartures(scheme, context.l10n))];
    }
    return [
      for (var i = 0; i < deps.length; i++) ...[
        if (i > 0) const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
                child: Align(
                    alignment: Alignment.centerLeft,
                    child: _legChipRow(scheme, deps[i].legs, 136))),
            const SizedBox(width: 4),
            _timePill(scheme, deps[i].time),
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
    final scheme = Theme.of(context).colorScheme;
    return _WidgetFrame(
      child: Column(
        children: [
          _fromToHeader(scheme, from, to),
          const Spacer(),
          _time(context),
          const Spacer(),
          _legs(scheme),
        ],
      ),
    );
  }

  Widget _time(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    if (loading) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _skeletonBox(scheme, 96, 34),
          const SizedBox(height: 4),
          _skeletonBox(scheme, 48, 12),
        ],
      );
    }
    if (pattern == null) return _noDepartures(scheme, context.l10n);
    final mins = minutesUntilNow(pattern!.expectedStartTime);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(hhmm(pattern!.expectedStartTime),
            style: TextStyle(
                color: scheme.onSurface,
                fontSize: 34,
                height: 1,
                fontWeight: FontWeight.bold,
                decoration: TextDecoration.none)),
        Text(
            mins <= 0
                ? context.l10n.countdownNow
                : context.l10n.minutesShort(mins),
            style: TextStyle(
                color: scheme.onSurfaceVariant,
                fontSize: 12,
                height: 1,
                fontWeight: FontWeight.bold,
                decoration: TextDecoration.none)),
      ],
    );
  }

  Widget _legs(ColorScheme scheme) {
    if (loading) return _skeletonBox(scheme, 48, 24);
    final p = pattern;
    if (p == null) return const SizedBox.shrink();
    final legs = _legViews(p);
    if (legs.isEmpty) return const SizedBox.shrink();
    return _legChipRow(scheme, legs, 196);
  }
}

class _PointerPainter extends CustomPainter {
  _PointerPainter(
      {required this.hold, required this.ripple, required this.color});

  final double hold;
  final double ripple;
  final Color color;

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
            ..color = color);
    }
  }

  @override
  bool shouldRepaint(_PointerPainter old) =>
      old.hold != hold || old.ripple != ripple || old.color != color;
}
