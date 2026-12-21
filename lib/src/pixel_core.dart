import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'pixel_float.dart';
import 'pixel_layout.dart';
import 'pixel_overlay.dart';
import 'pixel_paint.dart';
import 'pixel_theme.dart';
import 'pixel_widgets.dart';

/// 通用件：滚动条 / 文本输入 / 表单行 / 卡片 / 角标与状态点 / 菜单栏 / 分页。
/// 这一批是「任何 app 都会用到」的那层，不含任何业务名词。

// ---------------------------------------------------------------- 滚动条

/// 自绘像素滚动条：轨 6 宽、滑块 2 宽方头，hover 变主色，支持按住拖动。
/// 不用 Material 的 Scrollbar（圆角胶囊 + 轨道渐隐，跟像素风冲突）。
class PixelScrollbar extends StatefulWidget {
  const PixelScrollbar({
    super.key,
    required this.child,
    this.controller,
    this.thickness = 6,
  });

  final Widget child;
  final ScrollController? controller;
  final double thickness;

  @override
  State<PixelScrollbar> createState() => _PixelScrollbarState();
}

class _PixelScrollbarState extends State<PixelScrollbar> {
  ScrollController? _internal;
  ScrollController get _c =>
      widget.controller ?? (_internal ??= ScrollController());

  double _extent = 0;
  double _offset = 0;
  double _viewport = 0;
  bool _hover = false;
  bool _drag = false;

  @override
  void initState() {
    super.initState();
    _c.addListener(_sync);
    WidgetsBinding.instance.addPostFrameCallback((_) => _sync());
  }

  @override
  void didUpdateWidget(PixelScrollbar old) {
    super.didUpdateWidget(old);
    if (old.controller != widget.controller) {
      old.controller?.removeListener(_sync);
      _c.addListener(_sync);
    }
  }

  @override
  void dispose() {
    _c.removeListener(_sync);
    _internal?.dispose();
    super.dispose();
  }

  void _sync() {
    if (!_c.hasClients) return;
    final p = _c.position;
    if (!p.hasContentDimensions) return;
    final max = p.maxScrollExtent;
    if (max == _extent &&
        p.pixels == _offset &&
        p.viewportDimension == _viewport) {
      return;
    }
    setState(() {
      _extent = max;
      _offset = p.pixels;
      _viewport = p.viewportDimension;
    });
  }

  void _jumpToFraction(double f) {
    if (!_c.hasClients || _extent <= 0) return;
    _c.jumpTo((f * _extent).clamp(0.0, _extent));
  }

