import 'package:flutter/material.dart';

import 'pixel_paint.dart';
import 'pixel_theme.dart';
import 'pixel_widgets.dart';

/// 编辑器类控件：格式工具条、斜杠命令菜单、搜索命中高亮、标签选择器。

// ────────────────────────────── 工具条 ──────────────────────────────

class PixelToolbarItem {
  const PixelToolbarItem({
    this.icon,
    this.label,
    this.tooltip,
    this.active = false,
    this.onTap,
  }) : divider = false;

  const PixelToolbarItem.divider()
    : icon = null,
      label = null,
      tooltip = null,
      active = false,
      onTap = null,
      divider = true;

  final List<String>? icon;
  final String? label;
  final String? tooltip;
  final bool active;
  final VoidCallback? onTap;
  final bool divider;
}

class PixelToolbar extends StatelessWidget {
  const PixelToolbar({super.key, required this.items, this.height = 24});

  final List<PixelToolbarItem> items;
  final double height;

  @override
  Widget build(BuildContext context) {
    final p = PixelTheme.paletteOf(context);
    return Container(
      height: height,
      decoration: BoxDecoration(
        color: p.bg1,
        border: Border(bottom: BorderSide(color: p.borderSoft, width: 1)),
      ),
      child: Row(
        children: [
          const SizedBox(width: 4),
          for (final item in items)
            item.divider
                ? Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: SizedBox(
                      width: 1,
                      height: 12,
                      child: ColoredBox(color: p.borderSoft),
                    ),
                  )
                : _ToolbarCell(item: item, height: height),
          const Spacer(),
        ],
      ),
    );
  }
}

class _ToolbarCell extends StatefulWidget {
  const _ToolbarCell({required this.item, required this.height});

  final PixelToolbarItem item;
  final double height;

  @override
  State<_ToolbarCell> createState() => _ToolbarCellState();
}

class _ToolbarCellState extends State<_ToolbarCell> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final p = PixelTheme.paletteOf(context);
    final t = PixelType.of(context);
    final item = widget.item;
    final fg = item.active ? p.accent : (_hover ? p.text : p.textWeak);

    final cell = GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: item.onTap,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hover = true),
        onExit: (_) => setState(() => _hover = false),
        child: Container(
          height: widget.height,
          padding: EdgeInsets.symmetric(horizontal: item.label == null ? 3 : 5),
          color: item.active ? p.accentWeak : (_hover ? p.bg2 : null),
          alignment: Alignment.center,
          child: item.icon != null
              ? PixelIcon(item.icon!, size: 12, color: fg)
              : Text(item.label!, style: t.meta.copyWith(color: fg)),
        ),
      ),
    );

    if (item.tooltip == null) return cell;
    return Tooltip(
      message: item.tooltip!,
      waitDuration: const Duration(milliseconds: 400),
      child: cell,
    );
  }
}

// ────────────────────────────── 斜杠菜单 ──────────────────────────────

class PixelSlashItem {
  const PixelSlashItem(this.label, {this.icon, this.hint, this.onTap});

  final String label;
  final List<String>? icon;
  final String? hint;
  final VoidCallback? onTap;
}

class PixelSlashMenu extends StatelessWidget {
  const PixelSlashMenu({
    super.key,
    required this.items,
    this.width = 236,
    this.query = '',
    this.active = 0,
  });

  final List<PixelSlashItem> items;
  final double width;
  final String query;
  final int active;

