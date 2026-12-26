import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:retur/models/tripresponse.dart';
import 'package:retur/theme.dart';
import 'package:retur/utils/transportmodes.dart';
import 'package:retur/utils/trip_time.dart';

/// In-app render of the medium home-screen widget. A pixel-faithful copy of the
/// native TripWidgetMedium: every dimension is the native value scaled by the
/// preview's width relative to a real medium widget, so it looks identical at
/// any size. Pure presentation — the caller resolves the trip.
class MediumWidgetPreview extends StatelessWidget {
  const MediumWidgetPreview({
    super.key,
    required this.fromName,
    required this.toName,
    this.pattern,
    this.loading = false,
  });

  final String fromName;
  final String toName;
  final TripPattern? pattern;
  final bool loading;

  // Reference medium-widget metrics (pt), from TripWidgetMedium.swift.
  static const _refWidth = 361.0;
  static const _aspect = 2.15; // systemMedium w:h

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, constraints) {
      final w = constraints.maxWidth;
      final s = w / _refWidth;
      final scheme = Theme.of(context).colorScheme;
      return Container(
        height: w / _aspect,
        padding: EdgeInsets.all(15 * s),
        decoration: BoxDecoration(
          color: scheme.surface,
          borderRadius: BorderRadius.circular(22 * s),
          border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _times(context, s),
                  _rail(s),
                  Expanded(child: _names(s)),
                ],
              ),
            ),
            SizedBox(height: 10 * s),
            _legs(s),
          ],
        ),
      );
    });
  }

  Widget _times(BuildContext context, double s) {
    if (loading) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          _skeleton(context, 62 * s, 30 * s),
          _skeleton(context, 44 * s, 15 * s),
        ],
      );
    }
    final p = pattern;
    if (p == null) {
      return Align(
        alignment: Alignment.centerLeft,
        child: Text("No departures",
            style: TextStyle(fontSize: 14 * s, color: Colors.white70)),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          mainAxisSize: MainAxisSize.min,
          children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerRight,
              child: Text(hhmm(p.expectedStartTime),
                  maxLines: 1,
                  softWrap: false,
                  style: TextStyle(
                      fontSize: 34 * s,
                      fontWeight: FontWeight.bold,
                      height: 1)),
            ),
            Text(minutesUntil(p.expectedStartTime),
                style: TextStyle(
                    fontSize: 12 * s,
                    fontWeight: FontWeight.w600,
                    color: Colors.white70)),
          ],
        ),
        Text(hhmm(p.expectedEndTime),
            style: TextStyle(fontSize: 15 * s, fontWeight: FontWeight.bold)),
      ],
    );
  }

  Widget _rail(double s) => Padding(
        padding: EdgeInsets.symmetric(horizontal: 5 * s, vertical: 10 * s),
        child: Column(
          children: [
            SvgPicture.asset('assets/dot.svg', height: 8 * s),
            Expanded(child: Container(width: 1 * s, color: Colors.grey)),
            SvgPicture.asset('assets/pin.svg', height: 8 * s),
          ],
        ),
      );

  Widget _names(double s) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(fromName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 15 * s, fontWeight: FontWeight.bold)),
          Text(toName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 15 * s, fontWeight: FontWeight.bold)),
        ],
      );

  Widget _legs(double s) {
    final legs = pattern?.legs
            .where((l) => l.mode != TransportMode.foot.name)
            .toList() ??
        const [];
    if (legs.isEmpty) return SizedBox(height: 25 * s);
    return Row(
      children: [
        for (final leg in legs.take(4)) ...[
          _legChip(leg, s),
          SizedBox(width: 2 * s),
        ],
      ],
    );
  }

  // Native TransportModeCard: 13pt glyph, 12pt bold code, 3pt padding, 5pt
  // corners, 1.5pt gap, mode color.
  Widget _legChip(Leg leg, double s) {
    return Container(
      padding: EdgeInsets.all(3 * s),
      decoration: BoxDecoration(
        color: TransportMode.getColor(leg.mode),
        borderRadius: BorderRadius.circular(5 * s),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SvgPicture.asset(
            TransportMode.transportAssetMap[leg.mode] ?? '',
            width: 13 * s,
            height: 13 * s,
            colorFilter: const ColorFilter.mode(Colors.white, BlendMode.srcIn),
          ),
          if (leg.line?.publicCode != null) ...[
            SizedBox(width: 1.5 * s),
            Text(leg.line!.publicCode!,
                style: TextStyle(
                    fontSize: 12 * s,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                    height: 1)),
          ],
        ],
      ),
    );
  }

  Widget _skeleton(BuildContext context, double width, double height) =>
      Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: AppColors.of(context).skeleton,
          borderRadius: BorderRadius.circular(6),
        ),
      );
}
