-- 开新局时把地图资源汇总写进 Lua.log：每个大陆、每片水域各有哪些资源、各多少个。
-- 只读不写，不影响对局。读档不输出。
-- 放在界面侧，因为海域和海名（Territories）只有界面脚本读得到。

include "OceanUtilities"

local COAST_INDEX = GameInfo.Terrains["TERRAIN_COAST"].Index;

local CLASS_ORDER = {
	{ Type = "RESOURCECLASS_LUXURY",	Name = "奢侈" },
	{ Type = "RESOURCECLASS_STRATEGIC",	Name = "战略" },
	{ Type = "RESOURCECLASS_BONUS",		Name = "加成" },
};

local function NewGroup(sName)
	return { Name = sName, Plots = 0, Total = 0, Count = {} };
end

local function AddPlot(group, pPlot)
	group.Plots = group.Plots + 1;
	local iResource = pPlot:GetResourceType();
	if iResource ~= -1 then
		group.Count[iResource] = (group.Count[iResource] or 0) + 1;
		group.Total = group.Total + 1;
	end
end

local function PrintResources(group)
	for _, class in ipairs(CLASS_ORDER) do
		local list, iSum = {}, 0;
		for iResource, iCount in pairs(group.Count) do
			local info = GameInfo.Resources[iResource];
			if info and info.ResourceClassType == class.Type then
				table.insert(list, { Name = Locale.Lookup(info.Name), Count = iCount, Index = iResource });
				iSum = iSum + iCount;
			end
		end
		if #list > 0 then
			table.sort(list, function(a, b)
				if a.Count ~= b.Count then return a.Count > b.Count; end
				return a.Index < b.Index;
			end);
			local parts = {};
			for _, item in ipairs(list) do
				table.insert(parts, item.Name .. " " .. item.Count);
			end
			print("    " .. class.Name .. " " .. #list .. " 种 " .. iSum .. " 个：" .. table.concat(parts, "，"));
		end
	end
end

local function BySize(a, b)
	if a.Plots ~= b.Plots then return a.Plots > b.Plots; end
	return a.First < b.First;
end

-- HD 放海洋奢侈时自己算了一遍海域（那时游戏还没划分），这里核对两边是不是一样
local function CheckSeaRegions(seas)
	local iSame, iDiff = 0, 0;
	for _, region in ipairs(HD_GetSeaRegions()) do
		local pTerritory = Territories.GetTerritoryAt(region.Plots[1]);
		local id = pTerritory and pTerritory:GetID();
		local bSame = id ~= nil and seas[id] ~= nil and seas[id].Plots == #region.Plots;
		if bSame then
			for _, iPlot in ipairs(region.Plots) do
				local pOther = Territories.GetTerritoryAt(iPlot);
				if pOther == nil or pOther:GetID() ~= id then
					bSame = false;
					break;
				end
			end
		end
		if bSame then
			iSame = iSame + 1;
		else
			iDiff = iDiff + 1;
			local pPlot = Map.GetPlotByIndex(region.Plots[1]);
			print("  海域划分不一致：" .. region.Kind .. " (" .. pPlot:GetX() .. "," .. pPlot:GetY() .. ")，HD " .. #region.Plots
				.. " 格，游戏 " .. (id and seas[id] and seas[id].Plots or 0) .. " 格");
		end
	end
	print("海域划分核对：" .. iSame .. " 片一致，" .. iDiff .. " 片不一致");
end

local function LogMapResources()
	local continents, seas = {}, {};
	local total = NewGroup("全图");
	for iPlot = 0, Map.GetPlotCount() - 1 do
		local pPlot = Map.GetPlotByIndex(iPlot);
		local group;
		if pPlot:IsWater() then
			local pTerritory = Territories.GetTerritoryAt(iPlot);
			local id = pTerritory and pTerritory:GetID() or -1;
			group = seas[id];
			if group == nil then
				-- 还没被发现的海没有名字
				local sName = pTerritory and pTerritory:GetName();
				local sKind = "未划分水域";
				if pTerritory then
					sKind = (pTerritory:IsLake() and "湖") or (pTerritory:IsSea() and "海") or "洋";
				end
				group = NewGroup((sName and Locale.Lookup(sName) or "未命名") .. "（" .. sKind .. "）");
				group.First, group.Coast = iPlot, 0;
				seas[id] = group;
			end
			if pPlot:GetTerrainType() == COAST_INDEX then
				group.Coast = group.Coast + 1;
			end
		else
			local iContinent = pPlot:GetContinentType();
			group = continents[iContinent];
			if group == nil then
				local info = GameInfo.Continents[iContinent];
				group = NewGroup(info and Locale.Lookup(info.Description) or "无大陆");
				group.First = iPlot;
				continents[iContinent] = group;
			end
		end
		AddPlot(group, pPlot);
		AddPlot(total, pPlot);
	end

	local iW, iH = Map.GetGridSize();
	print("===== HD 地图资源汇总 =====");
	print("地图 " .. tostring(MapConfiguration.GetScript()) .. "，" .. iW .. "x" .. iH .. "，地图种子 " .. tostring(MapConfiguration.GetValue("RANDOM_SEED")));

	local list = {};
	for _, group in pairs(continents) do table.insert(list, group); end
	table.sort(list, BySize);
	for _, group in ipairs(list) do
		print("[大陆] " .. group.Name .. "，陆地 " .. group.Plots .. " 格，资源 " .. group.Total .. " 个");
		PrintResources(group);
	end

	list = {};
	local iEmpty = 0;
	for _, group in pairs(seas) do
		if group.Total > 0 then
			table.insert(list, group);
		else
			iEmpty = iEmpty + 1;
		end
	end
	table.sort(list, BySize);
	for _, group in ipairs(list) do
		local pPlot = Map.GetPlotByIndex(group.First);
		print("[水域] " .. group.Name .. "，位置 (" .. pPlot:GetX() .. "," .. pPlot:GetY() .. ")，水面 " .. group.Plots .. " 格（近岸 " .. group.Coast
			.. "），资源 " .. group.Total .. " 个");
		PrintResources(group);
	end
	if iEmpty > 0 then
		print("另有 " .. iEmpty .. " 片水域没有资源");
	end

	print("[全图] 资源 " .. total.Total .. " 个");
	PrintResources(total);
	CheckSeaRegions(seas);
	print("===== 汇总结束 =====");
end

local function OnLoadGameViewStateDone()
	if not GameConfiguration.IsSavedGame() then
		LogMapResources();
	end
end
Events.LoadGameViewStateDone.Add(OnLoadGameViewStateDone);
