import 'package:flutter/material.dart';

import '../core/app_controller.dart';
import '../core/protocol.dart';
import '../theme/app_theme.dart';
import '../widgets/rush_widgets.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, required this.controller});

  final AppController controller;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  late final TextEditingController _urlController;
  final _guestNameController = TextEditingController();
  final _guestInviteController = TextEditingController();
  final _loginUserController = TextEditingController();
  final _loginPassController = TextEditingController();
  final _regUserController = TextEditingController();
  final _regDisplayController = TextEditingController();
  final _regPassController = TextEditingController();
  final _regInviteController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _urlController = TextEditingController(text: widget.controller.serverUrl);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _urlController.dispose();
    _guestNameController.dispose();
    _guestInviteController.dispose();
    _loginUserController.dispose();
    _loginPassController.dispose();
    _regUserController.dispose();
    _regDisplayController.dispose();
    _regPassController.dispose();
    _regInviteController.dispose();
    super.dispose();
  }

  InputDecoration _inputDecoration(String label, {String? hint, IconData? icon}) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      labelStyle: const TextStyle(color: RushColors.textMuted, fontSize: 13),
      hintStyle: const TextStyle(color: RushColors.textMuted, fontSize: 12),
      prefixIcon:
          icon != null
              ? Icon(icon, size: 18, color: RushColors.textMuted)
              : null,
      filled: true,
      fillColor: RushColors.bgInput,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: RushColors.borderSubtle),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: RushColors.borderSubtle),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: RushColors.brandText, width: 1.2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;

    return Scaffold(
      backgroundColor: RushColors.bgCanvas,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(18, 22, 18, 24),
          children: [
            // Brand header
            Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: RushColors.brandFill,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.graphic_eq_rounded,
                    color: RushColors.textPrimary,
                    size: 26,
                  ),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'RushHush',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                          color: RushColors.textPrimary,
                        ),
                      ),
                      Text(
                        '自托管双模语音 · SFU / EasyTier P2P',
                        style: TextStyle(
                          fontSize: 11,
                          color: RushColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                RushPill(
                  label: c.ffi.isLibraryLoaded ? 'FFI 就绪' : 'SFU 模式',
                  color:
                      c.ffi.isLibraryLoaded
                          ? RushColors.statusP2p
                          : RushColors.accentSfu,
                ),
              ],
            ),
            const SizedBox(height: 20),

            // Server address & live probe card
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: RushColors.bgPanel,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: RushColors.borderSubtle),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    '连接自托管实例',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: RushColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          key: const Key('server-url-input'),
                          controller: _urlController,
                          keyboardType: TextInputType.url,
                          style: const TextStyle(
                            fontSize: 13,
                            color: RushColors.textPrimary,
                          ),
                          decoration: _inputDecoration(
                            '服务器地址',
                            hint: 'https://voice.example.com',
                            icon: Icons.dns_outlined,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      SizedBox(
                        height: 44,
                        child: ElevatedButton(
                          key: const Key('probe-server-btn'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: RushColors.bgSurface,
                            foregroundColor: RushColors.textPrimary,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                              side: const BorderSide(
                                color: RushColors.borderStrong,
                              ),
                            ),
                            elevation: 0,
                          ),
                          onPressed:
                              c.isProbing
                                  ? null
                                  : () => c.probeServer(_urlController.text),
                          child:
                              c.isProbing
                                  ? const SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: RushColors.brandText,
                                    ),
                                  )
                                  : const Text('探活'),
                        ),
                      ),
                    ],
                  ),
                  if (c.probedServerInfo != null) ...[
                    const SizedBox(height: 10),
                    _buildProbeSuccessCard(c.probedServerInfo!),
                  ] else if (c.probeError != null) ...[
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: RushColors.statusDangerSoft,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.error_outline,
                            size: 16,
                            color: RushColors.statusDanger,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              c.probeError!,
                              style: const TextStyle(
                                fontSize: 11,
                                color: RushColors.statusDanger,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 14),

            // 3-tab Auth card (访客 / 账号登录 / 注册)
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: RushColors.bgPanel,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: RushColors.borderSubtle),
              ),
              child: Column(
                children: [
                  Container(
                    height: 38,
                    decoration: BoxDecoration(
                      color: RushColors.bgInput,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: TabBar(
                      controller: _tabController,
                      indicatorSize: TabBarIndicatorSize.tab,
                      dividerColor: Colors.transparent,
                      indicator: BoxDecoration(
                        color: RushColors.bgSurface,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      labelColor: RushColors.textPrimary,
                      unselectedLabelColor: RushColors.textMuted,
                      labelStyle: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                      tabs: const [
                        Tab(text: '访客'),
                        Tab(text: '账号登录'),
                        Tab(text: '注册'),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    height: 250,
                    child: TabBarView(
                      controller: _tabController,
                      children: [
                        _buildGuestTab(c),
                        _buildLoginTab(c),
                        _buildRegisterTab(c),
                      ],
                    ),
                  ),
                  if (c.errorMessage != null) ...[
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: RushColors.statusDangerSoft,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.warning_amber_rounded,
                            size: 16,
                            color: RushColors.statusDanger,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              c.errorMessage!,
                              style: const TextStyle(
                                fontSize: 11,
                                color: RushColors.statusDanger,
                              ),
                            ),
                          ),
                          IconButton(
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(),
                            icon: const Icon(
                              Icons.close,
                              size: 14,
                              color: RushColors.statusDanger,
                            ),
                            onPressed: c.clearError,
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 14),

            // Saved instances list
            if (c.savedInstances.isNotEmpty) ...[
              const Padding(
                padding: EdgeInsets.only(left: 4, bottom: 8),
                child: Text(
                  '已保存实例',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: RushColors.textMuted,
                  ),
                ),
              ),
              for (final inst in c.savedInstances)
                Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  decoration: BoxDecoration(
                    color: RushColors.bgPanel,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: RushColors.borderSubtle),
                  ),
                  child: ListTile(
                    dense: true,
                    leading: Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: RushColors.bgRecessed,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(
                        Icons.hub_outlined,
                        size: 18,
                        color: RushColors.brandText,
                      ),
                    ),
                    title: Text(
                      inst.name,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    subtitle: Text(
                      inst.username != null
                          ? '${inst.url} · @${inst.username}'
                          : inst.url,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11,
                        color: RushColors.textMuted,
                      ),
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (inst.refreshToken != null)
                          TextButton(
                            onPressed:
                                c.isBusy
                                    ? null
                                    : () => c.tryRefreshLogin(inst),
                            child: const Text(
                              '直连',
                              style: TextStyle(
                                color: RushColors.brandText,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        IconButton(
                          icon: const Icon(
                            Icons.delete_outline,
                            size: 18,
                            color: RushColors.textMuted,
                          ),
                          onPressed: () => c.removeSavedInstance(inst.url),
                        ),
                      ],
                    ),
                    onTap: () {
                      _urlController.text = inst.url;
                      c.probeServer(inst.url);
                    },
                  ),
                ),
              const SizedBox(height: 8),
            ],

            // Offline demo mode entry
            OutlinedButton.icon(
              key: const Key('enter-demo-btn'),
              style: OutlinedButton.styleFrom(
                foregroundColor: RushColors.textSecondary,
                side: const BorderSide(color: RushColors.borderStrong),
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onPressed: c.enterDemoMode,
              icon: const Icon(Icons.visibility_outlined, size: 17),
              label: const Text(
                '进入离线演示模式（体验完整界面）',
                style: TextStyle(fontSize: 12),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProbeSuccessCard(ServerInfo info) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: RushColors.statusP2pSoft,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: RushColors.brandText.withValues(alpha: 0.3),
        ),
      ),
      child: Row(
        children: [
          const SignalBars(rttMs: 16, activeColor: RushColors.brandText),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${info.name} (v${info.version})',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: RushColors.textPrimary,
                  ),
                ),
                Text(
                  '注册: ${info.registrationMode} · 访客: ${info.allowGuest ? "允许" : "关闭"}',
                  style: const TextStyle(
                    fontSize: 10,
                    color: RushColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          if (info.p2pEnabled)
            const RushPill(label: 'P2P', color: RushColors.statusP2p)
          else
            const RushPill(label: 'SFU', color: RushColors.accentSfu),
        ],
      ),
    );
  }

  Widget _buildGuestTab(AppController c) {
    return Column(
      children: [
        TextField(
          key: const Key('guest-name-input'),
          controller: _guestNameController,
          style: const TextStyle(fontSize: 13),
          decoration: _inputDecoration(
            '临时昵称',
            hint: '例如：小明 / Player1',
            icon: Icons.person_outline,
          ),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _guestInviteController,
          style: const TextStyle(fontSize: 13),
          decoration: _inputDecoration(
            '邀请码（可选）',
            hint: '如实例开启邀请校验则填写',
            icon: Icons.vpn_key_outlined,
          ),
        ),
        const Spacer(),
        RushGradientButton(
          onPressed:
              c.isBusy
                  ? null
                  : () {
                    final name = _guestNameController.text.trim();
                    if (name.isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('请填写临时昵称')),
                      );
                      return;
                    }
                    c.guest(
                      rawUrl: _urlController.text,
                      displayName: name,
                      inviteCode: _guestInviteController.text,
                    );
                  },
          child:
              c.isBusy
                  ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: RushColors.textPrimary,
                    ),
                  )
                  : const Text('以访客身份加入'),
        ),
      ],
    );
  }

  Widget _buildLoginTab(AppController c) {
    return Column(
      children: [
        TextField(
          key: const Key('login-user-input'),
          controller: _loginUserController,
          style: const TextStyle(fontSize: 13),
          decoration: _inputDecoration(
            '用户名',
            icon: Icons.account_circle_outlined,
          ),
        ),
        const SizedBox(height: 10),
        TextField(
          key: const Key('login-pass-input'),
          controller: _loginPassController,
          obscureText: true,
          style: const TextStyle(fontSize: 13),
          decoration: _inputDecoration('密码', icon: Icons.lock_outline),
        ),
        const Spacer(),
        RushGradientButton(
          onPressed:
              c.isBusy
                  ? null
                  : () => c.login(
                    rawUrl: _urlController.text,
                    username: _loginUserController.text,
                    password: _loginPassController.text,
                  ),
          child:
              c.isBusy
                  ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: RushColors.textPrimary,
                    ),
                  )
                  : const Text('登录实例'),
        ),
      ],
    );
  }

  Widget _buildRegisterTab(AppController c) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _regUserController,
                style: const TextStyle(fontSize: 13),
                decoration: _inputDecoration('用户名', icon: Icons.badge_outlined),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: TextField(
                controller: _regDisplayController,
                style: const TextStyle(fontSize: 13),
                decoration: _inputDecoration('昵称'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _regPassController,
          obscureText: true,
          style: const TextStyle(fontSize: 13),
          decoration: _inputDecoration('密码（至少 8 位）', icon: Icons.lock_outline),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _regInviteController,
          style: const TextStyle(fontSize: 13),
          decoration: _inputDecoration('邀请码（按实例策略）', icon: Icons.vpn_key_outlined),
        ),
        const Spacer(),
        RushGradientButton(
          onPressed:
              c.isBusy
                  ? null
                  : () => c.register(
                    rawUrl: _urlController.text,
                    username: _regUserController.text,
                    password: _regPassController.text,
                    displayName:
                        _regDisplayController.text.trim().isEmpty
                            ? _regUserController.text
                            : _regDisplayController.text,
                    inviteCode: _regInviteController.text,
                  ),
          child: const Text('注册并登录'),
        ),
      ],
    );
  }
}
