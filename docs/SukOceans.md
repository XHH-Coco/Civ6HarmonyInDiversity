# Sukritact's Oceans 与 HD 地图流程的关系

创意工坊 ID `2542898147`，游戏模式开关 `GAMEMODE_SUK_OCEANS`。
本文只讲它的 Lua 部分（数据表改动见它自己的 `Core/*.sql`）。

配套阅读：[MapGeneration.md](MapGeneration.md) —— HD 自己的地图生成流程。

---

## 0. 一句话总览

**HD 不再使用 Suk 的地图脚本。** 开海洋模式时，海藻森林和海洋奢侈都由 HD 的地图生成来放：

- 海藻森林：规则照搬 Suk（高纬度更多），只是提前到资源生成之前放。见第 5 节。
- 海洋奢侈：改成按海域分布，一片有名字的海有自己的几种奢侈。见第 6 节。
- Suk 的 `Suk_OceansMapGen.lua` 由 `ModSupport/SukOceans/HD_SkipSukMapGen.lua` 停用。见第 7 节。

Suk 的数据表（资源、地貌、渔场等）照常使用。第 1～4 节讲的是 Suk 原版脚本，留作参考。

---

## 1. 什么时候跑

modinfo 里只有一个入口：

```xml
<AddGameplayScripts id="AddGameplayScripts">
  <Criteria>Suk_Oceans_Rework</Criteria>     <!-- GAMEMODE_SUK_OCEANS = 1 -->
  <File>Lua/Suk_OceansMapGen.lua</File>
</AddGameplayScripts>
```

其余 5 个 Lua 是 `ImportFiles`，只是放进 VFS 供 `include` 取用，自己不会执行。

`AddGameplayScripts` 在 gameplay 状态初始化时执行 —— 那时 `GenerateMap()` 早已返回。
日志可以逐行对上：

```
Map Script: Map Generation - Adding Goodies          ← HD 主流程第 15 步
Map Script: Map Generation Fixing -- DeepLogic version ← HD 的收尾
Map Script: -------------------------------
YellowCraneGreatPeople: Load YellowCrane Lua Override  ← 开始加载 gameplay 脚本
WorldCongress: Initializing World Congress Lua
Suk_OceansMapGen: Number of Kelp Forests:     0          ← Suk 在这里才开始
```

