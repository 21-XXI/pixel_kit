/// 存储层聚合：接口 + 内存实现 + 平台相关的文件实现。
///
/// 这里用了**条件导出**：IO 平台拿到真 `FileThemeStore`，Web 拿到占位版。
/// 这样 `kit.dart` 可以无条件 export 本文件，Web 构建也不会因为 `dart:io` 炸掉。
library;

export 'theme_store_base.dart';
export 'theme_store_stub.dart' if (dart.library.io) 'theme_store_io.dart';
