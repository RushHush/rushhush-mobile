import 'dart:async';

import 'package:flutter/foundation.dart';

import 'api_client.dart';
import 'easytier_ffi.dart';
import 'instance_store.dart';
import 'protocol.dart';
import 'ws_client.dart';

class AppController extends ChangeNotifier {
  AppController({
    RushHushApiClient? apiClient,
    RushHushWsClient? wsClient,
    InstanceStore? store,
    EasyTierFfiBridge? ffi,
  }) : _api = apiClient ?? RushHushApiClient('http://localhost:8080'),
       _ws = wsClient ?? RushHushWsClient(),
       _store = store ?? InstanceStore(),
       ffi = ffi ?? EasyTierFfiBridge() {
    _wsEventSub = _ws.events.listen(handleWsEvent);
    _wsStateSub = _ws.states.listen((state) {
      _wsState = state;
      _notify();
    });
  }

  final RushHushApiClient _api;
  final RushHushWsClient _ws;
  final InstanceStore _store;
  final EasyTierFfiBridge ffi;

  StreamSubscription<WsEnvelope>? _wsEventSub;
  StreamSubscription<WsConnectionState>? _wsStateSub;
  bool _disposed = false;

  // Connection & auth
  bool _isAuthenticated = false;
  bool _isDemoMode = false;
  bool _isBusy = false;
  bool _isProbing = false;
  WsConnectionState _wsState = WsConnectionState.disconnected;
  String _serverUrl = 'http://localhost:8080';
  ServerInfo? _serverInfo;
  ServerInfo? _probedServerInfo;
  String? _probeError;
  UserProfile? _me;
  String? _errorMessage;
  String? _noticeMessage;
  List<SavedInstance> _savedInstances = const [];

  // Channels & voice
  List<ChannelModel> _channels = const [];
  String? _activeTextChannelId;
  String? _activeVoiceChannelId;
  final Map<String, List<VoiceMemberState>> _voiceMembers = {};
  final Map<String, Set<String>> _speakingUsers = {};
  ActiveTransport _activeTransport = ActiveTransport.sfu;
  int? _rttMs;
  RtcCredentials? _activeRtc;
  MeshTicket? _activeMeshTicket;

  // Independent mute & deafen states (never auto-coupled!)
  bool _muted = false;
  bool _deafened = false;

  // Chat
  final Map<String, List<MessageModel>> _messagesByChannel = {};
  bool _loadingMessages = false;

  // Game LAN & mobile preferences
  bool _lanEnabled = false;
  MobilePreferences _prefs = const MobilePreferences();

  // Getters
  bool get isAuthenticated => _isAuthenticated;
  bool get isDemoMode => _isDemoMode;
  bool get isBusy => _isBusy;
  bool get isProbing => _isProbing;
  WsConnectionState get wsState => _wsState;
  String get serverUrl => _serverUrl;
  ServerInfo? get serverInfo => _serverInfo;
  ServerInfo? get probedServerInfo => _probedServerInfo;
  String? get probeError => _probeError;
  UserProfile? get me => _me;
  String? get errorMessage => _errorMessage;
  String? get noticeMessage => _noticeMessage;
  List<SavedInstance> get savedInstances => List.unmodifiable(_savedInstances);

  List<ChannelModel> get channels => List.unmodifiable(_channels);
  List<ChannelModel> get voiceChannels =>
      _channels.where((c) => c.isVoice).toList(growable: false);
  List<ChannelModel> get textChannels =>
      _channels.where((c) => c.isText).toList(growable: false);

  String? get activeTextChannelId => _activeTextChannelId;
  String? get activeVoiceChannelId => _activeVoiceChannelId;

  ChannelModel? get activeVoiceChannel =>
      _activeVoiceChannelId == null
          ? null
          : _findChannel(_activeVoiceChannelId!);
  ChannelModel? get activeTextChannel =>
      _activeTextChannelId == null
          ? null
          : _findChannel(_activeTextChannelId!);

  List<VoiceMemberState> membersInChannel(String channelId) =>
      List.unmodifiable(_voiceMembers[channelId] ?? const []);

  List<VoiceMemberState> get activeVoiceMembers =>
      _activeVoiceChannelId == null
          ? const []
          : membersInChannel(_activeVoiceChannelId!);

  bool isSpeaking(String channelId, String userId) =>
      _speakingUsers[channelId]?.contains(userId) ?? false;

  ActiveTransport get activeTransport => _activeTransport;
  int? get rttMs => _rttMs;
  RtcCredentials? get activeRtc => _activeRtc;
  MeshTicket? get activeMeshTicket => _activeMeshTicket;

  bool get muted => _muted;
  bool get deafened => _deafened;

  List<MessageModel> messagesInChannel(String channelId) =>
      List.unmodifiable(_messagesByChannel[channelId] ?? const []);

