import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Supported iOS Craft appearance modes.
enum AppThemeMode {
  light,
  dark,
  darkOled;

  String get label {
    switch (this) {
      case AppThemeMode.light:
        return 'Light';
      case AppThemeMode.dark:
        return 'Dark';
      case AppThemeMode.darkOled:
        return 'OLED';
    }
  }

  IconData get icon {
    switch (this) {
      case AppThemeMode.light:
        return Icons.light_mode_rounded;
      case AppThemeMode.dark:
        return Icons.dark_mode_rounded;
      case AppThemeMode.darkOled:
        return Icons.contrast_rounded;
    }
  }

  /// Cycles through Dark -> OLED -> Light -> Dark.
  AppThemeMode get next {
    switch (this) {
      case AppThemeMode.dark:
        return AppThemeMode.darkOled;
      case AppThemeMode.darkOled:
        return AppThemeMode.light;
      case AppThemeMode.light:
        return AppThemeMode.dark;
    }
  }
}

/// Consistent 4/8/12/16/20 px spacing tokens and Apple HIG touch-target minimum.
abstract class AppSpacing {
  static const double xs = 4.0;
  static const double sm = 8.0;
  static const double md = 12.0;
  static const double lg = 16.0;
  static const double xl = 20.0;

  /// Apple HIG minimum accessible touch target (44×44 pt).
  static const double minTouchTarget = 44.0;
}

/// Consistent corner-radius tokens across cards, controls, sheets, and pills.
abstract class AppRadii {
  static const double sm = 10.0;
  static const double md = 14.0;
  static const double lg = 20.0;
  static const double xl = 24.0;
  static const double sheet = 28.0;
  static const double pill = 999.0;
}

/// Theme-reactive semantic color tokens for iOS Craft (Apple HIG) across
/// Light, Dark, and Dark OLED appearances.
@immutable
class IosCraftColors extends ThemeExtension<IosCraftColors> {
  const IosCraftColors({
    required this.mode,
    required this.canvas,
    required this.surface,
    required this.surfaceElevated,
    required this.inset,
    required this.control,
    required this.controlPressed,
    required this.dpadOuter,
    required this.dpadKey,
    required this.dpadKeyPressed,
    required this.dpadCenter,
    required this.dpadCenterPressed,
    required this.divider,
    required this.cardBorder,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.iconPrimary,
    required this.iconSecondary,
    required this.accent,
    required this.accentTint,
    required this.onAccent,
    required this.success,
    required this.successTint,
    required this.warning,
    required this.warningTint,
    required this.danger,
    required this.dangerTint,
    required this.colorKeyRed,
    required this.colorKeyGreen,
    required this.colorKeyYellow,
    required this.colorKeyBlue,
  });

  final AppThemeMode mode;
  final Color canvas;
  final Color surface;
  final Color surfaceElevated;
  final Color inset;
  final Color control;
  final Color controlPressed;
  final Color dpadOuter;
  final Color dpadKey;
  final Color dpadKeyPressed;
  final Color dpadCenter;
  final Color dpadCenterPressed;
  final Color divider;
  final Color cardBorder;
  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;
  final Color iconPrimary;
  final Color iconSecondary;
  final Color accent;
  final Color accentTint;
  final Color onAccent;
  final Color success;
  final Color successTint;
  final Color warning;
  final Color warningTint;
  final Color danger;
  final Color dangerTint;
  final Color colorKeyRed;
  final Color colorKeyGreen;
  final Color colorKeyYellow;
  final Color colorKeyBlue;

  bool get isLight => mode == AppThemeMode.light;
  bool get isOled => mode == AppThemeMode.darkOled;

