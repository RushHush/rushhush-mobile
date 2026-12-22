import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:rushhush_mobile/core/protocol.dart';

void main() {
  test('MeshTicket JSON roundtrip preserves isolation and Game LAN flags', () {
    final jsonMap =
        jsonDecode('''
    {
      "version": 1,
      "networkName": "rhg-s9k2m7-ch_squad",
      "networkSecret": "sec-xyz",
      "keyRevision": 4,
      "bootstrapPeers": ["udp://voice.rushhush.local:11010"],
      "virtualIpv4": "10.144.20.8/24",
      "audioPort": 0,
      "relayOnly": false,
      "privateMode": true,
      "kcpProxy": true,
      "latencyFirst": true,
      "mtu": 1380,
      "subnetProxies": ["192.168.1.50/32"],
      "expiresAt": "2026-12-22T15:00:00Z"
    }
    ''')
            as Map<String, dynamic>;

    final ticket = MeshTicket.fromJson(jsonMap);
    expect(ticket.networkName, 'rhg-s9k2m7-ch_squad');
    expect(ticket.privateMode, isTrue);
    expect(ticket.kcpProxy, isTrue);
    expect(ticket.mtu, 1380);
    expect(ticket.toJson()['keyRevision'], 4);
  });

  test('MessageModel parses pinned flag and attachments list', () {
    final msg = MessageModel.fromJson({
      'id': 'm-1',
      'channelId': 'ch-1',
      'authorId': 'u-1',
      'authorDisplayName': 'Kaito',
      'content': 'screenshot attached',
      'createdAt': '2026-12-22T15:00:00Z',
      'pinned': true,
      'attachments': [
        {
          'id': 'att-1',
          'channelId': 'ch-1',
          'uploaderId': 'u-1',
          'filename': 'map.png',
          'contentType': 'image/png',
          'size': 2048,
          'isImage': true,
          'url': '/api/v1/attachments/att-1',
          'createdAt': '2026-12-22T15:00:00Z',
        },
      ],
    });

    expect(msg.pinned, isTrue);
    expect(msg.attachments, hasLength(1));
    expect(msg.attachments.first.filename, 'map.png');
    expect(msg.attachments.first.isImage, isTrue);
    expect(msg.toJson()['pinned'], isTrue);
  });

  test('JoinChannelResponse parses SFU credentials and optional MeshTicket', () {
    final resp = JoinChannelResponse.fromJson({
      'channelId': 'ch-squad',
      'initialTransport': 'p2p_direct',
      'reason': 'auto_p2p',
      'rtc': {
        'url': 'builtin://pion',
        'token': 'tok-123',
        'roomName': 'room-ch-squad',
        'expiresAt': '2026-12-22T16:00:00Z',
      },
      'meshTicket': {
        'version': 1,
        'networkName': 'rhg-1-ch-squad',
        'networkSecret': 'sec',
        'keyRevision': 2,
        'bootstrapPeers': ['udp://127.0.0.1:11010'],
        'virtualIpv4': '10.144.20.5/24',
        'audioPort': 21000,
        'relayOnly': false,
        'privateMode': true,
        'expiresAt': '2026-12-22T16:00:00Z',
      },
    });

    expect(resp.initialTransport, ActiveTransport.p2pDirect);
    expect(resp.rtc.roomName, 'room-ch-squad');
    expect(resp.meshTicket?.virtualIpv4, '10.144.20.5/24');
    expect(resp.meshTicket?.audioPort, 21000);
  });

  test('SavedInstance and VoiceMemberState roundtrip cleanly', () {
    const inst = SavedInstance(
      url: 'https://voice.example.com',
      name: 'Home Server',
      username: 'kaito',
      refreshToken: 'rt-1',
    );
    final decodedInst = SavedInstance.fromJson(inst.toJson());
    expect(decodedInst.url, inst.url);
    expect(decodedInst.username, 'kaito');
    expect(decodedInst.refreshToken, 'rt-1');

    const member = VoiceMemberState(
      userId: 'u-1',
      displayName: 'Mika',
      muted: true,
      deafened: false,
      activeTransport: ActiveTransport.p2pRelayed,
      rttMs: 32,
    );
    final decodedMember = VoiceMemberState.fromJson(member.toJson());
    expect(decodedMember.muted, isTrue);
    expect(decodedMember.deafened, isFalse);
    expect(decodedMember.activeTransport, ActiveTransport.p2pRelayed);
    expect(decodedMember.rttMs, 32);
  });

  test('Transport enum parsers handle defaults and wire conversion', () {
    expect(parseTransportMode('p2p'), TransportMode.p2p);
    expect(parseTransportMode('server'), TransportMode.server);
    expect(parseTransportMode('unknown'), TransportMode.auto);
    expect(parseActiveTransport('p2p_direct'), ActiveTransport.p2pDirect);
    expect(parseActiveTransport('p2p_relayed'), ActiveTransport.p2pRelayed);
    expect(parseActiveTransport(null), ActiveTransport.sfu);
    expect(activeTransportToWire(ActiveTransport.p2pDirect), 'p2p_direct');
  });
}
