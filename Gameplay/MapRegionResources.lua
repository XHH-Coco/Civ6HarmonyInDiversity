-- =======================================================================
-- 开局时把每个大陆、每片水域各有哪些资源，以及每一格原生的是什么资源，存进对局属性，用的时候直接取，不必再遍历全图。
--
-- 在地图脚本全部跑完之后（资源、出生点平衡都已定稿）、第一回合之前扫一次全图，之后读档不再重算。
-- 不写在地图脚本里，是因为放完资源后出生点平衡还会增删资源，固定地图（.Civ6Map）也不走 HD 的地图脚本。
-- 记录的是开局时的资源（这块大陆天生产什么），对局中生成、移除的资源有意不更新进来，首都的保底战略资源也不算。
-- 要判断地图上现在还有没有某种资源，请查格子当前的资源，不要改这份记录。
-- 旧存档没有这份记录，第一次读档时按当时的地图补存。
--
-- 用法（玩法脚本和界面脚本都可以，返回的表只读，不要改）：
--   Utils = ExposedMembers.DLHD.Utils
--   Utils.GetContinentResources(plot:GetContinentType())	-- { RESOURCE_WINE = 3, RESOURCE_IRON = 2, ... }
--   Utils.GetSeaResources(Utils.GetSeaId(plot:GetIndex()))	-- 同上；陆地格的 GetSeaId 是 nil
--   Utils.GetNativeResource(plot:GetIndex())	-- 这一格开局时的资源，如 "RESOURCE_WINE"；没有是 nil。资源后来被砍掉、换掉也照样返回
--   Utils.IsGeneratedResource(plot:GetIndex())	-- 这一格现在的资源是不是对局中印出来的；没有资源是 false
-- 印出来的 = 现在的资源和开局时不同，不论是谁放的（改良、奇观、单位、其他模组），放资源的地方不用做标记。
--   首都的保底战略资源算印出来的。考古遗址、沉船由游戏在局中放置，不算。
--   原生资源移除后，又在原地印了同一种，仍算原生。旧存档补存之前印出来的分辨不出，都算原生。
-- 没有资源时返回空表。遍历用 pairs，顺序不固定，联机时需要顺序（比如随机抽一个）请先排序。
--
-- 对局属性：
--   HD_MAP_CONTINENT_RESOURCES	{ [ContinentType] = { [ResourceType] = 个数 } }，只算陆地格
--   HD_MAP_SEA_RESOURCES		{ { Kind = 类型, Size = 格数, Plots = "起-止,起-止", Resources = { [ResourceType] = 个数 } }, ... }
--   HD_MAP_NATIVE_RESOURCES	{ [ResourceType] = "起-止,起-止" }，格子编号
-- 水域划分见 Maps/Utility/OceanUtilities.lua 的 HD_GetSeaRegions，和游戏里显示的海名范围一致，湖也各算一片。
-- =======================================================================
include "OceanUtilities"

ExposedMembers.DLHD = ExposedMembers.DLHD or {};
ExposedMembers.DLHD.Utils = ExposedMembers.DLHD.Utils or {};
Utils = ExposedMembers.DLHD.Utils;

local CONTINENT_TAG = "HD_MAP_CONTINENT_RESOURCES";
local SEA_TAG = "HD_MAP_SEA_RESOURCES";
local NATIVE_TAG = "HD_MAP_NATIVE_RESOURCES";

local function AddResource(resources, plot)
	local info = GameInfo.Resources[plot:GetResourceType()];
	if info then
		resources[info.ResourceType] = (resources[info.ResourceType] or 0) + 1;
	end
end

-- { 3, 4, 5, 9 } -> "3-5,9-9"。水域动辄上千格，存成区间比逐格存小得多
local function PackPlots(plots)
	table.sort(plots);
	local parts = {};
	local first, last = plots[1], plots[1];
	for i = 2, #plots + 1 do
		if plots[i] ~= last + 1 then
			table.insert(parts, first .. "-" .. last);
			first = plots[i];
		end
		last = plots[i];
	end
	return table.concat(parts, ",");
end

local function ScanContinents()
	local continents = {};
	for plotId = 0, Map.GetPlotCount() - 1 do
		local plot = Map.GetPlotByIndex(plotId);
		local info = not plot:IsWater() and GameInfo.Continents[plot:GetContinentType()];
		if info then
			continents[info.ContinentType] = continents[info.ContinentType] or {};
			AddResource(continents[info.ContinentType], plot);
		end
	end
	return continents;
end

local function ScanSeas()
	local seas = {};
	for _, region in ipairs(HD_GetSeaRegions()) do
		local resources = {};
		for _, plotId in ipairs(region.Plots) do
			AddResource(resources, Map.GetPlotByIndex(plotId));
		end
		table.insert(seas, { Kind = region.Kind, Size = #region.Plots, Plots = PackPlots(region.Plots), Resources = resources });
	end
	return seas;
end

local function ScanNative()
	local plots = {};
	for plotId = 0, Map.GetPlotCount() - 1 do
		local info = GameInfo.Resources[Map.GetPlotByIndex(plotId):GetResourceType()];
		if info then
			plots[info.ResourceType] = plots[info.ResourceType] or {};
			table.insert(plots[info.ResourceType], plotId);
		end
	end
	local native = {};
	for resourceType, list in pairs(plots) do
		native[resourceType] = PackPlots(list);
	end
	return native;
end

local continentResources = Game:GetProperty(CONTINENT_TAG);
if continentResources == nil then
	continentResources = ScanContinents();
	Game:SetProperty(CONTINENT_TAG, continentResources);
end

local seaResources = Game:GetProperty(SEA_TAG);
if seaResources == nil then
	seaResources = ScanSeas();
	Game:SetProperty(SEA_TAG, seaResources);
end

local nativeResources = Game:GetProperty(NATIVE_TAG);
if nativeResources == nil then
	nativeResources = ScanNative();
	Game:SetProperty(NATIVE_TAG, nativeResources);
end

-- PackPlots 的反操作：把 packed 里的每个格子编号在 target 里记成 value
local function UnpackPlots(packed, target, value)
	for first, last in string.gmatch(packed, "(%d+)-(%d+)") do
		for plotId = tonumber(first), tonumber(last) do
			target[plotId] = value;
		end
	end
end

-- 格子编号 -> 水域编号
local plotSea = {};
for seaId, sea in ipairs(seaResources) do
	UnpackPlots(sea.Plots, plotSea, seaId);
end

-- 格子编号 -> 开局时的资源
local plotNative = {};
for resourceType, packed in pairs(nativeResources) do
	UnpackPlots(packed, plotNative, resourceType);
end

-- 某个大陆开局时的资源
Utils.GetContinentResources = function(continentId)
	local info = GameInfo.Continents[continentId];
	return info and continentResources[info.ContinentType] or {};
end

-- 格子所在水域的编号，陆地返回 nil
Utils.GetSeaId = function(plotId)
	return plotSea[plotId];
end

-- 某片水域开局时的资源
Utils.GetSeaResources = function(seaId)
	local sea = seaId and seaResources[seaId];
	return sea and sea.Resources or {};
end

-- 某一格开局时的资源，没有返回 nil
Utils.GetNativeResource = function(plotId)
	return plotNative[plotId];
end

-- 某一格现在的资源是不是对局中印出来的
Utils.IsGeneratedResource = function(plotId)
	local info = GameInfo.Resources[Map.GetPlotByIndex(plotId):GetResourceType()];
	return info ~= nil and info.ResourceClassType ~= "RESOURCECLASS_ARTIFACT" and info.ResourceType ~= plotNative[plotId];
end