  static const IosCraftColors light = IosCraftColors(
    mode: AppThemeMode.light,
    canvas: Color(0xFFF2F2F7),
    surface: Color(0xFFFFFFFF),
    surfaceElevated: Color(0xFFF5F5F8),
    inset: Color(0xFFE9E9EE),
    control: Color(0xFFE5E5EA),
    controlPressed: Color(0xFFD8D8DF),
    dpadOuter: Color(0xFFFFFFFF),
    dpadKey: Color(0xFFF2F2F7),
    dpadKeyPressed: Color(0xFFE5E5EA),
    dpadCenter: Color(0xFFFFFFFF),
    dpadCenterPressed: Color(0xFFE5E5EA),
    divider: Color(0x1F3C3C43), // rgba(60, 60, 67, 0.12)
    cardBorder: Color(0x143C3C43), // subtle hairline
    textPrimary: Color(0xFF000000),
    textSecondary: Color(0xFF6C6C70),
    textMuted: Color(0xFF8E8E93),
    iconPrimary: Color(0xFF1C1C1E),
    iconSecondary: Color(0xFF6C6C70),
    accent: Color(0xFF007AFF),
    accentTint: Color(0x1F007AFF),
    onAccent: Color(0xFFFFFFFF),
    success: Color(0xFF34C759),
    successTint: Color(0x2434C759),
    warning: Color(0xFFFF9500),
    warningTint: Color(0x24FF9500),
    danger: Color(0xFFFF3B30),
    dangerTint: Color(0x21FF3B30),
    colorKeyRed: Color(0xFFFF3B30),
    colorKeyGreen: Color(0xFF34C759),
    colorKeyYellow: Color(0xFFFFCC00),
    colorKeyBlue: Color(0xFF007AFF),
  );

  static const IosCraftColors dark = IosCraftColors(
    mode: AppThemeMode.dark,
    canvas: Color(0xFF0E0E10),
    surface: Color(0xFF1C1C1E),
    surfaceElevated: Color(0xFF242426),
    inset: Color(0xFF2C2C2E),
    control: Color(0xFF2C2C2E),
    controlPressed: Color(0xFF3A3A3C),
    dpadOuter: Color(0xFF1C1C1E),
    dpadKey: Color(0xFF242426),
    dpadKeyPressed: Color(0xFF3A3A3C),
    dpadCenter: Color(0xFF2C2C2E),
    dpadCenterPressed: Color(0xFF3A3A3C),
    divider: Color(0x6B545458), // rgba(84, 84, 88, 0.42)
    cardBorder: Color(0x14FFFFFF), // subtle 8% hairline
    textPrimary: Color(0xFFFFFFFF),
    textSecondary: Color(0xFFAEAEB2),
    textMuted: Color(0xFF8E8E93),
    iconPrimary: Color(0xFFF2F2F7),
    iconSecondary: Color(0xFFAEAEB2),
    accent: Color(0xFF0A84FF),
    accentTint: Color(0x2E0A84FF),
    onAccent: Color(0xFFFFFFFF),
    success: Color(0xFF30D158),
    successTint: Color(0x2E30D158),
    warning: Color(0xFFFF9F0A),
    warningTint: Color(0x2EFF9F0A),
    danger: Color(0xFFFF453A),
    dangerTint: Color(0x2EFF453A),
    colorKeyRed: Color(0xFFFF453A),
    colorKeyGreen: Color(0xFF30D158),
    colorKeyYellow: Color(0xFFFFD60A),
    colorKeyBlue: Color(0xFF0A84FF),
  );

  static const IosCraftColors darkOled = IosCraftColors(
    mode: AppThemeMode.darkOled,
    canvas: Color(0xFF000000),
    surface: Color(0xFF141416),
    surfaceElevated: Color(0xFF1C1C1E),
    inset: Color(0xFF1C1C1E),
    control: Color(0xFF222226),
    controlPressed: Color(0xFF2E2E33),
    dpadOuter: Color(0xFF141416),
    dpadKey: Color(0xFF1C1C1E),
    dpadKeyPressed: Color(0xFF2E2E33),
    dpadCenter: Color(0xFF222226),
    dpadCenterPressed: Color(0xFF323238),
    divider: Color(0x1AFFFFFF), // rgba(255, 255, 255, 0.10)
    cardBorder: Color(0x17FFFFFF), // rgba(255, 255, 255, 0.09)
    textPrimary: Color(0xFFFFFFFF),
    textSecondary: Color(0xFFAEAEB2),
    textMuted: Color(0xFF8E8E93),
    iconPrimary: Color(0xFFF2F2F7),
    iconSecondary: Color(0xFFAEAEB2),
    accent: Color(0xFF0A84FF),
    accentTint: Color(0x2E0A84FF),
    onAccent: Color(0xFFFFFFFF),
    success: Color(0xFF30D158),
    successTint: Color(0x2E30D158),
    warning: Color(0xFFFF9F0A),
    warningTint: Color(0x2EFF9F0A),
    danger: Color(0xFFFF453A),
    dangerTint: Color(0x2EFF453A),
    colorKeyRed: Color(0xFFFF453A),
    colorKeyGreen: Color(0xFF30D158),
    colorKeyYellow: Color(0xFFFFD60A),
    colorKeyBlue: Color(0xFF0A84FF),
  );

