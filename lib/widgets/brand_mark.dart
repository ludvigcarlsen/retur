import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// The Rutine ribbon-R mark, tinted to the current foreground so it reads as one
/// color with adjacent text. Pass [color] to override (e.g. a muted footer).
class BrandMark extends StatelessWidget {
  const BrandMark({super.key, this.height = 36, this.color});

  final double height;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final tint = color ?? Theme.of(context).colorScheme.onSurface;
    return SvgPicture.asset(
      'assets/rutine_mark.svg',
      height: height,
      colorFilter: ColorFilter.mode(tint, BlendMode.srcIn),
    );
  }
}
