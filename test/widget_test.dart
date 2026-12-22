import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rushhush_mobile/core/app_controller.dart';
import 'package:rushhush_mobile/main.dart';

void main() {
  testWidgets('Login screen renders probe and 3 auth tabs', (tester) async {
    final controller = AppController();
    addTearDown(controller.dispose);

    await tester.pumpWidget(RushHushApp(controller: controller));
    await tester.pumpAndSettle();

    expect(find.text('RushHush'), findsOneWidget);
    expect(find.text('探活'), findsOneWidget);
    expect(find.text('访客'), findsOneWidget);
    expect(find.text('账号登录'), findsOneWidget);
    expect(find.text('注册'), findsOneWidget);
    expect(find.byKey(const Key('enter-demo-btn')), findsOneWidget);
  });

  testWidgets('Demo mode navigates through channels, voice call, chat, LAN & settings', (tester) async {
    final controller = AppController();
    addTearDown(controller.dispose);

    await tester.pumpWidget(RushHushApp(controller: controller));
    await tester.pumpAndSettle();

    // Enter offline demo mode
    await tester.ensureVisible(find.byKey(const Key('enter-demo-btn')));
    await tester.tap(find.byKey(const Key('enter-demo-btn')));
    await tester.pumpAndSettle();

    // Channels screen & MiniVoiceBar visible
    expect(find.text('Kaito Home Voice'), findsOneWidget);
    expect(find.text('开黑小队'), findsWidgets);
    expect(find.byKey(const Key('mini-voice-enter')), findsOneWidget);

    // Open VoiceCallScreen and test independent mute / deafen
    await tester.tap(find.byKey(const Key('mini-voice-enter')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('voice-mute-btn')), findsOneWidget);
    expect(find.byKey(const Key('voice-deafen-btn')), findsOneWidget);
    expect(find.byKey(const Key('voice-hangup-btn')), findsOneWidget);

    await tester.tap(find.byKey(const Key('voice-mute-btn')));
    await tester.pumpAndSettle();
    expect(controller.muted, isTrue);
    expect(controller.deafened, isFalse);

    await tester.tap(find.byKey(const Key('voice-deafen-btn')));
    await tester.pumpAndSettle();
    expect(controller.muted, isTrue);
    expect(controller.deafened, isTrue);

    // Go back to shell
    await tester.tap(find.byIcon(Icons.keyboard_arrow_down_rounded));
    await tester.pumpAndSettle();

    // Chat tab with pinned banner & send button
    await tester.tap(find.byKey(const Key('nav-tab-1')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('pinned-message-banner')), findsOneWidget);

    await tester.enterText(find.byKey(const Key('chat-message-input')), '准备开打');
    await tester.tap(find.byKey(const Key('chat-send-btn')));
    await tester.pumpAndSettle();
    expect(find.text('准备开打'), findsOneWidget);

    // Game LAN tab
    await tester.tap(find.byKey(const Key('nav-tab-2')));
    await tester.pumpAndSettle();
    expect(find.text('游戏联机 (EasyTier)'), findsOneWidget);

    // Settings tab
    await tester.tap(find.byKey(const Key('nav-tab-3')));
    await tester.pumpAndSettle();
    expect(find.text('音频路由与隐私设置'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.byKey(const Key('logout-btn')),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.byKey(const Key('logout-btn')), findsOneWidget);
  });
}
