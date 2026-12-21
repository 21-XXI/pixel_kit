import 'package:flutter/material.dart';

import 'pixel_paint.dart';
import 'pixel_theme.dart';

/// 所有像素控件的底板：填充 + 1px 描边 + 硬阴影 + 阶梯切角。
class PixelBox extends StatelessWidget {
  const PixelBox({
    super.key,
    required this.child,
    this.fill,
    this.border,
    this.shadow,
    this.corner = 2,
    this.borderWidth = 1,
    this.padding = const EdgeInsets.all(8),
    this.shadowOffset = 2,
  });

  final Widget child;
  final Color? fill;
  final Color? border;
  final Color? shadow;
  final int corner;
  final int borderWidth;
  final EdgeInsets padding;
  final int shadowOffset;

  @override
  Widget build(BuildContext context) {
    final p = PixelTheme.paletteOf(context);
    final edge = PixelTheme.edgeOf(context);
    return CustomPaint(
      painter: PixelPanelPainter(
        fill: fill ?? p.bg2,
        border: border,
        shadowColor: shadow,
        shadowOffset: shadow == null ? 0 : shadowOffset,
        corner: corner,
        borderWidth: borderWidth,
        edge: edge,
        bevel: p.bevel,
      ),
      child: Padding(padding: padding, child: child),
    );
  }
}

enum PixelButtonKind { primary, normal, ghost }

/// 按下时整体位移 1px、阴影收起——像素按钮的手感全靠这一下。
class PixelButton extends StatefulWidget {
  const PixelButton({
    super.key,
    required this.label,
    this.icon,
    this.onPressed,
    this.kind = PixelButtonKind.primary,
    this.expand = false,
    this.height = 28,
  });

  final String label;
  final List<String>? icon;
  final VoidCallback? onPressed;
  final PixelButtonKind kind;
  final bool expand;
  final double height;

  @override
  State<PixelButton> createState() => _PixelButtonState();
}

class _PixelButtonState extends State<PixelButton> {
  bool _down = false;
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final p = PixelTheme.paletteOf(context);
    final t = PixelType.of(context);
    final enabled = widget.onPressed != null;

    final (fill, border, fg) = switch (widget.kind) {
      PixelButtonKind.primary => (
        enabled ? p.accent : p.accentWeak,
        p.isDark ? p.accentWeak : p.border,
        p.onAccent,
      ),
      PixelButtonKind.normal => (_hover ? p.bg1 : p.bg2, p.border, p.text),
      PixelButtonKind.ghost => (
        _hover ? p.bg2 : const Color(0x00000000),
        _hover ? p.borderSoft : null,
        p.textWeak,
      ),
    };

    final shadowColor =
        (widget.kind == PixelButtonKind.ghost || !enabled || _down)
        ? null
        : p.hardShadow;

    final content = Row(
      mainAxisSize: widget.expand ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (widget.icon != null) ...[
          PixelIcon(widget.icon!, size: 12, color: fg),
          const SizedBox(width: 6),
        ],
        Text(widget.label, style: t.label.copyWith(foreground: _paint(fg))),
      ],
    );

    return MouseRegion(
      cursor: enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: enabled ? (_) => setState(() => _down = true) : null,
        onTapUp: enabled ? (_) => setState(() => _down = false) : null,
        onTapCancel: enabled ? () => setState(() => _down = false) : null,
        onTap: widget.onPressed,
        child: SizedBox(
          height: widget.height,
          width: widget.expand ? double.infinity : null,
          child: Transform.translate(
            offset: Offset(_down ? 1 : 0, _down ? 1 : 0),
            child: PixelBox(
              fill: fill,
              border: border,
              shadow: shadowColor,
              corner: 2,
              padding: const EdgeInsets.symmetric(horizontal: 8),
              // expand 时铺满；否则用 widthFactor 收缩，避免在 Wrap / Column 里被拉满
              child: widget.expand
                  ? Center(child: content)
                  : Align(
                      alignment: Alignment.center,
                      widthFactor: 1,
                      child: content,
                    ),
            ),
          ),
        ),
      ),
    );
  }

  Paint _paint(Color c) => Paint()
    ..color = c
    ..isAntiAlias = false;
}

class PixelIconButton extends StatefulWidget {
  const PixelIconButton({
    super.key,
    required this.icon,
    this.onPressed,
    this.selected = false,
    this.size = 24,
    this.tooltip,
  });

  final List<String> icon;
  final VoidCallback? onPressed;
  final bool selected;
  final double size;
  final String? tooltip;

  @override
  State<PixelIconButton> createState() => _PixelIconButtonState();
}

