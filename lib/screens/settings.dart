import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:retur/constants.dart';
import 'package:retur/screens/favorites.dart';
import 'package:retur/screens/routine.dart';
import 'package:retur/utils/journey_store.dart';
import 'package:retur/utils/routine_permissions.dart';
import 'package:retur/walkthrough/walkthrough.dart';
import 'package:retur/widgets/brand_mark.dart';
import 'package:package_info_plus/package_info_plus.dart';

/// App-level settings, distinct from the per-journey filter/settings that live
/// inside a journey.
class Settings extends StatefulWidget {
  const Settings({super.key});

  @override
  State<Settings> createState() => _SettingsState();
}

class _SettingsState extends State<Settings> {
  bool _routineEnabled = false;
  bool _permissionGap = false;
  String? _version;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final enabled = await JourneyStore.routineEnabled();
    final perm = await RoutinePermissions.read();
    final info = await PackageInfo.fromPlatform();
    if (!mounted) return;
    setState(() {
      _routineEnabled = enabled;
      _permissionGap = enabled && perm.foregroundGranted && !perm.alwaysGranted;
      _version = info.version;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Settings")),
      body: LayoutBuilder(
        builder: (context, constraints) => SingleChildScrollView(
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: IntrinsicHeight(
              child: Column(
                children: [
                  ListTile(
                    leading: SvgPicture.asset('assets/house.svg', height: 24),
                    title: const Text("My places"),
                    subtitle: const Text("Home, work and other favorites"),
                    trailing: const Icon(Icons.chevron_right, size: 20),
                    onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => const FavoritesPage())),
                  ),
                  ListTile(
                    leading: SvgPicture.asset('assets/sparkle.svg', height: 24),
                    title: const Text("Live journey"),
                    subtitle: const Text("Updates your widget on the move"),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (_permissionGap)
                          Icon(Icons.error_outline,
                              size: 18,
                              color: Theme.of(context).colorScheme.error)
                        else if (!_routineEnabled)
                          Text("Off",
                              style: Theme.of(context)
                                  .listTileTheme
                                  .subtitleTextStyle),
                        if (_permissionGap || !_routineEnabled)
                          const SizedBox(width: 6),
                        const Icon(Icons.chevron_right, size: 20),
                      ],
                    ),
                    onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) => const RoutinePage()))
                        .then((_) => _load()),
                  ),
                  ListTile(
                    leading: const Icon(Icons.smartphone),
                    title: const Text("How to add a widget"),
                    subtitle: const Text("A quick walkthrough"),
                    onTap: () => openAddWidget(context),
                  ),
                  const Spacer(),
                  _brandFooter(context),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _brandFooter(BuildContext context) {
    final muted =
        Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.4);
    return Padding(
      padding: const EdgeInsets.only(top: 24, bottom: 28),
      child: Column(
        children: [
          BrandMark(height: 22, color: muted),
          const SizedBox(height: 10),
          Text(kAppName,
              style: TextStyle(
                  fontSize: 15, fontWeight: FontWeight.w600, color: muted)),
          if (_version != null) ...[
            const SizedBox(height: 4),
            Text("Version $_version",
                style: TextStyle(fontSize: 12, color: muted)),
          ],
        ],
      ),
    );
  }
}
