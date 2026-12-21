# CHANGELOG

## 1.0.0 — 2026-12-21

第一个正式版。API 冻结，语义承诺写清楚；此前 0.12.0 的一切可用，**没有破坏性改动**。

**冻结的公开 API**（`lib/kit.dart` 导出的即全部）

| 面 | 内容 |
| --- | --- |
| 主题 | `PixelPalette`（16 色槽）、`PixelEdge`、`PixelThemeSpec`、`PixelThemes`（register / unregister / tryById / all）、`PixelTheme.of` |
| 画布 | `PixelCanvas`（整数缩放 + 主题注入）、`PixelOverlayHost`、`PixelMotion.reduceMotion` |
| 文字 | `PixelType`（字号只取 12 的倍数；`fontFamilyOverride` 是唯一的安装期配置） |
| 控件 | 45 件，8 个分类：基础 / 常用 / 表单 / 浮层 / 数据 / 结构 / 反馈 / 编辑器 |
| 插件 | `PixelThemePlugin.parse`、`parseBundle`、`PixelThemeStore`（Memory / File）、`PixelThemeManager` |

**1.0.0 的兼容承诺**

- `PixelThemes.all` 自 0.10.0 起是 **getter**（不是 const 列表）；往里加主题不会破坏调用方。
- `pixel_tokens.json` 的 16 色槽**顺序**与 `schema` 是稳定契约，改顺序算破坏性变更。
- 控件的高/行高只允许 16/18/20/22/24 这一档集合，加档位算新特性，不算破坏性变更。

**验证过的边界（写进 README 与规范，避免误期待）**

- 只支持 Flutter；其它栈（Qt / Rust / Unity / Web）复用 `tokens/pixel_tokens.json` 各写薄层。
- 主题只换**颜色**（`edge`、`devicePixelsPerArt` 可换），控件形状/尺寸/字号故意不可换。
- 与业务解耦的方式是「`Ui*` 皮肤接缝」：业务只认 `Ui*`，库可整块删除。
  已用 `mdiary_material` 工程实证：零 `pixel_kit` 依赖、业务文件逐字节相同、编译出图通过。

**发布形态**

- 作为 Flutter package 托管在 GitHub，用 git 依赖引入：
  ```yaml
  dependencies:
    pixel_kit:
      git:
        url: https://github.com/21-XXI/pixel_kit.git
        ref: v1.0.0
  ```
- 零第三方运行时依赖；字体资产不放包里（字体归宿主 app 注册，库只认家族名）。

## 0.12.0 — 2026-12-09

给「截图回归」和「减少动态效果」补一个总开关；顺带证明了宿主可以不碰库类型。

**新增**
- `PixelMotion.reduceMotion`：置 true 后，`PixelSkeleton` 呼吸、`PixelLoader` 方块步进、
  `PixelProgress` 不定态步进都不启动（`PixelTextField` 光标闪烁由宿主自己接）。
  装饰性动画关掉后界面是**静止**的，不是不响应——像素风没有补间，每一帧本来就是合法画面。
  用法：`runApp` 之前设一次；宿主可用命令行/系统「减少动态效果」驱动。
- 演示工程配套：`--freeze=1` 启动参数 → `initUi()` 里设 `PixelMotion.reduceMotion`；
  `tool/capture_all.ps1` 每屏都带这个参数。**回归图从此 100% 确定**：连拍两轮 36 张，像素全同。

**配套工具修正（不是库 API）**
- `tool/shot_app.ps1` 改成只截**客户区**并固定 1600×820：标题栏由 DWM 合成，焦点动画会让
  它每帧颜色都不一样；窗口外还有 Win11 圆角漏出的桌面像素。
- `tool/diff_shots.py` 比对前裁掉最外 8px（`--margin=N` 可调，`--margin=0` 关闭）。

**宿主侧（演示工程，不在包里）**
- 新增 `lib/ui/` 皮肤层：业务的控件名全部变成 `Ui*`（`UiButton/UiCalendar/UiColors/UiType/...`），
  `lib/ui/skin/pixel_skin.dart` 是**唯一** import `pixel_kit` 的实现文件。
- `lib/demo/` 收纳库自己的展示页（画廊/对照/总览），随库一起装卸。
- `tool/check_boundary.py` 把「业务层不许 import pixel_kit」变成可执行检查（`--strict` 非零退出）。
  当前 19 个 lib 文件里，只有 `ui/skin/**` 3 个 + `demo/**` 10 个引用库，业务 6 个文件零引用。

## 0.11.0 — 2026-12-09

主题从「运行时注册表」再往前一步：**可装卸的主题插件**。业务 app 只依赖库，主题是数据，装/卸都不重新编译、不改业务代码。

**新增**
- `PixelThemePlugin`：一套主题的可序列化形态（`schema/id/name/author/description/isDark/edge/devicePixelsPerArt/colors`）。
  `parse()` 返回 `PixelThemeParseResult`，**不抛异常**——坏 JSON 只回一句人话原因，宿主直接贴到界面上。
  校验：id 匹配 `^[a-z0-9][a-z0-9_-]{1,31}$`、name 非空且 ≤16 字、16 个色槽齐全且 `#RRGGBB`、
  edge ∈ line/emboss/flat、devicePixelsPerArt ∈ 1..3、schema ≤ 1。
  `parseBundle()` 同时吃单对象与 `{"schema":1,"themes":[...]}`（与 `pixel_tokens.json` 同构）。
