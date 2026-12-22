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
}
