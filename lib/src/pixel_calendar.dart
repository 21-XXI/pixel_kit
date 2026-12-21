import 'package:flutter/material.dart';

import 'pixel_paint.dart';
import 'pixel_theme.dart';
import 'pixel_widgets.dart';

/// 左栏月历：点某天打开/新建那天的日记。
/// 有日记的日期带一个 2×2 的方块点，今天用金色描边，选中用主色填充。
class PixelCalendar extends StatelessWidget {
  const PixelCalendar({
    super.key,
    required this.year,
    required this.month,
    required this.today,
    required this.selectedDay,
    this.markedDays = const <int>{},
    this.onPrev,
    this.onNext,
    this.onToday,
    this.onDayTap,
    this.cellWidth = 24,
    this.cellHeight = 22,
  });

  final int year;
  final int month;
  final int today;
  final int? selectedDay;
  final Set<int> markedDays;
  final VoidCallback? onPrev;
  final VoidCallback? onNext;
  final VoidCallback? onToday;
  final ValueChanged<int>? onDayTap;
  final double cellWidth;
  final double cellHeight;

  static const List<String> _week = ['一', '二', '三', '四', '五', '六', '日'];

  @override
  Widget build(BuildContext context) {
    final p = PixelTheme.paletteOf(context);
    final t = PixelType.of(context);
    final first = DateTime(year, month, 1);
    final days = DateTime(year, month + 1, 0).day;
    // 周一为一周起点：DateTime.weekday 1..7
    final lead = first.weekday - 1;
    final cells = ((lead + days) / 7).ceil() * 7;

    return SizedBox(
      width: cellWidth * 7,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              PixelIconButton(
                icon: PixelIcons.chevronLeft,
                size: 16,
                onPressed: onPrev,
              ),
              Expanded(
                child: Center(child: Text('$year 年 $month 月', style: t.label)),
              ),
              PixelIconButton(
                icon: PixelIcons.chevronRight,
                size: 16,
                onPressed: onNext,
              ),
              const SizedBox(width: 4),
              GestureDetector(
                onTap: onToday,
                child: MouseRegion(
                  cursor: SystemMouseCursors.click,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 2),
                    child: Text('今天', style: t.meta),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              for (final w in _week)
                SizedBox(
                  width: cellWidth,
                  height: 16,
                  child: Center(child: Text(w, style: t.meta)),
                ),
            ],
          ),
          for (var row = 0; row < cells ~/ 7; row++)
            Row(
              children: [
                for (var col = 0; col < 7; col++)
                  _buildCell(context, p, t, row * 7 + col - lead + 1),
              ],
            ),
        ],
      ),
    );
  }

  Widget _buildCell(
    BuildContext context,
    PixelPalette p,
    PixelType t,
    int day,
  ) {
    if (day < 1 || day > DateTime(year, month + 1, 0).day) {
      return SizedBox(width: cellWidth, height: cellHeight);
    }

    final selected = day == selectedDay;
    final isToday = day == today;
    final marked = markedDays.contains(day);

    final fill = selected
        ? p.accent
        : (isToday ? p.bg2 : const Color(0x00000000));
    final border = selected
        ? (p.isDark ? p.accentWeak : p.border)
        : (isToday ? p.gold : null);
    final fg = selected ? p.onAccent : (isToday ? p.gold : p.textWeak);

    return GestureDetector(
      onTap: onDayTap == null ? null : () => onDayTap!(day),
      child: MouseRegion(
        cursor: onDayTap == null
            ? SystemMouseCursors.basic
            : SystemMouseCursors.click,
        child: SizedBox(
          width: cellWidth,
          height: cellHeight,
          child: CustomPaint(
            painter: PixelPanelPainter(fill: fill, border: border, corner: 1),
            child: Stack(
              alignment: Alignment.center,
              children: [
                Padding(
                  padding: const EdgeInsets.only(bottom: 2),
                  child: Text(
                    '$day',
                    style: t.label.copyWith(foreground: _paint(fg)),
                  ),
                ),
                if (marked)
                  Positioned(
                    bottom: 3,
                    child: Container(
                      width: 2,
                      height: 2,
                      color: selected ? p.onAccent : p.gold,
                    ),
                  ),
              ],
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

/// 时间轴里的一条日记。左侧 2px 主色竖条表示选中——
/// 比圆角高亮块更符合像素风的直角语言。
class DiaryTile extends StatefulWidget {
  const DiaryTile({
    super.key,
    required this.title,
    required this.snippet,
    required this.timeLabel,
    required this.dateLabel,
    this.tags = const <String>[],
    this.selected = false,
    this.pinned = false,
    this.onTap,
  });

  final String title;
  final String snippet;
  final String timeLabel;
  final String dateLabel;
  final List<String> tags;
  final bool selected;
  final bool pinned;
  final VoidCallback? onTap;

  @override
  State<DiaryTile> createState() => _DiaryTileState();
}

class _DiaryTileState extends State<DiaryTile> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final p = PixelTheme.paletteOf(context);
    final t = PixelType.of(context);
    final bg = widget.selected
        ? p.bg2
        : (_hover ? p.bg2 : const Color(0x00000000));

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: SizedBox(
          height: 58,
          child: Stack(
            children: [
              Positioned.fill(
                child: CustomPaint(
                  painter: PixelPanelPainter(fill: bg, corner: 1),
                ),
              ),
              if (widget.selected)
                Positioned(
                  left: 0,
                  top: 4,
                  bottom: 4,
                  width: 2,
                  child: ColoredBox(color: p.accent),
                ),
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 5, 6, 5),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        if (widget.pinned) ...[
                          PixelIcon(PixelIcons.pin, size: 10, color: p.gold),
                          const SizedBox(width: 3),
                        ],
                        Expanded(
                          child: Text(
                            widget.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: t.label,
                          ),
                        ),
                        if (widget.tags.isNotEmpty)
                          Text(
                            '#${widget.tags.first}',
                            style: t.meta.copyWith(foreground: _paint(p.green)),
                          ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      widget.snippet,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: t.meta.copyWith(foreground: _paint(p.textWeak)),
                    ),
                    const Spacer(),
                    Row(
                      children: [
                        Text(widget.timeLabel, style: t.meta),
                        const Spacer(),
                        Text(widget.dateLabel, style: t.meta),
                      ],
                    ),
                  ],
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
