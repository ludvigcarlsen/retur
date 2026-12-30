import 'dart:async';

import 'package:flutter/material.dart';
import 'package:retur/l10n/l10n.dart';
import 'package:retur/models/trip_settings.dart';
import 'package:retur/widgets/app_switch.dart';

class TripSettingsView extends StatelessWidget {
  final TripSettings settings;

  const TripSettingsView({super.key, required this.settings});

  @override
  Widget build(BuildContext context) {
    return ListView(
      shrinkWrap: true,
      children: [
        AsyncToggle(
            text: context.l10n.includeFirstWalkTitle,
            description: context.l10n.includeFirstWalkBody,
            value: settings.includeFirstWalk,
            onChanged: (value) {
              settings.includeFirstWalk = value;
              return Future<bool>.value(value);
            }),
        const SizedBox(height: 20),
        ElevatedButton(
          onPressed: () => Navigator.pop(context, settings),
          child: Padding(
            padding: const EdgeInsets.all(15.0),
            child: Text(context.l10n.confirm),
          ),
        ),
      ],
    );
  }
}

class AsyncToggle extends StatefulWidget {
  final String text;
  final String? description;
  final Future<bool> Function(bool) onChanged;
  final bool value;

  const AsyncToggle(
      {super.key,
      required this.value,
      required this.text,
      this.description,
      required this.onChanged});

  @override
  State<AsyncToggle> createState() => _AsyncToggleState();
}

class _AsyncToggleState extends State<AsyncToggle> {
  late bool _value = widget.value;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(widget.text),
          widget.description == null
              ? Container()
              : Text(
                  widget.description!,
                  style: TextStyle(
                      fontSize: 11,
                      color: Theme.of(context)
                          .colorScheme
                          .onSurface
                          .withValues(alpha: 0.6)),
                )
        ]),
        const Spacer(),
        AppSwitch(
          value: _value,
          onChanged: (value) {
            widget.onChanged(value).then((asyncValue) {
              setState(() => _value = asyncValue);
            });
          },
        ),
      ],
    );
  }
}
