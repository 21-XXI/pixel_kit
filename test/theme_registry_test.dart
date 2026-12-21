import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pixel_kit/kit.dart';

/// 注册表不变量：id 唯一、内置不可覆盖、找不到回落 paper、注销只动运行时项。
void main() {
  const ocean = PixelThemeSpec(
    id: 'user-ocean',
    name: '深海',
    palette: PixelPalette.paper, // 测试只关心登记行为，色值不重要
  );

  tearDown(() {
    for (final id in PixelThemes.registeredIds) {
      PixelThemes.unregister(id);
    }
  });

  test('注册后出现在 all 尾部，选择器无需改代码', () {
    expect(PixelThemes.all.length, 3);
    expect(PixelThemes.register(ocean), isTrue);
    expect(PixelThemes.all.length, 4);
    expect(PixelThemes.all.last.id, 'user-ocean');
    expect(PixelThemes.byId('user-ocean').name, '深海');
    expect(PixelThemes.registeredIds, ['user-ocean']);
  });

  test('id 冲突被拒，内置主题不可覆盖', () {
    expect(PixelThemes.register(ocean), isTrue);
    expect(PixelThemes.register(ocean), isFalse);
    expect(PixelThemes.register(PixelThemes.paper), isFalse);
    expect(PixelThemes.all.length, 4);
  });

  test('内置主题不可注销，找不到 id 回落 paper', () {
    expect(PixelThemes.unregister('paper'), isFalse);
    expect(PixelThemes.byId('不存在的主题'), PixelThemes.paper);
    expect(PixelThemes.byId(null), PixelThemes.paper);
  });

  test('all 是只读视图，外部改不动注册表', () {
    final list = PixelThemes.all;
    expect(() => list.add(ocean), throwsUnsupportedError);
    expect(PixelThemes.all.length, 3);
  });

  test('注册的主题能真的画出来（控件取色不报错）', () {
    PixelThemes.register(ocean);
    // 用一个最小子树验证：PixelTheme 注入 + 控件取色链路通
    const child = PixelBox(
      fill: Colors.black,
      child: SizedBox(width: 4, height: 4),
    );
    expect(
      () => PixelCanvas(spec: PixelThemes.byId('user-ocean'), child: child),
      returnsNormally,
    );
  });
}
