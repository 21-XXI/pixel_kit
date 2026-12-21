import 'dart:io';

import 'theme_store_base.dart';

/// 落地成文件（桌面 / 移动）。默认放在应用数据目录下的 `theme_plugins.json`。
///
/// 写盘是原子的：先写 `.tmp` 再 `rename`，避免半截文件把下次启动的主题配置读坏。
class FileThemeStore implements PixelThemeStore {
  FileThemeStore(String path) : _file = File(path);

  /// 给不便算路径的宿主用：`%LOCALAPPDATA%\MDiary\theme_plugins.json`（Windows）
  /// 或 `~/.local/share/mdiary/theme_plugins.json`（Linux / macOS 用 Application Support）。
  factory FileThemeStore.appData({
    String app = 'mdiary',
    String file = 'theme_plugins.json',
  }) {
    final env = Platform.environment;
    final String base;
    if (Platform.isWindows) {
      base = env['LOCALAPPDATA'] ?? env['APPDATA'] ?? Directory.current.path;
    } else if (Platform.isMacOS) {
      base =
          '${env['HOME'] ?? Directory.current.path}/Library/Application Support';
    } else {
      base =
          env['XDG_DATA_HOME'] ??
          '${env['HOME'] ?? Directory.current.path}/.local/share';
    }
    return FileThemeStore(
      '$base${Platform.pathSeparator}$app${Platform.pathSeparator}$file',
    );
  }

  final File _file;

  String get path => _file.path;

  @override
  Future<String?> read() async {
    if (!await _file.exists()) return null;
    try {
      return await _file.readAsString();
    } on FileSystemException {
      return null;
    }
  }

  @override
  Future<void> write(String data) async {
    await _file.parent.create(recursive: true);
    final tmp = File('${_file.path}.tmp');
    await tmp.writeAsString(data, flush: true);
    await tmp.rename(_file.path);
  }

  @override
  Future<void> clear() async {
    if (await _file.exists()) await _file.delete();
  }
}
