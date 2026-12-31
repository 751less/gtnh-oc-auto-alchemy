# gtnh-oc-auto-alchemy

[English](README.md)

GTNH 2.9.x 中血魔法 **炼金之谣（Ballad of Alchemy）** 的 OpenComputers 控制程序。它自动管理血之祭坛上的配方样品，让你不必手动更换样品也能持续运行仪式。运行时画面只显示当前状态和产物。

## 前置条件

- GTNH 2.9.x，包含血魔法；随附配方数据对应 GTNH 2.9.3。
- 一台 OpenComputers 电脑和转运器（Transposer）；红石 I/O 端口可选。
- 在线安装/更新需要 Internet Card 且服务器允许联网。
- 一套可用的炼金之谣布局（见下方布局）。

## 布局

```text
[OC 电脑 / 组件网络]
  |
  +-- [祭坛转运器] -- [血之祭坛]（按特征识别）
  |        |
  |        +-- [样品容器]（手动选侧面）
  |        +-- [仪式输入容器]（手动选侧面）
  |        +-- [外部输入箱]（手动选侧面）
  |
  +-- [炼金台转运器] -- [炼金术台]（按特征识别）
  |
  +-- [红石 I/O 端口]（可选；活跃批次信号）
```

转运器可以复用；三个容器从祭坛转运器的侧面中选择。

## 快速开始

1. 在线安装或更新：在 OpenComputers 终端运行
   ```sh
   wget -f https://raw.githubusercontent.com/751less/gtnh-oc-auto-alchemy/main/alchemy-update.lua /home/alchemy-update.lua && alchemy-update
   ```
   更新程序只下载 `alchemy.lua`、`diagnose.lua` 和 `src/`，保留现有的 `alchemy.cfg`。
2. 在 `/home` 运行 `alchemy`，首次运行按屏幕提示完成设置：
   ```sh
   alchemy
   ```
3. 把一种配方的原料放进外部输入箱，并在样品容器里放好对应样品。等程序把外部输入箱搬空后再放下一批；程序在等待缺失的样品或因错误停住时，不要往箱里加东西。

### 手动安装

无法联网时，从 [Releases](https://github.com/751less/gtnh-oc-auto-alchemy/releases/latest) 下载最新压缩包，解压出 `alchemy.lua`、`diagnose.lua` 和 `src/` 放到 `/home`。入口需保持为 `/home/alchemy.lua`。也可以直接从仓库复制这些文件。

## 文档

- 完整行为、摆放规则与失败处理：[docs/MATCHING.md](docs/MATCHING.md)
- 设置、配置、诊断与测试：[docs/USAGE.md](docs/USAGE.md)
- 配方数据、版本与审计：[docs/README.md](docs/README.md)

## 许可证

MIT License，见 [LICENSE](LICENSE)。
