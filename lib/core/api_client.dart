import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import 'protocol.dart';

class ApiException implements Exception {
  const ApiException({
    required this.statusCode,
    required this.message,
    this.code,
  });

  final int statusCode;
  final String? code;
  final String message;

  @override
  String toString() =>
      code != null ? '[$statusCode $code] $message' : '[$statusCode] $message';
}

/// Platform identifier matching openapi.yaml Platform enum.
String currentPlatformName() {
  if (kIsWeb) return 'web';
  return switch (defaultTargetPlatform) {
    TargetPlatform.iOS => 'ios',
    TargetPlatform.android => 'android',
    _ => 'android',
  };
}

/// REST client for RushHush Control Plane API (`/api/v1`).
class RushHushApiClient {
  RushHushApiClient(this.baseUrl, {http.Client? httpClient})
    : _http = httpClient ?? http.Client(),
      _ownsClient = httpClient == null;

  String baseUrl;
  String? accessToken;
  String? refreshToken;
  final http.Client _http;
  final bool _ownsClient;

  String get cleanBase {
    final trimmed = baseUrl.trim();
    return trimmed.endsWith('/')
        ? trimmed.substring(0, trimmed.length - 1)
        : trimmed;
  }

  static String normalizeUrl(String raw) {
    var trimmed = raw.trim();
    if (trimmed.isEmpty) return '';
    if (!trimmed.startsWith('http://') && !trimmed.startsWith('https://')) {
      trimmed = 'http://$trimmed';
    }
    while (trimmed.endsWith('/')) {
      trimmed = trimmed.substring(0, trimmed.length - 1);
    }
    return trimmed;
  }

  void dispose() {
    if (_ownsClient) {
      _http.close();
    }
  }

  Future<ServerInfo> serverInfo() async {
    final data = await _request('GET', '/server/info');
    return ServerInfo.fromJson(data as Map<String, dynamic>);
  }

  Future<AuthResult> login(
    String username,
    String password, {
    String? deviceName,
  }) async {
    final data =
        await _request('POST', '/auth/login', {
              'username': username,
              'password': password,
              'platform': currentPlatformName(),
              'deviceName': deviceName ?? defaultTargetPlatform.name,
            })
            as Map<String, dynamic>;
    final result = AuthResult.fromJson(data);
    accessToken = result.tokens.accessToken;
    refreshToken = result.tokens.refreshToken;
    return result;
  }

  Future<AuthResult> register({
    required String username,
    required String password,
    required String displayName,
    String? inviteCode,
    String? deviceName,
  }) async {
    final data =
        await _request('POST', '/auth/register', {
              'username': username,
              'password': password,
              'displayName': displayName,
              if (inviteCode != null && inviteCode.isNotEmpty)
                'inviteCode': inviteCode,
              'platform': currentPlatformName(),
              'deviceName': deviceName ?? defaultTargetPlatform.name,
            })
            as Map<String, dynamic>;
    final result = AuthResult.fromJson(data);
    accessToken = result.tokens.accessToken;
    refreshToken = result.tokens.refreshToken;
    return result;
  }

  Future<AuthResult> guest(String displayName, {String? inviteCode}) async {
    final data =
        await _request('POST', '/auth/guest', {
              'displayName': displayName,
              if (inviteCode != null && inviteCode.isNotEmpty)
                'inviteCode': inviteCode,
              'platform': currentPlatformName(),
            })
            as Map<String, dynamic>;
    final result = AuthResult.fromJson(data);
    accessToken = result.tokens.accessToken;
    refreshToken = result.tokens.refreshToken;
    return result;
  }

  Future<TokenPair> refresh([String? token]) async {
    final rt = token ?? refreshToken;
    if (rt == null || rt.isEmpty) {
      throw const ApiException(statusCode: 401, message: 'Missing refresh token');
    }
    final data =
        await _request('POST', '/auth/refresh', {'refreshToken': rt})
            as Map<String, dynamic>;
    final pair = TokenPair.fromJson(data);
    accessToken = pair.accessToken;
    refreshToken = pair.refreshToken ?? rt;
    return pair;
  }