  List<MessageModel> pinnedMessagesInChannel(String channelId) =>
      (_messagesByChannel[channelId] ?? const [])
          .where((m) => m.pinned)
          .toList(growable: false);

  bool get loadingMessages => _loadingMessages;
  bool get lanEnabled => _lanEnabled;
  MobilePreferences get prefs => _prefs;
  String get audioRoute => _prefs.audioRoute;
  bool get kcpProxy => _prefs.kcpProxy;
  bool get privacyRelayOnly => _prefs.privacyRelayOnly;
  bool get bgKeepAlive => _prefs.bgKeepAlive;
  bool get callKit => _prefs.callKit;

  RushHushApiClient get api => _api;
  RushHushWsClient get ws => _ws;

  ChannelModel? _findChannel(String id) {
    for (final c in _channels) {
      if (c.id == id) return c;
    }
    return null;
  }

  Future<void> init() async {
    ffi.tryLoad();
    _prefs = await _store.loadPreferences();
    _savedInstances = await _store.loadInstances();
    final lastUrl = await _store.loadLastUrl();
    if (lastUrl != null && lastUrl.isNotEmpty) {
      _serverUrl = lastUrl;
      _api.baseUrl = lastUrl;
    }
    _notify();
  }

  void clearError() {
    _errorMessage = null;
    _notify();
  }

  void clearNotice() {
    _noticeMessage = null;
    _notify();
  }

  void _setNotice(String msg) {
    _noticeMessage = msg;
    _notify();
  }

  Future<ServerInfo?> probeServer(String rawUrl) async {
    final url = RushHushApiClient.normalizeUrl(rawUrl);
    if (url.isEmpty) {
      _probeError = '请输入服务器地址';
      _probedServerInfo = null;
      _notify();
      return null;
    }
    _isProbing = true;
    _probeError = null;
    _serverUrl = url;
    _api.baseUrl = url;
    _notify();

    try {
      final info = await _api.serverInfo();
      _probedServerInfo = info;
      _serverInfo = info;
      _probeError = null;
      await _store.saveLastUrl(url);
      return info;
    } catch (e) {
      _probedServerInfo = null;
      _probeError = '无法连接实例：$e';
      return null;
    } finally {
      _isProbing = false;
      _notify();
    }
  }

  Future<bool> login({
    required String rawUrl,
    required String username,
    required String password,
  }) async {
    return _performAuth(
      rawUrl: rawUrl,
      action: () => _api.login(username.trim(), password),
    );
  }

  Future<bool> register({
    required String rawUrl,
    required String username,
    required String password,
    required String displayName,
    String? inviteCode,
  }) async {
    return _performAuth(
      rawUrl: rawUrl,
      action:
          () => _api.register(
            username: username.trim(),
            password: password,
            displayName: displayName.trim(),
            inviteCode: inviteCode?.trim(),
          ),
    );
  }

  Future<bool> guest({
    required String rawUrl,
    required String displayName,
    String? inviteCode,
  }) async {
    return _performAuth(
      rawUrl: rawUrl,
      action: () => _api.guest(displayName.trim(), inviteCode: inviteCode?.trim()),
    );
  }

  Future<bool> tryRefreshLogin(SavedInstance instance) async {
    final rt = instance.refreshToken;
    if (rt == null || rt.isEmpty) {
      _serverUrl = instance.url;
      _api.baseUrl = instance.url;
      _notify();
      return false;
    }
    _isBusy = true;
    _errorMessage = null;
    _serverUrl = instance.url;
    _api.baseUrl = instance.url;
    _notify();

    try {
      final info = await _api.serverInfo();
      final pair = await _api.refresh(rt);
      final user = await _api.me();
      final channels = await _api.listChannels();
      _applyAuthenticatedSession(
        url: instance.url,
        info: info,
        user: user,
        channels: channels,
        accessToken: pair.accessToken,
        refreshToken: pair.refreshToken,
      );
      await _upsertSavedInstance(
        url: instance.url,
        name: info.name,
        username: user.username,
        refreshToken: pair.refreshToken,
      );
      return true;
    } catch (e) {
      _errorMessage = '会话已过期，请重新登录 ($e)';
      return false;
    } finally {
      _isBusy = false;
      _notify();
    }
  }

  Future<bool> _performAuth({
    required String rawUrl,
    required Future<AuthResult> Function() action,
  }) async {
    final url = RushHushApiClient.normalizeUrl(rawUrl);
    if (url.isEmpty) {
      _errorMessage = '请填写有效的服务器地址';
      _notify();
      return false;
    }
    _isBusy = true;
    _errorMessage = null;
    _serverUrl = url;
    _api.baseUrl = url;
    _notify();

    try {
      ServerInfo? info = _probedServerInfo;
      if (info == null) {
        try {
          info = await _api.serverInfo();
        } catch (_) {
          // Keep going in case serverInfo is temporarily unreachable.
        }
      }
      final auth = await action();
      final channels = await _api.listChannels();
      _applyAuthenticatedSession(
        url: url,
        info: info ?? _serverInfo,
        user: auth.user,
        channels: channels,
        accessToken: auth.tokens.accessToken,
        refreshToken: auth.tokens.refreshToken,
      );
      await _upsertSavedInstance(
        url: url,
        name: info?.name ?? Uri.tryParse(url)?.host ?? 'RushHush',
        username: auth.user.isGuest ? null : auth.user.username,
        refreshToken: auth.tokens.refreshToken,
      );
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      return false;
    } finally {
      _isBusy = false;
      _notify();
    }
  }