  @override
  Widget build(BuildContext context) {
    final p = PixelTheme.paletteOf(context);
    final show = _extent > 0.5;
    return Stack(
      children: [
        NotificationListener<ScrollMetricsNotification>(
          onNotification: (n) {
            _sync();
            return false;
          },
          child: widget.child,
        ),
        if (show)
          Positioned(
            top: 0,
            bottom: 0,
            right: 0,
            width: widget.thickness,
            child: LayoutBuilder(
              builder: (context, c) {
                final track = math.max(1.0, c.maxHeight);
                final total = track + _extent;
                final thumbH = math.max(12.0, track * _viewport / total);
                final maxTop = track - thumbH;
                final top = (track * (_extent == 0 ? 0 : _offset / _extent))
                    .clamp(0.0, maxTop);
                return MouseRegion(
                  cursor: SystemMouseCursors.basic,
                  onEnter: (_) => setState(() => _hover = true),
                  onExit: (_) => setState(() => _hover = false),
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onVerticalDragStart: (_) => setState(() => _drag = true),
                    onVerticalDragEnd: (_) => setState(() => _drag = false),
                    onVerticalDragUpdate: (d) {
                      final per = _extent / math.max(1.0, maxTop);
                      _c.jumpTo(
                        (_c.offset + d.delta.dy * per).clamp(0.0, _extent),
                      );
                    },
                    onTapDown: (d) {
                      final f =
                          ((d.localPosition.dy - thumbH / 2) /
                                  math.max(1.0, maxTop))
                              .clamp(0.0, 1.0);
                      _jumpToFraction(f);
                    },
                    child: Align(
                      alignment: Alignment.topRight,
                      child: Padding(
                        padding: EdgeInsets.only(top: top),
                        child: SizedBox(
                          width: widget.thickness,
                          height: thumbH,
                          child: CustomPaint(
                            painter: _ThumbPainter(
                              color: _drag || _hover ? p.accent : p.textDim,
                              bar: 2,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
      ],
    );
  }
}

class _ThumbPainter extends CustomPainter {
  const _ThumbPainter({required this.color, required this.bar});

  final Color color;
  final double bar;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..isAntiAlias = false;
    canvas.drawRect(
      Rect.fromLTWH(size.width - bar, 0, bar, size.height),
      paint,
    );
  }

  @override
  bool shouldRepaint(_ThumbPainter old) => old.color != color;
}

// ---------------------------------------------------------------- 文本输入

/// 单行/多行输入。聚焦时描边转主色，出错时转红，右下角可选字数。
/// 多行不给固定高度，交给内容撑开；`minLines` 控制起步行数。
class PixelTextField extends StatefulWidget {
  const PixelTextField({
    super.key,
    required this.controller,
    this.hint,
    this.error,
    this.helper,
    this.maxLines = 1,
    this.minLines,
    this.height,
    this.enabled = true,
    this.obscure = false,
    this.showCount = false,
    this.onChanged,
    this.onSubmitted,
    this.textAlign = TextAlign.start,
  });

  final TextEditingController controller;
  final String? hint;

  /// 非空即错误态（红描边 + 红文字）
  final String? error;
  final String? helper;
  final int maxLines;
  final int? minLines;

  /// 单行时生效；多行留空由内容撑开
  final double? height;

  final bool enabled;
  final bool obscure;
  final bool showCount;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final TextAlign textAlign;

  @override
  State<PixelTextField> createState() => _PixelTextFieldState();
}

class _PixelTextFieldState extends State<PixelTextField> {
  final FocusNode _focus = FocusNode();
  bool _focused = false;

  @override
  void initState() {
    super.initState();
    _focus.addListener(() => setState(() => _focused = _focus.hasFocus));
  }

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = PixelTheme.paletteOf(context);
    final t = PixelType.of(context);
    final multi = widget.maxLines != 1;
    final borderColor = !widget.enabled
        ? p.borderSoft
        : (widget.error != null ? p.red : (_focused ? p.accent : p.borderSoft));

    final field = TextField(
      controller: widget.controller,
      focusNode: _focus,
      enabled: widget.enabled,
      obscureText: widget.obscure,
      maxLines: widget.maxLines,
      minLines: widget.minLines,
      onChanged: widget.onChanged,
      onSubmitted: widget.onSubmitted,
      textAlign: widget.textAlign,
      style: widget.enabled ? t.body : t.bodyWeak,
      cursorColor: p.accent,
      cursorWidth: 1,
      cursorRadius: Radius.zero,
      decoration: InputDecoration.collapsed(
        hintText: widget.hint,
        hintStyle: t.meta,
      ),
    );

    final box = PixelBox(
      fill: widget.enabled ? p.bg2 : p.bg1,
      border: borderColor,
      corner: 2,
      padding: EdgeInsets.symmetric(horizontal: 6, vertical: multi ? 5 : 0),
      child: multi
          ? field
          : SizedBox(
              height: (widget.height ?? 24) - 2,
              child: Align(alignment: Alignment.centerLeft, child: field),
            ),
    );

    if (!multi &&
        widget.error == null &&
        widget.helper == null &&
        !widget.showCount) {
      return SizedBox(height: widget.height ?? 24, child: box);
    }
    if (!multi) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(height: widget.height ?? 24, child: box),
          if (widget.error != null || widget.helper != null)
            Padding(
              padding: const EdgeInsets.only(top: 3),
              child: Text(
                widget.error ?? widget.helper!,
                style: t.meta.copyWith(
                  color: widget.error != null ? p.red : p.textDim,
                ),
              ),
            ),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        box,
        if (widget.error != null || widget.helper != null || widget.showCount)
          Padding(
            padding: const EdgeInsets.only(top: 3),
            child: Row(
              children: [
                if (widget.error != null)
                  Text(widget.error!, style: t.meta.copyWith(color: p.red))
                else if (widget.helper != null)
                  Text(widget.helper!, style: t.meta),
                const Spacer(),
                if (widget.showCount)
                  Text('${widget.controller.text.length} 字', style: t.meta),
              ],
            ),
          ),
      ],
    );
  }
}

// ---------------------------------------------------------------- 表单行

/// 表单行：左标签 72 宽（可调）、右控件、下方错误/说明行。
/// 竖向排列时用 `stacked`，移动端单列就靠它。
class PixelFormRow extends StatelessWidget {
  const PixelFormRow({
    super.key,
    required this.label,
    required this.child,
    this.required = false,
    this.error,
    this.hint,
    this.labelWidth = 72,
    this.stacked = false,
  });

  final String label;
  final Widget child;
  final bool required;
  final String? error;
  final String? hint;
  final double labelWidth;
  final bool stacked;

  @override
  Widget build(BuildContext context) {
    final p = PixelTheme.paletteOf(context);
    final t = PixelType.of(context);

    final labelRow = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (required)
          Padding(
            padding: const EdgeInsets.only(right: 2),
            child: Text('*', style: t.label.copyWith(color: p.red)),
          ),
        Text(label, style: t.labelWeak),
      ],
    );

    final body = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        child,
        if (error != null || hint != null)
          Padding(
            padding: const EdgeInsets.only(top: 3),
            child: Text(
              error ?? hint!,
              style: t.meta.copyWith(color: error != null ? p.red : p.textDim),
            ),
          ),
      ],
    );

    if (stacked) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(padding: const EdgeInsets.only(bottom: 4), child: labelRow),
          body,
        ],
      );
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: labelWidth,
          child: Padding(
            padding: const EdgeInsets.only(top: 5),
            child: labelRow,
          ),
        ),
        Expanded(child: body),
      ],
    );
  }
}

