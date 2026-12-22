import 'package:flutter/material.dart';

import '../core/app_controller.dart';
import '../core/protocol.dart';
import '../theme/app_theme.dart';
import '../widgets/rush_widgets.dart';

/// Voice channel in-call screen matching RushHush Mobile design spec:
/// - 2x2 member grid with double-ring speaking/muted avatars
/// - Opus / keepalive / transport status bar with 3-bar signal indicator
/// - Privacy relay-only switch (`voice.request_transport`)
/// - 4 bottom round buttons:
///   1. Independent Mute Mic (ONLY toggles `muted`)
///   2. Independent Deafen Speaker (ONLY toggles `deafened`)
///   3. Audio Route Switch
///   4. `#D83C3F` Hangup
class VoiceCallScreen extends StatelessWidget {
  const VoiceCallScreen({super.key, required this.controller});

  final AppController controller;

  static const _routes = [
    'AirPods Pro (蓝牙 HFP)',
    '手机扬声器',
    '听筒',
    '有线耳机',
  ];

  void _showRoutePicker(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: RushColors.bgPanel,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder:
          (ctx) => SafeArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Padding(
                  padding: EdgeInsets.fromLTRB(18, 16, 18, 8),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      '选择音频路由',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
                for (final route in _routes)
                  ListTile(
                    leading: Icon(
                      route.contains('蓝牙')
                          ? Icons.bluetooth_audio_rounded
                          : route.contains('扬声器')
                          ? Icons.volume_up_rounded
                          : route.contains('听筒')
                          ? Icons.phone_in_talk_rounded
                          : Icons.headset_rounded,
                      color:
                          controller.audioRoute == route
                              ? RushColors.brandText
                              : RushColors.textMuted,
                    ),
                    title: Text(route),
                    trailing:
                        controller.audioRoute == route
                            ? const Icon(
                              Icons.check_rounded,
                              color: RushColors.brandText,
                            )
                            : null,
                    onTap: () {
                      controller.setAudioRoute(route);
                      Navigator.of(ctx).pop();
                    },
                  ),
                const SizedBox(height: 8),
              ],
            ),
          ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final c = controller;
        final channel = c.activeVoiceChannel;
        final members = c.activeVoiceMembers;
        final color = transportColor(c.activeTransport);

