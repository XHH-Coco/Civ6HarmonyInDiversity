Utils = ExposedMembers.DLHD.Utils;

-- 专家产出 固定值 (只支持正值)
local SINGLE_DISTRICT_SPECIALIST_YIELD_BONUS_TAG = 'HD_SINGLE_DISTRICT_SPECIALIST_YIELD_BONUS_'; -- 单城某个区域某项产出
local CITY_ALL_SPECIALIST_YIELD_BONUS_TAG = 'HD_CITY_ALL_SPECIALIST_YIELD_BONUS_'; -- 单城所有区域某项产出
local PLAYER_DISTRICTS_SPECIALIST_YIELD_BONUS_TAG = 'HD_PLAYER_DISTRICTS_SPECIALIST_YIELD_BONUS_'; -- 境内某个区域某项产出
local PLAYER_ALL_SPECIALIST_YIELD_BONUS_TAG = 'HD_PLAYER_ALL_SPECIALIST_YIELD_BONUS_'; -- 境内所有区域某项产出
-- 专家产出 百分比
local SINGLE_DISTRICT_SPECIALIST_YIELD_SCALING_FACTOR_TAG = 'HD_SINGLE_DISTRICT_SPECIALIST_YIELD_SCALING_FACTOR_'; -- 单城某个区域某项产出
local PLAYER_DISTRICTS_SPECIALIST_YIELD_SCALING_FACTOR_TAG = 'HD_PLAYER_DISTRICTS_SPECIALIST_YIELD_SCALING_FACTOR_'; -- 境内某个区域某项产出
local PLAYER_ALL_SPECIALIST_YIELD_SCALING_FACTOR_TAG = 'HD_PLAYER_ALL_SPECIALIST_YIELD_SCALING_FACTOR_'; -- 境内所有区域某项产出
local CITY_ALL_SPECIALIST_ALL_YIELD_SCALING_FACTOR_TAG = 'HD_CITY_ALL_SPECIALIST_ALL_YIELD_SCALING_FACTOR';  -- 单城所有区域全部产出
local PLAYER_ALL_SPECIALIST_ALL_YIELD_SCALING_FACTOR_TAG = 'HD_PLAYER_ALL_SPECIALIST_ALL_YIELD_SCALING_FACTOR'; -- 境内所有区域全部产出
-- 专家伟人点 固定值 (只支持正值)
local SINGLE_DISTRICT_SPECIALIST_GPP_BONUS_TAG = 'HD_SINGLE_DISTRICT_SPECIALIST_GPP_BONUS_'; -- 单城某个区域某项伟人点
local PLAYER_DISTRICTS_SPECIALIST_GPP_BONUS_TAG = 'HD_PLAYER_DISTRICTS_SPECIALIST_GPP_BONUS_'; -- 境内某个区域某项伟人点
local PLAYER_ALL_SPECIALIST_GPP_BONUS_TAG = 'HD_PLAYER_ALL_SPECIALIST_GPP_BONUS_'; -- 境内所有区域某项伟人点
-- 专家伟人点 百分比
local SINGLE_DISTRICT_SPECIALIST_GPP_SCALING_FACTOR_TAG = 'HD_SINGLE_DISTRICT_SPECIALIST_GPP_SCALING_FACTOR_'; -- 单城某个区域某项伟人点
local PLAYER_DISTRICTS_SPECIALIST_GPP_SCALING_FACTOR_TAG = 'HD_PLAYER_DISTRICTS_SPECIALIST_GPP_SCALING_FACTOR_'; -- 境内某个区域某项伟人点
local PLAYER_ALL_SPECIALIST_GPP_SCALING_FACTOR_TAG = 'HD_PLAYER_ALL_SPECIALIST_GPP_SCALING_FACTOR_'; -- 境内所有区域某项伟人点
local CITY_ALL_SPECIALIST_ALL_GPP_SCALING_FACTOR_TAG = 'HD_CITY_ALL_SPECIALIST_ALL_GPP_SCALING_FACTOR';  -- 单城所有区域全部伟人点
local PLAYER_ALL_SPECIALIST_ALL_GPP_SCALING_FACTOR_TAG = 'HD_PLAYER_ALL_SPECIALIST_ALL_GPP_SCALING_FACTOR'; -- 境内所有区域全部伟人点
-- 二进制键
local PLOT_BINARY_COMPRESS_YIELD_TAG = 'HD_PLOT_BINARY_COMPRESS_SPECIALIST_YIELD_';
local PLOT_BINARY_COMPRESS_GPP_TAG = 'HD_PLOT_BINARY_COMPRESS_SPECIALIST_GPP_';
-- 数据记录 用于UI界面展示
local CITY_SPECIALIST_YIELDS_RECORD_TAG = 'HD_CITY_SPECIALIST_YIELDS_RECORD';

