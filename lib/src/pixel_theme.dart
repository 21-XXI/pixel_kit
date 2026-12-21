import 'dart:math' as math;

import 'package:flutter/widgets.dart';

/// 所有尺寸常量的单位是「美术像素」(art pixel)，必须是整数。
///
/// 界面先按美术像素排版，最后由 [PixelCanvas] 整体乘以整数倍放大，
/// 这样 1px 描边永远等于 N 个设备像素，不会被半像素切割。
abstract final class Px {
  const Px._();

  static const int line = 1;
  static const int g1 = 2;
  static const int g2 = 4;
  static const int g3 = 6;
  static const int g4 = 8;
  static const int g5 = 12;
  static const int g6 = 16;
  static const int g7 = 24;

  /// 硬阴影偏移
  static const int shadow = 2;

  /// 默认阶梯切角步数
  static const int corner = 2;

  /// 字体原生尺寸（缝合像素字体 12px）
  static const int fs = 12;
  static const int fsTitle = 24;
}

/// 16 色以内的索引式色板：像素风靠「少而硬」的颜色撑画面，
/// 不用渐变、不用透明度叠加。
@immutable
class PixelPalette {
  const PixelPalette({
    required this.isDark,
    required this.bg0,
    required this.bg1,
    required this.bg2,
    required this.border,
    required this.borderSoft,
    required this.text,
    required this.textWeak,
    required this.textDim,
    required this.hardShadow,
    required this.accent,
    required this.accentWeak,
    required this.onAccent,
    required this.gold,
    required this.green,
    required this.red,
    required this.bevel,
  });

  final bool isDark;

  /// 窗口外底色
  final Color bg0;

  /// 面板底色
  final Color bg1;

  /// 抬起层（输入框、卡片）
  final Color bg2;

  /// 主描边
  final Color border;

  /// 弱描边（内部分隔）
  final Color borderSoft;

  final Color text;
  final Color textWeak;
  final Color textDim;

  /// 硬阴影（无模糊）
  final Color hardShadow;

  final Color accent;
  final Color accentWeak;
  final Color onAccent;

  final Color gold;
  final Color green;
  final Color red;

  /// 浮雕亮面：双层描边时内圈上方/左侧那道高光，
  /// 它比 bg2 亮一档，「凸起」才有了光源方向。
  final Color bevel;

  /// 纸墨手账（浅色）：偏暖的纸底 + 墨线，白天长时间看不刺眼。
  /// 这是 v1.0 定稿的浅色方案，立体语言固定为单线 + 硬投影。
  static const PixelPalette paper = PixelPalette(
    isDark: false,
    bg0: Color(0xFFE4DECD),
    bg1: Color(0xFFF6F1E4),
    bg2: Color(0xFFFFFCF3),
    border: Color(0xFF3A3548),
    borderSoft: Color(0xFFD2CAB4),
    text: Color(0xFF242130),
    textWeak: Color(0xFF5D5869),
    textDim: Color(0xFF8C8797),
    hardShadow: Color(0xFFBDB49B),
    accent: Color(0xFF2F5C8C),
    accentWeak: Color(0xFFA9C1DA),
    onAccent: Color(0xFFFFFCF3),
    gold: Color(0xFFC4862A),
    green: Color(0xFF3E7A52),
    red: Color(0xFFB0473D),
    bevel: Color(0xFFFFFFFF),
  );

  /// 暗屏掌机代码风（深色）：终端绿字 + 近黑底，侧栏比编辑区再深一档。
  ///
  /// 和早先那版「夜读」的区别是底色更绿更黑、文字偏绿白，
  /// 侧栏直接用 bg0 而不是 bg1，靠底色差分区而不是靠那根 1px 弱线——
  /// 上一轮实测证明深色下 1px 弱线根本撑不住分区。
  static const PixelPalette code = PixelPalette(
    isDark: true,
    bg0: Color(0xFF080C0A),
    bg1: Color(0xFF11171A),
    bg2: Color(0xFF19211D),
    border: Color(0xFF41725A),
    borderSoft: Color(0xFF25342B),
    text: Color(0xFFD8E8D6),
    textWeak: Color(0xFF95B39C),
    textDim: Color(0xFF5E7A66),
    hardShadow: Color(0xFF030605),
    accent: Color(0xFF6FE08A),
    accentWeak: Color(0xFF234534),
    onAccent: Color(0xFF07120A),
    gold: Color(0xFFE8B454),
    green: Color(0xFF6FE08A),
    red: Color(0xFFE2645C),
    bevel: Color(0xFF35604A),
  );

