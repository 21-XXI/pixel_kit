import 'package:flutter/widgets.dart';

import 'pixel_theme.dart';

/// 阶梯圆角矩形：四个角各切成 [corner] 级台阶。
///
/// 像素风不能有平滑圆弧，圆角要靠「阶梯」表示；台阶数越多越接近圆，
/// 2~3 级最有 8bit 味道。
Path pixelRectPath(Rect r, {int corner = Px.corner}) {
  final c = corner.clamp(0, 8);
  if (c == 0) {
    return Path()..addRect(r);
  }
  final l = r.left;
  final t = r.top;
  final rr = r.right;
  final b = r.bottom;
  final path = Path()..moveTo(l + c, t);
  path.lineTo(rr - c, t);

  for (var i = 0; i < c; i++) {
    path.lineTo(rr - c + i, t + i);
    path.lineTo(rr - c + i, t + i + 1);
    path.lineTo(rr - c + i + 1, t + i + 1);
  }
  path.lineTo(rr, b - c);

  for (var i = 0; i < c; i++) {
    path.lineTo(rr - i, b - c + i);
    path.lineTo(rr - i - 1, b - c + i);
    path.lineTo(rr - i - 1, b - c + i + 1);
  }
  path.lineTo(l + c, b);

  for (var i = 0; i < c; i++) {
    path.lineTo(l + c - i, b - i);
    path.lineTo(l + c - i, b - i - 1);
    path.lineTo(l + c - i - 1, b - i - 1);
  }
  path.lineTo(l, t + c);

  for (var i = 0; i < c; i++) {
    path.lineTo(l + i, t + c - i);
    path.lineTo(l + i + 1, t + c - i);
    path.lineTo(l + i + 1, t + c - i - 1);
  }
  path.close();
  return path;
}

/// 面板背景：硬阴影 → 描边 → 填充。
///
/// 全部用「填充」而不是描边笔触：stroke 会把 1px 画在路径中线上，
/// 一旦缩放比是奇数就会糊成 1.5px；描边改用「外框填色 + 内框挖空」，
/// 边缘永远落在整数像素上。
class PixelPanelPainter extends CustomPainter {
  const PixelPanelPainter({
    required this.fill,
    this.border,
    this.shadowColor,
    this.shadowOffset = 0,
    this.corner = Px.corner,
    this.borderWidth = 1,
    this.edge = PixelEdge.line,
    this.bevel,
  });

  final Color fill;
  final Color? border;
  final Color? shadowColor;
  final int shadowOffset;
  final int corner;
  final int borderWidth;
  final PixelEdge edge;

  /// 浮雕高光色，只在 [PixelEdge.emboss] 下用到
  final Color? bevel;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final paint = Paint()..isAntiAlias = false;

    // 纯色块：不描边、不投影，只有填充
    if (edge == PixelEdge.flat) {
      paint.color = fill;
      canvas.drawPath(pixelRectPath(rect, corner: corner), paint);
      return;
    }

    // 浮雕没有投影，凸起全靠线条
    final useShadow = edge == PixelEdge.line && shadowColor != null;
    if (useShadow && shadowOffset > 0) {
      paint.color = shadowColor!;
      canvas.drawPath(
        pixelRectPath(
          rect.shift(Offset(shadowOffset.toDouble(), shadowOffset.toDouble())),
          corner: corner,
        ),
        paint,
      );
    }

    final hasBorder = border != null && borderWidth > 0;
    if (edge == PixelEdge.emboss) {
      // 浮雕：只占 1px 的一圈边框，左上亮、右下暗。
      // 不再在描边内侧叠第二圈，20px 高的按钮上双圈会糊成一坨。
      paint.color = fill;
      canvas.drawPath(pixelRectPath(rect, corner: corner), paint);

      canvas.save();
      canvas.clipPath(pixelRectPath(rect, corner: corner));
      final w = size.width;
      final h = size.height;
      paint.color = bevel ?? fill;
      canvas.drawRect(Rect.fromLTWH(0, 0, w, 1), paint);
      canvas.drawRect(Rect.fromLTWH(0, 0, 1, h), paint);
      paint.color = border ?? bevel ?? fill;
      canvas.drawRect(Rect.fromLTWH(0, h - 1, w, 1), paint);
      canvas.drawRect(Rect.fromLTWH(w - 1, 0, 1, h), paint);
      canvas.restore();
      return;
    }

