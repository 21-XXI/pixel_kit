import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pixel_kit/kit.dart';

/// 视觉 token 对拍：`tokens/pixel_tokens.json` 必须与 Dart 常量**完全一致**。
///
/// 为什么要有这个测试：JSON 是给别的框架（Qt / Rust / Unity / Web）读的基准，
/// 一旦有人只改 Dart 不改 JSON，另一套栈就开始「长得有点像但不是」，
/// 而这种偏差肉眼要几周才发现。测试红一次比截十张图便宜。
///
/// 跑法：`flutter test`（在 packages/pixel_kit 目录下）。
void main() {
  final file = File('tokens/pixel_tokens.json');
  final json = jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;

  String hex(Color c) {
    final v = c.toARGB32() & 0xFFFFFF;
    return '#${v.toRadixString(16).toUpperCase().padLeft(6, '0')}';
  }

  test('网格度量与 Px 一致', () {
    final grid = json['grid'] as Map<String, dynamic>;
    expect(grid['line'], Px.line);
    expect(grid['g1'], Px.g1);
    expect(grid['g2'], Px.g2);
    expect(grid['g3'], Px.g3);
    expect(grid['g4'], Px.g4);
    expect(grid['g5'], Px.g5);
    expect(grid['g6'], Px.g6);
    expect(grid['g7'], Px.g7);
    expect(grid['shadowOffset'], Px.shadow);
    expect(grid['cornerStep'], Px.corner);
    expect(grid['fontSize'], Px.fs);
    expect(grid['titleFontSize'], Px.fsTitle);
  });

  test('主题数量与 id 顺序一致', () {
    final themes = (json['themes'] as List).cast<Map<String, dynamic>>();
    expect(
      themes.map((t) => t['id']).toList(),
      PixelThemes.all.map((t) => t.id).toList(),
    );
    expect(themes.map((t) => t['id']).toList(), PixelKit.themeIds);
  });

  test('16 个色槽逐主题一致（少一个都算红）', () {
    final themes = (json['themes'] as List).cast<Map<String, dynamic>>();
    for (final t in themes) {
      final spec = PixelThemes.byId(t['id'] as String);
      final p = spec.palette;
      final colors = t['colors'] as Map<String, dynamic>;
      expect(colors.length, 16, reason: '${t['id']} 的色槽数量不是 16');

      expect(colors['bg0'], hex(p.bg0), reason: '${t['id']}.bg0');
      expect(colors['bg1'], hex(p.bg1), reason: '${t['id']}.bg1');
      expect(colors['bg2'], hex(p.bg2), reason: '${t['id']}.bg2');
      expect(colors['border'], hex(p.border), reason: '${t['id']}.border');
      expect(
        colors['borderSoft'],
        hex(p.borderSoft),
        reason: '${t['id']}.borderSoft',
      );
      expect(colors['text'], hex(p.text), reason: '${t['id']}.text');
      expect(
        colors['textWeak'],
        hex(p.textWeak),
        reason: '${t['id']}.textWeak',
      );
      expect(colors['textDim'], hex(p.textDim), reason: '${t['id']}.textDim');
      expect(
        colors['hardShadow'],
        hex(p.hardShadow),
        reason: '${t['id']}.hardShadow',
      );
      expect(colors['accent'], hex(p.accent), reason: '${t['id']}.accent');
      expect(
        colors['accentWeak'],
        hex(p.accentWeak),
        reason: '${t['id']}.accentWeak',
      );
      expect(
        colors['onAccent'],
        hex(p.onAccent),
        reason: '${t['id']}.onAccent',
      );
      expect(colors['gold'], hex(p.gold), reason: '${t['id']}.gold');
      expect(colors['green'], hex(p.green), reason: '${t['id']}.green');
      expect(colors['red'], hex(p.red), reason: '${t['id']}.red');
      expect(colors['bevel'], hex(p.bevel), reason: '${t['id']}.bevel');

      expect(t['name'], spec.name, reason: '${t['id']}.name');
      expect(t['isDark'], spec.isDark, reason: '${t['id']}.isDark');
      expect(t['edge'], spec.edge.name, reason: '${t['id']}.edge');
      expect(t['devicePixelsPerArt'], spec.devicePixelsPerArt);
    }
  });

  test('结构尺寸与 JSON 声明一致', () {
    final s = json['structure'] as Map<String, dynamic>;
    expect(s['tabBarHeight'], 26);
    expect(s['panelHeaderHeight'], 22);
    expect(s['statusBarHeight'], 20);
    expect(s['sidePanelWidth'], 196);
    expect(s['sidePanelCollapsedWidth'], 28);
    expect(s['splitterHitArea'], 5);
    expect(s['menuBarHeight'], 22);
  });

  test('控件高度只允许 16/18/20/22/24', () {
    final heights = (json['controlHeights'] as List).cast<int>();
    expect(heights, [16, 18, 20, 22, 24]);
    for (final h in heights) {
      expect(h % 2, 0, reason: '控件高度必须是偶数美术像素');
    }
  });
}
