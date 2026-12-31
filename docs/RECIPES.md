# 炼金之谣（Ballad of Alchemy）真实配方表

GTNH 2.9.3（Minecraft 1.7.10，Blood Magic 1.9.21，CoreMod 2.9.108）。

**60 条 = 19 条基础保留 + 40 条 CoreMod（39 替换 + 1 新增 `largeBloodStoneBrick`）+ 1 条 EFR（`shulker_shell`）。** 魔改在 CoreMod Java 代码，不在脚本；证据见 [RESEARCH.md](RESEARCH.md) / [recipe_audit.json](recipe_audit.json)。

数据：[recipes.json](recipes.json) · [recipes.lua](../src/recipes.lua) · 匹配 [MATCHING.md](MATCHING.md)

- 物品 `模组ID:注册名@damage`；`@*` = 通配符 `32767`。
- 输入**无序**、全部必需；`×n` 为数量，重复项已合并。输出 `×n` 为产量；**样品始终 1 个**。
- 只按物品 + damage 匹配；**忽略 NBT、堆叠数量，不用矿物词典**。
- `amountNeeded` 是每进度点 LP；单次总消耗 `100 × amountNeeded` LP（加速不改总消耗）。
- 宝珠：1 Weak / 2 Apprentice / 3 Magician / 4 Master / 5 Archmage / 6 Transcendent。

## 1. Blood Magic 基础配方（保留，19 条）

| 序号 | 产物 | 宝珠等级 | amountNeeded | 输入（无序） |
|---|---|---:|---:|---|
| r001 | `minecraft:gunpowder@0` ×2 | 1 | 2 | `minecraft:gunpowder@0` + `minecraft:coal@0` + `minecraft:sand@0` |
| r002 | `minecraft:flint@0` ×2 | 1 | 1 | `minecraft:gravel@0` + `minecraft:flint@0` |
| r003 | `minecraft:grass@0` | 1 | 2 | `minecraft:dirt@0` + `minecraft:dye@15` + `minecraft:wheat_seeds@0` ×2 |
| r004 | `minecraft:bread@0` | 1 | 1 | `minecraft:wheat@0` + `minecraft:sugar@0` |
| r005 | `minecraft:sand@0` ×2 | 1 | 1 | `minecraft:cobblestone@0` + `minecraft:gunpowder@0` |
| r006 | `minecraft:clay@0` ×4 | 1 | 2 | `minecraft:hardened_clay@*` ×4 + `minecraft:water_bucket@0` |
| r007 | `minecraft:string@0` ×4 | 1 | 1 | `minecraft:wool@*` + `minecraft:flint@0` |
| r008 | `minecraft:gravel@0` ×2 | 1 | 1 | `minecraft:stone@0` + `minecraft:gunpowder@0` |
| r009 | `minecraft:obsidian@0` | 1 | 1 | `minecraft:water_bucket@0` + `minecraft:lava_bucket@0` |
| r010 | `minecraft:paper@0` | 1 | 1 | `minecraft:reeds@0` |
| r011 | `minecraft:soul_sand@0` ×3 | 3 | 3 | `minecraft:sand@0` ×3 + `minecraft:water_bucket@0` + `AWWayofTime:weakBloodShard@0` |
| r012 | `minecraft:mycelium@0` | 2 | 5 | `minecraft:grass@0` + `minecraft:brown_mushroom@0` + `minecraft:red_mushroom@0` |
| r013 | `minecraft:ice@0` | 1 | 2 | `minecraft:water_bucket@0` + `minecraft:snowball@0` |
| r014 | `minecraft:potion@0` | 1 | 1 | `minecraft:glass_bottle@0` + `minecraft:cactus@0` |
| r015 | `minecraft:water_bucket@0` | 1 | 1 | `minecraft:bucket@0` + `minecraft:cactus@0` |
| r016 | `minecraft:glass_bottle@0` ×3 | 1 | 1 | `minecraft:glass@*` ×3 |
| r017 | `minecraft:ghast_tear@0` ×2 | 5 | 100 | `minecraft:ghast_tear@0` + `AWWayofTime:bloodMagicBaseAlchemyItems@4` + `AWWayofTime:weakBloodShard@0` + `minecraft:soul_sand@0` ×2 |
| r018 | `minecraft:coal@0` ×5 | 1 | 1 | `minecraft:coal@1` ×5 |
| r019 | `minecraft:clay_ball@0` ×4 | 2 | 5 | `minecraft:sand@0` + `minecraft:water_bucket@0` |

