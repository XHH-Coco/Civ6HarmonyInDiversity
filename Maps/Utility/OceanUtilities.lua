------------------------------------------------------------------------------
--	FILE:     OceanUtilities.lua
--	PURPOSE:  HD 海洋内容：海域划分（和游戏里显示的海名一致）、海藻森林
--	说明见 docs/SukOceans.md
------------------------------------------------------------------------------

include "MapEnums"
include "MapUtilities"

------------------------------------------------------------------------------
-- 海域划分
--
-- 游戏里的海名（地图标签、地块提示里的“渤海”“太平洋”）以“地域”为单位，由引擎在 GenerateMap() 返回之后
-- 才划分和起名，地图脚本里读不到。划分本身只看水陆形状和冰，不用随机数，所以这里照着引擎的步骤
-- （GameCore 的 Territory::Builder::BuildBodiesOfWater / OceanSplitter）先算一遍，结果和之后显示的海名范围一致。
--
-- 返回 regions 数组，每项 { Kind = "LAKE" / "SEA" / "OCEAN" / "REST", Plots = { 格子编号... } }，
-- 覆盖全部水格，互不重叠：
--   LAKE  不超过 LAKE_MAX_AREA_SIZE 格的水体，每个一块
--   SEA   海湾、海峡和近岸小海（离开阔水面较远的近岸水域），或没有深水中心的整片水体
--   OCEAN 开阔水面，按离岸最远的几个中心切开
--   REST  被冰隔开等原因没分到的水格，按连通块各算一块
------------------------------------------------------------------------------
-- 六边形邻居（q, r 轴向坐标）。顺序影响等距格子归谁，必须和引擎一致
local g_SeaFloodDirs = { {0, 1}, {-1, 0}, {1, -1}, {0, -1}, {1, 0}, {-1, 1} };
local g_SeaMergeDirs = { {0, 1}, {-1, 1}, {-1, 0}, {0, -1}, {1, -1}, {1, 0} };

-- 格子标记。0..0xf8 是各海域的编号
local MARK_LAND		= 0xfe;	-- 陆地、别的水体、已经划走的海域
local MARK_NEW		= 0xff;	-- 还没处理
local MARK_CORE		= 0xfc;	-- 开阔水面的中心
local MARK_OPEN		= 0xfb;	-- 中心往外扩回来的开阔水面
local MARK_SHORE	= 0xfd;	-- 近岸
local MARK_BAY		= 0xfa;	-- 候选的海湾

