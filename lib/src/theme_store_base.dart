/// 主题插件的持久化接口。
///
/// 库本身不绑定任何存储：桌面/移动传 [FileThemeStore]（走 dart:io），
/// Web 或测试传 [MemoryThemeStore]，宿主想塞进 shared_preferences / 数据库也行，
/// 实现这一个类就够。库的「零依赖」不能因为持久化破功。
abstract class PixelThemeStore {
  /// 读原始 JSON 字符串；没存过返回 null。
  Future<String?> read();

  /// 写原始 JSON 字符串（整体覆盖）。
  Future<void> write(String data);

  /// 清空（卸载全部插件 / 重置时用）。
  Future<void> clear();
}

/// 内存实现：测试与 Web 兜底。进程退出即消失。
class MemoryThemeStore implements PixelThemeStore {
  MemoryThemeStore([this._data]);

  String? _data;

  @override
  Future<String?> read() async => _data;

  @override
  Future<void> write(String data) async => _data = data;

  @override
  Future<void> clear() async => _data = null;
}
