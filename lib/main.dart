import 'dart:async';

import 'package:flutter/material.dart';

import 'core/app_controller.dart';
import 'screens/channels_screen.dart';
import 'screens/chat_screen.dart';
import 'screens/game_lan_screen.dart';
import 'screens/login_screen.dart';
import 'screens/settings_screen.dart';
import 'screens/voice_call_screen.dart';
import 'theme/app_theme.dart';
import 'widgets/rush_widgets.dart';

void main() {
  runApp(const RushHushApp());
}

class RushHushApp extends StatefulWidget {
  const RushHushApp({super.key, this.controller});

  final AppController? controller;

  @override
  State<RushHushApp> createState() => _RushHushAppState();
}

class _RushHushAppState extends State<RushHushApp> {
  late final AppController _controller;
  late final bool _ownsController;

  @override
  void initState() {
    super.initState();
    _ownsController = widget.controller == null;
    _controller = widget.controller ?? AppController();
    unawaited(_controller.init());
  }

  @override
  void dispose() {
    if (_ownsController) {
      _controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'RushHush',
      theme: buildRushTheme(),
      debugShowCheckedModeBanner: false,
      home: ListenableBuilder(
        listenable: _controller,
        builder: (context, _) {
          if (!_controller.isAuthenticated) {
            return LoginScreen(controller: _controller);
          }
          return _MobileShell(controller: _controller);
        },
      ),
    );
  }
}

class _MobileShell extends StatefulWidget {
  const _MobileShell({required this.controller});

  final AppController controller;

  @override
  State<_MobileShell> createState() => _MobileShellState();
}

class _MobileShellState extends State<_MobileShell> {
  int _tab = 0;

  void _openVoiceCall() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => VoiceCallScreen(controller: widget.controller),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final activeVoice = c.activeVoiceChannel;

    final body = switch (_tab) {
      0 => ChannelsScreen(
        controller: c,
        onOpenVoiceCall: _openVoiceCall,
        onOpenTextChannel: () => setState(() => _tab = 1),
      ),
      1 => ChatScreen(controller: c),
      2 => GameLanScreen(controller: c),
      _ => SettingsScreen(controller: c),
    };

    return Scaffold(
      backgroundColor: RushColors.bgCanvas,
      body: SafeArea(child: body),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (activeVoice != null)
              MiniVoiceBar(
                channelName: activeVoice.name,
                transport: c.activeTransport,
                rttMs: c.rttMs,
                muted: c.muted,
                deafened: c.deafened,
                onEnter: _openVoiceCall,
                onHangup: c.leaveVoiceChannel,
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 10),
              child: Container(
                height: 58,
                decoration: BoxDecoration(
                  color: RushColors.bgInput,
                  borderRadius: BorderRadius.circular(29),
                  border: Border.all(color: RushColors.borderSubtle),
                ),
                child: Row(
                  children: [
                    _navItem(
                      0,
                      Icons.volume_up_rounded,
                      '频道',
                      RushColors.brandText,
                    ),
                    _navItem(
                      1,
                      Icons.chat_bubble_outline_rounded,
                      '聊天',
                      RushColors.accentSfu,
                    ),
                    _navItem(
                      2,
                      Icons.sports_esports_outlined,
                      '联机',
                      RushColors.statusP2p,
                    ),
                    _navItem(
                      3,
                      Icons.settings_outlined,
                      '设置',
                      RushColors.accentSfu,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _navItem(int index, IconData icon, String label, Color accent) {
    final selected = _tab == index;
    return Expanded(
      child: InkWell(
        key: Key('nav-tab-$index'),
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
}