  void _applyAuthenticatedSession({
    required String url,
    required ServerInfo? info,
    required UserProfile user,
    required List<ChannelModel> channels,
    required String accessToken,
    String? refreshToken,
  }) {
    _isDemoMode = false;
    _isAuthenticated = true;
    _serverUrl = url;
    _serverInfo = info;
    _me = user;
    _channels = channels;
    _activeTextChannelId = _pickInitialTextChannel(channels);
    _activeVoiceChannelId = null;
    _voiceMembers.clear();
    _speakingUsers.clear();
    _messagesByChannel.clear();
    _muted = false;
    _deafened = false;

    unawaited(
      _ws.connect(
        baseUrl: url,
        accessToken: accessToken,
        supportsEasyTierP2p: ffi.isLibraryLoaded,
        privacyRelayOnly: _prefs.privacyRelayOnly,
      ),
    );
    if (_activeTextChannelId != null) {
      unawaited(loadMessages(_activeTextChannelId!));
    }
  }

  String? _pickInitialTextChannel(List<ChannelModel> list) {
    for (final c in list) {
      if (c.isText) return c.id;
    }
    for (final c in list) {
      if (c.isVoice) return c.id;
    }
    return null;
  }

  Future<void> _upsertSavedInstance({
    required String url,
    required String name,
    String? username,
    String? refreshToken,
  }) async {
    final next = List<SavedInstance>.from(_savedInstances);
    final idx = next.indexWhere((e) => e.url == url);
    final updated = SavedInstance(
      url: url,
      name: name,
      username: username,
      refreshToken: refreshToken,
      lastConnectedAt: DateTime.now(),
    );
    if (idx >= 0) {
      next[idx] = updated;
    } else {
      next.insert(0, updated);
    }
    _savedInstances = next;
    await _store.saveInstances(next);
    await _store.saveLastUrl(url);
  }

  Future<void> removeSavedInstance(String url) async {
    _savedInstances = _savedInstances.where((e) => e.url != url).toList();
    await _store.saveInstances(_savedInstances);
    _notify();
  }

  Future<void> logout() async {
    if (!_isDemoMode && _api.accessToken != null) {
      try {
        if (_activeVoiceChannelId != null) {
          await _api.leaveChannel(_activeVoiceChannelId!);
        }
      } catch (_) {}
      try {
        await _api.logout();
      } catch (_) {}
    }
    await _ws.disconnect();
    if (_lanEnabled) {
      await ffi.stop();
      _lanEnabled = false;
    }
    _isAuthenticated = false;
    _isDemoMode = false;
    _me = null;
    _channels = const [];
    _activeVoiceChannelId = null;
    _activeTextChannelId = null;
    _voiceMembers.clear();
    _speakingUsers.clear();
    _messagesByChannel.clear();
    _activeRtc = null;
    _activeMeshTicket = null;
    _muted = false;
    _deafened = false;
    _rttMs = null;
    _errorMessage = null;
    _noticeMessage = null;
    _notify();
  }