  /// 冷白蓝图（浅色）：把纸墨的暖底换成冷灰，主色走钢蓝，
  /// 用来验证「换主题不换业务」——同一批控件只换色槽。
  static const PixelPalette slate = PixelPalette(
    isDark: false,
    bg0: Color(0xFFDCE1E6),
    bg1: Color(0xFFEEF1F4),
    bg2: Color(0xFFF9FBFC),
    border: Color(0xFF2C343C),
    borderSoft: Color(0xFFC2CAD2),
    text: Color(0xFF1B2128),
    textWeak: Color(0xFF4E5862),
    textDim: Color(0xFF7B858E),
    hardShadow: Color(0xFFAEB6BF),
    accent: Color(0xFF22648A),
    accentWeak: Color(0xFFA6C7D9),
    onAccent: Color(0xFFF9FBFC),
    gold: Color(0xFFA9761F),
    green: Color(0xFF2E6B4C),
    red: Color(0xFFA5443B),
    bevel: Color(0xFFFFFFFF),
  );

  /// 按明暗取方案。业务代码只需要这两套，不要再新增色板。
  static PixelPalette of({required bool dark}) => dark ? code : paper;
}

/// 一套完整主题 = 色板 + 立体语言 + 放大倍数。
///
/// 主题库以 [PixelThemeSpec] 为唯一单位：业务只认 spec 的 id，
/// 控件只认 [PixelTheme] 里的 palette / edge，换主题就是换一个 spec。
@immutable
class PixelThemeSpec {
  const PixelThemeSpec({
    required this.id,
    required this.name,
    required this.palette,
    this.edge = PixelEdge.line,
    this.devicePixelsPerArt = 2,
  });

  /// 稳定 id，供配置持久化与启动参数使用（不要用中文名做 key）
  final String id;

  /// 展示名，给主题选择器用
  final String name;

  final PixelPalette palette;
  final PixelEdge edge;

  /// 每个美术像素占几个设备像素（整数）。2 标准，3 更粗
  final int devicePixelsPerArt;

  bool get isDark => palette.isDark;

  PixelThemeSpec copyWith({
    String? name,
    PixelPalette? palette,
    PixelEdge? edge,
    int? devicePixelsPerArt,
  }) => PixelThemeSpec(
    id: id,
    name: name ?? this.name,
    palette: palette ?? this.palette,
    edge: edge ?? this.edge,
    devicePixelsPerArt: devicePixelsPerArt ?? this.devicePixelsPerArt,
  );

  @override
  bool operator ==(Object other) =>
      other is PixelThemeSpec &&
      other.id == id &&
      other.palette == palette &&
      other.edge == edge &&
      other.devicePixelsPerArt == devicePixelsPerArt;

  @override
  int get hashCode => Object.hash(id, palette, edge, devicePixelsPerArt);
}

/// 主题注册表。
///
/// 两档注册：
/// 1. **编译期**：这里是三套 `const`，最常见也最省事，加一套 = 加一个 const；
/// 2. **运行时**：[register] 可以在启动后塞进额外主题（比如从用户配置 / 主题包文件读出来的），
///    不用重新编译。此时色板是运行时构造的 `PixelPalette`，不再是 `const`，但控件照样认。
///
/// 不变量：`id` 唯一；`all` 永远先内置、后注册；`byId` 找不到就回落到 `paper`（不抛异常，
/// 免得一个写错的配置把整屏 UI 打死）。
abstract final class PixelThemes {
  const PixelThemes._();

  static const PixelThemeSpec paper = PixelThemeSpec(
    id: 'paper',
    name: '纸墨手账',
    palette: PixelPalette.paper,
  );

  static const PixelThemeSpec code = PixelThemeSpec(
    id: 'code',
    name: '暗屏掌机',
    palette: PixelPalette.code,
  );

  static const PixelThemeSpec slate = PixelThemeSpec(
    id: 'slate',
    name: '冷白蓝图',
    palette: PixelPalette.slate,
  );

  /// 内置三套，编译期常量，顺序即界面顺序。
  static const List<PixelThemeSpec> builtin = [paper, code, slate];

  static final List<PixelThemeSpec> _registered = <PixelThemeSpec>[];

  /// 全部主题：内置在前，运行时注册的在后（[List.unmodifiable] 防外部改写）。
  static List<PixelThemeSpec> get all =>
      List<PixelThemeSpec>.unmodifiable([...builtin, ..._registered]);

  /// 运行时注册一套主题。返回 false 表示 id 冲突（内置 id 也占位，不许覆盖）。
  ///
  /// 用法：从配置里读到 16 个颜色后 `PixelThemes.register(spec)`，
  /// 选择器因为遍历 [all] 会自动多出一项，不需要改 UI。
  static bool register(PixelThemeSpec spec) {
    if (all.any((t) => t.id == spec.id)) return false;
    _registered.add(spec);
    return true;
  }

