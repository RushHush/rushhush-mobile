// Mirrors rushhush-docs/specs/{openapi.yaml,ws-events.md,mesh-ticket.md}
// and finalized server contract.

enum TransportMode { auto, server, p2p }

enum ActiveTransport { sfu, p2pDirect, p2pRelayed }

TransportMode parseTransportMode(String? raw) => switch (raw) {
  'server' => TransportMode.server,
  'p2p' => TransportMode.p2p,
  _ => TransportMode.auto,
};

String transportModeToWire(TransportMode mode) => switch (mode) {
  TransportMode.auto => 'auto',
  TransportMode.server => 'server',
  TransportMode.p2p => 'p2p',
};

ActiveTransport parseActiveTransport(String? raw) => switch (raw) {
  'p2p_direct' => ActiveTransport.p2pDirect,
  'p2p_relayed' => ActiveTransport.p2pRelayed,
  _ => ActiveTransport.sfu,
};

String activeTransportToWire(ActiveTransport transport) => switch (transport) {
  ActiveTransport.sfu => 'sfu',
  ActiveTransport.p2pDirect => 'p2p_direct',
  ActiveTransport.p2pRelayed => 'p2p_relayed',
};

class ServerInfo {
  const ServerInfo({
    required this.name,
    required this.version,
    required this.registrationMode,
    required this.allowGuest,
    required this.defaultTransportMode,
    required this.p2pEnabled,
    required this.sfuEnabled,
    required this.gameLanEnabled,
    this.logoUrl,
  });

  final String name;
  final String version;
  final String? logoUrl;
  final String registrationMode;
  final bool allowGuest;
  final TransportMode defaultTransportMode;
  final bool p2pEnabled;
  final bool sfuEnabled;
  final bool gameLanEnabled;

  factory ServerInfo.fromJson(Map<String, dynamic> json) => ServerInfo(
    name: json['name'] as String? ?? 'RushHush Server',
    version: json['version'] as String? ?? '0.1.0-dev',
    logoUrl: json['logoUrl'] as String?,
    registrationMode: json['registrationMode'] as String? ?? 'invite',
    allowGuest: json['allowGuest'] as bool? ?? false,
    defaultTransportMode: parseTransportMode(
      json['defaultTransportMode'] as String?,
    ),
    p2pEnabled: json['p2pEnabled'] as bool? ?? false,
    sfuEnabled: json['sfuEnabled'] as bool? ?? true,
    gameLanEnabled: json['gameLanEnabled'] as bool? ?? false,
  );

  Map<String, dynamic> toJson() => {
    'name': name,
    'version': version,
    if (logoUrl != null) 'logoUrl': logoUrl,
    'registrationMode': registrationMode,
    'allowGuest': allowGuest,
    'defaultTransportMode': transportModeToWire(defaultTransportMode),
    'p2pEnabled': p2pEnabled,
    'sfuEnabled': sfuEnabled,
    'gameLanEnabled': gameLanEnabled,
  };
}

class TokenPair {
  const TokenPair({
    required this.accessToken,
    this.refreshToken,
    this.expiresInSec = 900,
  });

  final String accessToken;
  final String? refreshToken;
  final int expiresInSec;

  factory TokenPair.fromJson(Map<String, dynamic> json) => TokenPair(
    accessToken: json['accessToken'] as String? ?? '',
    refreshToken: json['refreshToken'] as String?,
    expiresInSec: (json['expiresInSec'] as num?)?.toInt() ?? 900,
  );

  Map<String, dynamic> toJson() => {
    'accessToken': accessToken,
    if (refreshToken != null) 'refreshToken': refreshToken,
    'expiresInSec': expiresInSec,
  };
}

class UserProfile {
  const UserProfile({
    required this.id,
    required this.username,
    required this.displayName,
    required this.role,
    required this.isGuest,
    this.avatarUrl,
    this.banned = false,
  });

  final String id;
  final String username;
  final String displayName;
  final String role;
  final bool isGuest;
  final String? avatarUrl;
  final bool banned;