  /// Enters offline demo mode with realistic channels, members, and messages.
  void enterDemoMode() {
    _isDemoMode = true;
    _isAuthenticated = true;
    _errorMessage = null;
    _wsState = WsConnectionState.disconnected;
    _serverUrl = 'https://voice.rushhush.local';
    _serverInfo = const ServerInfo(
      name: 'Kaito Home Voice',
      version: '0.1.0-demo',
      registrationMode: 'invite',
      allowGuest: true,
      defaultTransportMode: TransportMode.auto,
      p2pEnabled: true,
      sfuEnabled: true,
      gameLanEnabled: true,
    );
    _me = const UserProfile(
      id: 'u-self',
      username: 'kaito',
      displayName: 'Kaito',
      role: 'owner',
      isGuest: false,
    );
    _channels = const [
      ChannelModel(
        id: 'ch-squad',
        name: '开黑小队',
        kind: 'voice',
        userLimit: 6,
        transportMode: TransportMode.auto,
        p2pMaxPeers: 6,
        audioProfile: 'voice',
      ),
      ChannelModel(
        id: 'ch-lobby',
        name: '语音大厅',
        kind: 'voice',
        userLimit: 20,
        transportMode: TransportMode.server,
        p2pMaxPeers: 6,
        audioProfile: 'voice',
      ),
      ChannelModel(
        id: 'ch-duo',
        name: '双排私房',
        kind: 'voice',
        userLimit: 2,
        transportMode: TransportMode.p2p,
        p2pMaxPeers: 2,
        audioProfile: 'voice',
        hasPassword: true,
      ),
      ChannelModel(
        id: 'ch-meeting',
        name: '会议演示',
        kind: 'voice',
        userLimit: 15,
        transportMode: TransportMode.server,
        p2pMaxPeers: 6,
        audioProfile: 'music',
      ),
      ChannelModel(
        id: 'ch-chat-squad',
        name: '开黑文字',
        kind: 'text',
        userLimit: 0,
        transportMode: TransportMode.server,
        p2pMaxPeers: 6,
        audioProfile: 'voice',
      ),
      ChannelModel(
        id: 'ch-chat-notice',
        name: '公告板',
        kind: 'text',
        userLimit: 0,
        transportMode: TransportMode.server,
        p2pMaxPeers: 6,
        audioProfile: 'voice',
      ),
    ];

    _activeVoiceChannelId = 'ch-squad';
    _activeTextChannelId = 'ch-chat-squad';
    _activeTransport = ActiveTransport.p2pDirect;
    _rttMs = 14;
    _muted = false;
    _deafened = false;

    _voiceMembers
      ..clear()
      ..['ch-squad'] = [
        const VoiceMemberState(
          userId: 'u-self',
          displayName: 'Kaito',
          platform: 'android',
          supportsEasyTierP2p: true,
          activeTransport: ActiveTransport.p2pDirect,
          rttMs: 14,
          virtualIpv4: '10.144.20.8',
        ),
        const VoiceMemberState(
          userId: 'u-mika',
          displayName: 'Mika',
          platform: 'desktop',
          supportsEasyTierP2p: true,
          activeTransport: ActiveTransport.p2pDirect,
          rttMs: 16,
          virtualIpv4: '10.144.20.9',
        ),
        const VoiceMemberState(
          userId: 'u-ren',
          displayName: 'Ren',
          platform: 'web',
          muted: true,
          activeTransport: ActiveTransport.sfu,
          rttMs: 28,
        ),
        const VoiceMemberState(
          userId: 'u-sora',
          displayName: 'Sora',
          platform: 'ios',
          activeTransport: ActiveTransport.p2pRelayed,
          rttMs: 36,
        ),
      ]
      ..['ch-lobby'] = [
        const VoiceMemberState(
          userId: 'u-l1',
          displayName: 'Haru',
          platform: 'web',
          activeTransport: ActiveTransport.sfu,
          rttMs: 24,
        ),
        const VoiceMemberState(
          userId: 'u-l2',
          displayName: 'Yuki',
          platform: 'desktop',
          muted: true,
          activeTransport: ActiveTransport.sfu,
          rttMs: 21,
        ),
      ];

    _speakingUsers
      ..clear()
      ..['ch-squad'] = {'u-mika'};

    final now = DateTime.now();
    _messagesByChannel
      ..clear()
      ..['ch-chat-squad'] = [
        MessageModel(
          id: 'm-pin-1',
          channelId: 'ch-chat-squad',
          authorId: 'u-self',
          authorDisplayName: 'Kaito',
          content: '今晚 9 点开黑，联机地址：10.144.20.8:25565（先在「联机」页开启 EasyTier）',
          createdAt: now.subtract(const Duration(minutes: 42)),
          pinned: true,
        ),
        MessageModel(
          id: 'm-2',
          channelId: 'ch-chat-squad',
          authorId: 'u-mika',
          authorDisplayName: 'Mika',
          content: '收到，桌面端已走 P2P 直连 14ms，音质很稳。',
          createdAt: now.subtract(const Duration(minutes: 12)),
        ),
        MessageModel(
          id: 'm-3',
          channelId: 'ch-chat-squad',
          authorId: 'u-ren',
          authorDisplayName: 'Ren',
          content: '我先静音吃个饭，马上开麦。',
          createdAt: now.subtract(const Duration(minutes: 4)),
        ),
      ]
      ..['ch-chat-notice'] = [
        MessageModel(
          id: 'm-notice-1',
          channelId: 'ch-chat-notice',
          authorId: 'u-self',
          authorDisplayName: 'Kaito',
          content: '欢迎来到 RushHush 自托管实例！当前为离线演示模式，可在设置页连接真实服务器。',
          createdAt: now.subtract(const Duration(hours: 2)),
          pinned: true,
        ),
      ];

    _setNotice('当前为离线演示模式，连接自托管实例后可实时通信');
  }

  // ---- Channels & Voice ----

  void selectTextChannel(String channelId) {
    _activeTextChannelId = channelId;
    _notify();
    if (!_isDemoMode && !_messagesByChannel.containsKey(channelId)) {
      unawaited(loadMessages(channelId));
    }
  }

