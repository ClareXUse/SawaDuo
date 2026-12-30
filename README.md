# SawaDuo · 白川

双人联机游戏的 Godot 客户端，面向 Windows 和 Android。

## 开发

使用 Godot 4.6.1 .NET 打开 `game/project.godot`，等待资源导入。入口场景为 Start.tscn。工程包含地图、贴图、音效和客户端所需的二进制资源。

在仓库根目录运行 `python release_checks.py` 检查游戏脚本。设计文档见 [design](design)，版本历史见 [更新日志](更新日志.md)，协作规则见 [AGENTS.md](AGENTS.md)。

## 本地依赖

- 房主服务、房间数据和签名材料保存在本机 private 目录，克隆仓库无法独立开设房间或签发正式更新。
- Windows 构建脚本使用 tools 下的 Godot 控制台程序、本机 Android SDK 和导出模板。构建前需配置本地路径和输出目录。优先使用 stage.ps1 进行隔离构建。
- 安装包、历史更新包、测试日志、验证截图和录像未入库。设计文档中引用的对照媒体保留在本机。