class _PixelIconButtonState extends State<PixelIconButton> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final p = PixelTheme.paletteOf(context);
    final active = widget.selected;
    final fill = active ? p.accent : (_hover ? p.bg2 : const Color(0x00000000));
    final fg = active ? p.onAccent : (_hover ? p.text : p.textWeak);

    final button = MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onPressed,
        child: SizedBox(
          width: widget.size,
          height: widget.size,
          child: CustomPaint(
            painter: PixelPanelPainter(
              fill: fill,
              border: active ? p.border : (_hover ? p.borderSoft : null),
              corner: 2,
              edge: PixelTheme.edgeOf(context),
              bevel: p.bevel,
            ),
            child: Center(child: PixelIcon(widget.icon, size: 12, color: fg)),
          ),
        ),
      ),
    );

    if (widget.tooltip == null) return button;
    return Tooltip(
      message: widget.tooltip!,
      waitDuration: const Duration(milliseconds: 400),
      child: button,
    );
  }
}

class PixelSearchField extends StatefulWidget {
  const PixelSearchField({
    super.key,
    this.hint = '搜索',
    this.controller,
    this.onChanged,
    this.height = 26,
  });

  final String hint;
  final TextEditingController? controller;
  final ValueChanged<String>? onChanged;
  final double height;

  @override
  State<PixelSearchField> createState() => _PixelSearchFieldState();
}

class _PixelSearchFieldState extends State<PixelSearchField> {
  late final TextEditingController _c =
      widget.controller ?? TextEditingController();
  final FocusNode _f = FocusNode();
  bool _focus = false;

  @override
  void initState() {
    super.initState();
    _f.addListener(() => setState(() => _focus = _f.hasFocus));
  }

  @override
  void dispose() {
    if (widget.controller == null) _c.dispose();
    _f.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = PixelTheme.paletteOf(context);
    final t = PixelType.of(context);
    return SizedBox(
      height: widget.height,
      child: PixelBox(
        fill: p.bg2,
        border: _focus ? p.accent : p.borderSoft,
        corner: 2,
        padding: const EdgeInsets.symmetric(horizontal: 6),
        child: Row(
          children: [
            PixelIcon(PixelIcons.search, size: 12, color: p.textDim),
            const SizedBox(width: 6),
            Expanded(
              child: TextField(
                controller: _c,
                focusNode: _f,
                onChanged: widget.onChanged,
                style: t.label,
                cursorColor: p.accent,
                cursorWidth: 1,
                cursorHeight: 12,
                cursorRadius: Radius.zero,
                textAlignVertical: TextAlignVertical.center,
                decoration: InputDecoration.collapsed(
                  hintText: widget.hint,
                  hintStyle: t.meta,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 标签角标：细描边 + 同色文字，不用半透明底色（像素风不做透明度堆叠）
class PixelTag extends StatelessWidget {
  const PixelTag(this.label, {super.key, this.color});

  final String label;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final p = PixelTheme.paletteOf(context);
    final t = PixelType.of(context);
    final c = color ?? p.accent;
    return CustomPaint(
      painter: PixelPanelPainter(
        fill: p.isDark ? p.bg2 : p.bg2,
        border: c,
        corner: 1,
        edge: PixelTheme.edgeOf(context),
        bevel: p.bevel,
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(4, 1, 4, 2),
        child: Text(label, style: t.meta.copyWith(foreground: _paint(c))),
      ),
    );
  }

  Paint _paint(Color c) => Paint()
    ..color = c
    ..isAntiAlias = false;
}

class PixelDivider extends StatelessWidget {
  const PixelDivider({
    super.key,
    this.color,
    this.dashed = false,
    this.indent = 0,
  });

  final Color? color;
  final bool dashed;
  final double indent;

  @override
  Widget build(BuildContext context) {
    final p = PixelTheme.paletteOf(context);
    return Padding(
      padding: EdgeInsets.only(left: indent),
      child: SizedBox(
        height: 1,
        width: double.infinity,
        child: CustomPaint(
          painter: PixelDividerPainter(
            color: color ?? p.borderSoft,
            dashed: dashed,
          ),
        ),
      ),
    );
  }
}

/// 分段控件：编辑 / 分栏 / 预览 这类切换
class PixelSegmented extends StatelessWidget {
  const PixelSegmented({
    super.key,
    required this.options,
    required this.index,
    required this.onChanged,
    this.height = 24,
  });

  final List<String> options;
  final int index;
  final ValueChanged<int> onChanged;
  final double height;

  @override
  Widget build(BuildContext context) {
    final p = PixelTheme.paletteOf(context);
    final t = PixelType.of(context);
    return SizedBox(
      height: height,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < options.length; i++)
            GestureDetector(
              onTap: () => onChanged(i),
              child: MouseRegion(
                cursor: SystemMouseCursors.click,
                child: Container(
                  margin: EdgeInsets.only(left: i == 0 ? 0 : 1),
                  child: CustomPaint(
                    painter: PixelPanelPainter(
                      fill: i == index ? p.accent : p.bg2,
                      border: i == index ? p.border : p.borderSoft,
                      corner: 1,
                      edge: PixelTheme.edgeOf(context),
                      bevel: p.bevel,
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      child: Center(
                        child: Text(
                          options[i],
                          style: (i == index ? t.onAccentLabel : t.meta),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
