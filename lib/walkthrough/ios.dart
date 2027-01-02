part of 'walkthrough.dart';

enum AddWidgetFlow { iosModern, iosLegacy }

AddWidgetFlow iosFlowForThisDevice() {
  final match = RegExp(r'(\d+)').firstMatch(Platform.operatingSystemVersion);
  final major = match == null ? 0 : int.parse(match.group(1)!);
  return major >= 18 ? AddWidgetFlow.iosModern : AddWidgetFlow.iosLegacy;
}

class WidgetWalkthrough extends StatefulWidget {
  const WidgetWalkthrough({super.key, required this.flow});

  final AddWidgetFlow flow;

  @override
  State<WidgetWalkthrough> createState() => _WidgetWalkthroughState();
}

class _WidgetWalkthroughState extends State<WidgetWalkthrough>
    with SingleTickerProviderStateMixin {
  late AnimationController _c;
  late List<_Seg> _segs;
  late Map<String, _Span> _spans;
  late int _total;

  static const double _aspect = 1 / _kPhoneAspect;
  static const double _speed = 0.0007;
  static const int _minMove = 750;

  @override
  void initState() {
    super.initState();
    _buildTimeline();
    _c = AnimationController(
        vsync: this, duration: Duration(milliseconds: _total))
      ..repeat();
  }

  @override
  void didUpdateWidget(WidgetWalkthrough old) {
    super.didUpdateWidget(old);
    if (old.flow != widget.flow) {
      _buildTimeline();
      _c.duration = Duration(milliseconds: _total);
      _c
        ..reset()
        ..repeat();
    }
  }

  void _buildTimeline() {
    final modern = widget.flow == AddWidgetFlow.iosModern;
    const start = Offset(0.5, 0.62);
    const home = Offset(0.5, 0.36);
    const button = Offset(0.14, 0.04);
    const menuItem = Offset(0.28, 0.09);
    const appRow = Offset(0.5, 0.535);
    const swipeStart = Offset(0.8, 0.68);
    const swipeEnd = Offset(0.22, 0.68);
    const addBtn = Offset(0.5, 0.956);
    final parked = modern ? menuItem : button;

    _segs = [
      _Seg('enter', start, home, true, 0),
      _Seg('hold', home, home, false, 1300),
      _Seg('toButton', home, button, true, 0),
      _Seg('tapButton', button, button, false, 450),
      if (modern) _Seg('menuMove', button, menuItem, true, 0),
      if (modern) _Seg('tapMenu', menuItem, menuItem, false, 450),
      _Seg('sheetUp', parked, parked, false, 250),
      _Seg('search', appRow, appRow, false, 1100),
      _Seg('pickApp', appRow, appRow, false, 1000),
      _Seg('sizesGlide', appRow, swipeStart, true, 0),
      _Seg('sizesSwipe', swipeStart, swipeEnd, true, 0),
      _Seg('sizesDwell', swipeEnd, swipeEnd, false, 400),
      _Seg('tapAddMove', swipeEnd, addBtn, true, 0),
      _Seg('tapAdd', addBtn, addBtn, false, 450),
      _Seg('drop', addBtn, addBtn, false, 1100),
      _Seg('done', addBtn, addBtn, false, 1000),
    ];

    _spans = {};
    var at = 0;
    for (final s in _segs) {
      final dur = s.isMove
          ? math.max(_minMove, (_dist(s.from, s.to) / _speed).round())
          : s.dwellMs;
      _spans[s.name] = _Span(at.toDouble(), (at + dur).toDouble());
      at += dur;
    }
    _total = at;
  }

  double _dist(Offset a, Offset b) => math
      .sqrt(math.pow(b.dx - a.dx, 2) + math.pow((b.dy - a.dy) * _aspect, 2));

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  bool _has(String name) => _spans.containsKey(name);

  _Chrome get _chrome => _chromeOf(Theme.of(context).brightness);

  double _p(double ms, String name, {Curve curve = Curves.easeInOut}) {
    final s = _spans[name];
    if (s == null) return 0;
    return _seg(ms, s.start, s.end, curve: curve);
  }

  double _seg(double ms, double start, double end,
      {Curve curve = Curves.easeInOut}) {
    if (ms <= start) return 0;
    if (ms >= end) return 1;
    return curve.transform((ms - start) / (end - start));
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) {
        final ms = _c.value * _total;
        return AspectRatio(
          aspectRatio: _kPhoneAspect,
          child: LayoutBuilder(
            builder: (context, c) =>
                RepaintBoundary(child: _phone(ms, c.maxWidth, c.maxHeight)),
          ),
        );
      },
    );
  }

  Widget _phone(double ms, double w, double h) {
    final chrome = _chrome;
    final modern = _has('menuMove');
    final galleryOpenAt =
        (modern ? _spans['tapMenu']! : _spans['tapButton']!).start + 60;

    var seg = _segs.first;
    for (final s in _segs) {
      if (ms >= _spans[s.name]!.start) {
        seg = s;
      } else {
        break;
      }
    }
    final sp = _spans[seg.name]!;
    final local =
        sp.end > sp.start ? ((ms - sp.start) / (sp.end - sp.start)) : 1.0;
    final fp = Offset.lerp(
        seg.from, seg.to, Curves.easeInOut.transform(local.clamp(0.0, 1.0)))!;

    final holdEnd = _spans['hold']!.end;
    final hold = ms < holdEnd ? _p(ms, 'hold', curve: Curves.easeOut) : 0.0;

    double ripple = 0;
    const tapAt = {
      'tapButton': 60,
      'tapMenu': 60,
      'pickApp': 350,
      'tapAdd': 60
    };
    tapAt.forEach((name, off) {
      final s = _spans[name];
      if (s != null) {
        final t0 = s.start + off;
        if (ms >= t0 && ms < t0 + 320) {
          ripple = _seg(ms, t0, t0 + 320, curve: Curves.linear);
        }
      }
    });

    double opacity;
    if (ms < galleryOpenAt + 120) {
      opacity = _seg(ms, 0, 180);
    } else if (ms < _spans['pickApp']!.start) {
      opacity = 1 -
          _seg(ms, galleryOpenAt + 120, galleryOpenAt + 380,
              curve: Curves.easeIn);
    } else if (ms < _spans['drop']!.start) {
      opacity =
          _seg(ms, _spans['pickApp']!.start, _spans['pickApp']!.start + 250);
    } else {
      opacity = 1 -
          _seg(ms, _spans['drop']!.start, _spans['drop']!.start + 200,
              curve: Curves.easeIn);
    }

    final dropStart = _spans['drop']!.start;
    final editStart =
        holdEnd;
    final btnTapAt = _spans['tapButton']!.start + 60;
    final btn =
        _seg(ms, editStart, editStart + 280, curve: Curves.easeOutBack) *
            (1 - _seg(ms, btnTapAt, btnTapAt + 180, curve: Curves.easeIn));
    final menuScale = modern
        ? _seg(ms, btnTapAt, btnTapAt + 220, curve: Curves.easeOutBack) *
            (1 -
                _seg(ms, _spans['tapMenu']!.start + 60,
                    _spans['tapMenu']!.start + 240,
                    curve: Curves.easeIn))
        : 0.0;
    final sheet =
        (_seg(ms, galleryOpenAt, galleryOpenAt + 350, curve: Curves.easeOut) -
                _seg(ms, dropStart, dropStart + 250, curve: Curves.easeIn))
            .clamp(0.0, 1.0);
    final returTapAt = _spans['pickApp']!.start + 350;
    final sizeSlide =
        (_seg(ms, returTapAt, returTapAt + 350, curve: Curves.easeOut) -
                _seg(ms, dropStart, dropStart + 250, curve: Curves.easeIn))
            .clamp(0.0, 1.0);
    final swipe = _p(ms, 'sizesSwipe', curve: Curves.easeInOut);
    final dropped =
        _seg(ms, dropStart + 150, dropStart + 650, curve: Curves.easeOutBack);

    final searchStart = _spans['search']!.start;
    final typed =
        (_seg(ms, searchStart, searchStart + 700, curve: Curves.linear) * 5)
            .round()
            .clamp(0, 5);
    final searchStr = 'Rutine'.substring(0, typed);
    final cursorOn = ms >= searchStart && ms < _spans['pickApp']!.start;
    final resultOpacity = _seg(ms, searchStart + 650, _spans['search']!.end,
        curve: Curves.easeOut);

    return Container(
      decoration: BoxDecoration(
        color: chrome.frame,
        borderRadius: BorderRadius.circular(w * 0.145),
        border: Border.all(color: chrome.edge, width: 1),
      ),
      padding: EdgeInsets.all(w * 0.014),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.black,
          borderRadius: BorderRadius.circular(w * 0.131),
        ),
        padding: EdgeInsets.all(w * 0.012),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(w * 0.119),
          child: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [chrome.wallpaperTop, chrome.wallpaperBottom],
              ),
            ),
            child: LayoutBuilder(builder: (context, sc) {
              final w = sc.maxWidth;
              final h = sc.maxHeight;
              final pointer = Offset(fp.dx * w, fp.dy * h);
              final r = w * 0.058;
              return Stack(
                children: [
                  Align(
                    alignment: Alignment.topCenter,
                    child: Padding(
                      padding: EdgeInsets.only(top: modern ? h * 0.016 : 0),
                      child: Container(
                        width: modern ? w * 0.3 : w * 0.5,
                        height: modern ? w * 0.075 : w * 0.06,
                        decoration: BoxDecoration(
                          color: Colors.black,
                          borderRadius: modern
                              ? BorderRadius.circular(w * 0.05)
                              : BorderRadius.vertical(
                                  bottom: Radius.circular(w * 0.045)),
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    left: w * 0.035,
                    right: w * 0.035,
                    top: h - w * 0.28,
                    height: w * 0.24,
                    child: Container(
                      decoration: BoxDecoration(
                        color: chrome.on(0.08),
                        borderRadius: BorderRadius.circular(w * 0.085),
                      ),
                    ),
                  ),
                  Positioned(
                    left: 0,
                    right: 0,
                    top: h - w * 0.34,
                    child: Center(
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          for (int i = 0; i < 3; i++)
                            Container(
                              width: w * 0.014,
                              height: w * 0.014,
                              margin:
                                  EdgeInsets.symmetric(horizontal: w * 0.009),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: chrome.on(i == 0 ? 0.7 : 0.25),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  for (int i = 0; i < 4; i++)
                    Positioned(
                      left: w *
                          (0.08 + i * 0.2267),
                      top: h -
                          w * 0.24,
                      child: Container(
                        width: w * 0.16,
                        height: w * 0.16,
                        decoration: BoxDecoration(
                          color: chrome.on(0.18),
                          borderRadius: BorderRadius.circular(w * 0.04),
                        ),
                      ),
                    ),

                  if (dropped > 0)
                    Positioned(
                      left: w * 0.1,
                      top: h * 0.12,
                      width: w * 0.42,
                      height: w * 0.42,
                      child: Transform.scale(
                          scale: dropped, child: const _ReturMock(sample: true)),
                    ),

                  Positioned(
                    left: w * 0.06,
                    top: h * 0.016,
                    child: Transform.scale(
                      scale: btn.clamp(0.0, 1.0),
                      alignment:
                          Alignment.topLeft,
                      child: Container(
                        width: w * 0.16,
                        height: w * 0.075,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: chrome.editPill,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(modern ? context.l10n.iosEdit : "+",
                            style: TextStyle(
                                color: chrome.editPillLabel,
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                decoration: TextDecoration.none)),
                      ),
                    ),
                  ),

                  if (modern)
                    Positioned(
                      left: w * 0.07,
                      top: h * 0.07,
                      child: Transform.scale(
                        scale: menuScale.clamp(0.0, 1.1),
                        alignment: Alignment
                            .topLeft,
                        child: Opacity(
                            opacity: menuScale.clamp(0.0, 1.0),
                            child: _menuCard(w)),
                      ),
                    ),

                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    height: h * 0.6,
                    child: Transform.translate(
                      offset: Offset(0, (1 - sheet) * h * 0.6),
                      child: _sheet(
                        w,
                        h,
                        child: _searchContent(
                            w, h, searchStr, cursorOn, resultOpacity),
                      ),
                    ),
                  ),

                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    height: h * 0.6,
                    child: Transform.translate(
                      offset: Offset(0, (1 - sizeSlide) * h * 0.6),
                      child: _sheet(w, h, child: _sizeContent(w, h, swipe)),
                    ),
                  ),

                  Positioned(
                    left: pointer.dx - r,
                    top: pointer.dy - r,
                    child: Opacity(
                      opacity: opacity.clamp(0.0, 1.0),
                      child: CustomPaint(
                        size: Size(r * 2, r * 2),
                        painter: _PointerPainter(
                            hold: hold.clamp(0.0, 1.0),
                            ripple: ripple.clamp(0.0, 1.0),
                            color: Theme.of(context).colorScheme.primary),
                      ),
                    ),
                  ),
                ],
              );
            }),
          ),
        ),
      ),
    );
  }

  Widget _menuCard(double w) {
    final chrome = _chrome;
    Widget item(String label, bool highlight, IconData icon) => Container(
          width: w * 0.42,
          padding: EdgeInsets.symmetric(horizontal: w * 0.03, vertical: 7),
          color: highlight ? chrome.on(0.12) : null,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(label,
                  style: TextStyle(
                      color: chrome.ink,
                      fontSize: 11,
                      decoration: TextDecoration.none)),
              Icon(icon, color: chrome.on(0.70), size: 13),
            ],
          ),
        );
    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: Container(
        color: chrome.menu,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          item(context.l10n.iosAddWidget, true, Icons.add_box_outlined),
          Container(height: 0.5, color: chrome.on(0.24)),
          item(context.l10n.iosEditPages, false, Icons.edit_outlined),
        ]),
      ),
    );
  }

  Widget _sheet(double w, double h, {required Widget child}) {
    final chrome = _chrome;
    return Container(
      decoration: BoxDecoration(
        color: chrome.sheet,
        borderRadius: BorderRadius.vertical(top: Radius.circular(w * 0.08)),
      ),
      padding: EdgeInsets.fromLTRB(w * 0.07, h * 0.016, w * 0.07, h * 0.02),
      child: Column(
        children: [
          Container(
            width: w * 0.12,
            height: 4,
            decoration: BoxDecoration(
                color: chrome.on(0.30), borderRadius: BorderRadius.circular(2)),
          ),
          SizedBox(height: h * 0.016),
          Expanded(child: child),
        ],
      ),
    );
  }

  Widget _searchContent(
      double w, double h, String searchStr, bool cursor, double resultOpacity) {
    final chrome = _chrome;
    return Column(
      children: [
        Container(
          height: h * 0.042,
          padding: EdgeInsets.symmetric(horizontal: w * 0.04),
          decoration: BoxDecoration(
              color: chrome.on(0.1),
              borderRadius: BorderRadius.circular(10)),
          child: Row(
            children: [
              Icon(Icons.search, color: chrome.on(0.54), size: 14),
              const SizedBox(width: 6),
              Text(searchStr,
                  style: TextStyle(
                      color: chrome.ink,
                      fontSize: 12,
                      decoration: TextDecoration.none)),
              if (cursor)
                Container(
                    width: 1.5,
                    height: h * 0.022,
                    margin: const EdgeInsets.only(left: 1),
                    color: Theme.of(context).colorScheme.primary),
            ],
          ),
        ),
        SizedBox(height: h * 0.02),
        Expanded(child: Opacity(opacity: resultOpacity, child: _appRow(w))),
      ],
    );
  }

  Widget _sizeContent(double w, double h, double swipe) {
    return Column(
      children: [
        Expanded(child: _sizeCarousel(w, swipe)),
        SizedBox(height: h * 0.012),
        _addWidgetButton(h),
      ],
    );
  }

  Widget _addWidgetButton(double h) {
    return Container(
      width: double.infinity,
      height: h * 0.048,
      alignment: Alignment.center,
      decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.primary,
          borderRadius: BorderRadius.circular(12)),
      child: Text(context.l10n.iosAddWidget,
          style: const TextStyle(
              color: Colors.white,
              fontSize: 13,
              fontWeight: FontWeight.w700,
              decoration: TextDecoration.none)),
    );
  }

  Widget _appRow(double w) {
    final chrome = _chrome;
    return Align(
      alignment: Alignment.topCenter,
      child: Container(
        width: double.infinity,
        padding:
            EdgeInsets.symmetric(horizontal: w * 0.03, vertical: w * 0.025),
        decoration: BoxDecoration(
            color: chrome.on(0.06),
            borderRadius: BorderRadius.circular(12)),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.asset('assets/icon/rutine_appicon.png',
                  width: w * 0.1, height: w * 0.1, fit: BoxFit.cover),
            ),
            SizedBox(width: w * 0.03),
            Text("Rutine",
                style: TextStyle(
                    color: chrome.ink,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    decoration: TextDecoration.none)),
          ],
        ),
      ),
    );
  }

  Widget _sizeCarousel(double w, double swipe) {
    const count = 3;
    final idx =
        swipe;
    return LayoutBuilder(
      builder: (context, c) {
        final cardW = w * 0.55;
        final stride = w * 0.58;
        final offsetX = c.maxWidth / 2 - (idx * stride + cardW / 2);
        return ClipRect(
          child: Stack(
            children: [
              for (int i = 0; i < count; i++)
                Positioned(
                  left: offsetX + i * stride,
                  top: 0,
                  bottom: 0,
                  width: cardW,
                  child: Center(
                    child: Opacity(
                      opacity: (1 - (idx - i).abs()).clamp(0.35, 1.0),
                      child: const _ReturMock(sample: true),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
