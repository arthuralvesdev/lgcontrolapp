import 'dart:io';
import 'package:flutter/material.dart';
import '../controllers/tv_remote_controller.dart';
import '../models/connection_state.dart';
import '../models/tv_device.dart';
import '../theme/app_theme.dart';

/// Discovery and connection bottom sheet modal for scanning the local network
/// or manually entering an IP address to pair with an LG webOS TV.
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
    final mediaQuery = MediaQuery.of(context);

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
            bottom: mediaQuery.viewInsets.bottom + 16,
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
              // Drag Handle
              const SizedBox(height: 12),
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
              const SizedBox(height: 12),

              // Sheet Header
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Row(
                  children: [
                    const Icon(Icons.wifi_tethering_rounded,
                        color: AppColors.accentCyan, size: 26),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Text(
                        'Connect to LG TV',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    // Rescan button
                    IconButton(
                      tooltip: 'Scan for TVs',
                      icon: isDiscovering
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: AppColors.accentCyan,
                              ),
                            )
                          : const Icon(Icons.refresh_rounded,
                              color: AppColors.accentCyan),
                      onPressed: isDiscovering
                          ? null
                          : () {
                              AppHaptics.lightImpact();
                              widget.controller.startDiscovery();
                            },
                    ),
                    IconButton(
                      icon: const Icon(Icons.close_rounded,
                          color: AppColors.iconSecondary),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ],
                ),
              ),
              const Divider(color: AppColors.buttonBorderSubtle, height: 24),

              // Scrollable Content
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (_connectionError != null)
                        _buildConnectionErrorBanner(_connectionError!),

                      // Active Connected Device Banner (if connected)
                      if (activeDevice != null &&
                          connectionState == TvConnectionState.connected)
                        _buildActiveConnectedCard(activeDevice),

                      // Section 1: Discovered TVs
                      _buildSectionHeader(
                        title: 'DISCOVERED ON NETWORK',
                        trailing: isDiscovering
                            ? 'Scanning...'
                            : '${discovered.length} found',
                      ),
                      const SizedBox(height: 8),

                      if (isDiscovering && discovered.isEmpty)
                        _buildScanningPlaceholder()
                      else if (discovered.isEmpty)
                        _buildEmptyDiscoveredPlaceholder()
                      else
                        ...discovered.map((device) => _buildDeviceCard(
                              device: device,
                              isActive: activeDevice?.id == device.id &&
                                  connectionState.isConnected,
                            )),

                      const SizedBox(height: 20),

                      // Section 2: Saved / Recent TVs
                      if (saved.isNotEmpty) ...[
                        _buildSectionHeader(
                          title: 'SAVED / RECENT TVS',
                          trailing: '${saved.length} saved',
                        ),
                        const SizedBox(height: 8),
                        ...saved.map((device) => _buildSavedDeviceCard(device)),
                        const SizedBox(height: 20),
                      ],

                      // Section 3: Manual IP Entry
                      _buildSectionHeader(title: 'MANUAL IP CONNECTION'),
                      const SizedBox(height: 10),
                      _buildManualIpForm(),

                      const SizedBox(height: 24),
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

  Widget _buildConnectionErrorBanner(String message) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.statusError.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.statusError.withValues(alpha: 0.7)),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline_rounded,
              color: AppColors.statusError, size: 22),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader({required String title, String? trailing}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.0,
            color: AppColors.textSecondary,
          ),
        ),
        if (trailing != null)
          Text(
            trailing,
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.accentCyan,
              fontWeight: FontWeight.w500,
            ),
          ),
      ],
    );
  }

  Widget _buildActiveConnectedCard(TvDevice device) {
    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.statusConnected.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.statusConnected.withValues(alpha: 0.6)),
      ),
      child: Row(
        children: [
          const Icon(Icons.check_circle_rounded,
              color: AppColors.statusConnected, size: 28),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  device.name,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Connected via ${device.host}:${device.port}',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.statusConnected,
                  ),
                ),
              ],
            ),
          ),
          OutlinedButton(
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.powerRed,
              side: const BorderSide(color: AppColors.powerRed),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            onPressed: () {
              AppHaptics.lightImpact();
              widget.controller.disconnect();
            },
            child: const Text('Disconnect'),
          ),
        ],
      ),
    );
  }

  Widget _buildScanningPlaceholder() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
      decoration: BoxDecoration(
        color: AppColors.cardSurface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.buttonBorderSubtle),
      ),
      child: const Center(
        child: Column(
          children: [
            SizedBox(
              width: 28,
              height: 28,
              child: CircularProgressIndicator(
                strokeWidth: 2.5,
                color: AppColors.accentCyan,
              ),
            ),
            SizedBox(height: 12),
            Text(
              'Scanning Wi-Fi for LG TVs...',
              style: TextStyle(
                fontSize: 14,
                color: AppColors.textSecondary,
                fontWeight: FontWeight.w500,
              ),
            ),
            SizedBox(height: 4),
            Text(
              'Make sure TV is turned on and on the same network',
              style: TextStyle(fontSize: 11, color: AppColors.textMuted),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyDiscoveredPlaceholder() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
      decoration: BoxDecoration(
        color: AppColors.cardSurface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.buttonBorderSubtle),
      ),
      child: Center(
        child: Column(
          children: [
            const Icon(Icons.tv_off_rounded,
                size: 32, color: AppColors.textMuted),
            const SizedBox(height: 8),
            const Text(
              'No TVs detected automatically',
              style: TextStyle(
                fontSize: 14,
                color: AppColors.textSecondary,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Try entering the TV IP address manually below',
              style: TextStyle(fontSize: 12, color: AppColors.textMuted),
            ),
            const SizedBox(height: 12),
            TextButton.icon(
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: const Text('Scan Again'),
              style: TextButton.styleFrom(
                foregroundColor: AppColors.accentCyan,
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

  Widget _buildDeviceCard({
    required TvDevice device,
    required bool isActive,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: isActive ? AppColors.cardSurfaceElevated : AppColors.cardSurface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isActive ? AppColors.statusConnected : AppColors.buttonBorder,
          width: isActive ? 1.5 : 1.0,
        ),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        leading: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: AppColors.buttonSurface,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(
            Icons.tv_rounded,
            color: isActive ? AppColors.statusConnected : AppColors.iconPrimary,
          ),
        ),
        title: Text(
          device.name,
          style: const TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 15,
            color: AppColors.textPrimary,
          ),
        ),
        subtitle: Text(
          '${device.host}:${device.port}${device.modelName != null ? " • ${device.modelName}" : ""}',
          style: const TextStyle(
            fontSize: 12,
            color: AppColors.textSecondary,
          ),
        ),
        trailing: ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor:
                isActive ? AppColors.buttonSurface : AppColors.accentCyan,
            foregroundColor: isActive ? AppColors.textPrimary : Colors.black,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          onPressed: () => _handleDeviceConnect(device),
          child: Text(isActive ? 'Selected' : 'Connect'),
        ),
      ),
    );
  }

  Widget _buildSavedDeviceCard(TvDevice device) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: AppColors.cardSurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.buttonBorderSubtle),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
        leading: const Icon(Icons.bookmark_outline_rounded,
            color: AppColors.accentCyan),
        title: Text(
          device.name,
          style: const TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 14,
            color: AppColors.textPrimary,
          ),
        ),
        subtitle: Text(
          device.host,
          style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              icon: const Icon(Icons.delete_outline_rounded,
                  color: AppColors.textMuted, size: 20),
              tooltip: 'Forget TV',
              onPressed: () {
                AppHaptics.lightImpact();
                widget.controller.forgetDevice(device.id);
              },
            ),
            IconButton(
              icon: const Icon(Icons.arrow_forward_rounded,
                  color: AppColors.accentCyan),
              tooltip: 'Connect',
              onPressed: () => _handleDeviceConnect(device),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildManualIpForm() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.cardSurface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.buttonBorderSubtle),
      ),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // IP Input
            TextFormField(
              controller: _ipController,
              keyboardType: const TextInputType.numberWithOptions(
                  decimal: true, signed: false),
              style: const TextStyle(color: AppColors.textPrimary),
              cursorColor: AppColors.accentCyan,
              decoration: InputDecoration(
                labelText: 'TV IP Address',
                labelStyle: const TextStyle(color: AppColors.textSecondary),
                hintText: 'e.g. 192.168.1.100',
                hintStyle: const TextStyle(color: AppColors.textMuted),
                prefixIcon:
                    const Icon(Icons.lan_rounded, color: AppColors.accentCyan),
                filled: true,
                fillColor: AppColors.buttonSurface,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: AppColors.buttonBorder),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: AppColors.buttonBorder),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide:
                      const BorderSide(color: AppColors.accentCyan, width: 1.5),
                ),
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
            const SizedBox(height: 12),

            Row(
              children: [
                // Port input
                Expanded(
                  flex: 1,
                  child: TextFormField(
                    controller: _portController,
                    keyboardType: TextInputType.number,
                    style: const TextStyle(color: AppColors.textPrimary),
                    cursorColor: AppColors.accentCyan,
                    decoration: InputDecoration(
                      labelText: 'Port',
                      labelStyle:
                          const TextStyle(color: AppColors.textSecondary),
                      filled: true,
                      fillColor: AppColors.buttonSurface,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide:
                            const BorderSide(color: AppColors.buttonBorder),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide:
                            const BorderSide(color: AppColors.buttonBorder),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(
                            color: AppColors.accentCyan, width: 1.5),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),

                // Nickname input (optional)
                Expanded(
                  flex: 2,
                  child: TextFormField(
                    controller: _nameController,
                    style: const TextStyle(color: AppColors.textPrimary),
                    cursorColor: AppColors.accentCyan,
                    decoration: InputDecoration(
                      labelText: 'TV Name (Optional)',
                      labelStyle:
                          const TextStyle(color: AppColors.textSecondary),
                      hintText: 'Living Room TV',
                      hintStyle: const TextStyle(color: AppColors.textMuted),
                      filled: true,
                      fillColor: AppColors.buttonSurface,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide:
                            const BorderSide(color: AppColors.buttonBorder),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide:
                            const BorderSide(color: AppColors.buttonBorder),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(
                            color: AppColors.accentCyan, width: 1.5),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.accentCyan,
                foregroundColor: Colors.black,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              onPressed: _isConnecting ? null : _handleManualConnect,
              icon: _isConnecting
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.black,
                      ),
                    )
                  : const Icon(Icons.link_rounded),
              label: Text(
                _isConnecting ? 'Connecting...' : 'Connect Manually',
                style:
                    const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
