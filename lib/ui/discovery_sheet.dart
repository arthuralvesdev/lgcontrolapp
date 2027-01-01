import 'dart:io';
import 'package:flutter/material.dart';
import '../controllers/tv_remote_controller.dart';
import '../models/connection_state.dart';
import '../models/tv_device.dart';
import '../theme/app_motion.dart';
import '../theme/app_theme.dart';

/// iOS Settings Inset Grouped–inspired discovery and connection sheet for
/// scanning the local network or manually entering an IPv4 address.
class DiscoverySheet extends StatefulWidget {
  const DiscoverySheet({
    super.key,
    required this.controller,
  });

  final TvRemoteController controller;

  static Future<void> show(
    BuildContext context, {
    required TvRemoteController controller,
  }) {
    AppHaptics.mediumImpact();
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => DiscoverySheet(controller: controller),
    );
  }

  @override
  State<DiscoverySheet> createState() => _DiscoverySheetState();
}

class _DiscoverySheetState extends State<DiscoverySheet> {
  final TextEditingController _ipController = TextEditingController();
  final TextEditingController _portController =
      TextEditingController(text: '3001');
  final TextEditingController _nameController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  bool _isConnecting = false;
  String? _connectionError;

  @override
  void initState() {
    super.initState();
    if (!widget.controller.isDiscovering && !widget.controller.isConnected) {
      widget.controller.startDiscovery();
    }
  }

