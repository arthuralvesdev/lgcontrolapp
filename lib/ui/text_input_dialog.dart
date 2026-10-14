import 'package:flutter/material.dart';
import '../controllers/tv_remote_controller.dart';
import '../theme/app_theme.dart';
import 'remote_button.dart';

/// Button and interactive dialog/bottom sheet for transmitting text input
/// to an on-screen TV search or input field.
class TextInputButton extends StatelessWidget {
  const TextInputButton({
    super.key,
    required this.controller,
    this.size = 54.0,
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

/// Bottom sheet interface for typing and sending text to the TV.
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

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _focusNode.requestFocus();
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
    if (text.isEmpty) return;

    AppHaptics.mediumImpact();
    setState(() => _isSending = true);

    await widget.controller.sendText(text);

    if (mounted) {
      setState(() => _isSending = false);
      _textController.clear();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Sent "$text" to TV'),
          backgroundColor: AppColors.cardSurfaceElevated,
          duration: const Duration(seconds: 2),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final mediaQuery = MediaQuery.of(context);

    return Container(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 20,
        bottom: mediaQuery.viewInsets.bottom + 20,
      ),
      decoration: const BoxDecoration(
        color: AppColors.remoteSurface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        border: Border(
          top: BorderSide(color: AppColors.buttonBorder, width: 1.5),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Drag handle
          Center(
            child: Container(
              width: 44,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.buttonBorder,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Header
          Row(
            children: [
              const Icon(Icons.keyboard_alt_rounded,
                  color: AppColors.accentCyan, size: 24),
              const SizedBox(width: 12),
              const Expanded(
                child: Text(
                  'Send Text to TV',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              IconButton(
                icon: const Icon(Icons.close_rounded,
                    color: AppColors.iconSecondary),
                onPressed: () => Navigator.of(context).pop(),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Text Field
          TextField(
            controller: _textController,
            focusNode: _focusNode,
            autofocus: true,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 16,
            ),
            cursorColor: AppColors.accentCyan,
            decoration: InputDecoration(
              hintText: 'Type search query or text...',
              hintStyle: const TextStyle(color: AppColors.textMuted),
              filled: true,
              fillColor: AppColors.cardSurface,
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: const BorderSide(color: AppColors.buttonBorder),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: const BorderSide(color: AppColors.buttonBorder),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide:
                    const BorderSide(color: AppColors.accentCyan, width: 2),
              ),
              suffixIcon: ValueListenableBuilder<TextEditingValue>(
                valueListenable: _textController,
                builder: (context, value, _) {
                  return value.text.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear_rounded,
                              color: AppColors.iconSecondary),
                          onPressed: () => _textController.clear(),
                        )
                      : const SizedBox.shrink();
                },
              ),
            ),
            onSubmitted: (_) => _handleSend(),
          ),
          const SizedBox(height: 16),

          // Action buttons: Send + Clear
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.textSecondary,
                    side: const BorderSide(color: AppColors.buttonBorder),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  onPressed: () => _textController.clear(),
                  child: const Text('Clear'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 2,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.accentCyan,
                    foregroundColor: Colors.black,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  onPressed: _isSending ? null : _handleSend,
                  icon: _isSending
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.black,
                          ),
                        )
                      : const Icon(Icons.send_rounded, size: 20),
                  label: Text(
                    _isSending ? 'Sending...' : 'Send to TV',
                    style: const TextStyle(fontWeight: FontWeight.bold),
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
