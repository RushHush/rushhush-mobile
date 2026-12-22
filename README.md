# RushHush Mobile

**简体中文** · [English](./README.en.md)

**RushHush** 跨平台移动客户端（iOS / Android），基于 **Flutter（Dart SDK `>=3.4.0 <4.0.0`）** 构建，CI 固定基线为 **Flutter `3.29.3`**。

## 核心功能与架构

- **多实例服务器管理**：支持保存与切换多个自托管 RushHush 实例（`instance_store.dart`）。
- **REST & WebSocket 信令客户端**：完整接入认证、频道列表、消息收发与语音状态信令（`api_client.dart`、`ws_client.dart`）。
- **完整页面流程**：登录页、频道与实例页、语音频道通话页、伴随文字聊天页、游戏局域网联机页与设置页（`lib/screens/`）。
- **双模传输抽象（`transport.dart`）**：统一定义 `TransportAdapter`，规划对接：
  - **SFU 通道**：`livekit_client` / 原生 WebRTC，用于大房间、隐私模式与弱网兜底。
  - **EasyTier P2P 通道（`easytier_ffi.dart`）**：以**动态库**形式加载以满足 LGPL-3.0 合规：
    - Android：`android/app/src/main/jniLibs/<abi>/libeasytier_ffi.so`（JNI / FFI）
    - iOS：`ios/Frameworks/EasyTier.framework`（Swift / C FFI）
- **后续阶段规划（Phase 3）**：Android Foreground Service 后台保活与 iOS CallKit / AVAudioSession 锁屏通话及蓝牙路由恢复。

## 目录结构

```text
lib/
├── main.dart                     # Flutter 应用入口
├── core/
│   ├── api_client.dart           # REST API 客户端
│   ├── app_controller.dart       # 全局应用状态控制
│   ├── easytier_ffi.dart         # EasyTier 动态库 FFI 接口封装
│   ├── instance_store.dart       # 多服务器实例本地持久化
│   ├── protocol.dart             # 对齐 rushhush-docs/specs/ 的 Dart 模型
│   ├── transport.dart            # TransportAdapter 双模传输抽象
│   └── ws_client.dart            # WebSocket 信令客户端
├── screens/
│   ├── channels_screen.dart      # 频道与实例首页
│   ├── chat_screen.dart          # 文字聊天与伴随消息页
│   ├── game_lan_screen.dart      # 游戏局域网联机页
│   ├── login_screen.dart         # 连接与登录页
│   ├── settings_screen.dart      # 音频路由、隐私与设置页
│   └── voice_call_screen.dart    # 语音频道通话中页面
├── theme/
│   └── app_theme.dart            # 对齐 ui-spec.md 的石墨灰主题 Token
└── widgets/
    └── rush_widgets.dart         # 复用 UI 组件
```

## 环境要求与常用命令

- **Dart SDK**：`>=3.4.0 <4.0.0`（推荐使用 **Flutter `3.29.3`** 与 CI 基线一致）

```bash
# 获取依赖
flutter pub get

# 静态代码分析
flutter analyze

# 运行测试
flutter test

# 构建 Android Release APK（补全 android/ 原生工程后）
flutter build apk --release
```

> 若仓库当前仅含跨平台 `lib/`，在目标平台环境可执行 `flutter create .` 补全 `android/` 与 `ios/` 原生工程目录（保留 `lib/` 与 `pubspec.yaml`）。

## GitHub Actions 与 Release

- `.github/workflows/ci.yml`：固定使用 Flutter `3.29.3`，执行严格 `flutter analyze` 与 `flutter test`。
- `.github/workflows/release.yml`：推送 `v*` 标签时打包产物并发布 GitHub Release。

## 生态仓库

[`rushhush-docs`](https://github.com/RushHush/rushhush-docs) · [`rushhush-server`](https://github.com/RushHush/rushhush-server) · [`rushhush-web`](https://github.com/RushHush/rushhush-web) · [`rushhush-desktop`](https://github.com/RushHush/rushhush-desktop) · [`rushhush-mobile`](https://github.com/RushHush/rushhush-mobile) · [`rushhush-website`](https://github.com/RushHush/rushhush-website)

## 规范参考

协议契约与视觉规范详见 [`rushhush-docs`](https://github.com/RushHush/rushhush-docs)。
