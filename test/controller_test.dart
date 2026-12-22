import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:rushhush_mobile/core/api_client.dart';
import 'package:rushhush_mobile/core/app_controller.dart';
import 'package:rushhush_mobile/core/protocol.dart';
import 'package:rushhush_mobile/core/ws_client.dart';

void main() {
  test('RushHushWsClient.buildWsUri converts http/https cleanly', () {
    expect(
      RushHushWsClient.buildWsUri('http://192.168.1.10:8080/').toString(),
      'ws://192.168.1.10:8080/ws',
    );
    expect(
      RushHushWsClient.buildWsUri('https://voice.rushhush.local').toString(),
      'wss://voice.rushhush.local/ws',
    );
  });

  test('RushHushApiClient handles serverInfo, auth, channels, messages & pin', () async {
    final requests = <String>[];
    final mock = MockClient((req) async {
      requests.add('${req.method} ${req.url.path}');
      switch ('${req.method} ${req.url.path}') {
        case 'GET /api/v1/server/info':
          return http.Response(
            jsonEncode({
              'name': 'Test Node',
              'version': '0.1.0',
              'registrationMode': 'open',
              'allowGuest': true,
              'defaultTransportMode': 'auto',
              'p2pEnabled': true,
              'sfuEnabled': true,
              'gameLanEnabled': true,
            }),
            200,
          );
        case 'POST /api/v1/auth/login':
          return http.Response(
            jsonEncode({
              'user': {
                'id': 'u-1',
                'username': 'kaito',
                'displayName': 'Kaito',
                'role': 'owner',
                'isGuest': false,
              },
              'tokens': {
                'accessToken': 'at-1',
                'refreshToken': 'rt-1',
                'expiresInSec': 900,
              },
            }),
            200,
          );
        case 'POST /api/v1/auth/refresh':
          return http.Response(
            jsonEncode({
              'accessToken': 'at-2',
              'refreshToken': 'rt-2',
              'expiresInSec': 900,
            }),
            200,
          );
        case 'GET /api/v1/channels':
          expect(req.headers['Authorization'], 'Bearer at-2');
          return http.Response(
            jsonEncode({
              'channels': [
                {
                  'id': 'ch-1',
                  'name': 'General',
                  'kind': 'text',
                  'userLimit': 0,
                  'transportMode': 'server',
                  'p2pMaxPeers': 6,
                  'audioProfile': 'voice',
                },
              ],
            }),
            200,
          );
        case 'POST /api/v1/channels/ch-1/messages':
          final body = jsonDecode(req.body) as Map<String, dynamic>;
          return http.Response(
            jsonEncode({
              'id': 'm-1',
              'channelId': 'ch-1',
              'authorId': 'u-1',
              'authorDisplayName': 'Kaito',
              'content': body['content'],
              'createdAt': '2026-12-22T15:00:00Z',
              'pinned': false,
              'attachments': [],
            }),
            201,
          );
        case 'POST /api/v1/channels/ch-1/messages/m-1/pin':
          return http.Response(
            jsonEncode({
              'id': 'm-1',
              'channelId': 'ch-1',
              'authorId': 'u-1',
              'authorDisplayName': 'Kaito',
              'content': 'hello',
              'createdAt': '2026-12-22T15:00:00Z',
              'pinned': true,
              'attachments': [],
            }),
            200,
          );
        default:
          return http.Response('{"message":"not found"}', 404);
      }
    });

    final client = RushHushApiClient(
      'https://voice.example.com',
      httpClient: mock,
    );
    final info = await client.serverInfo();
    expect(info.name, 'Test Node');
    expect(info.p2pEnabled, isTrue);

    final auth = await client.login('kaito', 'secret123');
    expect(auth.user.displayName, 'Kaito');
    expect(client.accessToken, 'at-1');

    final pair = await client.refresh();
    expect(pair.accessToken, 'at-2');
    expect(client.refreshToken, 'rt-2');

    final channels = await client.listChannels();
    expect(channels.single.id, 'ch-1');

    final sent = await client.sendMessage('ch-1', content: 'hello');
    expect(sent.content, 'hello');

    final pinned = await client.pinMessage('ch-1', 'm-1', pinned: true);
    expect(pinned.pinned, isTrue);

    expect(requests, contains('POST /api/v1/channels/ch-1/messages/m-1/pin'));
  });

  test('AppController mute and deafen toggle independently', () {
    final controller = AppController();
    addTearDown(controller.dispose);
    controller.enterDemoMode();

    expect(controller.muted, isFalse);
    expect(controller.deafened, isFalse);

    // Mute only -> deafened must stay false
    controller.toggleMute();
    expect(controller.muted, isTrue);
    expect(controller.deafened, isFalse);
    final selfAfterMute = controller.activeVoiceMembers.firstWhere(
      (m) => m.userId == controller.me!.id,
    );
    expect(selfAfterMute.muted, isTrue);
    expect(selfAfterMute.deafened, isFalse);

    // Deafen only -> muted must stay true
    controller.toggleDeafen();
    expect(controller.muted, isTrue);
    expect(controller.deafened, isTrue);

    // Unmute only -> deafened must stay true
    controller.toggleMute();
    expect(controller.muted, isFalse);
    expect(controller.deafened, isTrue);
    final selfAfterUnmute = controller.activeVoiceMembers.firstWhere(
      (m) => m.userId == controller.me!.id,
    );
    expect(selfAfterUnmute.muted, isFalse);
    expect(selfAfterUnmute.deafened, isTrue);

    // Undeafen -> both false
    controller.toggleDeafen();
    expect(controller.muted, isFalse);
    expect(controller.deafened, isFalse);
  });

  test('AppController handles all required WebSocket signaling events', () {
    final controller = AppController();
    addTearDown(controller.dispose);

    WsEnvelope env(String type, Map<String, dynamic> payload) => WsEnvelope(
      id: 'evt',
      type: type,
      ts: 1766400000000,
      payload: payload,
    );

    // session.snapshot
    controller.handleWsEvent(
      env('session.snapshot', {
        'serverInfo': {
          'name': 'Home',
          'version': '0.1.0',
          'registrationMode': 'invite',
          'allowGuest': true,
          'defaultTransportMode': 'auto',
          'p2pEnabled': true,
          'sfuEnabled': true,
          'gameLanEnabled': true,
        },
        'me': {
          'id': 'u-self',
          'username': 'kaito',
          'displayName': 'Kaito',
          'role': 'owner',
          'isGuest': false,
        },
        'channels': [
          {
            'id': 'ch-v1',
            'name': 'Voice 1',
            'kind': 'voice',
            'userLimit': 6,
            'transportMode': 'auto',
            'p2pMaxPeers': 6,
            'audioProfile': 'voice',
          },
          {
            'id': 'ch-v2',
            'name': 'Voice 2',
            'kind': 'voice',
            'userLimit': 6,
            'transportMode': 'server',
            'p2pMaxPeers': 6,
            'audioProfile': 'voice',
          },
          {
            'id': 'ch-t1',
            'name': 'Chat',
            'kind': 'text',
            'userLimit': 0,
            'transportMode': 'server',
            'p2pMaxPeers': 6,
            'audioProfile': 'voice',
          },
        ],
        'voiceStates': {
          'ch-v1': [
            {
              'userId': 'u-self',
              'displayName': 'Kaito',
              'activeTransport': 'sfu',
            },
          ],
        },
      }),
    );

    expect(controller.serverInfo?.name, 'Home');
    expect(controller.voiceChannels, hasLength(2));
    expect(controller.membersInChannel('ch-v1'), hasLength(1));

    // voice.member_joined
    controller.handleWsEvent(
      env('voice.member_joined', {
        'channelId': 'ch-v1',
        'member': {
          'userId': 'u-2',
          'displayName': 'Mika',
          'activeTransport': 'p2p_direct',
        },
      }),
    );
    expect(controller.membersInChannel('ch-v1'), hasLength(2));

    // voice.state_updated
    controller.handleWsEvent(
      env('voice.state_updated', {
        'channelId': 'ch-v1',
        'userId': 'u-2',
        'muted': true,
        'deafened': false,
        'rttMs': 19,
      }),
    );
    final mika = controller.membersInChannel('ch-v1').firstWhere(
      (m) => m.userId == 'u-2',
    );
    expect(mika.muted, isTrue);
    expect(mika.rttMs, 19);

    // sfu.speakers
    controller.handleWsEvent(
      env('sfu.speakers', {
        'channelId': 'ch-v1',
        'speakerIds': ['u-2'],
      }),
    );
    expect(controller.isSpeaking('ch-v1', 'u-2'), isTrue);

    // moderation.moved
    controller.handleWsEvent(
      env('moderation.moved', {
        'fromChannelId': 'ch-v1',
        'toChannelId': 'ch-v2',
        'channelId': 'ch-v2',
        'initialTransport': 'sfu',
      }),
    );
    expect(controller.activeVoiceChannelId, 'ch-v2');
    expect(controller.noticeMessage, contains('Voice 2'));

    // transport.switch
    controller.handleWsEvent(
      env('transport.switch', {
        'channelId': 'ch-v2',
        'targetTransport': 'p2p_relayed',
        'reason': 'privacy_enabled',
      }),
    );
    expect(controller.activeTransport, ActiveTransport.p2pRelayed);

    // message.created & message.updated
    controller.handleWsEvent(
      env('message.created', {
        'message': {
          'id': 'm-1',
          'channelId': 'ch-t1',
          'authorId': 'u-2',
          'authorDisplayName': 'Mika',
          'content': 'hello',
          'createdAt': '2026-12-22T15:00:00Z',
          'pinned': false,
          'attachments': [],
        },
      }),
    );
    expect(controller.messagesInChannel('ch-t1'), hasLength(1));

    controller.handleWsEvent(
      env('message.updated', {
        'message': {
          'id': 'm-1',
          'channelId': 'ch-t1',
          'authorId': 'u-2',
          'authorDisplayName': 'Mika',
          'content': 'hello',
          'createdAt': '2026-12-22T15:00:00Z',
          'pinned': true,
          'attachments': [],
        },
      }),
    );
    expect(controller.pinnedMessagesInChannel('ch-t1'), hasLength(1));

    // voice.member_left
    controller.handleWsEvent(
      env('voice.member_left', {
        'channelId': 'ch-v1',
        'userId': 'u-2',
        'reason': 'left',
      }),
    );
    expect(controller.membersInChannel('ch-v1'), isEmpty);

    // moderation.kicked
    controller.handleWsEvent(
      env('moderation.kicked', {
        'channelId': 'ch-v2',
        'reason': 'test kick',
      }),
    );
    expect(controller.activeVoiceChannelId, isNull);
    expect(controller.noticeMessage, 'test kick');
  });
}
