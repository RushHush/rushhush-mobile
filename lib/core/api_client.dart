import 'dart:convert';
import 'dart:io';

import 'protocol.dart';

/// Zero-dependency HTTP client for RushHush REST API (`/api/v1`).
class RushHushApiClient {
  RushHushApiClient(this.baseUrl);

  final String baseUrl;
  String? accessToken;
  String? refreshToken;

  String get _cleanBase =>
      baseUrl.endsWith('/')
          ? baseUrl.substring(0, baseUrl.length - 1)
          : baseUrl;

  Future<ServerInfo> serverInfo() async {
    final data = await _request('GET', '/server/info');
    return ServerInfo.fromJson(data as Map<String, dynamic>);
  }

  Future<UserProfile> login(String username, String password) async {
    final data =
        await _request('POST', '/auth/login', {
              'username': username,
              'password': password,
              'platform': Platform.isIOS ? 'ios' : 'android',
              'deviceName': Platform.operatingSystem,
            })
            as Map<String, dynamic>;
    final tokens = data['tokens'] as Map<String, dynamic>;
    accessToken = tokens['accessToken'] as String?;
    refreshToken = tokens['refreshToken'] as String?;
    return UserProfile.fromJson(data['user'] as Map<String, dynamic>);
  }

  Future<UserProfile> guest(String displayName, {String? inviteCode}) async {
    final data =
        await _request('POST', '/auth/guest', {
              'displayName': displayName,
              if (inviteCode != null && inviteCode.isNotEmpty)
                'inviteCode': inviteCode,
              'platform': Platform.isIOS ? 'ios' : 'android',
            })
            as Map<String, dynamic>;
    final tokens = data['tokens'] as Map<String, dynamic>;
    accessToken = tokens['accessToken'] as String?;
    refreshToken = tokens['refreshToken'] as String?;
    return UserProfile.fromJson(data['user'] as Map<String, dynamic>);
  }

  Future<List<ChannelModel>> listChannels() async {
    final data = await _request('GET', '/channels') as Map<String, dynamic>;
    final list = (data['channels'] as List?) ?? const [];
    return list
        .map((e) => ChannelModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<MeshTicket> joinGameLan(
    String channelId, {
    bool relayOnly = false,
  }) async {
    final data =
        await _request('POST', '/channels/$channelId/game-lan/join', {
              'relayOnly': relayOnly,
            })
            as Map<String, dynamic>;
    return MeshTicket.fromJson(data);
  }

  Future<dynamic> _request(
    String method,
    String path, [
    Map<String, dynamic>? body,
  ]) async {
    final client = HttpClient();
    try {
      final uri = Uri.parse('$_cleanBase/api/v1$path');
      final req = await client.openUrl(method, uri);
      req.headers.set(HttpHeaders.contentTypeHeader, 'application/json');
      if (accessToken != null && accessToken!.isNotEmpty) {
        req.headers.set(HttpHeaders.authorizationHeader, 'Bearer $accessToken');
      }
      if (body != null) {
        req.write(jsonEncode(body));
      }
      final resp = await req.close();
      final text = await resp.transform(utf8.decoder).join();
      final decoded = text.isEmpty ? null : jsonDecode(text);
      if (resp.statusCode < 200 || resp.statusCode >= 300) {
        throw HttpException(
          decoded is Map ? (decoded['message']?.toString() ?? text) : text,
          uri: uri,
        );
      }
      return decoded;
    } finally {
      client.close(force: true);
    }
  }
}
