import 'package:flutter/material.dart';

import 'pixel_theme.dart';

/// 画布内的浮层宿主。
///
/// 为什么不用 `Overlay` / `showDialog`：整屏像素缩放是 `Transform.scale` 做的，
/// Navigator 的 Overlay 在 Transform 子树之外，弹出来的东西会按未缩放的坐标定位，
/// 位置和尺寸全错。所以浮层必须活在 PixelCanvas 子树内的一个 Stack 里。
class PixelOverlayHost extends StatefulWidget {
  const PixelOverlayHost({super.key, required this.child});

  final Widget child;

  @override
  State<PixelOverlayHost> createState() => PixelOverlayHostState();
}

class PixelOverlayHostState extends State<PixelOverlayHost> {
  final GlobalKey _stack = GlobalKey();
  Widget? _entry;
  String? _entryTag;
  Offset _at = Offset.zero;
  bool _center = false;
  final List<Widget> _toasts = [];

  /// 把任意子控件的位置换算成画布坐标（走过 Transform，交给 localToGlobal 处理）
  Offset localOf(GlobalKey key) {
    final self = key.currentContext?.findRenderObject() as RenderBox?;
    final host = _stack.currentContext?.findRenderObject() as RenderBox?;
    if (self == null || host == null) return Offset.zero;
    return self.localToGlobal(Offset.zero, ancestor: host);
  }

  Size sizeOf(GlobalKey key) {
    final self = key.currentContext?.findRenderObject() as RenderBox?;
    return self?.size ?? Size.zero;
  }

  /// 在美术像素坐标 (at) 处展开一层浮层，点空白处自动关闭
  void showAt(Offset at, Widget child, {String? tag}) {
    setState(() {
      _entry = child;
      _entryTag = tag;
      _at = at;
      _center = false;
    });
  }

  void showCenter(Widget child, {String? tag}) {
    setState(() {
      _entry = child;
      _entryTag = tag;
      _center = true;
    });
  }

  /// tag 为空时无条件关闭；带 tag 时只关自己那一层，避免 tooltip 关掉对话框
  void hide({String? tag}) {
    if (_entry == null) return;
    if (tag != null && _entryTag != tag) return;
    setState(() => _entry = null);
  }

  bool get isOpen => _entry != null;

  void pushToast(Widget toast) {
    setState(() => _toasts.add(toast));
  }

  void removeToast(Widget toast) {
    if (!mounted) return;
    setState(() => _toasts.remove(toast));
  }

  @override
  Widget build(BuildContext context) {
    return PixelOverlayScope(
      host: this,
      child: Stack(
        key: _stack,
        children: [
          widget.child,
          if (_entry != null) ...[
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => hide(),
                child: _center
                    ? ColoredBox(
                        color: PixelTheme.paletteOf(context).bg0
                            .withValues(alpha: 0.55),
                      )
                    : const SizedBox.expand(),
              ),
            ),
            if (_center)
              Positioned.fill(
                child: Align(alignment: Alignment.center, child: _entry!),
              )
            else
              Positioned(left: _at.dx, top: _at.dy, child: _entry!),
          ],
          if (_toasts.isNotEmpty)
            Positioned(
              left: 0,
              right: 0,
              bottom: 18,
              child: IgnorePointer(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (var i = _toasts.length - 1; i >= 0; i--)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Center(child: _toasts[i]),
                      ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class PixelOverlayScope extends InheritedWidget {
  const PixelOverlayScope({
    super.key,
    required this.host,
    required super.child,
  });

  final PixelOverlayHostState host;

  @override
  bool updateShouldNotify(PixelOverlayScope old) => old.host != host;
}

abstract final class PixelOverlay {
  const PixelOverlay._();

  static PixelOverlayHostState of(BuildContext context) {
    final scope = context
        .dependOnInheritedWidgetOfExactType<PixelOverlayScope>();
    assert(scope != null, '页面里没有 PixelOverlayHost，浮层无处可挂');
    return scope!.host;
  }
}
