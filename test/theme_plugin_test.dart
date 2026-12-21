import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:pixel_kit/kit.dart';

/// 插件全链路：JSON 往返 → 装 → 持久化 → 重启恢复 → 卸 → 回落。
void main() {
  Map<String, Object?> sampleJson({
    String id = 'user-moss',
    String accent = '#4C7A4A',
  }) {
    final base = PixelThemePlugin(
      spec: PixelThemes.paper,
      author: '测试',
      description: '苔绿',
    ).toJson();
    base['id'] = id;
    base['name'] = '苔绿';
    base['colors'] = {
      ...(base['colors'] as Map<String, Object?>),
      'accent': accent,
    };
    return base;
  }

  group('解析', () {
    test('toJson → parse 往返不丢字段', () {
      final src = PixelThemePlugin.parse(sampleJson()).plugin!;
      final again = PixelThemePlugin.parse(src.toJson()).plugin!;
      expect(again.id, src.id);
      expect(again.name, src.name);
      expect(again.author, src.author);
      expect(again.description, src.description);
      expect(again.spec.edge, src.spec.edge);
      expect(again.spec.devicePixelsPerArt, src.spec.devicePixelsPerArt);
      expect(again.toJson()['colors'], src.toJson()['colors']);
    });

    test('色值不合法、id 不合法、schema 过高都要被拒且给出原因', () {
      final badColor = PixelThemePlugin.parse(sampleJson(accent: 'red'));
      expect(badColor.ok, isFalse);
      expect(badColor.error, contains('accent'));

      final badId = PixelThemePlugin.parse(sampleJson(id: 'BAD ID'));
      expect(badId.ok, isFalse);
      expect(badId.error, contains('id'));

      final future = sampleJson()..['schema'] = 99;
      final r = PixelThemePlugin.parse(future);
      expect(r.ok, isFalse);
      expect(r.error, contains('schema'));
    });

    test('缺 name 被拒（避免选择器出现空条目）', () {
      final json = sampleJson()..remove('name');
      expect(PixelThemePlugin.parse(json).ok, isFalse);
    });

    test('多主题包按 {"themes":[...]} 拆开', () {
      final bundle = jsonEncode({
        'themes': [sampleJson(id: 'user-a'), sampleJson(id: 'user-b')],
      });
      final results = PixelThemePlugin.parseBundle(jsonDecode(bundle));
      expect(results.length, 2);
      expect(results.every((r) => r.ok), isTrue);
      expect(results.map((r) => r.plugin!.id), ['user-a', 'user-b']);
    });
  });

  group('装卸', () {
    late MemoryThemeStore store;
    late PixelThemeManager manager;

    setUp(() async {
      // 注册表是全局静态的，测试之间必须清干净，否则「装过就不会再装」的用例会互相污染
      for (final id in PixelThemes.registeredIds) {
        PixelThemes.unregister(id);
      }
      store = MemoryThemeStore();
      manager = PixelThemeManager(store: store);
      await manager.load();
    });

    test('装载后：进注册表、进 choices、成为当前主题、写盘', () async {
      final plugin = PixelThemePlugin.parse(sampleJson()).plugin!;
      expect(await manager.install(plugin), isNull);

      expect(PixelThemes.byId('user-moss').name, '苔绿');
      expect(manager.installed.map((p) => p.id), ['user-moss']);
      expect(manager.choices.length, 4); // 3 内置 + 1
      expect(manager.active.id, 'user-moss');

      final saved = jsonDecode((await store.read())!) as Map<String, Object?>;
      expect(saved['active'], 'user-moss');
      expect((saved['plugins'] as List).length, 1);
    });

    test('重复装 / 撞内置 id 都被拒，且不重复进表', () async {
      final plugin = PixelThemePlugin.parse(sampleJson()).plugin!;
      expect(await manager.install(plugin), isNull);
      expect(await manager.install(plugin), contains('已经装过'));

      final builtin = PixelThemePlugin(spec: PixelThemes.paper);
      expect(await manager.install(builtin), contains('内置'));
      expect(manager.installed.length, 1);
    });

    test('卸载当前主题 → 自动回落 paper，注册表也摘干净', () async {
      final plugin = PixelThemePlugin.parse(sampleJson()).plugin!;
      await manager.install(plugin);
      await manager.uninstall('user-moss');

      expect(manager.installed, isEmpty);
      expect(manager.active.id, 'paper');
      expect(PixelThemes.registeredIds, isEmpty);
      // 回落之后 byId 仍要能拿到 paper，不能留一个指向已删 id 的当前状态
      expect(PixelThemes.byId(manager.active.id).name, '纸墨手账');
    });

    test('卸载非当前主题不影响当前主题', () async {
      final a = PixelThemePlugin.parse(sampleJson(id: 'user-a')).plugin!;
      final b = PixelThemePlugin.parse(sampleJson(id: 'user-b')).plugin!;
      await manager.install(a);
      await manager.install(b);
      expect(manager.active.id, 'user-b');

      await manager.uninstall('user-a');
      expect(manager.active.id, 'user-b');
      expect(manager.installed.map((p) => p.id), ['user-b']);
    });

    test('重启后恢复：新 manager 从同一 store 读回已装与当前主题', () async {
      final plugin = PixelThemePlugin.parse(sampleJson()).plugin!;
      await manager.install(plugin);

      // 模拟进程重启：注册表还在内存里，但新 manager 必须自己读盘恢复
      PixelThemes.unregister('user-moss');
      final reopened = PixelThemeManager(store: store);
      await reopened.load();

      expect(reopened.installed.map((p) => p.id), ['user-moss']);
      expect(reopened.active.id, 'user-moss');
      expect(PixelThemes.byId('user-moss').name, '苔绿');
    });

    test('坏配置不挡启动：忽略坏条目，其余正常恢复', () async {
      await store.write(
        jsonEncode({
          'schema': 1,
          'active': 'user-good',
          'plugins': [
            sampleJson(id: 'user-good'),
            {'id': 'no-colors', 'name': '坏的'},
          ],
        }),
      );
      final m = PixelThemeManager(store: store);
      await m.load();
      expect(m.installed.map((p) => p.id), ['user-good']);
      expect(m.active.id, 'user-good');
    });

    test('reset 全部卸掉并清盘', () async {
      final a = PixelThemePlugin.parse(sampleJson(id: 'user-a')).plugin!;
      await manager.install(a);
      await manager.reset();

      expect(manager.installed, isEmpty);
      expect(manager.active.id, 'paper');
      expect(PixelThemes.registeredIds, isEmpty);
      expect(await store.read(), isNull);
    });

    test('导出包可再次导入（换台机器继续用）', () async {
      final a = PixelThemePlugin.parse(sampleJson(id: 'user-a')).plugin!;
      final b = PixelThemePlugin.parse(sampleJson(id: 'user-b')).plugin!;
      await manager.install(a);
      await manager.install(b);
      final exported = manager.exportBundle();

      for (final id in PixelThemes.registeredIds) {
        PixelThemes.unregister(id);
      }
      final fresh = PixelThemeManager(store: MemoryThemeStore());
      await fresh.load();
      final results = await fresh.installBundle(exported);
      expect(results.where((r) => r.ok).length, 2);
      expect(fresh.installed.map((p) => p.id).toSet(), {'user-a', 'user-b'});
    });
  });
}
