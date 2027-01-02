import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

class RailMarks extends StatelessWidget {
  static const _dotRatio = 0.72;
  static const _lineRatio = 0.12;
  static const _slotRatio = 0.9;
  static const _baselineRatio = 0.28;

  const RailMarks({
    super.key,
    required this.rowHeight,
    required this.gap,
    required this.fontSize,
    required this.size,
  });

  final double rowHeight;
  final double gap;
  final double fontSize;
  final double size;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final lineColor = scheme.onSurface.withValues(alpha: 0.20);
    final pinColor = scheme.onSurfaceVariant;
    final pinSize = size;
    final dotSize = size * _dotRatio;
    final lineWidth = (size * _lineRatio).clamp(1.0, 2.0);
    final slot = size * _slotRatio;
    final baseline = fontSize * _baselineRatio;

    final fromCenter = rowHeight / 2;
    final toCenter = rowHeight * 1.5 + gap;
    final total = rowHeight * 2 + gap;
    final pinTop = toCenter + baseline - pinSize;

    return SizedBox(
      width: slot,
      height: total,
      child: Stack(
        children: [
          Positioned(
            top: fromCenter,
            bottom: total - pinTop,
            left: slot / 2 - lineWidth / 2,
            child: Container(width: lineWidth, color: lineColor),
          ),
          Positioned(
            top: fromCenter - dotSize / 2,
            left: 0,
            right: 0,
            child: Center(
                child: SvgPicture.asset('assets/dot.svg', height: dotSize)),
          ),
          Positioned(
            top: pinTop,
            left: 0,
            right: 0,
            child: Center(
                child: SvgPicture.asset('assets/pin.svg',
                    height: pinSize,
                    colorFilter: ColorFilter.mode(pinColor, BlendMode.srcIn))),
          ),
        ],
      ),
    );
  }
}
