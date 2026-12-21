import 'dart:convert';

import 'package:flutter/foundation.dart';

import 'pixel_theme.dart';
import 'theme_plugin.dart';
import 'theme_store_base.dart';

// 字段私有、构造参数公开（`store:`），无法用 initializing formal，故整文件忽略该规则
// ignore_for_file: prefer_initializing_formals

/// 主题插件的装卸中心。
///
/// 职责只有三件：**装**（JSON → 注册进 `PixelThemes`）、**卸**（从注册表摘掉）、
/// **记**（把「装了哪些、当前用哪个」写进 [PixelThemeStore]）。
///
/// 它是 [ChangeNotifier]：宿主用 `ListenableBuilder` 包住外壳即可，
/// 不用把 manager 一层层往下传。业务页依旧只认 `PixelTheme.paletteOf(context)`，
/// 完全不知道「主题是插件」这件事——这是能随时卸载的前提。
class PixelThemeManager extends ChangeNotifier {
  PixelThemeManager({required PixelThemeStore store, PixelThemeSpec? fallback})
    : _store = store,
      _fallback = fallback ?? PixelThemes.paper;

  final PixelThemeStore _store;

  /// 卸载当前主题时回落到哪套（默认 paper）。必须存在且不可卸载。
  final PixelThemeSpec _fallback;

  static const int _dataSchema = 1;

  final List<PixelThemePlugin> _installed = <PixelThemePlugin>[];
  PixelThemeSpec? _active;
  bool _loaded = false;

  /// 已安装的**外部**主题（不含内置三套）。
  List<PixelThemePlugin> get installed => List.unmodifiable(_installed);

  /// 当前生效主题。
  PixelThemeSpec get active => _active ?? PixelThemes.initial;

  /// 内置主题（永远可用，不可卸载）。
  List<PixelThemePlugin> get builtinPlugins => [
    for (final s in PixelThemes.builtin)
      PixelThemePlugin(spec: s, source: 'builtin', author: 'pixel_kit'),
  ];

  /// 选择器要显示的全部主题：内置 + 已装。
  List<PixelThemePlugin> get choices => [...builtinPlugins, ..._installed];

  bool get isLoaded => _loaded;

  bool isBuiltin(String id) => PixelThemes.builtin.any((t) => t.id == id);

  bool isActive(String id) => active.id == id;

  /// 启动时读配置：装了哪些、当前哪个。坏数据一律忽略（不让一个坏插件挡住启动）。
  Future<void> load() async {
    final raw = await _guardRead();
    _installed.clear();
    _active = null;

    if (raw != null && raw.trim().isNotEmpty) {
      try {
        final json = jsonDecode(raw);
        if (json is Map) {
          final list = json['plugins'];
          if (list is List) {
            for (final item in list) {
              final r = PixelThemePlugin.parse(item, source: 'store');
              if (!r.ok) continue;
              final plugin = r.plugin!;
              if (isBuiltin(plugin.id)) continue;
              if (_installed.any((p) => p.id == plugin.id)) continue;
              _installed.add(plugin);
              PixelThemes.register(plugin.spec);
            }
          }
          final activeId = json['active'];
          if (activeId is String) {
            final found = _installed.where((p) => p.id == activeId).firstOrNull;
            _active = found?.spec;
          }
        }
      } on FormatException {
        // 配置文件损坏：当作没装过，但仍然启动
      }
    }
    _active ??= PixelThemes.initial;
    _loaded = true;
    notifyListeners();
  }

  /// 装一个插件。返回 null 表示成功，否则是失败原因（可直接展示）。
  Future<String?> install(PixelThemePlugin plugin) async {
    if (isBuiltin(plugin.id)) return 'id "${plugin.id}" 与内置主题冲突';
    if (_installed.any((p) => p.id == plugin.id)) {
      return '主题 "${plugin.name}" 已经装过了';
    }
    if (!PixelThemes.register(plugin.spec)) return 'id "${plugin.id}" 已被占用';

    _installed.add(plugin);
    // 装完立刻用它：符合「装主题就是想马上看到」的直觉，也可改造成只登记不切换
    _active = plugin.spec;
    await _persist();
    notifyListeners();
    return null;
  }

  /// 装一包（单插件对象，或 `{"themes":[...]}` 的多主题包）。
  ///
  /// 逐条返回结果，坏的那条不影响好的——用户导入一份手改过的 JSON 时不至于全废。
  Future<List<PixelThemeInstallResult>> installBundle(
    String rawJson, {
    String source = 'import',
  }) async {
    final List<Object?> items;
    try {
      final decoded = jsonDecode(rawJson);
      if (decoded is Map && decoded['themes'] is List) {
        items = (decoded['themes'] as List).cast<Object?>();
      } else {
        items = [decoded];
      }
    } on FormatException catch (e) {
      return [PixelThemeInstallResult(null, 'JSON 解析失败：${e.message}')];
    }

    final results = <PixelThemeInstallResult>[];
    for (final item in items) {
      final parsed = PixelThemePlugin.parse(item, source: source);
      if (!parsed.ok) {
        results.add(PixelThemeInstallResult(null, parsed.error));
        continue;
      }
      final plugin = parsed.plugin!;
      final err = await install(plugin);
      results.add(PixelThemeInstallResult(err == null ? plugin : null, err));
    }
    return results;
  }

  /// 卸载。当前正在用它时先回落到 [fallback]，再摘注册表——顺序反了会有一帧取不到色板。
  Future<void> uninstall(String id) async {
    if (isBuiltin(id)) return;
    final plugin = _installed.where((p) => p.id == id).firstOrNull;
    if (plugin == null) return;

    if (active.id == id) _active = _fallback;
    PixelThemes.unregister(id);
    _installed.removeWhere((p) => p.id == id);
    await _persist();
    notifyListeners();
  }

  Future<void> activate(String id) async {
    final plugin = choices.where((p) => p.id == id).firstOrNull;
    if (plugin == null) return;
    _active = plugin.spec;
    await _persist();
    notifyListeners();
  }

  /// 把已装插件导出成一份可分享的包（含全部插件，不含内置）。
  String exportBundle() => const JsonEncoder.withIndent('  ').convert({
    'schema': _dataSchema,
    'themes': [for (final p in _installed) p.toJson()],
  });

  /// 全部卸掉，回到默认主题。
  Future<void> reset() async {
    for (final p in List<PixelThemePlugin>.from(_installed)) {
      PixelThemes.unregister(p.id);
    }
    _installed.clear();
    _active = _fallback;
    await _guardClear();
    notifyListeners();
  }

  Future<void> _persist() async {
    final data = jsonEncode({
      'schema': _dataSchema,
      'active': active.id,
      'plugins': [for (final p in _installed) p.toJson()],
    });
    try {
      await _store.write(data);
    } on Object catch (e) {
      // 存不下不至于影响当前会话，但要让人看见
      debugPrint('pixel_kit: 主题配置写入失败 $e');
    }
  }

  Future<String?> _guardRead() async {
    try {
      return await _store.read();
    } on Object catch (e) {
      debugPrint('pixel_kit: 主题配置读取失败 $e');
      return null;
    }
  }

  Future<void> _guardClear() async {
    try {
      await _store.clear();
    } on Object catch (e) {
      debugPrint('pixel_kit: 主题配置清理失败 $e');
    }
  }
}

/// 单条安装结果：成功带插件，失败带原因。
@immutable
class PixelThemeInstallResult {
  const PixelThemeInstallResult(this.plugin, this.error);

  final PixelThemePlugin? plugin;
  final String? error;

  bool get ok => plugin != null;
}