// ---------------------------------------------------------------- 卡片

/// 卡片：面板头 22 + 内容 + 可选页脚。等价于手工拼 PixelBox + PixelPanelHeader，
/// 但把三段内边距统一了，业务里不用每次自己算。
class PixelCard extends StatelessWidget {
  const PixelCard({
    super.key,
    required this.child,
    this.title,
    this.icon,
    this.actions = const <Widget>[],
    this.footer,
    this.padding = const EdgeInsets.all(8),
    this.shadow = false,
    this.fill,
  });

  final Widget child;
  final String? title;
  final List<String>? icon;
  final List<Widget> actions;
  final Widget? footer;
  final EdgeInsets padding;

  /// true：强描边 + 2px 硬影（浮起）；false：弱线（贴在页面上）
  final bool shadow;
  final Color? fill;

  @override
  Widget build(BuildContext context) {
    final p = PixelTheme.paletteOf(context);
    return PixelBox(
      fill: fill ?? p.bg2,
      border: shadow ? p.border : p.borderSoft,
      shadow: shadow ? p.hardShadow : null,
      corner: 2,
      padding: EdgeInsets.zero,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (title != null) ...[
            PixelPanelHeader(title: title!, icon: icon, actions: actions),
            SizedBox(height: 1, child: ColoredBox(color: p.borderSoft)),
          ],
          Padding(padding: padding, child: child),
          if (footer != null) ...[
            SizedBox(height: 1, child: ColoredBox(color: p.borderSoft)),
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 6, 8, 6),
              child: footer!,
            ),
          ],
        ],
      ),
    );
  }
}