  factory UserProfile.fromJson(Map<String, dynamic> json) => UserProfile(
    id: json['id'] as String,
    username: json['username'] as String? ?? '',
    displayName: json['displayName'] as String? ?? json['username'] as String? ?? '',
    role: json['role'] as String? ?? 'member',
    isGuest: json['isGuest'] as bool? ?? false,
    avatarUrl: json['avatarUrl'] as String?,
    banned: json['banned'] as bool? ?? false,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'username': username,
    'displayName': displayName,
    'role': role,
    'isGuest': isGuest,
    if (avatarUrl != null) 'avatarUrl': avatarUrl,
    if (banned) 'banned': banned,
  };
}

class AuthResult {
  const AuthResult({required this.user, required this.tokens});

  final UserProfile user;
  final TokenPair tokens;

  factory AuthResult.fromJson(Map<String, dynamic> json) => AuthResult(
    user: UserProfile.fromJson(json['user'] as Map<String, dynamic>),
    tokens: TokenPair.fromJson(json['tokens'] as Map<String, dynamic>),
  );
}

class ChannelModel {
  const ChannelModel({
    required this.id,
    required this.name,
    required this.kind,
    required this.userLimit,
    required this.transportMode,
    required this.p2pMaxPeers,
    required this.audioProfile,
    this.parentId,
    this.position = 0,
    this.isTemporary = false,
    this.hasPassword = false,
  });

  final String id;
  final String? parentId;
  final String name;
  final String kind; // category | voice | text
  final int userLimit;
  final int position;
  final TransportMode transportMode;
  final int p2pMaxPeers;
  final String audioProfile;
  final bool isTemporary;
  final bool hasPassword;

  bool get isVoice => kind == 'voice';
  bool get isText => kind == 'text';
  bool get isCategory => kind == 'category';

  factory ChannelModel.fromJson(Map<String, dynamic> json) => ChannelModel(
    id: json['id'] as String,
    parentId: json['parentId'] as String?,
    name: json['name'] as String,
    kind: json['kind'] as String? ?? 'voice',
    userLimit: (json['userLimit'] as num?)?.toInt() ?? 0,
    position: (json['position'] as num?)?.toInt() ?? 0,
    transportMode: parseTransportMode(json['transportMode'] as String?),
    p2pMaxPeers: (json['p2pMaxPeers'] as num?)?.toInt() ?? 6,
    audioProfile: json['audioProfile'] as String? ?? 'voice',
    isTemporary: json['isTemporary'] as bool? ?? false,
    hasPassword: json['hasPassword'] as bool? ?? false,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'parentId': parentId,
    'name': name,
    'kind': kind,
    'userLimit': userLimit,
    'position': position,
    'transportMode': transportModeToWire(transportMode),
    'p2pMaxPeers': p2pMaxPeers,
    'audioProfile': audioProfile,
    'isTemporary': isTemporary,
    'hasPassword': hasPassword,
  };
}

class AttachmentModel {
  const AttachmentModel({
    required this.id,
    required this.channelId,
    required this.uploaderId,
    required this.filename,
    required this.contentType,
    required this.size,
    required this.isImage,
    required this.url,
    required this.createdAt,
  });

  final String id;
  final String channelId;
  final String uploaderId;
  final String filename;
  final String contentType;
  final int size;
  final bool isImage;
  final String url;
  final DateTime createdAt;

  factory AttachmentModel.fromJson(Map<String, dynamic> json) => AttachmentModel(
    id: json['id'] as String? ?? '',
    channelId: json['channelId'] as String? ?? '',
    uploaderId: json['uploaderId'] as String? ?? '',
    filename: json['filename'] as String? ?? 'file',
    contentType: json['contentType'] as String? ?? 'application/octet-stream',
    size: (json['size'] as num?)?.toInt() ?? 0,
    isImage: json['isImage'] as bool? ?? false,
    url: json['url'] as String? ?? '',
    createdAt:
        DateTime.tryParse(json['createdAt'] as String? ?? '') ?? DateTime.now(),
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'channelId': channelId,
    'uploaderId': uploaderId,
    'filename': filename,
    'contentType': contentType,
    'size': size,
    'isImage': isImage,
    'url': url,
    'createdAt': createdAt.toUtc().toIso8601String(),
  };
}

