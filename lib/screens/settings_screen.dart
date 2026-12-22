import 'package:flutter/material.dart';

import '../core/app_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/rush_widgets.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key, required this.controller});

  final AppController controller;

  static const _routes = [
    'AirPods Pro (蓝牙 HFP)',
    '手机扬声器',
    '听筒',
    '有线耳机',
  ];

  @override
  Widget build(BuildContext context) {
    final c = controller;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 18),
      children: [
        const Text(
          '音频路由与隐私设置',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 14),

        // Current account & instance card
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: RushColors.bgPanel,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: RushColors.borderSubtle),
          ),
          child: Row(
            children: [
              DoubleRingAvatar(
                name: c.me?.displayName ?? 'U',
                size: 40,
                gapColor: RushColors.bgPanel,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      c.me?.displayName ?? '未登录',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      '${c.serverInfo?.name ?? "RushHush"} · ${c.serverUrl}',
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11,
                        color: RushColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              RushPill(
                label: c.isDemoMode ? '演示' : (c.me?.role ?? 'member'),
                color:
                    c.isDemoMode
                        ? RushColors.statusRelay
                        : RushColors.accentSfu,
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Audio routes
        const _GroupHeader('音频输出路由'),
        Container(
          decoration: BoxDecoration(
            color: RushColors.bgPanel,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: RushColors.borderSubtle),
          ),
          child: Column(
            children: [
              for (var i = 0; i < _routes.length; i++) ...[
                if (i > 0)
                  const Divider(height: 1, color: RushColors.lineDivider),
                ListTile(
                  dense: true,
                  leading: Icon(
                    _routes[i].contains('蓝牙')
                        ? Icons.bluetooth_audio_rounded
                        : _routes[i].contains('扬声器')
                        ? Icons.volume_up_rounded
                        : _routes[i].contains('听筒')
                        ? Icons.phone_in_talk_rounded
                        : Icons.headset_rounded,
                    size: 19,
                    color:
                        c.audioRoute == _routes[i]
                            ? RushColors.brandText
                            : RushColors.textMuted,
                  ),
                  title: Text(
                    _routes[i],
                    style: const TextStyle(fontSize: 13),
                  ),
                  trailing:
                      c.audioRoute == _routes[i]
                          ? const Icon(
                            Icons.check_rounded,
                            color: RushColors.brandText,
                            size: 18,
                          )
                          : null,
                  onTap: () => c.setAudioRoute(_routes[i]),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Privacy & keepalive
        const _GroupHeader('隐私与后台保活'),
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
                value: c.privacyRelayOnly,
                title: const Text(
                  '隐私模式（仅中继）',
                  style: TextStyle(fontSize: 13),
                ),
                subtitle: const Text(
                  '避免 P2P 直连暴露公网 IP',
                  style: TextStyle(fontSize: 11, color: RushColors.textMuted),
                ),
                onChanged: c.setPrivacyRelayOnly,
              ),
              const Divider(height: 1, color: RushColors.lineDivider),
              SwitchListTile(
                activeColor: RushColors.brandText,
                value: c.kcpProxy,
                title: const Text(
                  '启用 KCP 弱网加速',
                  style: TextStyle(fontSize: 13),
                ),
                onChanged: c.setKcpProxy,
              ),
              const Divider(height: 1, color: RushColors.lineDivider),
              SwitchListTile(
                activeColor: RushColors.brandText,
                value: c.bgKeepAlive,
                title: const Text(
                  'Android 前台服务后台保活',
                  style: TextStyle(fontSize: 13),
                ),
                onChanged: c.setBgKeepAlive,
              ),
              const Divider(height: 1, color: RushColors.lineDivider),
              SwitchListTile(
                activeColor: RushColors.brandText,
                value: c.callKit,
                title: const Text(
                  'iOS CallKit 锁屏通话',
                  style: TextStyle(fontSize: 13),
                ),
                onChanged: c.setCallKit,
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Saved instances
        if (c.savedInstances.isNotEmpty) ...[
          const _GroupHeader('已保存实例切换'),
          Container(
            decoration: BoxDecoration(
              color: RushColors.bgPanel,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: RushColors.borderSubtle),
            ),
            child: Column(
              children: [
                for (var i = 0; i < c.savedInstances.length; i++) ...[
                  if (i > 0)
                    const Divider(height: 1, color: RushColors.lineDivider),
                  ListTile(
                    dense: true,
                    leading: const Icon(
                      Icons.hub_outlined,
                      size: 18,
                      color: RushColors.accentSfu,
                    ),
                    title: Text(
                      c.savedInstances[i].name,
                      style: const TextStyle(fontSize: 13),
                    ),
                    subtitle: Text(
                      c.savedInstances[i].url,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 10,
                        color: RushColors.textMuted,
                      ),
                    ),
                    trailing:
                        c.savedInstances[i].url == c.serverUrl
                            ? const RushPill(
                              label: '当前',
                              color: RushColors.statusP2p,
                            )
                            : TextButton(
                              onPressed:
                                  () => c.tryRefreshLogin(c.savedInstances[i]),
                              child: const Text(
                                '切换',
                                style: TextStyle(
                                  color: RushColors.brandText,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 14),
        ],

        // Switch instance / logout button
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            key: const Key('logout-btn'),
            style: OutlinedButton.styleFrom(
              foregroundColor: RushColors.statusDanger,
              side: const BorderSide(color: RushColors.statusDanger),
              backgroundColor: RushColors.statusDangerSoft,
              padding: const EdgeInsets.symmetric(vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            onPressed: c.logout,
            icon: const Icon(Icons.logout_rounded, size: 18),
            label: Text(c.isDemoMode ? '退出演示并连接实例' : '切换实例 / 登出'),
          ),
        ),
        const SizedBox(height: 12),
        const Text(
          '内置动态库：libeasytier_ffi.so / EasyTier.framework (LGPL-3.0)',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 10, color: RushColors.textMuted),
        ),
      ],
    );
  }
}

class _GroupHeader extends StatelessWidget {
  const _GroupHeader(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 6),
      child: Text(
        label,
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: RushColors.textMuted,
        ),
      ),
    );
  }
}
