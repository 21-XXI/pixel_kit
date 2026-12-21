// 最小可跑示例：一块像素画布 + 一张卡片 + 主题切换。
//
//   flutter pub get
//   flutter run -d windows     （或 macos / linux / chrome）
//
// 想连主题插件一起试，见 README 的「主题插件」一节。

import 'package:flutter/widgets.dart';
import 'package:pixel_kit/kit.dart';

void main() {
  // 截图回归或系统「减少动态效果」时可以冻住逐帧动画
  PixelMotion.reduceMotion = false;
  runApp(const _DemoApp());
}

class _DemoApp extends StatefulWidget {
  const _DemoApp();

  @override
  State<_DemoApp> createState() => _DemoAppState();
}

class _DemoAppState extends State<_DemoApp> {
  PixelThemeSpec _spec = PixelThemes.paper;
  bool _on = true;
  int _tab = 0;

  void _next() {
    final all = PixelThemes.all;
    final i = all.indexWhere((s) => s.id == _spec.id);
    setState(() => _spec = all[(i + 1) % all.length]);
  }

  @override
  Widget build(BuildContext context) {
    return PixelCanvas(
      spec: _spec,
      child: PixelOverlayHost(
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: Align(
            alignment: Alignment.topLeft,
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: PixelCard(
                title: '像素控件',
                icon: PixelIcons.sparkle,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const PixelTag('主题'),
                    const SizedBox(height: 8),
                    Text('${_spec.name} · ${_spec.id}'),
                    const SizedBox(height: 8),
                    PixelSegmented(
                      options: const ['日记', '控件库', '主题'],
                      index: _tab,
                      onChanged: (i) => setState(() => _tab = i),
                    ),
                    const SizedBox(height: 8),
                    PixelCheckbox(
                      value: _on,
                      label: '启用像素字体',
                      onChanged: (v) => setState(() => _on = v),
                    ),
                    const SizedBox(height: 8),
                    PixelButton(
                      label: '换下一套主题',
                      icon: PixelIcons.sparkle,
                      onPressed: _next,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
