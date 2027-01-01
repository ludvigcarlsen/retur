import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:retur/constants.dart';
import 'package:retur/l10n/l10n.dart';
import 'package:retur/screens/favorites.dart';
import 'package:retur/screens/routine.dart';
import 'package:retur/theme.dart';
import 'package:retur/utils/journey_store.dart';
import 'package:retur/utils/routine_permissions.dart';
import 'package:retur/utils/widget_pin.dart';
import 'package:retur/walkthrough/walkthrough.dart';
import 'package:retur/widgets/brand_mark.dart';
import 'package:retur/widgets/svg_icon.dart';

class Settings extends StatefulWidget {
  const Settings({super.key});

  @override
  State<Settings> createState() => _SettingsState();
}

class _SettingsState extends State<Settings> {
  bool _routineEnabled = false;
  bool _permissionGap = false;
  bool _canPinWidget = false;
  String? _version;

  @override
  void initState() {
    super.initState();
    _load();
    JourneyStore.revision.addListener(_load);
  }

  @override
  void dispose() {
    JourneyStore.revision.removeListener(_load);
    super.dispose();
  }

  Future<void> _load() async {
    final enabled = await JourneyStore.routineEnabled();
    final perm = await RoutinePermissions.read();
    final canPin = await WidgetPin.isSupported();
    final info = await PackageInfo.fromPlatform();
    if (!mounted) return;
    setState(() {
      _routineEnabled = enabled;
      _permissionGap = perm.needsBackground(enabled);
      _canPinWidget = canPin;
      _version = info.version;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(context.l10n.settingsTitle)),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: EdgeInsets.zero,
              physics: const ClampingScrollPhysics(),
              children: [
                ListTile(
                  leading: const SvgIcon('assets/sparkle.svg', size: 24),
                  title: Text(context.l10n.liveJourneyTitle),
                  subtitle: Text(context.l10n.liveJourneySubtitle),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (_permissionGap)
                        Icon(Icons.error_outline,
                            size: 18, color: AppColors.of(context).warning)
                      else if (!_routineEnabled)
                        Text(context.l10n.off,
                            style: Theme.of(context)
                                .listTileTheme
                                .subtitleTextStyle),
                      if (_permissionGap || !_routineEnabled)
                        const SizedBox(width: 6),
                      Icon(Icons.chevron_right,
    size: 20, color: Theme.of(context).colorScheme.onSurfaceVariant),
                    ],
                  ),
                  onTap: () => Navigator.push(context,
                          MaterialPageRoute(builder: (_) => const RoutinePage()))
                      .then((_) => _load()),
                ),
                ListTile(
                  leading: const SvgIcon('assets/house.svg', size: 24),
                  title: Text(context.l10n.yourPlacesTitle),
                  subtitle: Text(context.l10n.yourPlacesSubtitle),
                  trailing: Icon(Icons.chevron_right,
    size: 20, color: Theme.of(context).colorScheme.onSurfaceVariant),
                  onTap: () => Navigator.push(context,
                      MaterialPageRoute(builder: (_) => const FavoritesPage())),
                ),
                ListTile(
                  leading: const Icon(Icons.smartphone),
                  title: Text(_canPinWidget
                      ? context.l10n.addWidget
                      : context.l10n.howToAddWidget),
                  subtitle: Text(_canPinWidget
                      ? context.l10n.addWidgetSubtitlePick
                      : context.l10n.addWidgetSubtitleWalkthrough),
                  onTap: () => openAddWidget(context),
                ),
              ],
            ),
          ),
          _brandFooter(context),
        ],
      ),
    );
  }

  Widget _brandFooter(BuildContext context) {
    final muted = Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.4);
    return Padding(
      padding: const EdgeInsets.only(top: 24, bottom: 28),
      child: Column(
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Baseline(
                baseline: 16,
                baselineType: TextBaseline.alphabetic,
                child: BrandMark(height: 16, color: muted),
              ),
              const SizedBox(width: 8),
              Text(kAppName,
                  style: TextStyle(
                      fontSize: 15, fontWeight: FontWeight.w600, color: muted)),
            ],
          ),
          if (_version != null) ...[
            const SizedBox(height: 6),
            Text(context.l10n.version(_version!),
                style: TextStyle(fontSize: 12, color: muted)),
          ],
        ],
      ),
    );
  }
}
