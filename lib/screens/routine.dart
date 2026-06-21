import 'dart:io' show Platform;

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:retur/models/journey.dart' show StopPlace;
import 'package:retur/models/place.dart';
import 'package:retur/screens/search.dart';
import 'package:retur/utils/journey_store.dart';
import 'package:retur/utils/routine.dart';
import 'package:retur/utils/routine_permissions.dart';

class RoutinePage extends StatefulWidget {
  const RoutinePage({super.key});

  @override
  State<RoutinePage> createState() => _RoutinePageState();
}

class _RoutinePageState extends State<RoutinePage> with WidgetsBindingObserver {
  RoutinePermissionState _perm = RoutinePermissionState.initial;
  bool _enabled = false; // user intent, persisted (distinct from permission)
  bool _bgRequested = false;
  bool _wasAlwaysGranted = false;
  bool _busy = false;
  Place? _home;
  Place? _suggestedHome; // most common journey origin, when home isn't set

  bool get _isOn => _enabled && _perm.foregroundGranted;
  bool get _needsBackground => _isOn && !_perm.alwaysGranted;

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
    final perm = await RoutinePermissions.read();
    final enabled = await JourneyStore.routineEnabled();
    final bgRequested = await JourneyStore.routineBackgroundRequested();
    final home = await JourneyStore.homePlace();
    final suggested = home == null ? await JourneyStore.suggestedHome() : null;
    // Background just became available while enabled → register geofences now.
    if (enabled && perm.alwaysGranted && !_wasAlwaysGranted) {
      await Routine.sync();
    }
    _wasAlwaysGranted = perm.alwaysGranted;
    if (!mounted) return;
    setState(() {
      _perm = perm;
      _enabled = enabled;
      _bgRequested = bgRequested;
      _home = home;
      _suggestedHome = suggested;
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
        final perm = await RoutinePermissions.requestForeground();
        if (!perm.foregroundGranted) return;
        await JourneyStore.setRoutineEnabled(true);
        await Routine.sync();
      });

  // The Always / "Allow all the time" prompt shows once; afterwards it silently
  // no-ops, so record that it was offered and route to Settings from then on.
  Future<void> _requestBackground() => _run(() async {
        await JourneyStore.setRoutineBackgroundRequested(true);
        await RoutinePermissions.requestBackground();
      });

  Future<void> _openSettings() => _run(RoutinePermissions.openSettings);

  Future<void> _pickHome() async {
    final stop = await Navigator.push<StopPlace>(
        context, MaterialPageRoute(builder: (_) => const Search()));
    if (stop == null || !mounted) return;
    await _run(() => JourneyStore.setHome(stop));
  }

  Future<void> _useSuggested(Place p) =>
      _run(() => JourneyStore.setHomePlaceId(p.id));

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
            "When you're away from home, your widget automatically shows the "
            "fastest way back.",
            style: TextStyle(height: 1.4),
          ),
          const SizedBox(height: 24),
          _homeCard(),
          const SizedBox(height: 12),
          Card(
            child: SwitchListTile(
              title: const Text("Enable Routine"),
              value: _isOn,
              onChanged: (_busy || _perm.foregroundBlocked) ? null : _toggle,
            ),
          ),
          ..._note(),
        ],
      ),
    );
  }

  Widget _houseIcon() => SizedBox(
        width: 22,
        height: 22,
        child: SvgPicture.asset('assets/house.svg', fit: BoxFit.contain),
      );

  Widget _homeCard() {
    final home = _home;
    if (home != null) {
      return Card(
        child: ListTile(
          leading: _houseIcon(),
          title: const Text("Home"),
          subtitle: Text(home.stop.name),
          trailing: TextButton(
            onPressed: _busy ? null : _pickHome,
            child: const Text("Change"),
          ),
        ),
      );
    }
    final suggested = _suggestedHome;
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                _houseIcon(),
                const SizedBox(width: 12),
                const Expanded(
                    child: Text("Set your home",
                        style: TextStyle(fontWeight: FontWeight.bold))),
              ],
            ),
            const SizedBox(height: 6),
            const Text("Routine shows the way back here whenever you're out.",
                style: TextStyle(height: 1.4)),
            Align(
              alignment: Alignment.centerRight,
              child: Wrap(
                children: [
                  if (suggested != null)
                    TextButton(
                      onPressed: _busy ? null : () => _useSuggested(suggested),
                      child: Text("Use ${suggested.stop.name}"),
                    ),
                  TextButton(
                      onPressed: _busy ? null : _pickHome,
                      child: const Text("Choose")),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _note() {
    if (_perm.foregroundBlocked) {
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
