import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:retur/models/tripresponse.dart';
import 'package:retur/theme.dart';
import 'package:retur/utils/transportmodes.dart';
import 'package:retur/utils/trip_time.dart';
import 'package:retur/widgets/leg_card.dart';

/// In-app render of the medium home-screen widget. Pure presentation: the
/// caller resolves the trip and passes the pattern.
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

  static const _topHeight = 74.0;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            height: _topHeight,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(width: 62, child: _times(context)),
                _rail(),
                const SizedBox(width: 2),
                Expanded(child: _names()),
              ],
            ),
          ),
          const SizedBox(height: 11),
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
          _skeleton(context, 54, 26),
          _skeleton(context, 40, 14),
        ],
      );
    }
    final p = pattern;
    if (p == null) {
      return const Align(
        alignment: Alignment.centerRight,
        child: Text("No departures",
            textAlign: TextAlign.right,
            style: TextStyle(fontSize: 13, color: Colors.white70)),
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
            Text(hhmm(p.expectedStartTime),
                style: const TextStyle(
                    fontSize: 29, fontWeight: FontWeight.bold, height: 1)),
            const SizedBox(height: 3),
            Text(minutesUntil(p.expectedStartTime),
                style: const TextStyle(fontSize: 12, color: Colors.white70)),
          ],
        ),
        Text(hhmm(p.expectedEndTime),
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
      ],
    );
  }

  Widget _rail() => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Column(
          children: [
            SvgPicture.asset('assets/dot.svg', height: 8),
            Expanded(
                child: Container(width: 1, color: Colors.grey, margin: const EdgeInsets.symmetric(vertical: 3))),
            SvgPicture.asset('assets/pin.svg', height: 11),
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
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
          Text(toName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
        ],
      );

  Widget _legs() {
    final legs = pattern?.legs
            .where((l) => l.mode != TransportMode.foot.name)
            .toList() ??
        const [];
    if (legs.isEmpty) return const SizedBox(height: 23);
    return Row(
      children: [
        for (final leg in legs.take(4)) ...[
          LegCard.forLeg(leg),
          const SizedBox(width: 4),
        ],
      ],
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