## 2. GTNH CoreMod 改写 / 新增（40 条，r020–r059）

| 序号 | 产物 | 宝珠等级 | amountNeeded | 输入（无序） |
|---|---|---:|---:|---|
| r020 | `AWWayofTime:largeBloodStoneBrick@0` ×4 | 3 | 25 | `AWWayofTime:ritualStone@0` ×4 + `AWWayofTime:weakBloodShard@0` |
| r021 | `AWWayofTime:simpleCatalyst@0` | 1 | 5 | `Thaumcraft:ItemEssence@0` + `Genetics:misc@4` + `minecraft:glowstone_dust@0` + `minecraft:redstone@0` + `minecraft:gunpowder@0` |
| r022 | `AWWayofTime:crystallos@0` | 2 | 10 | `BiomesOPlenty:hardIce@0` + `gregtech:gt.metaitem.01@2702` ×3 + `AWWayofTime:simpleCatalyst@0` |
| r023 | `AWWayofTime:sanctus@0` | 2 | 10 | `gregtech:gt.metaitem.01@2351` + `minecraft:glowstone_dust@0` ×2 + `gregtech:gt.metaitem.01@2890` + `AWWayofTime:simpleCatalyst@0` |
| r024 | `AWWayofTime:weakFillingAgent@0` | 3 | 20 | `AWWayofTime:simpleCatalyst@0` + `minecraft:glowstone_dust@0` + `minecraft:redstone@0` + `minecraft:nether_wart@0` + `minecraft:blaze_powder@0` |
| r025 | `AWWayofTime:weakBindingAgent@0` | 2 | 20 | `AWWayofTime:simpleCatalyst@0` ×2 + `gregtech:gt.metaitem.01@2020` + `gregtech:gt.metaitem.01@2805` ×2 |
| r026 | `AWWayofTime:mundaneLengtheningCatalyst@0` | 3 | 40 | `gregtech:gt.metaitem.01@2028` + `minecraft:redstone@0` ×2 + `AWWayofTime:simpleCatalyst@0` + `AWWayofTime:weakBindingAgent@0` |
| r027 | `AWWayofTime:averageLengtheningCatalyst@0` | 4 | 60 | `AWWayofTime:standardBindingAgent@0` + `AWWayofTime:mundaneLengtheningCatalyst@0` ×2 + `AWWayofTime:bloodMagicBaseAlchemyItems@3` |
| r028 | `AWWayofTime:greaterLengtheningCatalyst@0` | 4 | 80 | `AWWayofTime:aquasalus@0` + `AWWayofTime:averageLengtheningCatalyst@0` ×2 + `AWWayofTime:bloodMagicBaseAlchemyItems@3` |
| r029 | `AWWayofTime:mundanePowerCatalyst@0` | 3 | 40 | `gregtech:gt.metaitem.01@2028` + `minecraft:glowstone_dust@0` ×2 + `AWWayofTime:simpleCatalyst@0` + `AWWayofTime:weakBindingAgent@0` |
| r030 | `AWWayofTime:averagePowerCatalyst@0` | 4 | 60 | `AWWayofTime:standardBindingAgent@0` + `AWWayofTime:mundanePowerCatalyst@0` ×2 + `AWWayofTime:bloodMagicBaseAlchemyItems@3` |
| r031 | `AWWayofTime:greaterPowerCatalyst@0` | 4 | 80 | `AWWayofTime:incendium@0` + `AWWayofTime:averagePowerCatalyst@0` ×2 + `AWWayofTime:bloodMagicBaseAlchemyItems@3` |
| r032 | `AWWayofTime:standardBindingAgent@0` | 3 | 40 | `gregtech:gt.metaitem.01@2028` + `AWWayofTime:weakBindingAgent@0` ×2 + `AWWayofTime:sanctus@0` + `AWWayofTime:crystallos@0` |
| r033 | `AWWayofTime:aether@0` | 2 | 10 | `EMT:EMTItems@8` + `minecraft:feather@0` ×2 + `minecraft:ghast_tear@0` + `AWWayofTime:simpleCatalyst@0` |
| r034 | `minecraft:web@0` | 1 | 5 | `minecraft:string@0` ×5 |
| r035 | `AWWayofTime:bloodMagicBaseAlchemyItems@5` | 1 | 5 | `minecraft:bone@0` ×4 + `minecraft:gunpowder@0` |
| r036 | `minecraft:leather@0` ×3 | 1 | 6 | `minecraft:rotten_flesh@0` ×3 + `minecraft:water_bucket@0` + `minecraft:flint@0` |
| r037 | `minecraft:fire_charge@0` | 1 | 9 | `minecraft:blaze_powder@0` + `gregtech:gt.metaitem.01@2535` + `minecraft:gunpowder@0` |
| r038 | `AWWayofTime:incendium@0` | 2 | 10 | `gregtech:gt.metaitem.01@2541` + `minecraft:blaze_powder@0` + `gregtech:gt.metaitem.01@1347` + `gregtech:gt.metaitem.01@2807` + `AWWayofTime:simpleCatalyst@0` |
| r039 | `AWWayofTime:magicales@0` | 2 | 10 | `Thaumcraft:ItemResource@1` + `Thaumcraft:ItemResource@14` + `gregtech:gt.metaitem.01@2330` + `minecraft:gunpowder@0` + `AWWayofTime:simpleCatalyst@0` |
| r040 | `AWWayofTime:crepitous@0` | 2 | 10 | `AWWayofTime:blankSlate@0` ×2 + `minecraft:gunpowder@0` ×2 + `AWWayofTime:simpleCatalyst@0` |
| r041 | `AWWayofTime:terrae@0` | 2 | 10 | `appliedenergistics2:item.ItemMultiMaterial@45` + `gregtech:gt.metaitem.01@2935` + `gregtech:gt.metaitem.01@2936` + `gregtech:gt.metaitem.01@2804` + `AWWayofTime:simpleCatalyst@0` |
| r042 | `AWWayofTime:aquasalus@0` | 2 | 10 | `Natura:waterdrop@0` + `gregtech:gt.metaitem.01@2543` ×2 + `minecraft:dye@0` + `AWWayofTime:simpleCatalyst@0` |
| r043 | `AWWayofTime:tennebrae@0` | 2 | 10 | `gregtech:gt.metaitem.01@2804` + `gregtech:gt.metaitem.01@2535` + `gregtech:gt.metaitem.01@2536` + `gregtech:gt.metaitem.01@2538` + `AWWayofTime:simpleCatalyst@0` |
| r044 | `AWWayofTime:activationCrystal@1` | 4 | 500 | `AWWayofTime:activationCrystal@0` + `AWWayofTime:demonBloodShard@0` + `AWWayofTime:bloodMagicBaseAlchemyItems@0` + `AWWayofTime:aquasalus@0` + `AWWayofTime:aether@0` |
| r045 | `AWWayofTime:standardFillingAgent@0` | 4 | 40 | `AWWayofTime:weakFillingAgent@0` + `AWWayofTime:terrae@0` + `AWWayofTime:aquasalus@0` |
| r046 | `AWWayofTime:enhancedFillingAgent@0` | 4 | 60 | `AWWayofTime:standardFillingAgent@0` + `AWWayofTime:magicales@0` + `AWWayofTime:crystallos@0` + `AWWayofTime:aether@0` + `AWWayofTime:sanctus@0` |
| r047 | `AWWayofTime:bloodMagicBaseAlchemyItems@3` | 3 | 15 | `AWWayofTime:simpleCatalyst@0` + `AWWayofTime:terrae@0` ×2 + `minecraft:dye@15` + `minecraft:nether_wart@0` |
| r048 | `AWWayofTime:bloodMagicBaseAlchemyItems@4` | 4 | 30 | `AWWayofTime:bloodMagicBaseAlchemyItems@3` + `AWWayofTime:bloodMagicBaseAlchemyItems@8` ×2 + `AWWayofTime:bloodMagicBaseAlchemyItems@5` + `gregtech:gt.metaitem.01@1086` |
| r049 | `AWWayofTime:itemComplexSpellCrystal@0` | 3 | 150 | `AWWayofTime:blankSpell@0` + `AWWayofTime:weakBloodShard@0` ×2 + `dreamcraft:EngravedGoldChip@0` + `dreamcraft:EngravedDiamondCrystalChip@0` |
| r050 | `AWWayofTime:bloodMagicBaseItems@15` ×2 | 4 | 20 | `AWWayofTime:bloodMagicBaseAlchemyItems@4` + `AWWayofTime:imbuedSlate@0` ×2 + `AWWayofTime:magicales@0` ×2 |
| r051 | `AWWayofTime:bloodMagicBaseItems@16` | 5 | 60 | `AWWayofTime:bloodMagicBaseItems@15` + `AWWayofTime:terrae@0` ×2 + `AWWayofTime:demonicSlate@0` |
| r052 | `AWWayofTime:bloodMagicBaseItems@17` | 5 | 120 | `AWWayofTime:bloodMagicBaseItems@27` + `AWWayofTime:bloodMagicBaseItems@16` ×2 + `AWWayofTime:aquasalus@0` + `AWWayofTime:incendium@0` |
| r053 | `AWWayofTime:bloodMagicBaseItems@30` | 6 | 250 | `AWWayofTime:bloodMagicBaseItems@17` + `AWWayofTime:bloodMagicBaseItems@29` ×2 + `AWWayofTime:weakBloodShard@0` + `AWWayofTime:bloodMagicBaseItems@27` |
| r054 | `AWWayofTime:bloodMagicBaseAlchemyItems@0` | 3 | 20 | `AWWayofTime:bloodMagicBaseAlchemyItems@3` + `AWWayofTime:incendium@0` ×2 + `TGregworks:tGregToolPartArrowHead@1520` ×2 |
| r055 | `AWWayofTime:bloodMagicBaseAlchemyItems@1` | 3 | 20 | `AWWayofTime:bloodMagicBaseAlchemyItems@3` + `AWWayofTime:tennebrae@0` ×2 + `witchery:ingredient@56` ×2 |
| r056 | `AWWayofTime:bloodMagicBaseAlchemyItems@2` | 3 | 20 | `AWWayofTime:bloodMagicBaseAlchemyItems@3` + `AWWayofTime:terrae@0` ×2 + `gregtech:gt.metaitem.01@2542` ×2 |
| r057 | `AWWayofTime:bloodMagicBaseAlchemyItems@6` | 3 | 40 | `AWWayofTime:bloodMagicBaseAlchemyItems@3` + `gregtech:gt.metaitem.01@2346` ×2 + `dreamcraft:ChargedCertusQuartzDust@0` ×2 |
| r058 | `AWWayofTime:bloodMagicBaseAlchemyItems@7` | 3 | 40 | `AWWayofTime:bloodMagicBaseAlchemyItems@3` + `gregtech:gt.metaitem.01@2702` ×2 + `gregtech:gt.metaitem.01@2379` ×2 |
| r059 | `AWWayofTime:bloodMagicBaseAlchemyItems@8` | 3 | 40 | `AWWayofTime:bloodMagicBaseAlchemyItems@3` + `IC2:itemDust2@2` ×2 + `gregtech:gt.metaitem.01@2367` ×2 |

## 3. Et Futurum Requiem 追加（1 条）

| 序号 | 产物 | 宝珠等级 | amountNeeded | 输入（无序） |
|---|---|---:|---:|---|
| r060 | `etfuturum:shulker_shell@0` ×8 | 2 | 10 | `thaumicbases:thauminiteHelmet@0` + `gregtech:gt.metaitem.01@2406` + `ThaumicHorizons:golemPowder@0` + `gregtech:gt.metaitem.01@2208` + `AWWayofTime:magicales@0` |

## 备注

- 通配符只在 3 条保留配方：r006 `minecraft:hardened_clay@*`、r007 `minecraft:wool@*`、r016 `minecraft:glass@*`。
- r054 的 `TGregworks:tGregToolPartArrowHead@1520` 原带 NBT `{material:"Titanium"}`；匹配忽略 NBT，程序数据也不保留 NBT 条件。
- 60 条输出 `(item, damage)` **互不重复**；r020 为新增产物（旧表无 `largeBloodStoneBrick` 配方），其余 39 条替换旧产物。
- 按最终注册顺序排列；被删的 40 条旧配方与完整映射见 [recipe_audit.json](recipe_audit.json)。