  @override
  IosCraftColors copyWith({
    AppThemeMode? mode,
    Color? canvas,
    Color? surface,
    Color? surfaceElevated,
    Color? inset,
    Color? control,
    Color? controlPressed,
    Color? dpadOuter,
    Color? dpadKey,
    Color? dpadKeyPressed,
    Color? dpadCenter,
    Color? dpadCenterPressed,
    Color? divider,
    Color? cardBorder,
    Color? textPrimary,
    Color? textSecondary,
    Color? textMuted,
    Color? iconPrimary,
    Color? iconSecondary,
    Color? accent,
    Color? accentTint,
    Color? onAccent,
    Color? success,
    Color? successTint,
    Color? warning,
    Color? warningTint,
    Color? danger,
    Color? dangerTint,
    Color? colorKeyRed,
    Color? colorKeyGreen,
    Color? colorKeyYellow,
    Color? colorKeyBlue,
  }) {
    return IosCraftColors(
      mode: mode ?? this.mode,
      canvas: canvas ?? this.canvas,
      surface: surface ?? this.surface,
      surfaceElevated: surfaceElevated ?? this.surfaceElevated,
      inset: inset ?? this.inset,
      control: control ?? this.control,
      controlPressed: controlPressed ?? this.controlPressed,
      dpadOuter: dpadOuter ?? this.dpadOuter,
      dpadKey: dpadKey ?? this.dpadKey,
      dpadKeyPressed: dpadKeyPressed ?? this.dpadKeyPressed,
      dpadCenter: dpadCenter ?? this.dpadCenter,
      dpadCenterPressed: dpadCenterPressed ?? this.dpadCenterPressed,
      divider: divider ?? this.divider,
      cardBorder: cardBorder ?? this.cardBorder,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      textMuted: textMuted ?? this.textMuted,
      iconPrimary: iconPrimary ?? this.iconPrimary,
      iconSecondary: iconSecondary ?? this.iconSecondary,
      accent: accent ?? this.accent,
      accentTint: accentTint ?? this.accentTint,
      onAccent: onAccent ?? this.onAccent,
      success: success ?? this.success,
      successTint: successTint ?? this.successTint,
      warning: warning ?? this.warning,
      warningTint: warningTint ?? this.warningTint,
      danger: danger ?? this.danger,
      dangerTint: dangerTint ?? this.dangerTint,
      colorKeyRed: colorKeyRed ?? this.colorKeyRed,
      colorKeyGreen: colorKeyGreen ?? this.colorKeyGreen,
      colorKeyYellow: colorKeyYellow ?? this.colorKeyYellow,
      colorKeyBlue: colorKeyBlue ?? this.colorKeyBlue,
    );
  }

