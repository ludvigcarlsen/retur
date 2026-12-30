import 'dart:io' show Platform;
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:retur/models/journey.dart';
import 'package:retur/models/tripresponse.dart';
import 'package:retur/utils/journey_store.dart';
import 'package:retur/utils/transportmodes.dart';
import 'package:retur/utils/trip_service.dart';
import 'package:retur/utils/trip_time.dart';
import 'package:retur/utils/widget_pin.dart';
import 'package:retur/widgets/journey_widget_preview.dart';
import 'package:retur/widgets/modal_wrapper.dart';

part 'common.dart';
part 'ios.dart';

/// Routes to the best add-widget experience: the pin chooser where the launcher
/// supports it, otherwise the how-to (iOS animation / Android text steps).
Future<void> openAddWidget(BuildContext context) async {
  if (await WidgetPin.isSupported()) {
    if (context.mounted) showAddWidgetSheet(context);
  } else if (context.mounted) {
    showWidgetWalkthrough(context);
  }
}

/// First-run / Settings sheet. Where the launcher can pin (Android) it's the
/// Compact/Board carousel; otherwise (iOS) the live widget preview with a link
/// to the how-to.
Future<void> showAddWidgetSheet(BuildContext context,
    {bool firstRun = false}) async {
  final canPin = await WidgetPin.isSupported();
  final draft = await JourneyStore.activeDraft();
  if (!context.mounted) return;
  showModalBottomSheet(
    isScrollControlled: true,
    useSafeArea: true,
    context: context,
    builder: (_) => ModalWrapper(
      child: _AddWidgetChooser(canPin: canPin, draft: draft, firstRun: firstRun),
    ),
  );
}

/// Opens the add-widget guide: the animated iOS walkthrough, or a short
/// text-steps list on Android (where pinning isn't supported — a rare, very
/// launcher-fragmented case, so plain steps beat a misleading bespoke animation).
Future<void> showWidgetWalkthrough(BuildContext context) {
  return Navigator.of(context).push<void>(
    MaterialPageRoute<void>(
      builder: (context) => Scaffold(
        appBar: AppBar(title: const Text("How to add a widget")),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Platform.isAndroid
                ? _stepRows(_androidStepText)
                : LayoutBuilder(
                    builder: (context, c) {
                      // as large as fits the available box
                      final w =
                          math.min(c.maxWidth, c.maxHeight * _kPhoneAspect);
                      return Center(
                        child: SizedBox(
                          width: w,
                          child:
                              WidgetWalkthrough(flow: iosFlowForThisDevice()),
                        ),
                      );
                    },
                  ),
          ),
        ),
      ),
    ),
  );
}

const _androidStepText = [
  "Touch and hold the Home Screen",
  "Tap Widgets",
  "Find Rutine",
  "Drag it to your Home Screen",
];

Widget _stepRows(List<String> steps) {
  return Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      for (var i = 0; i < steps.length; i++)
        Padding(
          padding: EdgeInsets.only(bottom: i < steps.length - 1 ? 20 : 0),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 28,
                height: 28,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                    color: _accent.withValues(alpha: 0.2),
                    shape: BoxShape.circle),
                child: Text("${i + 1}",
                    style: const TextStyle(
                        color: _accent, fontWeight: FontWeight.w700)),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(steps[i],
                      style: const TextStyle(fontSize: 14, height: 1.3)),
                ),
              ),
            ],
          ),
        ),
    ],
  );
}

/// Sheet body: an iOS-gallery-style carousel of the widget layouts with a big
/// button that pins the chosen one.
class _AddWidgetChooser extends StatefulWidget {
  const _AddWidgetChooser(
      {required this.canPin, this.draft, this.firstRun = false});

  final bool canPin;
  final JourneyDraft? draft;
  final bool firstRun;

  @override
  State<_AddWidgetChooser> createState() => _AddWidgetChooserState();
}

class _AddWidgetChooserState extends State<_AddWidgetChooser> {
  final _controller = PageController(viewportFraction: 0.74);
  int _page = 0;
  late final Future<TripResponse?> _trip;

