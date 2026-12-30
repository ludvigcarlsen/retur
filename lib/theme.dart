import 'package:flutter/material.dart';

const _accent = Color(0xFF519AFF);
const _accentFill =
    Color(0xFF7BAEF5);
const _surface = Color(0xFF212025);
const _card = Color(0xFF37373F);
const _elevated = Color(0xFF45454F);
const _muted = Color(0xFF464F64);
const _divider = Color(0xFF4D4E5B);
const _skeleton = Color(0xFF404149);
const _danger = Color(0xFFE5484D);
const _liveBannerFill = Color(0xFF252B39);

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
  });

  final Color accentFill;
  final Color skeleton;
  final Color liveBannerFill;

  static AppColors of(BuildContext context) =>
      Theme.of(context).extension<AppColors>() ?? _appColors;

  @override
  AppColors copyWith(
      {Color? accentFill, Color? skeleton, Color? liveBannerFill}) {
    return AppColors(
      accentFill: accentFill ?? this.accentFill,
      skeleton: skeleton ?? this.skeleton,
      liveBannerFill: liveBannerFill ?? this.liveBannerFill,
    );
  }

  @override
  AppColors lerp(AppColors? other, double t) {
    if (other == null) return this;
    return AppColors(
      accentFill: Color.lerp(accentFill, other.accentFill, t)!,
      skeleton: Color.lerp(skeleton, other.skeleton, t)!,
      liveBannerFill: Color.lerp(liveBannerFill, other.liveBannerFill, t)!,
    );
  }
}

const _scheme = ColorScheme.dark(
  primary: _accent,
  surface: _surface,
  surfaceContainerHighest: _card,
  secondaryContainer: _muted,
  error: _danger,
  outlineVariant: _divider,
);

ButtonStyle get destructiveButtonStyle => ElevatedButton.styleFrom(
      foregroundColor: _scheme.error,
      backgroundColor: _scheme.error.withValues(alpha: 50 / 255),
    );

const _appColors = AppColors(
  accentFill: _accentFill,
  skeleton: _skeleton,
  liveBannerFill: _liveBannerFill,
);

ThemeData get appTheme => ThemeData(
      useMaterial3: true,
      fontFamily: 'TID',
      colorScheme: _scheme,
      scaffoldBackgroundColor: _scheme.surface,
      primaryColor: _scheme.surface,
      extensions: const [_appColors],
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ButtonStyle(
          elevation: const WidgetStatePropertyAll(0),
          backgroundColor:
              WidgetStatePropertyAll(_accentFill.withValues(alpha: 50 / 255)),
          foregroundColor: const WidgetStatePropertyAll(_accent),
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadius.box)),
          ),
        ),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: _surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
      ),
      cardTheme: CardThemeData(
        margin: EdgeInsets.zero,
        color: _card,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.box)),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: _surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.sheet)),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: _card,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.box)),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: _elevated,
        surfaceTintColor: Colors.transparent,
        elevation: 8,
        shadowColor: Colors.black.withValues(alpha: 0.4),
        position: PopupMenuPosition.under,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.box),
          side: BorderSide(color: Colors.white.withValues(alpha: 0.08)),
        ),
        labelTextStyle: WidgetStatePropertyAll(
            TextStyle(fontSize: 15, color: _scheme.onSurface)),
      ),
      listTileTheme: ListTileThemeData(
        subtitleTextStyle: TextStyle(
          fontSize: 13,
          color: _scheme.onSurface.withValues(alpha: 0.5),
        ),
      ),
    );
