import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pixel_kit/kit.dart';

/// 真实磁盘往返：装 → 关掉（新 manager）→ 读回 → 卸 → 清盘。
/// Memory 版只能证明逻辑对，这里证明 `.tmp + rename` 和路径都没写错。
void main() {
  final pluginJson = jsonEncode({
    'schema': 1,
    'id': 'user-disk',
    'name': '磁盘试验',
    'isDark': false,
    'edge': 'line',
    'devicePixelsPerArt': 2,
    'colors': {
      'bg0': '#E4DECD',
      'bg1': '#F6F1E4',
      'bg2': '#FFFCF3',
      'border': '#3A3548',
      'borderSoft': '#D2CAB4',
      'text': '#242130',
      'textWeak': '#5D5869',
      'textDim': '#8C8797',
      'hardShadow': '#BDB49B',
      'accent': '#2F5C8C',
      'accentWeak': '#A9C1DA',
      'onAccent': '#FFFCF3',
      'gold': '#C4862A',
      'green': '#3E7A52',
      'red': '#B0473D',
      'bevel': '#FFFFFF',
    },
  });

  setUp(() {
    for (final id in PixelThemes.registeredIds) {
      PixelThemes.unregister(id);
    }
  });

  test('文件存储：装盘、重启读回、卸载、重置清盘', () async {
    final dir = await Directory.systemTemp.createTemp('pixel_kit_store');
    addTearDown(() => dir.delete(recursive: true));
    final path = '${dir.path}${Platform.pathSeparator}theme_plugins.json';

    final m1 = PixelThemeManager(store: FileThemeStore(path));
    await m1.load();
    expect(m1.installed, isEmpty);

    final results = await m1.installBundle(pluginJson, source: 'test');
    expect(results.single.ok, isTrue);
    expect(File(path).existsSync(), isTrue);
    expect(m1.active.id, 'user-disk');

    // 模拟重启：清掉内存注册表，用同一份文件新建 manager
    PixelThemes.unregister('user-disk');
    final m2 = PixelThemeManager(store: FileThemeStore(path));
    await m2.load();
    expect(m2.installed.map((p) => p.id), ['user-disk']);
    expect(m2.active.id, 'user-disk');
    expect(m2.isBuiltin('user-disk'), isFalse);

    await m2.uninstall('user-disk');
    expect(m2.active.id, 'paper');
    expect(PixelThemes.tryById('user-disk'), isNull);
    final left = jsonDecode(File(path).readAsStringSync()) as Map;
    expect((left['plugins'] as List), isEmpty);
    expect(left['active'], 'paper');

    await m2.reset();
    expect(File(path).existsSync(), isFalse);
  });

  test('appData 拼出的是 <app>/theme_plugins.json', () {
    final store = FileThemeStore.appData(app: 'MDiaryPixelKit');
    expect(
      store.path.endsWith(
        'MDiaryPixelKit${Platform.pathSeparator}theme_plugins.json',
      ),
      isTrue,
    );
  });
}