  Future<void> logout() async {
    try {
      await _request('POST', '/auth/logout');
    } finally {
      accessToken = null;
      refreshToken = null;
    }
  }

  Future<UserProfile> me() async {
    final data = await _request('GET', '/me') as Map<String, dynamic>;
    return UserProfile.fromJson(data);
  }

  Future<List<ChannelModel>> listChannels() async {
    final data = await _request('GET', '/channels') as Map<String, dynamic>;
    final list = (data['channels'] as List?) ?? const [];
    return list
        .whereType<Map<String, dynamic>>()
        .map(ChannelModel.fromJson)
        .toList();
  }

  Future<List<MessageModel>> listMessages(
    String channelId, {
    String? before,
    int limit = 50,
  }) async {
    final query = <String, String>{
      'limit': limit.toString(),
      if (before != null && before.isNotEmpty) 'before': before,
    };
    final qs = Uri(queryParameters: query).query;
    final data =
        await _request('GET', '/channels/$channelId/messages?$qs')
            as Map<String, dynamic>;
    final list = (data['messages'] as List?) ?? const [];
    return list
        .whereType<Map<String, dynamic>>()
        .map(MessageModel.fromJson)
        .toList();
  }

  Future<MessageModel> sendMessage(
    String channelId, {
    String? content,
    List<String>? attachmentIds,
  }) async {
    final body = <String, dynamic>{
      if (content != null && content.isNotEmpty) 'content': content,
      if (attachmentIds != null && attachmentIds.isNotEmpty)
        'attachmentIds': attachmentIds,
    };
    final data =
        await _request('POST', '/channels/$channelId/messages', body)
            as Map<String, dynamic>;
    return MessageModel.fromJson(data);
  }

  Future<MessageModel> pinMessage(
    String channelId,
    String messageId, {
    bool? pinned,
  }) async {
    final body = pinned == null ? <String, dynamic>{} : {'pinned': pinned};
    final data =
        await _request(
              'POST',
              '/channels/$channelId/messages/$messageId/pin',
              body,
            )
            as Map<String, dynamic>;
    return MessageModel.fromJson(data);
  }

  Future<JoinChannelResponse> joinChannel(
    String channelId, {
    String? password,
    bool privacyRelayOnly = false,
    bool supportsEasyTierP2p = false,
  }) async {
    final data =
        await _request('POST', '/channels/$channelId/join', {
              if (password != null && password.isNotEmpty) 'password': password,
              'privacyRelayOnly': privacyRelayOnly,
              'capabilities': {
                'supportsEasyTierP2p': supportsEasyTierP2p,
                'platform': currentPlatformName(),
              },
            })
            as Map<String, dynamic>;
    return JoinChannelResponse.fromJson(data);
  }

  Future<void> leaveChannel(String channelId) async {
    await _request('POST', '/channels/$channelId/leave');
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
    final uri = Uri.parse('$cleanBase/api/v1$path');
    final headers = <String, String>{
      'Content-Type': 'application/json',
      if (accessToken != null && accessToken!.isNotEmpty)
        'Authorization': 'Bearer $accessToken',
    };
    final encoded = body != null ? jsonEncode(body) : null;

    final http.Response resp = await switch (method) {
      'GET' => _http.get(uri, headers: headers),
      'POST' => _http.post(uri, headers: headers, body: encoded),
      'PATCH' => _http.patch(uri, headers: headers, body: encoded),
      'DELETE' => _http.delete(uri, headers: headers),
      _ => throw UnsupportedError('Unsupported HTTP method: $method'),
    }.timeout(const Duration(seconds: 12));

    final text = utf8.decode(resp.bodyBytes);
    final decoded = text.isEmpty ? null : jsonDecode(text);
    if (resp.statusCode < 200 || resp.statusCode >= 300) {
      if (decoded is Map<String, dynamic>) {
        throw ApiException(
          statusCode: resp.statusCode,
          code: decoded['code']?.toString(),
          message: decoded['message']?.toString() ?? text,
        );
      }
      throw ApiException(statusCode: resp.statusCode, message: text);
    }
    return decoded;
  }
}
