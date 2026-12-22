import 'package:flutter/material.dart';

import '../core/app_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/rush_widgets.dart';

class GameLanScreen extends StatelessWidget {
  const GameLanScreen({super.key, required this.controller});

  final AppController controller;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final ticket = c.activeMeshTicket;
    final ipv4 = ticket?.virtualIpv4.split('/').first ?? '10.144.20.8';

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              '游戏联机 (EasyTier)',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
            ),
            RushPill(
              label: c.lanEnabled ? 'VPN 已开启' : '未开启',
              color:
                  c.lanEnabled ? RushColors.statusP2p : RushColors.textMuted,
            ),
          ],
        ),
        const SizedBox(height: 14),

        // Virtual IP hero card
        Container(
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            color: c.lanEnabled ? RushColors.statusP2pSoft : RushColors.bgPanel,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color:
                  c.lanEnabled
                      ? RushColors.statusP2p
                      : RushColors.borderSubtle,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        '虚拟局域网地址',
                        style: TextStyle(
                          fontSize: 11,
                          color: RushColors.textMuted,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        ipv4,
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                          color:
                              c.lanEnabled
                                  ? RushColors.statusP2p
                                  : RushColors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                  Switch(
                    key: const Key('game-lan-switch'),
                    activeColor: RushColors.statusP2p,
                    value: c.lanEnabled,
                    onChanged: c.toggleGameLan,
                  ),
                ],
              ),
              const SizedBox(height: 8),
              const Text(
                'Android 使用 VpnService；iOS 使用 NEPacketTunnelProvider。\n网络默认与当前语音频道隔离对齐。',
                style: TextStyle(fontSize: 11, color: RushColors.textSecondary),
              ),
              if (ticket != null) ...[
                const SizedBox(height: 10),
                const Divider(color: RushColors.lineDivider),
                Text(
                  '网络名：${ticket.networkName} (rev ${ticket.keyRevision}) · MTU ${ticket.mtu}',
                  style: const TextStyle(
                    fontSize: 10,
                    color: RushColors.textMuted,
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 12),

        // Dynamic library status card
        Container(
          padding: const EdgeInsets.all(13),
          decoration: BoxDecoration(
            color: RushColors.bgPanel,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: RushColors.borderSubtle),
          ),
          child: Row(
            children: [
              Icon(
                c.ffi.isLibraryLoaded
                    ? Icons.check_circle_outline_rounded
                    : Icons.extension_outlined,
                color:
                    c.ffi.isLibraryLoaded
                        ? RushColors.statusP2p
                        : RushColors.statusRelay,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      c.ffi.isLibraryLoaded
                          ? 'EasyTier 动态库已加载'
                          : '待置入 EasyTier 动态库',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const Text(
                      'libeasytier_ffi.so / EasyTier.framework (LGPL-3.0 动态链接)',
                      style: TextStyle(
                        fontSize: 10,
                        color: RushColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              RushPill(
                label: c.ffi.isLibraryLoaded ? '已就绪' : 'Stub 模式',
                color:
                    c.ffi.isLibraryLoaded
                        ? RushColors.statusP2p
                        : RushColors.statusRelay,
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // Tuning toggles
        Container(
          decoration: BoxDecoration(
            color: RushColors.bgPanel,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: RushColors.borderSubtle),
          ),
          child: Column(
            children: [
              SwitchListTile(
                activeColor: RushColors.brandText,
                value: c.kcpProxy,
                title: const Text(
                  '启用 KCP 弱网加速',
                  style: TextStyle(fontSize: 14),
                ),
                subtitle: const Text(
                  '蜂窝移动网下降低游戏抖动',
                  style: TextStyle(fontSize: 11, color: RushColors.textMuted),
                ),
                onChanged: c.setKcpProxy,
              ),
              const Divider(height: 1, color: RushColors.lineDivider),
              SwitchListTile(
                activeColor: RushColors.brandText,
                value: c.privacyRelayOnly,
                title: const Text(
                  '仅中继（隐藏公网 IP）',
                  style: TextStyle(fontSize: 14),
                ),
                subtitle: const Text(
                  '同步应用于语音与联机票据',
                  style: TextStyle(fontSize: 11, color: RushColors.textMuted),
                ),
                onChanged: c.setPrivacyRelayOnly,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