  @override
  Widget build(BuildContext context) {
    final p = PixelTheme.paletteOf(context);
    final t = PixelType.of(context);

    return SizedBox(
      width: width,
      child: PixelBox(
        fill: p.bg2,
        border: p.border,
        shadow: p.hardShadow,
        padding: const EdgeInsets.all(2),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(5, 3, 5, 4),
              child: Row(
                children: [
                  PixelIcon(PixelIcons.search, size: 12, color: p.textDim),
                  const SizedBox(width: 4),
                  Text(
                    query.isEmpty ? '插入…' : '/$query',
                    style: t.meta.copyWith(
                      color: query.isEmpty ? p.textDim : p.text,
                    ),
                  ),
                ],
              ),
            ),
            PixelDivider(color: p.borderSoft),
            for (var i = 0; i < items.length; i++)
              Container(
                height: 22,
                padding: const EdgeInsets.symmetric(horizontal: 5),
                color: i == active ? p.accentWeak : null,
                child: Row(
                  children: [
                    SizedBox(
                      width: 12,
                      child: items[i].icon == null
                          ? null
                          : PixelIcon(
                              items[i].icon!,
                              size: 12,
                              color: i == active ? p.accent : p.textWeak,
                            ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        items[i].label,
                        style: t.meta.copyWith(
                          color: i == active ? p.accent : p.text,
                        ),
                      ),
                    ),
                    if (items[i].hint != null)
                      Text(
                        items[i].hint!,
                        style: t.meta.copyWith(color: p.textDim),
                      ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

// ────────────────────────────── 命中高亮 ──────────────────────────────

class PixelHighlighted extends StatelessWidget {
  const PixelHighlighted(
    this.text, {
    super.key,
    required this.query,
    this.active = -1,
  });

  final String text;
  final String query;

  /// 第几个命中用主色实心（0 起），其余用淡底
  final int active;

  @override
  Widget build(BuildContext context) {
    final p = PixelTheme.paletteOf(context);
    final t = PixelType.of(context);
    final base = t.meta;

    if (query.isEmpty) return Text(text, style: base);

    final spans = <TextSpan>[];
    var i = 0;
    var hit = 0;
    while (true) {
      final at = text.indexOf(query, i);
      if (at < 0) {
        spans.add(TextSpan(text: text.substring(i)));
        break;
      }
      if (at > i) spans.add(TextSpan(text: text.substring(i, at)));
      final isActive = hit == active;
      spans.add(
        TextSpan(
          text: query,
          style: TextStyle(
            color: isActive ? p.onAccent : p.text,
            backgroundColor: isActive ? p.accent : p.accentWeak,
          ),
        ),
      );
      hit++;
      i = at + query.length;
    }

    return Text.rich(TextSpan(style: base, children: spans));
  }
}

// ────────────────────────────── 标签选择器 ──────────────────────────────

class PixelTagPicker extends StatelessWidget {
  const PixelTagPicker({
    super.key,
    required this.tags,
    required this.selected,
    required this.onToggle,
    this.onAdd,
    this.accent,
  });

  final List<String> tags;
  final Set<String> selected;
  final ValueChanged<String> onToggle;
  final VoidCallback? onAdd;
  final Color? accent;

  @override
  Widget build(BuildContext context) {
    final p = PixelTheme.paletteOf(context);
    final t = PixelType.of(context);
    final c = accent ?? p.accent;

    return Wrap(
      spacing: 4,
      runSpacing: 4,
      children: [
        for (final tag in tags)
          GestureDetector(
            onTap: () => onToggle(tag),
            child: Container(
              height: 18,
              padding: const EdgeInsets.symmetric(horizontal: 5),
              decoration: BoxDecoration(
                color: selected.contains(tag)
                    ? c.withValues(alpha: 0.22)
                    : null,
                border: Border.all(
                  color: selected.contains(tag) ? c : p.borderSoft,
                  width: 1,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (selected.contains(tag)) ...[
                    PixelDots(PixelIcons.check, color: c),
                    const SizedBox(width: 3),
                  ],
                  Text(
                    tag,
                    style: t.meta.copyWith(
                      color: selected.contains(tag) ? c : p.textWeak,
                    ),
                  ),
                ],
              ),
            ),
          ),
        if (onAdd != null)
          GestureDetector(
            onTap: onAdd,
            child: Container(
              height: 18,
              padding: const EdgeInsets.symmetric(horizontal: 5),
              decoration: BoxDecoration(
                border: Border.all(color: p.borderSoft, width: 1),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  PixelDots(PixelIcons.plus, color: p.textDim),
                  const SizedBox(width: 3),
                  Text('新标签', style: t.meta.copyWith(color: p.textDim)),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
