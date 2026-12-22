// Mirrors rushhush-docs/specs/{openapi.yaml,ws-events.md,mesh-ticket.md}

enum TransportMode { auto, server, p2p }

enum ActiveTransport { sfu, p2pDirect, p2pRelayed }

TransportMode parseTransportMode(String? raw) => switch (raw) {
  'server' => TransportMode.server,
  'p2p' => TransportMode.p2p,
  _ => TransportMode.auto,
};

ActiveTransport parseActiveTransport(String? raw) => switch (raw) {
  'p2p_direct' => ActiveTransport.p2pDirect,
  'p2p_relayed' => ActiveTransport.p2pRelayed,
  _ => ActiveTransport.sfu,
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
  });

  final String name;
  final String version;
  final String registrationMode;
  final bool allowGuest;
  final TransportMode defaultTransportMode;
  final bool p2pEnabled;
  final bool sfuEnabled;
  final bool gameLanEnabled;

  factory ServerInfo.fromJson(Map<String, dynamic> json) => ServerInfo(
    name: json['name'] as String? ?? 'RushHush Server',
    version: json['version'] as String? ?? '0.1.0-dev',
    registrationMode: json['registrationMode'] as String? ?? 'invite',
    allowGuest: json['allowGuest'] as bool? ?? false,
    defaultTransportMode: parseTransportMode(
      json['defaultTransportMode'] as String?,
    ),
    p2pEnabled: json['p2pEnabled'] as bool? ?? false,
    sfuEnabled: json['sfuEnabled'] as bool? ?? true,
    gameLanEnabled: json['gameLanEnabled'] as bool? ?? false,
  );
}

class UserProfile {
  const UserProfile({
    required this.id,
    required this.username,
    required this.displayName,
    required this.role,
    required this.isGuest,
  });

  final String id;
  final String username;
  final String displayName;
  final String role;
  final bool isGuest;

  factory UserProfile.fromJson(Map<String, dynamic> json) => UserProfile(
    id: json['id'] as String,
    username: json['username'] as String,
    displayName: json['displayName'] as String,
    role: json['role'] as String? ?? 'member',
    isGuest: json['isGuest'] as bool? ?? false,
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
  });

  final String id;
  final String name;
  final String kind;
  final int userLimit;
  final TransportMode transportMode;
  final int p2pMaxPeers;
  final String audioProfile;

  factory ChannelModel.fromJson(Map<String, dynamic> json) => ChannelModel(
    id: json['id'] as String,
    name: json['name'] as String,
    kind: json['kind'] as String? ?? 'voice',
    userLimit: json['userLimit'] as int? ?? 0,
    transportMode: parseTransportMode(json['transportMode'] as String?),
    p2pMaxPeers: json['p2pMaxPeers'] as int? ?? 6,
    audioProfile: json['audioProfile'] as String? ?? 'voice',
  );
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
    version: json['version'] as int? ?? 1,
    networkName: json['networkName'] as String,
    networkSecret: json['networkSecret'] as String,
    keyRevision: json['keyRevision'] as int? ?? 1,
    bootstrapPeers:
        ((json['bootstrapPeers'] as List?) ?? const [])
            .map((e) => e.toString())
            .toList(),
    virtualIpv4: json['virtualIpv4'] as String? ?? '10.144.20.2/24',
    audioPort: json['audioPort'] as int? ?? 0,
    relayOnly: json['relayOnly'] as bool? ?? false,
    privateMode: json['privateMode'] as bool? ?? true,
    kcpProxy: json['kcpProxy'] as bool? ?? false,
    latencyFirst: json['latencyFirst'] as bool? ?? true,
    mtu: json['mtu'] as int? ?? 1380,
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
    url: json['url'] as String,
    token: json['token'] as String,
    roomName: json['roomName'] as String,
    expiresAt:
        DateTime.tryParse(json['expiresAt'] as String? ?? '') ?? DateTime.now(),
  );
}