/// 卡片头薄封装已由 `PixelPanelHeader`（pixel_layout）承担，这里不再重复实现。

// ---------------------------------------------------------------- 角标 / 状态点

enum PixelBadgeTone { accent, neutral, gold, green, red }

/// 角标：1–2 位数（超过 99 显示 99+），方角，无阴影。
class PixelBadge extends StatelessWidget {
  const PixelBadge(this.label, {super.key, this.tone = PixelBadgeTone.accent});

  final String label;
  final PixelBadgeTone tone;

  @override
  Widget build(BuildContext context) {
    final p = PixelTheme.paletteOf(context);
    final t = PixelType.of(context);
    final (bg, fg) = switch (tone) {
      PixelBadgeTone.accent => (p.accent, p.onAccent),
      PixelBadgeTone.neutral => (p.bg2, p.textWeak),
      PixelBadgeTone.gold => (p.gold, p.onAccent),
      PixelBadgeTone.green => (p.green, p.onAccent),
      PixelBadgeTone.red => (p.red, p.onAccent),
    };
    final text = int.tryParse(label) != null && (int.tryParse(label)! > 99)
        ? '99+'
        : label;
    return CustomPaint(
      painter: PixelPanelPainter(
        fill: bg,
        border: tone == PixelBadgeTone.neutral ? p.borderSoft : null,
        corner: 1,
        edge: PixelTheme.edgeOf(context),
        bevel: p.bevel,
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(3, 0, 3, 1),
        child: Text(text, style: t.meta.copyWith(color: fg)),
      ),
    );
  }
}

enum PixelStatus { online, busy, away, offline }

/// 状态点：6×6 实数格，四种状态各一色，可带一行说明。
class PixelStatusDot extends StatelessWidget {
  const PixelStatusDot({
    super.key,
    this.status = PixelStatus.online,
    this.label,
    this.size = 6,
  });

  final PixelStatus status;
  final String? label;
  final double size;

  @override
  Widget build(BuildContext context) {
    final p = PixelTheme.paletteOf(context);
    final t = PixelType.of(context);
    final c = switch (status) {
      PixelStatus.online => p.green,
      PixelStatus.busy => p.red,
      PixelStatus.away => p.gold,
      PixelStatus.offline => p.textDim,
    };
    final dot = SizedBox(
      width: size,
      height: size,
      child: ColoredBox(color: c),
    );
    if (label == null) return dot;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        dot,
        const SizedBox(width: 5),
        Text(label!, style: t.meta),
      ],
    );
  }
}

// ---------------------------------------------------------------- 菜单栏

class PixelMenuBarItem {
  const PixelMenuBarItem(this.label, this.items);

  final String label;
  final List<PixelMenuItem> items;
}

/// 桌面式菜单栏：22 高，点开下拉（复用 PixelContextMenu 的浮层）。
/// 一次只能开一个；点同级另一项会先关掉前一个。
class PixelMenuBar extends StatefulWidget {
  const PixelMenuBar({
    super.key,
    required this.menus,
    this.trailing = const <Widget>[],
    this.height = 22,
  });

  final List<PixelMenuBarItem> menus;
  final List<Widget> trailing;
  final double height;

  @override
  State<PixelMenuBar> createState() => _PixelMenuBarState();
}

class _PixelMenuBarState extends State<PixelMenuBar> {
  static const String _tag = 'menubar';
  final Map<int, GlobalKey> _keys = {};
  int? _open;
  int? _hover;

  GlobalKey _key(int i) => _keys.putIfAbsent(i, () => GlobalKey());

  void _show(int i) {
    final overlay = PixelOverlay.of(context);
    if (_open == i) {
      overlay.hide(tag: _tag);
      setState(() => _open = null);
      return;
    }
    overlay.hide(tag: _tag);
    final box = _key(i).currentContext!.findRenderObject() as RenderBox;
    overlay.showAt(
      overlay.localOf(_key(i)) + Offset(0, box.size.height),
      PixelContextMenu(items: widget.menus[i].items),
      tag: _tag,
    );
    setState(() => _open = i);
  }

