import 'dart:ffi';
import 'dart:io';

import 'protocol.dart';

/// Dynamic-library bridge for EasyTier (LGPL-3.0 compliant dynamic linking):
/// - Android: `android/app/src/main/jniLibs/<abi>/libeasytier_ffi.so`
/// - iOS: `ios/Frameworks/EasyTier.framework/EasyTier`
class EasyTierFfiBridge {
  DynamicLibrary? _lib;
  bool _running = false;
  MeshTicket? _activeTicket;

  bool get isLibraryLoaded => _lib != null;
  bool get isRunning => _running;
  MeshTicket? get activeTicket => _activeTicket;

  /// Attempts to open the bundled dynamic library; returns false cleanly when
  /// running on a dev host before native cross-compilation artifacts are placed.
  bool tryLoad() {
    if (_lib != null) return true;
    try {
      if (Platform.isAndroid) {
        _lib = DynamicLibrary.open('libeasytier_ffi.so');
      } else if (Platform.isIOS) {
        _lib = DynamicLibrary.open('EasyTier.framework/EasyTier');
      } else {
        return false;
      }
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Starts EasyTier in userspace (`no-tun`) mode for voice P2P or
  /// VPN TUN mode (`VpnService` / `NEPacketTunnelProvider`) for Game LAN.
  Future<void> start(MeshTicket ticket, {required bool enableTun}) async {
    _activeTicket = ticket;
    _running = tryLoad();
    // Phase 3 native step: invoke C ABI entrypoint `easytier_start_instance(jsonConfig)`
    // after Android VpnService / iOS NEPacketTunnelProvider grants permission when enableTun=true.
  }

  Future<void> stop() async {
    _running = false;
    _activeTicket = null;
  }
}