class MessageModel {
  const MessageModel({
    required this.id,
    required this.channelId,
    required this.authorId,
    required this.authorDisplayName,
    required this.content,
    required this.createdAt,
    this.editedAt,
    this.pinned = false,
    this.attachments = const [],
  });

  final String id;
  final String channelId;
  final String authorId;
  final String authorDisplayName;
  final String content;
  final DateTime createdAt;
  final DateTime? editedAt;
  final bool pinned;
  final List<AttachmentModel> attachments;

  MessageModel copyWith({
    String? content,
    DateTime? editedAt,
    bool? pinned,
    List<AttachmentModel>? attachments,
  }) => MessageModel(
    id: id,
    channelId: channelId,
    authorId: authorId,
    authorDisplayName: authorDisplayName,
    content: content ?? this.content,
    createdAt: createdAt,
    editedAt: editedAt ?? this.editedAt,
    pinned: pinned ?? this.pinned,
    attachments: attachments ?? this.attachments,
  );

  factory MessageModel.fromJson(Map<String, dynamic> json) => MessageModel(
    id: json['id'] as String,
    channelId: json['channelId'] as String? ?? '',
    authorId: json['authorId'] as String? ?? '',
    authorDisplayName: json['authorDisplayName'] as String? ?? 'Unknown',
    content: json['content'] as String? ?? '',
    createdAt:
        DateTime.tryParse(json['createdAt'] as String? ?? '') ?? DateTime.now(),
    editedAt:
        json['editedAt'] != null
            ? DateTime.tryParse(json['editedAt'] as String)
            : null,
    pinned: json['pinned'] as bool? ?? false,
    attachments:
        ((json['attachments'] as List?) ?? const [])
            .whereType<Map<String, dynamic>>()
            .map(AttachmentModel.fromJson)
            .toList(),
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'channelId': channelId,
    'authorId': authorId,
    'authorDisplayName': authorDisplayName,
    'content': content,
    'createdAt': createdAt.toUtc().toIso8601String(),
    if (editedAt != null) 'editedAt': editedAt!.toUtc().toIso8601String(),
    'pinned': pinned,
    'attachments': attachments.map((e) => e.toJson()).toList(),
  };
}

class VoiceMemberState {
  const VoiceMemberState({
    required this.userId,
    required this.displayName,
    this.platform = 'android',
    this.supportsEasyTierP2p = false,
    this.privacyRelayOnly = false,
    this.muted = false,
    this.deafened = false,
    this.serverMuted = false,
    this.activeTransport = ActiveTransport.sfu,
    this.rttMs,
    this.virtualIpv4,
    this.audioPort,
  });

  final String userId;
  final String displayName;
  final String platform;
  final bool supportsEasyTierP2p;
  final bool privacyRelayOnly;
  final bool muted;
  final bool deafened;
  final bool serverMuted;
  final ActiveTransport activeTransport;
  final int? rttMs;
  final String? virtualIpv4;
  final int? audioPort;

  VoiceMemberState copyWith({
    String? displayName,
    String? platform,
    bool? supportsEasyTierP2p,
    bool? privacyRelayOnly,
    bool? muted,
    bool? deafened,
    bool? serverMuted,
    ActiveTransport? activeTransport,
    int? rttMs,
    String? virtualIpv4,
    int? audioPort,
  }) => VoiceMemberState(
    userId: userId,
    displayName: displayName ?? this.displayName,
    platform: platform ?? this.platform,
    supportsEasyTierP2p: supportsEasyTierP2p ?? this.supportsEasyTierP2p,
    privacyRelayOnly: privacyRelayOnly ?? this.privacyRelayOnly,
    muted: muted ?? this.muted,
    deafened: deafened ?? this.deafened,
    serverMuted: serverMuted ?? this.serverMuted,
    activeTransport: activeTransport ?? this.activeTransport,
    rttMs: rttMs ?? this.rttMs,
    virtualIpv4: virtualIpv4 ?? this.virtualIpv4,
    audioPort: audioPort ?? this.audioPort,
  );