  @override
  IosCraftColors lerp(ThemeExtension<IosCraftColors>? other, double t) {
    if (other is! IosCraftColors) return this;
    return IosCraftColors(
      mode: t < 0.5 ? mode : other.mode,
      canvas: Color.lerp(canvas, other.canvas, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceElevated: Color.lerp(surfaceElevated, other.surfaceElevated, t)!,
      inset: Color.lerp(inset, other.inset, t)!,
      control: Color.lerp(control, other.control, t)!,
      controlPressed: Color.lerp(controlPressed, other.controlPressed, t)!,
      dpadOuter: Color.lerp(dpadOuter, other.dpadOuter, t)!,
      dpadKey: Color.lerp(dpadKey, other.dpadKey, t)!,
      dpadKeyPressed: Color.lerp(dpadKeyPressed, other.dpadKeyPressed, t)!,
      dpadCenter: Color.lerp(dpadCenter, other.dpadCenter, t)!,
      dpadCenterPressed:
          Color.lerp(dpadCenterPressed, other.dpadCenterPressed, t)!,
      divider: Color.lerp(divider, other.divider, t)!,
      cardBorder: Color.lerp(cardBorder, other.cardBorder, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      textMuted: Color.lerp(textMuted, other.textMuted, t)!,
      iconPrimary: Color.lerp(iconPrimary, other.iconPrimary, t)!,
      iconSecondary: Color.lerp(iconSecondary, other.iconSecondary, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      accentTint: Color.lerp(accentTint, other.accentTint, t)!,
      onAccent: Color.lerp(onAccent, other.onAccent, t)!,
      success: Color.lerp(success, other.success, t)!,
      successTint: Color.lerp(successTint, other.successTint, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      warningTint: Color.lerp(warningTint, other.warningTint, t)!,
      danger: Color.lerp(danger, other.danger, t)!,
      dangerTint: Color.lerp(dangerTint, other.dangerTint, t)!,
      colorKeyRed: Color.lerp(colorKeyRed, other.colorKeyRed, t)!,
      colorKeyGreen: Color.lerp(colorKeyGreen, other.colorKeyGreen, t)!,
      colorKeyYellow: Color.lerp(colorKeyYellow, other.colorKeyYellow, t)!,
      colorKeyBlue: Color.lerp(colorKeyBlue, other.colorKeyBlue, t)!,
    );
  }
}

/// Convenience accessor for [IosCraftColors] from any [BuildContext].
extension IosCraftThemeContext on BuildContext {
  IosCraftColors get craftColors =>
      Theme.of(this).extension<IosCraftColors>() ?? IosCraftColors.dark;
}

/// Legacy static dark-mode color constants preserved for backward compatibility
/// with existing tests and call sites. Prefer [IosCraftThemeContext.craftColors]
/// in widgets so they adapt automatically to Light, Dark, and Dark OLED themes.
abstract class AppColors {
  static const Color background = Color(0xFF0E0E10);
  static const Color remoteSurface = Color(0xFF1C1C1E);
  static const Color cardSurface = Color(0xFF1C1C1E);
  static const Color cardSurfaceElevated = Color(0xFF242426);

  static const Color buttonSurface = Color(0xFF2C2C2E);
  static const Color buttonSurfaceHover = Color(0xFF3A3A3C);
  static const Color buttonBorder = Color(0x6B545458);
  static const Color buttonBorderSubtle = Color(0x14FFFFFF);

  static const Color dpadRing = Color(0xFF1C1C1E);
  static const Color dpadButton = Color(0xFF242426);
  static const Color dpadButtonActive = Color(0xFF3A3A3C);
  static const Color dpadCenter = Color(0xFF2C2C2E);

  static const Color primary = Color(0xFF0A84FF);
  static const Color primaryGlow = Color(0x2E0A84FF);
  static const Color accentCyan = Color(0xFF0A84FF);
  static const Color accentCyanGlow = Color(0x2E0A84FF);

  static const Color powerRed = Color(0xFFFF453A);
  static const Color powerBg = Color(0x2EFF453A);
  static const Color powerBorder = Color(0x66FF453A);

  static const Color statusConnected = Color(0xFF30D158);
  static const Color statusConnectedGlow = Color(0x2E30D158);
  static const Color statusConnecting = Color(0xFF0A84FF);
  static const Color statusPairing = Color(0xFFFF9F0A);
  static const Color statusError = Color(0xFFFF453A);
  static const Color statusDisconnected = Color(0xFF8E8E93);

  static const Color textPrimary = Color(0xFFFFFFFF);
  static const Color textSecondary = Color(0xFFAEAEB2);
  static const Color textMuted = Color(0xFF8E8E93);
  static const Color iconPrimary = Color(0xFFF2F2F7);
  static const Color iconSecondary = Color(0xFFAEAEB2);
}

/// Helper for consistent tactile haptic feedback throughout the remote.
abstract class AppHaptics {
  /// Subtle tick for navigation/slider adjustments.
  static void selection() {
    try {
      HapticFeedback.selectionClick();
    } catch (_) {}
  }

  /// Light tap for standard button presses.
  static void lightImpact() {
    try {
      HapticFeedback.lightImpact();
    } catch (_) {}
  }

  /// Confident feedback for OK / Select / Power / Confirmations.
  static void mediumImpact() {
    try {
      HapticFeedback.mediumImpact();
    } catch (_) {}
  }

  /// Heavy impact for critical actions like Power off or errors.
  static void heavyImpact() {
    try {
      HapticFeedback.heavyImpact();
    } catch (_) {}
  }
}

/// iOS Craft (Apple HIG) Material 3 theme builder for Light, Dark, and Dark OLED.
class AppTheme {
  AppTheme._();

  static ThemeData get lightTheme => _buildTheme(IosCraftColors.light);
  static ThemeData get darkTheme => _buildTheme(IosCraftColors.dark);
  static ThemeData get darkOledTheme => _buildTheme(IosCraftColors.darkOled);

  static ThemeData forMode(AppThemeMode mode) {
    switch (mode) {
      case AppThemeMode.light:
        return lightTheme;
      case AppThemeMode.dark:
        return darkTheme;
      case AppThemeMode.darkOled:
        return darkOledTheme;
    }
  }

  static SystemUiOverlayStyle overlayStyleFor(AppThemeMode mode) {
    final isLight = mode == AppThemeMode.light;
    final colors = forMode(mode).extension<IosCraftColors>()!;
    return SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: isLight ? Brightness.dark : Brightness.light,
      statusBarBrightness: isLight ? Brightness.light : Brightness.dark,
      systemNavigationBarColor: colors.canvas,
      systemNavigationBarIconBrightness:
          isLight ? Brightness.dark : Brightness.light,
    );
  }

  static ThemeData _buildTheme(IosCraftColors c) {
    final isLight = c.isLight;
    final base = isLight
        ? ThemeData.light(useMaterial3: true)
        : ThemeData.dark(useMaterial3: true);

    final colorScheme = isLight
        ? ColorScheme.light(
            primary: c.accent,
            onPrimary: c.onAccent,
            secondary: c.accent,
            onSecondary: c.onAccent,
            surface: c.surface,
            onSurface: c.textPrimary,
            error: c.danger,
            onError: Colors.white,
          )
        : ColorScheme.dark(
            primary: c.accent,
            onPrimary: c.onAccent,
            secondary: c.accent,
            onSecondary: c.onAccent,
            surface: c.surface,
            onSurface: c.textPrimary,
            error: c.danger,
            onError: Colors.white,
          );

    return base.copyWith(
      scaffoldBackgroundColor: c.canvas,
      colorScheme: colorScheme,
      extensions: <ThemeExtension<dynamic>>[c],
      appBarTheme: AppBarTheme(
        backgroundColor: c.canvas,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        iconTheme: IconThemeData(color: c.iconPrimary),
        titleTextStyle: TextStyle(
          color: c.textPrimary,
          fontSize: 17,
          fontWeight: FontWeight.w600,
          letterSpacing: -0.2,
        ),
      ),
      cardTheme: CardThemeData(
        color: c.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.lg),
          side: BorderSide(color: c.cardBorder, width: 1),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: c.surface,
        modalBackgroundColor: c.surface,
        elevation: 0,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppRadii.sheet),
          ),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: c.surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.lg),
          side: BorderSide(color: c.divider, width: 1),
        ),
        titleTextStyle: TextStyle(
          color: c.textPrimary,
          fontSize: 18,
          fontWeight: FontWeight.w600,
          letterSpacing: -0.2,
        ),
        contentTextStyle: TextStyle(
          color: c.textSecondary,
          fontSize: 14,
          height: 1.4,
        ),
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: c.accent,
        inactiveTrackColor: c.control,
        thumbColor: isLight ? Colors.white : c.textPrimary,
        overlayColor: c.accentTint,
        trackHeight: 6,
        thumbShape: const RoundSliderThumbShape(
          enabledThumbRadius: 9,
          elevation: 2,
        ),
        overlayShape: const RoundSliderOverlayShape(overlayRadius: 18),
      ),
      iconTheme: IconThemeData(
        color: c.iconPrimary,
        size: 22,
      ),
      dividerTheme: DividerThemeData(
        color: c.divider,
        thickness: 0.75,
        space: 1,
      ),
    );
  }
}
