import 'package:flutter/material.dart';

import 'core/easytier_ffi.dart';
import 'core/protocol.dart';
import 'theme/app_theme.dart';

void main() {
  runApp(const RushHushApp());
}

class RushHushApp extends StatelessWidget {
  const RushHushApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'RushHush',
      theme: buildRushTheme(),
      debugShowCheckedModeBanner: false,
      home: const _MobileShell(),
    );
  }
}

class _MobileShell extends StatefulWidget {
  const _MobileShell();

  @override
  State<_MobileShell> createState() => _MobileShellState();
}

class _MobileShellState extends State<_MobileShell> {
  int _tab = 0;
  bool _privacyRelayOnly = false;
  bool _kcpProxy = true;
  bool _lanEnabled = false;
  bool _bgKeepAlive = true;
  bool _callKit = true;
  String _audioRoute = 'AirPods Pro (蓝牙 HFP)';
  final _ffi = EasyTierFfiBridge();

  final _channels = const [
    ('开黑小队', '4 / 6 人', 'P2P 直连 14ms', RushColors.statusP2p),
    ('语音大厅', '8 / 20 人', 'Server SFU', RushColors.accentSfu),
    ('双排私房', '2 / 2 人', 'P2P 直连 11ms', RushColors.statusP2p),
    ('会议演示', '4 / 15 人', 'Server SFU', RushColors.accentSfu),
  ];

  @override
  Widget build(BuildContext context) {
    final body = switch (_tab) {
      0 => _buildChannelsView(),
      1 => _buildChatView(),
      2 => _buildGameLanView(),
      _ => _buildSettingsView(),
    };

    return Scaffold(
      body: SafeArea(child: body),
      bottomNavigationBar: Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
        child: Container(
          height: 58,
          decoration: BoxDecoration(
            color: RushColors.bgSurface,
            borderRadius: BorderRadius.circular(29),
            border: Border.all(color: RushColors.borderStrong),
          ),
          child: Row(
            children: [
              _navItem(0, Icons.volume_up_rounded, '频道', RushColors.accentSfu),
              _navItem(
                1,
                Icons.chat_bubble_outline,
                '聊天',
                RushColors.accentSfu,
              ),
              _navItem(
                2,
                Icons.sports_esports_outlined,
                '联机',
                RushColors.statusP2p,
              ),
              _navItem(3, Icons.settings_outlined, '设置', RushColors.accentSfu),
            ],
          ),
        ),
      ),
    );
  }

  Widget _navItem(int index, IconData icon, String label, Color accent) {
    final selected = _tab == index;
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: () => setState(() => _tab = index),
        child: Container(
          margin: const EdgeInsets.all(5),
          decoration: BoxDecoration(
            color: selected ? accent.withValues(alpha: 0.16) : null,
            borderRadius: BorderRadius.circular(24),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 20,
                color: selected ? accent : RushColors.textMuted,
              ),
              Text(
                label,
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                  color: selected ? accent : RushColors.textMuted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildChannelsView() {
    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 12),
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Kaito Home Voice',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
                ),
                SizedBox(height: 2),
                Text(
                  'voice.rushhush.local · EasyTier 房间隔离',
                  style: TextStyle(fontSize: 11, color: RushColors.textMuted),
                ),
              ],
            ),
            _pill(
              _ffi.isLibraryLoaded ? 'FFI 已加载' : '待置入动态库',
              _ffi.isLibraryLoaded
                  ? RushColors.statusP2p
                  : RushColors.statusRelay,
            ),
          ],
        ),
        const SizedBox(height: 18),
        for (final (name, count, badge, color) in _channels)
          Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: RushColors.bgPanel,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: RushColors.borderSubtle),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      count,
                      style: const TextStyle(
                        fontSize: 11,
                        color: RushColors.textSecondary,
                      ),
                    ),
                  ],
                ),
                _pill(badge, color),
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildChatView() {
    return const Padding(
      padding: EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '# 开黑小队',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
          ),
          SizedBox(height: 14),
          Text(
            '连接自托管实例后，将通过 /ws 信令实时同步伴随文字消息与联机地址卡片。',
            style: TextStyle(color: RushColors.textSecondary, fontSize: 13),
          ),
        ],
      ),
    );
  }

  Widget _buildGameLanView() {
    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 12),
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              '游戏联机 (EasyTier)',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
            ),
            _pill(
              _lanEnabled ? 'VPN 已开启' : '未开启',
              _lanEnabled ? RushColors.statusP2p : RushColors.textMuted,
            ),
          ],
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: _lanEnabled ? RushColors.statusP2pSoft : RushColors.bgPanel,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color:
                  _lanEnabled ? RushColors.statusP2p : RushColors.borderSubtle,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    '10.144.20.8',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: RushColors.statusP2p,
                    ),
                  ),
                  Switch(
                    value: _lanEnabled,
                    onChanged: (v) async {
                      setState(() => _lanEnabled = v);
                      if (v) {
                        await _ffi.start(
                          MeshTicket(
                            version: 1,
                            networkName: 'rhg-s9k2m7-ch_squad',
                            networkSecret: 'pending-from-server',
                            keyRevision: 1,
                            bootstrapPeers: const [
                              'udp://voice.rushhush.local:11010',
                            ],
                            virtualIpv4: '10.144.20.8/24',
                            audioPort: 0,
                            relayOnly: _privacyRelayOnly,
                            privateMode: true,
                            kcpProxy: _kcpProxy,
                            latencyFirst: true,
                            mtu: 1380,
                            subnetProxies: const [],
                            expiresAt: DateTime.now().add(
                              const Duration(hours: 1),
                            ),
                          ),
                          enableTun: true,
                        );
                      } else {
                        await _ffi.stop();
                      }
                    },
                  ),
                ],
              ),
              const Text(
                'Android 使用 VpnService；iOS 使用 NEPacketTunnelProvider。\n网络默认与当前语音频道隔离对齐。',
                style: TextStyle(fontSize: 11, color: RushColors.textSecondary),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        SwitchListTile(
          value: _kcpProxy,
          title: const Text('启用 KCP 弱网加速'),
          subtitle: const Text('蜂窝移动网下降低游戏抖动'),
          onChanged: (v) => setState(() => _kcpProxy = v),
        ),
        SwitchListTile(
          value: _privacyRelayOnly,
          title: const Text('仅中继（隐藏公网 IP）'),
          onChanged: (v) => setState(() => _privacyRelayOnly = v),
        ),
      ],
    );
  }

  Widget _buildSettingsView() {
    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 12),
      children: [
        const Text(
          '音频路由与连接设置',
          style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 12),
        for (final dev in const ['AirPods Pro (蓝牙 HFP)', '手机扬声器', '听筒'])
          ListTile(
            title: Text(dev),
            trailing:
                _audioRoute == dev
                    ? const Icon(Icons.check, color: RushColors.accentSfu)
                    : null,
            onTap: () => setState(() => _audioRoute = dev),
          ),
        const Divider(color: RushColors.borderSubtle),
        SwitchListTile(
          value: _bgKeepAlive,
          title: const Text('Android 前台服务后台保活'),
          onChanged: (v) => setState(() => _bgKeepAlive = v),
        ),
        SwitchListTile(
          value: _callKit,
          title: const Text('iOS CallKit 锁屏通话'),
          onChanged: (v) => setState(() => _callKit = v),
        ),
        const SizedBox(height: 12),
        const Text(
          '内置动态库：libeasytier_ffi.so / EasyTier.framework (LGPL-3.0)',
          style: TextStyle(fontSize: 11, color: RushColors.textMuted),
        ),
      ],
    );
  }

  Widget _pill(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }
}
