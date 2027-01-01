import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Semantic color palette for the TV remote control application.
/// Designed for low-light living room environments with high contrast and OLED blacks.
abstract class AppColors {
  // Base surfaces
  static const Color background = Color(0xFF0F1115);
  static const Color remoteSurface = Color(0xFF161922);
  static const Color cardSurface = Color(0xFF1E222D);
  static const Color cardSurfaceElevated = Color(0xFF262B38);

  // Button surfaces & borders
  static const Color buttonSurface = Color(0xFF252A36);
  static const Color buttonSurfaceHover = Color(0xFF313746);
  static const Color buttonBorder = Color(0xFF353C4D);
  static const Color buttonBorderSubtle = Color(0xFF292F3D);

  // D-Pad special colors
  static const Color dpadRing = Color(0xFF1C202B);
  static const Color dpadButton = Color(0xFF262C3A);
  static const Color dpadButtonActive = Color(0xFF363E52);
  static const Color dpadCenter = Color(0xFF2E3444);

  // Brand & Accents
  static const Color primary = Color(0xFFE52030); // LG Signature Ruby Red
  static const Color primaryGlow = Color(0x40E52030);
  static const Color accentCyan = Color(0xFF00E5FF);
  static const Color accentCyanGlow = Color(0x3300E5FF);

  // Power button
  static const Color powerRed = Color(0xFFFF3B30);
  static const Color powerBg = Color(0xFF2A1315);
  static const Color powerBorder = Color(0xFF5A1E22);

  // Status indicators
  static const Color statusConnected = Color(0xFF00E676);
  static const Color statusConnectedGlow = Color(0x4D00E676);
  static const Color statusConnecting = Color(0xFF00B0FF);
  static const Color statusPairing = Color(0xFFFFAB00);
  static const Color statusError = Color(0xFFFF5252);
  static const Color statusDisconnected = Color(0xFF78909C);

  // Text & Icons
  static const Color textPrimary = Color(0xFFF7F8FA);
  static const Color textSecondary = Color(0xFF9EA8B6);
  static const Color textMuted = Color(0xFF656F7D);
  static const Color iconPrimary = Color(0xFFECEFF4);
  static const Color iconSecondary = Color(0xFF8C98A8);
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

/// Modern Material 3 Dark Remote Theme.
class AppTheme {
  AppTheme._();

  static ThemeData get darkTheme {
    final base = ThemeData.dark(useMaterial3: true);

    return base.copyWith(
      scaffoldBackgroundColor: AppColors.background,
      colorScheme: const ColorScheme.dark(
        primary: AppColors.primary,
        onPrimary: Colors.white,
        secondary: AppColors.accentCyan,
        onSecondary: Colors.black,
        surface: AppColors.cardSurface,
        onSurface: AppColors.textPrimary,
        error: AppColors.statusError,
        onError: Colors.white,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.background,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        iconTheme: IconThemeData(color: AppColors.iconPrimary),
        titleTextStyle: TextStyle(
          color: AppColors.textPrimary,
          fontSize: 18,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.2,
        ),
      ),
      cardTheme: CardThemeData(
        color: AppColors.cardSurface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: AppColors.buttonBorderSubtle, width: 1),
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.remoteSurface,
        modalBackgroundColor: AppColors.remoteSurface,
        elevation: 16,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.cardSurface,
        elevation: 24,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: const BorderSide(color: AppColors.buttonBorder, width: 1),
        ),
        titleTextStyle: const TextStyle(
          color: AppColors.textPrimary,
          fontSize: 20,
          fontWeight: FontWeight.bold,
        ),
        contentTextStyle: const TextStyle(
          color: AppColors.textSecondary,
          fontSize: 14,
          height: 1.4,
        ),
      ),
      sliderTheme: const SliderThemeData(
        activeTrackColor: AppColors.accentCyan,
        inactiveTrackColor: AppColors.buttonSurface,
        thumbColor: Colors.white,
        overlayColor: AppColors.accentCyanGlow,
        trackHeight: 6,
        thumbShape: RoundSliderThumbShape(
          enabledThumbRadius: 10,
          elevation: 4,
        ),
        overlayShape: RoundSliderOverlayShape(overlayRadius: 20),
      ),
      iconTheme: const IconThemeData(
        color: AppColors.iconPrimary,
        size: 24,
      ),
      dividerTheme: const DividerThemeData(
        color: AppColors.buttonBorderSubtle,
        thickness: 1,
        space: 1,
      ),
    );
  }
}
