import 'package:flutter/material.dart';

import '../core/protocol.dart';
import '../theme/app_theme.dart';

/// Shared UI tokens and components matching rushhush-docs/design/ui-spec.md.
abstract final class RushGradients {
  /// Exact `brand-h` gradient from ui-spec.md:
  /// linear-gradient(270deg, #87A96D, #409B72 57.72%, #286E81)
  static const brandHorizontal = LinearGradient(
    begin: Alignment.centerRight,
    end: Alignment.centerLeft,
    stops: [0.0, 0.5772, 1.0],
    colors: [
      Color(0xFF87A96D),
      Color(0xFF409B72),
      Color(0xFF286E81),
    ],
  );
}

String transportLabel(ActiveTransport transport) => switch (transport) {
  ActiveTransport.sfu => 'Server SFU',
  ActiveTransport.p2pDirect => 'P2P 直连',
  ActiveTransport.p2pRelayed => 'EasyTier 中继',
};

Color transportColor(ActiveTransport transport) => switch (transport) {
  ActiveTransport.sfu => RushColors.accentSfu,
  ActiveTransport.p2pDirect => RushColors.statusP2p,
  ActiveTransport.p2pRelayed => RushColors.statusRelay,
};

Color transportSoftColor(ActiveTransport transport) => switch (transport) {
  ActiveTransport.sfu => RushColors.accentSfuSoft,
  ActiveTransport.p2pDirect => RushColors.statusP2pSoft,
  ActiveTransport.p2pRelayed => RushColors.statusRelaySoft,
};

String transportModeLabel(TransportMode mode) => switch (mode) {
  TransportMode.auto => '自动双模',
  TransportMode.server => 'SFU',
  TransportMode.p2p => 'P2P 优先',
};

class RushPill extends StatelessWidget {
  const RushPill({
    super.key,
    required this.label,
    required this.color,
    this.softColor,
    this.icon,
  });

  final String label;
  final Color color;
  final Color? softColor;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: softColor ?? color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 11, color: color),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

/// 3-bar stepped signal indicator (`3.5px` wide, heights `5 / 9 / 13px`).
class SignalBars extends StatelessWidget {
  const SignalBars({
    super.key,
    this.rttMs,
    this.activeColor = RushColors.brandText,
  });

  final int? rttMs;
  final Color activeColor;

  @override
  Widget build(BuildContext context) {
    final int bars;
    final Color color;
    final ms = rttMs ?? 18;
    if (ms <= 45) {
      bars = 3;
      color = activeColor;
    } else if (ms <= 110) {
      bars = 2;
      color = RushColors.statusRelay;
    } else {
      bars = 1;
      color = RushColors.statusDanger;
    }

    const heights = [5.0, 9.0, 13.0];
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        for (var i = 0; i < 3; i++) ...[
          if (i > 0) const SizedBox(width: 2),
          Container(
            width: 3.5,
            height: heights[i],
            decoration: BoxDecoration(
              color: i < bars ? color : RushColors.borderStrong,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
        ],
      ],
    );
  }
}

/// Double-ring speaking/muted avatar matching ui-spec.md.
class DoubleRingAvatar extends StatelessWidget {
  const DoubleRingAvatar({
    super.key,
    required this.name,
    this.size = 48,
    this.speaking = false,
    this.muted = false,
    this.deafened = false,
    this.gapColor = RushColors.bgPanel,
  });

  final String name;
  final double size;
  final bool speaking;
  final bool muted;
  final bool deafened;
  final Color gapColor;

  Color _avatarBg(String text) {
    const palette = [
      Color(0xFF2D7D46),
      Color(0xFF286E81),
      Color(0xFF4A6FA5),
      Color(0xFF6A5ACD),
      Color(0xFF7B6B43),
      Color(0xFF3E7866),
    ];
    if (text.isEmpty) return palette.first;
    return palette[text.codeUnitAt(0) % palette.length];
  }

