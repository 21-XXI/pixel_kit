import 'dart:async';

import 'package:flutter/material.dart';

import 'pixel_paint.dart';
import 'pixel_theme.dart';
import 'pixel_widgets.dart';

/// 反馈类控件：骨架屏 / 逐格加载 / 空状态 / 内联提示条。
/// 共同规则：不用渐变、不用 CircularProgressIndicator、不用阴影——
/// 所有「正在发生」都用格子亮灭表达，所有「没有内容」都给一个可点的出口。

/// 像素骨架屏：固定 4px 高色条，宽度按行取预设比例（不随机，避免每帧抖动）。
class PixelSkeleton extends StatefulWidget {
  const PixelSkeleton({
    super.key,
    this.lines = 4,
    this.barHeight = 4,
    this.gap = 6,
    this.animated = true,
    this.color,
  });

  final int lines;
  final double barHeight;
  final double gap;
  final bool animated;
  final Color? color;

  @override
  State<PixelSkeleton> createState() => _PixelSkeletonState();
}

class _PixelSkeletonState extends State<PixelSkeleton> {
  static const _widths = <double>[0.96, 0.72, 0.88, 0.54, 0.8, 0.66, 0.92];

  Timer? _timer;
  bool _dim = false;

  @override
  void initState() {
    super.initState();
    if (widget.animated && !PixelMotion.reduceMotion) {
      _timer = Timer.periodic(const Duration(milliseconds: 520), (_) {
        if (mounted) setState(() => _dim = !_dim);
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = PixelTheme.paletteOf(context);
    final base =
        widget.color ??
        (_dim ? p.borderSoft : (p.isDark ? p.bg2 : p.borderSoft));
    final alt = _dim ? p.bg2 : p.borderSoft;
    return LayoutBuilder(
      builder: (context, c) {
        final w = c.maxWidth.isFinite ? c.maxWidth : 240.0;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (var i = 0; i < widget.lines; i++)
              Padding(
                padding: EdgeInsets.only(top: i == 0 ? 0 : widget.gap),
                child: SizedBox(
                  width: (w * _widths[i % _widths.length]).floorToDouble(),
                  height: widget.barHeight,
                  child: ColoredBox(color: i.isEven ? base : alt),
                ),
              ),
          ],
        );
      },
    );
  }
}

/// 逐格加载：N 个小方格按 160ms 步进点亮，格子不满全亮，留一个暗格才看得出在跑。
class PixelLoader extends StatefulWidget {
  const PixelLoader({
    super.key,
    this.cells = 4,
    this.cell = 6,
    this.gap = 2,
    this.label,
    this.color,
  });

  final int cells;
  final double cell;
  final double gap;
  final String? label;
  final Color? color;

  @override
  State<PixelLoader> createState() => _PixelLoaderState();
}

class _PixelLoaderState extends State<PixelLoader> {
  Timer? _timer;
  int _step = 0;

  @override
  void initState() {
    super.initState();
    if (PixelMotion.reduceMotion) return;
    _timer = Timer.periodic(const Duration(milliseconds: 160), (_) {
      if (mounted) setState(() => _step = (_step + 1) % widget.cells);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = PixelTheme.paletteOf(context);
    final t = PixelType.of(context);
    final on = widget.color ?? p.accent;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < widget.cells; i++)
          Padding(
            padding: EdgeInsets.only(
              right: i == widget.cells - 1 ? 0 : widget.gap,
            ),
            child: SizedBox(
              width: widget.cell,
              height: widget.cell,
              child: ColoredBox(
                color: i == _step
                    ? on
                    : (i < _step ? p.textWeak : p.borderSoft),
              ),
            ),
          ),
        if (widget.label != null) ...[
          const SizedBox(width: 8),
          Text(widget.label!, style: t.meta),
        ],
      ],
    );
  }
}

/// 空状态：图标 + 标题 + 说明 + 一个出口。出口一定要有，否则用户只能看着空屏。
class PixelEmptyState extends StatelessWidget {
  const PixelEmptyState({
    super.key,
    required this.title,
    this.icon = PixelIcons.book,
    this.detail,
    this.actionLabel,
    this.onAction,
  });

  final String title;
  final List<String> icon;
  final String? detail;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final p = PixelTheme.paletteOf(context);
    final t = PixelType.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          PixelIcon(icon, size: 24, color: p.textDim),
          const SizedBox(height: 8),
          Text(title, style: t.label, textAlign: TextAlign.center),
          if (detail != null) ...[
            const SizedBox(height: 4),
            Text(
              detail!,
              style: t.meta,
              textAlign: TextAlign.center,
              maxLines: 3,
              overflow: TextOverflow.clip,
            ),
          ],
          if (actionLabel != null) ...[
            const SizedBox(height: 10),
            PixelButton(
              label: actionLabel!,
              kind: PixelButtonKind.normal,
              height: 24,
              onPressed: onAction,
            ),
          ],
        ],
      ),
    );
  }
}

enum PixelBannerTone { info, success, warn, error }

/// 内联提示条：左侧 2px 色条 + 一行文字 + 可选动作，不浮起来（浮起来的是 Toast）。
class PixelBanner extends StatelessWidget {
  const PixelBanner({
    super.key,
    required this.message,
    this.tone = PixelBannerTone.info,
    this.actionLabel,
    this.onAction,
    this.onClose,
  });

  final String message;
  final PixelBannerTone tone;
  final String? actionLabel;
  final VoidCallback? onAction;
  final VoidCallback? onClose;

  @override
  Widget build(BuildContext context) {
    final p = PixelTheme.paletteOf(context);
    final t = PixelType.of(context);
    final c = switch (tone) {
      PixelBannerTone.info => p.accent,
      PixelBannerTone.success => p.green,
      PixelBannerTone.warn => p.gold,
      PixelBannerTone.error => p.red,
    };
    return PixelBox(
      fill: p.bg2,
      border: p.borderSoft,
      corner: 1,
      padding: EdgeInsets.zero,
      child: IntrinsicHeight(
        child: Row(
          children: [
            SizedBox(width: 2, child: ColoredBox(color: c)),
            const SizedBox(width: 8),
            PixelIcon(
              switch (tone) {
                PixelBannerTone.info => PixelIcons.sparkle,
                PixelBannerTone.success => PixelIcons.check,
                PixelBannerTone.warn => PixelIcons.pin,
                PixelBannerTone.error => PixelIcons.close,
              },
              size: 12,
              color: c,
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Text(message, style: t.labelWeak, maxLines: 2),
              ),
            ),
            if (actionLabel != null) ...[
              GestureDetector(
                onTap: onAction,
                child: MouseRegion(
                  cursor: SystemMouseCursors.click,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: Text(actionLabel!, style: t.accentLabel),
                  ),
                ),
              ),
            ],
            if (onClose != null)
              Padding(
                padding: const EdgeInsets.only(right: 4),
                child: PixelIconButton(
                  icon: PixelIcons.close,
                  onPressed: onClose,
                  size: 20,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
