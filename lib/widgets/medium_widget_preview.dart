import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:retur/models/tripresponse.dart';
import 'package:retur/theme.dart';
import 'package:retur/utils/transportmodes.dart';
import 'package:retur/utils/trip_time.dart';

/// In-app render of the medium home-screen widget — a scaled copy of the native
/// TripWidgetMedium. Every dimension is the native value times the width ratio,
/// so it matches at any size. Pure presentation; the caller resolves the trip.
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

  static const _refWidth = 361.0;
  static const _aspect = 2.146;

  // Widgets use the OS system font, not the app's brand font, so the preview
  // matches what's actually on the Home Screen.
  static String get _systemFont =>
      defaultTargetPlatform == TargetPlatform.iOS ||
              defaultTargetPlatform == TargetPlatform.macOS
          ? 'CupertinoSystemText'
          : 'Roboto';

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, constraints) {
      final w = constraints.maxWidth;
      final s = w / _refWidth;
      final h = w / _aspect;
      final scheme = Theme.of(context).colorScheme;
      return DefaultTextStyle.merge(
        style: TextStyle(fontFamily: _systemFont),
        child: Container(
          height: h,
          padding: EdgeInsets.all(15 * s),
          decoration: BoxDecoration(
            color: scheme.surface,
            borderRadius: BorderRadius.circular(22 * s),
            border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Center(
                  child: SizedBox(
                    height: h * 0.5,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _times(context, s),
                        _rail(s),
                        Flexible(child: _names(s)),
                      ],
                    ),
                  ),
                ),
              ),
              _legs(s),
            ],
          ),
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
      return Center(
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
            Text(hhmm(p.expectedStartTime),
                maxLines: 1,
                style: TextStyle(
                    fontSize: 34 * s, fontWeight: FontWeight.bold, height: 1)),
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
        padding: EdgeInsets.symmetric(horizontal: 10 * s, vertical: 4 * s),
        child: Column(
          children: [
            SvgPicture.asset('assets/dot.svg', height: 8 * s),
            Expanded(child: Container(width: 1 * s, color: Colors.grey)),
            SvgPicture.asset('assets/pin.svg', height: 10 * s),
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
    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.center,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          for (final leg in legs.take(3)) ...[
            _legChip(leg, s),
            SizedBox(width: 3 * s),
          ],
        ],
      ),
    );
  }

  Widget _legChip(Leg leg, double s) {
    final chip = Container(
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
    final dest = leg.frontText;
    return Container(
      decoration: BoxDecoration(
        color: TransportMode.getColor(TransportMode.foot.name)
            .withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(5 * s),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          chip,
          if (dest != null && dest.isNotEmpty)
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 3 * s),
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: 88 * s),
                child: Text(dest,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 11 * s, color: Colors.white)),
              ),
            ),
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