  @override
  Widget build(BuildContext context) {
    final ringColor =
        speaking
            ? RushColors.brandText
            : muted
            ? RushColors.statusDanger
            : Colors.transparent;
    final initial = name.trim().isEmpty ? '?' : name.trim()[0].toUpperCase();

    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          padding: const EdgeInsets.all(2),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: ringColor,
              width: 2,
            ),
          ),
          child: Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: gapColor,
            ),
            padding: const EdgeInsets.all(2),
            child: CircleAvatar(
              backgroundColor: _avatarBg(name),
              child: Text(
                initial,
                style: TextStyle(
                  color: RushColors.textPrimary,
                  fontSize: size * 0.42,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ),
        if (muted || deafened)
          Positioned(
            right: -2,
            bottom: -2,
            child: Container(
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                color: RushColors.statusDangerSoft,
                shape: BoxShape.circle,
                border: Border.all(color: gapColor, width: 1.5),
              ),
              child: Icon(
                muted ? Icons.mic_off_rounded : Icons.volume_off_rounded,
                size: size * 0.24,
                color: RushColors.statusDanger,
              ),
            ),
          ),
      ],
    );
  }
}

/// Primary action button using `brand-h` green-cyan gradient.
class RushGradientButton extends StatelessWidget {
  const RushGradientButton({
    super.key,
    required this.onPressed,
    required this.child,
    this.height = 46,
    this.borderRadius = 12,
  });

  final VoidCallback? onPressed;
  final Widget child;
  final double height;
  final double borderRadius;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    return Opacity(
      opacity: enabled ? 1.0 : 0.45,
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(borderRadius),
        child: InkWell(
          borderRadius: BorderRadius.circular(borderRadius),
          onTap: onPressed,
          child: Ink(
            height: height,
            decoration: BoxDecoration(
              gradient: RushGradients.brandHorizontal,
              borderRadius: BorderRadius.circular(borderRadius),
            ),
            child: Center(
              child: DefaultTextStyle.merge(
                style: const TextStyle(
                  color: RushColors.textPrimary,
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                ),
                child: child,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Mini `#1F2225` voice call bar docked above the bottom nav bar.
class MiniVoiceBar extends StatelessWidget {
  const MiniVoiceBar({
    super.key,
    required this.channelName,
    required this.transport,
    this.rttMs,
    required this.muted,
    required this.deafened,
    required this.onEnter,
    required this.onHangup,
  });

  final String channelName;
  final ActiveTransport transport;
  final int? rttMs;
  final bool muted;
  final bool deafened;
  final VoidCallback onEnter;
  final VoidCallback onHangup;

  @override
  Widget build(BuildContext context) {
    final color = transportColor(transport);
    final statusText =
        rttMs != null
            ? '${transportLabel(transport)} · ${rttMs}ms'
            : transportLabel(transport);

    return Container(
      margin: const EdgeInsets.fromLTRB(14, 0, 14, 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: RushColors.bgInput,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: RushColors.borderSubtle),
      ),
      child: Row(
        children: [
          SignalBars(rttMs: rttMs, activeColor: color),
          const SizedBox(width: 10),
          Expanded(
            child: InkWell(
              onTap: onEnter,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          channelName,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: RushColors.textPrimary,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      if (muted) ...[
                        const SizedBox(width: 5),
                        const Icon(
                          Icons.mic_off_rounded,
                          size: 13,
                          color: RushColors.statusDanger,
                        ),
                      ],
                      if (deafened) ...[
                        const SizedBox(width: 4),
                        const Icon(
                          Icons.volume_off_rounded,
                          size: 13,
                          color: RushColors.statusDanger,
                        ),
                      ],
                    ],
                  ),
                  Text(
                    statusText,
                    style: TextStyle(fontSize: 11, color: color),
                  ),
                ],
              ),
            ),
          ),
          InkWell(
            key: const Key('mini-voice-hangup'),
            borderRadius: BorderRadius.circular(8),
            onTap: onHangup,
            child: Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                color: RushColors.statusDangerFill,
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(
                Icons.call_end_rounded,
                size: 16,
                color: RushColors.textPrimary,
              ),
            ),
          ),
          const SizedBox(width: 8),
          InkWell(
            key: const Key('mini-voice-enter'),
            borderRadius: BorderRadius.circular(8),
            onTap: onEnter,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: RushColors.statusP2pSoft,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: RushColors.brandText.withValues(alpha: 0.35),
                ),
              ),
              child: const Text(
                '进入 ›',
                style: TextStyle(
                  color: RushColors.brandText,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
