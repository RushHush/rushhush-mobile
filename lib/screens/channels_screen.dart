import 'package:flutter/material.dart';

import '../core/app_controller.dart';
import '../core/protocol.dart';
import '../core/ws_client.dart';
import '../theme/app_theme.dart';
import '../widgets/rush_widgets.dart';

class ChannelsScreen extends StatelessWidget {
  const ChannelsScreen({
    super.key,
    required this.controller,
    required this.onOpenVoiceCall,
    required this.onOpenTextChannel,
  });

  final AppController controller;
  final VoidCallback onOpenVoiceCall;
  final VoidCallback onOpenTextChannel;

  Future<String?> _promptPassword(BuildContext context, String channelName) {
    final textCtrl = TextEditingController();
    return showDialog<String>(
      context: context,
      builder:
          (ctx) => AlertDialog(
            backgroundColor: RushColors.bgPanel,
            title: Text('进入「$channelName」', style: const TextStyle(fontSize: 16)),
            content: TextField(
              controller: textCtrl,
              obscureText: true,
              decoration: InputDecoration(
                hintText: '请输入频道密码',
                filled: true,
                fillColor: RushColors.bgInput,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(color: RushColors.borderSubtle),
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: const Text('取消', style: TextStyle(color: RushColors.textMuted)),
              ),
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(textCtrl.text),
                child: const Text('加入', style: TextStyle(color: RushColors.brandText)),
              ),
            ],
          ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final info = c.serverInfo;
    final voiceChannels = c.voiceChannels;
    final textChannels = c.textChannels;

    final (statusLabel, statusColor) = switch ((c.isDemoMode, c.wsState)) {
      (true, _) => ('演示模式 · 离线', RushColors.statusRelay),
      (false, WsConnectionState.connected) => ('信令已连接', RushColors.statusP2p),
      (false, WsConnectionState.reconnecting) => ('重连中...', RushColors.statusRelay),
      (false, WsConnectionState.connecting) => ('连接中...', RushColors.accentSfu),
      _ => ('离线', RushColors.statusDanger),
    };

    return RefreshIndicator(
      color: RushColors.brandText,
      backgroundColor: RushColors.bgPanel,
      onRefresh: c.refreshChannels,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
        children: [
          // Header
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: RushColors.brandFill,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.graphic_eq_rounded,
                  color: RushColors.textPrimary,
                  size: 22,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      info?.name ?? 'RushHush',
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w700,
                        color: RushColors.textPrimary,
                      ),
                    ),
                    Text(
                      c.serverUrl,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11,
                        color: RushColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              RushPill(label: statusLabel, color: statusColor),
            ],
          ),

          if (c.noticeMessage != null) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: RushColors.bgRecessed,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: RushColors.borderSubtle),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.info_outline,
                    size: 15,
                    color: RushColors.statusRelay,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      c.noticeMessage!,
                      style: const TextStyle(
                        fontSize: 11,
                        color: RushColors.textSecondary,
                      ),
                    ),
                  ),
                  InkWell(
                    onTap: c.clearNotice,
                    child: const Icon(
                      Icons.close,
                      size: 14,
                      color: RushColors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
          ],

          const SizedBox(height: 16),
          const _SectionTitle(label: '语音频道', icon: Icons.volume_up_rounded),
          const SizedBox(height: 8),

          if (voiceChannels.isEmpty)
            const _EmptyHint('暂无语音频道')
          else
            for (final ch in voiceChannels)
              _buildVoiceChannelCard(context, c, ch),

          const SizedBox(height: 16),
          const _SectionTitle(label: '文字频道', icon: Icons.tag_rounded),
          const SizedBox(height: 8),

          if (textChannels.isEmpty)
            const _EmptyHint('暂无文字频道')
          else
            for (final ch in textChannels) _buildTextChannelTile(c, ch),
        ],
      ),
    );
  }

  Widget _buildVoiceChannelCard(
    BuildContext context,
    AppController c,
    ChannelModel ch,
  ) {
    final members = c.membersInChannel(ch.id);
    final isJoined = c.activeVoiceChannelId == ch.id;
    final limitText =
        ch.userLimit > 0 ? '${members.length} / ${ch.userLimit} 人' : '${members.length} 人';
    final badgeColor = switch (ch.transportMode) {
      TransportMode.server => RushColors.accentSfu,
      TransportMode.p2p => RushColors.statusP2p,
      TransportMode.auto =>
        isJoined ? transportColor(c.activeTransport) : RushColors.statusP2p,
    };
    final badgeText =
        isJoined
            ? (c.rttMs != null
                ? '${transportLabel(c.activeTransport)} ${c.rttMs}ms'
                : transportLabel(c.activeTransport))
            : transportModeLabel(ch.transportMode);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: isJoined ? RushColors.bgSurface : RushColors.bgPanel,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color:
              isJoined
                  ? RushColors.brandText.withValues(alpha: 0.45)
                  : RushColors.borderSubtle,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () async {
          if (isJoined) {
            onOpenVoiceCall();
            return;
          }
          String? pwd;
          if (ch.hasPassword) {
            pwd = await _promptPassword(context, ch.name);
            if (pwd == null) return;
          }
          final ok = await c.joinVoiceChannel(ch.id, password: pwd);
          if (ok && context.mounted) {
            onOpenVoiceCall();
          }
        },
        child: Padding(
          padding: const EdgeInsets.all(13),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    ch.hasPassword
                        ? Icons.lock_outline_rounded
                        : Icons.volume_up_rounded,
                    size: 18,
                    color:
                        isJoined ? RushColors.brandText : RushColors.textSecondary,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          ch.name,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color:
                                isJoined
                                    ? RushColors.textPrimary
                                    : RushColors.textSecondary,
                          ),
                        ),
                        Text(
                          limitText,
                          style: const TextStyle(
                            fontSize: 11,
                            color: RushColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  RushPill(label: badgeText, color: badgeColor),
                ],
              ),
              if (members.isNotEmpty) ...[
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    for (final m in members.take(6))
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          DoubleRingAvatar(
                            name: m.displayName,
                            size: 22,
                            speaking: c.isSpeaking(ch.id, m.userId),
                            muted: m.muted || m.serverMuted,
                            deafened: m.deafened,
                            gapColor:
                                isJoined
                                    ? RushColors.bgSurface
                                    : RushColors.bgPanel,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            m.displayName,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight:
                                  c.isSpeaking(ch.id, m.userId)
                                      ? FontWeight.w600
                                      : FontWeight.w400,
                              color:
                                  c.isSpeaking(ch.id, m.userId)
                                      ? RushColors.textPrimary
                                      : RushColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTextChannelTile(AppController c, ChannelModel ch) {
    final selected = c.activeTextChannelId == ch.id;
    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      decoration: BoxDecoration(
        color:
            selected
                ? Colors.white.withValues(alpha: 0.08)
                : RushColors.bgPanel,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: selected ? RushColors.borderStrong : RushColors.borderSubtle,
        ),
      ),
      child: ListTile(
        dense: true,
        leading: const Icon(
          Icons.tag_rounded,
          size: 18,
          color: RushColors.textMuted,
        ),
        title: Text(
          ch.name,
          style: TextStyle(
            fontSize: 14,
            fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
            color:
                selected ? RushColors.textPrimary : RushColors.textSecondary,
          ),
        ),
        trailing: const Icon(
          Icons.chevron_right_rounded,
          size: 18,
          color: RushColors.textMuted,
        ),
        onTap: () {
          c.selectTextChannel(ch.id);
          onOpenTextChannel();
        },
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.label, required this.icon});

  final String label;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 14, color: RushColors.textMuted),
        const SizedBox(width: 6),
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: RushColors.textMuted,
          ),
        ),
      ],
    );
  }
}

class _EmptyHint extends StatelessWidget {
  const _EmptyHint(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: RushColors.bgRecessed,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        text,
        style: const TextStyle(fontSize: 12, color: RushColors.textMuted),
      ),
    );
  }
}
