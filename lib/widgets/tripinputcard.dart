import 'package:flutter/material.dart';
import 'package:retur/theme.dart';
import 'package:retur/widgets/rail_marks.dart';

class TripInputHeader extends StatelessWidget {
  const TripInputHeader({
    super.key,
    required this.onFromTap,
    required this.onToTap,
    this.fromName,
    this.toName,
    this.activeTag,
    this.ghostTag,
    this.fromPlaceholder,
    this.toPlaceholder,
    this.activeInput,
    this.onSwap,
  });

  final VoidCallback onFromTap;
  final VoidCallback onToTap;
  final String? fromName;
  final String? toName;
  final String? activeTag;

  final String? ghostTag;
  final Widget? fromPlaceholder;
  final Widget? toPlaceholder;
  final Widget? activeInput;
  final VoidCallback? onSwap;

  @override
  Widget build(BuildContext context) {
    return Stack(
      alignment: Alignment.center,
      children: [
        Column(
          children: [
            _EndpointField(
              tag: "From",
              name: fromName,
              onTap: onFromTap,
              active: activeTag == "From",
              dimmed: ghostTag == "From",
              placeholder: fromPlaceholder,
              input: activeTag == "From" ? activeInput : null,
            ),
            const SizedBox(height: 5.0),
            _EndpointField(
              tag: "To",
              name: toName,
              onTap: onToTap,
              active: activeTag == "To",
              dimmed: ghostTag == "To",
              placeholder: toPlaceholder,
              input: activeTag == "To" ? activeInput : null,
            ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10),
          child: Row(
            children: [
              const RailMarks(rowHeight: 52, gap: 5, fontSize: 15, size: 18),
              if (onSwap != null) ...[
                const Spacer(),
                SwapButton(onPressed: onSwap),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _EndpointField extends StatelessWidget {
  const _EndpointField({
    this.tag = "",
    required this.name,
    required this.onTap,
    this.active = false,
    this.dimmed = false,
    this.placeholder,
    this.input,
  });

  final String tag;
  final String? name;
  final VoidCallback onTap;
  final bool active;

  final bool dimmed;

  final Widget? placeholder;

  final Widget? input;

  static const double _valueHeight = 24;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final card = Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding:
            const EdgeInsets.fromLTRB(37, kCardPadding, kCardPadding, kCardPadding),
        child: Row(
          children: [
            Expanded(
              flex: 2,
              child: Text(tag,
                  style: const TextStyle(
                      fontWeight: FontWeight.bold, fontSize: 15)),
            ),
            Expanded(
              flex: 10,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: _valueHeight),
                child: _value(),
              ),
            ),
          ],
        ),
      ),
    );
    final ringed = active
        ? DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppRadius.box),
              boxShadow: [BoxShadow(color: scheme.primary, spreadRadius: 1.5)],
            ),
            child: card,
          )
        : card;
    return InkWell(
      onTap: input != null ? null : onTap,
      borderRadius: BorderRadius.circular(AppRadius.box),
      child: dimmed ? Opacity(opacity: 0.4, child: ringed) : ringed,
    );
  }

  Widget _value() {
    if (input != null) return input!;
    final child = name != null
        ? Text(name!,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 15))
        : (placeholder ?? const SizedBox.shrink());
    return Align(alignment: Alignment.centerLeft, child: child);
  }
}

class SwapButton extends StatelessWidget {
  final VoidCallback? onPressed;
  const SwapButton({super.key, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return ElevatedButton(
      style: ButtonStyle(
          padding: const WidgetStatePropertyAll(EdgeInsets.all(8)),
          minimumSize: const WidgetStatePropertyAll(Size.zero),
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadius.box),
            ),
          ),
          backgroundColor: WidgetStatePropertyAll(
              Theme.of(context).colorScheme.secondaryContainer)),
      onPressed: onPressed,
      child: const RotatedBox(quarterTurns: 1, child: Icon(Icons.sync_alt)),
    );
  }
}
