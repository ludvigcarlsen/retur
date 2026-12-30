import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

class SvgIcon extends StatelessWidget {
  const SvgIcon(this.asset, {super.key, this.size});

  final String asset;
  final double? size;

  @override
  Widget build(BuildContext context) {
    final iconTheme = IconTheme.of(context);
    final color = iconTheme.color ?? Theme.of(context).colorScheme.onSurface;
    final dimension = size ?? iconTheme.size ?? 24;
    return SvgPicture.asset(
      asset,
      width: dimension,
      height: dimension,
      colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
    );
  }
}
