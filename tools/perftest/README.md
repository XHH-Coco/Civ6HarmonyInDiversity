# 性能改动等价性测试

验证三处性能改动（`perf/hd-performance` 分支的 3 个提交）**只减少了工作量，没有改变行为**：

| 文件 | 改了什么 |
|---|---|
| `Gameplay/BinaryCompress.lua` | 只写和当前值不同的位（原来先把每一位写 0，再把该是 1 的写回 1） |
| `Gameplay/ResourceCost.lua` | 只在值变化时写属性 |
| `Gameplay/RegionalYields.lua` | 少做重复计算（社区判断预先算成索引集合），诊断日志默认关闭 |

不需要游戏，原版 Lua 5.1 就能跑。

## 跑起来

```bash
pip install lupa
python tools/perftest/drive.py               # 在仓库任意位置都行
python tools/perftest/drive.py --selfcheck   # 另外跑变异自检
```

装了 Lua 5.1 的话也可以直接：

```bash
cd tools/perftest
lua run.lua --selfcheck
```

必须是 **5.1**：测试用 `setfenv` / `loadstring` 把每个版本关进独立环境，5.2 以后没有这两个函数。
`drive.py` 固定用 lupa 自带的 5.1 运行时（`lupa.lua51`）。

退出码 0 = 通过，1 = 有不一致（或自检没抓到变异）。

## 核心思路：改动前和改动后吃同一个桩世界，逐条比较可观察的行为

`versions/` 里放着：

| 文件 | 来源 |
|---|---|
| `<名字>_before.lua` | `origin/xhh_reborn` 上的原文件（改动前） |
| `<名字>_after.lua` | 性能改动之后的文件（改动后） |
| `HD_Common_districts.lua` | `origin/xhh_reborn` 的 `Gameplay/HD_Common.lua` 里 `Utils.GetDistrictIndex` 和 `Utils.IsDistrictType` 两个函数的原文 |

测试拿 `_before.lua` 和**仓库里当前的** `Gameplay/<名字>.lua` 比。两份源码整份载入，
各放进一个独立环境，接同一套桩（`Players`、`GameInfo`、`Map`、`Events` 等），
用同一个种子生成同样的场景，然后比较：

- **BinaryCompress**：对每一组（旧值, 新值），先用改动前的函数写入旧值，得到改动前代码会留下的格子状态，
  再在两份拷贝上分别用两个版本写入新值。最终格子属性必须完全一致，`nil` 和 `0` 也要区分
  （从没写过的位，改动后仍然要写一次 0）；`print` 输出逐行一致。另跑一条连续写入的数值链。
  数值组：实机 Lua.log 里观察到的 18 组、小幅变化 2000 组、0～1023 均匀 2000 组、边界值 11 组
  （含 `nil`、负数、小数、超过 2^15-1 的截断）。
- **ResourceCost**：触发 `PlayerTurnStarted` / `PlayerTurnStartComplete`，中间穿插相同的状态变化
  （资源数量、靶场增减、城市增减、属性改动），另加重入（`sync` 保护）、稳态重复调用和直接调用
  `SyncRefreshResourceCost`。逐条比较 `ChangeResourceAmount`、`print`、值有变化的 `SetProperty`，
  每一步之后比较全部状态。
- **RegionalYields**：先触发 `LoadGameViewStateDone`，再驱动每回合事件、各种"待刷新"事件和直接调用，
  中间穿插相同的世界变化。逐条比较每次 `Utils.BinaryCompress` 调用、每次 `city:SetProperty`（深比较）、
  `Utils.RegionalBuildingList`、最终城市属性；报错也必须两边一致。

随机数用 `common.lua` 里的 `T.newRng`（Park-Miller），不用 `math.random`，换哪个 Lua 实现结果都一样。
种子固定为 `20261215`。

这些测试原先跑在游戏自带的 Havok Lua 虚拟机里（Python ctypes 加载游戏的 DLL，CI 上没法跑）。
Lua 部分搬过来几乎没改；Havok 的 `pairs` 顺序和原版 Lua 不同，所以下面的**调用次数**和当时的
Havok 数字对不上，但不一致数必须仍然是 0。

## "这份证明不再适用"是什么意思

如果当前的 `Gameplay/<名字>.lua` 已经不等于 `versions/<名字>_after.lua`（后来有人有意改了玩法），
那么"改动前 ≡ 当前"本来就不该成立，这份证明也就过期了。这时测试会打印

```
注意：Gameplay/ResourceCost.lua 已经不等于 tools/perftest/versions/ResourceCost_after.lua（后来有过修改），这份等价性证明不再适用，跳过。
```

跳过这个用例，**退出码仍然是 0**，不会挡住后续的玩法改动。在 GitHub Actions 里还会输出一行
`::warning::`，PR 页面上能看到。文件被删掉也一样处理。比较时忽略 CRLF / LF 和 BOM 的差别。

以后再做性能改动、想重新证明，就把新的改动前 / 改动后版本放进 `versions/`。

