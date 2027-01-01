import 'package:flutter/material.dart';
import 'package:retur/l10n/l10n.dart';
import 'package:retur/theme.dart';
import 'package:retur/utils/routine_permissions.dart';

class LiveJourneyWarning extends StatefulWidget {
  const LiveJourneyWarning(
      {super.key, required this.perm, required this.onResolved});

  final RoutinePermissionState perm;
  final VoidCallback onResolved;

  @override
  State<LiveJourneyWarning> createState() => _LiveJourneyWarningState();
}

class _LiveJourneyWarningState extends State<LiveJourneyWarning> {
  bool _busy = false;

  bool get _canReask =>
      !widget.perm.foregroundGranted && !widget.perm.foregroundBlocked;

  Future<void> _act() async {
    setState(() => _busy = true);
    try {
      if (_canReask) {
        final state = await RoutinePermissions.requestForeground();
        if (state.foregroundGranted) {
          await RoutinePermissions.requestBackground();
        }
      } else {
        await RoutinePermissions.openSettings();
      }
    } finally {
      if (mounted) setState(() => _busy = false);
      widget.onResolved();
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final l10n = context.l10n;
    final colors = AppColors.of(context);
    return Container(
      padding: const EdgeInsets.all(kCardPadding),
      decoration: BoxDecoration(
        color: colors.warningFill,
        borderRadius: BorderRadius.circular(AppRadius.box),
        border: Border.all(color: colors.warning.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.error_outline, size: 20, color: colors.warning),
              const SizedBox(width: 10),
              Expanded(
                child: Text(l10n.liveJourneyGapTitle,
                    style: const TextStyle(fontWeight: FontWeight.w600)),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(l10n.liveJourneyGapBody,
              style: TextStyle(height: 1.4, color: scheme.onSurfaceVariant)),
          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              onPressed: _busy ? null : _act,
              style: TextButton.styleFrom(
                  padding: EdgeInsets.zero,
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap),
              child:
                  Text(_canReask ? l10n.enableLocation : l10n.openSettings),
            ),
          ),
        ],
      ),
    );
  }
}
