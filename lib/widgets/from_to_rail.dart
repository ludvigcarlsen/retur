import 'package:flutter/material.dart';
import 'package:retur/widgets/rail_marks.dart';

class FromToRail extends StatelessWidget {
  const FromToRail({
    super.key,
    required this.from,
    required this.to,
    required this.rowHeight,
    required this.gap,
    required this.fontSize,
    required this.size,
    this.toTrailing,
    this.textGap = 11,
  });

  final Widget from;
  final Widget to;
  final Widget? toTrailing;
  final double rowHeight;
  final double gap;
  final double fontSize;
  final double size;
  final double textGap;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        RailMarks(
            rowHeight: rowHeight, gap: gap, fontSize: fontSize, size: size),
        SizedBox(width: textGap),
        Expanded(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                  height: rowHeight,
                  child: Align(alignment: Alignment.centerLeft, child: from)),
              SizedBox(height: gap),
              SizedBox(
                height: rowHeight,
                child: Row(children: [
                  Expanded(child: to),
                  if (toTrailing != null) ...[
                    SizedBox(width: textGap - 1),
                    toTrailing!
                  ],
                ]),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
