import 'dart:async';

import 'package:flutter/material.dart';

import 'pixel_overlay.dart';
import 'pixel_paint.dart';
import 'pixel_theme.dart';
import 'pixel_widgets.dart';

/// 表单类像素控件：复选、单选、开关、下拉、滑块、进度、步进。
/// 尺寸全部是美术像素整数，反馈靠「位移 1px / 填充反色」，不做插值动画。

const List<String> _tick = ['....#', '...##', '#.##.', '###..', '.#...'];

/// 复选框：选中＝主色填充 + 反白勾，未选＝空框。
class PixelCheckbox extends StatelessWidget {
  const PixelCheckbox({
    super.key,
    required this.value,
    required this.onChanged,
    this.label,
    this.enabled = true,
  });

  final bool value;
  final ValueChanged<bool>? onChanged;
  final String? label;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final p = PixelTheme.paletteOf(context);
    final t = PixelType.of(context);
    final active = enabled && onChanged != null;

    final box = GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: active ? () => onChanged!(!value) : null,
      child: MouseRegion(
        cursor: active ? SystemMouseCursors.click : SystemMouseCursors.basic,
        child: SizedBox(
          width: 12,
          height: 12,
          child: CustomPaint(
            painter: PixelPanelPainter(
              fill: value ? (enabled ? p.accent : p.accentWeak) : p.bg2,
              border: value ? (p.isDark ? p.accentWeak : p.border) : p.border,
              corner: 1,
            ),
            child: value
                ? Center(
                    child: PixelDots(
                      _tick,
                      scale: 2,
                      color: enabled ? p.onAccent : p.bg1,
                    ),
                  )
                : null,
          ),
        ),
      ),
    );

    if (label == null) return box;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: active ? () => onChanged!(!value) : null,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          box,
          const SizedBox(width: 6),
          Text(label!, style: enabled ? t.label : t.meta),
        ],
      ),
    );
  }
}

/// 单选框：沿用方框语言，选中＝框内 6×6 实心块（不用圆点，圆点会破坏像素网格）。
class PixelRadio<T> extends StatelessWidget {
  const PixelRadio({
    super.key,
    required this.value,
    required this.groupValue,
    required this.onChanged,
    this.label,
    this.enabled = true,
  });

  final T value;
  final T? groupValue;
  final ValueChanged<T>? onChanged;
  final String? label;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final p = PixelTheme.paletteOf(context);
    final t = PixelType.of(context);
    final active = enabled && onChanged != null;
    final selected = value == groupValue;

    final box = GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: active ? () => onChanged!(value) : null,
      child: MouseRegion(
        cursor: active ? SystemMouseCursors.click : SystemMouseCursors.basic,
        child: SizedBox(
          width: 12,
          height: 12,
          child: CustomPaint(
            painter: PixelPanelPainter(
              fill: p.bg2,
              border: selected ? p.accent : p.border,
              corner: 1,
            ),
            child: selected
                ? Align(
                    alignment: Alignment.topLeft,
                    child: Padding(
                      padding: const EdgeInsets.all(3),
                      child: SizedBox(
                        width: 6,
                        height: 6,
                        child: ColoredBox(
                          color: enabled ? p.accent : p.accentWeak,
                        ),
                      ),
                    ),
                  )
                : null,
          ),
        ),
      ),
    );

    if (label == null) return box;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: active ? () => onChanged!(value) : null,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          box,
          const SizedBox(width: 6),
          Text(label!, style: enabled ? t.label : t.meta),
        ],
      ),
    );
  }
}

/// 开关：轨道 + 木块滑块，两个位置都是整数值，没有滑动过程。
class PixelSwitch extends StatelessWidget {
  const PixelSwitch({
    super.key,
    required this.value,
    required this.onChanged,
    this.enabled = true,
  });

