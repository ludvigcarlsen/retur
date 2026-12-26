import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:retur/models/tripresponse.dart';
import 'package:retur/theme.dart';
import 'package:retur/utils/transportmodes.dart';
import 'package:retur/utils/trip_time.dart';

/// In-app render of the medium home-screen widget, matched to the native
/// TripWidgetMedium layout. Pure presentation: the caller resolves the trip and
/// passes the pattern.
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

  static const _height = 176.0;
  static const _topBlock = 82.0;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      height: _height,
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: Center(
              child: SizedBox(
                height: _topBlock,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _times(context),
                    _rail(),
                    Expanded(child: _names()),
                  ],
                ),
              ),
            ),
          ),
          _legs(),
        ],
      ),
    );
  }

  Widget _times(BuildContext context) {
    if (loading) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          _skeleton(context, 62, 30),
          _skeleton(context, 44, 15),
        ],
      );
    }
    final p = pattern;
    if (p == null) {
      return const Align(
        alignment: Alignment.centerLeft,
        child: Text("No departures",
            style: TextStyle(fontSize: 14, color: Colors.white70)),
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
                  style: const TextStyle(
                      fontSize: 34, fontWeight: FontWeight.bold, height: 1)),
            ),
            Text(minutesUntil(p.expectedStartTime),
                style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Colors.white70)),
          ],
        ),
        Text(hhmm(p.expectedEndTime),
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
      ],
    );
  }

  Widget _rail() => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 6),
        child: Column(
          children: [
            SvgPicture.asset('assets/dot.svg', height: 8),
            Expanded(child: Container(width: 1, color: Colors.grey)),
            SvgPicture.asset('assets/pin.svg', height: 8),
          ],
        ),
      );

  Widget _names() => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(fromName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
          Text(toName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
        ],
      );

  Widget _legs() {
    final legs = pattern?.legs
            .where((l) => l.mode != TransportMode.foot.name)
            .toList() ??
        const [];
    if (legs.isEmpty) return const SizedBox(height: 25);
    return Row(
      children: [
        for (final leg in legs.take(4)) ...[
          _legChip(leg),
          const SizedBox(width: 2),
        ],
      ],
    );
  }

  // Mirrors the native TransportModeCard: 13px glyph, 12pt bold code, 3px
  // padding, 5px corners, mode color.
  Widget _legChip(Leg leg) {
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: TransportMode.getColor(leg.mode),
        borderRadius: BorderRadius.circular(5),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SvgPicture.asset(
            TransportMode.transportAssetMap[leg.mode] ?? '',
            width: 13,
            height: 13,
            colorFilter: const ColorFilter.mode(Colors.white, BlendMode.srcIn),
          ),
          if (leg.line?.publicCode != null) ...[
            const SizedBox(width: 1.5),
            Text(leg.line!.publicCode!,
                style: const TextStyle(
                    fontSize: 12,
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
