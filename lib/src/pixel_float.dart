import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import 'pixel_overlay.dart';
import 'pixel_paint.dart';
import 'pixel_theme.dart';
import 'pixel_widgets.dart';

/// 浮层四件套：对话框、右键菜单、提示条、气泡提示。
///
/// 全部通过 [PixelOverlay] 挂在画布内的 Stack 上，因此坐标天然是美术像素坐标，
/// 不会被整屏整数缩放的 Transform 弄错位。

// ────────────────────────────── 对话框 ──────────────────────────────

class PixelDialogAction {
  const PixelDialogAction(this.label, {this.onPressed, this.primary = false});

  final String label;
  final VoidCallback? onPressed;
  final bool primary;
}

class PixelDialog extends StatelessWidget {
  const PixelDialog({
    super.key,
    required this.title,
    this.message,
    this.actions = const [],
    this.width = 320,
  });

  final String title;
  final String? message;
  final List<PixelDialogAction> actions;
  final double width;

  static void show(
    BuildContext context, {
    required String title,
    String? message,
    List<PixelDialogAction> actions = const [],
    double width = 320,
  }) {
    PixelOverlay.of(context).showCenter(
      PixelDialog(
        title: title,
        message: message,
        actions: actions,
        width: width,
      ),
      tag: 'dialog',
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = PixelTheme.paletteOf(context);
    final t = PixelType.of(context);
    final host = PixelOverlay.of(context);

    return SizedBox(
      width: width,
      child: PixelBox(
        fill: p.bg2,
        border: p.border,
        shadow: p.hardShadow,
        padding: const EdgeInsets.fromLTRB(12, 7, 12, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                SizedBox(
                  width: 3,
                  height: 3,
                  child: ColoredBox(color: p.accent),
                ),
                const SizedBox(width: 6),
                Expanded(child: Text(title, style: t.label)),
                GestureDetector(
                  onTap: () => host.hide(tag: 'dialog'),
                  child: Padding(
                    padding: const EdgeInsets.only(left: 6),
                    child: PixelIcon(
                      PixelIcons.close,
                      size: 12,
                      color: p.textDim,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 5),
            PixelDivider(color: p.borderSoft),
            if (message != null) ...[
              const SizedBox(height: 6),
              Text(message!, style: t.meta),
            ],
            if (actions.isNotEmpty) ...[
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  for (var i = 0; i < actions.length; i++) ...[
                    if (i > 0) const SizedBox(width: 6),
                    PixelButton(
                      label: actions[i].label,
                      height: 16,
                      kind: actions[i].primary
                          ? PixelButtonKind.primary
                          : PixelButtonKind.normal,
                      onPressed: () {
                        host.hide(tag: 'dialog');
                        actions[i].onPressed?.call();
                      },
                    ),
                  ],
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ────────────────────────────── 右键菜单 ──────────────────────────────

class PixelMenuItem {
  const PixelMenuItem(
    this.label, {
    this.icon,
    this.shortcut,
    this.onTap,
    this.danger = false,
    this.enabled = true,
  }) : divider = false;

  const PixelMenuItem.divider()
    : label = '',
      icon = null,
      shortcut = null,
      onTap = null,
      danger = false,
      enabled = false,
      divider = true;

  final String label;
  final List<String>? icon;
  final String? shortcut;
  final VoidCallback? onTap;
  final bool danger;
  final bool enabled;
  final bool divider;
}

class PixelContextMenu extends StatelessWidget {
  const PixelContextMenu({
    super.key,
    required this.items,
    this.width = 172,
    this.minWidth = 120,
  });

  final List<PixelMenuItem> items;
  final double width;
  final double minWidth;

  /// 贴着某个控件展开（默认在下方，right 为与右边缘对齐）
  static void showBelow(
    BuildContext context, {
    required GlobalKey anchor,
    required List<PixelMenuItem> items,
    double width = 172,
    bool alignRight = false,
  }) {
    final host = PixelOverlay.of(context);
    final at = host.localOf(anchor);
    final size = host.sizeOf(anchor);
    host.showAt(
      Offset(
        alignRight ? at.dx + size.width - width : at.dx,
        at.dy + size.height + 2,
      ),
      PixelContextMenu(items: items, width: width),
      tag: 'menu',
    );
  }

  /// 在鼠标位置展开
  static void showAt(
    BuildContext context,
    Offset at, {
    required List<PixelMenuItem> items,
    double width = 172,
  }) {
    PixelOverlay.of(context).showAt(
      at,
      PixelContextMenu(items: items, width: width),
      tag: 'menu',
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = PixelTheme.paletteOf(context);
    return SizedBox(
      width: width,
      child: PixelBox(
        fill: p.bg2,
        border: p.border,
        shadow: p.hardShadow,
        corner: 2,
        padding: const EdgeInsets.all(2),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final item in items)
              item.divider
                  ? Padding(
                      padding: const EdgeInsets.symmetric(vertical: 2),
                      child: PixelDivider(color: p.borderSoft),
                    )
                  : _MenuRow(item: item),
          ],
        ),
      ),
    );
  }
}

class _MenuRow extends StatefulWidget {
  const _MenuRow({required this.item});

  final PixelMenuItem item;

  @override
  State<_MenuRow> createState() => _MenuRowState();
}

class _MenuRowState extends State<_MenuRow> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final p = PixelTheme.paletteOf(context);
    final t = PixelType.of(context);
    final item = widget.item;
    final live = item.enabled;
    final base = item.danger ? p.red : p.text;
    final fg = !live ? p.textDim : (_hover ? p.accent : base);

    return MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: live && item.onTap != null
            ? () {
                PixelOverlay.of(context).hide(tag: 'menu');
                item.onTap!.call();
              }
            : null,
        child: Container(
          height: 20,
          padding: const EdgeInsets.symmetric(horizontal: 5),
          color: _hover && live ? p.bg1 : null,
          child: Row(
            children: [
              if (item.icon != null) ...[
                PixelIcon(item.icon!, size: 12, color: fg),
                const SizedBox(width: 5),
              ],
              Expanded(
                child: Text(
                  item.label,
                  maxLines: 1,
                  overflow: TextOverflow.clip,
                  style: t.meta.copyWith(color: fg),
                ),
              ),
              if (item.shortcut != null) ...[
                const SizedBox(width: 8),
                Text(item.shortcut!, style: t.meta.copyWith(color: p.textDim)),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

// ────────────────────────────── 提示条 ──────────────────────────────

enum PixelToastTone { info, success, warn, error }

class PixelToast extends StatelessWidget {
  const PixelToast._();

  static void show(
    BuildContext context,
    String message, {
    PixelToastTone tone = PixelToastTone.info,
    List<String>? icon,
    Duration duration = const Duration(milliseconds: 2200),
  }) {
    final host = PixelOverlay.of(context);
    late final Widget body;
    body = _ToastBody(
      message: message,
      tone: tone,
      icon: icon,
      duration: duration,
      onDone: () => host.removeToast(body),
    );
    host.pushToast(body);
  }

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}

class _ToastBody extends StatefulWidget {
  const _ToastBody({
    required this.message,
    required this.tone,
    required this.icon,
    required this.duration,
    required this.onDone,
  });

  final String message;
  final PixelToastTone tone;
  final List<String>? icon;
  final Duration duration;
  final VoidCallback onDone;

  @override
  State<_ToastBody> createState() => _ToastBodyState();
}

class _ToastBodyState extends State<_ToastBody> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer(widget.duration, widget.onDone);
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PixelToastBar(
      message: widget.message,
      tone: widget.tone,
      icon: widget.icon,
    );
  }
}

/// 提示条本体（不带自动消失），样张页直接摆它
class PixelToastBar extends StatelessWidget {
  const PixelToastBar({
    super.key,
    required this.message,
    this.tone = PixelToastTone.info,
    this.icon,
  });

  final String message;
  final PixelToastTone tone;
  final List<String>? icon;

  @override
  Widget build(BuildContext context) {
    final p = PixelTheme.paletteOf(context);
    final t = PixelType.of(context);
    final c = switch (tone) {
      PixelToastTone.info => p.accent,
      PixelToastTone.success => p.green,
      PixelToastTone.warn => p.gold,
      PixelToastTone.error => p.red,
    };

    return PixelBox(
      fill: p.bg2,
      border: p.border,
      shadow: p.hardShadow,
      padding: const EdgeInsets.fromLTRB(8, 5, 10, 5),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(width: 2, height: 12, child: ColoredBox(color: c)),
          const SizedBox(width: 7),
          if (icon != null) ...[
            PixelIcon(icon!, size: 12, color: c),
            const SizedBox(width: 5),
          ],
          Text(message, style: t.meta.copyWith(color: p.text)),
        ],
      ),
    );
  }
}

// ────────────────────────────── 气泡提示 ──────────────────────────────

enum PixelTooltipPlacement { below, above }

class PixelTooltip extends StatefulWidget {
  const PixelTooltip({
    super.key,
    required this.message,
    required this.child,
    this.placement = PixelTooltipPlacement.below,
    this.delay = const Duration(milliseconds: 260),
  });

  final String message;
  final Widget child;
  final PixelTooltipPlacement placement;
  final Duration delay;

  @override
  State<PixelTooltip> createState() => _PixelTooltipState();
}

class _PixelTooltipState extends State<PixelTooltip> {
  final GlobalKey _key = GlobalKey();
  Timer? _timer;
  bool _visible = false;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _enter(PointerEnterEvent _) {
    _timer?.cancel();
    _timer = Timer(widget.delay, () {
      if (!mounted) return;
      final host = PixelOverlay.of(context);
      final at = host.localOf(_key);
      final size = host.sizeOf(_key);
      final box = PixelTooltipBox(message: widget.message);
      // 气泡宽度未知，先按文本长度粗估，避免贴边时被窗口裁掉
      final est = widget.message.length * 12.0 + 12;
      var left = at.dx + size.width / 2 - est / 2;
      if (left < 2) left = 2;
      final top = widget.placement == PixelTooltipPlacement.below
          ? at.dy + size.height + 3
          : at.dy - 19;
      host.showAt(Offset(left, top), box, tag: 'tooltip');
      _visible = true;
    });
  }

  void _exit(PointerExitEvent _) {
    _timer?.cancel();
    if (!_visible) return;
    _visible = false;
    PixelOverlay.of(context).hide(tag: 'tooltip');
  }

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: _enter,
      onExit: _exit,
      child: KeyedSubtree(key: _key, child: widget.child),
    );
  }
}

class PixelTooltipBox extends StatelessWidget {
  const PixelTooltipBox({super.key, required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final p = PixelTheme.paletteOf(context);
    final t = PixelType.of(context);
    return IgnorePointer(
      child: PixelBox(
        fill: p.bg0,
        border: p.border,
        shadow: p.hardShadow,
        padding: const EdgeInsets.fromLTRB(6, 3, 6, 3),
        child: Text(message, style: t.meta.copyWith(color: p.text)),
      ),
    );
  }
}
