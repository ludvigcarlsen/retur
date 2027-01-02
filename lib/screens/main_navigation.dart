import 'package:flutter/material.dart';
import 'package:retur/l10n/l10n.dart';
import 'package:retur/models/journey.dart';
import 'package:retur/screens/first_run_welcome.dart';
import 'package:retur/screens/journeys.dart';
import 'package:retur/screens/settings.dart';
import 'package:retur/theme.dart';
import 'package:retur/utils/journey_store.dart';

class MainNavigation extends StatefulWidget {
  const MainNavigation({super.key});

  @override
  State<MainNavigation> createState() => _MainNavigationState();
}

class _MainNavigationState extends State<MainNavigation>
    with WidgetsBindingObserver {
  int _index = 0;
  bool _loading = true;
  bool _hasJourneys = false;
  bool _onboarding = false;

  static const _pages = [Journeys(), Settings()];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _load();
    JourneyStore.revision.addListener(_load);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    JourneyStore.revision.removeListener(_load);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) JourneyStore.revision.value++;
  }

  void _selectTab(int i) {
    setState(() => _index = i);
    JourneyStore.revision.value++;
  }

  Future<void> _load() async {
    final has = (await JourneyStore.load()).isNotEmpty;
    if (!mounted) return;
    setState(() {
      _hasJourneys = has;
      _loading = false;
    });
  }

  Future<void> _persistOnboarding(StopPlace from, StopPlace to) async {
    _onboarding = true;
    final created =
        await JourneyStore.createJourney(JourneyDraft(from: from, to: to));
    await JourneyStore.activateIfNone(created);
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 350),
      child: _screen(),
    );
  }

  Widget _screen() {
    if (_loading) {
      return const Scaffold(
          key: ValueKey('loading'),
          body: Center(child: CircularProgressIndicator()));
    }
    if (_onboarding || !_hasJourneys) {
      return FirstRunWelcome(
        key: const ValueKey('onboarding'),
        onPersist: _persistOnboarding,
        onFinish: () => setState(() => _onboarding = false),
      );
    }
    return Scaffold(
      key: const ValueKey('home'),
      body: IndexedStack(index: _index, children: _pages),
      bottomNavigationBar: _NavBar(
        index: _index,
        onSelect: _selectTab,
      ),
    );
  }
}

class _NavBar extends StatelessWidget {
  const _NavBar({required this.index, required this.onSelect});

  final int index;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final pillColor =
        AppColors.of(context).accentFill.withValues(alpha: 50 / 255);
    final selectedColor = theme.colorScheme.primary;
    final idleColor = theme.colorScheme.onSurfaceVariant;

    Widget tab(int i, IconData icon, IconData selectedIcon, String label) {
      final selected = index == i;
      return Expanded(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => onSelect(i),
          child: Center(
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 88,
              padding: const EdgeInsets.symmetric(vertical: 7),
              decoration: BoxDecoration(
                color: selected ? pillColor : Colors.transparent,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(selected ? selectedIcon : icon,
                      size: 22, color: selected ? selectedColor : idleColor),
                  const SizedBox(height: 3),
                  Text(label,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                          fontSize: 12,
                          color: selected ? selectedColor : idleColor)),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return SafeArea(
      top: false,
      child: Container(
        color: theme.scaffoldBackgroundColor,
        height: 66,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Row(
          children: [
            tab(0, Icons.home_outlined, Icons.home, context.l10n.navHome),
            tab(1, Icons.settings_outlined, Icons.settings,
                context.l10n.settingsTitle),
          ],
        ),
      ),
    );
  }
}
