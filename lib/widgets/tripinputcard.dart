import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:retur/theme.dart';

/// The From/To input pair with the dot-line-pin rail laid over its left gutter.
/// One source of truth shared by the journey editor, the first-run welcome and
/// the combined journey setup, so the geometry matches everywhere.
///
/// [onSwap] adds the swap button (editor only). [activeTag] draws the focus ring
/// on the field being edited; [activeInput] (optional) is shown inside that
/// field's value slot, turning the card itself into the search input.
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

  /// The field drawn as a dimmed ghost (an endpoint not yet in play).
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
            LocationCard(
              tag: "From",
              name: fromName,
              onTap: onFromTap,
              active: activeTag == "From",
              dimmed: ghostTag == "From",
              placeholder: fromPlaceholder,
              input: activeTag == "From" ? activeInput : null,
            ),
            const SizedBox(height: 5.0),
            LocationCard(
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
          padding: const EdgeInsets.all(10),
          child: Row(
            children: [
              const _Rail(),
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

class _Rail extends StatelessWidget {
  const _Rail();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        SvgPicture.asset('assets/dot.svg', height: 13),
        Container(
            width: 2,
            height: 32,
            color: Theme.of(context).colorScheme.outlineVariant),
        SvgPicture.asset('assets/pin.svg', height: 18),
      ],
    );
  }
}

class LocationCard extends StatelessWidget {
  const LocationCard({
    super.key,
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

  /// Fades the whole row — a ghost endpoint not yet in play.
  final bool dimmed;

  /// Shown dimmed when [name] and [input] are null (e.g. "Destination" or the
  /// cycling welcome hint).
  final Widget? placeholder;

  /// Shown in the value slot instead of text — the inline search field used by
  /// the combined setup page.
  final Widget? input;

  // Constant value-slot height so swapping text ⇄ input ⇄ hint never reflows the
  // card (which would make it resize and the rail jump during the Hero rise).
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
              child: SizedBox(height: _valueHeight, child: _value()),
            ),
          ],
        ),
      ),
    );
    final ringed = active
        // A box-shadow ring, not a border, so turning the field active never
        // reflows its content (a border would inset the row by its width).
        ? DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppRadius.box),
              boxShadow: [BoxShadow(color: scheme.primary, spreadRadius: 1.5)],
            ),
            child: card,
          )
        : card;
    return InkWell(
      // When a field holds the live input, let taps reach the TextField (caret /
      // keyboard) instead of re-triggering the switch handler.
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