    if (hasBorder) {
      paint.color = border!;
      canvas.drawPath(pixelRectPath(rect, corner: corner), paint);
      paint.color = fill;
      canvas.drawPath(
        pixelRectPath(
          rect.deflate(borderWidth.toDouble()),
          corner: (corner - borderWidth).clamp(0, 8),
        ),
        paint,
      );
    } else {
      paint.color = fill;
      canvas.drawPath(pixelRectPath(rect, corner: corner), paint);
    }
  }

  @override
  bool shouldRepaint(PixelPanelPainter old) =>
      old.fill != fill ||
      old.border != border ||
      old.shadowColor != shadowColor ||
      old.shadowOffset != shadowOffset ||
      old.corner != corner ||
      old.borderWidth != borderWidth ||
      old.edge != edge ||
      old.bevel != bevel;
}

/// 1px 分隔线，可选虚线。像素风的虚线是「2 on / 2 off」，
/// 跟 4px 网格对齐，缩放后不会出现半截点。
class PixelDividerPainter extends CustomPainter {
  const PixelDividerPainter({
    required this.color,
    this.dashed = false,
    this.dash = 2,
    this.gap = 2,
  });

  final Color color;
  final bool dashed;
  final int dash;
  final int gap;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..isAntiAlias = false;
    if (!dashed) {
      canvas.drawRect(Rect.fromLTWH(0, 0, size.width, 1), paint);
      return;
    }
    var x = 0.0;
    while (x < size.width) {
      final w = ((x + dash) > size.width) ? size.width - x : dash.toDouble();
      canvas.drawRect(Rect.fromLTWH(x, 0, w, 1), paint);
      x += dash + gap;
    }
  }

  @override
  bool shouldRepaint(PixelDividerPainter old) =>
      old.color != color || old.dashed != dashed;
}

/// 手绘图标：每个图标是一张 12×12 的字符点阵，
/// '#' 为实心格。不用字体图标，才能保证每个像素都由我们决定。
abstract final class PixelIcons {
  const PixelIcons._();

  static const List<String> plus = [
    '............',
    '............',
    '.....##.....',
    '.....##.....',
    '.....##.....',
    '.##########.',
    '.##########.',
    '.....##.....',
    '.....##.....',
    '.....##.....',
    '............',
    '............',
  ];

  static const List<String> search = [
    '............',
    '...#####....',
    '..##...##...',
    '.##.....##..',
    '.##.....##..',
    '.##.....##..',
    '..##...##...',
    '...#####....',
    '......###...',
    '.......###..',
    '........##..',
    '............',
  ];

  static const List<String> pencil = [
    '............',
    '.........###',
    '........####',
    '.......####.',
    '......####..',
    '.....####...',
    '....####....',
    '...####.....',
    '..####......',
    '.####.......',
    '.###........',
    '............',
  ];

  static const List<String> sparkle = [
    '............',
    '.....##.....',
    '.....##.....',
    '....####....',
    '..########..',
    '..########..',
    '....####....',
    '.....##.....',
    '.....##.....',
    '...##..##...',
    '............',
    '............',
  ];

  static const List<String> nodes = [
    '............',
    '.....##.....',
    '..##.##.##..',
    '..##.##.##..',
    '.....##.....',
    '............',
    '.....##.....',
    '..##.##.##..',
    '..##.##.##..',
    '.....##.....',
    '............',
    '............',
  ];

  static const List<String> trash = [
    '............',
    '....####....',
    '..########..',
    '............',
    '..########..',
    '..#.#..#.#..',
    '..#.#..#.#..',
    '..#.#..#.#..',
    '..#.#..#.#..',
    '..########..',
    '............',
    '............',
  ];

  static const List<String> sliders = [
    '............',
    '.##########.',
    '....##......',
    '....##......',
    '.##########.',
    '......##....',
    '......##....',
    '.##########.',
    '............',
    '............',
    '............',
    '............',
  ];

  static const List<String> calendar = [
    '............',
    '.##########.',
    '.##########.',
    '.#........#.',
    '.#.##.##.#..',
    '.#.##.##.#..',
    '.#........#.',
    '.#.##.##.#..',
    '.#.##.##.#..',
    '.##########.',
    '............',
    '............',
  ];

  static const List<String> chevronLeft = [
    '............',
    '.......##...',
    '......##....',
    '.....##.....',
    '....##......',
    '...##.......',
    '...##.......',
    '....##......',
    '.....##.....',
    '......##....',
    '.......##...',
    '............',
  ];

  static const List<String> chevronRight = [
    '............',
    '...##.......',
    '....##......',
    '.....##.....',
    '......##....',
    '.......##...',
    '.......##...',
    '......##....',
    '.....##.....',
    '....##......',
    '...##.......',
    '............',
  ];

