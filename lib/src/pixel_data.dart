import 'package:flutter/material.dart';

import 'pixel_paint.dart';
import 'pixel_theme.dart';

/// 数据类控件：表格、树、时间轴。
///
/// 都用 2px 网格对齐：行高 18/20、缩进 12、点 5×5，全部整数。

// ────────────────────────────── 表格 ──────────────────────────────

class PixelTableColumn {
  const PixelTableColumn(
    this.label, {
    this.flex = 1,
    this.numeric = false,
    this.sortable = false,
  });

  final String label;
  final int flex;
  final bool numeric;
  final bool sortable;
}

class PixelTable extends StatelessWidget {
  const PixelTable({
    super.key,
    required this.columns,
    required this.rows,
    this.rowHeight = 20,
    this.headerHeight = 20,
    this.selected = -1,
    this.onSelect,
    this.sortIndex,
    this.ascending = true,
    this.onSort,
    this.zebra = true,
  });

  final List<PixelTableColumn> columns;
  final List<List<String>> rows;
  final double rowHeight;
  final double headerHeight;
  final int selected;
  final ValueChanged<int>? onSelect;
  final int? sortIndex;
  final bool ascending;
  final ValueChanged<int>? onSort;
  final bool zebra;

  @override
  Widget build(BuildContext context) {
    final p = PixelTheme.paletteOf(context);
    final t = PixelType.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          height: headerHeight,
          color: p.bg1,
          padding: const EdgeInsets.symmetric(horizontal: 6),
          child: Row(
            children: [
              for (var i = 0; i < columns.length; i++)
                Expanded(
                  flex: columns[i].flex,
                  child: Padding(
                    padding: EdgeInsets.only(
                      right: i == columns.length - 1 ? 0 : 10,
                    ),
                    child: MouseRegion(
                      cursor: columns[i].sortable
                          ? SystemMouseCursors.click
                          : SystemMouseCursors.basic,
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: columns[i].sortable && onSort != null
                            ? () => onSort!(i)
                            : null,
                        child: Row(
                          mainAxisAlignment: columns[i].numeric
                              ? MainAxisAlignment.end
                              : MainAxisAlignment.start,
                          children: [
                            Text(
                              columns[i].label,
                              style: t.meta.copyWith(color: p.textWeak),
                            ),
                            if (sortIndex == i) ...[
                              const SizedBox(width: 3),
                              Text(
                                ascending ? '▲' : '▼',
                                style: t.meta.copyWith(color: p.accent),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        SizedBox(height: 1, child: ColoredBox(color: p.border)),
        for (var r = 0; r < rows.length; r++)
          _Row(
            height: rowHeight,
            selected: r == selected,
            zebra: zebra && r.isOdd,
            onTap: onSelect == null ? null : () => onSelect!(r),
            children: [
              for (var c = 0; c < columns.length; c++)
                Expanded(
                  flex: columns[c].flex,
                  child: Align(
                    alignment: columns[c].numeric
                        ? Alignment.centerRight
                        : Alignment.centerLeft,
                    child: Padding(
                      padding: EdgeInsets.only(
                        right: c == columns.length - 1 ? 0 : 10,
                      ),
                      child: Text(
                        c < rows[r].length ? rows[r][c] : '',
                        maxLines: 1,
                        overflow: TextOverflow.clip,
                        style: t.meta.copyWith(
                          color: r == selected ? p.accent : p.text,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
      ],
    );
  }
}

class _Row extends StatefulWidget {
  const _Row({
    required this.height,
    required this.children,
    required this.selected,
    required this.zebra,
    required this.onTap,
  });

  final double height;
  final List<Widget> children;
  final bool selected;
  final bool zebra;
  final VoidCallback? onTap;

  @override
  State<_Row> createState() => _RowState();
}

class _RowState extends State<_Row> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final p = PixelTheme.paletteOf(context);
    final fill = widget.selected
        ? p.accentWeak
        : (_hover && widget.onTap != null
              ? p.bg1
              : (widget.zebra ? p.bg1.withValues(alpha: 0.55) : null));

    return MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      cursor: widget.onTap == null
          ? SystemMouseCursors.basic
          : SystemMouseCursors.click,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: Container(
          height: widget.height,
          color: fill,
          padding: const EdgeInsets.symmetric(horizontal: 6),
          child: Row(children: widget.children),
        ),
      ),
    );
  }
}

// ────────────────────────────── 树 ──────────────────────────────

class PixelTreeNode {
  const PixelTreeNode(
    this.label, {
    this.icon,
    this.meta,
    this.children = const [],
    this.selected = false,
  });

  final String label;
  final List<String>? icon;
  final String? meta;
  final List<PixelTreeNode> children;
  final bool selected;

  bool get isBranch => children.isNotEmpty;
}

class PixelTree extends StatefulWidget {
  const PixelTree({
    super.key,
    required this.nodes,
    this.rowHeight = 20,
    this.indent = 12,
    this.expandedPaths,
    this.onTap,
  });

  final List<PixelTreeNode> nodes;
  final double rowHeight;
  final double indent;

  /// 初始展开的路径，如 {'/日记/', '/日记/2026-12/'}
  final Set<String>? expandedPaths;
  final ValueChanged<String>? onTap;

  @override
  State<PixelTree> createState() => _PixelTreeState();
}

class _PixelTreeState extends State<PixelTree> {
  late final Set<String> _open = {...?widget.expandedPaths};

  void _toggle(String path) {
    setState(() {
      if (!_open.remove(path)) _open.add(path);
    });
  }

  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[];
    void walk(List<PixelTreeNode> nodes, int depth, String parent) {
      for (final node in nodes) {
        final path = '$parent${node.label}/';
        final open = _open.contains(path);
        rows.add(
          _TreeRow(
            node: node,
            depth: depth,
            indent: widget.indent,
            height: widget.rowHeight,
            open: open,
            onToggle: node.isBranch ? () => _toggle(path) : null,
            onTap: widget.onTap == null ? null : () => widget.onTap!(path),
          ),
        );
        if (node.isBranch && open) walk(node.children, depth + 1, path);
      }
    }

    walk(widget.nodes, 0, '/');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: rows,
    );
  }
}

class _TreeRow extends StatefulWidget {
  const _TreeRow({
    required this.node,
    required this.depth,
    required this.indent,
    required this.height,
    required this.open,
    required this.onToggle,
    required this.onTap,
  });

  final PixelTreeNode node;
  final int depth;
  final double indent;
  final double height;
  final bool open;
  final VoidCallback? onToggle;
  final VoidCallback? onTap;

  @override
  State<_TreeRow> createState() => _TreeRowState();
}

class _TreeRowState extends State<_TreeRow> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final p = PixelTheme.paletteOf(context);
    final t = PixelType.of(context);
    final node = widget.node;
    final fg = node.selected ? p.accent : p.text;

    return MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: Container(
          height: widget.height,
          padding: EdgeInsets.only(left: 4 + widget.depth * widget.indent),
          color: node.selected
              ? p.accentWeak
              : (_hover ? p.bg1 : Colors.transparent),
          child: Row(
            children: [
              SizedBox(
                width: 12,
                child: widget.onToggle == null
                    ? null
                    : GestureDetector(
                        onTap: widget.onToggle,
                        child: Center(
                          child: PixelIcon(
                            widget.open
                                ? PixelIcons.chevronDown
                                : PixelIcons.chevronRight,
                            size: 12,
                            color: p.textDim,
                          ),
                        ),
                      ),
              ),
              const SizedBox(width: 2),
              if (node.icon != null) ...[
                PixelIcon(
                  node.icon!,
                  size: 12,
                  color: node.selected ? p.accent : p.textWeak,
                ),
                const SizedBox(width: 5),
              ],
              Expanded(
                child: Text(
                  node.label,
                  maxLines: 1,
                  overflow: TextOverflow.clip,
                  style: t.meta.copyWith(color: fg),
                ),
              ),
              if (node.meta != null)
                Text(node.meta!, style: t.meta.copyWith(color: p.textDim)),
              const SizedBox(width: 4),
            ],
          ),
        ),
      ),
    );
  }
}

// ────────────────────────────── 时间轴 ──────────────────────────────

class PixelTimelineItem {
  const PixelTimelineItem(
    this.time,
    this.title, {
    this.detail,
    this.active = false,
  });

  final String time;
  final String title;
  final String? detail;
  final bool active;
}

class PixelTimeline extends StatelessWidget {
  const PixelTimeline({super.key, required this.items, this.timeWidth = 44});

  final List<PixelTimelineItem> items;
  final double timeWidth;

  @override
  Widget build(BuildContext context) {
    final p = PixelTheme.paletteOf(context);
    final t = PixelType.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < items.length; i++)
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  width: timeWidth,
                  child: Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(
                      items[i].time,
                      style: t.meta.copyWith(color: p.textDim),
                    ),
                  ),
                ),
                SizedBox(
                  width: 13,
                  child: Column(
                    children: [
                      SizedBox(
                        height: 6,
                        child: Center(
                          child: SizedBox(
                            width: 7,
                            height: 7,
                            child: CustomPaint(
                              painter: _DotPainter(
                                color: items[i].active ? p.accent : p.border,
                                filled: items[i].active,
                              ),
                            ),
                          ),
                        ),
                      ),
                      Expanded(
                        child: i == items.length - 1
                            ? const SizedBox.shrink()
                            : SizedBox(
                                width: 1,
                                height: double.infinity,
                                child: ColoredBox(color: p.borderSoft),
                              ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          items[i].title,
                          style: t.meta.copyWith(
                            color: items[i].active ? p.accent : p.text,
                          ),
                        ),
                        if (items[i].detail != null) ...[
                          const SizedBox(height: 1),
                          Text(
                            items[i].detail!,
                            style: t.meta.copyWith(color: p.textDim),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _DotPainter extends CustomPainter {
  _DotPainter({required this.color, required this.filled});

  final Color color;
  final bool filled;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..isAntiAlias = false;
    if (filled) {
      canvas.drawRect(Offset.zero & size, paint);
    } else {
      // 空心：四条 1px 边拼成方框，全工程不用 stroke
      canvas.drawRect(const Rect.fromLTWH(0, 0, 7, 1), paint);
      canvas.drawRect(const Rect.fromLTWH(0, 6, 7, 1), paint);
      canvas.drawRect(const Rect.fromLTWH(0, 0, 1, 7), paint);
      canvas.drawRect(const Rect.fromLTWH(6, 0, 1, 7), paint);
    }
  }

  @override
  bool shouldRepaint(_DotPainter old) =>
      old.color != color || old.filled != filled;
}