  @override
  Widget build(BuildContext context) {
    final p = PixelTheme.paletteOf(context);
    final t = PixelType.of(context);
    return Container(
      height: widget.height,
      color: p.bg1,
      child: Row(
        children: [
          for (var i = 0; i < widget.menus.length; i++)
            MouseRegion(
              cursor: SystemMouseCursors.click,
              onEnter: (_) {
                setState(() => _hover = i);
                // 已经开着一个菜单时，划过同级直接切过去（桌面菜单栏的常见手感）
                if (_open != null && _open != i) _show(i);
              },
              onExit: (_) => setState(() => _hover = null),
              child: GestureDetector(
                key: _key(i),
                behavior: HitTestBehavior.opaque,
                onTap: () => _show(i),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  alignment: Alignment.center,
                  color: _open == i ? p.accent : (_hover == i ? p.bg2 : null),
                  child: Text(
                    widget.menus[i].label,
                    style: _open == i ? t.onAccentLabel : t.labelWeak,
                  ),
                ),
              ),
            ),
          const Spacer(),
          for (final w in widget.trailing) ...[
            Padding(padding: const EdgeInsets.only(right: 4), child: w),
          ],
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------- 分页

/// 分页器：‹ 1 2 … n ›，当前页主色底，首尾页常驻，中间省略。
class PixelPagination extends StatelessWidget {
  const PixelPagination({
    super.key,
    required this.page,
    required this.pageCount,
    required this.onChanged,
    this.siblings = 1,
  });

  /// 1 起
  final int page;
  final int pageCount;
  final ValueChanged<int> onChanged;
  final int siblings;

  List<int?> _slots() {
    final out = <int?>[];
    final last = pageCount;
    for (var i = 1; i <= last; i++) {
      final near = (i - page).abs() <= siblings;
      if (i == 1 || i == last || near) {
        out.add(i);
      } else if (out.isNotEmpty && out.last != null) {
        out.add(null);
      }
    }
    return out;
  }

  @override
  Widget build(BuildContext context) {
    final t = PixelType.of(context);
    final slots = _slots();
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _cell(
          context,
          '‹',
          enabled: page > 1,
          onTap: () => onChanged(page - 1),
        ),
        for (final s in slots)
          if (s == null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Text('…', style: t.meta),
            )
          else
            _cell(
              context,
              '$s',
              active: s == page,
              onTap: s == page ? null : () => onChanged(s),
            ),
        _cell(
          context,
          '›',
          enabled: page < pageCount,
          onTap: () => onChanged(page + 1),
        ),
        const SizedBox(width: 8),
        Text('$page / $pageCount', style: t.meta),
      ],
    );
  }

  Widget _cell(
    BuildContext context,
    String label, {
    bool active = false,
    bool enabled = true,
    VoidCallback? onTap,
  }) {
    final p = PixelTheme.paletteOf(context);
    final t = PixelType.of(context);
    return Padding(
      padding: const EdgeInsets.only(right: 2),
      child: GestureDetector(
        onTap: enabled ? onTap : null,
        child: MouseRegion(
          cursor: enabled && onTap != null
              ? SystemMouseCursors.click
              : SystemMouseCursors.basic,
          child: CustomPaint(
            painter: PixelPanelPainter(
              fill: active ? p.accent : p.bg2,
              border: active ? p.border : p.borderSoft,
              corner: 1,
              edge: PixelTheme.edgeOf(context),
              bevel: p.bevel,
            ),
            child: SizedBox(
              width: 20,
              height: 20,
              child: Center(
                child: Text(
                  label,
                  style: active
                      ? t.onAccentLabel
                      : (enabled ? t.labelWeak : t.meta),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
