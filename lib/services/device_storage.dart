import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/discovered_tv.dart';

/// Storage repository for persisting paired TV configuration, client keys,
/// certificate pins, and favorite apps using [SharedPreferences].
class DeviceStorage {
  static const String _keyLastHost = 'webos_last_host';
  static const String _keyLastMac = 'webos_last_mac';
  static const String _keyLastName = 'webos_last_name';
  static const String _keyLastModel = 'webos_last_model';
  static const String _prefixClientKey = 'webos_key_';
  static const String _prefixCertPin = 'webos_cert_pin_';
  static const String _keyFavorites = 'webos_favorite_apps';
  static const String _keyKnownDevices = 'webos_known_devices';

  final SharedPreferences? _prefs;

  DeviceStorage({SharedPreferences? prefs}) : _prefs = prefs;

  Future<SharedPreferences> _getPrefs() async {
    return _prefs ?? await SharedPreferences.getInstance();
  }

  /// Persists the active TV device metadata.
  Future<void> saveDevice(
    DiscoveredTv tv, {
    String? clientKey,
    String? certFingerprint,
  }) async {
    final prefs = await _getPrefs();
    await prefs.setString(_keyLastHost, tv.host);
    await prefs.setString(_keyLastMac, tv.mac);
    await prefs.setString(_keyLastName, tv.name);
    await prefs.setString(_keyLastModel, tv.model);

    if (clientKey != null && clientKey.isNotEmpty) {
      await saveClientKey(tv.host, clientKey);
    }
    if (certFingerprint != null && certFingerprint.isNotEmpty) {
      await saveCertFingerprint(tv.host, certFingerprint);
    }

    // Also update known devices map
    await _addKnownDevice(tv);
  }

  /// Loads the most recently paired or configured TV device.
  Future<DiscoveredTv?> loadLastDevice() async {
    final prefs = await _getPrefs();
    final host = prefs.getString(_keyLastHost);
    if (host == null || host.isEmpty) {
      return null;
    }

    final mac = prefs.getString(_keyLastMac) ?? '';
    final name = prefs.getString(_keyLastName) ?? 'LG TV';
    final model = prefs.getString(_keyLastModel) ?? 'OLED48C1PSA';

    return DiscoveredTv(
      host: host,
      mac: mac,
      name: name,
      model: model,
    );
  }

  /// Loads the persisted client registration key for the specified TV [host].
  Future<String?> loadClientKey(String host) async {
    final prefs = await _getPrefs();
    return prefs.getString('$_prefixClientKey$host');
  }

  /// Persists the client registration key for [host].
  Future<void> saveClientKey(String host, String clientKey) async {
    final prefs = await _getPrefs();
    await prefs.setString('$_prefixClientKey$host', clientKey);
  }

  /// Deletes the client key for [host] (e.g. after TV rejected pairing).
  Future<void> deleteClientKey(String host) async {
    final prefs = await _getPrefs();
    await prefs.remove('$_prefixClientKey$host');
  }

  /// Loads the stored SHA-256 certificate fingerprint pin for [host].
  Future<String?> loadCertFingerprint(String host) async {
    final prefs = await _getPrefs();
    return prefs.getString('$_prefixCertPin$host');
  }

  /// Persists the SHA-256 certificate fingerprint pin for [host] (TOFU).
  Future<void> saveCertFingerprint(String host, String fingerprint) async {
    final prefs = await _getPrefs();
    await prefs.setString('$_prefixCertPin$host', fingerprint);
  }

  /// Deletes the certificate fingerprint pin for [host].
  Future<void> deleteCertFingerprint(String host) async {
    final prefs = await _getPrefs();
    await prefs.remove('$_prefixCertPin$host');
  }

  /// Loads list of user favorite app IDs.
  Future<List<String>> loadFavorites() async {
    final prefs = await _getPrefs();
    return prefs.getStringList(_keyFavorites) ?? [];
  }

  /// Saves list of user favorite app IDs.
  Future<void> saveFavorites(List<String> favorites) async {
    final prefs = await _getPrefs();
    await prefs.setStringList(_keyFavorites, favorites);
  }

  /// Toggles favorite status of [appId].
  Future<bool> toggleFavorite(String appId) async {
    final favs = await loadFavorites();
    final updated = List<String>.from(favs);
    bool isNowFavorite;
    if (updated.contains(appId)) {
      updated.remove(appId);
      isNowFavorite = false;
    } else {
      updated.add(appId);
      isNowFavorite = true;
    }
    await saveFavorites(updated);
    return isNowFavorite;
  }

  /// Loads all known/saved TV devices.
  Future<List<DiscoveredTv>> loadAllDevices() async {
    final prefs = await _getPrefs();
    final jsonString = prefs.getString(_keyKnownDevices);
    if (jsonString == null || jsonString.isEmpty) {
      final last = await loadLastDevice();
      return last != null ? [last] : [];
    }

    try {
      final list = json.decode(jsonString) as List<dynamic>;
      return list
          .map((item) => DiscoveredTv.fromJson(item as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> _addKnownDevice(DiscoveredTv tv) async {
    final current = await loadAllDevices();
    final updated = current.where((d) => d.host != tv.host).toList()..add(tv);
    final prefs = await _getPrefs();
    await prefs.setString(
      _keyKnownDevices,
      json.encode(updated.map((d) => d.toJson()).toList()),
    );
  }

  /// Clears all saved pairing keys, devices, and preferences.
  Future<void> clearAll() async {
    final prefs = await _getPrefs();
    await prefs.clear();
  }
}