-- Mod 兼容
-- 原版引擎把手动锁定的专家算两次伟人点，所以表里填一半。
-- 开启“原版bug修复”后每个专家只算一次，HD_BaseGameFix_Adapt.sql 已把表改成完整数值。
local specialistCountFixed = GlobalParameters.BASEGAMEFIX_SPECIALIST_COUNT or 0;
local CITIZEN_GPP_MULTIPLIER = specialistCountFixed == 1 and 1 or 2;

-- Debug 打印信息
local SPECIALIST_YIELDS_DEBUG_PRINT = false;
local function dprint(...)
	if SPECIALIST_YIELDS_DEBUG_PRINT then print(...); end
end

-- ==============================================================================================
-- 缓存区域专家伟人点数据的静态 Map
local Cache_District_GPPMap = {};

-- 获取区域专家信息
function GetDistrictSpecialistData(district)
  if not district then return; end
  if not district:IsComplete() or district:IsPillaged() then return; end

  local plot = Map.GetPlot(district:GetX(), district:GetY());
  if not plot then return; end
  local city = district:GetCity();
  if not city then return; end
  local player = Players[city:GetOwner()];
  if not player then return; end

  local districtType = district:GetType();
  local districtInfo = GameInfo.Districts[districtType];
  if not districtInfo then return; end
  if not districtInfo.CitizenSlots then return; end

  -- DistrictType
  -- DistrictIndex
  -- YieldMap
    -- K: YieldType
    -- V: 
      -- BaseAmount
      -- ExtraAmount
      -- ScalingFactor
  -- GPPMap
    -- K: GreatPersonClassType
    -- V:
      -- BaseAmount
      -- ExtraAmount
      -- ScalingFactor
  -- WorkerAmount
  local data = {
    DistrictType = -1,
    DistrictIndex = 0,
    YieldMap = {},
    GPPMap = {},
    WorkerAmount = 0
  };
  
  -- 获取区域信息
  data.DistrictType = districtInfo.DistrictType;
  data.DistrictIndex = district:GetID();

  -- 检查是否是特色区域
  local rawDistrictType = districtInfo.DistrictType;
  local districtReplacesInfo = GameInfo.DistrictReplaces[districtInfo.DistrictType];
  if districtReplacesInfo then
    rawDistrictType = districtReplacesInfo.ReplacesDistrictType;
  end

  dprint("=======================================");
  dprint("【专家产出】");
  for row in GameInfo.Yields() do
    local yieldData = {};
    -- 获取基础产出/每人
    yieldData.BaseAmount = Utils.GetPlotYield(plot:GetX(), plot:GetY(), row.Index);
    -- 获取额外产出/每人
    local extra1 = city:GetProperty(SINGLE_DISTRICT_SPECIALIST_YIELD_BONUS_TAG .. rawDistrictType .. '_' .. row.YieldType) or 0;
    local extra2 = city:GetProperty(CITY_ALL_SPECIALIST_YIELD_BONUS_TAG .. row.YieldType) or 0;
    local extra3 = player:GetProperty(PLAYER_DISTRICTS_SPECIALIST_YIELD_BONUS_TAG .. rawDistrictType .. '_' .. row.YieldType) or 0;
    local extra4 = player:GetProperty(PLAYER_ALL_SPECIALIST_YIELD_BONUS_TAG .. row.YieldType) or 0;
    yieldData.ExtraAmount = math.max(0, extra1 + extra2 + extra3 + extra4);
    -- 获取百分比
    local scalingFactor1 = city:GetProperty(SINGLE_DISTRICT_SPECIALIST_YIELD_SCALING_FACTOR_TAG .. rawDistrictType .. '_' .. row.YieldType) or 0;
    local scalingFactor2 = player:GetProperty(PLAYER_DISTRICTS_SPECIALIST_YIELD_SCALING_FACTOR_TAG .. rawDistrictType .. '_' .. row.YieldType) or 0;
    local scalingFactor3 = player:GetProperty(PLAYER_ALL_SPECIALIST_YIELD_SCALING_FACTOR_TAG .. row.YieldType) or 0;
    local scalingFactor4 = city:GetProperty(CITY_ALL_SPECIALIST_ALL_YIELD_SCALING_FACTOR_TAG) or 0;
    local scalingFactor5 = player:GetProperty(PLAYER_ALL_SPECIALIST_ALL_YIELD_SCALING_FACTOR_TAG) or 0;
    yieldData.ScalingFactor = math.max(0, 1 + scalingFactor1/100 + scalingFactor2/100 + scalingFactor3/100 + scalingFactor4/100 + scalingFactor5/100);

    data.YieldMap[row.YieldType] = yieldData;

    if yieldData.BaseAmount + yieldData.ExtraAmount ~= 0 then 
      dprint(Locale.Lookup(row.Name) .. ":");
      dprint("BaseAmount: " .. yieldData.BaseAmount);
      dprint("ExtraAmount: " .. yieldData.ExtraAmount);
      dprint("ScalingFactor: " .. yieldData.ScalingFactor);
    end
  end

  dprint("=======================================");
  dprint("【专家伟人点】");
  -- 获取基础伟人点/每人
  local GPPMap = Cache_District_GPPMap[districtInfo.DistrictType];
  if not GPPMap then
    GPPMap = {};
    for row in GameInfo.District_CitizenGreatPersonPoints() do
      if row.DistrictType == districtInfo.DistrictType then
        GPPMap[row.GreatPersonClassType] = {BaseAmount = row.PointsPerTurn * CITIZEN_GPP_MULTIPLIER};
      end
    end
    Cache_District_GPPMap[districtInfo.DistrictType] = GPPMap;
  end
  data.GPPMap = GPPMap;

  for row in GameInfo.GreatPersonClasses() do
    local GPPData = data.GPPMap[row.GreatPersonClassType] or {BaseAmount = 0};
    -- 获取额外伟人点/每人
    local extra1 = city:GetProperty(SINGLE_DISTRICT_SPECIALIST_GPP_BONUS_TAG .. rawDistrictType .. '_' .. row.GreatPersonClassType) or 0;
    local extra2 = player:GetProperty(PLAYER_DISTRICTS_SPECIALIST_GPP_BONUS_TAG .. rawDistrictType .. '_' .. row.GreatPersonClassType) or 0;
    local extra3 = player:GetProperty(PLAYER_ALL_SPECIALIST_GPP_BONUS_TAG .. row.GreatPersonClassType) or 0;
    GPPData.ExtraAmount = math.max(0, extra1 + extra2 + extra3);
    -- 获取百分比
    local scalingFactor1 = city:GetProperty(SINGLE_DISTRICT_SPECIALIST_GPP_SCALING_FACTOR_TAG .. rawDistrictType .. '_' .. row.GreatPersonClassType) or 0;
    local scalingFactor2 = player:GetProperty(PLAYER_DISTRICTS_SPECIALIST_GPP_SCALING_FACTOR_TAG .. rawDistrictType .. '_' .. row.GreatPersonClassType) or 0;
    local scalingFactor3 = player:GetProperty(PLAYER_ALL_SPECIALIST_GPP_SCALING_FACTOR_TAG .. row.GreatPersonClassType) or 0;
    local scalingFactor4 = city:GetProperty(CITY_ALL_SPECIALIST_ALL_GPP_SCALING_FACTOR_TAG) or 0;
    local scalingFactor5 = player:GetProperty(PLAYER_ALL_SPECIALIST_ALL_GPP_SCALING_FACTOR_TAG) or 0;
    GPPData.ScalingFactor = math.max(0, 1 + scalingFactor1/100 + scalingFactor2/100 + scalingFactor3/100 + scalingFactor4/100 + scalingFactor5/100);

    data.GPPMap[row.GreatPersonClassType] = GPPData;

    if GPPData.BaseAmount + GPPData.ExtraAmount > 0  then
      dprint(Locale.Lookup(row.Name) .. ":");
      dprint("BaseAmount: " .. GPPData.BaseAmount);
      dprint("ExtraAmount: " .. GPPData.ExtraAmount);
      dprint("ScalingFactor: " .. GPPData.ScalingFactor);
    end
  end

  -- 获取专家数量
  data.WorkerAmount = plot:GetWorkerCount();

  dprint("=======================================");
  dprint("专家数量: " .. data.WorkerAmount);

  return data;