- `PixelThemeManager`（`ChangeNotifier`）：`load / install / installBundle / uninstall / activate / reset / exportBundle`，
  枚举 `installed / builtinPlugins / choices / active / isBuiltin / isActive`。
  装完立即激活；卸当前主题先回落 `fallback`（默认 paper）再摘注册表；坏配置静默跳过，不挡启动；写盘失败只 `debugPrint`。
- `PixelThemeStore` 抽象 + `MemoryThemeStore`（测试/Web 内存态）+ `FileThemeStore`（`.tmp` 后 rename 原子写，
  `FileThemeStore.appData(app:, file:)` 按平台取 `%LOCALAPPDATA%` / `~/Library/Application Support` / `$XDG_DATA_HOME`）。
  `theme_store.dart` 用条件导出兜住 Web：Web 上调用 `FileThemeStore` 会抛 `UnsupportedError` 并提示改传自己的实现。
- `PixelThemes.tryById(id)`：找不到返回 null（卸载/坏配置恢复时不想被悄悄换成纸墨）。
- `tokens/pixel_tokens.json` 增 `plugins` 段（schema、落盘文件名、16 色槽规范顺序、id 正则、bundle 键名），版本同步 0.11.0。
- 测试新增 14 例：插件解析与坏值拒绝、装卸与回落、重启恢复、坏配置不挡启动、导出再导入，以及**真实磁盘**往返（装盘 → 新 manager 读回 → 卸 → 重置清盘）。全部 24 例通过。

**宿主接线（演示工程 lib/app_theme.dart）**
```dart
final themeManager = PixelThemeManager(store: FileThemeStore.appData(app: 'MDiaryPixelKit'));

Future<void> main(List<String> args) async {
  WidgetsFlutterBinding.ensureInitialized();
  await themeManager.load();          // 坏文件跳过，不挡启动
  runApp(const MyApp());
}
```
外壳用 `ListenableBuilder(listenable: themeManager)` 包一层，`PixelCanvas(spec: themeManager.active)`；业务页照旧只读 `PixelTheme.paletteOf(context)`。

**边界**
- 「插件」只换 16 个色槽 + edge + 缩放档，不换控件形状/尺寸/字号——换得越多，控件库越难保证不糊。
- 装/卸的是**主题**；要连库本体一起从软件里拿掉，另需一层 adapter + 业务不 import kit 的约定（见《主题移植规范》v1.4「卸载的两层语义」）。

## 0.10.0 — 2026-12-09

主题从「编译期常量」扩成「编译期 + 运行时」两档，并加了回归出图的能力。

**破坏性**
- `PixelThemes.all` 由 `const List` 改为 getter（返回 `List.unmodifiable([...builtin, ...registered])`）。
  影响：写在 `const` 上下文里的 `PixelThemes.all` 会编译报错，改成普通表达式即可。
- 内置三套另有 `PixelThemes.builtin`（仍是 `const`），要常量列表时用它。

**新增**
- `PixelThemes.register(spec)` / `unregister(id)` / `registeredIds`：运行时可插主题，
  从配置或主题包文件读 16 个颜色后塞进去，选择器遍历 `all` 自动多一项，UI 不用改。
  id 冲突返回 false（内置 id 占位，不许覆盖）；`byId` 找不到仍回落 `paper`，不抛异常。


破坏性改动提次版本号（0.9.0 → 0.10.0 表示需要改调用点），业务 pubspec 用 `^0.9.0` 约束。
纯新增控件、修 bug、调色值 → 补丁位；调尺寸口径/行高/字度量 → 也算破坏性（版面会变）。

## 0.9.0 — 2026-12-09

首个包形态版本。库从演示工程 `lib/kit/` 抽成药 `pixel_kit`，宿主 app 只 `import 'package:pixel_kit/kit.dart';`。

**新增**
- `PixelKit.version` / `PixelKit.widgetCount` / `PixelKit.themeIds` 自检常量。
- `PixelType.fontFamilyOverride` + `fontFamilyFallbackOverride`：字体资产归宿主，启动处设一次即可，不必改库。
- `tokens/pixel_tokens.json`：与框架无关的视觉 token（16 色槽 × 3 主题、网格度量、结构尺寸、字体度量），供 Qt / Rust / Unity / Web 各栈实现薄层。
- `test/tokens_test.dart`：JSON 与 Dart 常量逐项对拍，防止两套栈视觉漂移。
- `kit.dart` barrel：内部 `src/` 目录随时可拆合，barrel 是唯一契约。

**包含控件（45 件）**
基础 7、常用 8（P0）、表单 7、浮层 8、数据 3、结构 7、反馈 4、编辑器 4（含 3 件半通用）＋ `PixelCalendar` / `DiaryTile`。

**主题（3 套）**
`paper` 纸墨手账（浅）、`code` 暗屏掌机（深）、`slate` 冷白蓝图（浅）。换主题只换 `PixelThemeSpec`，业务代码零改动。

**已知未做**
- 主题持久化（只在内存里切，重启回 `PixelThemes.initial`）。
- `devicePixelsPerArt = 3` 档（高分屏下三栏排不下，未开放）。
- 触摸端命中区放大（桌面口径 24 高，手指建议命中区 32、视觉仍 24）。