  /// 注销运行时主题（内置主题不可注销）。正在用它时宿主记得自己切走。
  static bool unregister(String id) {
    final before = _registered.length;
    _registered.removeWhere((t) => t.id == id);
    return _registered.length != before;
  }

  /// 运行时注册的主题 id 列表，供「配置导出 / 清理」用。
  static List<String> get registeredIds =>
      List<String>.unmodifiable(_registered.map((t) => t.id));

  static PixelThemeSpec byId(String? id) {
    for (final t in all) {
      if (t.id == id) return t;
    }
    return paper;
  }

  /// 与 [byId] 相同，但找不到时返回 null——插件卸载、坏配置恢复时不想被悄悄换成纸墨。
  static PixelThemeSpec? tryById(String? id) {
    for (final t in all) {
      if (t.id == id) return t;
    }
    return null;
  }

  /// 启动参数：`--dart-define=PIXEL_START_THEME=code`
  static PixelThemeSpec get initial {
    const theme = String.fromEnvironment('PIXEL_START_THEME');
    if (theme.isNotEmpty) return byId(theme);
    const legacy = String.fromEnvironment('PIXEL_START_PALETTE');
    if (legacy.isNotEmpty) return byId(legacy);
    const dark = bool.fromEnvironment('PIXEL_START_DARK');
    return dark ? code : paper;
  }
}

/// 动效开关：默认全开；截图回归 / 系统「减少动态效果」时关掉。
///
/// 只影响**装饰性**动画（骨架呼吸、加载方块、不定进度条的步进），
/// 不影响真实状态变化——关掉之后界面是静止的，不是不响应。
/// 像素风本来就靠「一帧一帧跳」，没有补间，所以冻结后每一帧都是合法画面。
abstract final class PixelMotion {
  const PixelMotion._();

  /// 置 true 后，库内所有装饰性 Timer 都不启动（已启动的会在下次 dispose 前继续跑，
  /// 所以要在 `runApp` 之前设）。
  static bool reduceMotion = false;
}

/// 控件的立体语言。像素风的「凸起」只有这三种做法，没有第四种。
///
/// v1.0 定稿后全局只用 [PixelEdge.line]。emboss / flat 的实现留着
/// （将来做暗色专属浮雕时还用得上），但业务代码不得直接指定。
enum PixelEdge {
  /// 单线 + 右下 2px 硬投影：像贴纸浮在纸上，干净但偏常见
  line,

  /// 双层浮雕：外框深、内圈上方左侧一道高光，无投影，像老掌机菜单
  emboss,

  /// 无框纯色块：零描边零投影，只靠底色深浅分区
  flat,
}

class PixelTheme extends InheritedWidget {
  const PixelTheme({
    super.key,
    required this.spec,
    required this.scale,
    required super.child,
  });

  /// 当前生效的主题（业务只读，不写）
  final PixelThemeSpec spec;

  /// 每个美术像素对应的逻辑像素数（= 整数设备像素 / dpr）
  final double scale;

  PixelPalette get palette => spec.palette;
  PixelEdge get edge => spec.edge;

  static PixelTheme of(BuildContext context) {
    final t = context.dependOnInheritedWidgetOfExactType<PixelTheme>();
    assert(t != null, 'PixelTheme 未挂载：像素组件必须放在 PixelCanvas 子树里');
    return t!;
  }

  static PixelThemeSpec specOf(BuildContext context) => of(context).spec;

  static PixelPalette paletteOf(BuildContext context) => of(context).palette;

  static PixelEdge edgeOf(BuildContext context) => of(context).edge;

  @override
  bool updateShouldNotify(PixelTheme oldWidget) =>
      oldWidget.spec != spec || oldWidget.scale != scale;
}

/// 整屏整数缩放画布。
///
/// 核心公式：一个美术像素 = [devicePixelsPerArt] 个「设备像素」。
/// 逻辑缩放比 = devicePixelsPerArt / dpr，虚拟画布尺寸 = 物理尺寸 / devicePixelsPerArt。
/// 所以无论系统缩放是 100% / 125% / 150%，1px 描边都正好落在整数设备像素上，
/// 鼠标也不会落在半像素上；而虚拟分辨率只跟物理分辨率有关，跟 DPI 无关。
class PixelCanvas extends StatelessWidget {
  const PixelCanvas({
    super.key,
    required this.child,
    required this.spec,
  });

  final Widget child;

