import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:retur/models/journey.dart' show StopPlace;
import 'package:retur/models/place.dart';
import 'package:retur/screens/routine_onboarding.dart';
import 'package:retur/screens/search.dart';
import 'package:retur/theme.dart';
import 'package:retur/utils/journey_store.dart';

class RoutinePage extends StatefulWidget {
  const RoutinePage({super.key});

  @override
  State<RoutinePage> createState() => _RoutinePageState();
}

class _RoutinePageState extends State<RoutinePage> with WidgetsBindingObserver {
  Place? _home;
  bool _enabled = false;
  bool _busy = false;
  bool _loading = true;

  // Routine is "set up" once the user finished onboarding (enabled + a home),
  // NOT based on the live permission — iOS grants Always provisionally and
  // confirms it later, so gating on alwaysGranted would bounce a configured user
  // back to the first-run promo. Permission gaps are surfaced inside management.
  bool get _isSetUp => _enabled && _home != null;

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
    final home = await JourneyStore.homePlace();
    final enabled = await JourneyStore.routineEnabled();
    if (!mounted) return;
    setState(() {
      _home = home;
      _enabled = enabled;
      _loading = false;
    });
  }

  Future<void> _startSetup() async {
    await Navigator.push<bool>(
        context, MaterialPageRoute(builder: (_) => const RoutineOnboarding()));
    await _refresh();
  }

  Future<void> _changeHome() async {
    final stop = await Navigator.push<StopPlace>(
        context, MaterialPageRoute(builder: (_) => const Search()));
    if (stop == null || !mounted) return;
    setState(() => _busy = true);
    try {
      await JourneyStore.setHome(stop);
    } finally {
      if (mounted) {
        setState(() => _busy = false);
        await _refresh();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Routine")),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : (_isSetUp ? _management() : _intro()),
    );
  }

  Widget _intro() {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const SizedBox(height: 16),
        const Text("Let your widget follow you",
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
        const SizedBox(height: 12),
        const Text(
          "Routine shows the right journey based on your location, keeping your widget up to date as you move along!",
          style: TextStyle(height: 1.4),
        ),
        const SizedBox(height: 16),
        ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.box),
          child: Image.asset('assets/routine_hero.png'),
        ),
        const SizedBox(height: 24),
        ElevatedButton(
          onPressed: _busy ? null : _startSetup,
          child: const Text("Get started"),
        ),
      ],
    );
  }

  Widget _management() {
    final home = _home!;
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Card(
          child: ListTile(
            contentPadding:
                const EdgeInsets.symmetric(horizontal: kCardPadding),
            titleAlignment: ListTileTitleAlignment.center,
            leading: SizedBox(
              width: 22,
              height: 22,
              child: SvgPicture.asset('assets/house.svg', fit: BoxFit.contain),
            ),
            title: const Text("Home"),
            subtitle: Text(home.stop.name),
            trailing: TextButton(
              onPressed: _busy ? null : _changeHome,
              child: const Text("Change"),
            ),
          ),
        ),
      ],
    );
  }
}
