import 'protocol.dart';

class TransportState {
  const TransportState({
    required this.activeTransport,
    required this.connected,
    required this.muted,
    required this.deafened,
    this.rttMs,
  });

  final ActiveTransport activeTransport;
  final bool connected;
  final bool muted;
  final bool deafened;
  final int? rttMs;
}

/// Pluggable voice transport interface shared across:
/// - SfuTransport (LiveKit Flutter SDK)
/// - EasyTierP2PTransport (native dynamic library FFI + Opus)
abstract interface class TransportAdapter {
  Future<void> join({
    required String channelId,
    required bool privacyRelayOnly,
    RtcCredentials? rtc,
    MeshTicket? meshTicket,
  });

  Future<void> leave();
  Future<void> setMuted(bool muted);
  Future<void> setDeafened(bool deafened);
  void setPeerVolume(String userId, double gain);
  TransportState get state;
}