  /// 整套主题：色板 + 立体语言 + 放大倍数
  final PixelThemeSpec spec;

  @override
  Widget build(BuildContext context) {
    final palette = spec.palette;
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final scale = math.max(1, spec.devicePixelsPerArt) / dpr;

    return ColoredBox(
      color: palette.bg0,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final vw = (constraints.maxWidth / scale).floorToDouble();
          final vh = (constraints.maxHeight / scale).floorToDouble();
          return Center(
            child: SizedBox(
              width: vw * scale,
              height: vh * scale,
              child: ClipRect(
                child: OverflowBox(
                  alignment: Alignment.topLeft,
                  minWidth: vw,
                  maxWidth: vw,
                  minHeight: vh,
                  maxHeight: vh,
                  child: Transform.scale(
                    scale: scale,
                    alignment: Alignment.topLeft,
                    child: SizedBox(
                      width: vw,
                      height: vh,
                      child: ColoredBox(
                        color: palette.bg1,
                        child: MediaQuery.withNoTextScaling(
                          child: PixelTheme(
                            spec: spec,
                            scale: scale,
                            child: child,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// 文字样式工厂。
///
/// 像素字体的字腔是方块，只要关掉抗锯齿并按原生尺寸的整数倍使用，
/// 就能得到完全硬边的字。所有样式都走 [PixelType.of]，
/// 业务代码里不要出现裸 TextStyle。
class PixelType {
  const PixelType(this.p);

  final PixelPalette p;

  static PixelType of(BuildContext context) =>
      PixelType(PixelTheme.paletteOf(context));

  /// 字体策略：默认用缝合像素字体全量（中英文同一个字号网格）。
  /// 自造的 PixelMono 12 是实验版，`--dart-define=PIXEL_FONT=mono` 才启用——
  /// 它西文半角、汉字回退 FusionPixel，等自有全量字体出来再替换这一层。
  ///
  /// 作为 package 用时，字体资产归宿主 app（pubspec 里注册），启动处设一次即可：
  /// `PixelType.fontFamilyOverride = 'packages/pixel_kit/FusionPixel';`（包内注册时带前缀）
  /// 或 `PixelType.fontFamilyOverride = 'FusionPixel';`（app 自己注册）。
  /// 这是整个库唯一的「安装期配置」，除此之外不需要改任何库源码。
  static String? fontFamilyOverride;
  static List<String> fontFamilyFallbackOverride = const <String>[];

  static const bool _useMono = String.fromEnvironment('PIXEL_FONT') == 'mono';
  static const String _defaultFamily = _useMono ? 'PixelMono12' : 'FusionPixel';
  static const List<String> _defaultFallback = _useMono
      ? ['FusionPixel']
      : <String>[];

  static String get _family => fontFamilyOverride ?? _defaultFamily;
  static List<String> get _fallback => fontFamilyOverride != null
      ? fontFamilyFallbackOverride
      : _defaultFallback;

  TextStyle _t(
    double size,
    Color color, {
    double height = 1.0,
    List<Shadow>? shadows,
  }) {
    return TextStyle(
      fontFamily: _family,
      fontFamilyFallback: _fallback,
      fontSize: size,
      height: height,
      leadingDistribution: TextLeadingDistribution.even,
      letterSpacing: 0,
      foreground: (Paint()
        ..color = color
        ..isAntiAlias = false),
      shadows: shadows,
    );
  }

  /// 正文（行距 1.6 便于长文阅读）
  TextStyle get body => _t(Px.fs.toDouble(), p.text, height: 1.6);
  TextStyle get bodyWeak => _t(Px.fs.toDouble(), p.textWeak, height: 1.6);

  /// 单行标签
  TextStyle get label => _t(Px.fs.toDouble(), p.text, height: 1.2);
  TextStyle get labelWeak => _t(Px.fs.toDouble(), p.textWeak, height: 1.2);
  TextStyle get meta => _t(Px.fs.toDouble(), p.textDim, height: 1.2);
  TextStyle get accentLabel => _t(Px.fs.toDouble(), p.accent, height: 1.2);
  TextStyle get onAccentLabel => _t(Px.fs.toDouble(), p.onAccent, height: 1.2);

  /// 大标题：带 1px 硬阴影，像素风的经典处理
  TextStyle get title => _t(
    Px.fsTitle.toDouble(),
    p.text,
    height: 1.2,
    shadows: [
      Shadow(
        color: p.isDark ? p.hardShadow : p.hardShadow,
        offset: const Offset(1, 1),
        blurRadius: 0,
      ),
    ],
  );

  TextStyle get sectionTitle => _t(12, p.textWeak, height: 1.2);
}