import 'package:flutter/material.dart';
import 'package:retur/models/tripresponse.dart';
import 'package:retur/theme.dart';
import 'package:flutter_svg/svg.dart';
import 'package:retur/utils/transportmodes.dart';

class LegCard extends StatelessWidget {
  final Color? color;
  final double padding;
  final double height;
  final Widget child;

  const LegCard(
      {super.key,
      required this.child,
      this.color,
      this.padding = 3,
      this.height = 23});

  @override
  Widget build(BuildContext context) {
    return Card(
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.pill)),
      color: color,
      child: Padding(
        padding: EdgeInsets.all(padding),
        child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: height, minWidth: height),
            child: Center(child: child)),
      ),
    );
  }

  static Widget forLeg(Leg leg, {double height = 23, double padding = 6}) {
    if (leg.mode == TransportMode.foot.name) {
      return _WalkLeg(seconds: leg.duration, height: height, padding: padding);
    }
    return LegCard(
      height: height,
      padding: padding,
      color: TransportMode.getColor(leg.mode),
      child: LegCard.transportLeg(leg.mode, leg.line?.publicCode),
    );
  }

  static Widget transportLeg(String transportmode, String? publicCode) {
    return Row(
      children: [
        FittedBox(
          child: SvgPicture.asset(
            TransportMode.transportAssetMap[transportmode] ?? "",
            height: 18,
            width: 18,
            colorFilter: const ColorFilter.mode(Colors.white, BlendMode.srcIn),
          ),
        ),
        publicCode != null
            ? Padding(
                padding: const EdgeInsets.only(left: 2),
                child: Text(publicCode,
                    style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                        color: Colors.white)))
            : Container(),
      ],
    );
  }

  static Widget overflowLeg(int count, Color color) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(5),
        child: Text(
          "+$count",
          style: TextStyle(
              color: color, fontWeight: FontWeight.bold, fontSize: 10),
        ),
      ),
    );
  }
}

class _WalkLeg extends StatelessWidget {
  const _WalkLeg(
      {required this.seconds, required this.height, required this.padding});

  final int? seconds;
  final double height;
  final double padding;

  @override
  Widget build(BuildContext context) {
    final onSurface = Theme.of(context).colorScheme.onSurface;
    return LegCard(
      height: height,
      padding: padding,
      color: onSurface.withValues(alpha: 0.12),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(1),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SvgPicture.asset(
                'assets/foot.svg',
                height: 12,
                colorFilter: ColorFilter.mode(onSurface, BlendMode.srcIn),
              ),
              Text(
                seconds == null ? "" : "${(seconds! / 60).ceil()}",
                style: TextStyle(fontSize: 10, height: 1, color: onSurface),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