end

-- 根据单元格坐标获取
function GetDistrictSpecialistDataByPlotXY(x, y)
  local district = CityManager.GetDistrictAt(x, y);
  return GetDistrictSpecialistData(district);
end
Utils.GetDistrictSpecialistDataByPlotXY = GetDistrictSpecialistDataByPlotXY;

-- 刷新城市专家产出
function RefreshCitySpecialistData(playerId, cityId)
  local player = Players[playerId];
  if not player then return; end

  local city = CityManager.GetCity(playerId, cityId);
  if not city then return; end

  local plot = Map.GetPlot(city:GetX(), city:GetY());
  if not plot then return; end

  local totalData = {
    Yields = {},
    GPPs = {}
  };

  local cityData = {};

  local districtsNum = city:GetDistricts():GetNumDistricts();
  for index = 0, districtsNum - 1 do
    local district = city:GetDistricts():GetDistrictByIndex(index);
    local data = GetDistrictSpecialistData(district);
    if data then
      table.insert(cityData, data);
      -- 计算专家产出
      for YieldType, YieldData in pairs(data.YieldMap) do
        local amount = totalData.Yields[YieldType] or 0;
        amount = amount + ((YieldData.BaseAmount + YieldData.ExtraAmount) * YieldData.ScalingFactor - YieldData.BaseAmount) * data.WorkerAmount;
        totalData.Yields[YieldType] = amount;
      end
      -- 计算专家伟人点
      for GreatPersonClassType, GPPData in pairs(data.GPPMap) do
        local amount = totalData.GPPs[GreatPersonClassType] or 0;
        amount = amount + ((GPPData.BaseAmount + GPPData.ExtraAmount) * GPPData.ScalingFactor - GPPData.BaseAmount) * data.WorkerAmount;
        totalData.GPPs[GreatPersonClassType] = amount;
      end
    end
  end

  -- 记录城市数据 用于UI界面展示
  city:SetProperty(CITY_SPECIALIST_YIELDS_RECORD_TAG, cityData);

  dprint("=======================================");
  dprint(Locale.Lookup(city:GetName()) .. " 专家额外产出：");
  for YieldType, Amount in pairs(totalData.Yields) do
    if YieldType == 'YIELD_GOLD' then
      -- 目前只有金币支持负值
      if Amount < 0 then
        Utils.BinaryCompress(0, plot, PLOT_BINARY_COMPRESS_YIELD_TAG .. 'YIELD_GOLD');
        Utils.BinaryCompress(-math.ceil(Amount), plot, PLOT_BINARY_COMPRESS_YIELD_TAG .. 'NEGA_YIELD_GOLD');
      else
        Utils.BinaryCompress(math.ceil(Amount), plot, PLOT_BINARY_COMPRESS_YIELD_TAG .. 'YIELD_GOLD');
        Utils.BinaryCompress(0, plot, PLOT_BINARY_COMPRESS_YIELD_TAG .. 'NEGA_YIELD_GOLD');
      end
    else
      local adj_amount = math.max(0, Amount);
      Utils.BinaryCompress(math.ceil(adj_amount), plot, PLOT_BINARY_COMPRESS_YIELD_TAG .. YieldType);
    end

    dprint(math.ceil(Amount) .. ' ' .. Locale.Lookup('LOC_' .. YieldType .. '_NAME'));
  end
  dprint("=======================================");
  dprint(Locale.Lookup(city:GetName()) .. " 专家额外伟人点：");
  for GreatPersonClassType, Amount in pairs(totalData.GPPs) do
    local adj_amount = math.max(0, Amount);
    Utils.BinaryCompress(math.ceil(adj_amount), plot, PLOT_BINARY_COMPRESS_GPP_TAG .. GreatPersonClassType);
    dprint(math.ceil(Amount) .. ' ' .. Locale.Lookup('LOC_' .. GreatPersonClassType .. '_NAME'));
  end