  @override
  void dispose() {
    _ipController.dispose();
    _portController.dispose();
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _handleManualConnect() async {
    if (!_formKey.currentState!.validate() || _isConnecting) return;

    AppHaptics.mediumImpact();
    final ip = _ipController.text.trim();
    final port = int.tryParse(_portController.text.trim()) ?? 3001;
    final name = _nameController.text.trim();

    setState(() {
      _isConnecting = true;
      _connectionError = null;
    });

    await widget.controller.connectToIp(
      ip,
      port: port,
      name: name.isNotEmpty ? name : null,
    );

    if (!mounted) return;

    if (widget.controller.isConnected) {
      Navigator.of(context).pop();
    } else {
      setState(() {
        _isConnecting = false;
        _connectionError =
            widget.controller.errorMessage ?? 'Could not connect to $ip:$port';
      });
    }
  }

  Future<void> _handleDeviceConnect(TvDevice device) async {
    if (_isConnecting) return;

    AppHaptics.mediumImpact();
    setState(() {
      _isConnecting = true;
      _connectionError = null;
    });

    await widget.controller.connect(device);

    if (!mounted) return;

    if (widget.controller.isConnected) {
      Navigator.of(context).pop();
    } else {
      setState(() {
        _isConnecting = false;
        _connectionError = widget.controller.errorMessage ??
            'Could not connect to ${device.name}';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.craftColors;
    final mediaQuery = MediaQuery.of(context);
    final reduced = AppMotion.isReduced(context);

    return AnimatedBuilder(
      animation: widget.controller,
      builder: (context, _) {
        final discovered = widget.controller.discoveredDevices;
        final saved = widget.controller.savedDevices;
        final isDiscovering = widget.controller.isDiscovering;
        final activeDevice = widget.controller.activeDevice;
        final connectionState = widget.controller.connectionState;

        return Container(
          constraints: BoxConstraints(
            maxHeight: mediaQuery.size.height * 0.88,
          ),
          padding: EdgeInsets.only(
            bottom: mediaQuery.viewInsets.bottom + AppSpacing.lg,
          ),
          decoration: BoxDecoration(
            color: c.canvas,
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
              // iOS Drag Handle
              const SizedBox(height: 10),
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
              const SizedBox(height: AppSpacing.sm),

              // Sheet Header
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                child: Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: c.accentTint,
                        borderRadius: BorderRadius.circular(AppRadii.sm),
                      ),
                      child: Icon(
                        Icons.wifi_tethering_rounded,
                        color: c.accent,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Text(
                        'Connect to LG TV',
                        style: TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.w600,
                          letterSpacing: -0.3,
                          color: c.textPrimary,
                        ),
                      ),
                    ),
                    IconButton(
                      constraints: const BoxConstraints(
                        minWidth: AppSpacing.minTouchTarget,
                        minHeight: AppSpacing.minTouchTarget,
                      ),
                      tooltip: 'Scan for TVs',
                      icon: isDiscovering && !reduced
                          ? SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: c.accent,
                              ),
                            )
                          : Icon(
                              Icons.refresh_rounded,
                              color: isDiscovering ? c.textMuted : c.accent,
                            ),
                      onPressed: isDiscovering
                          ? null
                          : () {
                              AppHaptics.lightImpact();
                              widget.controller.startDiscovery();
                            },
                    ),
                    IconButton(
                      constraints: const BoxConstraints(
                        minWidth: AppSpacing.minTouchTarget,
                        minHeight: AppSpacing.minTouchTarget,
                      ),
                      tooltip: 'Close',
                      icon: Icon(Icons.close_rounded, color: c.iconSecondary),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ],
                ),
              ),
              Divider(color: c.divider, height: AppSpacing.lg),

              // Scrollable Inset Grouped Content
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.lg,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (_connectionError != null)
                        _buildConnectionErrorBanner(c, _connectionError!),

                      if (activeDevice != null &&
                          connectionState == TvConnectionState.connected)
                        _buildActiveConnectedCard(c, activeDevice),

                      // Section 1: Discovered TVs
                      _buildSectionHeader(
                        c,
                        title: 'DISCOVERED ON NETWORK',
                        trailing: isDiscovering
                            ? 'Scanning...'
                            : '${discovered.length} found',
                      ),
                      const SizedBox(height: AppSpacing.sm),

                      if (isDiscovering && discovered.isEmpty)
                        _buildScanningPlaceholder(c, reduced)
                      else if (discovered.isEmpty)
                        _buildEmptyDiscoveredPlaceholder(c)
                      else
                        ...discovered.map((device) => _buildDeviceCard(
                              c,
                              device: device,
                              isActive: activeDevice?.id == device.id &&
                                  connectionState.isConnected,
                            )),

                      const SizedBox(height: AppSpacing.xl),

                      // Section 2: Saved / Recent TVs
                      if (saved.isNotEmpty) ...[
                        _buildSectionHeader(
                          c,
                          title: 'SAVED / RECENT TVS',
                          trailing: '${saved.length} saved',
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        ...saved.map((device) => _buildSavedDeviceCard(c, device)),
                        const SizedBox(height: AppSpacing.xl),
                      ],

                      // Section 3: Manual IP Entry
                      _buildSectionHeader(c, title: 'MANUAL IP CONNECTION'),
                      const SizedBox(height: AppSpacing.sm),
                      _buildManualIpForm(c),

                      const SizedBox(height: AppSpacing.xl),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildConnectionErrorBanner(IosCraftColors c, String message) {
    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.lg),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.md,
      ),
      decoration: BoxDecoration(
        color: c.dangerTint,
        borderRadius: BorderRadius.circular(AppRadii.md),
        border: Border.all(color: c.danger.withValues(alpha: 0.45)),
      ),
      child: Row(
        children: [
          Icon(Icons.error_outline_rounded, color: c.danger, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                color: c.textPrimary,
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(
    IosCraftColors c, {
    required String title,
    String? trailing,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.6,
                color: c.textSecondary,
              ),
            ),
          ),
          if (trailing != null) ...[
            const SizedBox(width: AppSpacing.sm),
            Text(
              trailing,
              style: TextStyle(
                fontSize: 12,
                color: c.accent,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildActiveConnectedCard(IosCraftColors c, TvDevice device) {
    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.xl),
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(AppRadii.lg),
        border: Border.all(color: c.success.withValues(alpha: 0.45)),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: c.successTint,
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.check_circle_rounded,
              color: c.success,
              size: 22,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  device.name,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: c.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Connected via ${device.host}:${device.port}',
                  style: TextStyle(
                    fontSize: 12,
                    color: c.success,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          FilledButton.tonal(
            style: FilledButton.styleFrom(
              backgroundColor: c.dangerTint,
              foregroundColor: c.danger,
              minimumSize: const Size(0, AppSpacing.minTouchTarget),
              padding: const EdgeInsets.symmetric(horizontal: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadii.md),
              ),
            ),
            onPressed: () {
              AppHaptics.lightImpact();
              widget.controller.disconnect();
            },
            child: const Text(
              'Disconnect',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildScanningPlaceholder(IosCraftColors c, bool reduced) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(AppRadii.lg),
        border: Border.all(color: c.cardBorder),
      ),
      child: Center(
        child: Column(
          children: [
            if (!reduced)
              SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(
                  strokeWidth: 2.2,
                  color: c.accent,
                ),
              )
            else
              Icon(Icons.wifi_find_rounded, size: 28, color: c.accent),
            const SizedBox(height: AppSpacing.md),
            Text(
              'Scanning Wi-Fi for LG TVs...',
              style: TextStyle(
                fontSize: 14,
                color: c.textPrimary,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Make sure TV is turned on and on the same network',
              style: TextStyle(fontSize: 12, color: c.textMuted),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyDiscoveredPlaceholder(IosCraftColors c) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(AppRadii.lg),
        border: Border.all(color: c.cardBorder),
      ),
      child: Center(
        child: Column(
          children: [
            Icon(Icons.tv_off_rounded, size: 28, color: c.textMuted),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'No TVs detected automatically',
              style: TextStyle(
                fontSize: 14,
                color: c.textPrimary,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Try entering the TV IP address manually below',
              style: TextStyle(fontSize: 12, color: c.textMuted),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.md),
            FilledButton.tonalIcon(
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: const Text('Scan Again'),
              style: FilledButton.styleFrom(
                backgroundColor: c.accentTint,
                foregroundColor: c.accent,
                minimumSize: const Size(0, AppSpacing.minTouchTarget),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppRadii.md),
                ),
              ),
              onPressed: () {
                AppHaptics.lightImpact();
                widget.controller.startDiscovery();
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDeviceCard(
    IosCraftColors c, {
    required TvDevice device,
    required bool isActive,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(AppRadii.lg),
        border: Border.all(
          color: isActive ? c.success.withValues(alpha: 0.5) : c.cardBorder,
          width: 1.0,
        ),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: 6,
        ),
        leading: Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: isActive ? c.successTint : c.control,
            borderRadius: BorderRadius.circular(AppRadii.sm),
          ),
          child: Icon(
            Icons.tv_rounded,
            color: isActive ? c.success : c.iconPrimary,
          ),
        ),
        title: Text(
          device.name,
          style: TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 15,
            color: c.textPrimary,
          ),
        ),
        subtitle: Text(
          '${device.host}:${device.port}${device.modelName != null ? " • ${device.modelName}" : ""}',
          style: TextStyle(
            fontSize: 12,
            color: c.textSecondary,
          ),
        ),
        trailing: FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: isActive ? c.control : c.accent,
            foregroundColor: isActive ? c.textPrimary : c.onAccent,
            minimumSize: const Size(0, AppSpacing.minTouchTarget),
            padding: const EdgeInsets.symmetric(horizontal: 14),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadii.md),
            ),
          ),
          onPressed: () => _handleDeviceConnect(device),
          child: Text(
            isActive ? 'Selected' : 'Connect',
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
        ),
      ),
    );
  }

  Widget _buildSavedDeviceCard(IosCraftColors c, TvDevice device) {
    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(AppRadii.lg),
        border: Border.all(color: c.cardBorder),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: 2,
        ),
        leading: Icon(Icons.bookmark_outline_rounded, color: c.accent),
        title: Text(
          device.name,
          style: TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 14,
            color: c.textPrimary,
          ),
        ),
        subtitle: Text(
          device.host,
          style: TextStyle(fontSize: 12, color: c.textMuted),
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              constraints: const BoxConstraints(
                minWidth: AppSpacing.minTouchTarget,
                minHeight: AppSpacing.minTouchTarget,
              ),
              icon: Icon(
                Icons.delete_outline_rounded,
                color: c.danger,
                size: 20,
              ),
              tooltip: 'Forget TV',
              onPressed: () {
                AppHaptics.lightImpact();
                widget.controller.forgetDevice(device.id);
              },
            ),
            IconButton(
              constraints: const BoxConstraints(
                minWidth: AppSpacing.minTouchTarget,
                minHeight: AppSpacing.minTouchTarget,
              ),
              icon: Icon(Icons.arrow_forward_rounded, color: c.accent),
              tooltip: 'Connect',
              onPressed: () => _handleDeviceConnect(device),
            ),
          ],
        ),
      ),
    );
  }

  InputDecoration _fieldDecoration(
    IosCraftColors c, {
    required String label,
    String? hint,
    Widget? prefixIcon,
  }) {
    return InputDecoration(
      labelText: label,
      labelStyle: TextStyle(color: c.textSecondary),
      hintText: hint,
      hintStyle: TextStyle(color: c.textMuted),
      prefixIcon: prefixIcon,
      filled: true,
      fillColor: c.inset,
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
    );
  }

  Widget _buildManualIpForm(IosCraftColors c) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(AppRadii.lg),
        border: Border.all(color: c.cardBorder),
      ),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextFormField(
              controller: _ipController,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
                signed: false,
              ),
              style: TextStyle(color: c.textPrimary),
              cursorColor: c.accent,
              decoration: _fieldDecoration(
                c,
                label: 'TV IP Address',
                hint: 'e.g. 192.168.1.100',
                prefixIcon: Icon(Icons.lan_rounded, color: c.accent),
              ),
              validator: (value) {
                final trimmed = value?.trim() ?? '';
                if (trimmed.isEmpty) {
                  return 'Please enter IP address';
                }
                final parsed = InternetAddress.tryParse(trimmed);
                if (parsed == null || parsed.type != InternetAddressType.IPv4) {
                  return 'Enter valid IPv4 (e.g. 192.168.1.50)';
                }
                return null;
              },
            ),
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                Expanded(
                  flex: 1,
                  child: TextFormField(
                    controller: _portController,
                    keyboardType: TextInputType.number,
                    style: TextStyle(color: c.textPrimary),
                    cursorColor: c.accent,
                    decoration: _fieldDecoration(c, label: 'Port'),
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  flex: 2,
                  child: TextFormField(
                    controller: _nameController,
                    style: TextStyle(color: c.textPrimary),
                    cursorColor: c.accent,
                    decoration: _fieldDecoration(
                      c,
                      label: 'TV Name (Optional)',
                      hint: 'Living Room TV',
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: c.accent,
                foregroundColor: c.onAccent,
                minimumSize: const Size(0, 48),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppRadii.md),
                ),
              ),
              onPressed: _isConnecting ? null : _handleManualConnect,
              icon: _isConnecting
                  ? SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: c.onAccent,
                      ),
                    )
                  : const Icon(Icons.link_rounded, size: 20),
              label: Text(
                _isConnecting ? 'Connecting...' : 'Connect Manually',
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 15,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
