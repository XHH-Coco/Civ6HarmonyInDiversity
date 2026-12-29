# changelog — cloud 分支

bingyang1132 的长期分支。本文件按时间倒序记录本分支的改动。

---

## 2026-12-29

### 地图：打散成片的丘陵

以前只有千河和恒河平原做过，其他图会出现几十格连成一片的丘陵，大草原最明显。
现在丘陵太密的地方会把多出来的挪到附近的平地，丘陵总量基本不变。连成一片的丘陵最多 6 格，再长就从中间切断。

- **新增**：大草原、大陆、盘古大陆、规则的盘古大陆、小型大陆、冰封大陆、特拉、湖泊、星罗棋布、红树林大陆、坦博帕塔丛林、湿地、七大汪洋、分裂碎片、大沙海。
- **千河、恒河平原**：改用同一个函数，修掉千河原来邻格算错、两张图打散太早的问题。千河丘陵数量和原来接近；恒河平原的强度和其他图一样，丘陵比原来多约 1 个百分点。
- **不变**：以丘陵或山脉为特色的德干高原、北风苔原、高加索山地、圭亚那高原、原始，以及群岛、潟湖和环礁、米粒岛屿。

**会改地图**：上面 17 张图的老种子全部作废。前后对比见 [docs/MapTestReport.md](../docs/MapTestReport.md) 2.6 节。

### 地图：修复高级设置里不生效或方向反了的选项

核对了全部 25 张图的六个选项（世界纪元、温度、降雨量、海平面、资源、启动位置）。下面这些现在按设置界面写的生效：

| 选项 | 地图 | 原来的问题 |
|---|---|---|
| 温度 | 冰封大陆、小型大陆、星罗棋布 | 选“标准”会在热和标准之间随机；选“随机”总是冷 |
| 世界纪元 | 冰封大陆、小型大陆 | 选“标准”是随机；选“旧”是标准 |
| 世界纪元 | 特拉 | “新”和“旧”反了 |
| 世界纪元选“随机” | 德干高原、北风苔原、原始、红树林大陆 | 抽不到全部档位 |
| 海平面 | 群岛、潟湖和环礁 | 选“标准”是随机，“高”没有对上 |
| 海平面选“随机” | 群岛、潟湖和环礁、冰封大陆、小型大陆 | 只往低了抽 |
| 海平面 | 大沙海、大草原、高加索山地、德干高原、北风苔原 | 选“低”陆地比标准还少 |
| 海平面 | 原始、分裂碎片 | 选“高”陆地不比标准少 |
| 降雨量选“随机” | 群岛、潟湖和环礁 | 抽的范围和其他图不同 |
| 启动位置 | 特拉、原始 | 平衡、传奇不调整出生点 |
| 启动位置 | 原始、七大汪洋、分裂碎片 | 平衡不平均各大陆的战略资源 |

**七大汪洋新增“海平面”选项**：以前设置界面没有这一项，每局随机。要以前的效果就选“随机”。

**城邦不再和文明出生在同一格**：陆地很少的图上偶尔会这样，导致开不了局。只影响原本会重叠的图。

**会改地图**：群岛、潟湖和环礁、冰封大陆、小型大陆、星罗棋布、七大汪洋的默认设置会变，老种子作废。
其余地图用单人默认设置时不变，只有改过上表选项的老种子会变。
联机的“启动位置”默认是平衡，所以特拉、原始、七大汪洋、分裂碎片的联机默认图也会变。

前后对比见 [docs/MapTestReport.md](../docs/MapTestReport.md) 2.5 节。

---

## 2026-12-22

### 开新局时把地图资源汇总写进日志

开新局加载完后，`Logs/Lua.log` 里搜 `HD 地图资源汇总`，能看到：

- 每个大陆抽到了哪些奢侈、战略、加成资源，各多少个；
- 每片海、每个湖有哪些资源，各多少个，带位置，已命名的带海名；
- 全图合计；
- HD 自己算的海域和游戏划分的是否一致。

只读不写，不影响对局。读档不输出。文件是 `UI/Additions/HD_MapResourceLog.lua`。

### 性能：三个每回合都跑的脚本少做重复工作

- `BinaryCompress`：只写变化的位。原来每次先全部清零再写回，会让没变的修正也重新生效一遍。
- `ResourceCost`：值没变就不写。
- `RegionalYields`：社区判定和接收区域不再重复计算；诊断日志默认关闭，
  需要时把文件开头的 `REGIONAL_YIELDS_DEBUG_PRINT` 改成 `true`。

玩法结果不变。测试脚本在 `performance` 分支的 `tools/perftest`。

---

## 2026-12-21

### 海洋模式：海藻和海洋奢侈改由 HD 自己生成

- **海藻森林**沿用 Suk 的规则，高纬度更多，改为在放资源之前生成。
- **海洋奢侈按海域分布**：每片有名字的海有自己的 1～3 种，同种成组出现，不再按大洲分。
  不开海洋模式时也用同一套逻辑。开海洋模式时总量和改动前大致相同，盘古大陆偏少约四分之一。
- **Suk 的地图脚本停用**（`ModSupport/SukOceans/HD_SkipSukMapGen.lua`）。它在部分地图上会崩溃，
  崩了整局没有海洋奢侈，这个问题一并消失。官方固定地图和自带资源生成的第三方地图仍交给 Suk，
  图上没有海洋奢侈时让它跳过资源部分，避免崩溃。
- 删掉以前覆盖 Suk 两个 Lua 的做法和配套工具：在真实游戏里没有生效。

**会改地图**：老种子的海洋奢侈都会变，后面放的资源也跟着变。海域划分和脚本执行顺序还需要实机确认一次，
办法和已测内容见 [docs/MapTestReport.md](../docs/MapTestReport.md)。

### 加成资源池：开蔬菜包后仍能开出行业和公司

加成资源种类太多时，每块大陆只抽一部分来放。抽取概率按行业类别校正，
石灰岩、花岗岩、安山岩、小麦、大麦、牛、绵羊、稻米、玉米、土豆、铜、铅每块大陆必带，至少放 2 个（后续去重偶尔会清掉 1 个）；大陆上没有合适地形的除外。

巨大地图、每组 40 张，主要文明势力范围内平均可开的种数（行业 / 公司）：

| | 不开蔬菜包 | 开蔬菜包，改动前 | 开蔬菜包，改动后 |
|---|---|---|---|
| 千河 | 7.40 / 3.32 | 6.42 / 2.12 | 7.41 / 3.41 |
| 大草原 | 6.42 / 3.02 | 5.72 / 1.99 | 6.67 / 2.99 |

