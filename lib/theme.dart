import 'package:flutter/material.dart';

const _accent = Color(0xFF519AFF);
const _accentFill = Color(0xFF7BAEF5);
const _surface = Color(0xFF212025);
const _card = Color(0xFF37373F);
const _elevated = Color(0xFF45454F);
const _muted = Color(0xFF464F64);
const _divider = Color(0xFF4D4E5B);
const _skeleton = Color(0xFF404149);
const _danger = Color(0xFFE5484D);
const _liveBannerFill = Color(0xFF252B39);
const _warning = Color(0xFFE6A33E);
const _warningFill = Color(0xFF3F341A);
const _mutedText = Color(0xFF9A9AA2);

const _accentLight = Color(0xFF1C6CE0);
const _accentFillLight = Color(0xFF3B86F2);
const _surfaceLight = Color(0xFFEFF0F4);
const _cardLight = Color(0xFFFFFFFF);
const _elevatedLight = Color(0xFFFFFFFF);
const _mutedLight = Color(0xFFD9E0EC);
const _dividerLight = Color(0xFFD5D8E0);
const _skeletonLight = Color(0xFFE4E5EA);
const _dangerLight = Color(0xFFD5383D);
const _liveBannerFillLight = Color(0xFFE8EEFB);
const _warningLight = Color(0xFFB5730C);
const _warningFillLight = Color(0xFFFAF0DC);
const _mutedTextLight = Color(0xFF8E8E93);

const double kCardMinHeight = 64;

const double kCardPadding = 14;

abstract final class AppRadius {
  static const box = 10.0;
  static const pill = 8.0;
  static const sheet = 24.0;
}

@immutable
class AppColors extends ThemeExtension<AppColors> {
  const AppColors({
    required this.accentFill,
    required this.skeleton,
    required this.liveBannerFill,
    required this.warning,
    required this.warningFill,
  });

  final Color accentFill;
  final Color skeleton;
  final Color liveBannerFill;
  final Color warning;
  final Color warningFill;

  static AppColors of(BuildContext context) =>
      Theme.of(context).extension<AppColors>() ?? _appColorsDark;

  @override
  AppColors copyWith(
      {Color? accentFill,
      Color? skeleton,
      Color? liveBannerFill,
      Color? warning,
      Color? warningFill}) {
    return AppColors(
      accentFill: accentFill ?? this.accentFill,
      skeleton: skeleton ?? this.skeleton,
      liveBannerFill: liveBannerFill ?? this.liveBannerFill,
      warning: warning ?? this.warning,
      warningFill: warningFill ?? this.warningFill,
    );
  }

  @override
  AppColors lerp(AppColors? other, double t) {
    if (other == null) return this;
    return AppColors(
      accentFill: Color.lerp(accentFill, other.accentFill, t)!,
      skeleton: Color.lerp(skeleton, other.skeleton, t)!,
      liveBannerFill: Color.lerp(liveBannerFill, other.liveBannerFill, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      warningFill: Color.lerp(warningFill, other.warningFill, t)!,
    );
  }
}

const _schemeDark = ColorScheme.dark(
  primary: _accent,
  surface: _surface,
  surfaceContainerHighest: _card,
  secondaryContainer: _muted,
  error: _danger,
  outlineVariant: _divider,
  onSurfaceVariant: _mutedText,
);

const _schemeLight = ColorScheme.light(
  primary: _accentLight,
  surface: _surfaceLight,
  surfaceContainerHighest: _cardLight,
  secondaryContainer: _mutedLight,
  error: _dangerLight,
  outlineVariant: _dividerLight,
  onSurfaceVariant: _mutedTextLight,
);

const _appColorsDark = AppColors(
  accentFill: _accentFill,
  skeleton: _skeleton,
  liveBannerFill: _liveBannerFill,
  warning: _warning,
  warningFill: _warningFill,
);

const _appColorsLight = AppColors(
  accentFill: _accentFillLight,
  skeleton: _skeletonLight,
  liveBannerFill: _liveBannerFillLight,
  warning: _warningLight,
  warningFill: _warningFillLight,
);

enum AppTone { info, warning }

class AppToneStyle {
  const AppToneStyle(
      {required this.fill, required this.border, required this.accent});

  final Color fill;
  final Color border;
  final Color accent;
}

AppToneStyle appToneStyle(BuildContext context, AppTone tone) {
  final scheme = Theme.of(context).colorScheme;
  final colors = AppColors.of(context);
  switch (tone) {
    case AppTone.info:
      return AppToneStyle(
          fill: colors.liveBannerFill,
          border: scheme.primary.withValues(alpha: 0.12),
          accent: scheme.primary);
    case AppTone.warning:
      return AppToneStyle(
          fill: colors.warningFill,
          border: colors.warning.withValues(alpha: 0.12),
          accent: colors.warning);
  }
}

ButtonStyle destructiveButtonStyle(BuildContext context) {
  final error = Theme.of(context).colorScheme.error;
  return ElevatedButton.styleFrom(
    foregroundColor: error,
    backgroundColor: error.withValues(alpha: 50 / 255),
  );
}

BoxDecoration widgetPreviewDecoration(
    ColorScheme scheme, double width, double radius) {
  return BoxDecoration(
    color: scheme.surfaceContainerHighest,
    borderRadius: BorderRadius.circular(radius),
    border: Border.all(
        color: scheme.onSurface.withValues(alpha: 0.08),
        width: width * 0.0025),
    boxShadow: [
      BoxShadow(
        color: const Color(0x12000000),
        blurRadius: width * 0.05,
        offset: Offset(0, width * 0.012),
      ),
    ],
  );
}

ThemeData _build(ColorScheme scheme, AppColors colors, Color elevated) =>
    ThemeData(
      useMaterial3: true,
      fontFamily: 'TID',
      colorScheme: scheme,
      scaffoldBackgroundColor: scheme.surface,
      primaryColor: scheme.surface,
      extensions: [colors],
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ButtonStyle(
          elevation: const WidgetStatePropertyAll(0),
          backgroundColor: WidgetStatePropertyAll(
              colors.accentFill.withValues(alpha: 50 / 255)),
          foregroundColor: WidgetStatePropertyAll(scheme.primary),
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadius.box)),
          ),
        ),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: scheme.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
      ),
      cardTheme: CardThemeData(
        margin: EdgeInsets.zero,
        color: scheme.surfaceContainerHighest,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        shadowColor: Colors.transparent,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.box)),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: scheme.surface,
        shape: const RoundedRectangleBorder(
          borderRadius:
              BorderRadius.vertical(top: Radius.circular(AppRadius.sheet)),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: scheme.surfaceContainerHighest,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.box)),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: elevated,
        surfaceTintColor: Colors.transparent,
        elevation: 8,
        shadowColor: Colors.black.withValues(alpha: 0.4),
        position: PopupMenuPosition.under,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.box),
          side: BorderSide(color: scheme.onSurface.withValues(alpha: 0.08)),
        ),
        labelTextStyle: WidgetStatePropertyAll(
            TextStyle(fontSize: 15, color: scheme.onSurface)),
      ),
      listTileTheme: ListTileThemeData(
        iconColor: scheme.onSurface,
        subtitleTextStyle: TextStyle(
          fontSize: 13,
          color: scheme.onSurfaceVariant,
        ),
      ),
    );

final ThemeData appDarkTheme = _build(_schemeDark, _appColorsDark, _elevated);

final ThemeData appLightTheme =
    _build(_schemeLight, _appColorsLight, _elevatedLight);
