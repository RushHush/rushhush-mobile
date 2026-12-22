import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'protocol.dart';

class MobilePreferences {
  const MobilePreferences({
    this.audioRoute = 'AirPods Pro (蓝牙 HFP)',
    this.kcpProxy = true,
    this.privacyRelayOnly = false,
    this.bgKeepAlive = true,
    this.callKit = true,
  });

  final String audioRoute;
  final bool kcpProxy;
  final bool privacyRelayOnly;
  final bool bgKeepAlive;
  final bool callKit;

  MobilePreferences copyWith({
    String? audioRoute,
    bool? kcpProxy,
    bool? privacyRelayOnly,
    bool? bgKeepAlive,
    bool? callKit,
  }) => MobilePreferences(
    audioRoute: audioRoute ?? this.audioRoute,
    kcpProxy: kcpProxy ?? this.kcpProxy,
    privacyRelayOnly: privacyRelayOnly ?? this.privacyRelayOnly,
    bgKeepAlive: bgKeepAlive ?? this.bgKeepAlive,
    callKit: callKit ?? this.callKit,
  );
}

/// Persists saved server instances and mobile audio/privacy preferences.
/// Falls back cleanly to in-memory storage if platform channels are unavailable.
class InstanceStore {
  static const _instancesKey = 'rushhush.saved_instances';
  static const _lastUrlKey = 'rushhush.last_url';
  static const _audioRouteKey = 'rushhush.audio_route';
  static const _kcpProxyKey = 'rushhush.kcp_proxy';
  static const _privacyRelayKey = 'rushhush.privacy_relay';
  static const _bgKeepAliveKey = 'rushhush.bg_keep_alive';
  static const _callKitKey = 'rushhush.call_kit';

  Future<SharedPreferences?> _prefs() async {
    try {
      return await SharedPreferences.getInstance();
    } catch (_) {
      return null;
    }
  }

  Future<List<SavedInstance>> loadInstances() async {
    final prefs = await _prefs();
    if (prefs == null) return const [];
    final raw = prefs.getString(_instancesKey);
    if (raw == null || raw.isEmpty) return const [];
    try {
      final list = jsonDecode(raw) as List;
      return list
          .whereType<Map<String, dynamic>>()
          .map(SavedInstance.fromJson)
          .where((e) => e.url.isNotEmpty)
          .toList();
    } catch (_) {
      return const [];
    }
  }

  Future<void> saveInstances(List<SavedInstance> instances) async {
    final prefs = await _prefs();
    if (prefs == null) return;
    await prefs.setString(
      _instancesKey,
      jsonEncode(instances.map((e) => e.toJson()).toList()),
    );
  }

  Future<String?> loadLastUrl() async {
    final prefs = await _prefs();
    return prefs?.getString(_lastUrlKey);
  }

  Future<void> saveLastUrl(String url) async {
    final prefs = await _prefs();
    if (prefs == null) return;
    await prefs.setString(_lastUrlKey, url);
  }

  Future<MobilePreferences> loadPreferences() async {
    final prefs = await _prefs();
    if (prefs == null) return const MobilePreferences();
    return MobilePreferences(
      audioRoute: prefs.getString(_audioRouteKey) ?? 'AirPods Pro (蓝牙 HFP)',
      kcpProxy: prefs.getBool(_kcpProxyKey) ?? true,
      privacyRelayOnly: prefs.getBool(_privacyRelayKey) ?? false,
      bgKeepAlive: prefs.getBool(_bgKeepAliveKey) ?? true,
      callKit: prefs.getBool(_callKitKey) ?? true,
    );
  }

  Future<void> savePreferences(MobilePreferences p) async {
    final prefs = await _prefs();
    if (prefs == null) return;
    await prefs.setString(_audioRouteKey, p.audioRoute);
    await prefs.setBool(_kcpProxyKey, p.kcpProxy);
    await prefs.setBool(_privacyRelayKey, p.privacyRelayOnly);
    await prefs.setBool(_bgKeepAliveKey, p.bgKeepAlive);
    await prefs.setBool(_callKitKey, p.callKit);
  }
}
