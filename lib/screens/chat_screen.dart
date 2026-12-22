import 'package:flutter/material.dart';

import '../core/app_controller.dart';
import '../core/protocol.dart';
import '../theme/app_theme.dart';
import '../widgets/rush_widgets.dart';

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key, required this.controller});

  final AppController controller;

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _inputCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();
  bool _sending = false;

  @override
  void dispose() {
    _inputCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  Future<void> _send(String channelId) async {
    final text = _inputCtrl.text.trim();
    if (text.isEmpty || _sending) return;
    setState(() => _sending = true);
    final ok = await widget.controller.sendMessage(channelId, text);
    if (mounted) {
      setState(() => _sending = false);
      if (ok) {
        _inputCtrl.clear();
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (_scrollCtrl.hasClients) {
            _scrollCtrl.animateTo(
              _scrollCtrl.position.maxScrollExtent,
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOut,
            );
          }
        });
      }
    }
  }

  String _formatTime(DateTime dt) {
    final local = dt.toLocal();
    final h = local.hour.toString().padLeft(2, '0');
    final m = local.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final availableChannels =
        c.textChannels.isNotEmpty ? c.textChannels : c.channels;
    final activeChannel =
        c.activeTextChannel ??
        (availableChannels.isNotEmpty ? availableChannels.first : null);
    final channelId = activeChannel?.id;
    final messages =
        channelId == null ? const <MessageModel>[] : c.messagesInChannel(channelId);
    final pinned =
        channelId == null
            ? const <MessageModel>[]
            : c.pinnedMessagesInChannel(channelId);

    return Column(
      children: [
        // Header with channel switcher
        Container(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
          decoration: const BoxDecoration(
            border: Border(bottom: BorderSide(color: RushColors.lineDivider)),
          ),
          child: Row(
            children: [
              const Icon(Icons.tag_rounded, size: 20, color: RushColors.brandText),
              const SizedBox(width: 6),
              Expanded(
                child:
                    availableChannels.length > 1
                        ? DropdownButtonHideUnderline(
                          child: DropdownButton<String>(
                            value: channelId,
                            dropdownColor: RushColors.bgPanel,
                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                              color: RushColors.textPrimary,
                            ),
                            iconEnabledColor: RushColors.textMuted,
                            items: [
                              for (final ch in availableChannels)
                                DropdownMenuItem(
                                  value: ch.id,
                                  child: Text(ch.name),
                                ),
                            ],
                            onChanged: (id) {
                              if (id != null) c.selectTextChannel(id);
                            },
                          ),
                        )
                        : Text(
                          activeChannel?.name ?? '文字频道',
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
              ),
              if (c.isDemoMode)
                const RushPill(label: '演示消息', color: RushColors.statusRelay),
              if (channelId != null && !c.isDemoMode)
                IconButton(
                  tooltip: '刷新消息',
                  icon: const Icon(
                    Icons.refresh_rounded,
                    size: 18,
                    color: RushColors.textMuted,
                  ),
                  onPressed: () => c.loadMessages(channelId),
                ),
            ],
          ),
        ),

        // Pinned message banner
        if (pinned.isNotEmpty)
          Container(
            key: const Key('pinned-message-banner'),
            margin: const EdgeInsets.fromLTRB(14, 10, 14, 4),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            decoration: BoxDecoration(
              color: RushColors.bgRecessed,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: RushColors.brandText.withValues(alpha: 0.35),
              ),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.push_pin_rounded,
                  size: 15,
                  color: RushColors.brandText,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '置顶消息 (${pinned.length})',
                        style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          color: RushColors.brandText,
                        ),
                      ),
                      Text(
                        pinned.last.content.isNotEmpty
                            ? pinned.last.content
                            : '[附件消息]',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          color: RushColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: '取消置顶',
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                  icon: const Icon(
                    Icons.close_rounded,
                    size: 16,
                    color: RushColors.textMuted,
                  ),
                  onPressed: () => c.togglePinMessage(pinned.last),
                ),
              ],
            ),
          ),

        // Message list
        Expanded(
          child:
              c.loadingMessages && messages.isEmpty
                  ? const Center(
                    child: CircularProgressIndicator(color: RushColors.brandText),
                  )
                  : messages.isEmpty
                  ? Center(
                    child: Text(
                      channelId == null
                          ? '暂无文字频道'
                          : '还没有消息，发送第一条消息开始聊天吧',
                      style: const TextStyle(
                        fontSize: 13,
                        color: RushColors.textMuted,
                      ),
                    ),
                  )
                  : ListView.builder(
                    controller: _scrollCtrl,
                    padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
                    itemCount: messages.length,
                    itemBuilder: (context, index) {
                      final msg = messages[index];
                      final isSelf = c.me?.id == msg.authorId;
                      return _MessageTile(
                        message: msg,
                        isSelf: isSelf,
                        timeText: _formatTime(msg.createdAt),
                        onTogglePin: () => c.togglePinMessage(msg),
                      );
                    },
                  ),
        ),

        // Input box (#1F2225) + green-cyan gradient send button
        Container(
          padding: const EdgeInsets.fromLTRB(14, 8, 14, 10),
          decoration: const BoxDecoration(
            border: Border(top: BorderSide(color: RushColors.lineDivider)),
          ),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  key: const Key('chat-message-input'),
                  controller: _inputCtrl,
                  minLines: 1,
                  maxLines: 3,
                  textInputAction: TextInputAction.send,
                  style: const TextStyle(
                    fontSize: 13,
                    color: RushColors.textPrimary,
                  ),
                  onSubmitted: (_) {
                    if (channelId != null) _send(channelId);
                  },
                  decoration: InputDecoration(
                    hintText:
                        activeChannel != null
                            ? '发送到 #${activeChannel.name}...'
                            : '输入消息...',
                    hintStyle: const TextStyle(
                      color: RushColors.textMuted,
                      fontSize: 13,
                    ),
                    filled: true,
                    fillColor: RushColors.bgInput,
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 11,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(
                        color: RushColors.borderSubtle,
                      ),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(
                        color: RushColors.borderSubtle,
                      ),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(
                        color: RushColors.brandText,
                        width: 1.1,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                width: 68,
                child: RushGradientButton(
                  key: const Key('chat-send-btn'),
                  height: 42,
                  borderRadius: 12,
                  onPressed:
                      channelId == null || _sending
                          ? null
                          : () => _send(channelId),
                  child:
                      _sending
                          ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: RushColors.textPrimary,
                            ),
                          )
                          : const Icon(
                            Icons.send_rounded,
                            size: 18,
                            color: RushColors.textPrimary,
                          ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _MessageTile extends StatelessWidget {
  const _MessageTile({
    required this.message,
    required this.isSelf,
    required this.timeText,
    required this.onTogglePin,
  });

  final MessageModel message;
  final bool isSelf;
  final String timeText;
  final VoidCallback onTogglePin;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color:
            message.pinned
                ? RushColors.statusP2pSoft.withValues(alpha: 0.45)
                : RushColors.bgPanel,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color:
              message.pinned
                  ? RushColors.brandText.withValues(alpha: 0.35)
                  : RushColors.borderSubtle,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          DoubleRingAvatar(
            name: message.authorDisplayName,
            size: 32,
            gapColor: RushColors.bgPanel,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      message.authorDisplayName,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color:
                            isSelf
                                ? RushColors.brandText
                                : RushColors.textPrimary,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      timeText,
                      style: const TextStyle(
                        fontSize: 10,
                        color: RushColors.textMuted,
                      ),
                    ),
                    if (message.pinned) ...[
                      const SizedBox(width: 6),
                      const Icon(
                        Icons.push_pin_rounded,
                        size: 12,
                        color: RushColors.brandText,
                      ),
                    ],
                    const Spacer(),
                    InkWell(
                      onTap: onTogglePin,
                      child: Icon(
                        message.pinned
                            ? Icons.push_pin_rounded
                            : Icons.push_pin_outlined,
                        size: 15,
                        color:
                            message.pinned
                                ? RushColors.brandText
                                : RushColors.textMuted,
                      ),
                    ),
                  ],
                ),
                if (message.content.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  SelectableText(
                    message.content,
                    style: const TextStyle(
                      fontSize: 13,
                      color: RushColors.textSecondary,
                      height: 1.38,
                    ),
                  ),
                ],
                if (message.attachments.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final att in message.attachments)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: RushColors.bgInput,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: RushColors.borderSubtle),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                att.isImage
                                    ? Icons.image_outlined
                                    : Icons.attach_file_rounded,
                                size: 13,
                                color: RushColors.accentSfu,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                att.filename,
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: RushColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
