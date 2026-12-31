# 炼金配方魔改调查

**结论：有魔改，来自 GTNH CoreMod 的 Java 代码，不是 Minetweaker / CraftTweaker 脚本。**

最终 **60 条**生效配方 = **19** 条 Blood Magic 基础保留 + **40** 条 CoreMod 重注册 + **1** 条 EFR 追加。

## 关键数字

| 项目 | 数量 |
|---|---:|
| Blood Magic 基础注册 | 59 |
| CoreMod 移除 | 40 条（39 次调用；`activationCrystal@1` 一次删 2 条） |
| 保留基础 | 19 |
| CoreMod 重注册 | 40（39 条替换 + 1 条新增 `largeBloodStoneBrick`） |
| EFR 追加 | 1（`shulker_shell`） |
| **最终有效** | **60** |

**最终顺序：19 条保留（原顺序） → 40 条 `ScriptBloodMagic` → 1 条 `ScriptEFR`。**

## 证据（短版）

- **不是脚本**：实例 `.zs` = 0；`minetweaker.log` 无脚本加载记录，且有 `Batch Remove 0 recipes`。
- **写入方只有两个**：扫描全部顶层 mod jar，只有 `BloodMagic-1.9.21.jar` 和 `GTNewHorizonsCoreMod-2.9.108.jar` 写入 `AlchemyRecipeRegistry` / `AlchemyRecipe`；其余引用是只读查询。
- **代码位置**：`ScriptBloodMagic` 移除后注册 40 条；`ScriptEFR` 注册 1 条；`BloodMagicHelper` 只提供删除方法；其它脚本没有删除炼金配方。
- **确实执行**：实例日志有 `Loaded Blood Magic script`、`Loaded Et Futurum Requiem script`；CoreMod 在 post-init 运行，因此排在基础配方之后。
- **数据一致**：`recipes.json` 与 `recipes.lua` 在 Lua VM 执行后逐字段比对一致（60 条）；审计文件保留全部 59 条旧配方、40 条移除记录和源码表达式。
- 完整证据、旧配方、逐条映射都在 [recipe_audit.json](recipe_audit.json)，本文不重复。

## 限制

1. **静态分析，不是运行时内存转储**：未启动游戏；依据为对应版本源码、实例 jar 字节码、实例配置与已有启动日志。
2. **升级整合包必须重提取**：版本固定在 Blood Magic 1.9.21、CoreMod 2.9.108、GT5U 5.09.54.279、EFR 2.6.68；版本变化后移除/注册内容与物品 ID 都可能变。
3. **TGregworks 的 meta 由配置决定**：`TGregworks.cfg` 的 `material-id` 中 `Titanium=1520`，与 CoreMod 硬编码的 `1520` 一致；配置重生成后需重查。

## 文件

- [RECIPES.md](RECIPES.md)：最终 60 条中文表（先看这个）
- [recipes.json](recipes.json) / [recipes.lua](../src/recipes.lua)：机器可读有效数据
- [recipe_audit.json](recipe_audit.json)：旧配方、移除记录、完整溯源
- [MATCHING.md](MATCHING.md)：程序行为与规则
- [USAGE.md](USAGE.md)：设置、配置、诊断与测试
- [README.md](README.md)：文档索引
