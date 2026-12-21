import 'package:flutter/material.dart';

import 'pixel_paint.dart';
import 'pixel_theme.dart';
import 'pixel_widgets.dart';

/// 结构类控件：页签条 / 面板头 / 状态栏 / 面包屑 / 可拖分栏 / 可折叠侧栏。
/// 这一类的共同点是「不给数据也不给动作，只给骨架」——它们决定一屏怎么分区，
/// 所以尺寸口径比表单类更死：页签 26、面板头 22、状态栏 20，一律整数。

class PixelTabItem {
  const PixelTabItem(
    this.label, {
    this.icon,
    this.badge,
    this.closable = false,
  });

  final String label;
  final List<String>? icon;
  final String? badge;
  final bool closable;
}

/// 文档式页签：激活项给 2px 底条 + 提亮底，不做圆角，不做滑动动画。
class PixelTabBar extends StatelessWidget {
  const PixelTabBar({
    super.key,
    required this.tabs,
    required this.index,
    required this.onChanged,
    this.height = 26,
    this.onClose,
    this.trailing,
  });

  final List<PixelTabItem> tabs;
  final int index;
  final ValueChanged<int> onChanged;
  final double height;
  final ValueChanged<int>? onClose;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final p = PixelTheme.paletteOf(context);
    return SizedBox(
      height: height,
      child: Stack(
        children: [
          // 基线画在页签下面：激活项的 2px 底条要盖住它，而不是跟它并排
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: SizedBox(height: 1, child: ColoredBox(color: p.borderSoft)),
          ),
          Row(
            children: [
              for (var i = 0; i < tabs.length; i++)
                _Tab(
                  item: tabs[i],
                  active: i == index,
                  height: height,
                  onTap: () => onChanged(i),
                  onClose: tabs[i].closable && onClose != null
                      ? () => onClose!(i)
                      : null,
                ),
              const Spacer(),
              if (trailing != null)
                Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: trailing,
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Tab extends StatefulWidget {
  const _Tab({
    required this.item,
    required this.active,
    required this.height,
    required this.onTap,
    this.onClose,
  });

  final PixelTabItem item;
  final bool active;
  final double height;
  final VoidCallback onTap;
  final VoidCallback? onClose;

  @override
  State<_Tab> createState() => _TabState();
}

class _TabState extends State<_Tab> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final p = PixelTheme.paletteOf(context);
    final t = PixelType.of(context);
    final fg = widget.active ? p.text : (_hover ? p.textWeak : p.textDim);
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: Container(
          height: widget.height,
          color: widget.active ? p.bg2 : (_hover ? p.bg1 : null),
          child: Column(
            children: [
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  child: Row(
                    children: [
                      if (widget.item.icon != null) ...[
                        PixelIcon(widget.item.icon!, size: 12, color: fg),
                        const SizedBox(width: 5),
                      ],
                      Text(
                        widget.item.label,
                        style: t.label.copyWith(foreground: _paint(fg)),
                      ),
                      if (widget.item.badge != null) ...[
                        const SizedBox(width: 4),
                        Text(widget.item.badge!, style: t.meta),
                      ],
                      if (widget.onClose != null) ...[
                        const SizedBox(width: 6),
                        GestureDetector(
                          onTap: widget.onClose,
                          child: PixelDots(const [
                            '#..#',
                            '.#..',
                            '..#.',
                            '.#..',
                            '#..#',
                          ], color: p.textDim),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              SizedBox(
                height: 2,
                child: ColoredBox(
                  color: widget.active ? p.accent : const Color(0x00000000),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Paint _paint(Color c) => Paint()
    ..color = c
    ..isAntiAlias = false;
}

/// 面板头：22 高，右侧放按钮组。卡片、侧栏、对话框内部都用它统一顶边。
class PixelPanelHeader extends StatelessWidget {
  const PixelPanelHeader({
    super.key,
    required this.title,
    this.icon,
    this.actions = const <Widget>[],
    this.height = 22,
    this.color,
  });

  final String title;
  final List<String>? icon;
  final List<Widget> actions;
  final double height;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final p = PixelTheme.paletteOf(context);
    final t = PixelType.of(context);
    return Container(
      height: height,
      color: color ?? p.bg2,
      child: Row(
        children: [
          const SizedBox(width: 8),
          if (icon != null) ...[
            PixelIcon(icon!, size: 12, color: p.accent),
            const SizedBox(width: 5),
          ],
          Text(title, style: t.label),
          const Spacer(),
          ...actions,
          const SizedBox(width: 4),
        ],
      ),
    );
  }
}

/// 状态栏：左信息 / 右统计，段之间 1px 竖线。深色方案默认多显示编码与换行符。
class PixelStatusBar extends StatelessWidget {
  const PixelStatusBar({
    super.key,
    this.left = const <Widget>[],
    this.right = const <Widget>[],
    this.height = 20,
    this.showMeta = false,
  });

  final List<Widget> left;
  final List<Widget> right;
  final double height;

  /// true：在左侧末尾补 `UTF-8 · LF`（代码风的默认口径）
  final bool showMeta;

  @override
  Widget build(BuildContext context) {
    final p = PixelTheme.paletteOf(context);
    final t = PixelType.of(context);
    Widget seg(Widget w) => Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Center(child: w),
    );
    Widget sep() => SizedBox(
      width: 1,
      height: height - 8,
      child: ColoredBox(color: p.borderSoft),
    );

    Widget text(String s, [TextStyle? st]) => Text(s, style: st ?? t.meta);

    return Container(
      height: height,
      decoration: BoxDecoration(
        color: p.isDark ? p.bg0 : p.bg1,
        border: Border(top: BorderSide(color: p.borderSoft)),
      ),
      child: Row(
        children: [
          for (final w in left) ...[seg(w), sep()],
          seg(text(showMeta ? 'UTF-8 · LF' : 'Markdown')),
          const Spacer(),
          for (final w in right) ...[sep(), seg(w)],
        ],
      ),
    );
  }
}

/// 面包屑：`日记 / 2026-10 / 10-31 标题.md`，最后一段加重。
class PixelBreadcrumb extends StatelessWidget {
  const PixelBreadcrumb(this.items, {super.key, this.separator = '/'});

  final List<String> items;
  final String separator;

  @override
  Widget build(BuildContext context) {
    final p = PixelTheme.paletteOf(context);
    final t = PixelType.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < items.length; i++) ...[
          if (i > 0)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 5),
              child: Text(separator, style: t.meta),
            ),
          Flexible(
            child: Text(
              items[i],
              style: i == items.length - 1
                  ? t.label
                  : t.meta.copyWith(
                      foreground: Paint()
                        ..color = p.textDim
                        ..isAntiAlias = false,
                    ),
              maxLines: 1,
              overflow: TextOverflow.clip,
            ),
          ),
        ],
      ],
    );
  }
}

/// 可拖分栏：命中区 5px、可见线 1px，hover/拖动时线变 accent。
/// 拖动量交给上层自己换算（像素风不做惯性、不做回弹）。
class PixelSplitter extends StatefulWidget {
  const PixelSplitter({
    super.key,
    required this.onDrag,
    this.vertical = true,
    this.hitWidth = 5,
  });

  final ValueChanged<double> onDrag;

  /// true：竖线（左右分栏）；false：横线（上下分栏）
  final bool vertical;
  final double hitWidth;

  @override
  State<PixelSplitter> createState() => _PixelSplitterState();
}

class _PixelSplitterState extends State<PixelSplitter> {
  bool _hover = false;
  bool _drag = false;

  @override
  Widget build(BuildContext context) {
    final p = PixelTheme.paletteOf(context);
    final line = _drag ? p.accent : (_hover ? p.border : p.borderSoft);
    final v = widget.vertical;
    final inner = SizedBox(
      width: v ? 1 : double.infinity,
      height: v ? double.infinity : 1,
      child: ColoredBox(color: line),
    );
    return MouseRegion(
      cursor: v
          ? SystemMouseCursors.resizeColumn
          : SystemMouseCursors.resizeRow,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onHorizontalDragStart: v ? (_) => setState(() => _drag = true) : null,
        onHorizontalDragEnd: v ? (_) => setState(() => _drag = false) : null,
        onHorizontalDragUpdate: v ? (d) => widget.onDrag(d.delta.dx) : null,
        onVerticalDragStart: v ? null : (_) => setState(() => _drag = true),
        onVerticalDragEnd: v ? null : (_) => setState(() => _drag = false),
        onVerticalDragUpdate: v ? null : (d) => widget.onDrag(d.delta.dy),
        child: SizedBox(
          width: v ? widget.hitWidth : double.infinity,
          height: v ? double.infinity : widget.hitWidth,
          child: Center(child: inner),
        ),
      ),
    );
  }
}

/// 可折叠侧栏：展开时带面板头，收起时退成 28px 图标轨道——
/// 折叠不做宽度动画，直接换布局，像素风里动画会破坏网格。
class PixelSidePanel extends StatelessWidget {
  const PixelSidePanel({
    super.key,
    required this.expanded,
    required this.onToggle,
    required this.title,
    required this.child,
    this.width = 196,
    this.railWidth = 28,
    this.icon,
    this.railActions = const <Widget>[],
  });

  final bool expanded;
  final VoidCallback onToggle;
  final String title;
  final Widget child;
  final double width;
  final double railWidth;
  final List<String>? icon;
  final List<Widget> railActions;

  @override
  Widget build(BuildContext context) {
    final p = PixelTheme.paletteOf(context);
    final fill = p.isDark ? p.bg0 : p.bg1;
    if (!expanded) {
      return SizedBox(
        width: railWidth,
        child: ColoredBox(
          color: fill,
          child: Column(
            children: [
              const SizedBox(height: 2),
              PixelIconButton(
                icon: icon ?? PixelIcons.chevronRight,
                onPressed: onToggle,
                size: 24,
                tooltip: '展开',
              ),
              const SizedBox(height: 6),
              for (final a in railActions)
                Padding(padding: const EdgeInsets.only(bottom: 4), child: a),
            ],
          ),
        ),
      );
    }
    return SizedBox(
      width: width,
      child: ColoredBox(
        color: fill,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            PixelPanelHeader(
              title: title,
              icon: icon,
              color: fill,
              actions: [
                PixelIconButton(
                  icon: PixelIcons.chevronLeft,
                  onPressed: onToggle,
                  size: 20,
                  tooltip: '收起',
                ),
                const SizedBox(width: 2),
              ],
            ),
            SizedBox(height: 1, child: ColoredBox(color: p.borderSoft)),
            Expanded(child: child),
          ],
        ),
      ),
    );
  }
}
