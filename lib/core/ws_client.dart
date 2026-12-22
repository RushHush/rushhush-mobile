import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:web_socket_channel/web_socket_channel.dart';

import 'api_client.dart';
import 'protocol.dart';

enum WsConnectionState { disconnected, connecting, connected, reconnecting }

typedef WsConnector = WebSocketChannel Function(Uri uri);

/// WebSocket signaling client implementing rushhush-docs/specs/ws-events.md:
/// - Sends `auth.hello` as the very first frame
/// - Sends `sys.ping` every 15s
/// - Reconnects with exponential backoff (0.5s -> 1s -> 2s -> 4s -> 8s -> max 15s + jitter)
class RushHushWsClient {
  RushHushWsClient({WsConnector? connector})
    : _connector = connector ?? WebSocketChannel.connect;

  final WsConnector _connector;
  final _eventController = StreamController<WsEnvelope>.broadcast();
  final _stateController = StreamController<WsConnectionState>.broadcast();
  final _rng = Random();

  WebSocketChannel? _channel;
  StreamSubscription<dynamic>? _sub;
  Timer? _pingTimer;
  Timer? _reconnectTimer;

  WsConnectionState _state = WsConnectionState.disconnected;
  bool _manualClose = false;
  int _reconnectAttempt = 0;
  int _seqCounter = 0;

  String? _baseUrl;
  String? _accessToken;
  bool _supportsEasyTierP2p = false;
  bool _privacyRelayOnly = false;

  Stream<WsEnvelope> get events => _eventController.stream;
  Stream<WsConnectionState> get states => _stateController.stream;
  WsConnectionState get state => _state;

  static Uri buildWsUri(String baseUrl) {
    final normalized = RushHushApiClient.normalizeUrl(baseUrl);
    final parsed = Uri.parse(normalized);
    final scheme = parsed.scheme == 'https' ? 'wss' : 'ws';
    final cleanPath = parsed.path.replaceAll(RegExp(r'/+$'), '');
    return Uri(
      scheme: scheme,
      host: parsed.host,
      port: parsed.hasPort ? parsed.port : null,
      path: '$cleanPath/ws',
    );
  }

  Future<void> connect({
    required String baseUrl,
    required String accessToken,
    bool supportsEasyTierP2p = false,
    bool privacyRelayOnly = false,
  }) async {
    _baseUrl = baseUrl;
    _accessToken = accessToken;
    _supportsEasyTierP2p = supportsEasyTierP2p;
    _privacyRelayOnly = privacyRelayOnly;
    _manualClose = false;
    _reconnectAttempt = 0;
    _reconnectTimer?.cancel();
    await _openSocket(isReconnect: false);
  }

  void updateAuthOptions({
    String? accessToken,
    bool? supportsEasyTierP2p,
    bool? privacyRelayOnly,
  }) {
    if (accessToken != null) _accessToken = accessToken;
    if (supportsEasyTierP2p != null) {
      _supportsEasyTierP2p = supportsEasyTierP2p;
    }
    if (privacyRelayOnly != null) _privacyRelayOnly = privacyRelayOnly;
  }

  Future<void> _openSocket({required bool isReconnect}) async {
    await _closeSocketOnly();
    final url = _baseUrl;
    final token = _accessToken;
    if (url == null || token == null || token.isEmpty) {
      _setState(WsConnectionState.disconnected);
      return;
    }

    _setState(
      isReconnect
          ? WsConnectionState.reconnecting
          : WsConnectionState.connecting,
    );

    try {
      final uri = buildWsUri(url);
      final channel = _connector(uri);
      _channel = channel;

      // Send auth.hello as the very first frame within 5s requirement.
      send('auth.hello', {
        'accessToken': token,
        'platform': currentPlatformName(),
        'supportsEasyTierP2p': _supportsEasyTierP2p,
        'privacyRelayOnly': _privacyRelayOnly,
      });

      _sub = channel.stream.listen(
        (raw) {
          if (_state != WsConnectionState.connected) {
            _setState(WsConnectionState.connected);
            _reconnectAttempt = 0;
            _startPingTimer();
          }
          try {
            final map = jsonDecode(raw.toString()) as Map<String, dynamic>;
            final env = WsEnvelope.fromJson(map);
            _eventController.add(env);
          } catch (_) {
            // Ignore malformed frame cleanly.
          }
        },
        onError: (_) => _scheduleReconnect(),
        onDone: () => _scheduleReconnect(),
        cancelOnError: true,
      );

      // Optimistically mark connected after auth.hello queued if stream doesn't error immediately.
      _setState(WsConnectionState.connected);
      _startPingTimer();
    } catch (_) {
      _scheduleReconnect();
    }
  }

  void _startPingTimer() {
    _pingTimer?.cancel();
    _pingTimer = Timer.periodic(const Duration(seconds: 15), (_) {
      send('sys.ping', {'clientTs': DateTime.now().millisecondsSinceEpoch});
    });
  }

  void _scheduleReconnect() {
    _pingTimer?.cancel();
    _pingTimer = null;
    if (_manualClose) {
      _setState(WsConnectionState.disconnected);
      return;
    }
    _setState(WsConnectionState.reconnecting);
    _reconnectTimer?.cancel();
    final baseMs = min(15000, 500 * (1 << min(_reconnectAttempt, 5)));
    final jitterMs = _rng.nextInt(250);
    _reconnectAttempt++;
    _reconnectTimer = Timer(
      Duration(milliseconds: baseMs + jitterMs),
      () => _openSocket(isReconnect: true),
    );
  }

  bool send(String type, Map<String, dynamic> payload) {
    final channel = _channel;
    if (channel == null) return false;
    final now = DateTime.now().millisecondsSinceEpoch;
    final env = WsEnvelope(
      id: 'mob-${now.toRadixString(36)}-${(++_seqCounter).toRadixString(36)}',
      type: type,
      ts: now,
      payload: payload,
    );
    try {
      channel.sink.add(jsonEncode(env.toJson()));
      return true;
    } catch (_) {
      return false;
    }
  }

  bool sendVoiceState({
    required String channelId,
    required bool muted,
    required bool deafened,
    bool? selfSpeaking,
  }) => send('voice.update_state', {
    'channelId': channelId,
    'muted': muted,
    'deafened': deafened,
    if (selfSpeaking != null) 'selfSpeaking': selfSpeaking,
  });

  bool sendRequestTransport({
    required String channelId,
    String? preferredMode,
    bool? privacyRelayOnly,
  }) => send('voice.request_transport', {
    'channelId': channelId,
    if (preferredMode != null) 'preferredMode': preferredMode,
    if (privacyRelayOnly != null) 'privacyRelayOnly': privacyRelayOnly,
  });

  Future<void> disconnect() async {
    _manualClose = true;
    _reconnectTimer?.cancel();
    _reconnectTimer = null;
    _pingTimer?.cancel();
    _pingTimer = null;
    await _closeSocketOnly();
    _setState(WsConnectionState.disconnected);
  }

  Future<void> _closeSocketOnly() async {
    final sub = _sub;
    _sub = null;
    await sub?.cancel();
    final channel = _channel;
    _channel = null;
    try {
      await channel?.sink.close();
    } catch (_) {
      // Ignore close errors.
    }
  }

  void _setState(WsConnectionState next) {
    if (_state == next) return;
    _state = next;
    if (!_stateController.isClosed) {
      _stateController.add(next);
    }
  }

  Future<void> dispose() async {
    await disconnect();
    await _eventController.close();
    await _stateController.close();
  }
}