  static const _labels = ["Compact", "Board"];
  static const _which = ["compact", "board"];

  @override
  void initState() {
    super.initState();
    final d = widget.draft;
    _trip = widget.canPin && d?.from != null && d?.to != null
        ? fetchTrip(d!.from!, d.to!, d.filter)
        : Future.value(null);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Widget _mock(int i) {
    final d = widget.draft;
    return FutureBuilder<TripResponse?>(
      future: _trip,
      builder: (_, snap) {
        final loading = snap.connectionState == ConnectionState.waiting;
        final patterns =
            snap.data?.data.trip.tripPatterns ?? const <TripPattern>[];
        return i == 0
            ? _CompactMock(
                from: d?.from?.name,
                to: d?.to?.name,
                pattern: patterns.isEmpty ? null : patterns.first,
                loading: loading)
            : _ReturMock(
                from: d?.from?.name,
                to: d?.to?.name,
                patterns: patterns,
                loading: loading);
      },
    );
  }

  @override
  Widget build(BuildContext context) =>
      widget.canPin ? _carousel(context) : _preview(context);

  Widget _preview(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final d = widget.draft;
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 4, 4, 6),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(widget.firstRun ? "Your journey is ready!" : "Add a widget",
              style: const TextStyle(fontSize: 21, fontWeight: FontWeight.bold)),
          const SizedBox(height: 40),
          if (d?.from != null && d?.to != null)
            DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.28),
                    blurRadius: 22,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: JourneyWidgetPreview(
                fromName: d!.from!.name,
                toName: d.to!.name,
                from: d.from,
                to: d.to,
                filter: d.filter,
              ),
            ),
          const SizedBox(height: 42),
          Text("Add your first widget to see it on your Home Screen.",
              style: TextStyle(
                  fontSize: 15,
                  height: 1.45,
                  color: scheme.onSurface.withValues(alpha: 0.65))),
          const SizedBox(height: 2),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              onPressed: () => showWidgetWalkthrough(context),
              style: TextButton.styleFrom(
                foregroundColor: scheme.primary,
                padding: const EdgeInsets.symmetric(vertical: 6),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text("How to add a widget",
                      style:
                          TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                  Icon(Icons.chevron_right, size: 18),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _carousel(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(widget.firstRun ? "Your journey is ready!" : "Add a widget",
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 21, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        Text("Pick a widget for your Home Screen.",
            textAlign: TextAlign.center,
            style: TextStyle(
                fontSize: 15,
                height: 1.45,
                color: scheme.onSurface.withValues(alpha: 0.65))),
        const SizedBox(height: 28),
        SizedBox(
          height: 230,
          child: PageView.builder(
            controller: _controller,
            onPageChanged: (i) => setState(() => _page = i),
            itemCount: _labels.length,
            itemBuilder: (_, i) => GestureDetector(
              onTap: () => _goToPage(i),
              behavior: HitTestBehavior.opaque,
              child: Center(
                child: Semantics(
                  label: _labels[i],
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(22),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.28),
                          blurRadius: 22,
                          offset: const Offset(0, 10),
                        ),
                      ],
                    ),
                    child: SizedBox(width: 186, height: 186, child: _mock(i)),
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 28),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var i = 0; i < _labels.length; i++)
              AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                curve: Curves.easeOut,
                margin: const EdgeInsets.symmetric(horizontal: 3),
                width: i == _page ? 18 : 6,
                height: 6,
                decoration: BoxDecoration(
                  color: i == _page
                      ? _accent
                      : scheme.onSurface.withValues(alpha: 0.25),
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
          ],
        ),
        const SizedBox(height: 18),
        ElevatedButton(
          onPressed: () => WidgetPin.request(_which[_page]),
          child: const Padding(
            padding: EdgeInsets.all(15),
            child: Text("Add widget"),
          ),
        ),
      ],
    );
  }

  void _goToPage(int i) => _controller.animateToPage(
        i,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
}
