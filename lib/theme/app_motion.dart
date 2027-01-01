import 'package:flutter/material.dart';

/// Purposeful, fast iOS Craft motion tokens inspired by Emil Kowalski's motion
/// principles. All durations stay strictly under 300ms and respect
/// [MediaQuery.disableAnimationsOf] (iOS Reduce Motion).
abstract class AppMotion {
  /// Quick tactile feedback for button press scale & key highlight.
  static const Duration fast = Duration(milliseconds: 120);

  /// Standard UI transition for status pills, inline banners, and state swaps.
  static const Duration standard = Duration(milliseconds: 180);

  /// Slightly slower crossfade for larger containers or emphasis changes.
  static const Duration emphasis = Duration(milliseconds: 240);

  /// Primary easing curve: snappy departure with calm settle.
  static const Curve curve = Curves.easeOutCubic;

  /// Subtle tactile press scale for standard keys.
  static const double pressedScale = 0.96;

  /// Slightly deeper tactile scale for primary circular controls (OK, Power).
  static const double emphasisPressedScale = 0.94;

  /// Returns true when the platform or test requests reduced motion.
  static bool isReduced(BuildContext context) =>
      MediaQuery.disableAnimationsOf(context);

  /// Returns [Duration.zero] when reduced motion is active, otherwise [normal].
  static Duration duration(BuildContext context, Duration normal) =>
      isReduced(context) ? Duration.zero : normal;
}

/// Applies a subtle tactile scale-down on press without interfering with
/// child gesture arenas ([InkWell], [GestureDetector], etc.).
/// Automatically disables scaling when [MediaQuery.disableAnimationsOf] is true.
class TactilePress extends StatelessWidget {
  const TactilePress({
    super.key,
    required this.isPressed,
    required this.child,
    this.pressedScale = AppMotion.pressedScale,
  });

  final bool isPressed;
  final Widget child;
  final double pressedScale;

  @override
  Widget build(BuildContext context) {
    final reduced = AppMotion.isReduced(context);
    final targetScale = (!reduced && isPressed) ? pressedScale : 1.0;

    return AnimatedScale(
      scale: targetScale,
      duration: AppMotion.duration(context, AppMotion.fast),
      curve: AppMotion.curve,
      child: child,
    );
  }
}