  factory VoiceMemberState.fromJson(Map<String, dynamic> json) =>
      VoiceMemberState(
        userId: json['userId'] as String? ?? '',
        displayName: json['displayName'] as String? ?? 'User',
        platform: json['platform'] as String? ?? 'web',
        supportsEasyTierP2p: json['supportsEasyTierP2p'] as bool? ?? false,
        privacyRelayOnly: json['privacyRelayOnly'] as bool? ?? false,
        muted: json['muted'] as bool? ?? false,
        deafened: json['deafened'] as bool? ?? false,
        serverMuted: json['serverMuted'] as bool? ?? false,
        activeTransport: parseActiveTransport(
          json['activeTransport'] as String?,
        ),
        rttMs: (json['rttMs'] as num?)?.toInt(),
        virtualIpv4: json['virtualIpv4'] as String?,
        audioPort: (json['audioPort'] as num?)?.toInt(),
      );

  Map<String, dynamic> toJson() => {
    'userId': userId,
    'displayName': displayName,
    'platform': platform,
    'supportsEasyTierP2p': supportsEasyTierP2p,
    'privacyRelayOnly': privacyRelayOnly,
    'muted': muted,
    'deafened': deafened,
    'serverMuted': serverMuted,
    'activeTransport': activeTransportToWire(activeTransport),
    if (rttMs != null) 'rttMs': rttMs,
    if (virtualIpv4 != null) 'virtualIpv4': virtualIpv4,
    if (audioPort != null) 'audioPort': audioPort,
  };
}

class MeshTicket {
  const MeshTicket({
    required this.version,
    required this.networkName,
    required this.networkSecret,
    required this.keyRevision,
    required this.bootstrapPeers,
    required this.virtualIpv4,
    required this.audioPort,
    required this.relayOnly,
    required this.privateMode,
    required this.kcpProxy,
    required this.latencyFirst,
    required this.mtu,
    required this.subnetProxies,
    required this.expiresAt,
  });

  final int version;
  final String networkName;
  final String networkSecret;
  final int keyRevision;
  final List<String> bootstrapPeers;
  final String virtualIpv4;
  final int audioPort;
  final bool relayOnly;
  final bool privateMode;
  final bool kcpProxy;
  final bool latencyFirst;
  final int mtu;
  final List<String> subnetProxies;
  final DateTime expiresAt;

  factory MeshTicket.fromJson(Map<String, dynamic> json) => MeshTicket(
    version: (json['version'] as num?)?.toInt() ?? 1,
    networkName: json['networkName'] as String,
    networkSecret: json['networkSecret'] as String,
    keyRevision: (json['keyRevision'] as num?)?.toInt() ?? 1,
    bootstrapPeers:
        ((json['bootstrapPeers'] as List?) ?? const [])
            .map((e) => e.toString())
            .toList(),
    virtualIpv4: json['virtualIpv4'] as String? ?? '10.144.20.2/24',
    audioPort: (json['audioPort'] as num?)?.toInt() ?? 0,
    relayOnly: json['relayOnly'] as bool? ?? false,
    privateMode: json['privateMode'] as bool? ?? true,
    kcpProxy: json['kcpProxy'] as bool? ?? false,
    latencyFirst: json['latencyFirst'] as bool? ?? true,
    mtu: (json['mtu'] as num?)?.toInt() ?? 1380,
    subnetProxies:
        ((json['subnetProxies'] as List?) ?? const [])
            .map((e) => e.toString())
            .toList(),
    expiresAt:
        DateTime.tryParse(json['expiresAt'] as String? ?? '') ?? DateTime.now(),
  );

  Map<String, dynamic> toJson() => {
    'version': version,
    'networkName': networkName,
    'networkSecret': networkSecret,
    'keyRevision': keyRevision,
    'bootstrapPeers': bootstrapPeers,
    'virtualIpv4': virtualIpv4,
    'audioPort': audioPort,
    'relayOnly': relayOnly,
    'privateMode': privateMode,
    'kcpProxy': kcpProxy,
    'latencyFirst': latencyFirst,
    'mtu': mtu,
    'subnetProxies': subnetProxies,
    'expiresAt': expiresAt.toUtc().toIso8601String(),
  };
}

