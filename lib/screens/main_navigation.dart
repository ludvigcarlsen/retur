import 'package:flutter/material.dart';
import 'package:retur/screens/journeys.dart';
import 'package:retur/screens/settings.dart';
import 'package:retur/theme.dart';
import 'package:retur/utils/journey_store.dart';

/// Root scaffold holding the bottom navbar. Pages are kept alive in an
/// IndexedStack so switching tabs preserves their state.
class MainNavigation extends StatefulWidget {
  const MainNavigation({super.key});

  @override
  State<MainNavigation> createState() => _MainNavigationState();
}

class _MainNavigationState extends State<MainNavigation> {
  int _index = 0;
  bool _hasJourneys = true;

  static const _pages = [Journeys(), Settings()];

  @override
  void initState() {
    super.initState();
    _loadHasJourneys();
    JourneyStore.revision.addListener(_loadHasJourneys);
  }

  @override
  void dispose() {
    JourneyStore.revision.removeListener(_loadHasJourneys);
    super.dispose();
  }

  Future<void> _loadHasJourneys() async {
    final has = (await JourneyStore.load()).isNotEmpty;
    if (mounted && has != _hasJourneys) setState(() => _hasJourneys = has);
  }

  @override
  Widget build(BuildContext context) {
    // Before the first journey exists, the Journeys page is a full-screen
    // welcome: no tabs to switch to yet.
    return Scaffold(
      body: IndexedStack(
          index: _hasJourneys ? _index : 0, children: _pages),
      bottomNavigationBar: _hasJourneys
          ? _NavBar(
              index: _index,
              onSelect: (i) => setState(() => _index = i),
            )
          : null,
    );
  }
}

/// Each tab is a pill (icon + label together) styled like the app's buttons:
/// the selected one borrows the ElevatedButton theme's colors.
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
              padding:
                  const EdgeInsets.symmetric(horizontal: 18, vertical: 7),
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
        height: 66, // a bottom bar needs a bounded height; pills center within it
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Row(
          children: [
            tab(0, Icons.commute_outlined, Icons.commute, "Journeys"),
            tab(1, Icons.settings_outlined, Icons.settings, "Settings"),
          ],
        ),
      ),
    );
  }
}
