/// 像素主题库 `pixel_kit` 唯一入口。
///
/// 宿主 app 只需要这一句：
/// ```dart
/// import 'package:pixel_kit/kit.dart';
/// ```
/// 不要 import `package:pixel_kit/src/...`——内部文件随时会拆合，barrel 是唯一契约。
///
/// 挂载顺序（三者顺序错了必出问题）：
/// 1. `PixelType.fontFamilyOverride = '...'`  ← 字体族名（可选，默认 FusionPixel）
/// 2. `PixelCanvas(spec: PixelThemes.paper, child: ...)`  ← 整数缩放 + 注入主题
/// 3. `PixelOverlayHost(child: ...)`  ← 画布内的浮层宿主，必须在画布子树里
library;

export 'src/pixel_calendar.dart';
export 'src/pixel_core.dart';
export 'src/pixel_data.dart';
export 'src/pixel_editor.dart';
export 'src/pixel_feedback.dart';
export 'src/pixel_float.dart';
export 'src/pixel_form.dart';
export 'src/pixel_layout.dart';
export 'src/pixel_overlay.dart';
export 'src/pixel_paint.dart';
export 'src/pixel_theme.dart';
export 'src/pixel_widgets.dart';
export 'src/theme_manager.dart';
export 'src/theme_plugin.dart';
export 'src/theme_store.dart';

/// 库版本与自检数字。
/// 破坏性改动提次版本号（0.9.0 → 0.10.0），业务 pubspec 用 `^` 约束。
abstract final class PixelKit {
  const PixelKit._();

  static const String version = '1.0.0';

  /// 控件件数（不含画笔与设施类）。改库时同步这里，样张页与规范文档引用它。
  static const int widgetCount = 45;

  /// 编译期内置主题 id，供「配置校验」与外部工具对齐；运行时注册的另算（`PixelThemes.registeredIds`）。
  static const List<String> themeIds = ['paper', 'code', 'slate'];

  /// 主题插件的数据格式版本（`PixelThemePlugin.supportedSchema`）。
  static const int pluginSchema = 1;
}