接到 [MapGeneration.md 第 2 节](MapGeneration.md#2-主流程)那张流程图后面：

```
GenerateMap()
  1  GeneratePlotTypes            陆海轮廓
  2  GenerateTerrainTypes         地形带
  3  ApplyBaseTerrain
  4  AddTerrainFromContinents     火山与孤峰
  5  AddRivers
  6  AddLakes
  7  AddFeatures                  植被
  8  AddCliffs
  9  NaturalWonderGenerator
 10  AddFeaturesFromContinents
 11  MarkCoastalLowlands
 12  AddVolcanicSoil          ★HD
 13  ResourceGenerator            资源（含原版的水域奢侈品）
 14  AssignStartingPlots          出生点
 15  AddGoodies                   部落村庄
        │
        └──────► 地图定稿，GenerateMap() 返回
                     │
                     ▼
          ┌──────────────────────────────────────────┐
          │ Suk_OceansMapGen.lua（gameplay 脚本）     │
          │                                          │
          │  S1  Suk_KelpGenerator                   │
          │        建"温度场" → 铺 FEATURE_SUK_KELP  │
          │                                          │
          │  S2  Suk_ResourceGenerator               │
          │        Jump Flood 给每格判大洲           │
          │        删掉所有已有水域奢侈品            │
          │        每个大洲抽 2 种重新投放           │
          └──────────────────────────────────────────┘
```

---

## 2. 文件职责一览

| 文件                                 | 行数  | 角色                      | 加载                           |
| ---------------------------------- | --- | ----------------------- | ---------------------------- |
| `Suk_OceansMapGen.lua`             | 15  | 编排：按固定顺序 include 其余文件   | AddGameplayScripts           |
| `Suk_MapConvolution.lua`           | 169 | 通用二维网格类：高斯模糊 + 归一化      | include（第 1 个）               |
| `Suk_ContinentJumpFlood.lua`       | 190 | 把**每一格**（含水域）判给最近的大洲    | include（第 2 个）               |
| `PlotIterators.lua`                | 209 | 六边形环形/面状迭代器（协程实现）       | include（ResourceGenerator 内） |
| `Suk_KelpGenerator.lua`            | 175 | 铺海藻森林                   | include（第 5 个）               |
| `Suk_ResourceGenerator.lua`        | 418 | 按大洲重新投放海洋奢侈品            | include（第 6 个）               |
| `Suk_TemperatureLens.lua` + `.xml` | 107 | 温度透镜 UI —— **死代码，从未加载** | 无                            |

`Suk_OceansMapGen.lua` 的 include 列表还有两个不属于 Suk 的：

```lua
include "Suk_MapConvolution"
include "Suk_ContinentJumpFlood"
include "MapEnums"          -- ← 解析到 HD 的副本
include "MapUtilities"      -- ← 解析到 HD 的副本
include "Suk_KelpGenerator"
include "Suk_ResourceGenerator"
```

`include` 按**文件名**在 VFS 里查，HD 用 `ImportFiles` 覆盖了 `MapEnums.lua` 和
`MapUtilities.lua`，所以这里加载的是 HD 的版本。

> **这给 HD 立了一条约束**：`Maps/Utility/MapEnums.lua` 和 `Maps/Utility/MapUtilities.lua`
> 会在 **gameplay 上下文**里被完整执行一遍，不只是在地图生成时。改这两个文件时，
> 顶层语句必须在"地图已经生成完、没有 `plotTypes` 表"的环境下也能安全跑完。
> 目前它们的顶层只有 `include`、`GetGameInfoIndex()` 读表、和一个 `local g_IslandLayer = {}`，
> 都是安全的。将来往里加顶层可执行代码要记得这一点。

---

## 3. 逐个文件

### 3.1 `Suk_OceansMapGen.lua` —— 编排

只有 include，没有别的。文件头的注释说明了它存在的理由：
"This file will help us control the order of operations between the two Lua scripts"。

顺序是有意义的：**海藻先铺，海洋资源后放**。见第 4 节。

### 3.2 `Suk_MapConvolution.lua` —— 通用网格与高斯模糊

一个手写的"类"（`setmetatable` + `__index`），负责把一张按格子编号的数值表做
高斯模糊再归一化到 `[0,1]`。海藻和资源都拿它来把"点状信号"抹成"场"。

提供的东西：

- `g_Suk_GaussianKernel_3x3 / 5x5 / 7x7` —— 三个预算好的高斯核
- `Suk_iter2D(x1,y1,x2,y2)` —— 二维遍历迭代器，返回 `x, y, 线性下标`
- `Select(n, ...)` —— 取第 n 个返回值，实现依赖 Lua 5.0 时代的 `arg` 表
- `Suk_MapConvolution:new(padding, limiter)` —— 建实例
- `:Get(x,y)` / `:Set(x,y,v)` —— 越界时按 `m_WrapX/m_WrapY` 环绕，否则用 `padding` 补
- `:DoConvolution(kernel)` —— 返回**新对象**，逐格做卷积
- `:DoNormalise()` —— 原地 min-max 归一化

两个需要留意的实现细节：

```lua
Suk_MapConvolution = {
    m_MapWidth  = Map.GetGridSize();              -- 类级字段，首次加载时抓一次
    m_MapHeight = Select(2, Map.GetGridSize());   -- 全文件唯一一处绕 arg 表
    m_WrapX     = Map:IsWrapX();
    m_WrapY     = Map:IsWrapY();
```

尺寸是**类级常量**，不是每个实例现取的。`DoConvolution` 拿它们当循环上界重建网格，
所以它们一旦和真实地图尺寸不符，网格尾部就会没人写。

```lua
DoNormalise = function(self)
    local iMin, iMax = 0, 0                     -- 初值是 0，不是首个元素
    ...
    local iRange = iMax - iMin
    for i,v in pairs(self.m_MapGrid) do
        self.m_MapGrid[i] = (v - iMin)/iRange    -- iRange 为 0 时 → 0/0 = NaN
    end
end
```

因为 `iMin`/`iMax` 从 0 起算而不是从首个元素起算，**全零的图会得到 `iRange == 0`**，
于是每一格都变成 NaN。

### 3.3 `Suk_ContinentJumpFlood.lua` —— 把海也分给大洲

Suk Oceans 的核心卖点是"每个大洲的海岸出产不同的奢侈品"。可原版的
`plot:GetContinentType()` 对**水域返回 -1** —— 海不属于任何大洲。所以要先给每个
水格找一个"最近的大洲"。

用的是 **Jump Flooding Algorithm**（跳跃泛洪，GPU 上算 Voronoi 图的经典手法）：

1. `PackMap()` —— 每个 `GetContinentType() > -1` 的格子把自己登记成种子 `{x, y, 大洲}`；
   其余格子是 `{-1, -1, -1}`
2. `JumpFloodingStep(step)` —— 步长从 `2^ceil(log2(max(W,H)))` 起逐次减半到 1。
   每一轮，每个格子看自己和 8 个"步长距离"的邻居，谁的种子更近就抄谁的
3. 跑 `ceil(log2(max(W,H)))` 轮（44×26 的图是 6 轮）
4. `UnpackMap()` —— 输出 `{Continents = {[大洲id] = {格子...}}, Plots = {[格子] = 大洲id}}`

距离用像素坐标近似六边形距离：`px = sqrt(3) * (x + 奇数行偏移 0.5)`、`py = 1.5 * y`，
比较平方距离（不开根号）。东西/南北是否环绕按 `Map.IsWrapX/IsWrapY`。

**输出一定覆盖全图**：`UnpackMap` 对每个 `(x, y)` 都会 `table.insert`，
一格不落。完全没有大洲的图（理论上）会得到 `Continents[-1] = 全部格子`。

小瑕疵：`UnpackMap` 里 `tContinentPlots = {...}` 漏了 `local`，是个全局。不影响功能。

### 3.4 `PlotIterators.lua` —— 六边形迭代器

Civ6 modding 圈流传的通用片段（不是 Suk 原创，注释里带原始出处）。把地图的
`(x, y)` 偏移坐标转成六边形立方坐标，再用协程沿着六条边走一圈。

- `PlotRingIterator(pPlot, r, sector, anticlock)` —— 半径 r 的**环**
- `PlotAreaSpiralIterator(...)` —— 半径 r 以内的**面**，一圈一圈
- `PlotAreaSweepIterator(...)` —— 同样是面，按射线扫

Suk 只用到 `PlotRingIterator(pPlot, 1..3)`，用来给刚放下的奢侈品在周围三环
打上"附近已有奢侈品"的惩罚分。

### 3.5 `Suk_KelpGenerator.lua` —— 海藻森林

开头有幂等锁，靠 `Game:GetProperty("Suk_Kelp_Spawned")` 保证一局只跑一次（读档不重跑）。

**第一步：建"温度场"。** 名字叫温度，实际是拿地形和地貌打分再抹开：

| 来源              | 权重       |
| --------------- | -------- |
| 丛林              | **+375** |
| 沙漠 / 沙漠丘陵 / 沙漠山 | +150     |
| 苔原 / 苔原丘陵 / 苔原山 | −100     |
| 雪地 / 雪地丘陵 / 雪地山 | −50      |
| 冰               | −50      |
| 森林              | **−450** |
| 其它              | 0        |

地貌优先于地形（先查 `tFeatureMap` 再查 `tTerrainMap`）。然后**模糊三次**
（5×5、5×5、7×7）再归一化到 `[0,1]`。

> 所以"高纬度海藻更多"这个观感是对的，但驱动量**不是纬度，是邻近的地形地貌**。
> 而且森林的 −450 比苔原的 −100 还负，**森林海岸才是海藻最密的地方**，
> 比雪原海岸还密。这多半不是有意为之。

**第二步：挑候选格。** 水域 + 没有地貌 + `CanHaveFeature(KELP)` + 不邻接礁石 +
格子上的资源在 `Resource_ValidFeatures` 里和海藻兼容（`tValidResources`）。

**第三步：洗牌后逐格判定。**

```lua
iScore = 200
相邻已有海藻 0 个 → +0 ；1 个 → +175 ；2 个 → +100 ；3 个 → +0 ；4 个 → −100 ；5+ → −150
iMod = 1 - 温度场[本格]          -- 冷 → iMod 接近 1，热 → 接近 0
放置条件：GetRandomNumber(300) <= iScore * iMod
```

聚集加成让海藻成片而不是撒胡椒面；4 个以上开始扣分避免连成一大坨。

**目标覆盖率**：

```lua
local iKelpPercent = 25 + (MapConfiguration.GetValue("rainfall") or 0)
```

`rainfall` 是枚举（1=干旱 / 2=正常 / 3=湿润 / 4=随机），不是百分比。
所以实际目标是 26%~29%，"降雨量"这个设置对海藻的影响只有 ±3 个百分点，
基本等于没有。多半是想写 `+ 某个映射` 而不是直接加枚举值。

**两个健壮性问题**：

- `print("Percent Kelp Forests: ", (100 * iKelpCount) / iKelpablePlots)` ——
  没有可铺海藻的格子时是 `0/0`，日志里那句 `-nan(ind)` 就是它
- `local iMod = (1-tTemperatureMap.m_MapGrid[iPlot])` —— **没有 nil 守卫**。
  温度场缺格时会直接崩 `attempt to perform arithmetic on a nil value`

第二条是个有用的探针：如果 `Suk_MapConvolution` 的尺寸常量出问题，
**海藻会先崩，而且崩得比资源那边响得多**。

### 3.6 `Suk_ResourceGenerator.lua` —— 按大洲重投海洋奢侈品

同样有幂等锁 `Suk_Oceans_Resources_Spawned`。流程：

**① 取资源清单**

```sql
SELECT *, (ResourceType IN (SELECT DISTINCT Type FROM TypeTags WHERE Tag = 'CLASS_SUK_LAKE_ONLY'))
AS LakeOnly FROM Resources WHERE SeaFrequency > 0
```

按 `ResourceClassType` 分成 `tLuxuries` / `tBonuses`，另外记一张 `tLakeOnly`。

> **关于"只能生成在湖里"**（群里问到的）：靠的是 `TypeTags` 上的
> `CLASS_SUK_LAKE_ONLY` 标签，加上 Lua 里这一句：
> 
> ```lua
> function CanHaveResource(pPlot, iResource)
>     if tLakeOnly[iResource] then
>         return ResourceBuilder.CanHaveResource(pPlot, iResource)
>            and pPlot:IsLake() and (pPlot:GetResourceType() == -1)
>     ...
> ```
> 
> **不是 `LakeEligible` 列**。`LakeEligible` 只表示"允许出现在湖里"，做不到"只能在湖里"。
> 原版 Suk 只给**鱼子酱**（`RESOURCE_SUK_CAVIAR`）打了这个标签。
> HD 在 `ModSupport/SukOceans/DL_Adaptation.sql` 里给龙虾和海豹开了 `LakeEligible = 1`，
> 那是"也可以进湖"，不是"只在湖里"。要新增湖限定资源，得往 `TypeTags` 插一行。

**② 资源丰度设置**

```lua
iTargetPercentage = 40 + ({[1]=-3, [3]=3, [4]=随机-4..4, [25]=25, [45]=45})[资源设置] or 0
```

**③ 判大洲** —— 调 `Suk_GetPlotContinents()`（3.3 节），顺手存进
`Game:SetProperty("Suk_Oceans_ContinentsData")` 和 `ExposedMembers`，供别的脚本用。

**④ 建两张热力图**（奢侈品一张、加成资源一张）

逐格取值：水格且已有对应类别的资源 → 500，否则 → 0。
然后 3×3 + 5×5 高斯模糊、归一化。热力图的意思是"这附近已经有多少同类资源"，
后面用来**避开**已有的密集区。

**⑤ 顺手把所有水域奢侈品删光**

```lua
if iLuxWeight > 0 then
    ResourceBuilder.SetResourceType(pPlot, -1)     -- 原版第 13 步放的水域奢侈全没了
    iNumLuxuries = iNumLuxuries + 1
end
print("Removed luxuries from " .. iNumLuxuries .. " tiles")
```

**⑥ 每个大洲抽 2 种奢侈品** —— 按 Score 加权、不放回地抽两张"牌"
（`DrawRandomCards`）。抽中之后把该资源在**所有**大洲的分数扣掉，
让它不容易在别处再被抽中，这就是"每个大洲的海岸不一样"的实现。

**⑦ 投放** —— 按热力图分数排序候选格，逐格判定：

```lua
iWeight = 本格热力 / 最大热力
iScore  = (iWeight^0.666) * (6 - 附近奢侈品数) * 0.1666 * 100
湖限定资源额外乘 iLakesMultiplier（放宽）
放置条件：GetRandomNumber(100) <= iScore
```

放满 `iTargetOccurences` 个就停。**一个都没放成时**有个兜底分支，无视权重从头铺
`ceil(target/2)` 个。

### 3.7 `Suk_TemperatureLens.lua` / `.xml` —— 死代码

一个显示温度场的透镜 UI。**没有加载，也不可能工作**：

- modinfo 的 `AddUserInterfaces` 块是空的，一个 `<File>` 都没有
- 就算挂上也会立刻崩：它读 `ExposedMembers.SukTemperature.m_MapGrid`，
  而海藻生成器里那行 `ExposedMembers.SukTemperature = tTemperatureMap` **是注释掉的**

作者调试完之后关掉忘了删。

---

## 4. 顺序带来的三个后果

### 4.1 海藻和海洋资源对出生点是隐形的

它们在 `AssignStartingPlots`（第 14 步）**之后**才出现。HD 的出生点肥沃度计算
（`__DLPreparePlotFertilities`）完全看不到它们。

所以：**开不开海洋模式，同一个地图种子的出生点是一样的**。
反过来说，海洋模式带来的收益也不会被均衡逻辑折算进出生点评分 ——
沿海文明在开了海洋模式之后会白赚一截。这是个设计取舍，不是 bug，
但配平时要知道。

### 4.2 海藻先于资源，让路是单向的

海藻挑格子时会避开"资源不兼容"的格子（`tValidResources`），
而资源投放只受 `ResourceBuilder.CanHaveResource` 约束（它会查 `Resource_ValidFeatures`）。

于是：**海藻让着原版已有的资源；新投放的海洋奢侈品让着海藻。**
HD 往 `Resource_ValidFeatures` 里加东西（比如给鱼子酱开礁石）会直接改变这个让路关系。

### 4.3 改 Suk 不会让地图种子失效

两个脚本都调 `TerrainBuilder.GetRandomNumber`，用的确实是**地图种子**那条随机流。
但因为它们在 `GenerateMap()` **之后**才跑，前面的地形、河流、湖泊、地貌、
自然奇观、出生点已经全部定稿。

所以改 Suk 的代码**只会改同一种子下海洋资源和海藻的分布**，
不会动陆地。这比改 HD 的地图脚本安全得多 —— 那边任何改动都会让老种子作废。

---

## 5. HD 的海藻森林

`Maps/Utility/OceanUtilities.lua` 的 `HD_AddKelpForests()`，在 `ResourceGenerator.Create` 开头调用
（地貌已经定稿、资源还没放）。没有 `FEATURE_SUK_KELP`（没开海洋模式）时直接返回，不消耗随机数。

打分表、三次模糊、聚集加分、目标覆盖率都和 Suk 一样（见 3.5 节），所以**高纬度海藻更多**这一点保留。
参数在 `HD_KELP` 表里。巨大大陆地图上，海藻占近岸格的比例从赤道到两极分成五段：

| | 0–20% | 20–40% | 40–60% | 60–80% | 80–100% |
|---|---|---|---|---|---|
| Suk 原版 | 9% | 12% | 16% | 25% | 32% |
| HD | 8% | 14% | 17% | 26% | 36% |

时机提前带来一个变化：海藻现在先于资源和出生点。海洋资源会避开和海藻不兼容的格子，
出生点的肥沃度计算也能看到海藻。所以**开了海洋模式的老种子会变**，没开的不受海藻影响。

## 6. HD 的海洋奢侈：按海域分布

`Maps/Utility/ResourceGenerator.lua` 的 `__GetWaterLuxuryResources`，参数在 `HD_SEA_LUXURIES`。
开不开海洋模式都走这套逻辑，只是数量参数不同。鱼、螃蟹等加成资源和石油仍是全图统一放置。

### 6.1 海域怎么划分

游戏里的海名（“渤海”“太平洋”）以地域为单位，由引擎在 `GenerateMap()` 返回之后划分和起名，
地图脚本读不到。但划分只看水陆形状和冰、不用随机数，所以 `HD_GetSeaRegions()` 照引擎的步骤
（`Territory::Builder::BuildBodiesOfWater` / `OceanSplitter`）先算一遍。

> 这份实现来自反编译。Lua 版和独立写的 Python 版在 12 张巨大地图上逐格一致，
> **但还没有拿真实对局里的海名核对过**。核对办法：`Logs/Lua.log` 里每片放了奢侈的海有一行
> `SEALUX|类型|x=,y=|coast=|资源=数量,...`，拿 x、y 那格的海名范围和资源分布对一下。

### 6.2 怎么放

1. 定种类。海洋模式：大洲数 × 2；否则仍由 `Resource_SeaLuxuries` 和 `iWaterLux` 决定。
   陆地上已经放过的奢侈不再进海。带 `CLASS_SUK_LAKE_ONLY` 标签的只进湖泊。
2. 从最大的海开始，每片海分配 1～3 种（近岸格每满 100 加 1 种），优先用别的海还没用过的种类。
3. 一片海的数量 = 底数 + 近岸格 × 密度，再乘资源丰度设置。每种至少 2 个；
   太小的海攒不够就不放，数量让给下一片。
4. 选格子时压低已有奢侈附近的分数，让它们散开。湖泊只按密度算，每个湖 1 种。

### 6.3 数量对比

巨大地图。改动前每组 4 张，改动后每组 3 张。“海”不含湖泊。

| 开海洋模式 | 海里的奢侈（前 → 后） | 种类（前 → 后） |
|---|---|---|
| 大陆 | 78.5 → 74.0 | 11.2 → 11.3 |
| 盘古大陆 | 51.2 → 38.0 | 9.8 → 10.0 |
| 七海 | 91.2 → 91.7 | 11.2 → 12.0 |
| 小型大陆 | 227.5 → 217.3 | 11.2 → 12.0 |
| 千河 | 30.5 → 34.3 | 10.2 → 10.7 |
| 大草原 | 17.2 → 16.7 | 8.2 → 9.0 |

| 不开海洋模式 | 海里的奢侈（前 → 后） | 种类（前 → 后） |
|---|---|---|
| 大陆 | 57.0 → 43.7 | 3.0 → 4.0 |
| 盘古大陆 | 34.0 → 22.3 | 2.5 → 3.0 |
| 七海 | 59.0 → 52.7 | 2.8 → 3.0 |
| 小型大陆 | 89.5 → 128.0 | 2.0 → 3.0 |
| 千河 | 16.5 → 19.0 | 1.8 → 3.0 |
| 大草原 | 8.2 → 9.0 | 1.8 → 2.7 |

## 7. 怎么停用 Suk 的脚本

Suk 的两个脚本各用一个对局属性（`Suk_Kelp_Spawned`、`Suk_Oceans_Resources_Spawned`）保证每局只跑一次。
`HD_SkipSukMapGen.lua` 抢先写上这两个属性，它们就会直接跳过。

- **顺序是关键**。游戏按 `LoadOrder` 执行 gameplay 脚本，Suk 没写（按 0 算），HD 这份是 -1000。
- HD 的地图和原版随机地图都用 HD 的 `ResourceGenerator`，Suk 的脚本不会运行。
- 官方固定地图（`.Civ6Map`）和自带资源生成的第三方地图不经过 HD 的 `ResourceGenerator`。
  判断办法是看图上有没有海藻：有 20 格以上能长海藻却一片都没有，就不停用，照旧交给 Suk。
  这时如果图上一个海洋奢侈都没有，只让 Suk 放海藻、跳过资源，因为它在这种图上必崩（见下）。
- 日志里会有一行 `HD: Suk Oceans map scripts skipped`。**没有这行，或者后面还出现
  `Number of Kelp Forests` / `Removed luxuries`，就说明没停用成功。**

以前那套“用 `ImportFiles` 覆盖 `Suk_MapConvolution.lua`、`Suk_ResourceGenerator.lua`”的办法在真实游戏里没有生效，
已经连同生成脚本和测试一起删掉。

它原本要修的崩溃（`Suk_ResourceGenerator.lua:354: operator < is not supported for number < nil`，
后果是整局没有海洋奢侈）随着脚本停用一起消失。刷图器里巨大内海地图种子 1 能稳定复现，改动后不再出现。
崩溃只在整张图没有海洋奢侈时发生：热力图全是 0，归一化得到 NaN，而游戏的 Havok Lua 里 NaN 比较恒为真，
`table.sort` 因此越界。官方固定地图都自带海洋奢侈，碰不到。测试结果见 [MapTestReport.md](MapTestReport.md)。

## 8. HD 侧的数据适配

`ModSupport/SukOceans/`，条件 `Suk_Oceans_Rework_Expansion2`：

| 文件 | 内容 |
| --- | --- |
| `DL_Adaptation.sql` | 龙虾/海豹开 `LakeEligible`；调整产出；渔场可建在海藻上；鱼子酱可在礁石上；水族馆改造 |
| `HD_Texts.sql` | 文本 |
| `HD_Monopoly_Texts.sql` | 与“垄断与公司”模式叠加时的文本 |
| `HD_SkipSukMapGen.lua` | 停用 Suk 的地图脚本 |

另外 `ModSupport/Resourceful2/HD_Resourceful2.sql` 也会碰 `SeaFrequency`（虎鲸、鱼子酱），
所以同时开 Resourceful 时海洋资源池会变。