end

local pendingRefresh = {};
function RefreshSpecialistDataIfPending(playerId)
	if (pendingRefresh[playerId] == nil) or (pendingRefresh[playerId] == 1) then
    local player = Players[playerId];
    if not player then return; end
    if not player:IsMajor() then return; end

    for _, city in player:GetCities():Members() do
      RefreshCitySpecialistData(playerId, city:GetID());
    end
		pendingRefresh[playerId] = 0;
	end
end

-- 城市界面按钮点击
function CityButtonRefreshSpecialistData(playerId, param)
  local cityId = param.CityId;
  if cityId then
    RefreshCitySpecialistData(playerId, cityId);
  end
end

-- 刷新数据事件
function Initialize ()
  -- 切换城市
  -- Events.CitySelectionChanged.Add(RefreshSpecialistDataIfPending);
  -- 区域完成建造
  -- GameEvents.OnDistrictConstructed.Add(function (playerId, districtId, x, y)
  --   local district = CityManager.GetDistrictAt(x, y);
  --   if not district then return; end
	--   local city = district:GetCity();
  --   if not city then return; end

	-- 	RefreshCitySpecialistData(playerId, city:GetID());
	-- end);
  
  -- 城市界面按钮点击
  GameEvents.HD_RefreshSpecialistYieldsProperty.Add(CityButtonRefreshSpecialistData);

  -- 过回合
	GameEvents.PlayerTurnStarted.Add(RefreshSpecialistDataIfPending);
  GameEvents.OnPlayerTurnEnded.Add(RefreshSpecialistDataIfPending);

  -- 区域/建筑/城市
	GameEvents.BuildingConstructed.Add(function (playerId, cityId, buildingId, plotId, bOriginalConstruction)
		pendingRefresh[playerId] = 1;
	end);
	GameEvents.BuildingPillageStateChanged.Add(function (playerId, cityId, buildingId, pillageState)
		pendingRefresh[playerId] = 1;
	end);
	GameEvents.OnDistrictConstructed.Add(function (playerId, districtId, x, y)
		pendingRefresh[playerId] = 1;
	end);
	Events.DistrictRemovedFromMap.Add(function (playerId, districtId, cityId, x, y, districtType)
		pendingRefresh[playerId] = 1;
	end);
	-- Events.CityAddedToMap.Add(function (playerId, cityId, x, y)
	-- 	pendingRefresh[playerId] = 1;
	-- end);

  -- 工作人口改变
  Events.CityWorkerChanged.Add(function (playerId, cityId, x, y)
		pendingRefresh[playerId] = 1;
	end);

	-- Events.GovernorEstablished.Add(function (cityOwner, cityId, governorOwner, governorId)
	-- 	pendingRefresh[governorOwner] = 1;
	-- end);
	-- Events.GovernorPromoted.Add(function (playerId, governorId, promotionId)
	-- 	pendingRefresh[playerId] = 1;
	-- end);
	-- Events.GovernorChanged.Add(function (playerId, governorId)
	-- 	pendingRefresh[playerId] = 1;
	-- end);
	-- Events.GovernmentPolicyChanged.Add(function (playerId, policyId)
	-- 	pendingRefresh[playerId] = 1;
	-- end);
	-- Events.UnitGreatPersonActivated.Add(function (playerId, unitId, greatPersonClassId, greatPersonIndividualId)
	-- 	pendingRefresh[playerId] = 1;
	-- end);
	-- Events.InfluenceGiven.Add(function (citystateId, playerId)
	-- 	pendingRefresh[playerId] = 1;
	-- end);
	-- Events.PlayerResourceChanged.Add(function (playerId, resourceId)
	-- 	pendingRefresh[playerId] = 1;
	-- end);
	-- Events.ImprovementAddedToMap.Add(function (x, y, improvementId, playerId)
	-- 	pendingRefresh[playerId] = 1;
	-- end);
	-- Events.ImprovementRemovedFromMap.Add(function (x, y, playerId)
	-- 	if playerId ~= nil and playerId ~= -1 then
	-- 		pendingRefresh[playerId] = 1;
	-- 	end
	-- end);
	-- Events.ResearchCompleted.Add(function (playerId, techId)
	-- 	pendingRefresh[playerId] = 1;
	-- end);
	-- Events.CivicCompleted.Add(function (playerId, civicId)
	-- 	pendingRefresh[playerId] = 1;
	-- end);

	-- GameEvents.HD_RefreshPlayerResourceDetectIfPending.Add(function (playerId)
	-- 	pendingRefresh[playerId] = 1;
	-- end);
end

Events.LoadGameViewStateDone.Add(Initialize);