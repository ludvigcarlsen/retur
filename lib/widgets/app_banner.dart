import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:retur/theme.dart';

class AppBanner extends StatelessWidget {
  const AppBanner({
    super.key,
    required this.tone,
    required this.title,
    required this.subtitle,
    this.icon,
    this.svgIcon,
    this.onTap,
  });

  final AppTone tone;
  final String title;
  final String subtitle;
  final IconData? icon;
  final String? svgIcon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final style = appToneStyle(context, tone);
    return Material(
      color: style.fill,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.box),
        side: BorderSide(color: style.border),
      ),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(kCardPadding),
          child: Row(
            children: [
              svgIcon != null
                  ? SvgPicture.asset(svgIcon!,
                      height: 22,
                      colorFilter:
                          ColorFilter.mode(style.accent, BlendMode.srcIn))
                  : Icon(icon, size: 22, color: style.accent),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(title,
                        style: const TextStyle(
                            fontWeight: FontWeight.w700, fontSize: 15)),
                    const SizedBox(height: 2),
                    Text(subtitle,
                        style: TextStyle(
                            fontSize: 13, color: scheme.onSurfaceVariant)),
                  ],
                ),
              ),
              Transform.translate(
                offset: const Offset(4, 0),
                child: Icon(Icons.chevron_right,
                    size: 18, color: scheme.onSurface.withValues(alpha: 0.35)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