  Future<void> refreshChannels() async {
    if (_isDemoMode) return;
    try {
      _channels = await _api.listChannels();
      _notify();
    } catch (e) {
      _errorMessage = '刷新频道失败：$e';
      _notify();
    }
  }

  Future<bool> joinVoiceChannel(String channelId, {String? password}) async {
    final prev = _activeVoiceChannelId;
    if (prev == channelId) return true;

    if (_isDemoMode) {
      if (prev != null && _me != null) {
        _removeMember(prev, _me!.id);
      }
      _activeVoiceChannelId = channelId;
      final ch = _findChannel(channelId);
      _activeTransport = switch (ch?.transportMode) {
        TransportMode.p2p => ActiveTransport.p2pDirect,
        TransportMode.server => ActiveTransport.sfu,
        _ => _prefs.privacyRelayOnly
            ? ActiveTransport.p2pRelayed
            : ActiveTransport.p2pDirect,
      };
      _rttMs = _activeTransport == ActiveTransport.sfu ? 22 : 14;
      if (_me != null) {
        _upsertMember(
          channelId,
          VoiceMemberState(
            userId: _me!.id,
            displayName: _me!.displayName,
            platform: currentPlatformName(),
            supportsEasyTierP2p: ffi.isLibraryLoaded,
            privacyRelayOnly: _prefs.privacyRelayOnly,
            muted: _muted,
            deafened: _deafened,
            activeTransport: _activeTransport,
            rttMs: _rttMs,
          ),
        );
      }
      _notify();
      return true;
    }

    try {
      final resp = await _api.joinChannel(
        channelId,
        password: password,
        privacyRelayOnly: _prefs.privacyRelayOnly,
        supportsEasyTierP2p: ffi.isLibraryLoaded,
      );
      if (prev != null && _me != null) {
        _removeMember(prev, _me!.id);
      }
      _activeVoiceChannelId = channelId;
      _activeTransport = resp.initialTransport;
      _activeRtc = resp.rtc;
      _activeMeshTicket = resp.meshTicket;
      if (_me != null) {
        _upsertMember(
          channelId,
          VoiceMemberState(
            userId: _me!.id,
            displayName: _me!.displayName,
            platform: currentPlatformName(),
            supportsEasyTierP2p: ffi.isLibraryLoaded,
            privacyRelayOnly: _prefs.privacyRelayOnly,
            muted: _muted,
            deafened: _deafened,
            activeTransport: resp.initialTransport,
            virtualIpv4: resp.meshTicket?.virtualIpv4,
            audioPort: resp.meshTicket?.audioPort,
          ),
        );
      }
      // Report current independent mute/deafen state immediately.
      _ws.sendVoiceState(
        channelId: channelId,
        muted: _muted,
        deafened: _deafened,
      );
      if (resp.meshTicket != null &&
          resp.initialTransport != ActiveTransport.sfu) {
        unawaited(ffi.start(resp.meshTicket!, enableTun: false));
      }
      _notify();
      return true;
    } catch (e) {
      _errorMessage = '加入语音频道失败：$e';
      _notify();
      return false;
    }
  }

  Future<void> leaveVoiceChannel() async {
    final chId = _activeVoiceChannelId;
    if (chId == null) return;
    if (!_isDemoMode) {
      try {
        await _api.leaveChannel(chId);
      } catch (_) {}
      _ws.send('sfu.leave', {'channelId': chId});
    }
    if (_me != null) {
      _removeMember(chId, _me!.id);
    }
    _speakingUsers.remove(chId);
    _activeVoiceChannelId = null;
    _activeRtc = null;
    _activeMeshTicket = null;
    _rttMs = null;
    _notify();
  }

  /// INDEPENDENT mute toggle: ONLY flips `muted`, NEVER alters `deafened`.
  void toggleMute() {
    _muted = !_muted;
    _syncSelfVoiceState();
    _notify();
  }

  /// INDEPENDENT deafen toggle: ONLY flips `deafened`, NEVER alters `muted`.
  void toggleDeafen() {
    _deafened = !_deafened;
    _syncSelfVoiceState();
    _notify();
  }

  void _syncSelfVoiceState() {
    final chId = _activeVoiceChannelId;
    if (chId == null) return;
    if (_me != null) {
      final list = _voiceMembers[chId];
      if (list != null) {
        final mutable = List<VoiceMemberState>.from(list);
        final idx = mutable.indexWhere((m) => m.userId == _me!.id);
        if (idx >= 0) {
          mutable[idx] = mutable[idx].copyWith(
            muted: _muted,
            deafened: _deafened,
            privacyRelayOnly: _prefs.privacyRelayOnly,
          );
          _voiceMembers[chId] = mutable;
        }
      }
    }
    if (!_isDemoMode) {
      _ws.sendVoiceState(
        channelId: chId,
        muted: _muted,
        deafened: _deafened,
      );
    }
  }

  // ---- Messages ----