不开扩展资源包时不启用。

### 移除 `tools/`

差分测试和分支同步脚本只供开发用，游戏不加载，已移出分支。
要重跑测试，从[历史提交](https://github.com/XHH-Coco/Civ6HarmonyInDiversity/tree/c80842e/tools)取。

---

## 2026-08-26（三）

### 城邦人口溢出：两处改人口的缺陷

leader 反馈城邦人口偶尔异常增长、溢出成负数。先按"全盘搜 `ChangePopulation`"排查了本地 Mods
和创意工坊 148 个订阅模组，两边共 25 处调用，逐条看下来没有一处能造成无界的正向增长——
这个搜法方向对但不够，改人口至少还有 Modifier、食物产出、`AttachModifierByID` 三条路，都得单独查。
最后定位到两处，第一条基本可以解释这个现象。

**`Gameplay/UnitAbilities.lua:551` 间谍「幕后织网」缺人口下限保护。**
全项目 6 处减人口，只有它没写 `GetPopulation() > 1`。间谍所在城市经常就是城邦，
被打过的城邦 1 人口很常见，减到 0 或负数就会出数值错误。已补上判断，送间谍照旧无条件触发。

**`DLCSupport/HD_SEJONG.sql:203` 狄奥多拉圣地建筑送人口的修正没声明 `RunOnce`。**
`THEODORA_DISTRICT_HOLY_SITE_BUILDING_GRANT_CITIZEN` 是 `MODIFIER_SINGLE_CITY_ADD_POPULATION`，
但 `RunOnce` / `Permanent` / `SubjectStackLimit` 三个字段全走默认值，是全仓库唯一一个三重防护
都没有的加人口修正（对比 `HD_MEDITERRANEAN_COLONIES_CITY_ADD_POP` 写了 `1,1`，
`HD_LIBERATION_LINCOLN_POPULATION` 写了 `SubjectStackLimit=1`）。它由
`CivilizationTraits.lua` 的 `city:AttachModifierByID` 在运行时挂载，Lua 侧那个 property 闸门
只挡得住重复挂载，挡不住已挂载的非 RunOnce 效果在修正栈重建时重新生效。
已拆成单独的 insert 补上 `RunOnce=1, Permanent=1`；没加 `SubjectStackLimit`，
因为设计上每座圣地建筑各触发一次。

这条只影响拜占庭自己的城市，解释不了城邦，属于顺手修，不是主因。

### 巨大地图开大陆必崩：奢侈资源种类数越界

`Maps/Utility/ResourceGenerator.lua:__PrepareContinentsData` 算出的 `totalLuxuries`
从来没有和资源池的实际大小校验过：

```lua
local totalLuxuries = #continentsInUse * self.iLuxuriesPerRegion
                    + math.floor(self.iTargetPercentage/(12 - #continentsInUse)) - 2
...
local lux = self.aLuxuryIds[cur_index + j];   -- 越界时 = nil
ResourceBuilder.CanHaveResource(pPlot, lux)   -- nil 进 C++，直接崩
```

只开本体时，`RESOURCECLASS_LUXURY` 且 `Frequency > 0` 的陆地奢侈只有 **26** 种。
25 个地图脚本没有一个传 `LuxuriesPerRegion`，所以 `iLuxuriesPerRegion` 恒为 4。
`Maps.xml` 里 `MAPSIZE_HUGE` 的 `Continents` 是 6，于是：

| 大陆数 | 资源稀少 | 资源标准 | 资源丰富 |
|---|---|---|---|
| 4（标准） | 15 | 17 | 21 |
| 5（大型） | 20 | 22 | 26（刚好压线） |
| 6（巨大） | 24 | **27 越界** | **32 越界** |
| 7+（巨大多岛） | **29 越界** | **32 越界** | **38 越界** |

崩溃是巨大图独有的，跟反馈完全吻合；巨大 + 稀少资源算出来 24，擦边不崩，
所以"我巨大图没事"的说法多半是选了稀少。
`ModSupport/Resourceful2` 那三十多种奢侈由 `criteria="Resouceful2_Expansion2"` 门控，
开了丰富资源 2 池子就够大——这正是"只开本体才崩"的原因。

改法：先建好并洗牌 `aLuxuryIds`，再把池子大小传给 `__PrepareContinentsData` 给
`totalLuxuries` 封顶；除数用 `math.max(12 - C, 1)` 兜底（大陆数到 12 会除零）；
逐大陆再夹一次 `num` 并同步回 `cont.numLuxuries`（`__PlaceLuxuryResources` 拿它当除数）；
封顶时打一行 print 便于以后从 Lua.log 看到。

`__PrepareContinentsData` 不抽随机数，两次 `GetShuffledCopyOfTable` 的相对顺序也没变，
**随机流没动**，封顶只在原先必崩的配置下才生效，老种子不受影响。

实机验证（巨大 + 大陆 + 丰富资源）：
`HD: totalLuxuries 32 超过可用奢侈种类 26，已封顶`，六块大陆分到 2+5+8+4+3+4 = 26，
正好用满池子，出生点全部落位，Lua.log 647 行零报错。

### 沿海低地：把一直在跑的实现转正（行为零变化）

从上面那局的日志里发现 `Map Script:   nil10077710270f eligible coastal tiles`。
`GlobalParameters.CACAPULCOTE_CHANGE_PERCENT_COASTAL_LOWLANDS` **从未写入过数据库**，
`Maps/` 下 14 处引用全靠原版代码里那个 `or 35` 兜住。也就是说：原版参数
`CLIMATE_CHANGE_PERCENT_COASTAL_LOWLANDS` 是 45，而 HD 一直在跑 35，
走的是原版那个从没生效过的兜底值。

顺着查还发现 `Rivers.lua` 和 `Rivers_And_Lakes.lua` 各把 `MarkCoastalLowlands`
定义了两次（471/688、526/743）。Lua 后定义覆盖先定义，写着 66% 的那份从未执行，
后一份和 `Utility/CoastalLowlands.lua` 的共用实现逐字节相同。

经 leader 判断：35 已经跑了很久、玩家反馈正常，没人测过 45 好不好，**按现状转正，一个数值不动**，
只把实现写规范：

- `Utility/CoastalLowlands.lua`：不再读那个不存在的参数，`35` 写死，来龙去脉写进注释
- `Rivers.lua` / `Rivers_And_Lakes.lua`：删掉两份本地定义，落到共用实现上（仍是 35%），
  留注释说明 66% 那份为何被删、想改回去要重新定义并实测
- 森林高地 77 / 大草原 66 / 新高地 66 / 北方山脉 60 / 湿地湖泊 75 / 湿地湖泊2 75：
  去掉 `= 77 or 40;` 这类死分支（Lua 里 `77 or 40` 恒为 77，那个 `or` 只会误导人）
- 8 处 print 改用真正生效的变量。远古图以前打印 45、实跑 68，也一并修了。
  `"% of"` 换成 `" percent of"`：Civ6 的 `print` 是 printf 风格，`%o` 被当八进制格式符，
  日志里那串乱码就是这么来的

各图实跑值改动前后完全一致，`iElevation` 的 1.2 / 1.6 / 1 也原样保留，所以老种子不受影响。

顺带记一笔：`iElevation` 对应引擎的 1M/2M/3M 三个整数档位，多数图写的 1.2、湿地湖泊系写的 1.6，
大概率都被截回 1，也就是白改。没动，留待以后实测。

### 清掉空的 Dark 事件面板

`CustomEvents/UI/HD_CustomEventPanel_Dark.lua` 是 0 字节，配套的 `.xml` 只是个
`<Context></Context>` 空壳，但两个都注册在 `DL.modinfo` 里，每局都往日志里丢一条
`Attempt to load empty file. Lua files must not be empty.`。

全仓库没有任何地方触发 `HD_TriggerCustomEventPanel_Dark`，也没有任何事件用
`UIStyle = 'Dark'`，是个没做完的占位。已删掉两个文件和 `DL.modinfo` 里的 4 处注册。
`CustomEvents/Database/TableDefinations.sql:10` 那行 style 声明保留——留着不生效，
以后真要做深色面板时直接补实现即可。

---

## 2026-08-11（五）

### 修掉 Suk's Oceans 的崩溃（leader 交办，只修崩溃不碰玩法）

`Suk_ResourceGenerator.lua:354` 那个 `operator < is not supported for number < nil`。
崩了会打断整个脚本，那一局的海洋奢侈品一个都不放。

做法：把上游两个文件 vendor 进 `ModSupport/SukOceans/`，靠 `ImportFiles` +
`criteria="Suk_Oceans_Rework_Expansion2"` 顶掉创意工坊那份（`include` 按文件名解析）。
生成脚本 `tools/vendor_suk_oceans.py`，上游原文件存在
`tools/maptest/versions/suk_upstream/` 作为合并基准。

四处补丁，全部防御性：

- `Suk_MapConvolution.lua`：尺寸每个实例现取（不吃类级常量，那是首次加载抓的一次，
  其中 `m_MapHeight` 还要过 `Select()` 里 Lua 5.0 时代的 `arg` 表）；
  `DoNormalise` 在 `iRange == 0` 时整体置零而不是除零
- `Suk_ResourceGenerator.lua`：权重表按地图尺寸铺满而不是挂在 `#tPlotsData.Plots` 上；
  比较函数对缺失权重兜底

**零行为改动，有证明**：新增 `tools/maptest/suk.lua`，8 种合成地图上分别跑上游版和
覆盖版，比对**每一格的最终资源**和 **`GetRandomNumber` 的调用次数**，8/8 完全相同
（含会走除零路径的"只有湖、无预置奢侈"用例）。三种变异（给 iMaxWeight 兜底、
置零改成置 1、比较函数反向）全部被抓到，不是空转。

**一处值得记下来的发现**：`DoNormalise` 那个守卫**在下游是 no-op**。把 NaN 换成 0
之后，`iMaxWeight` 从 0 起算、`0 > 0` 仍为假，`iWeight = 0/0` 又变回 NaN，
加权投放段照样整段失效。要真正启用加权投放还得给 `iMaxWeight` 兜底 ——
那**是**行为改动（差分里 8 个用例有 1 个结果不同），**故意没做**，
因为不在"只修崩溃"的范围内。

**唯一没法在游戏外验证的**：`ImportFiles` 到底有没有顶掉上游那份，取决于 VFS 解析
和 mod 加载顺序。所以覆盖版开头各加了一句 `HD: overriding <文件名>`，
开一局海洋模式在 `Logs/Lua.log` 里 grep 一下就知道。**没有这两句就说明覆盖没生效。**

不在范围内：湖里没有水域奢侈那件事是 HD 自己 `ResourceGenerator` 的问题
（Duel 图只试 1 种，而 Suk 给自己的海洋资源大多写死 `LakeEligible = 0`），另说。

---

## 2026-08-11（四）

Suk 那条交给 leader 了，这次把剩下两条做掉。**两条都会改地图、让老种子作废。**

### 世界纪元：改成"步长"作用在硬编码基准上（10 张图）

硬编码值是长期调出来的，所以不直接放开，而是把它当"标准纪元"的基准，
全局设置只提供 `-1 / 0 / +1` 的步长。两个消费者用**不同的作用方式**，因为量纲不同：

- `ApplyTectonics` 里 `world_age` 的每一处都是加减（`28±age`、`97-age`、`91-2*age`…），
  单位是分形百分位点，关心绝对差 → **加法，步长 0.5**
- `mountainRatio = A + C*B` 里 `B` 在 10 张图上从 4 变到 12，加法会产生
  +18%~+55% 不等的变化 → **乘法，×(1 ± 0.2)** 乘在最终值上

步长取 0.5 不取 1，是为了躲开两个点：`adj == 0` 会让丘陵带宽度归零
（9 张图的基准是 1，减 1 就踩上），`adj == 3` 是 `adjust_plates` 的阶跃点
（Highlands_XP2 的基准是 2，加 1 就踩上，板块数突跳 33%）。

Great_Sand_Sea / Great_Steppe / Highlands_XP2 另有一份内联的同类块，
里面的 `if world_age <= world_age_old` 改成判基准值 —— Great_Steppe 的
`world_age_old` 正好等于它的基准 1，不锁住的话步长 +1 会让它从真变假。

**"标准"档：七张图与改动前逐位一致**（脚本核对过）。

**顺带发现并修掉了第二个缺陷**：`MapConfiguration.GetValue("world_age")` 返回的是
设置序号 1/2/3，但 Forest_Highlands（比 3/5/7）、Great_Sand_Sea（比 3/7/10）、
Highlands_XP2（比 3/5/7）拿它去比自己的 `world_age_*` **常量**。后果是这三张图
选「老世界」会命中第一个分支拿到 `world_age_new`（方向反了），选「新」和「标准」
则全部掉进 `else` 变成随机。因为外层 `world_age` 是活的（喂火山数量那条路径），
所以这三张图**改之前火山数量基本是随机的**。像是有人改了常量之后顺手把比较的
数字也一起改了，没意识到被比较的是设置序号。

代价：这三张图的"标准"档会变（它本来就是坏的），而且在"新"和"标准"档上比以前
**少抽一次随机数**，随机流会平移。

### 河流：补上北边界漏掉的那一类断头河

先量再改。新增 [tools/maptest/river.lua](https://github.com/XHH-Coco/Civ6HarmonyInDiversity/blob/c80842e/tools/maptest/river.lua)，直接加载真实的
`RiversLakes.lua`，桩掉十来个引擎接口。

**先说清楚它测的不是任何一张真实地图**：地形是合成的（白噪声 + 做过平滑的连片陆地），
不是 `GeneratePlotTypes` 生成的分形大陆；起河也是直接调 `DoRiver`，没走 `AddRivers`
的选源逻辑。分形生成器和 `GetInlandCorner` 都在引擎里，游戏外复现不了。
所以「每张图会出现几条断头河」离线测不出来，**而且各图一定不一样** ——
断头要求首行/末行是陆地，极地是海还是雪原、河源密不密，每张图差很多。

离线能回答的是另一个更重要的问题：**哪些情况会发生、补丁覆盖了几种**，
这个只取决于 `DoRiver` 的控制流，与地形无关。

随机采样（4 个场景 × 3 种尺寸 × 12 张，起河 89742 次、232634 条河流边）：

```
走到 NO_FLOWDIRECTION（断在陆地上）：80 次
  按位置：北边界 y=H-1  80        ← 内陆 0、南边界 0
  按组合：this=NORTH orig=NORTHEAST 62 / orig=NORTHWEST 16 / orig=NORTH 2
```

`thisFlowDirection` **全部**是 `NORTH`。

但随机采样只能说「实际碰到了哪几种」，回答不了「还有哪几种到得了」。所以另加了一节
**定向穷举**：在全陆地图上用每个格子 × 每一组 `(this, original)` 直接调 `DoRiver`。
结果 **11 种可达、全在北边界**，比只看方向搜索约束算出的 13 种少两种 ——
少的正是南边界那两种：`FLOWDIRECTION_SOUTH` 分支在 `y=0` 要取 SW 邻格，那格不存在，
**会在铺边之前 early return**。所以**南边界结构上就不会产生断头河**，
这比「没有实测样本」强得多。

原版的补丁条件是 `originalFlowDirection == FLOWDIRECTION_NORTHEAST`，
但决定"河现在停在这一格哪个角"的是 **`thisFlowDirection`** —— 补的那两条边只和
"以 NORTH 流向到达"有关，跟这条河最初往哪流没关系。**原版判错了变量**，
只是绝大多数时候两者恰好同时成立。

改成只做加法（保留原条件，另外补按 `thisFlowDirection` 判），
结果随机采样里 **80 次断头全部补上、未补 0 次**。

定向穷举里补丁只命中 11 种里的 8 种，但**剩下 3 种不是漏网，是不需要补**。
判据不需要任何六边形几何：看断头时最后铺下的那条边，外侧有没有格子。

| `thisFlowDirection` | 铺的是 | y=H−1 上外侧 | 含义 |
|---|---|---|---|
| `NORTH` | 某格的 **W 边** | **有格子** | 真断在内陆，需要补 |
| 其余四种 | riverPlot 的 **NW / NE 边** | 没有 | 已经躺在地图边界上 |

实测每种都是 100%。而边界边的**两个端点都在地图边界上**，所以那几种情况河
已经"流出图外"了。原版补丁自己铺的就是一条 NW 边，也印证了这就是 Firaxis 的本意。

于是白名单扔掉，换成一条**完整的不变式**：每一种可达的断头，要么被补上，
要么最后铺下的那条边本来就贴着图外 —— **11 / 11 全部满足**。

顺带发现：保留下来的原版半条件其实**从没做过有用功** ——
它只会额外命中 `this=NORTHWEST, orig=NORTHEAST`，而那种情况本来就贴边，
补上去等于多铺两条边。留着只是为了不平白删掉长期存在的行为。

顺带在断头处加了一句诊断 `print("RIVER DEAD END: ...")`，游戏里也能用，
可以核对实机分布是否和离线一致。

**没做**：「撞上已有河流提前 return」那一类不在边界上，补边界解决不了，
需要单独判断两条河是否真的接上。

想要真实的每图数字只能进游戏：断头处那句 `RIVER DEAD END` 会进 `Logs/Lua.log`，
25 张图各开几局 grep 一下即可。

**测试覆盖到哪**：`river.lua` 不做"河道是否连通到水/边界"的几何校验 ——
那需要一套六边形顶点模型，而 `W/NW/NE-of-river` 标志位和 `DoRiver` 里
"startPlot 的某个角"这个约定的对应关系在游戏外没法验证，与其给个自己都不敢信的
数字不如不给。它另外钉住了补丁的**形状**：每次修复必须恰好铺同一格的 NW + W
两条边（靠铺边事件的先后顺序判断）。四种人为变异被抓到（退回原版条件、NORTH 写成 SOUTH、少铺一条边、NW 写成 NE）。
第五种「只留 this 那半条件」**预期不失败**，因为它是等价实现；
变异测试里显式标了预期，免得下次误以为是漏检。

`drive.py` 现在会依次跑 `run.lua` 和 `river.lua`，各用一个干净的 Lua 状态。

---

## 2026-08-11（三）

### 新增 docs/SukOceans.md

把 Sukritact's Oceans 相关的内容从 `MapGeneration.md` 拆出来单独成文。
内容：7 个 Lua 文件逐个的职责、它们在 HD 主流程里的**位置**、
顺序带来的后果、HD 侧的适配、以及那个崩溃的完整分析与修改方案。

关键结论是**位置**：它是 `AddGameplayScripts`，在 `GenerateMap()` 的 15 步
全部结束之后才跑。由此推出三件事：

- 海藻和海洋资源对 `AssignStartingPlots` 是**隐形的** ——
  开不开海洋模式，同一地图种子的出生点一样；反过来海洋模式的收益也不会被
  均衡逻辑折算进出生点评分
- 海藻先于资源，让路是单向的：海藻让着已有资源，新资源让着海藻
- **改 Suk 的代码不会让老地图种子失效**，只改海洋资源分布

顺带发现的两件事：

- `Suk_OceansMapGen.lua` 会 `include "MapEnums"` 和 `include "MapUtilities"`，
  而 `include` 按文件名解析 —— 拿到的是 **HD 的副本**。也就是说这两个文件会在
  **gameplay 上下文**里被完整执行一遍。给 HD 立了条约束：它们的顶层语句必须在
  "地图已生成完、没有 plotTypes"的环境下也能安全跑完。目前是安全的。
- `Suk_TemperatureLens.lua` / `.xml` 是死代码：modinfo 的 `AddUserInterfaces`
  块一个 `<File>` 都没有，而且海藻生成器里那行
  `ExposedMembers.SukTemperature = tTemperatureMap` 是注释掉的，挂上也会立刻崩。

另外把海藻的机制写清楚了：所谓"高纬度海藻更多"的驱动量**不是纬度，是邻近地形地貌**
打分后高斯模糊三次的结果，而且森林的权重 −450 比苔原的 −100 还负，
**森林海岸才是海藻最密的地方**。以及"只能生成在湖里"靠的是 `TypeTags` 上的
`CLASS_SUK_LAKE_ONLY` 加 Lua 里的 `IsLake()` 判断，**不是 `LakeEligible` 列** ——
`LakeEligible` 只表示"允许进湖"。

### 5.4 河流：穷举确认死胡同只可能在首末行

把 `DoRiver` 方向搜索的三个约束穷举了一遍。六个流向用来打分的相邻格里，
只有指向南北的会拿到 nil（东西向环绕），所以**内陆不可能出现死胡同**。
共 13 种组合，其中 1 种在递归里不可达，**实际可达 12 种：北边界 10、南边界 2**，
而原版的 `NORTH EDGE OF MAP RIVER REPAIR` 只覆盖了 2 种。

按 leader 的方向（不回滚、补边界）写了三步落地方案：先加诊断输出量出
12 种组合里实际发生哪几种、每图几条；再按"格子只拥有 W/NW/NE 三条边"推每种的出口
（南边界只有一种补法，因为 SW/SE 边属于图外邻格根本设不了）；
最后在 `tools/maptest` 里断言一条不用看图的性质 ——
每条河的边集合连通、终点顶点落在水域格或地图上下边界上。

### 5.3 世界纪元：给出可落地的"步长"方案

先更正一处方向错误：`mountainRatio` 是**除数**（每几格陆地一座山），
越大山越少。之前写"放开等于统一加 1.5～2.4 倍山脉"是反的 ——
放开之后孤峰**变少**、造山带**变多**，是一次再分配。
日志能对上：Great Steppe `mountainRatio = 22`、`New Mountains 50`、陆地约 1100 格。

还厘清了一件事：世界纪元**没有完全失效**。三个下游消费者里，
`AddTerrainFromContinents`（火山数量）拿的是**外层活的** world_age，一直在生效；
失效的只有 `ApplyTectonics` 和 `mountainRatio`。

方案要点是**两个消费者用不同的作用方式，因为量纲不同**：

- `ApplyTectonics` 里 `world_age` 的每一处都是加减（`28±age`、`97-age`、
  `91-2*age`…），单位是分形百分位点，关心绝对差 → **用加法**。
  用乘法会让同一个设置在 C=1 和 C=2 的图上含义不同。
- `mountainRatio = A + C*B` 里 `B` 在 10 张图上从 4 变到 12，
  加法步长在各图上会产生 +18%~+55% 不等的变化 → **用乘法**乘在最终值上。
- 步长取 **0.5 而不是 1**，为了躲开两个点：`adj == 0` 会让丘陵带宽度归零
  （9 张图的 C 是 1，减 1 就踩上），`adj == 3` 是 `adjust_plates` 的阶跃点
  （Highlands_XP2 的 C 是 2，加 1 就踩上，板块数突跳 33%）。

最重要的性质：**"标准"档与今天逐位一致**（步长 0 时两处都退化成原值）。
顺带修掉随机档的量纲不一致（现在是 `1 + rand(3)` 取 1..3，
而映射常量可能是 3/5/7）。

---

## 2026-08-11（二）

### 火山土不再覆盖三种泛滥平原

`Utility/MapUtilities.lua` 的 `CanTakeVolcanicSoil` 多排除
`FEATURE_FLOODPLAINS` / `_GRASSLAND` / `_PLAINS`。

理由：洪水判定看的是河流而不是地貌，把泛滥平原盖成火山土之后那一格照样发洪水，
只是不再有泛滥平原了。这种"会发洪水但没有泛滥平原"的地块是给下游逻辑埋雷。
代价是火山紧邻泛滥时一环会少铺几格，刻意接受。其它普通地貌照旧可以被覆盖。

**这会改地图，也会让老种子失效**：二环的随机抽取写在 `CanTakeVolcanicSoil` 内部，
多排除一类地貌就少抽几次，整条随机流随之平移。

**回归覆盖**：差分测试加了 `v4` 一节，46 个用例（新增"火山旁的泛滥平原"专项用例，
并让 40 张随机图有 6% 概率生成泛滥平原）。
`place` 模式下断言 v3→v4 的差异**恰好**是"v3 铺成火山土、v4 保留原地貌"的泛滥格，
其它一格没动，共保住 357 格、涉及 41/46 个用例；`stream` 模式下断言不变式
"跑完之后没有任何泛滥格是火山土"。五种人为变异（删守卫、只排一种、写反、
去掉 `eFeature == -1` 提前返回、顺手删掉奇观守卫）全部被抓到。

### 排查：三个未修的地图缺陷已记录

来自群里反馈的 5 条，详见 [MapGeneration.md 第 5 节](../docs/MapGeneration.md)：

- **5.3 世界纪元被屏蔽**：10 张图在 `GeneratePlotTypes` 开头用
  `local world_age = 1;` 遮住了入参。`Archipelago_XP2` 那份原版就有，其余 9 张是 HD 侧引入的。
  **没有直接删**：硬编码值是长期调出来的，直接放开连"正常"档都会大幅偏离今天的观感
  （Forest_Highlands 的 mountainRatio 从 21 变 41，孤峰直接减半）。属于配平而非修 bug。
- **5.4 河流没有入海口**：`DoRiver` 有两条通往内陆断头的路，原版只给北边界
  `FLOWDIRECTION_NORTHEAST` 一种情况打了补丁。给出了两条修法（回滚整条 / 推广边界补丁）
  及各自代价。顺带确认 `GetRiverValueAtPlot` 里那段 cliff/自然奇观 `return -1`
  在标准流程里是死代码（`AddRivers` 排在 `AddCliffs` 和自然奇观之前）。
- **5.5 Suk's Oceans 崩溃**：`Suk_ResourceGenerator.lua:354`。报错一路抛到
  `Suk_OceansMapGen.lua:14` 的 include，把整个脚本打断；日志那局崩在第一条资源上，
  所以那张图**一个海洋奢侈品都没有**。
  已证实 `Suk_MapConvolution.DoNormalise` 在热力图全零时除零，把 1144/1144 格权重
  变成 NaN，加权放置段因此完全失效 —— 这是个不崩也在生效的独立缺陷。
  但**照抄 Lua 5.1 的 auxsort 插桩测过，恒假的比较函数在长度 1..259 上零次越界读**，
  所以 NaN 不是崩因：`LuxuryWeight` 里必须有真 nil，且 `number < nil` 的形态说明
  那张表是**部分填充**。嫌疑落在 `Suk_MapConvolution` 的类级
  `m_MapWidth` / `m_MapHeight` 上——`DoConvolution` 拿它们当上界重建网格，
  而 `DoNormalise` 用 pairs 遍历，填不了洞。用真实源码搭桩仍未复现，触发条件未定。
  一个好消息：该脚本是 AddGameplayScripts，在 `GenerateMap()` **之后**才跑，
  改它不影响 HD 的地形/河流/出生点，也不会让老地图种子失效。

---

## 2026-08-11

### 去重：三个函数的 58 份副本合并成 3 份

净减约 2500 行。

| 函数 | 原副本数 | 情况 |
|---|---|---|
| `AddVolcanicSoil` | 25 | 24 份逐字相同，Primordial 只差二环概率，提成入参 |
| `Adjacent` | 22 | 全部逐字相同（只差制表符/空格缩进） |
| `AdjacentCount` | 11 | 同上 |

都放进 `Utility/MapUtilities.lua` 而不是新建文件：25 个脚本已经全部 include 了它，
不用动 modinfo，也就没有 VFS 解析失败的风险——那是唯一一个在游戏外验证不了、
而且一旦出错会直接让地图生成崩掉的失败模式。代价是 MapUtilities 变长，
将来按主题拆分是另一件安全的事。

`Adjacent` / `AdjacentCount` 原本读地图脚本的文件级 `local islands`，跨文件后拿不到
那个 upvalue，所以状态一起搬进 MapUtilities，地图脚本改用 `SetIslandLayer()` 写入
（87 处）。初值用空表而不是 nil，与原来的 `local islands = {}` 行为一致。

**回归覆盖**：差分测试加了两节。`v2 ≡ v3` 覆盖 AddVolcanicSoil 的两条入参路径
（默认值对应 24 张图，传 2 对应 Primordial，各与合并前的对应版本逐格比对）；
新增一节对 18646 个格子逐个比对 `Adjacent` / `AdjacentCount` 搬迁前后的返回值。
两节各做了四种人为变异，全部能被抓到。

**没有合并 `GenerateFractalLayerWithoutHills` 的 22 份**：它们是 18 个真实变体
（Lakes 与 Tiny_Islands 差 59 行 / 共 117 行，后者只有 80 行），不是复制粘贴。
合并等于拿 22 个简单函数换一个参数汤。

### 删掉十张图里不可达的填海分支

`AdjacentCount` 的值域是 0..6（相邻陆地数）加哨兵 7（自己已是陆地，被上一分支拦截）。
11 张用它的图里只有 Lakes 的阈值 `> 1` 可达，其余 10 张写的是 `> 8`、`> 9`、`> 12`、
`> 13`、`> 16`，**从来没执行过**。数值形态像是作者想让填海更保守、一路往上调，
超过 7 之后分支静默失效而不自知——而分支上方的注释描述的恰恰是"把周围陆地多的
海格变成陆地"。

删除不改变任何运行时行为（它本来就不执行，也从不抽随机数），只是让代码诚实。
留了注释记录值域，免得下次又写出越界阈值。

**两处对之前说法的更正**：

- 那 11 处 `math.random` 有 10 处在死代码里。海陆轮廓受种子失效影响的只有 Lakes
  一张图，不是当时提交信息里写的 11 张。
- 这 10 张图**该不该填海**是手感问题，留给 xhh 定，没有顺手重新标定阈值。

## 2026-08-10

### 清掉剩下四个地图缺陷（5.2–5.5）

趁人工测试还没铺开，把文档里列的四个小缺陷一次做完——每个都会让种子位移，
分四次提交就是让群里的人四次作废种子。合进 xhh_reborn 的三个提交之后一起发布。

**① `AddGoodies` 多放一个村庄**（[MapUtilities.lua:833](../Maps/Utility/MapUtilities.lua)）

```lua
-if (iNeedtoPlace >= 0) then      ...      if (iNeedtoPlace < 0) then break; end
+if (iNeedtoPlace > 0) then       ...      if (iNeedtoPlace <= 0) then break; end
```

计数从 N 递减到 0 都会放置，实际放了 N+1 个。**不消耗随机数**——洗牌在循环之前，
循环本身不抽——所以这一处不影响种子，只是村庄少一个。

**② 随机海平面取不到最低档**（15 个地图脚本）

```lua
-GetRandomNumber(sea_level_high - sea_level_low, "...") + sea_level_low + 1;   -- 41..50
+GetRandomNumber(sea_level_high - sea_level_low + 1, "...") + sea_level_low;   -- 40..50
```

固定档位是 40 / 45 / 50，随机档却取不到 40。只在海平面设为「随机」时生效；
抽取次数不变，但取值分布变了。

**③ 出生点肥沃度的浮点求和顺序**（[AssignStartingPlots.lua:490](../Maps/Utility/AssignStartingPlots.lua)）

原来用 `pairs(RingOnePlotYields)` 累加，而这个表是**字符串键**——是地图生成里唯一一处。
浮点加法不满足结合律，权重里又有 `1/3`、`2/3` 这类无限二进制小数，所以遍历顺序会影响末位。
Lua 5.1 的字符串哈希不随机化、顺序固定；5.2+ 才逐进程随机，而现有证据只能把 Civ6 缩到 ≤5.2。

改成按 `GameInfo.Yields()` 的行序累加。至此**地图生成的随机性完全收敛到地图种子**。

**④ 浮点 RNG 上界**（8 个脚本 × 3 处 = 24 处）

```lua
-GetRandomNumber(iBoundaryPlotsPerVolcano * 1.5, "Volcano 2 from boundary")
+GetRandomNumber(math.max(1, math.floor(iBoundaryPlotsPerVolcano * 1.5)), "Volcano 2 from boundary")
```

`iBoundaryPlotsPerVolcano` 来自除法，恒为浮点；不带乘数的那 8 处同样是浮点，
之前漏数了。除了依赖未声明的截断行为，更实际的问题是**值小于 1 时上界变 0，
`== 0` 恒真会让板块边界火山连片**。取整并夹到至少 1，保留「想要的火山数超过可用地块时
就铺满」这个意图。

差分测试仍然全绿（这四处都不在 `AddVolcanicSoil` 里）。

### 合入 xhh_reborn

`77ea7af 德国重做`、`feee1b1 宗教社区修改`、`840f58c 海外投资人修改`。
未触及 `Maps/`，无冲突。

### 差分测试：证明上面那批改动没有夹带私货

新增 [tools/maptest](https://github.com/XHH-Coco/Civ6HarmonyInDiversity/tree/c80842e/tools/maptest)。起因是 leader 要求验证重写和原写法等价，
而"让资深玩家开很多档凭经验判断"成本太高。

**实机对比其实回答不了这个问题**：①②都减少了随机抽取次数，而地图随机流是共享有序的，
少抽一次之后所有随机结果整体位移。所以同一个种子在改动前后**必然**开出不同的图，
人眼看到的差异绝大部分来自流位移，和被改的逻辑无关。

桩掉 `AddVolcanicSoil` 实际用到的那 11 个引擎接口（六边形网格 + 东西环绕 + 可插拔
随机源），脱离游戏跑。

第一版设计是逐格解释 v1 与 v2 的差异，结果 47 个用例失败。差异是真的但无害——
自然奇观不再被铺掉之后，它自己会继续向外辐射火山土，所以重写版在某些格子上**多**铺了。
逐格解释要求预先想到所有间接后果，而这恰恰是想不全的。

改成把整批改动拆成一条链，每级只做一件事，然后断言两端精确相等：

```
v0   最初实现（math.random、硬编码 35）
v1   接入种子 + feature 枚举              断言 ≡ v0
v1a  只修 X 循环越界（缺陷 ①）
v1b  只换自然奇观守卫（缺陷 ②）
v2   实际发布的重写版                     断言 ≡ v1b
```

两条等式在 45 个用例 × 3 种随机模式下同时成立，且比对的是网格状态、
`SetFeatureType` 调用序列、抽取次数三项。级联效应同时出现在 v1b 和 v2 里，
于是不再需要解释。

结论：**v2 恰好等于 v1 + 缺陷① + 缺陷②，无第三种行为变化**；
而 `math.random → GetRandomNumber` 和 feature id → 枚举那两步是纯重构。

顺带确定了一件之前存疑的事：把 `Map.GetPlot` 越界改成返回 `nil` 之后 v1 会报错、
v2 不会——说明旧代码确实访问了 `x == mWidth`，而它在游戏里从没崩过，
所以 Civ6 的 `Map.GetPlot` 必然是东西环绕的。

四种人为破坏（改概率、去掉奇观守卫、改回越界上界、去掉山地守卫）都能被抓到，
测试不是空转。

### 清理死声明与一个 GBK 字节

都不影响地图输出：改的全是从未被读取的声明，或者注释。

- 23 个脚本的 `local featureGen = nil` 把名字写成大写 G，而赋值和读取用的是小写
  `featuregen`——于是声明是死变量、实际用的是全局。改成小写让两者绑定。
  Wetlands_XP2 压根没有声明（并且重复声明了两个 river 表），补上并去重。
  Terra 本来就是对的（函数内局部变量），不动。
- Continents / Frozen_Continents / Small_Continents 的 `local adjustment = world_age` 从未被读取。
- `MapUtilities.lua` 的 Fisher–Yates 注释里混了个 GBK 编码的破折号，使它成为
  `Maps/` 下唯一不合法 UTF-8 的文件；另有旧实现残留的 `local left_to_do`；
  以及 `TestMembership` 的参数名 `table` 遮蔽标准库，改为 `incoming_table`。

### `AddVolcanicSoil` 重写：修两个复制了 25 份的缺陷

审计地图代码时发现的，两个都在同一个函数里，于是一起重写。25 个地图脚本的这个函数
此前逐字相同，现在仍然逐字相同（只有 Primordial 的概率参数是 1/2，其余是 1/3）。

**① X 循环越界一格。**

```lua
for CoordinateX = 0, mWidth, 1 do        -- 改为 mWidth - 1
    for CoordinateY = 0, mHeight-1, 1 do -- Y 本来就是对的
```

同一个函数里 X 和 Y 写法不一致，是笔误。地图东西向环绕，`Map.GetPlot(mWidth, y)` 绕回
第 0 列，于是第 0 列被处理两次：该列火山的二环随机多摇一轮，覆盖率从 33%/56% 升到
约 55%/80%，还白耗一批随机数。只影响接缝那一列，但确实不对称。

**② 三处奇观排除名单互不一致。**

一环排除 2 个奇观特征，二环排除 5 个，而普通火山那一支一个都不排除。三处合并为一个
局部函数：

```lua
local function CanTakeVolcanicSoil(pPlot)
    if (pPlot:IsWater() or pPlot:IsMountain()) then return false; end
    local eFeature = pPlot:GetFeatureType();
    if (eFeature ~= -1 and GameInfo.Features[eFeature].NaturalWonder) then return false; end
    return true;
end
```

改用 `Features.NaturalWonder` 标志位，不再维护硬编码名单——和上面去掉 feature id 硬编码
是同一个思路。这比原来的名单**保护范围更大**：原先只有名单里那 5 个奇观受保护，
`IsMountain()` 又挡掉了其中 4 个（它们都在山地上），实际上只有恩戈罗恩戈罗火山口
（HD 把它设为 `Impassable = 1`，但不是山地）以及基础游戏里其它平地奇观
（撒哈拉之眼、伊克-基尔天然井等）会被火山土覆盖掉。现在一律不覆盖。

二环那个"每个一环邻格都向外摇一圈、所以角格 33%、边格 55.6%"的行为**刻意保留**——
改掉会显著改变火山土观感。代码里补了注释说明，免得下次被当成 bug 修掉。

顺带把 6 次重复的 `GameInfo.Features[...]` 查询提成一个局部变量 `sFeatureType`，无行为变化。

种子影响：两处改动都减少了随机抽取次数，所以老种子再次失效。

### 地图生成流程文档

新增 [docs/MapGeneration.md](../docs/MapGeneration.md)，讲清 `GenerateMap()` 的 15 个步骤、
随机数模型、以及 HD 相对原版改了什么。

文档放在新建的 `docs/` 下，专门存放说明文档；`tools/maptest/README.md` 留在工具目录里
不动，它是那个工具的使用说明。

末尾列出审计中发现但**仍未修**的问题：25 份复制粘贴、`AddGoodies` 多放一个村庄、
随机海平面取不到最低档、出生点肥沃度里字符串键表的浮点求和顺序，以及浮点 RNG 上界。
（原先列的 `local featureGen` 死变量和 GBK 字节已在本次一并修掉，不再列出。）

### 地图种子失效修复

`Maps/` 下 25 个地图脚本共 61 处用了标准 Lua 的 `math.random`，全部改为
`TerrainBuilder.GetRandomNumber`。

Civ6 只有 `TerrainBuilder.GetRandomNumber` 走地图 RNG，由 `MapConfiguration RANDOM_SEED`
（暂停菜单显示的地图种子）播种；`math.random` 是另一条独立的流，不接种子，也从未调用过
`math.randomseed`。因为 mod 覆盖了全部原版地图脚本，所有图都受影响：

- **`AddVolcanicSoil()`（25 张图，50 处）**：以 1/3（Primordial 为 1/2）概率给火山二环铺
  火山土。它跑在 `ResourceGenerator` 和 `AssignStartingPlots` 之前，改动的地块产出会连锁
  改掉资源评分和出生点 fertility，所以海陆轮廓相同时资源和出生点仍然全变。
- **`GenerateFractalLayerWithoutHills()`（11 张图，11 处）**：`math.random(a,b) <= adjCount`
  决定海洋格是否变陆地，直接改海陆轮廓。涉及 Lakes、Rivers、Rivers_And_Lakes、Wet_Lakes、
  Wet_Lakes2、Forest_Highlands、New_Highlands、Highlands_XP2、Northern_Mountains、
  Great_Sand_Sea、Great_Steppe。

概率按 `GetRandomNumber(n)` 返回 `0..n-1` 对齐：`math.random(n) == 1` → `GetRandomNumber(n) == 0`，
`math.random(a, b)` → `a + GetRandomNumber(b - a + 1)`。分布不变。

顺带修掉了多人游戏 desync 隐患——`math.random` 在各客户端的 Lua 状态不同步。

注意：新增的 `GetRandomNumber` 调用会消耗地图 RNG 流，因此**同一种子在本次修改前后生成的
地图不同**。这是一次性的，此后同种子可复现。

### 游戏侧 `math.random` 一并修掉

`Gameplay/Misc.lua:145` 城邦弓箭手回合数原用 `math.random(min, max)`，改为
`min + TerrainBuilder.GetRandomNumber(max - min + 1, "City State Archer Turn")`。
它在游戏侧不在地图侧，不影响地图种子，但同样有多人游戏 desync 风险；同文件 217 行的保底
战略资源本来就用的 `GetRandomNumber`，现在两处一致了。

至此除 `Gameplay/Religions.lua:23` 一行已注释的死代码外，仓库内无 `math.random`。

### 火山土 feature id 去硬编码

`AddVolcanicSoil()` 里 `SetFeatureType(plot, 35)` 共 125 处（每图 5 处，其中 2 处走随机、
3 处无条件），全部改为 `g_FEATURE_VOLCANIC_SOIL`（[MapEnums.lua:67](../Maps/Utility/MapEnums.lua) 已定义）。

原来同一个函数**读**特征用名字（`FeatureType ~= "FEATURE_SUK_FUJI"`）、**写**用数字，不一致；
周围代码本来也都在用 `g_FEATURE_VOLCANO` / `g_FEATURE_ICE`，现在统一了。行为等价——mod 自身
不往 `Features` 表插行，35 是基础游戏索引；此改动防的是第三方 mod 插行导致索引漂移。

## 2026-08-08

### 英文本地化补全（已由 xhh 合入 xhh_reborn）

补全 HD 自有内容缺失的英文文本共 160 条。这些条目此前只有中文，英文环境下游戏与百科
会直接显示 `LOC_` 原始标签。涉及 10 个文本文件。

- **总督**：平伽拉、维克多、梁、马格努斯、瑞娜、莫克夏、阿玛妮七位，全部晋升的英文名称与描述（100 条）
- **社区奇观**：但丁·阿利吉耶里、约翰·邓恩、莫里哀三位伟人的英文简介，及其六件巨作的名称与引言；
  环球剧院、哈利法塔的引言与百科历史
- **军备补全模式**：新增单位的英文描述，以及卧虎藏龙等三条单位能力描述
- **文化传播单位**：晋升描述、能力描述，以及杰利的名称与描述
- **其它**：纪念碑谷；化妆品、香水、牛仔裤、玩具四类资源分类；数条相邻加成提示

用词沿用仓库中已有的英文译法（辐射产出 regional yield、本体产出 base yield、
辐射范围 regional range tile、文化传播单位 Cultural Communicator，改良分类名取自
`HD_Text_Classifications.sql`）。巨作引言采用公共版权领域的英文原文，未从中文回译。

两点事后说明：

- **纪念碑谷**那几条是给已移除 mod 的遗留适配代码补的，标签实际无人引用，留着不生效。
  经 xhh 判断不必删除。
- **`ModSupport/Wonders/HD_Wonders_Community_text.sql` 那批是重复劳动**——工坊订阅的原 mod
  自带英文。当时的检查方法是「在 HD 仓库里找有中文没英文的标签」，但 `ModSupport/` 是给别人
  mod 做适配的，那些 mod 自带英文，所以「HD 仓库里缺」≠「游戏里缺」。正确的检查范围应包含
  `steamapps/workshop/content/289070`。重复只是噪音（`insert or replace` 后加载覆盖），
  不造成冲突，但可以清理。

### Borobudur 缺失时的报错处理（已由 xhh 合入）

Sukritact 的 Borobudur 源 mod 缺失时给出明确诊断，而不是静默失败。

---

## 待反馈给 xhh 的问题（本分支未改动，仅记录）

这三处都是从百科生成侧发现的，属于 mod 数据问题：

1. **`ModSupport/ModularAdjacencyBonus/Text.sql`**：英文那行标签写成
   `LOC_TRAIT_LEADER_HOLY_ROMAN_EMPEROR_DESCRIPTION`，中文那行是 `..._MAB`，看着是笔误——
   现在它会覆盖基础游戏巴巴罗萨的英文描述。已补 `_MAB` 那行，原行保留未删。
2. **`Texts/HD_Text_Governors.sql`**：末尾旅游总督 / 易卜拉欣 / 丹隆三位的模板行标签都是
   `LOC_GOVERNOR_PROMOTION_HD__*`（双下划线、三处重复），会互相覆盖，中文本身也还是空的，
   所以这三位没有补英文。
3. **`ICON_BUILDING_CANAL`** 被声明为 `ICON_ATLAS_EXHIBITION` 索引 0，和
   `ICON_BUILDING_EXHIBITION` 同一个槽位（该 atlas 是 1×1，只有一张图），
   所以百科里运河显示成会展中心。
