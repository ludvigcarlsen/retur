import 'package:animations/animations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:retur/constants.dart';
import 'package:retur/models/journey.dart' show StopPlace;
import 'package:retur/models/place.dart';
import 'package:retur/screens/search.dart';
import 'package:retur/utils/journey_store.dart';
import 'package:retur/utils/routine_permissions.dart';
import 'package:url_launcher/url_launcher.dart';

/// The Routine setup flow. The current step is DERIVED from live state on every
/// refresh (never stored), so it resumes wherever the user left off, self-heals
/// if permissions change in Settings, and cancelling just pops. Once a home is
/// set and location is granted, a done step confirms it; its button pops `true`.
///
/// Background (Always) isn't its own step: iOS requires When-In-Use before it,
/// so the one location step asks for both (two system dialogs) rather than
/// deferring to iOS's provisional-Always prompt, whose timing we can't control.
enum _Step { home, foreground, foregroundBlocked, done }

class RoutineOnboarding extends StatefulWidget {
  const RoutineOnboarding({super.key});

  @override
  State<RoutineOnboarding> createState() => _RoutineOnboardingState();
}

class _RoutineOnboardingState extends State<RoutineOnboarding>
    with WidgetsBindingObserver {
  RoutinePermissionState _perm = RoutinePermissionState.initial;
  bool _homeSet = false;
  Place? _suggestedHome;
  bool _busy = false;
  bool _enabled = false;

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
  _Step get _step {
    if (!_homeSet) return _Step.home;
    if (!_perm.foregroundGranted) {
      return _perm.foregroundBlocked
          ? _Step.foregroundBlocked
          : _Step.foreground;
    }
    // When-In-Use granted. The location action also fired the Always request, so
    // iOS now has provisional Always and will prompt to confirm it later — setup
    // is complete.
    return _Step.done;
  }

  Future<void> _refresh() async {
    final perm = await RoutinePermissions.read();
    final home = await JourneyStore.homePlaceId();
    final suggested = home == null ? await JourneyStore.suggestedHome() : null;
    if (!mounted) return;
    setState(() {
      _perm = perm;
      _homeSet = home != null;
      _suggestedHome = suggested;
    });
    // Persist on reaching done so the state is correct even if the user quits on
    // the success screen; the Done button is what pops.
    if (_step == _Step.done && !_enabled) {
      _enabled = true;
      await JourneyStore.setRoutineEnabled(true);
    }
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

  // Request When-In-Use, then immediately Always. iOS grants provisional Always
  // off the When-In-Use approval and defers its own "Always" confirmation prompt
  // to later background use, so this is one prompt now, not two.
  Future<void> _requestLocation() => _run(() async {
        await RoutinePermissions.requestForeground();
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
              child: PageTransitionSwitcher(
                duration: const Duration(milliseconds: 300),
                transitionBuilder: (child, primary, secondary) =>
                    SharedAxisTransition(
                  animation: primary,
                  secondaryAnimation: secondary,
                  transitionType: SharedAxisTransitionType.horizontal,
                  fillColor: Colors.transparent,
                  child: child,
                ),
                child: _body(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  static const _totalSteps = 3;

  // Fixed top offset for each step's content, so the icon/title stay anchored as
  // you move between pages instead of re-centering to each page's height.
  static const _contentTop = 48.0;

  // Home → Location. The "blocked" variant is the same logical step (stuck), so
  // it shares an index.
  int get _stepIndex {
    switch (_step) {
      case _Step.home:
        return 0;
      case _Step.foreground:
      case _Step.foregroundBlocked:
        return 1;
      case _Step.done:
        return 2;
    }
  }

  Widget _stepIndicator() {
    final scheme = Theme.of(context).colorScheme;
    final idx = _stepIndex;
    final dur = MediaQuery.of(context).disableAnimations
        ? Duration.zero
        : const Duration(milliseconds: 300);
    final rail = scheme.outlineVariant;

    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 14, 24, 8),
      child: Row(
        children: [
          for (var i = 0; i < _totalSteps; i++) ...[
            if (i > 0) const SizedBox(width: 6),
            Expanded(
              child: AnimatedContainer(
                duration: dur,
                height: 5,
                decoration: BoxDecoration(
                  color: idx >= i ? scheme.primary : rail,
                  borderRadius: BorderRadius.circular(3),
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
          key: 'loc',
          icon: _stepSvg('assets/pin.svg'),
          title: "Location access",
          body:
              "Your widget shows the right journey for wherever you are and updates as you move, even when the app is closed.",
          action: "Enable location",
          onAction: _requestLocation,
          footer: _privacyLink(),
        );
      case _Step.foregroundBlocked:
        return _actionStep(
          key: 'locblocked',
          icon: _stepIcon(Icons.location_off),
          title: "Location is off",
          body: "Turn on location for $kAppName in Settings, then come back.",
          action: "Open Settings",
          onAction: _openSettings,
          footer: _privacyLink(),
        );
      case _Step.home:
        return _homeStep();
      case _Step.done:
        return _doneStep();
    }
  }

  // 56px theme-blue step glyph, from a Material icon or an SVG asset.
  Widget _stepIcon(IconData icon) =>
      Icon(icon, size: 56, color: Theme.of(context).colorScheme.primary);

  Widget _stepSvg(String asset) => SizedBox(
        width: 56,
        height: 56,
        child: SvgPicture.asset(asset,
            fit: BoxFit.contain,
            colorFilter: ColorFilter.mode(
                Theme.of(context).colorScheme.primary, BlendMode.srcIn)),
      );

  // Centered header: the glyph anchors the eye, title and body stacked below it.
  // Wrapped in Center because _stepScaffold's column stretches its children.
  Widget _stepHeader(Widget icon, String title, String body) {
    final scheme = Theme.of(context).colorScheme;
    return Center(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          icon,
          const SizedBox(height: 24),
          Text(title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.2)),
          const SizedBox(height: 12),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 300),
            child: Text(body,
                textAlign: TextAlign.center,
                style: TextStyle(
                    fontSize: 15,
                    height: 1.45,
                    color: scheme.onSurface.withValues(alpha: 0.60))),
          ),
        ],
      ),
    );
  }

  // Fixed-top content with a bottom-anchored action, that scrolls instead of
  // clipping when it doesn't fit (short screens, landscape, large text).
  Widget _stepScaffold(String key, List<Widget> children) {
    return LayoutBuilder(
      key: ValueKey(key),
      builder: (context, constraints) => SingleChildScrollView(
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight),
          child: IntrinsicHeight(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: children,
              ),
            ),
          ),
        ),
      ),
    );
  }

  // Single-action step layout. Both location grants are required, so there's no
  // per-step skip; the AppBar back arrow abandons setup and the derived step
  // resumes where it left off next time.
  Widget _actionStep({
    required String key,
    required Widget icon,
    required String title,
    required String body,
    required String action,
    required VoidCallback onAction,
    Widget? footer,
  }) {
    return _stepScaffold(key, [
      const SizedBox(height: _contentTop),
      _stepHeader(icon, title, body),
      const Spacer(),
      ElevatedButton(
        style: ElevatedButton.styleFrom(minimumSize: const Size.fromHeight(52)),
        onPressed: _busy ? null : onAction,
        child: Text(action, style: const TextStyle(fontWeight: FontWeight.w600)),
      ),
      if (footer != null) ...[
        const SizedBox(height: 16),
        footer,
      ],
      const SizedBox(height: 8),
    ]);
  }

  Widget _privacyLink() {
    final color = Theme.of(context).colorScheme.primary;
    return Center(
      child: InkWell(
        onTap: () => launchUrl(
            Uri.parse('https://ludvigcarlsen.github.io/retur/'),
            mode: LaunchMode.externalApplication),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text("Privacy policy",
                style: TextStyle(
                    color: color, fontWeight: FontWeight.w600, fontSize: 13)),
            const SizedBox(width: 4),
            Icon(Icons.open_in_new, size: 14, color: color),
          ],
        ),
      ),
    );
  }

  Widget _homeStep() {
    final suggested = _suggestedHome;
    return _stepScaffold('home', [
      const SizedBox(height: _contentTop),
      _stepHeader(_stepSvg('assets/house.svg'), "Set your home",
          "Shown as your destination when you're away from home."),
      const Spacer(),
      if (suggested != null) ...[
        ElevatedButton(
          style:
              ElevatedButton.styleFrom(minimumSize: const Size.fromHeight(52)),
          onPressed: _busy ? null : () => _useSuggested(suggested),
          child: Text("Use ${suggested.stop.name}",
              style: const TextStyle(fontWeight: FontWeight.w600)),
        ),
        const SizedBox(height: 8),
        TextButton(
          style: TextButton.styleFrom(minimumSize: const Size.fromHeight(44)),
          onPressed: _busy ? null : _pickHome,
          child: const Text("Choose another place"),
        ),
      ] else
        ElevatedButton(
          style:
              ElevatedButton.styleFrom(minimumSize: const Size.fromHeight(52)),
          onPressed: _busy ? null : _pickHome,
          child: const Text("Choose your home",
              style: TextStyle(fontWeight: FontWeight.w600)),
        ),
      const SizedBox(height: 8),
    ]);
  }

  Widget _doneStep() {
    return _stepScaffold('done', [
      const SizedBox(height: _contentTop),
      _stepHeader(_stepIcon(Icons.check_circle), "You're all set",
          "Your widget will now show the right journey for wherever you are."),
      const Spacer(),
      ElevatedButton(
        style: ElevatedButton.styleFrom(minimumSize: const Size.fromHeight(52)),
        onPressed: () => Navigator.pop(context, true),
        child: const Text("Done",
            style: TextStyle(fontWeight: FontWeight.w600)),
      ),
      const SizedBox(height: 8),
    ]);
  }
}
