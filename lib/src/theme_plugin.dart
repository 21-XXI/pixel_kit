import 'dart:convert';

import 'package:flutter/material.dart';

import 'pixel_theme.dart';

/// 主题插件：一套主题的可分发形态。
///
/// 一个插件 = 一份 JSON（16 个色槽 + 元信息），不含任何代码。
/// 因此它可以**装**（读 JSON → 注册进 `PixelThemes`）、也可以**卸**
/// （从注册表拿掉 + 清掉持久化记录），全程不需要重新编译、不需要改业务代码。
///
/// JSON 结构与 `tokens/pixel_tokens.json` 里的 `themes[]` 完全一致，
/// 所以那份视觉基准文件本身就能当「一包多主题」的插件包来用。
@immutable
class PixelThemePlugin {
  const PixelThemePlugin({
    required this.spec,
    this.author = '',
    this.description = '',
    this.source = 'user',
    this.schema = 1,
  });

  /// 传输格式版本。字段只增不改；遇到更高 schema 会拒绝加载，避免读错字段。
  final int schema;

  final PixelThemeSpec spec;
  final String author;
  final String description;

  /// 来源标记：`builtin` / `asset:<path>` / `file:<path>` / `user`
  final String source;

  String get id => spec.id;
  String get name => spec.name;
  bool get isDark => spec.isDark;

  PixelThemePlugin copyWith({
    String? source,
    String? author,
    String? description,
  }) => PixelThemePlugin(
    schema: schema,
    spec: spec,
    author: author ?? this.author,
    description: description ?? this.description,
    source: source ?? this.source,
  );

  Map<String, Object?> toJson() => {
    'schema': schema,
    'id': spec.id,
    'name': spec.name,
    'author': author,
    'description': description,
    'isDark': spec.isDark,
    'edge': spec.edge.name,
    'devicePixelsPerArt': spec.devicePixelsPerArt,
    'colors': {
      'bg0': _hex(spec.palette.bg0),
      'bg1': _hex(spec.palette.bg1),
      'bg2': _hex(spec.palette.bg2),
      'border': _hex(spec.palette.border),
      'borderSoft': _hex(spec.palette.borderSoft),
      'text': _hex(spec.palette.text),
      'textWeak': _hex(spec.palette.textWeak),
      'textDim': _hex(spec.palette.textDim),
      'hardShadow': _hex(spec.palette.hardShadow),
      'accent': _hex(spec.palette.accent),
      'accentWeak': _hex(spec.palette.accentWeak),
      'onAccent': _hex(spec.palette.onAccent),
      'gold': _hex(spec.palette.gold),
      'green': _hex(spec.palette.green),
      'red': _hex(spec.palette.red),
      'bevel': _hex(spec.palette.bevel),
    },
  };

  String encode() => const JsonEncoder.withIndent('  ').convert(toJson());

