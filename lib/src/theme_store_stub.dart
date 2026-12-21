import 'theme_store_base.dart';

/// 非 IO 平台（Web）的占位实现：编译得过，一调用就明确报「不支持」，
/// 而不是悄悄不持久化让宿主以为存住了。
class FileThemeStore implements PixelThemeStore {
  FileThemeStore(String path);

  factory FileThemeStore.appData({
    String app = 'mdiary',
    String file = 'theme_plugins.json',
  }) => FileThemeStore('$app/$file');

  String get path => '<unsupported>';

  Never _noIo() => throw UnsupportedError(
    '当前平台没有 dart:io，不能落文件。请给 PixelThemeManager 传一个基于 '
    'localStorage / shared_preferences 的 PixelThemeStore 实现。',
  );

  @override
  Future<String?> read() async => _noIo();

  @override
  Future<void> write(String data) async => _noIo();

  @override
  Future<void> clear() async => _noIo();
}
