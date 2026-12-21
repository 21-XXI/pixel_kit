<div align="center">

# pixel_kit

**像素风 UI 控件库 · 可装卸主题库**

45 件控件 · 8 个分类 · 16 色槽 · 零第三方依赖 · 换肤不重新编译 · 可整块摘掉

[![version](https://img.shields.io/badge/version-1.0.0-brightgreen)](https://github.com/21-XXI/pixel_kit/releases/tag/v1.0.0)
[![deps](https://img.shields.io/badge/dependencies-none-blue)]()
[![platform](https://img.shields.io/badge/platform-flutter-54c5f8)]()
[![license](https://img.shields.io/badge/license-MIT-green)](LICENSE)
[![CI](https://github.com/21-XXI/pixel_kit/actions/workflows/ci.yml/badge.svg)](https://github.com/21-XXI/pixel_kit/actions/workflows/ci.yml)

</div>

![pixel_kit 总览](docs/screenshots/showcase-paper.png)

<sub>一屏里的六个分类：基础 / 表单 / 浮层 / 导航 / 数据 / 编辑器。宿主是 MDiary 笔记软件，纸墨手账主题，1600×820 客户区原图。</sub>

## 这是什么

你写业务，它给控件和皮肤。**皮肤不喜欢就换一套 JSON，库不想要就整块删掉**——这两件事都有可执行证据，不是口号。

- **像素是算出来的，不是贴上去的。** 描边、硬投影、圆角缺口全落在整数美术像素网格上，整屏按整数倍缩放。所以无论系统缩放是 100% / 125% / 150%，1px 描边都正好压在整数设备像素上，不会糊成两格。
- **主题只是 16 个颜色。** 形状、尺寸、字号故意不可换——换得越多，45 件控件越难保证一致。留一个 `edge` 换描边风格、一个 `devicePixelsPerArt` 换颗粒度，够了。
- **删得掉的库。** 业务只认一层 `Ui*` 接缝，另写一个皮肤实现同名接口就能换风格；写 Material 皮肤就能把这个库整个踢掉，业务页一行不改（有实证工程，见下）。

## 同一份代码，换一套 JSON

| 纸墨手账 `paper`（内置） | 余烬 `ember`（运行时装的插件，深色） |
| :---: | :---: |
| ![paper](docs/screenshots/showcase-paper.png) | ![ember](docs/screenshots/showcase-ember.png) |

两张图之间没有重新编译、没有改业务码：`themeManager.activate('user-ember')` 一句。

## 装上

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

零运行时第三方依赖，只有 `flutter` + `flutter_test`。

## 三步起手

```dart
import 'package:pixel_kit/kit.dart';

// 1) 字体（可选）：字体资产留在宿主 app，注册后指过来
PixelType.fontFamilyOverride = 'FusionPixel';   // 包内注册则写 'packages/pixel_kit/FusionPixel'

// 2) 挂画布：整数缩放 + 注入主题
PixelCanvas(
  spec: PixelThemes.paper,
  // 3) 浮层宿主必须在画布子树内、内容外
  child: PixelOverlayHost(child: MyAppShell()),
);
```

然后照常用：

```dart
PixelCard(
  child: Column(mainAxisSize: MainAxisSize.min, children: [
    PixelButton(label: '新建', icon: PixelIcons.plus, onPressed: _create),
    PixelTag('像素'),
    PixelCheckbox(value: on, onChanged: (v) => setState(() => on = v)),
  ]),
);
```

换主题：`setState(() => _spec = PixelThemes.slate)`。业务页一行不改。

完整可跑的示例在 [`example/main.dart`](example/main.dart)：画布 + 卡片 + 分段 + 复选 + 一键轮换主题，`flutter analyze` 零告警。

## 控件清单

| 分类 | 控件 | 源码 |
| --- | --- | --- |
| 基础 | `PixelBox` `PixelButton` `PixelIconButton` `PixelSearchField` `PixelTag` `PixelDivider` `PixelSegmented` | `pixel_widgets.dart` |
| 通用 | `PixelScrollbar` `PixelTextField` `PixelFormRow` `PixelCard` `PixelBadge` `PixelStatusDot` `PixelMenuBar` `PixelPagination` | `pixel_core.dart` |
| 表单 | `PixelCheckbox` `PixelRadio` `PixelSwitch` `PixelSlider` `PixelProgress` `PixelStepper` `PixelDropdown` | `pixel_form.dart` |
| 浮层 | `PixelDialog` `PixelContextMenu` `PixelToast` / `PixelToastBar` `PixelTooltip` / `PixelTooltipBox` | `pixel_float.dart` |
| 数据 | `PixelTable` `PixelTree` `PixelTimeline` | `pixel_data.dart` |
| 布局 | `PixelTabBar` `PixelPanelHeader` `PixelStatusBar` `PixelBreadcrumb` `PixelSplitter` `PixelSidePanel` | `pixel_layout.dart` |
| 反馈 | `PixelSkeleton` `PixelLoader` `PixelEmptyState` `PixelBanner` | `pixel_feedback.dart` |
| 编辑器 | `PixelToolbar` `PixelSlashMenu` `PixelHighlighted` `PixelTagPicker` | `pixel_editor.dart` |

另有 `PixelCalendar` 与 `DiaryTile`（半通用，宿主可只取日历那半）。表里是去掉 `*Item` / `*Host` 辅助类型后的控件口径——**45 件，8 类**。

### 灌真实数据长什么样

![MDiary 真实日记](docs/screenshots/diary-real.png)

<sub>MDiary 的真实日记库（该本 14 篇）直接灌进控件：左栏月历 + 列表，右栏编辑器。像素化之后行高、字宽仍然压在 12px 网格上，正文该有的呼吸感没丢。</sub>

## 主题插件：一份 JSON 就是一套皮肤

![主题管理台](docs/screenshots/theme-console.png)

<sub>宿主自带的一页管理台：已装 2 套（苔绿 / 余烬）+ 3 套内置，装、用、卸、导出全在这里。</sub>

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

最小可用插件文件（16 个色槽缺一不可）：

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

一次装多套写 `{"schema": 1, "themes": [ ... ]}`，坏的那条不影响好的。落盘位置：
`%LOCALAPPDATA%\<app>\theme_plugins.json`（Windows）/ `~/Library/Application Support/<app>/theme_plugins.json`（macOS）/ `$XDG_DATA_HOME/<app>/theme_plugins.json`（Linux）。

**换个软件照样能用**：同一份 JSON 换到别的软件里，文件丢进去、调一次 `installBundle`，业务零改动。

## 库可以被整块摘掉

不是「理论上可替换」，是跑过的：

```
lib/ui/ui.dart                 业务唯一入口：export 'skin/pixel_skin.dart'
lib/ui/skin/pixel_skin.dart    唯一 import pixel_kit 的文件，把 Pixel* 转发成 Ui*
lib/screens/**, lib/data/**    业务：只用 Ui*，零 kit 引用
```

演示工程 `mdiary_material` 用 Material 重写了 25 个 `Ui*`，结果：

- 零 `pixel_kit` 依赖，`flutter analyze` 零问题，release 编译出图通过；
- 业务 5 个文件（`main.dart` / `launch.dart` / `data/diary_repo.dart` / `screens/shell.dart` / `screens/diary_screen.dart`）SHA-256 与像素工程**逐字节相同**。

可执行检查：`python tool/check_boundary.py --strict`。想彻底不用这个库 —— 删 `ui/skin/`、删依赖，业务页一行不用改。

## 动效开关

截图回归或系统「减少动态效果」时，`runApp` 之前设一次：

```dart
PixelMotion.reduceMotion = true;   // 骨架/加载/不定进度条不再跳动，界面静止但可交互
```

像素风没有补间，动画都是逐帧跳变，所以冻住之后每一帧都是合法画面——这让「同一份代码出图必须一模一样」这条回归规则真正成立。

## 目录

```
lib/kit.dart                唯一入口（barrel）+ PixelKit.version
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
example/main.dart           最小可跑示例（README 里的代码就是它）
docs/screenshots/           README 用图（宿主 MDiary 实拍）
```

## 开发

```bash
flutter pub get
flutter test          # 24 例：token 对拍 + 主题注册表 + 插件解析 + 磁盘往返
flutter analyze       # 零告警是发布门槛（flutter_lints 标准集）
```

CI（`.github/workflows/ci.yml`）两个作业：

- **门禁** `analyze + test (3.47.x)`：钉在 3.47.x 稳定线跑 analyze / test / tokens 契约校验，红就是红。
- **探路** `upstream stable`：跑最新 stable，只出 warning 不挡发布，用来提前收上游破坏性变更。

改库前必读的约定：

- 业务只 `import 'package:pixel_kit/kit.dart';`，**不许** import `src/`。
- 只有在规范里登记过的改动才许进包（视觉值一律来自 tokens）。
- 改色值或度量 → 同步 `tokens/pixel_tokens.json` → `flutter test` 必须绿。

## 移植到别的软件

见配套文档《主题移植规范 v1.6》（包形态、新增主题 6 步、壳层契约、皮肤接缝、删库实证、陷阱清单），随宿主工程 MDiary 一起维护。要点：库只被壳层 import，业务只认 `Ui*`，主题只换色。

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

## 许可

[MIT](LICENSE) © 2026 XXI