  /// 解析单个插件。错误用文字返回，不抛异常——坏插件不该把 app 打死。
  static PixelThemeParseResult parse(Object? raw, {String source = 'user'}) {
    if (raw is! Map) return const PixelThemeParseResult.fail('不是 JSON 对象');
    final json = raw.cast<Object?, Object?>();

    final schema = (json['schema'] as num?)?.toInt() ?? 1;
    if (schema > supportedSchema) {
      return PixelThemeParseResult.fail(
        '插件 schema=$schema，本库只认到 $supportedSchema',
      );
    }

    final id = json['id'];
    if (id is! String || !idPattern.hasMatch(id)) {
      return const PixelThemeParseResult.fail('id 必须是 2–32 位小写字母/数字/-/_');
    }
    final name = json['name'];
    if (name is! String || name.trim().isEmpty || name.length > 16) {
      return const PixelThemeParseResult.fail('name 必填且不超过 16 字');
    }

    final colors = json['colors'];
    if (colors is! Map) return const PixelThemeParseResult.fail('缺 colors 对象');

    final parsed = <String, Color>{};
    for (final key in colorKeys) {
      final v = colors[key];
      if (v is! String || !hexPattern.hasMatch(v)) {
        return PixelThemeParseResult.fail('colors.$key 不是 #RRGGBB：$v');
      }
      parsed[key] = Color(0xFF000000 | int.parse(v.substring(1), radix: 16));
    }

    final edgeName = json['edge'] as String? ?? 'line';
    final edge = PixelEdge.values.where((e) => e.name == edgeName).firstOrNull;
    if (edge == null) {
      return PixelThemeParseResult.fail('edge 只能是 line/emboss/flat：$edgeName');
    }

    final dpa = (json['devicePixelsPerArt'] as num?)?.toInt() ?? 2;
    if (dpa < 1 || dpa > 3) {
      return PixelThemeParseResult.fail('devicePixelsPerArt 只能 1–3：$dpa');
    }

    final isDark =
        json['isDark'] as bool? ??
        // 没写就按底色亮度猜，猜错也只是「深色标记」不对，不影响出图
        _luminance(parsed['bg1']!) < 0.35;

    final palette = PixelPalette(
      isDark: isDark,
      bg0: parsed['bg0']!,
      bg1: parsed['bg1']!,
      bg2: parsed['bg2']!,
      border: parsed['border']!,
      borderSoft: parsed['borderSoft']!,
      text: parsed['text']!,
      textWeak: parsed['textWeak']!,
      textDim: parsed['textDim']!,
      hardShadow: parsed['hardShadow']!,
      accent: parsed['accent']!,
      accentWeak: parsed['accentWeak']!,
      onAccent: parsed['onAccent']!,
      gold: parsed['gold']!,
      green: parsed['green']!,
      red: parsed['red']!,
      bevel: parsed['bevel']!,
    );

    return PixelThemeParseResult.ok(
      PixelThemePlugin(
        schema: schema,
        spec: PixelThemeSpec(
          id: id,
          name: name.trim(),
          palette: palette,
          edge: edge,
          devicePixelsPerArt: dpa,
        ),
        author: (json['author'] as String?) ?? '',
        description: (json['description'] as String?) ?? '',
        source: source,
      ),
    );
  }

  /// 解析一个包：既支持单插件对象，也支持 `pixel_tokens.json` 那种 `{"themes":[...]}`。
  static List<PixelThemeParseResult> parseBundle(
    Object? raw, {
    String source = 'user',
  }) {
    if (raw is Map && raw['themes'] is List) {
      return (raw['themes'] as List)
          .map((e) => parse(e, source: source))
          .toList(growable: false);
    }
    return [parse(raw, source: source)];
  }

  static const int supportedSchema = 1;

  static final RegExp idPattern = RegExp(r'^[a-z0-9][a-z0-9_-]{1,31}$');
  static final RegExp hexPattern = RegExp(r'^#[0-9A-Fa-f]{6}$');

  /// 16 个色槽的规范顺序，导出/导入/测试都按它来。
  static const List<String> colorKeys = [
    'bg0',
    'bg1',
    'bg2',
    'border',
    'borderSoft',
    'text',
    'textWeak',
    'textDim',
    'hardShadow',
    'accent',
    'accentWeak',
    'onAccent',
    'gold',
    'green',
    'red',
    'bevel',
  ];

  static String _hex(Color c) =>
      '#${(c.toARGB32() & 0xFFFFFF).toRadixString(16).toUpperCase().padLeft(6, '0')}';

  static double _luminance(Color c) =>
      (0.299 * (c.r * 255) + 0.587 * (c.g * 255) + 0.114 * (c.b * 255)) / 255;
}

/// 解析结果：要么拿到插件，要么拿到一句能直接显示给用户的原因。
@immutable
class PixelThemeParseResult {
  const PixelThemeParseResult.ok(PixelThemePlugin this.plugin) : error = null;
  const PixelThemeParseResult.fail(String this.error) : plugin = null;

  final PixelThemePlugin? plugin;
  final String? error;

  bool get ok => plugin != null;
}