  Future<void> loadMessages(String channelId) async {
    if (_isDemoMode) return;
    _loadingMessages = true;
    _notify();
    try {
      final msgs = await _api.listMessages(channelId);
      _messagesByChannel[channelId] = msgs;
    } catch (e) {
      _errorMessage = '加载消息失败：$e';
    } finally {
      _loadingMessages = false;
      _notify();
    }
  }

  Future<bool> sendMessage(String channelId, String content) async {
    final trimmed = content.trim();
    if (trimmed.isEmpty) return false;

    if (_isDemoMode) {
      final msg = MessageModel(
        id: 'm-local-${DateTime.now().millisecondsSinceEpoch}',
        channelId: channelId,
        authorId: _me?.id ?? 'u-self',
        authorDisplayName: _me?.displayName ?? 'Kaito',
        content: trimmed,
        createdAt: DateTime.now(),
      );
      _appendMessage(msg);
      _notify();
      return true;
    }

    try {
      final msg = await _api.sendMessage(channelId, content: trimmed);
      _appendMessage(msg);
      _notify();
      return true;
    } catch (e) {
      _errorMessage = '发送消息失败：$e';
      _notify();
      return false;
    }
  }

  Future<void> togglePinMessage(MessageModel msg) async {
    final nextPinned = !msg.pinned;
    if (_isDemoMode) {
      _updateMessage(msg.copyWith(pinned: nextPinned));
      _notify();
      return;
    }
    try {
      final updated = await _api.pinMessage(
        msg.channelId,
        msg.id,
        pinned: nextPinned,
      );
      _updateMessage(updated);
      _notify();
    } catch (e) {
      _errorMessage = '置顶操作失败：$e';
      _notify();
    }
  }

  // ---- Game LAN & Preferences ----

  Future<void> toggleGameLan(bool enable) async {
    _lanEnabled = enable;
    if (!enable) {
      await ffi.stop();
      _activeMeshTicket = null;
      _notify();
      return;
    }

    final targetChannelId =
        _activeVoiceChannelId ??
        (voiceChannels.isNotEmpty ? voiceChannels.first.id : 'ch-squad');

    if (!_isDemoMode) {
      try {
        final ticket = await _api.joinGameLan(
          targetChannelId,
          relayOnly: _prefs.privacyRelayOnly,
        );
        _activeMeshTicket = ticket;
        await ffi.start(ticket, enableTun: true);
        _notify();
        return;
      } catch (e) {
        _errorMessage = '获取联机票据失败：$e';
        _lanEnabled = false;
        _notify();
        return;
      }
    }

    final demoTicket = MeshTicket(
      version: 1,
      networkName: 'rhg-s9k2m7-$targetChannelId',
      networkSecret: 'demo-local-secret',
      keyRevision: 1,
      bootstrapPeers: const ['udp://voice.rushhush.local:11010'],
      virtualIpv4: '10.144.20.8/24',
      audioPort: 0,
      relayOnly: _prefs.privacyRelayOnly,
      privateMode: true,
      kcpProxy: _prefs.kcpProxy,
      latencyFirst: true,
      mtu: 1380,
      subnetProxies: const [],
      expiresAt: DateTime.now().add(const Duration(hours: 1)),
    );
    _activeMeshTicket = demoTicket;
    await ffi.start(demoTicket, enableTun: true);
    _notify();
  }

  Future<void> setPrivacyRelayOnly(bool value) async {
    _prefs = _prefs.copyWith(privacyRelayOnly: value);
    _ws.updateAuthOptions(privacyRelayOnly: value);
    await _store.savePreferences(_prefs);
    final chId = _activeVoiceChannelId;
    if (chId != null) {
      if (_isDemoMode) {
        _activeTransport =
            value ? ActiveTransport.p2pRelayed : ActiveTransport.p2pDirect;
        _rttMs = value ? 36 : 14;
      } else {
        _ws.sendRequestTransport(
          channelId: chId,
          privacyRelayOnly: value,
        );
      }
    }
    _notify();
  }

  Future<void> setKcpProxy(bool value) async {
    _prefs = _prefs.copyWith(kcpProxy: value);
    await _store.savePreferences(_prefs);
    _notify();
  }

  Future<void> setBgKeepAlive(bool value) async {
    _prefs = _prefs.copyWith(bgKeepAlive: value);
    await _store.savePreferences(_prefs);
    _notify();
  }

  Future<void> setCallKit(bool value) async {
    _prefs = _prefs.copyWith(callKit: value);
    await _store.savePreferences(_prefs);
    _notify();
  }

  Future<void> setAudioRoute(String route) async {
    _prefs = _prefs.copyWith(audioRoute: route);
    await _store.savePreferences(_prefs);
    _notify();
  }

  // ---- WebSocket Event Handler (public for unit tests) ----

