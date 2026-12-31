# 使用说明

安装和启动见 [../README.zh-CN.md](../README.zh-CN.md)。完整行为见 [MATCHING.md](MATCHING.md)。运行时只需要 `alchemy.lua` 和 `src/`；`diagnose.lua`、`docs/`、`tests/` 不参与运行。

## 常用

- 改设置：运行中按 `c`，保存后立即生效；退出 `Ctrl+C`。
- 配置：入口同目录 `alchemy.cfg`，`version=3`（v1/v2 不兼容）。保存语言、三个手动侧面、检测周期（1–20）和启用时的红石端口/方向；不保存库存转运器地址或自动识别的祭坛/炼金台方向。

## 红石

默认关闭。设置里选端口和输出方向即启用，选“关闭”停用。活跃批次输出 15，其余 0。回读、重试和不可达限制见 [MATCHING.md](MATCHING.md)。

## 诊断

`diagnose.lua` 是只读工具。在电脑上运行：

```sh
diagnose
diagnose /home/my-diagnose.log
```

它列出组件、转运器侧面和红石输出，并把报告写到脚本旁的 `diagnose.log`（或指定路径）。

## 测试

```sh
python -m pip install -r tests/requirements.txt
python tests/run.py
```

测试套件基于旧流程，尚未同步；不要用它判断当前实机行为。
