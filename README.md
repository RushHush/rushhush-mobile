# RushHush Mobile (Flutter)

iOS / Android 跨平台移动客户端（Flutter）。

## 核心架构
- **SFU 通道**：对接 `livekit_client`（Flutter 官方插件），用于大房间、隐私模式与弱网兜底。
- **EasyTier P2P 通道**：以**动态库**形式内置（满足 LGPL-3.0 合规）：
  - Android：`android/app/src/main/jniLibs/<abi>/libeasytier_ffi.so`（JNI / FFI）
  - iOS：`ios/Frameworks/EasyTier.framework`（Swift / C FFI）
- **后台通话体验（Phase 3 重点）**：
  - Android Foreground Service 保持音频与连接不断线
  - iOS CallKit / AVAudioSession 管理锁屏通话、来电打断恢复与蓝牙耳机路由

## 目录结构

```text
lib/
├── main.dart               # Flutter 应用入口骨架
└── core/
    ├── protocol.dart       # 对齐 ../rushhush-docs/specs/ 的 Dart 模型
    └── transport.dart      # TransportAdapter 双模传输抽象接口
```

> 联网环境就绪后可运行 `flutter create .` 补全 `android/` 与 `ios/` 原生工程目录（保留 `lib/`）。
