# docs — 炼金之谣资料索引

程序入口在 [../alchemy.lua](../alchemy.lua)，运行时模块在 [../src/lib/](../src/lib/)，配方数据在 [../src/recipes.lua](../src/recipes.lua)；安装与启动见 [../README.zh-CN.md](../README.zh-CN.md)。本目录不参与运行，不用复制到游戏电脑。

## 先看结论

- 配方被 GTNH CoreMod 改写，不是脚本；最终 **60 条** = 19 条基础保留 + 40 条 CoreMod（39 条替换 + 1 条新增）+ 1 条 EFR。
- 生效数据：[recipes.json](recipes.json)、[../src/recipes.lua](../src/recipes.lua)。
- 程序行为看 [MATCHING.md](MATCHING.md)；日常使用看 [USAGE.md](USAGE.md)。

## 文件

| 文件 | 内容 |
|---|---|
| [recipes.json](recipes.json) | 60 条有效配方与匹配语义 |
| [../src/recipes.lua](../src/recipes.lua) | 运行时 Lua 数据（运行必需） |
| [RECIPES.md](RECIPES.md) | 中文配方表 |
| [MATCHING.md](MATCHING.md) | 程序行为、失败处理、红石 |
| [USAGE.md](USAGE.md) | 设置、配置、诊断、测试 |
| [RESEARCH.md](RESEARCH.md) | 魔改结论与证据摘要 |
| [recipe_audit.json](recipe_audit.json) | 完整审计数据（旧配方、移除记录、源码来源） |
| [../src/lib/](../src/lib/) | 运行时模块（运行必需） |

## 目标版本

GTNH 2.9.3（Minecraft 1.7.10、Blood Magic 1.9.21、GTNH CoreMod 2.9.108、GT5-Unofficial 5.09.54.279、Et Futurum Requiem 2.6.68）。整合包升级后重新提取。
