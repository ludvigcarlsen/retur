import 'dart:io' show Platform;

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:retur/models/journey.dart' show StopPlace;
import 'package:retur/models/place.dart';
import 'package:retur/screens/search.dart';
import 'package:retur/utils/journey_store.dart';
import 'package:retur/utils/routine.dart';
import 'package:retur/utils/routine_permissions.dart';

/// The Routine setup flow. The current step is DERIVED from live state on every
/// refresh (never stored), so it resumes wherever the user left off, self-heals
/// if permissions change in Settings, and cancelling just pops. Pops `true` once
/// Always is granted and a home is set (Routine active).
enum _Step { foreground, foregroundBlocked, always, alwaysBlocked, home }

class RoutineOnboarding extends StatefulWidget {
  const RoutineOnboarding({super.key});

  @override
  State<RoutineOnboarding> createState() => _RoutineOnboardingState();
}

class _RoutineOnboardingState extends State<RoutineOnboarding>
    with WidgetsBindingObserver {
  RoutinePermissionState _perm = RoutinePermissionState.initial;
  bool _bgRequested = false;
  bool _homeSet = false;
  Place? _suggestedHome;
  bool _busy = false;
  bool _finalizing = false;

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

  // Home first: by the time we ask for location, the user has set their home,
  // so the permission prompt is self-explanatory ("show the way back to here").
  // null = nothing left to do → finalize and pop.
  _Step? get _step {
    if (!_homeSet) return _Step.home;
    if (!_perm.foregroundGranted) {
      return _perm.foregroundBlocked ? _Step.foregroundBlocked : _Step.foreground;
    }
    if (!_perm.alwaysGranted) {
      return _bgRequested ? _Step.alwaysBlocked : _Step.always;
    }
    return null;
  }

  Future<void> _refresh() async {
    final perm = await RoutinePermissions.read();
    final bgRequested = await JourneyStore.routineBackgroundRequested();
    final home = await JourneyStore.homePlaceId();
    final suggested = home == null ? await JourneyStore.suggestedHome() : null;
    if (!mounted) return;
    setState(() {
      _perm = perm;
      _bgRequested = bgRequested;
      _homeSet = home != null;
      _suggestedHome = suggested;
    });
    if (_step == null) await _finish();
  }

  Future<void> _finish() async {
    if (_finalizing) return;
    _finalizing = true;
    await JourneyStore.setRoutineEnabled(true);
    await Routine.sync();
    if (mounted) Navigator.pop(context, true);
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

  Future<void> _requestForeground() =>
      _run(() => RoutinePermissions.requestForeground());

  Future<void> _requestAlways() => _run(() async {
        await JourneyStore.setRoutineBackgroundRequested(true);
        await RoutinePermissions.requestBackground();
      });

  Future<void> _openSettings() => _run(RoutinePermissions.openSettings);

  Future<void> _useSuggested(Place p) =>
      _run(() => JourneyStore.setHomePlaceId(p.id));

  Future<void> _pickHome() async {
    final stop = await Navigator.push<StopPlace>(
        context, MaterialPageRoute(builder: (_) => const Search()));
    if (stop == null || !mounted) return;
    await _run(() => JourneyStore.setHome(stop));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(),
      body: SafeArea(
        child: Column(
          children: [
            _stepIndicator(),
            Expanded(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 250),
                child: _body(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  static const _totalSteps = 3;

  // Home → Location → Background. The "blocked" variants are the same logical
  // step (stuck), so they share an index.
  int get _stepIndex {
    switch (_step) {
      case _Step.home:
        return 0;
      case _Step.foreground:
      case _Step.foregroundBlocked:
        return 1;
      case _Step.always:
      case _Step.alwaysBlocked:
        return 2;
      case null:
        return _totalSteps;
    }
  }

  Widget _stepIndicator() {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 4),
      child: Row(
        children: [
          for (var i = 0; i < _totalSteps; i++) ...[
            if (i > 0) const SizedBox(width: 8),
            Expanded(
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                height: 4,
                decoration: BoxDecoration(
                  color: i <= _stepIndex
                      ? scheme.primary
                      : scheme.onSurface.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _body() {
    switch (_step) {
      case _Step.foreground:
        return _actionStep(
          key: 'fg',
          icon: Icons.my_location,
          title: "Allow location",
          body: "Routine uses your location to recognise when you're away from "
              "home and show the way back.",
          action: "Allow location",
          onAction: _requestForeground,
        );
      case _Step.always:
        final allow = Platform.isIOS ? "Always" : "Allow all the time";
        return _actionStep(
          key: 'always',
          icon: Icons.shield_outlined,
          title: "Allow location “$allow”",
          body: "Routine only works when it can check your location in the "
              "background, even while Retur is closed. On the next prompt, "
              "choose “$allow”.",
          action: "Continue",
          onAction: _requestAlways,
        );
      case _Step.foregroundBlocked:
        return _actionStep(
          key: 'fgblocked',
          icon: Icons.location_off,
          title: "Location is off",
          body: "Routine needs location access. Turn it on for Retur in "
              "Settings, then come back.",
          action: "Open Settings",
          onAction: _openSettings,
        );
      case _Step.alwaysBlocked:
        final allow = Platform.isIOS ? "Always" : "Allow all the time";
        return _actionStep(
          key: 'alwaysblocked',
          icon: Icons.shield_outlined,
          title: "Background location needed",
          body: "Routine needs “$allow” location to work while Retur is "
              "closed. Set Location to “$allow” for Retur in Settings.",
          action: "Open Settings",
          onAction: _openSettings,
        );
      case _Step.home:
        return _homeStep();
      case null:
        return const Center(child: CircularProgressIndicator());
    }
  }

  // Single-action step layout.
  Widget _actionStep({
    required String key,
    required IconData icon,
    required String title,
    required String body,
    required String action,
    required VoidCallback onAction,
  }) {
    return Padding(
      key: ValueKey(key),
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Spacer(),
          Icon(icon, size: 56, color: Theme.of(context).colorScheme.primary),
          const SizedBox(height: 24),
          Text(title,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          Text(body,
              textAlign: TextAlign.center,
              style: const TextStyle(height: 1.4)),
          const Spacer(),
          ElevatedButton(
            onPressed: _busy ? null : onAction,
            child: Text(action),
          ),
        ],
      ),
    );
  }

  Widget _homeStep() {
    final suggested = _suggestedHome;
    return Padding(
      key: const ValueKey('home'),
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Spacer(),
          SizedBox(
            width: 56,
            height: 56,
            child: SvgPicture.asset('assets/house.svg', fit: BoxFit.contain),
          ),
          const SizedBox(height: 24),
          const Text("Set your home",
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          const Text("Routine shows the way back here whenever you're out.",
              textAlign: TextAlign.center, style: TextStyle(height: 1.4)),
          const Spacer(),
          if (suggested != null) ...[
            ElevatedButton(
              onPressed: _busy ? null : () => _useSuggested(suggested),
              child: Text("Use ${suggested.stop.name}"),
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: _busy ? null : _pickHome,
              child: const Text("Choose another place"),
            ),
          ] else
            ElevatedButton(
              onPressed: _busy ? null : _pickHome,
              child: const Text("Choose your home"),
            ),
        ],
      ),
    );
  }
}
