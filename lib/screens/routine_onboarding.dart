import 'package:animations/animations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:retur/constants.dart';
import 'package:retur/l10n/l10n.dart';
import 'package:retur/models/journey.dart' show StopPlace;
import 'package:retur/models/place.dart';
import 'package:retur/screens/search.dart';
import 'package:retur/utils/journey_store.dart';
import 'package:retur/utils/routine_permissions.dart';
import 'package:url_launcher/url_launcher.dart';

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

  _Step get _step {
    if (!_homeSet) return _Step.home;
    if (!_perm.foregroundGranted) {
      return _perm.foregroundBlocked
          ? _Step.foregroundBlocked
          : _Step.foreground;
    }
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

  Future<void> _requestLocation() => _run(() async {
        final state = await RoutinePermissions.requestForeground();
        if (state.foregroundGranted) {
          await RoutinePermissions.requestBackground();
        }
      });

  Future<void> _openSettings() => _run(RoutinePermissions.openSettings);

  Future<void> _useSuggested(Place p) {
    final homeLabel = context.l10n.defaultHomeLabel;
    return _run(() async {
      if (p.label == null) await JourneyStore.renamePlace(p.id, homeLabel);
      await JourneyStore.setHomePlaceId(p.id);
    });
  }

  Future<void> _pickHome() async {
    final homeLabel = context.l10n.defaultHomeLabel;
    final stop = await Navigator.push<StopPlace>(
        context, MaterialPageRoute(builder: (_) => const Search()));
    if (stop == null || !mounted) return;
    await _run(() async {
      await JourneyStore.setHome(stop);
      final home = await JourneyStore.homePlace();
      if (home != null && home.label == null) {
        await JourneyStore.renamePlace(home.id, homeLabel);
      }
    });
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
    final l10n = context.l10n;
    switch (_step) {
      case _Step.foreground:
        return _actionStep(
          key: 'loc',
          icon: _stepSvg('assets/pin.svg'),
          title: l10n.locationAccessTitle,
          body: l10n.locationAccessBody,
          action: l10n.enableLocation,
          onAction: _requestLocation,
          footer: _privacyLink(),
        );
      case _Step.foregroundBlocked:
        return _actionStep(
          key: 'locblocked',
          icon: _stepIcon(Icons.location_off),
          title: l10n.locationOffTitle,
          body: l10n.locationOffBody(kAppName),
          action: l10n.openSettings,
          onAction: _openSettings,
          footer: _privacyLink(),
        );
      case _Step.home:
        return _homeStep();
      case _Step.done:
        return _doneStep();
    }
  }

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
      const Spacer(flex: 2),
      _stepHeader(icon, title, body),
      const Spacer(flex: 3),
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
            Text(context.l10n.privacyPolicy,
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
    final l10n = context.l10n;
    final suggested = _suggestedHome;
    return _stepScaffold('home', [
      const Spacer(flex: 2),
      _stepHeader(_stepSvg('assets/house.svg'), l10n.setHomeTitle,
          l10n.setHomeBody),
      const Spacer(flex: 3),
      if (suggested != null) ...[
        ElevatedButton(
          style:
              ElevatedButton.styleFrom(minimumSize: const Size.fromHeight(52)),
          onPressed: _busy ? null : () => _useSuggested(suggested),
          child: Text(l10n.usePlace(suggested.stop.name),
              style: const TextStyle(fontWeight: FontWeight.w600)),
        ),
        const SizedBox(height: 8),
        TextButton(
          style: TextButton.styleFrom(minimumSize: const Size.fromHeight(44)),
          onPressed: _busy ? null : _pickHome,
          child: Text(l10n.chooseAnotherPlace),
        ),
      ] else
        ElevatedButton(
          style:
              ElevatedButton.styleFrom(minimumSize: const Size.fromHeight(52)),
          onPressed: _busy ? null : _pickHome,
          child: Text(l10n.chooseYourHome,
              style: const TextStyle(fontWeight: FontWeight.w600)),
        ),
      const SizedBox(height: 8),
    ]);
  }

  Widget _doneStep() {
    final l10n = context.l10n;
    return _stepScaffold('done', [
      const Spacer(flex: 2),
      _stepHeader(_stepIcon(Icons.check_circle), l10n.allSetTitle,
          l10n.allSetBody),
      const Spacer(flex: 3),
      ElevatedButton(
        style: ElevatedButton.styleFrom(minimumSize: const Size.fromHeight(52)),
        onPressed: () =>
            Navigator.popUntil(context, (route) => route.isFirst),
        child: Text(l10n.done,
            style: const TextStyle(fontWeight: FontWeight.w600)),
      ),
      const SizedBox(height: 8),
    ]);
  }
}