  @visibleForTesting
  void handleWsEvent(WsEnvelope env) {
    final p = env.payload;
    switch (env.type) {
      case 'sys.pong':
        final clientTs = (p['clientTs'] as num?)?.toInt();
        if (clientTs != null) {
          final delta = DateTime.now().millisecondsSinceEpoch - clientTs;
          if (delta >= 0 && delta < 30000) {
            _rttMs = delta;
          }
        }
        break;

      case 'sys.error':
        _errorMessage = p['message']?.toString() ?? '服务端错误';
        break;

      case 'session.snapshot':
        if (p['serverInfo'] is Map<String, dynamic>) {
          _serverInfo = ServerInfo.fromJson(
            p['serverInfo'] as Map<String, dynamic>,
          );
        }
        if (p['me'] is Map<String, dynamic>) {
          _me = UserProfile.fromJson(p['me'] as Map<String, dynamic>);
        }
        if (p['channels'] is List) {
          _channels =
              (p['channels'] as List)
                  .whereType<Map<String, dynamic>>()
                  .map(ChannelModel.fromJson)
                  .toList();
          _activeTextChannelId ??= _pickInitialTextChannel(_channels);
        }
        if (p['voiceStates'] is Map<String, dynamic>) {
          _voiceMembers.clear();
          final vs = p['voiceStates'] as Map<String, dynamic>;
          vs.forEach((chId, rawList) {
            if (rawList is List) {
              _voiceMembers[chId] =
                  rawList
                      .whereType<Map<String, dynamic>>()
                      .map(VoiceMemberState.fromJson)
                      .toList();
            }
          });
        }
        break;

      case 'channel.created':
        if (p['channel'] is Map<String, dynamic>) {
          final ch = ChannelModel.fromJson(
            p['channel'] as Map<String, dynamic>,
          );
          final next = List<ChannelModel>.from(_channels);
          final idx = next.indexWhere((c) => c.id == ch.id);
          if (idx >= 0) {
            next[idx] = ch;
          } else {
            next.add(ch);
          }
          _channels = next;
        }
        break;

      case 'channel.updated':
        if (p['channel'] is Map<String, dynamic>) {
          final ch = ChannelModel.fromJson(
            p['channel'] as Map<String, dynamic>,
          );
          _channels =
              _channels.map((c) => c.id == ch.id ? ch : c).toList();
        }
        break;

      case 'channel.deleted':
        final chId = p['channelId'] as String?;
        if (chId != null) {
          _channels = _channels.where((c) => c.id != chId).toList();
          _voiceMembers.remove(chId);
          _speakingUsers.remove(chId);
          if (_activeVoiceChannelId == chId) _activeVoiceChannelId = null;
          if (_activeTextChannelId == chId) {
            _activeTextChannelId = _pickInitialTextChannel(_channels);
          }
        }
        break;

      case 'voice.member_joined':
        final chId = p['channelId'] as String?;
        if (chId != null && p['member'] is Map<String, dynamic>) {
          _upsertMember(
            chId,
            VoiceMemberState.fromJson(p['member'] as Map<String, dynamic>),
          );
        }
        break;

      case 'voice.member_left':
        final chId = p['channelId'] as String?;
        final userId = p['userId'] as String?;
        if (chId != null && userId != null) {
          _removeMember(chId, userId);
          _speakingUsers[chId]?.remove(userId);
        }
        break;

      case 'voice.state_updated':
        final chId = p['channelId'] as String?;
        final userId = p['userId'] as String?;
        if (chId != null && userId != null) {
          final list = _voiceMembers.putIfAbsent(chId, () => []);
          final idx = list.indexWhere((m) => m.userId == userId);
          final transport =
              p['activeTransport'] != null
                  ? parseActiveTransport(p['activeTransport'] as String?)
                  : null;
          final rtt = (p['rttMs'] as num?)?.toInt();
          if (idx >= 0) {
            list[idx] = list[idx].copyWith(
              muted: p['muted'] as bool?,
              deafened: p['deafened'] as bool?,
              serverMuted: p['serverMuted'] as bool?,
              activeTransport: transport,
              rttMs: rtt,
              virtualIpv4: p['virtualIpv4'] as String?,
              audioPort: (p['audioPort'] as num?)?.toInt(),
            );
          } else {
            list.add(
              VoiceMemberState(
                userId: userId,
                displayName: p['displayName'] as String? ?? 'User',
                muted: p['muted'] as bool? ?? false,
                deafened: p['deafened'] as bool? ?? false,
                serverMuted: p['serverMuted'] as bool? ?? false,
                activeTransport: transport ?? ActiveTransport.sfu,
                rttMs: rtt,
              ),
            );
          }
          if (_me != null && userId == _me!.id && chId == _activeVoiceChannelId) {
            if (transport != null) _activeTransport = transport;
            if (rtt != null) _rttMs = rtt;
          }
        }
        break;

      case 'message.created':
        if (p['message'] is Map<String, dynamic>) {
          _appendMessage(
            MessageModel.fromJson(p['message'] as Map<String, dynamic>),
          );
        }
        break;

      case 'message.updated':
        if (p['message'] is Map<String, dynamic>) {
          _updateMessage(
            MessageModel.fromJson(p['message'] as Map<String, dynamic>),
          );
        }
        break;

      case 'moderation.kicked':
        final chId = p['channelId'] as String?;
        final reason = p['reason'] as String? ?? '已被管理员移出语音频道';
        if (chId != null && chId == _activeVoiceChannelId) {
          if (_me != null) _removeMember(chId, _me!.id);
          _activeVoiceChannelId = null;
          _activeRtc = null;
          _activeMeshTicket = null;
          _noticeMessage = reason;
        }
        break;

      case 'moderation.moved':
        final fromId = p['fromChannelId'] as String?;
        final toId =
            (p['toChannelId'] as String?) ?? (p['channelId'] as String?);
        if (fromId != null && _me != null) {
          _removeMember(fromId, _me!.id);
        }
        if (toId != null && toId.isNotEmpty) {
          _activeVoiceChannelId = toId;
          if (p['initialTransport'] != null) {
            _activeTransport = parseActiveTransport(
              p['initialTransport'] as String?,
            );
          }
          if (p['rtc'] is Map<String, dynamic>) {
            _activeRtc = RtcCredentials.fromJson(
              p['rtc'] as Map<String, dynamic>,
            );
          }
          if (p['meshTicket'] is Map<String, dynamic>) {
            _activeMeshTicket = MeshTicket.fromJson(
              p['meshTicket'] as Map<String, dynamic>,
            );
          }
          if (_me != null) {
            _upsertMember(
              toId,
              VoiceMemberState(
                userId: _me!.id,
                displayName: _me!.displayName,
                platform: currentPlatformName(),
                muted: _muted,
                deafened: _deafened,
                activeTransport: _activeTransport,
                virtualIpv4: _activeMeshTicket?.virtualIpv4,
                audioPort: _activeMeshTicket?.audioPort,
              ),
            );
          }
          final targetName = _findChannel(toId)?.name ?? toId;
          _noticeMessage = '你已被移动至「$targetName」';
        }
        break;

      case 'transport.switch':
        final chId = p['channelId'] as String?;
        if (chId != null && chId == _activeVoiceChannelId) {
          final target = parseActiveTransport(p['targetTransport'] as String?);
          _activeTransport = target;
          if (p['rtc'] is Map<String, dynamic>) {
            _activeRtc = RtcCredentials.fromJson(
              p['rtc'] as Map<String, dynamic>,
            );
          }
          if (p['meshTicket'] is Map<String, dynamic>) {
            _activeMeshTicket = MeshTicket.fromJson(
              p['meshTicket'] as Map<String, dynamic>,
            );
          }
          final reason = p['reason'] as String?;
          if (reason != null && reason.isNotEmpty) {
            _noticeMessage = '传输已切换：$reason';
          }
        }
        break;

      case 'mesh.ticket_rotated':
        final chId = p['channelId'] as String?;
        if (chId != null &&
            chId == _activeVoiceChannelId &&
            p['meshTicket'] is Map<String, dynamic>) {
          _activeMeshTicket = MeshTicket.fromJson(
            p['meshTicket'] as Map<String, dynamic>,
          );
          if (_lanEnabled) {
            unawaited(ffi.start(_activeMeshTicket!, enableTun: true));
          }
        }
        break;

      case 'sfu.speakers':
        final chId = p['channelId'] as String?;
        if (chId != null && p['speakerIds'] is List) {
          _speakingUsers[chId] =
              (p['speakerIds'] as List).map((e) => e.toString()).toSet();
        }
        break;

      default:
        return;
    }
    _notify();
  }

  void _upsertMember(String channelId, VoiceMemberState member) {
    final list = _voiceMembers.putIfAbsent(channelId, () => []);
    final idx = list.indexWhere((m) => m.userId == member.userId);
    if (idx >= 0) {
      list[idx] = member;
    } else {
      list.add(member);
    }
  }

  void _removeMember(String channelId, String userId) {
    final list = _voiceMembers[channelId];
    if (list == null) return;
    list.removeWhere((m) => m.userId == userId);
  }

  void _appendMessage(MessageModel msg) {
    final list = _messagesByChannel.putIfAbsent(msg.channelId, () => []);
    if (list.any((m) => m.id == msg.id)) {
      _updateMessage(msg);
      return;
    }
    list.add(msg);
  }

  void _updateMessage(MessageModel msg) {
    final list = _messagesByChannel[msg.channelId];
    if (list == null) return;
    final idx = list.indexWhere((m) => m.id == msg.id);
    if (idx >= 0) {
      list[idx] = msg;
    } else {
      list.add(msg);
    }
  }

  void _notify() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    unawaited(_wsEventSub?.cancel());
    unawaited(_wsStateSub?.cancel());
    unawaited(_ws.dispose());
    _api.dispose();
    super.dispose();
  }
}