class RtcCredentials {
  const RtcCredentials({
    required this.url,
    required this.token,
    required this.roomName,
    required this.expiresAt,
  });

  final String url;
  final String token;
  final String roomName;
  final DateTime expiresAt;

  factory RtcCredentials.fromJson(Map<String, dynamic> json) => RtcCredentials(
    url: json['url'] as String? ?? 'builtin://pion',
    token: json['token'] as String? ?? '',
    roomName: json['roomName'] as String? ?? '',
    expiresAt:
        DateTime.tryParse(json['expiresAt'] as String? ?? '') ?? DateTime.now(),
  );

  Map<String, dynamic> toJson() => {
    'url': url,
    'token': token,
    'roomName': roomName,
    'expiresAt': expiresAt.toUtc().toIso8601String(),
  };
}

class JoinChannelResponse {
  const JoinChannelResponse({
    required this.channelId,
    required this.initialTransport,
    required this.rtc,
    this.reason,
    this.meshTicket,
  });

  final String channelId;
  final ActiveTransport initialTransport;
  final String? reason;
  final RtcCredentials rtc;
  final MeshTicket? meshTicket;

  factory JoinChannelResponse.fromJson(Map<String, dynamic> json) =>
      JoinChannelResponse(
        channelId: json['channelId'] as String? ?? '',
        initialTransport: parseActiveTransport(
          json['initialTransport'] as String?,
        ),
        reason: json['reason'] as String?,
        rtc: RtcCredentials.fromJson(
          (json['rtc'] as Map<String, dynamic>?) ?? const {},
        ),
        meshTicket:
            json['meshTicket'] is Map<String, dynamic>
                ? MeshTicket.fromJson(
                  json['meshTicket'] as Map<String, dynamic>,
                )
                : null,
      );
}

class WsEnvelope {
  const WsEnvelope({
    required this.id,
    required this.type,
    required this.ts,
    this.seq,
    required this.payload,
  });

  final String id;
  final String type;
  final int ts;
  final int? seq;
  final Map<String, dynamic> payload;

  factory WsEnvelope.fromJson(Map<String, dynamic> json) => WsEnvelope(
    id: json['id'] as String? ?? '',
    type: json['type'] as String? ?? '',
    ts: (json['ts'] as num?)?.toInt() ?? 0,
    seq: (json['seq'] as num?)?.toInt(),
    payload:
        json['payload'] is Map<String, dynamic>
            ? json['payload'] as Map<String, dynamic>
            : const {},
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'type': type,
    'ts': ts,
    if (seq != null) 'seq': seq,
    'payload': payload,
  };
}

class SavedInstance {
  const SavedInstance({
    required this.url,
    required this.name,
    this.refreshToken,
    this.username,
    this.lastConnectedAt,
  });

  final String url;
  final String name;
  final String? refreshToken;
  final String? username;
  final DateTime? lastConnectedAt;

  SavedInstance copyWith({
    String? name,
    String? refreshToken,
    bool clearRefreshToken = false,
    String? username,
    DateTime? lastConnectedAt,
  }) => SavedInstance(
    url: url,
    name: name ?? this.name,
    refreshToken:
        clearRefreshToken ? null : (refreshToken ?? this.refreshToken),
    username: username ?? this.username,
    lastConnectedAt: lastConnectedAt ?? this.lastConnectedAt,
  );

  factory SavedInstance.fromJson(Map<String, dynamic> json) => SavedInstance(
    url: json['url'] as String? ?? '',
    name: json['name'] as String? ?? 'RushHush',
    refreshToken: json['refreshToken'] as String?,
    username: json['username'] as String?,
    lastConnectedAt:
        json['lastConnectedAt'] != null
            ? DateTime.tryParse(json['lastConnectedAt'] as String)
            : null,
  );

  Map<String, dynamic> toJson() => {
    'url': url,
    'name': name,
    if (refreshToken != null) 'refreshToken': refreshToken,
    if (username != null) 'username': username,
    if (lastConnectedAt != null)
      'lastConnectedAt': lastConnectedAt!.toUtc().toIso8601String(),
  };
}
