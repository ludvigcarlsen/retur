import 'package:flutter/material.dart';

/// A header that "quick-returns": it slides up out of view — clipped at the top
/// so it tucks behind whatever sits above it — once you scroll the body down
/// past [threshold], and slides back the moment you scroll up. Direction, not
/// offset, drives the toggle, so it snaps rather than tracking the finger.
///
/// [builder] builds the scrollable body and is handed the header's measured
/// height so it can inset its content to start below the header.
class QuickReturnHeader extends StatefulWidget {
  const QuickReturnHeader({
    super.key,
    required this.header,
    required this.builder,
    this.background,
    this.threshold = 36,
  });

  final Widget header;
  final Widget Function(BuildContext context, double topInset) builder;

  /// Painted behind the header so body content hides cleanly as it scrolls
  /// under it. Defaults to the scaffold background.
  final Color? background;

  final double threshold;

  @override
  State<QuickReturnHeader> createState() => _QuickReturnHeaderState();
}

class _QuickReturnHeaderState extends State<QuickReturnHeader> {
  final _headerKey = GlobalKey();
  bool _show = true;
  double _accum = 0;
  double _headerHeight = 0;

  void _measure(Duration _) {
    final box = _headerKey.currentContext?.findRenderObject() as RenderBox?;
    final h = box?.size.height ?? 0;
    if (h != _headerHeight && mounted) setState(() => _headerHeight = h);
  }

  bool _onScroll(ScrollNotification n) {
    if (n is! ScrollUpdateNotification) return false;
    final m = n.metrics;
    // ignore nested horizontal scrollers (e.g. the header's own content)
    if (m.axis != Axis.vertical) return false;
    // At/above the top, including the overscroll bounce-back: keep it shown and
    // ignore the downward delta the bounce produces.
    if (m.pixels <= m.minScrollExtent) {
      _accum = 0;
      if (!_show) setState(() => _show = true);
      return false;
    }
    final d = n.scrollDelta ?? 0;
    if (d.sign != _accum.sign) _accum = 0;
    _accum += d;
    if (_accum > widget.threshold && _show) {
      setState(() => _show = false);
    } else if (_accum < -widget.threshold && !_show) {
      setState(() => _show = true);
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    WidgetsBinding.instance.addPostFrameCallback(_measure);
    final bg = widget.background ?? Theme.of(context).scaffoldBackgroundColor;
    return NotificationListener<ScrollNotification>(
      onNotification: _onScroll,
      // ClipRect, not the Stack's own clip: the slide is a paint transform the
      // Stack doesn't account for, so without it the header paints up over
      // whatever sits above instead of behind it.
      child: ClipRect(
        child: Stack(
          children: [
            Positioned.fill(child: widget.builder(context, _headerHeight)),
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: AnimatedSlide(
                offset: _show ? Offset.zero : const Offset(0, -1),
                duration: const Duration(milliseconds: 250),
                curve: Curves.easeOutCubic,
                child: KeyedSubtree(
                  key: _headerKey,
                  child: ColoredBox(color: bg, child: widget.header),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