        return Scaffold(
          backgroundColor: RushColors.bgCanvas,
          appBar: AppBar(
            backgroundColor: RushColors.bgRail,
            elevation: 0,
            leading: IconButton(
              icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 28),
              onPressed: () => Navigator.of(context).pop(),
            ),
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  channel?.name ?? '语音频道',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  '${members.length} 人在线 · ${c.audioRoute}',
                  style: const TextStyle(
                    fontSize: 11,
                    color: RushColors.textMuted,
                  ),
                ),
              ],
            ),
            actions: [
              Padding(
                padding: const EdgeInsets.only(right: 14),
                child: Center(
                  child: RushPill(
                    label:
                        c.rttMs != null
                            ? '${transportLabel(c.activeTransport)} ${c.rttMs}ms'
                            : transportLabel(c.activeTransport),
                    color: color,
                    softColor: transportSoftColor(c.activeTransport),
                  ),
                ),
              ),
            ],
          ),
          body: SafeArea(
            child: Column(
              children: [
                // Opus / keepalive status strip
                Container(
                  margin: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 9,
                  ),
                  decoration: BoxDecoration(
                    color: RushColors.bgRecessed,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: RushColors.borderSubtle),
                  ),
                  child: Row(
                    children: [
                      SignalBars(rttMs: c.rttMs, activeColor: color),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Opus 48kHz · ${c.bgKeepAlive ? "后台保活已开" : "保活关闭"}${c.callKit ? " · CallKit" : ""}',
                          style: const TextStyle(
                            fontSize: 11,
                            color: RushColors.textSecondary,
                          ),
                        ),
                      ),
                      if (c.muted)
                        const Padding(
                          padding: EdgeInsets.only(left: 4),
                          child: RushPill(
                            label: '已静音',
                            color: RushColors.statusDanger,
                          ),
                        ),
                      if (c.deafened)
                        const Padding(
                          padding: EdgeInsets.only(left: 4),
                          child: RushPill(
                            label: '已闭麦',
                            color: RushColors.statusDanger,
                          ),
                        ),
                    ],
                  ),
                ),

                // 2x2 Member grid
                Expanded(
                  child:
                      members.isEmpty
                          ? const Center(
                            child: Text(
                              '等待其他成员加入频道...',
                              style: TextStyle(color: RushColors.textMuted),
                            ),
                          )
                          : GridView.builder(
                            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                            gridDelegate:
                                const SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: 2,
                                  mainAxisSpacing: 12,
                                  crossAxisSpacing: 12,
                                  childAspectRatio: 0.98,
                                ),
                            itemCount: members.length,
                            itemBuilder: (context, index) {
                              final m = members[index];
                              final speaking =
                                  channel != null &&
                                  c.isSpeaking(channel.id, m.userId);
                              return _MemberTile(
                                member: m,
                                speaking: speaking,
                                isSelf: c.me?.id == m.userId,
                              );
                            },
                          ),
                ),

                // Privacy mode switch
                Container(
                  margin: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: RushColors.bgPanel,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: RushColors.borderSubtle),
                  ),
                  child: SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    dense: true,
                    activeColor: RushColors.brandText,
                    title: const Text(
                      '隐私模式（仅中继，隐藏公网 IP）',
                      style: TextStyle(fontSize: 13),
                    ),
                    subtitle: Text(
                      c.privacyRelayOnly
                          ? '已切换为中继传输，不暴露虚拟直连地址'
                          : '允许 EasyTier 低延迟 P2P 直连',
                      style: const TextStyle(
                        fontSize: 10,
                        color: RushColors.textMuted,
                      ),
                    ),
                    value: c.privacyRelayOnly,
                    onChanged: c.setPrivacyRelayOnly,
                  ),
                ),

                // Bottom 4 round control buttons
                Container(
                  padding: const EdgeInsets.fromLTRB(18, 14, 18, 22),
                  decoration: const BoxDecoration(
                    color: RushColors.bgInput,
                    border: Border(
                      top: BorderSide(color: RushColors.lineDivider),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      _RoundControlButton(
                        key: const Key('voice-mute-btn'),
                        icon:
                            c.muted
                                ? Icons.mic_off_rounded
                                : Icons.mic_rounded,
                        label: c.muted ? '取消静音' : '静音',
                        fgColor:
                            c.muted
                                ? RushColors.statusDanger
                                : RushColors.brandText,
                        bgColor:
                            c.muted
                                ? RushColors.statusDangerSoft
                                : RushColors.statusP2pSoft,
                        borderColor:
                            c.muted
                                ? RushColors.statusDanger
                                : RushColors.brandText.withValues(alpha: 0.4),
                        onTap: c.toggleMute,
                      ),
                      _RoundControlButton(
                        key: const Key('voice-deafen-btn'),
                        icon:
                            c.deafened
                                ? Icons.volume_off_rounded
                                : Icons.volume_up_rounded,
                        label: c.deafened ? '恢复听筒' : '禁用扬声器',
                        fgColor:
                            c.deafened
                                ? RushColors.statusDanger
                                : RushColors.textSecondary,
                        bgColor:
                            c.deafened
                                ? RushColors.statusDangerSoft
                                : RushColors.bgSurface,
                        borderColor:
                            c.deafened
                                ? RushColors.statusDanger
                                : RushColors.borderStrong,
                        onTap: c.toggleDeafen,
                      ),
                      _RoundControlButton(
                        key: const Key('voice-route-btn'),
                        icon: Icons.bluetooth_audio_rounded,
                        label: '音频路由',
                        fgColor: RushColors.accentSfu,
                        bgColor: RushColors.accentSfuSoft,
                        borderColor: RushColors.accentSfu.withValues(
                          alpha: 0.4,
                        ),
                        onTap: () => _showRoutePicker(context),
                      ),
                      _RoundControlButton(
                        key: const Key('voice-hangup-btn'),
                        icon: Icons.call_end_rounded,
                        label: '挂断',
                        fgColor: RushColors.textPrimary,
                        bgColor: RushColors.statusDangerFill,
                        borderColor: RushColors.statusDangerFill,
                        onTap: () async {
                          await c.leaveVoiceChannel();
                          if (context.mounted) Navigator.of(context).pop();
                        },
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _MemberTile extends StatelessWidget {
  const _MemberTile({
    required this.member,
    required this.speaking,
    required this.isSelf,
  });

  final VoiceMemberState member;
  final bool speaking;
  final bool isSelf;

  @override
  Widget build(BuildContext context) {
    final tColor = transportColor(member.activeTransport);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: RushColors.bgPanel,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color:
              speaking
                  ? RushColors.brandText.withValues(alpha: 0.7)
                  : RushColors.borderSubtle,
        ),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          DoubleRingAvatar(
            name: member.displayName,
            size: 58,
            speaking: speaking,
            muted: member.muted || member.serverMuted,
            deafened: member.deafened,
            gapColor: RushColors.bgPanel,
          ),
          const SizedBox(height: 10),
          Text(
            isSelf ? '${member.displayName} (我)' : member.displayName,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 13,
              fontWeight: speaking ? FontWeight.w700 : FontWeight.w500,
              color:
                  speaking ? RushColors.textPrimary : RushColors.textSecondary,
            ),
          ),
          const SizedBox(height: 4),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              SignalBars(rttMs: member.rttMs, activeColor: tColor),
              const SizedBox(width: 6),
              Text(
                member.rttMs != null
                    ? '${member.rttMs}ms'
                    : transportLabel(member.activeTransport),
                style: TextStyle(fontSize: 10, color: tColor),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _RoundControlButton extends StatelessWidget {
  const _RoundControlButton({
    super.key,
    required this.icon,
    required this.label,
    required this.fgColor,
    required this.bgColor,
    required this.borderColor,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color fgColor;
  final Color bgColor;
  final Color borderColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        InkWell(
          onTap: onTap,
          customBorder: const CircleBorder(),
          child: Container(
            width: 54,
            height: 54,
            decoration: BoxDecoration(
              color: bgColor,
              shape: BoxShape.circle,
              border: Border.all(color: borderColor, width: 1.2),
            ),
            child: Icon(icon, color: fgColor, size: 24),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          label,
          style: const TextStyle(fontSize: 10, color: RushColors.textSecondary),
        ),
      ],
    );
  }
}