  static const List<String> chevronDown = [
    '............',
    '............',
    '..##....##..',
    '..##....##..',
    '...##..##...',
    '...##..##...',
    '....####....',
    '....####....',
    '.....##.....',
    '............',
    '............',
    '............',
  ];

  static const List<String> check = [
    '............',
    '..........##',
    '.........##.',
    '........##..',
    '..##...##...',
    '..##..##....',
    '...####.....',
    '....##......',
    '............',
    '............',
    '............',
    '............',
  ];

  static const List<String> close = [
    '............',
    '..##....##..',
    '..##....##..',
    '...##..##...',
    '....####....',
    '....####....',
    '...##..##...',
    '..##....##..',
    '..##....##..',
    '............',
    '............',
    '............',
  ];

  static const List<String> more = [
    '............',
    '............',
    '............',
    '............',
    '............',
    '.##..##..##.',
    '.##..##..##.',
    '............',
    '............',
    '............',
    '............',
    '............',
  ];

  static const List<String> book = [
    '............',
    '..########..',
    '..#......#..',
    '..#.####.#..',
    '..#.#..#.#..',
    '..#.####.#..',
    '..#......#..',
    '..#.####.#..',
    '..#......#..',
    '..########..',
    '............',
    '............',
  ];

  static const List<String> pin = [
    '............',
    '....####....',
    '...##..##...',
    '..##....##..',
    '..##....##..',
    '..##....##..',
    '...##..##...',
    '....####....',
    '.....###....',
    '....###.....',
    '...##.......',
    '............',
  ];

  static const List<String> sun = [
    '............',
    '.#..####..#.',
    '..#.####.#..',
    '...######...',
    '..########..',
    '.##.####.##.',
    '.##.####.##.',
    '..########..',
    '...######...',
    '..#.####.#..',
    '.#..####..#.',
    '............',
  ];

  static const List<String> moon = [
    '............',
    '....####....',
    '...###......',
    '..###.......',
    '..##........',
    '..##........',
    '..##........',
    '..###.......',
    '...###..##..',
    '....######..',
    '............',
    '............',
  ];
}

class PixelIcon extends StatelessWidget {
  const PixelIcon(this.art, {super.key, this.size = 12, this.color});

  final List<String> art;
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size(size, size),
      painter: _PixelIconPainter(
        art,
        color ?? PixelTheme.paletteOf(context).text,
      ),
    );
  }
}

/// 1:1 点阵：每个格固定画成 scale×scale 的方块，不缩放、不插值。
/// 12×12 图标缩小到 6×6 会得到 0.5px 的格子（糊），需要小图时用这个。
class PixelDots extends StatelessWidget {
  const PixelDots(this.art, {super.key, this.scale = 1, this.color});

  final List<String> art;
  final int scale;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final cols = art.isEmpty ? 0 : art.first.length;
    return CustomPaint(
      size: Size((cols * scale).toDouble(), (art.length * scale).toDouble()),
      painter: PixelDotsPainter(
        art,
        color ?? PixelTheme.paletteOf(context).text,
        scale,
      ),
    );
  }
}

class PixelDotsPainter extends CustomPainter {
  const PixelDotsPainter(this.art, this.color, this.scale);

  final List<String> art;
  final Color color;
  final int scale;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..isAntiAlias = false;
    for (var y = 0; y < art.length; y++) {
      final row = art[y];
      for (var x = 0; x < row.length; x++) {
        if (row[x] == '#') {
          canvas.drawRect(
            Rect.fromLTWH(
              (x * scale).toDouble(),
              (y * scale).toDouble(),
              scale.toDouble(),
              scale.toDouble(),
            ),
            paint,
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(PixelDotsPainter old) =>
      old.art != art || old.color != color || old.scale != scale;
}

class _PixelIconPainter extends CustomPainter {
  const _PixelIconPainter(this.art, this.color);

  final List<String> art;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (art.isEmpty) return;
    final rows = art.length;
    final cols = art.first.length;
    final cell = size.width / cols;
    final paint = Paint()
      ..color = color
      ..isAntiAlias = false;
    for (var y = 0; y < rows; y++) {
      final row = art[y];
      for (var x = 0; x < row.length && x < cols; x++) {
        if (row[x] == '#') {
          canvas.drawRect(Rect.fromLTWH(x * cell, y * cell, cell, cell), paint);
        }
      }
    }
  }

  @override
  bool shouldRepaint(_PixelIconPainter old) =>
      old.art != art || old.color != color;
}
