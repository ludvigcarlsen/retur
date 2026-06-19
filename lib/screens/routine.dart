import 'dart:io' show Platform;

import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:retur/utils/journey_store.dart';
import 'package:retur/utils/routine.dart';

/// Routine opt-in. One toggle, driven by the live OS permission state. The
/// foreground grant turns it on; "Always" / "Allow all the time" is required to
/// run while the app is closed — nudged, never forced. When only Settings can
/// change the permission the toggle is disabled, rather than a live control
/// that silently fails.
class RoutinePage extends StatefulWidget {
  const RoutinePage({super.key});

  @override
  State<RoutinePage> createState() => _RoutinePageState();
}

class _RoutinePageState extends State<RoutinePage> with WidgetsBindingObserver {
  PermissionStatus _whenInUse = PermissionStatus.denied;
  PermissionStatus _always = PermissionStatus.denied;
  bool _enabled = false; // user intent, persisted (distinct from permission)
  bool _bgRequested = false;
  bool _wasAlwaysGranted = false;
  bool _busy = false;

  bool get _fgGranted => _whenInUse.isGranted || _always.isGranted;
  bool get _fgBlocked =>
      !_fgGranted &&
      (_whenInUse.isPermanentlyDenied || _whenInUse.isRestricted);
  bool get _isOn => _enabled && _fgGranted;
  bool get _needsBackground => _isOn && !_always.isGranted;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refresh();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _refresh();
  }

  Future<void> _refresh() async {
    final whenInUse = await Permission.locationWhenInUse.status;
    final always = await Permission.locationAlways.status;
    final enabled = await JourneyStore.routineEnabled();
    final bgRequested = await JourneyStore.routineBackgroundRequested();
    // Background just became available while enabled → register geofences now.
    if (enabled && always.isGranted && !_wasAlwaysGranted) {
      await Routine.sync();
    }
    _wasAlwaysGranted = always.isGranted;
    if (!mounted) return;
    setState(() {
      _whenInUse = whenInUse;
      _always = always;
      _enabled = enabled;
      _bgRequested = bgRequested;
    });
  }

  Future<void> _run(Future<void> Function() action) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await action();
    } finally {
      if (mounted) {
        setState(() => _busy = false);
        await _refresh();
      }
    }
  }

  Future<void> _toggle(bool on) => _run(() async {
        if (!on) {
          await Routine.disable();
          return;
        }
        final fg = await Permission.locationWhenInUse.request();
        if (!fg.isGranted) return;
        await JourneyStore.setRoutineEnabled(true);
        await Routine.sync();
      });

  // The Always / "Allow all the time" prompt shows once; afterwards it silently
  // no-ops, so record that it was offered and route to Settings from then on.
  Future<void> _requestBackground() => _run(() async {
        await JourneyStore.setRoutineBackgroundRequested(true);
        await Permission.locationAlways.request();
      });

  Future<void> _openSettings() => _run(() async => openAppSettings());

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Routine")),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Text("Let your widget follow you",
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          const Text(
            "Routine shows the journey for wherever you are and flips its "
            "direction automatically as you move between your places.",
            style: TextStyle(height: 1.4),
          ),
          const SizedBox(height: 16),
          const Text(
            "It needs background location (“Always” / “Allow all "
            "the time”) so the widget stays right even when Retur is "
            "closed. Retur only uses it on your phone to match you to your "
            "journeys.",
            style: TextStyle(height: 1.4),
          ),
          const SizedBox(height: 28),
          Card(
            child: SwitchListTile(
              title: const Text("Enable Routine"),
              value: _isOn,
              onChanged: (_busy || _fgBlocked) ? null : _toggle,
            ),
          ),
          ..._note(),
        ],
      ),
    );
  }

  List<Widget> _note() {
    if (_fgBlocked) {
      return [
        _card(
          icon: Icons.location_off,
          message: "Routine needs location access to work. Turn it on for "
              "Retur in Settings.",
          action: "Open Settings",
          onAction: _openSettings,
        ),
      ];
    }
    if (_needsBackground) {
      final name = Platform.isIOS ? "“Always”" : "“Allow all the time”";
      final message = _bgRequested
          ? "Routine is on, but to update in the background it needs $name "
              "location. Enable it for Retur in Settings."
          : "Routine is on, but it won't update in the background until you "
              "allow $name location.";
      return [
        _card(
          icon: Icons.warning_amber_rounded,
          message: message,
          action: _bgRequested
              ? "Open Settings"
              : (Platform.isIOS ? "Allow Always" : "Allow all the time"),
          onAction: _bgRequested ? _openSettings : _requestBackground,
        ),
      ];
    }
    return const [];
  }

  Widget _card({
    required IconData icon,
    required String message,
    required String action,
    required VoidCallback onAction,
  }) {
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(icon,
                      size: 20, color: Theme.of(context).colorScheme.error),
                  const SizedBox(width: 10),
                  Expanded(
                      child: Text(message, style: const TextStyle(height: 1.4))),
                ],
              ),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                    onPressed: _busy ? null : onAction, child: Text(action)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
