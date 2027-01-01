import 'package:flutter/material.dart';
import '../controllers/tv_remote_controller.dart';
import '../theme/app_motion.dart';
import '../theme/app_theme.dart';
import 'remote_button.dart';

/// Button and iOS Craft modal bottom sheet for transmitting text input
/// to an on-screen TV search or input field.
class TextInputButton extends StatelessWidget {
  const TextInputButton({
    super.key,
    required this.controller,
    this.size = 50.0,
  });

  final TvRemoteController controller;
  final double size;

  void _openKeyboard(BuildContext context) {
    AppHaptics.mediumImpact();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => TvKeyboardBottomSheet(controller: controller),
    );
  }

  @override
  Widget build(BuildContext context) {
    return RemoteButton(
      icon: Icons.keyboard_alt_rounded,
      label: 'KEYBOARD',
      tooltip: 'Open Keyboard Input',
      size: size,
      onPressed: () => _openKeyboard(context),
    );
  }
}

/// Bottom sheet interface for typing and sending text to the TV,
/// featuring calm inline confirmation feedback instead of snackbar spam.
class TvKeyboardBottomSheet extends StatefulWidget {
  const TvKeyboardBottomSheet({
    super.key,
    required this.controller,
  });

  final TvRemoteController controller;

  @override
  State<TvKeyboardBottomSheet> createState() => _TvKeyboardBottomSheetState();
}

class _TvKeyboardBottomSheetState extends State<TvKeyboardBottomSheet> {
  final TextEditingController _textController = TextEditingController();
  final FocusNode _focusNode = FocusNode();
  bool _isSending = false;
  String? _lastSentText;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _focusNode.requestFocus();
      }
    });
  }

  @override
  void dispose() {
    _textController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  Future<void> _handleSend() async {
    final text = _textController.text.trim();
    if (text.isEmpty || _isSending) return;

    AppHaptics.mediumImpact();
    setState(() => _isSending = true);

    await widget.controller.sendText(text);

    if (mounted) {
      setState(() {
        _isSending = false;
        _lastSentText = text;
      });
      _textController.clear();
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.craftColors;
    final mediaQuery = MediaQuery.of(context);

    return Container(
      padding: EdgeInsets.only(
        left: AppSpacing.xl,
        right: AppSpacing.xl,
        top: AppSpacing.md,
        bottom: mediaQuery.viewInsets.bottom + AppSpacing.xl,
      ),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(AppRadii.sheet),
        ),
        border: Border(
          top: BorderSide(color: c.divider, width: 0.9),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // iOS sheet drag handle
          Center(
            child: Container(
              width: 36,
              height: 5,
              decoration: BoxDecoration(
                color: c.divider,
                borderRadius: BorderRadius.circular(AppRadii.pill),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),

          // Header
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: c.accentTint,
                  borderRadius: BorderRadius.circular(AppRadii.sm),
                ),
                child: Icon(
                  Icons.keyboard_alt_rounded,
                  color: c.accent,
                  size: 20,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Text(
                  'Send Text to TV',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    letterSpacing: -0.2,
                    color: c.textPrimary,
                  ),
                ),
              ),
              IconButton(
                constraints: const BoxConstraints(
                  minWidth: AppSpacing.minTouchTarget,
                  minHeight: AppSpacing.minTouchTarget,
                ),
                tooltip: 'Close keyboard',
                icon: Icon(Icons.close_rounded, color: c.iconSecondary),
                onPressed: () => Navigator.of(context).pop(),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),

          // Inline confirmation pill (AffectUI: no snackbar spam)
          AnimatedSwitcher(
            duration: AppMotion.duration(context, AppMotion.standard),
            switchInCurve: AppMotion.curve,
            switchOutCurve: AppMotion.curve,
            child: _lastSentText != null
                ? Container(
                    key: ValueKey(_lastSentText),
                    margin: const EdgeInsets.only(bottom: AppSpacing.md),
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                      vertical: AppSpacing.sm,
                    ),
                    decoration: BoxDecoration(
                      color: c.successTint,
                      borderRadius: BorderRadius.circular(AppRadii.md),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.check_circle_rounded,
                          size: 16,
                          color: c.success,
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: Text(
                            'Sent "$_lastSentText" to TV',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: c.isLight ? c.textPrimary : c.success,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  )
                : const SizedBox.shrink(key: ValueKey('no-sent-feedback')),
          ),

          // Text Field
          TextField(
            controller: _textController,
            focusNode: _focusNode,
            autofocus: true,
            style: TextStyle(
              color: c.textPrimary,
              fontSize: 16,
            ),
            cursorColor: c.accent,
            decoration: InputDecoration(
              hintText: 'Type search query or text...',
              hintStyle: TextStyle(color: c.textMuted),
              filled: true,
              fillColor: c.inset,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.lg,
                vertical: 14,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(AppRadii.md),
                borderSide: BorderSide(color: c.cardBorder),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(AppRadii.md),
                borderSide: BorderSide(color: c.cardBorder),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(AppRadii.md),
                borderSide: BorderSide(color: c.accent, width: 1.5),
              ),
              suffixIcon: ValueListenableBuilder<TextEditingValue>(
                valueListenable: _textController,
                builder: (context, value, _) {
                  return value.text.isNotEmpty
                      ? IconButton(
                          tooltip: 'Clear text',
                          icon: Icon(
                            Icons.clear_rounded,
                            color: c.iconSecondary,
                          ),
                          onPressed: () => _textController.clear(),
                        )
                      : const SizedBox.shrink();
                },
              ),
            ),
            onSubmitted: (_) => _handleSend(),
          ),
          const SizedBox(height: AppSpacing.lg),

          // Action buttons: Clear (tonal) + Send to TV (primary)
          Row(
            children: [
              Expanded(
                child: FilledButton.tonal(
                  style: FilledButton.styleFrom(
                    backgroundColor: c.control,
                    foregroundColor: c.textPrimary,
                    minimumSize: const Size(0, 48),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadii.md),
                    ),
                  ),
                  onPressed: () {
                    _textController.clear();
                    setState(() => _lastSentText = null);
                  },
                  child: const Text(
                    'Clear',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                flex: 2,
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: c.accent,
                    foregroundColor: c.onAccent,
                    minimumSize: const Size(0, 48),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadii.md),
                    ),
                  ),
                  onPressed: _isSending ? null : _handleSend,
                  icon: _isSending
                      ? SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: c.onAccent,
                          ),
                        )
                      : const Icon(Icons.send_rounded, size: 18),
                  label: Text(
                    _isSending ? 'Sending...' : 'Send to TV',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
