import 'package:flutter/material.dart';
import 'package:retur/l10n/l10n.dart';
import 'package:retur/theme.dart';
import 'package:retur/widgets/rail_marks.dart';

const double _cardGap = 5;
const double _tagWidth = 48;
const double _railGutter = 37;
const double _valueHeight = 24;
const double _railMarkSize = 18;
const double _tagFontSize = 15;
const double _valueFontSize = 15;
const double _rowHeight = _valueHeight + kCardPadding * 2;
const TextStyle _valueStyle = TextStyle(fontSize: _valueFontSize);

enum TripEndpoint { from, to }

extension on TripEndpoint {
  String label(AppLocalizations l10n) =>
      this == TripEndpoint.from ? l10n.endpointFrom : l10n.endpointTo;
}

class TripInputHeader extends StatelessWidget {
  const TripInputHeader({
    super.key,
    required this.onFromTap,
    required this.onToTap,
    this.fromName,
    this.toName,
    this.activeEndpoint,
    this.ghostEndpoint,
    this.fromPlaceholder,
    this.toPlaceholder,
    this.editController,
    this.onEditChanged,
    this.onSwap,
  });

  final VoidCallback onFromTap;
  final VoidCallback onToTap;
  final String? fromName;
  final String? toName;
  final TripEndpoint? activeEndpoint;
  final TripEndpoint? ghostEndpoint;
  final Widget? fromPlaceholder;
  final Widget? toPlaceholder;
  final TextEditingController? editController;
  final ValueChanged<String>? onEditChanged;
  final VoidCallback? onSwap;

  bool _isEditing(TripEndpoint endpoint) =>
      editController != null && activeEndpoint == endpoint;

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _EndpointCard(
              endpoint: TripEndpoint.from,
              name: fromName,
              placeholder: fromPlaceholder,
              active: activeEndpoint == TripEndpoint.from,
              dimmed: ghostEndpoint == TripEndpoint.from,
              onTap: onFromTap,
              editController: _isEditing(TripEndpoint.from) ? editController : null,
              onEditChanged: onEditChanged,
            ),
            const SizedBox(height: _cardGap),
            _EndpointCard(
              endpoint: TripEndpoint.to,
              name: toName,
              placeholder: toPlaceholder,
              active: activeEndpoint == TripEndpoint.to,
              dimmed: ghostEndpoint == TripEndpoint.to,
              onTap: onToTap,
              editController: _isEditing(TripEndpoint.to) ? editController : null,
              onEditChanged: onEditChanged,
            ),
          ],
        ),
        Positioned(
          left: 10,
          top: 0,
          bottom: 0,
          child: Center(
            child: RailMarks(
              rowHeight: _rowHeight,
              gap: _cardGap,
              fontSize: _valueFontSize,
              size: _railMarkSize,
            ),
          ),
        ),
        if (onSwap != null)
          Positioned(
            right: 10,
            top: 0,
            bottom: 0,
            child: Center(child: SwapButton(onPressed: onSwap)),
          ),
      ],
    );
  }
}

class _EndpointCard extends StatelessWidget {
  const _EndpointCard({
    required this.endpoint,
    required this.name,
    required this.onTap,
    this.active = false,
    this.dimmed = false,
    this.placeholder,
    this.editController,
    this.onEditChanged,
  });

  final TripEndpoint endpoint;
  final String? name;
  final VoidCallback onTap;
  final bool active;
  final bool dimmed;
  final Widget? placeholder;
  final TextEditingController? editController;
  final ValueChanged<String>? onEditChanged;

  bool get _editing => editController != null;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final card = DecoratedBox(
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(AppRadius.box),
        border: Border.all(
          color: active ? scheme.primary : Colors.transparent,
          width: 1.5,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
            _railGutter, kCardPadding, kCardPadding, kCardPadding),
        child: Row(
          children: [
            SizedBox(
              width: _tagWidth,
              child: Text(
                endpoint.label(context.l10n),
                style: const TextStyle(
                    fontWeight: FontWeight.bold, fontSize: _tagFontSize),
              ),
            ),
            Expanded(child: _buildValue(scheme)),
          ],
        ),
      ),
    );
    return InkWell(
      onTap: _editing ? null : onTap,
      borderRadius: BorderRadius.circular(AppRadius.box),
      child: dimmed ? Opacity(opacity: 0.4, child: card) : card,
    );
  }

  Widget _buildValue(ColorScheme scheme) {
    final Widget child;
    if (_editing) {
      child = TextField(
        controller: editController,
        autofocus: true,
        onChanged: onEditChanged,
        cursorColor: scheme.primary,
        style: _valueStyle,
        textAlignVertical: TextAlignVertical.center,
        decoration: const InputDecoration(
          isCollapsed: true,
          border: InputBorder.none,
        ),
      );
    } else if (name != null) {
      child = Text(
        name!,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: _valueStyle,
      );
    } else {
      child = placeholder ?? const SizedBox.shrink();
    }
    return SizedBox(
      height: _valueHeight,
      child: Align(alignment: Alignment.centerLeft, child: child),
    );
  }
}

class SwapButton extends StatelessWidget {
  const SwapButton({super.key, required this.onPressed});

  final VoidCallback? onPressed;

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
            Theme.of(context).colorScheme.secondaryContainer),
      ),
      onPressed: onPressed,
      child: const RotatedBox(quarterTurns: 1, child: Icon(Icons.sync_alt)),
    );
  }
}
