# pixel_kit

**v1.0.0** · 跨端像素风 UI 控件库 + 主题库。纯 Flutter，零第三方依赖，45 件控件，主题可运行时安装 / 卸载（插件式）。

[![version](https://img.shields.io/badge/version-1.0.0-brightgreen)]()
[![deps](https://img.shields.io/badge/dependencies-none-blue)]()
[![platform](https://img.shields.io/badge/platform-flutter-54c5f8)]()
[![CI](https://github.com/21-XXI/pixel_kit/actions/workflows/ci.yml/badge.svg)](https://github.com/21-XXI/pixel_kit/actions/workflows/ci.yml)

三句话：

- **控件**：45 件像素控件，8 个分类，全部整数美术像素、整屏整数缩放。
- **主题**：16 色槽注册表 + 一份 JSON 就能装/卸一套主题，不重新编译、不改业务码。
- **可摘除**：业务只认一层 `Ui*` 皮肤接缝，这套库可以被整块删掉（有实证工程）。

## 用法（三步）

```yaml
# 宿主 app 的 pubspec.yaml —— 走 git，钉版本
dependencies:
  pixel_kit:
    git:
      url: https://github.com/21-XXI/pixel_kit.git
      ref: v1.0.0
# 本地联调改用 path:
#   pixel_kit:
#     path: packages/pixel_kit
```

```dart
import 'package:pixel_kit/kit.dart';

// 1) 字体（可选）：字体资产留在宿主 app，注册后指过来
PixelType.fontFamilyOverride = 'FusionPixel';   // 包内注册则写 'packages/pixel_kit/FusionPixel'

// 2) 挂画布：整数缩放 + 注入主题
PixelCanvas(
  spec: PixelThemes.paper,
  // 3) 浮层宿主必须在画布子树内、内容外
  child: PixelOverlayHost(child: MyAppShell()),
)
```

换主题：`setState(() => _spec = PixelThemes.slate)`。业务页一行不改。

## 主题插件（装 / 卸都不重新编译）

主题就是一份 JSON。宿主接一个 manager，加一页管理界面，就拥有了「主题商店」：

```dart
final themeManager = PixelThemeManager(
  store: FileThemeStore.appData(app: 'MyApp'),   // Web 换成自己的 PixelThemeStore 实现
);

await themeManager.load();                        // 启动恢复，坏文件跳过，不挡启动
themeManager.addListener(() => setState(() {}));  // 或者用 ListenableBuilder 包外壳

final r = await themeManager.installBundle(jsonText, source: 'user-import');
if (!r.first.ok) showToast(r.first.error!);       // 失败原因是人话，可直接展示

await themeManager.activate('user-moss');
await themeManager.uninstall('user-ember');       // 是当前主题时先回落 paper
```

最小可用的插件文件（16 个色槽缺一不可）：

```json
{
  "schema": 1, "id": "user-moss", "name": "苔绿", "isDark": false,
  "edge": "line", "devicePixelsPerArt": 2,
  "colors": { "bg0": "#E5E3D2", "bg1": "#F3F2E5", "bg2": "#FBFAF0",
    "border": "#33412F", "borderSoft": "#CFCEB6", "text": "#20261D",
    "textWeak": "#57614F", "textDim": "#8A9384", "hardShadow": "#BCBBA0",
    "accent": "#4A6B3A", "accentWeak": "#B9C9A6", "onAccent": "#FBFAF0",
    "gold": "#B8873A", "green": "#3F7A45", "red": "#A9503C", "bevel": "#FFFFFF" }
}
```

一次装多套写 `{"schema": 1, "themes": [ ... ]}`，坏的那条不影响好的。

落盘位置：`%LOCALAPPDATA%\<app>\theme_plugins.json`（Windows）/
`~/Library/Application Support/<app>/theme_plugins.json`（macOS）/
`$XDG_DATA_HOME/<app>/theme_plugins.json`（Linux）。

## 动效开关

截图回归或系统「减少动态效果」时，`runApp` 之前设一次：

```dart
PixelMotion.reduceMotion = true;   // 骨架/加载/不定进度条不再跳动，界面静止但可交互
```

像素风没有补间，动画都是逐帧跳变，所以冻住之后每一帧都是合法画面——
这让「同一份代码出图必须一模一样」这条回归规则真正成立。

## 换皮肤 / 删库（库可以被整块摘掉）

业务不要直接 `import 'package:pixel_kit/kit.dart'`，而是只认自己的一层接缝：

```
lib/ui/ui.dart                 业务唯一入口：export 'skin/pixel_skin.dart'
lib/ui/skin/pixel_skin.dart    唯一 import pixel_kit 的文件，把 Pixel* 转发成 Ui*
lib/screens/**, lib/data/**    业务：只用 Ui*，零 kit 引用
```

想换风格：另写一个 `xxx_skin.dart` 实现同名 `Ui*`，改 `ui.dart` 一行 export。
想彻底不用这个库：删 `ui/skin/`、删依赖。**业务页一行不用改**。

这不是设想——演示工程 `mdiary_material` 用 Material 重写了 25 个 `Ui*`，
零 `pixel_kit` 依赖、业务 5 个文件 SHA-256 与像素工程逐字节相同、`flutter analyze` 零问题、
release 编译出图通过。可执行检查：`tool/check_boundary.py --strict`。

## 约定（改库前必读）

- 业务只 `import 'package:pixel_kit/kit.dart';`，**不许** import `src/`。
- 控件里不出现 `Color(0x…)`、裸数字、裸 `TextStyle`、`showDialog` / `Overlay.of`；只取 `palette`、`Px`、`PixelType`、`PixelOverlay.of(context)`。
- 换主题只允许 16 个色槽与 `devicePixelsPerArt` 变；尺寸、行高、描边、阴影、圆角、字号一律不变。
- 改色值或度量 → 同步 `tokens/pixel_tokens.json` → `flutter test` 必须绿。

## 开发

```bash
flutter pub get
flutter test          # 24 例：token 对拍 + 主题注册表 + 插件解析 + 磁盘往返
flutter analyze       # 零告警是发布门槛（flutter_lints 标准集）
```

CI（`.github/workflows/ci.yml`）两个作业：

- **门禁** `analyze + test (3.47.x)`：钉在 3.47.x 稳定线跑 analyze / test / tokens 契约校验，红就是红。
- **探路** `upstream stable`：跑最新 stable，只出 warning 不挡发布，用来提前收上游破坏性变更。

## 目录

```
lib/kit.dart            唯一入口（barrel）+ PixelKit.version
lib/src/pixel_theme.dart    Px / 三套 PixelPalette / PixelThemeSpec / PixelThemes / PixelCanvas / PixelType
lib/src/pixel_paint.dart    描边与面板画笔、18 个 12×12 点阵图标
lib/src/pixel_widgets.dart  基础件
lib/src/pixel_core.dart     P0 通用件（滚动条/输入/表单行/卡片/角标/状态点/菜单栏/分页）
lib/src/pixel_form.dart     表单件
lib/src/pixel_overlay.dart  画布内浮层宿主
lib/src/pixel_float.dart    对话框/菜单/提示条/气泡
lib/src/pixel_data.dart     表格/树/时间轴
lib/src/pixel_layout.dart   页签/面板头/状态栏/面包屑/分栏/侧栏
lib/src/pixel_feedback.dart 骨架/加载/空态/横幅
lib/src/pixel_editor.dart   工具栏/斜杠菜单/命中高亮/标签选择
lib/src/pixel_calendar.dart 月历 + DiaryTile（半通用/专属）
lib/src/theme_plugin.dart   主题插件（JSON ↔ PixelThemeSpec，坏值返回人话原因）
lib/src/theme_store*.dart   持久化：接口 / 内存 / 文件（条件导出，Web 不炸）
lib/src/theme_manager.dart  装卸中心：load / install / uninstall / activate / reset / export
tokens/pixel_tokens.json    与框架无关的视觉 token（含 plugins 段）
```

## 移植

见宿主工程根目录的《主题移植规范 v1.6》（包形态、新增主题 6 步、壳层契约、皮肤接缝、删库实证、陷阱清单）。

## 版本与兼容

- 语义化版本；1.0.0 起公开 API 冻结，破坏性变更只在主版本。
- `PixelThemes.all` 是 getter（0.10.0 起），往里加主题不破坏调用方。
- `tokens/pixel_tokens.json` 里 16 色槽的**顺序**与 `schema` 是稳定契约。
- 控件高度只允许 16/18/20/22/24 一档集合。

## 已知边界

- 只支持 Flutter。其它栈（Qt / Rust / Unity / Web）复用 `tokens/pixel_tokens.json` 各写薄层。
- 主题只换颜色（`edge`、`devicePixelsPerArt` 可换）；形状/尺寸/字号故意不可换，换得越多越难保证 45 件不糊。
- 字体资产不进包：字体归宿主 app 注册，库只认家族名（`PixelType.fontFamilyOverride`）。
- 触摸端命中区偏细（桌面口径 24 高），上手指建议把命中区抬到 32。
- **上游待迁移（2026-12 记）**：Flutter 3.50 起 `package:flutter/material.dart` 被标记为 deprecated，官方指向 `package:material_ui/material_ui.dart`。本库目前照用 `material.dart`，在 3.47.x 上零告警、在 3.50 上只有 13 条 info 级弃用提示（测试全部通过）。迁移放到 2.0，届时同步抬 SDK 下限。