  final bool value;
  final ValueChanged<bool>? onChanged;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final p = PixelTheme.paletteOf(context);
    final active = enabled && onChanged != null;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: active ? () => onChanged!(!value) : null,
      child: MouseRegion(
        cursor: active ? SystemMouseCursors.click : SystemMouseCursors.basic,
        child: SizedBox(
          width: 26,
          height: 14,
          child: CustomPaint(
            painter: PixelPanelPainter(
              fill: value ? p.accentWeak : p.bg2,
              border: value ? p.accent : p.border,
              corner: 1,
            ),
            child: Padding(
              padding: const EdgeInsets.all(2),
              child: Align(
                alignment: value ? Alignment.centerRight : Alignment.centerLeft,
                child: SizedBox(
                  width: 10,
                  height: 10,
                  child: CustomPaint(
                    painter: PixelPanelPainter(
                      fill: value ? p.accent : p.borderSoft,
                      border: value
                          ? (p.isDark ? p.accentWeak : p.border)
                          : p.border,
                      corner: 0,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 滑块：轨道上每 6px 一个 1×2 刻度，滑块是 6×12 木块，拖动按整数格吸附。
class PixelSlider extends StatefulWidget {
  const PixelSlider({
    super.key,
    required this.value,
    required this.onChanged,
    this.min = 0,
    this.max = 100,
    this.step,
    this.enabled = true,
  });

  final double value;
  final ValueChanged<double>? onChanged;
  final double min;
  final double max;
  final double? step;
  final bool enabled;

  @override
  State<PixelSlider> createState() => _PixelSliderState();
}

class _PixelSliderState extends State<PixelSlider> {
  void _emit(double dx, double width) {
    final onChanged = widget.onChanged;
    if (onChanged == null || !widget.enabled) return;
    final usable = width - 6;
    if (usable <= 0) return;
    var t = (dx - 3) / usable;
    t = t.clamp(0.0, 1.0);
    var v = widget.min + t * (widget.max - widget.min);
    final step = widget.step;
    if (step != null && step > 0) {
      v = (v / step).roundToDouble() * step;
    }
    v = v.clamp(widget.min, widget.max);
    if (v != widget.value) onChanged(v);
  }

  @override
  Widget build(BuildContext context) {
    final p = PixelTheme.paletteOf(context);
    final enabled = widget.enabled && widget.onChanged != null;
    final span = widget.max - widget.min;
    final t = span == 0
        ? 0.0
        : ((widget.value - widget.min) / span).clamp(0.0, 1.0);

    return LayoutBuilder(
      builder: (context, c) {
        final w = c.maxWidth;
        final usable = w - 6;
        final thumbX = (usable * t).roundToDouble();

        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (d) => _emit(d.localPosition.dx, w),
          onHorizontalDragStart: (d) => _emit(d.localPosition.dx, w),
          onHorizontalDragUpdate: (d) => _emit(d.localPosition.dx, w),
          child: MouseRegion(
            cursor: enabled
                ? SystemMouseCursors.resizeLeftRight
                : SystemMouseCursors.basic,
            child: SizedBox(
              height: 14,
              child: CustomPaint(
                painter: _SliderPainter(
                  track: enabled ? p.borderSoft : p.borderSoft,
                  fill: enabled ? p.accent : p.accentWeak,
                  tick: p.borderSoft,
                  progress: thumbX + 3,
                  width: w,
                ),
                child: Stack(
                  children: [
                    Positioned(
                      left: thumbX,
                      top: 1,
                      child: SizedBox(
                        width: 6,
                        height: 12,
                        child: CustomPaint(
                          painter: PixelPanelPainter(
                            fill: enabled ? p.bg2 : p.bg1,
                            border: enabled ? p.border : p.borderSoft,
                            corner: 0,
                          ),
                          child: Center(
                            child: SizedBox(
                              width: 2,
                              height: 6,
                              child: ColoredBox(
                                color: enabled ? p.accent : p.borderSoft,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _SliderPainter extends CustomPainter {
  const _SliderPainter({
    required this.track,
    required this.fill,
    required this.tick,
    required this.progress,
    required this.width,
  });

  final Color track;
  final Color fill;
  final Color tick;
  final double progress;
  final double width;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..isAntiAlias = false;
    const y = 6.0;
    // 刻度：每 6px 一个 1×2 的点，压在下半部分
    paint.color = tick;
    for (var x = 3.0; x < size.width - 2; x += 6) {
      canvas.drawRect(Rect.fromLTWH(x, 10, 1, 2), paint);
    }
    paint.color = track;
    canvas.drawRect(Rect.fromLTWH(3, y, size.width - 6, 2), paint);
    paint.color = fill;
    canvas.drawRect(
      Rect.fromLTWH(3, y, (progress - 3).clamp(0.0, size.width - 6), 2),
      paint,
    );
  }

  @override
  bool shouldRepaint(_SliderPainter old) =>
      old.progress != progress || old.fill != fill || old.width != width;
}

/// 进度条：分段方块，每段 4px、间隔 2px。value 为 null 时跑不确定进度。
class PixelProgress extends StatefulWidget {
  const PixelProgress({super.key, this.value, this.height = 10});

  final double? value;
  final double height;

  @override
  State<PixelProgress> createState() => _PixelProgressState();
}

class _PixelProgressState extends State<PixelProgress> {
  Timer? _timer;
  int _phase = 0;

  bool get _indeterminate => widget.value == null;

  @override
  void initState() {
    super.initState();
    _syncTimer();
  }

  @override
  void didUpdateWidget(PixelProgress old) {
    super.didUpdateWidget(old);
    _syncTimer();
  }

  void _syncTimer() {
    if (_indeterminate && _timer == null && !PixelMotion.reduceMotion) {
      _timer = Timer.periodic(const Duration(milliseconds: 110), (_) {
        if (mounted) setState(() => _phase++);
      });
    } else if (!_indeterminate && _timer != null) {
      _timer!.cancel();
      _timer = null;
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
    return SizedBox(
      height: widget.height,
      child: CustomPaint(
        painter: PixelPanelPainter(
          fill: p.bg2,
          border: p.borderSoft,
          corner: 1,
        ),
        child: LayoutBuilder(
          builder: (context, c) {
            final inner = c.maxWidth - 4;
            final count = inner <= 0 ? 0 : ((inner + 2) / 6).floor();
            final v = widget.value;
            final lit = count == 0
                ? 0
                : v == null
                ? 3
                : (v.clamp(0.0, 1.0) * count).round();
            final start = v == null ? _phase % (count + 3) - 3 : 0;

            return Stack(
              children: [
                for (var i = 0; i < count; i++)
                  Positioned(
                    left: 2 + i * 6.0,
                    top: 3,
                    child: SizedBox(
                      width: 4,
                      height: widget.height - 6,
                      child: ColoredBox(
                        color: v == null
                            ? (i >= start && i < start + 3
                                  ? p.accent
                                  : p.borderSoft)
                            : (i < lit ? p.accent : p.borderSoft),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// 数字步进：减 / 值 / 加，逻辑边界处自动置灰。
class PixelStepper extends StatelessWidget {
  const PixelStepper({
    super.key,
    required this.value,
    required this.onChanged,
    this.min = 0,
    this.max = 999,
    this.step = 1,
    this.width = 34,
  });

  final int value;
  final ValueChanged<int>? onChanged;
  final int min;
  final int max;
  final int step;
  final double width;

  @override
  Widget build(BuildContext context) {
    final p = PixelTheme.paletteOf(context);
    final t = PixelType.of(context);
    final canMinus = value > min;
    final canPlus = value < max;

    Widget cell(String label, VoidCallback? onTap, {bool highlight = false}) {
      final enabled = onTap != null;
      return GestureDetector(
        onTap: onTap,
        child: MouseRegion(
          cursor: enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
          child: SizedBox(
            width: 18,
            height: 18,
            child: CustomPaint(
              painter: PixelPanelPainter(
                fill: highlight ? (enabled ? p.accent : p.accentWeak) : p.bg2,
                border: enabled ? p.border : p.borderSoft,
                corner: 1,
              ),
              child: Center(
                child: Text(
                  label,
                  style: t.label.copyWith(
                    foreground: _flatPaint(
                      highlight
                          ? (enabled ? p.onAccent : p.bg1)
                          : (enabled ? p.text : p.textDim),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        cell(
          '−',
          canMinus && onChanged != null ? () => onChanged!(value - step) : null,
        ),
        Container(
          width: width,
          height: 18,
          decoration: BoxDecoration(
            border: Border.all(color: p.borderSoft, width: 1),
          ),
          alignment: Alignment.center,
          child: Text('$value', style: t.label),
        ),
        cell(
          '+',
          canPlus && onChanged != null ? () => onChanged!(value + step) : null,
        ),
      ],
    );
  }

  Paint _flatPaint(Color c) => Paint()
    ..color = c
    ..isAntiAlias = false;
}

/// 下拉：菜单挂在画布内的浮层宿主上，坐标用 localToGlobal(ancestor: host) 换算，
/// 所以整屏缩放不会把它甩到别处。
class PixelDropdown<T> extends StatefulWidget {
  const PixelDropdown({
    super.key,
    required this.options,
    required this.value,
    required this.onChanged,
    this.width,
    this.height = 22,
  });

  final List<(String label, T value)> options;
  final T value;
  final ValueChanged<T> onChanged;
  final double? width;
  final double height;

  @override
  State<PixelDropdown<T>> createState() => _PixelDropdownState<T>();
}

class _PixelDropdownState<T> extends State<PixelDropdown<T>> {
  final GlobalKey _trigger = GlobalKey();
  bool _hover = false;

  void _open() {
    final overlay = PixelOverlay.of(context);
    final box = _trigger.currentContext!.findRenderObject() as RenderBox;
    final at = overlay.localOf(_trigger);
    final w = widget.width ?? box.size.width;
    overlay.showAt(
      at + Offset(0, widget.height + 2),
      SizedBox(
        width: w,
        child: PixelBox(
          fill: PixelTheme.paletteOf(context).bg2,
          border: PixelTheme.paletteOf(context).border,
          shadow: PixelTheme.paletteOf(context).hardShadow,
          corner: 1,
          padding: const EdgeInsets.all(2),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final o in widget.options)
                _MenuRow(
                  label: o.$1,
                  selected: o.$2 == widget.value,
                  onTap: () {
                    widget.onChanged(o.$2);
                    overlay.hide();
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = PixelTheme.paletteOf(context);
    final t = PixelType.of(context);
    String? current;
    for (final o in widget.options) {
      if (o.$2 == widget.value) {
        current = o.$1;
        break;
      }
    }

    return GestureDetector(
      key: _trigger,
      onTap: _open,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hover = true),
        onExit: (_) => setState(() => _hover = false),
        child: SizedBox(
          width: widget.width,
          height: widget.height,
          child: CustomPaint(
            painter: PixelPanelPainter(
              fill: _hover ? p.bg1 : p.bg2,
              border: p.border,
              corner: 1,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      current ?? '请选择',
                      style: current == null ? t.meta : t.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  PixelDots(PixelIcons.chevronDown, color: p.textWeak),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _MenuRow extends StatefulWidget {
  const _MenuRow({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  State<_MenuRow> createState() => _MenuRowState();
}

class _MenuRowState extends State<_MenuRow> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final p = PixelTheme.paletteOf(context);
    final t = PixelType.of(context);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: widget.onTap,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hover = true),
        onExit: (_) => setState(() => _hover = false),
        child: Container(
          height: 20,
          color: _hover ? p.bg1 : const Color(0x00000000),
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Row(
            children: [
              SizedBox(
                width: 8,
                child: widget.selected
                    ? SizedBox(
                        width: 4,
                        height: 4,
                        child: ColoredBox(color: p.accent),
                      )
                    : null,
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  widget.label,
                  style: widget.selected ? t.label : t.bodyWeak,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