RegionalYields 还有一条额外提示：改动把"是不是社区"的判断内联成了 `NEIGHBORHOOD_DISTRICT_INDEX_SET`。
如果当前 `Gameplay/HD_Common.lua` 里 `GetDistrictIndex` / `IsDistrictType` 和 `HD_Common_districts.lua` 不一样了，
会打印提示（CI 里也是 `::warning::`），请人工确认 RegionalYields 是否需要跟着改。测试本身照常用改动时的版本跑。

## 当前结果

```
== BinaryCompress ==
  实机观察值    18 组（值没变跳过    0）| 每次有效调用：写入 19.22 ->  3.11，翻转  6.44 ->  2.11（翻转 -67%，写入 -84%）| print 76 行一致
  小幅变化    2000 组（值没变跳过    0）| 每次有效调用：写入 20.18 ->  4.22，翻转  8.43 ->  3.22（翻转 -62%，写入 -79%）| print 10370 行一致
  0～1023 均匀  2000 组（值没变跳过    3）| 每次有效调用：写入 20.98 ->  6.04，翻转 10.00 ->  5.02（翻转 -50%，写入 -71%）| print 11933 行一致
  边界值         11 组（值没变跳过    3）| 每次有效调用：写入 22.38 ->  7.00，翻转 12.25 ->  4.50（翻转 -63%，写入 -69%）| print 59 行一致
  数值链 12 步，每一步之后两边格子属性一致
  不一致 0 处 → PASS
== ResourceCost ==
  场景 500 个（边界 100，随机 400；有 TARGET_RANGE 379，没有 121），种子 20261215
  比较了 ChangeResourceAmount 875 次、print 166 行；被 sync 拦下的重入 250 次
  SetProperty 全部调用：        改动前 205466 -> 改动后 30988（-84.9%）
  SetProperty 状态不变时刷新（1038 次）：改动前 36742 -> 改动后 0（-100.0%）
  不一致 0 处 → PASS
== RegionalYields ==
  场景 272 个（边界 72，随机 200），种子 20261215
  比较了 Utils.BinaryCompress 47534 次、city:SetProperty（记录）8024 次
  Utils.IsDistrictType 调用          改动前    622069 -> 改动后         0（-100.0%）
  扫描 GameInfo.DistrictReplaces 行数 改动前   2315727 -> 改动后      1343（-99.9%）
  GetDistrictByIndex 调用            改动前    826664 -> 改动后     38024（-95.4%）
  两边一致的报错（21 次）：RegionalYields.lua: attempt to perform arithmetic on field '?' (a nil value)
  不一致 0 处 → PASS
```

（节选。"翻转"指某一位跨过 `PropertyMinimum=1` 的阈值，游戏里每次翻转就是一个修正效果被移除或重新应用。）

一次完整运行在本机约 25～35 秒，`--selfcheck` 再加约 20 秒。

RegionalYields 那条"两边一致的报错"是故意构造的：边界场景里从 `HD_BuildingRegionalYieldTypes`
删掉一种产出，两个版本都在同一处报同样的错，测试要求报错也一致。
ResourceCost 另有一个域外探针（城市所在格 `Map.GetPlot` 返回 `nil`，活着的城市不可能出现）：
改动前写到一半报错，改动后跳过这一格。只打印，不计入结论。

## 变异测试

一个永远通过的测试没有价值。`--selfcheck` 把当前文件故意改坏，每一种都必须报 FAIL：

| 文件 | 变异 | 结果 |
|---|---|---|
| BinaryCompress | 从没写过的位（`nil`）当成 0，不再写 0 | 抓到（9 处，都来自从空格子开始的用例） |
| BinaryCompress | 最低位不再处理 | 抓到 |
| BinaryCompress | 少打印一行（只影响 `print`） | 抓到 |
| ResourceCost | `>=` 改成 `>` | 抓到 |
| ResourceCost | 每座靶场的消耗 2 改成 1 | 抓到 |
| RegionalYields | 特色社区不再算作社区 | 抓到 |
| RegionalYields | 未完工的社区也算 | 抓到 |

如果某个文件已经被跳过（见上一节），它的变异也一起跳过。

## 文件

| 文件 | 作用 |
|---|---|
| `run.lua` | 入口：比较当前文件和 `_after.lua`、跑三个用例、变异自检 |
| `drive.py` | 用 lupa 的 Lua 5.1 跑 `run.lua` |
| `common.lua` | 随机数、规范序列化、事件桩、仿 GameInfo 表 |
| `case_*.lua` | 三个用例：场景生成、桩世界、比较、结果摘要 |
| `versions/` | 改动前 / 改动后的原文 |

## 这个测试不是什么

它**不是**游戏的模拟。桩只实现了被测代码用到的接口，世界是随机拼出来的。

- ✅ 能回答：改动前后，在同样的输入下，这几个函数对外做的事情是否完全一样？
- ❌ 不能回答：游戏里到底快了多少。那要实机测（写入次数的减少只是间接指标）。
