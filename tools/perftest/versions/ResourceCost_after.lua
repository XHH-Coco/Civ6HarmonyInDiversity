local TARGET_RANGE = GameInfo.Buildings['BUILDING_JNR_TARGET_RANGE'];
local ENOUGH_RESOURCE_KEY = 'PLAYER_HAS_ENOUGH_';

-- perf: the strategic resource list (and the property key per resource) is static
-- GameInfo; build it once instead of scanning all Resources twice per player turn.
local STRATEGIC_RESOURCES = nil;
local function GetStrategicResources()
	if STRATEGIC_RESOURCES == nil then
		STRATEGIC_RESOURCES = {};
		for row in GameInfo.Resources() do
			if row.ResourceClassType == 'RESOURCECLASS_STRATEGIC' then
				table.insert(STRATEGIC_RESOURCES, {
					id = row.Index,
					type = row.ResourceType,
					key = ENOUGH_RESOURCE_KEY .. row.ResourceType
				});
			end
		end
	end
	return STRATEGIC_RESOURCES;
end

function GetResourceCost (playerId)
	local player = Players[playerId];
	-- perf: count Target Range cities once (was re-checked for every strategic resource).
	-- Only HORSES and IRON cost 2 per such city; every other strategic resource costs 0.
	local targetRangeCities = 0;
	if TARGET_RANGE ~= nil then
		for _, city in player:GetCities():Members() do
			if city:GetBuildings():HasBuilding(TARGET_RANGE.Index) then
				targetRangeCities = targetRangeCities + 1;
			end
		end
	end
	local costs = {};
	for _, res in ipairs(GetStrategicResources()) do
		local sum = 0;
		if (res.type == 'RESOURCE_HORSES') or (res.type == 'RESOURCE_IRON') then
			sum = 2 * targetRangeCities;
		end
		table.insert(costs, {
			id = res.id,
			type = res.type,
			key = res.key,
			cost = sum
		});
	end
	return costs;
end

-- perf: write a property only when its value actually changes (the final state is identical).
local function SetPropertyIfChanged(obj, key, value)
	if obj:GetProperty(key) ~= value then
		obj:SetProperty(key, value);
	end
end

function RefreshResourceCost (playerId, doReduce)
	local player = Players[playerId];
	if not player:IsMajor() then
		return;
	end
	local cost = GetResourceCost(playerId);
	-- perf: city-center plots fetched once instead of once per strategic resource
	local cityPlots = {};
	for _, city in player:GetCities():Members() do
		local location = city:GetLocation();
		table.insert(cityPlots, Map.GetPlot(location.x, location.y));
	end
	for _, v in ipairs(cost) do
		local amount = player:GetResources():GetResourceAmount(v.id);
		local value = (amount >= v.cost) and 1 or 0;
		SetPropertyIfChanged(player, v.key, value);
		for _, cityPlot in ipairs(cityPlots) do
			SetPropertyIfChanged(cityPlot, v.key, value);
		end
		if doReduce and (amount >= v.cost) and (v.cost > 0) then
			player:GetResources():ChangeResourceAmount(v.id, -v.cost);
		end
	end
end

local sync = false;
function SyncRefreshResourceCost (playerId, doReduce)
	if sync then
		return;
	end
	sync = true;
	local error, msg = pcall(RefreshResourceCost, playerId, doReduce);
	if not error then
		print(msg);
	end
	sync = false;
end

GameEvents.PlayerTurnStartComplete.Add(function (playerId)
	SyncRefreshResourceCost(playerId, false);
end);
GameEvents.PlayerTurnStarted.Add(function (playerId)
	SyncRefreshResourceCost(playerId, true);
end);