local function BuildNeighbors(iW, iH, bWrapX, dirs)
	local neighbors = {};
	for y = 0, iH - 1 do
		for x = 0, iW - 1 do
			local list = {};
			local q = x - math.floor(y / 2);
			for _, dir in ipairs(dirs) do
				local r = y + dir[2];
				if r >= 0 and r < iH then
					local c = q + dir[1] + math.floor(r / 2);
					if bWrapX then
						c = c % iW;
					end
					if c >= 0 and c < iW then
						list[#list + 1] = r * iW + c;
					end
				end
			end
			neighbors[y * iW + x] = list;
		end
	end
	return neighbors;
end

function HD_GetSeaRegions()
	local iW, iH = Map.GetGridSize();
	local iLast = iW * iH - 1;
	local bWrapX = Map:IsWrapX();
	local iLakeMax = 9;
	if GameInfo.GlobalParameters["LAKE_MAX_AREA_SIZE"] ~= nil then
		iLakeMax = tonumber(GameInfo.GlobalParameters["LAKE_MAX_AREA_SIZE"].Value) or iLakeMax;
	end
	local neighbors = BuildNeighbors(iW, iH, bWrapX, g_SeaFloodDirs);
	local mergeNeighbors = BuildNeighbors(iW, iH, bWrapX, g_SeaMergeDirs);

	local water, blocked = {}, {};
	for i = 0, iLast do
		local pPlot = Map.GetPlotByIndex(i);
		water[i] = pPlot:IsWater();
		blocked[i] = pPlot:IsImpassable();
	end

	local regions = {};
	local owner = {};		-- 格子编号 -> regions 下标
	local function AddRegion(sKind, plots)
		local region = { Kind = sKind, Plots = {} };
		table.insert(regions, region);
		for _, i in ipairs(plots) do
			if owner[i] == nil then
				owner[i] = #regions;
				table.insert(region.Plots, i);
			end
		end
	end

	-- 连通的水体
	local bodies = {};
	local seen = {};
	for i = 0, iLast do
		if water[i] and not seen[i] then
			local list = { i };
			seen[i] = true;
			local k = 1;
			while k <= #list do
				for _, j in ipairs(neighbors[list[k]]) do
					if water[j] and not seen[j] then
						seen[j] = true;
						list[#list + 1] = j;
					end
				end
				k = k + 1;
			end
			table.insert(bodies, list);
		end
	end

	local mark = {};

	local function FindMark(iMark)
		for i = 0, iLast do
			if mark[i] == iMark then return i; end
		end
		return nil;
	end
	local function PlotsWithMark(iMark)
		local list = {};
		for i = 0, iLast do
			if mark[i] == iMark then list[#list + 1] = i; end
		end
		return list;
	end
	-- 标记为 iFrom 且邻接 iBeside 的格子改成 iTo，并加入 nodes 作为扩散起点
	local function AddSeeds(nodes, iFrom, iBeside, iTo)
		for i = 0, iLast do
			if mark[i] == iFrom then
				for _, j in ipairs(neighbors[i]) do
					if mark[j] == iBeside then
						mark[i] = iTo;
						nodes[#nodes + 1] = { i, 0 };
						break;
					end
				end
			end
		end
		return nodes;
	end
	-- 从 nodes 起逐圈扩散，把相连的 iTarget 格改成起点的标记；iRange 限制圈数（nil 不限）。返回涉及的格数
	local function Flood(nodes, iTarget, iRange)
		local k = 1;
		while k <= #nodes do
			local i, iDist = nodes[k][1], nodes[k][2];
			k = k + 1;
			if iRange ~= nil and iDist + 1 >= iRange then
				break;
			end
			for _, j in ipairs(neighbors[i]) do
				if mark[j] == iTarget then
					mark[j] = mark[i];
					nodes[#nodes + 1] = { j, iDist + 1 };
				end
			end
		end
		return #nodes;
	end
	local function FloodFrom(i, iMark, iTarget)
		mark[i] = iMark;
		return Flood({ { i, 0 } }, iTarget);
	end
	-- 同 Flood，另外返回扩散到尽头的格子（离起点最远的局部中心），按扩散先后排列
	local function FloodEnds(nodes, iTarget)
		local ends = {};
		local k = 1;
		while k <= #nodes do
			local i, iDist = nodes[k][1], nodes[k][2];
			k = k + 1;
			local iCount = 0;
			for _, j in ipairs(neighbors[i]) do
				if mark[j] == iTarget then
					mark[j] = mark[i];
					nodes[#nodes + 1] = { j, iDist + 1 };
					iCount = iCount + 1;
				end
			end
			if iCount == 0 and iDist > 0 then
				ends[#ends + 1] = { i, iDist };
			end
		end
		return ends;
	end

	local function SplitBody(plots)
		for i = 0, iLast do mark[i] = MARK_LAND; end
		for _, i in ipairs(plots) do mark[i] = MARK_NEW; end
		local i;

		-- 1. 离岸 3 格以内是近岸，剩下的是开阔水面的中心；不到 5 格的中心不算
		Flood(AddSeeds({}, MARK_NEW, MARK_LAND, MARK_SHORE), MARK_NEW, 3);
		i = FindMark(MARK_NEW);
		while i ~= nil do
			if FloodFrom(i, MARK_CORE, MARK_NEW) < 5 then
				FloodFrom(i, MARK_SHORE, MARK_CORE);
			end
			i = FindMark(MARK_NEW);
		end
		-- 2. 中心往回扩 3 格是开阔水面，交界处再留两圈待定
		Flood(AddSeeds({}, MARK_SHORE, MARK_CORE, MARK_OPEN), MARK_SHORE, 3);
		Flood(AddSeeds({}, MARK_OPEN, MARK_SHORE, MARK_NEW), MARK_SHORE, 2);
		-- 3. 剩下的近岸水域，5 格以上的连通块是候选海湾
		i = FindMark(MARK_SHORE);
		while i ~= nil do
			if FloodFrom(i, MARK_BAY, MARK_SHORE) < 5 then
				FloodFrom(i, MARK_NEW, MARK_BAY);
			end
			i = FindMark(MARK_SHORE);
		end
		-- 4. 待定的格子由开阔水面和海湾同时往里扩，谁先到归谁
		local nodes = AddSeeds({}, MARK_OPEN, MARK_NEW, MARK_OPEN);
		AddSeeds(nodes, MARK_BAY, MARK_NEW, MARK_BAY);
		Flood(nodes, MARK_NEW);
		-- 5. 去掉贴岸一圈后，仍连着 3 格以上的各成一片海，再扩回岸边
		AddSeeds({}, MARK_BAY, MARK_LAND, MARK_SHORE);
		local iNumSeas = 0;
		i = FindMark(MARK_BAY);
		while i ~= nil do
			if FloodFrom(i, iNumSeas, MARK_BAY) < 3 then
				FloodFrom(i, MARK_SHORE, iNumSeas);
			else
				iNumSeas = iNumSeas + 1;
				if iNumSeas > 0xf8 then break; end
			end
			i = FindMark(MARK_BAY);
		end
		nodes = {};
		for k = 0, iNumSeas - 1 do
			AddSeeds(nodes, k, MARK_SHORE, k);
		end
		Flood(nodes, MARK_SHORE);
		for k = 0, iNumSeas - 1 do
			i = FindMark(k);
			if i ~= nil then
				AddRegion("SEA", PlotsWithMark(k));
				FloodFrom(i, MARK_LAND, k);
			end
		end
		-- 6. 没并进任何海的狭长水域，每个连通块一片海
		i = FindMark(MARK_SHORE);
		while i ~= nil do
			FloodFrom(i, 0, MARK_SHORE);
			AddRegion("SEA", PlotsWithMark(0));
			FloodFrom(i, MARK_LAND, 0);
			i = FindMark(MARK_SHORE);
		end

		-- 7. 开阔水面：从岸边、海湾和冰往里扩，扩到尽头的格子是洋的中心
		local open = {};
		for k = 0, iLast do
			if mark[k] == MARK_CORE or mark[k] == MARK_OPEN then mark[k] = MARK_NEW; end
			open[k] = mark[k];
			if mark[k] ~= MARK_LAND and blocked[k] then mark[k] = 1; end
		end
		nodes = AddSeeds({}, MARK_NEW, MARK_LAND, 0);
		AddSeeds(nodes, MARK_NEW, 1, 0);
		local ends = FloodEnds(nodes, MARK_NEW);
		if #ends == 0 then
			local rest = PlotsWithMark(0);
			if #rest > 0 then AddRegion("SEA", rest); end
			return;
		end
		-- 8. 离岸超过 3 格的中心，相邻的并成一个，各自扩散，把开阔水面分完
		for k = 0, iLast do mark[k] = open[k]; end
		for _, e in ipairs(ends) do
			if e[2] > 3 then mark[e[1]] = 0; end
		end
		local iNext = 1;
		i = FindMark(0);
		while i ~= nil do
			FloodFrom(i, iNext, 0);
			iNext = iNext + 1;
			i = FindMark(0);
		end
		nodes = {};
		for k = 0, iLast do
			if mark[k] < iNext then nodes[#nodes + 1] = { k, 0 }; end
		end
		ends = FloodEnds(nodes, MARK_NEW);
		-- 9. 两个中心隔得很近（分界处离中心不到 3 格）就并成一个洋
		for _, e in ipairs(ends) do
			if e[2] > 2 then break; end
			local p = e[1];
			if mark[p] < iNext then
				for _, j in ipairs(mergeNeighbors[p]) do
					if mark[j] < iNext and mark[j] ~= mark[p] then
						FloodFrom(p, mark[p], mark[j]);
					end
				end
			end
		end
		for k = 1, iNext - 1 do
			local list = PlotsWithMark(k);
			if #list > 0 then AddRegion("OCEAN", list); end
		end
	end

	table.sort(bodies, function(a, b)
		if #a ~= #b then return #a > #b; end
		return a[1] < b[1];
	end);
	for _, body in ipairs(bodies) do
		if #body <= iLakeMax then
			AddRegion("LAKE", body);
		else
			SplitBody(body);
		end
	end

	-- 剩下的水格按连通块补齐
	for i = 0, iLast do
		if water[i] and owner[i] == nil then
			local list = { i };
			local inList = { [i] = true };
			local k = 1;
			while k <= #list do
				for _, j in ipairs(neighbors[list[k]]) do
					if water[j] and owner[j] == nil and not inList[j] then
						inList[j] = true;
						list[#list + 1] = j;
					end
				end
				k = k + 1;
			end
			AddRegion("REST", list);
		end
	end
	return regions;
end

------------------------------------------------------------------------------
-- 海藻森林（FEATURE_SUK_KELP，来自 Sukritact's Oceans，海洋模式关闭时没有这个地貌，什么都不做）
--
-- 规则取自 Sukritact's Oceans 的 Suk_KelpGenerator：按周围的地形地貌算“冷热”，越冷海藻越密，
-- 所以高纬度海岸多、赤道海岸少。原来在整张图生成完之后才铺，现在挪到地貌定稿之后、放资源之前，
-- 资源会按 Resource_ValidFeatures 避开或利用海藻，出生点评分也看得到它。
------------------------------------------------------------------------------
HD_KELP = {
	Percent = 25,			-- 可铺海藻的格子里目标占比（%），再加上降雨设置的 1~4
	-- 冷热来源，正数偏热、负数偏冷。地貌优先于地形
	Features = {
		FEATURE_JUNGLE = 375,
		FEATURE_FOREST = -450,
		FEATURE_ICE = -50,
	},
	Terrains = {
		TERRAIN_DESERT = 150, TERRAIN_DESERT_HILLS = 150, TERRAIN_DESERT_MOUNTAIN = 150,
		TERRAIN_TUNDRA = -100, TERRAIN_TUNDRA_HILLS = -100, TERRAIN_TUNDRA_MOUNTAIN = -100,
		TERRAIN_SNOW = -50, TERRAIN_SNOW_HILLS = -50, TERRAIN_SNOW_MOUNTAIN = -50,
	},
	-- 相邻已有 0、1、2、3、4、5+ 格海藻时的分数：喜欢成片，但不连成一大坨
	Score = { [0] = 200, 375, 300, 200, 100, 50 },
};

-- 高斯模糊核的一维分量（二维核 = 分量两两相乘），和 Suk 用的 5x5、7x7 核一致
local g_KelpBlur5 = { 0.06136, 0.24477, 0.38774, 0.24477, 0.06136 };
local g_KelpBlur7 = { 0.00598, 0.060626, 0.241843, 0.383103, 0.241843, 0.060626, 0.00598 };

local function BlurGrid(grid, iW, iH, bWrapX, kernel)
	local iHalf = math.floor(#kernel / 2);
	local pass, result = {}, {};
	for y = 0, iH - 1 do
		for x = 0, iW - 1 do
			local v = 0;
			for k = -iHalf, iHalf do
				local c = x + k;
				if bWrapX then c = c % iW; else c = math.max(0, math.min(iW - 1, c)); end
				v = v + grid[y * iW + c] * kernel[k + iHalf + 1];
			end
			pass[y * iW + x] = v;
		end
	end
	for y = 0, iH - 1 do
		for x = 0, iW - 1 do
			local v = 0;
			for k = -iHalf, iHalf do
				local r = math.max(0, math.min(iH - 1, y + k));
				v = v + pass[r * iW + x] * kernel[k + iHalf + 1];
			end
			result[y * iW + x] = v;
		end
	end
	return result;
end

local function IsAdjacentToFeature(pPlot, eFeature)
	for direction = 0, DirectionTypes.NUM_DIRECTION_TYPES - 1, 1 do
		local pAdjacent = Map.GetAdjacentPlot(pPlot:GetX(), pPlot:GetY(), direction);
		if pAdjacent ~= nil and pAdjacent:GetFeatureType() == eFeature then
			return true;
		end
	end
	return false;
end

function HD_AddKelpForests()
	local kelpInfo = GameInfo.Features["FEATURE_SUK_KELP"];
	if kelpInfo == nil then
		return;
	end
	local eKelp = kelpInfo.Index;
	local iW, iH = Map.GetGridSize();
	local iLast = iW * iH - 1;

	-- 冷热图，模糊三次后缩放到 0（最冷）~ 1（最热）
	local featureHeat, terrainHeat = {}, {};
	for sType, iHeat in pairs(HD_KELP.Features) do
		if GameInfo.Features[sType] ~= nil then featureHeat[GameInfo.Features[sType].Index] = iHeat; end
	end
	for sType, iHeat in pairs(HD_KELP.Terrains) do
		if GameInfo.Terrains[sType] ~= nil then terrainHeat[GameInfo.Terrains[sType].Index] = iHeat; end
	end
	local heat = {};
	for i = 0, iLast do
		local pPlot = Map.GetPlotByIndex(i);
		heat[i] = featureHeat[pPlot:GetFeatureType()] or terrainHeat[pPlot:GetTerrainType()] or 0;
	end
	local bWrapX = Map:IsWrapX();
	heat = BlurGrid(heat, iW, iH, bWrapX, g_KelpBlur5);
	heat = BlurGrid(heat, iW, iH, bWrapX, g_KelpBlur5);
	heat = BlurGrid(heat, iW, iH, bWrapX, g_KelpBlur7);
	local fMin, fMax = 0, 0;
	for i = 0, iLast do
		fMin = math.min(fMin, heat[i]);
		fMax = math.max(fMax, heat[i]);
	end
	local fRange = fMax - fMin;
	if fRange <= 0 then fRange = 1; end		-- 全图没有冷热差时按“最冷”处理，避免 0/0

	local candidates = {};
	for i = 0, iLast do
		local pPlot = Map.GetPlotByIndex(i);
		if pPlot:IsWater() and pPlot:GetFeatureType() == g_FEATURE_NONE
			and TerrainBuilder.CanHaveFeature(pPlot, eKelp)
			and not IsAdjacentToFeature(pPlot, g_FEATURE_REEF) then
			table.insert(candidates, i);
		end
	end
	if #candidates == 0 then
		print("KELP|placed=0|candidates=0");
		return;
	end

	local iPercent = HD_KELP.Percent + (MapConfiguration.GetValue("rainfall") or 0);
	local iCount = 0;
	for _, i in ipairs(GetShuffledCopyOfTable(candidates)) do
		if math.ceil(iCount * 100 / #candidates) > iPercent then
			break;
		end
		local pPlot = Map.GetPlotByIndex(i);
		local iAdjacent = math.min(5, TerrainBuilder.GetAdjacentFeatureCount(pPlot, eKelp));
		local fCold = 1 - (heat[i] - fMin) / fRange;
		if TerrainBuilder.GetRandomNumber(300, "HD Kelp Placement") <= HD_KELP.Score[iAdjacent] * fCold then
			TerrainBuilder.SetFeatureType(pPlot, eKelp);
			iCount = iCount + 1;
		end
	end
	print("KELP|placed=" .. iCount .. "|candidates=" .. #candidates);
end
