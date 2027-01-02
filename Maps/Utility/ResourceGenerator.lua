------------------------------------------------------------------------------
--	FILE:               ResourceGenerator.lua
--	ORIGNIAL AUTHOR:    Ed Beach
--	PURPOSE:            Default method for resource placement
------------------------------------------------------------------------------
--	Copyright (c) 2014 Firaxis Games, Inc. All rights reserved.
------------------------------------------------------------------------------

include "MapEnums"
include "MapUtilities"
include "OceanUtilities"

------------------------------------------------------------------------------
ResourceGenerator = {};
------------------------------------------------------------------------------
function ResourceGenerator.Create(args)

	print ("In ResourceGenerator.Create()");
	print ("    Placing resources");

	-- create instance data
	local instance = {
			
		-- methods
		__InitResourceData		= ResourceGenerator.__InitResourceData,
		__FindValidLocs			= ResourceGenerator.__FindValidLocs,
		__GetLuxuryResources	= ResourceGenerator.__GetLuxuryResources,
		__PrepareContinentsData	= ResourceGenerator.__PrepareContinentsData, -- HD
		__ValidLuxuryPlots		= ResourceGenerator.__ValidLuxuryPlots,
		__PlaceLuxuryResources		= ResourceGenerator.__PlaceLuxuryResources,
		__ScoreLuxuryPlots			= ResourceGenerator.__ScoreLuxuryPlots,
		__GetWaterLuxuryResources			= ResourceGenerator.__GetWaterLuxuryResources,
		__PickWeighted				= ResourceGenerator.__PickWeighted, -- HD
		__PlaceSeaLuxuries			= ResourceGenerator.__PlaceSeaLuxuries, -- HD
		__SeaLuxurySpacing			= ResourceGenerator.__SeaLuxurySpacing, -- HD
		__GetStrategicResources	= ResourceGenerator.__GetStrategicResources,
		__ValidStrategicPlots		= ResourceGenerator.__ValidStrategicPlots,
		__ScoreStrategicPlots			= ResourceGenerator.__ScoreStrategicPlots,
		__PlaceStrategicResources		= ResourceGenerator.__PlaceStrategicResources,
		__GetWaterStrategicResources	= ResourceGenerator.__GetWaterStrategicResources,
		__SetWaterStrategic			= ResourceGenerator.__SetWaterStrategic,
		__PlaceWaterStrategic			= ResourceGenerator.__PlaceWaterStrategic,
		__GetOtherResources		= ResourceGenerator.__GetOtherResources,
		__PlaceOtherResources		= ResourceGenerator.__PlaceOtherResources,
		__GetWaterOtherResources		= ResourceGenerator.__GetWaterOtherResources,
		__PlaceWaterOtherResources		= ResourceGenerator.__PlaceWaterOtherResources,
		__RemoveOtherDuplicateResources		= ResourceGenerator.__RemoveOtherDuplicateResources,
		__RemoveDuplicateResources		= ResourceGenerator.__RemoveDuplicateResources,
		__CheckResources		= ResourceGenerator.__CheckResources,
		__ScorePlots			= ResourceGenerator.__ScorePlots,
		__ScoreWaterPlots			= ResourceGenerator.__ScoreWaterPlots,
		__PlaceOtherResourcesPooled	= ResourceGenerator.__PlaceOtherResourcesPooled, -- HD 加成资源池
		__BonusPoolWeights			= ResourceGenerator.__BonusPoolWeights, -- HD 加成资源池
		__BonusPoolMultiplier		= ResourceGenerator.__BonusPoolMultiplier, -- HD 加成资源池

		-- data
		iWaterLux = args.iWaterLux or 3;
		iWaterBonus = args.iWaterBonus or 1.25;
		iLuxuriesPerRegion = args.LuxuriesPerRegion or 4;
		resources = args.resources;

		iExtraBonusGroupOne = args.ExtraBonusGroupOne or {};
		iExtraBonusGroupTwo = args.ExtraBonusGroupTwo or {};
		iFewerBonusGroupOne = args.FewerBonusGroupOne or {};
		iFewerBonusGroupTwo = args.FewerBonusGroupTwo or {};
		iExtraBonusGroupOneMultiply = args.ExtraBonusGroupOneMultiply or 1;
		iExtraBonusGroupTwoMultiply = args.ExtraBonusGroupTwoMultiply or 1;
		iFewerBonusGroupOneMultiply = args.FewerBonusGroupOneMultiply or 1;
		iFewerBonusGroupTwoMultiply = args.FewerBonusGroupTwoMultiply or 1;

		iExtraLuxuries = args.ExtraLuxuries or {};
		--iHorsesAndIronMultiply = args.HorsesAndIronMultiply or 1;
		iHorsesMultiply = args.HorsesMultiply or 1;--调整马资源丰度
		iIronMultiply = args.IronMultiply or 1;--调整铁资源丰度
		iNiterMultiply = args.NiterMultiply or 1;--调整硝石资源丰度
		iCoalMultiply = args.CoalMultiply or 1;--调整煤炭资源丰度
		iOilMultiply = args.OilMultiply or 1;--调整石油资源丰度
		iAluminumMultiply = args.AluminumMultiply or 1;--调整铝资源丰度
		


		uiStartConfig = args.START_CONFIG or 2,

		iResourcesInDB      = 0;
		iNumContinents		= 0;
		iTotalValidPlots    = 0;
		iWaterPlots = 0;
		iFrequencyTotal     = 0;
		iFrequencyTotalWater     = 0;
		iFrequencyStrategicTotal     = 0;
		iFrequencyStrategicTotalWater    = 0;
		iTargetPercentage   = 30;
		iStandardPercentage = 30;
		iLuxuryPercentage   = 19.33;
		iStrategicPercentage   = 21.7;
		iOccurencesPerFrequency = 0;
		iNumWaterLuxuries = 0;
		iNumWaterStrategics = 0;
		bOdd = false;
		eResourceType		= {},
		eResourceClassType	= {},
		iFrequency          = {},
		iSeaFrequency          = {},
		aLuxuryType		= {},
		aLuxuryTypeCoast		= {},
		aStrategicType		= {},
		aOtherType		= {},
		aOtherTypeWater		= {},
		aStrategicTypeCoast = {},
		aIndex = {},
		aaPossibleLuxLocs		= {},
		aaPossibleStratLocs		= {},
		aaPossibleLocs		= {},
		aaPossibleWaterLocs		= {},
		aResourcePlacementOrderStrategic = {},
		aResourcePlacementOrder = {},
		aWaterResourcePlacementOrder = {},
		aPeakEra = {},
	};

	-- HD：海藻森林。地貌到这里已经定稿，资源还没放
	HD_AddKelpForests();

	-- initialize instance data
	instance:__InitResourceData()
	
	-- Chooses and then places the land luxury resources
	instance:__GetLuxuryResources()

	-- Chooses and then places the water luxury resources
	instance:__GetWaterLuxuryResources()

	-- Chooses and then places the land strategic resources
	instance:__GetStrategicResources()

	-- Chooses and then places the water strategic resources
	instance:__GetWaterStrategicResources()

	-- Chooses and then places the other resources [other is now only bonus, but later could be resource types added through mods]
	instance:__GetOtherResources()

	-- Chooses and then places the water other resources [other is now only bonus, but later could be resource types added through mods]
	instance:__GetWaterOtherResources()

	-- Removes too many adjacent other resources.
	instance:__RemoveOtherDuplicateResources()

	return instance;
end
------------------------------------------------------------------------------
function ResourceGenerator:__InitResourceData()

	self.iResourcesInDB = 0;
	if (GameInfo.Maps[Map.GetMapSize()] ~= nil) then
		self.iLuxuriesThisSizeMap = GameInfo.Maps[Map.GetMapSize()].DefaultPlayers * 2;
	else
		self.iLuxuriesThisSizeMap = 12; -- Default size for Small map
	end

	-- Get resource value setting input by user.
	if self.resources == 1 then
			self.resources = -15;
	elseif self.resources == 3 then
			self.resources = 30;
	elseif self.resources == 4 then
		self.resources = TerrainBuilder.GetRandomNumber(45, "Random Resources - Lua") - 15;		--丰富
	else 
		self.resources = 0;
	end

	self.iTargetPercentage = self.iTargetPercentage + self.resources;


	for row in GameInfo.Resources() do
		self.eResourceType[self.iResourcesInDB] = row.Hash;
		self.aIndex[self.iResourcesInDB] = row.Index;
		self.eResourceClassType[self.iResourcesInDB] = row.ResourceClassType;
		self.aaPossibleLocs[self.iResourcesInDB] = {};
		self.aaPossibleWaterLocs[self.iResourcesInDB] = {};
		self.aaPossibleLuxLocs[self.iResourcesInDB] = {};
		self.aaPossibleStratLocs[self.iResourcesInDB] = {};
		self.iFrequency[self.iResourcesInDB] = row.Frequency;
		self.iSeaFrequency[self.iResourcesInDB] = row.SeaFrequency;
		self.aPeakEra[self.iResourcesInDB] = row.PeakEra;
		self.iResourcesInDB = self.iResourcesInDB + 1;
	end
end

------------------------------------------------------------------------------
-- HD rewrite begin
-- iAvailableLuxuries: 资源库里实际可用的陆地奢侈种类数，用来给 totalLuxuries 封顶
function ResourceGenerator:__PrepareContinentsData(iAvailableLuxuries)
	local continentsInUse = Map.GetContinentsInUse()
	self.continentInfo = {}
	local totalPlots = 0
	------------------------------------------
	-- 大陆数达到 12 时除数为 0，先夹住避免 inf / 负数
	local iDivisor = math.max(12 - #continentsInUse, 1)
	local totalLuxuries = #continentsInUse * self.iLuxuriesPerRegion + math.floor(self.iTargetPercentage/iDivisor) - 2	--提高奢侈种类，会导致部分地图反而变差
	--local totalLuxuries = #continentsInUse * self.iLuxuriesPerRegion + 1  --v1.4少量增加奢侈种类

	-- 奢侈种类不能超过资源库里实际有的数量，否则后面 aLuxuryIds[cur_index + j] 会取到 nil，
	-- 把 nil 传给 ResourceBuilder.CanHaveResource 会直接崩游戏。
	-- 只开本体（25 种陆地奢侈）时，巨大地图 6 块大陆 + 标准资源就会算出 27，必然越界。
	if iAvailableLuxuries ~= nil and totalLuxuries > iAvailableLuxuries then
		print('HD: totalLuxuries ' .. totalLuxuries .. ' 超过可用奢侈种类 ' .. iAvailableLuxuries .. '，已封顶')
		totalLuxuries = iAvailableLuxuries
	end
	if totalLuxuries < 1 then
		totalLuxuries = 1
	end
	------------------------------------------
	-- print('total luxuries', totalLuxuries)
	for _, eContinent in ipairs(continentsInUse) do 
		plots = Map.GetContinentPlots(eContinent)
		local iNumPlots = #plots
		local info = {plots=plots, num=iNumPlots, id=eContinent} 
		totalPlots = totalPlots + iNumPlots
		table.insert(self.continentInfo, info)
	end
	-- Get num luxuries for each continent according to the size of the continent
	local remainsAmount = totalLuxuries
	for _, cont in ipairs(self.continentInfo) do
		cont.plotsRatio = cont.num / totalPlots
		local requiredAmount = totalLuxuries * cont.plotsRatio
		cont.numLuxuries = math.floor(requiredAmount)
		cont.reminder = requiredAmount - cont.numLuxuries
		remainsAmount = remainsAmount - cont.numLuxuries
		-- print(cont.id, cont.numLuxuries)
	end
	-- assign the remains, first to the ones with larger reminder
	if remainsAmount > 0 then
		local tmp = {}
		for i, cont in ipairs(self.continentInfo) do
			table.insert(tmp, {score=cont.reminder, id=i})
		end
		table.sort(tmp, function(a, b) return a.score > b.score; end)
		for i = 1, remainsAmount do
			self.continentInfo[tmp[i].id].numLuxuries = self.continentInfo[tmp[i].id].numLuxuries + 1
		end
	end
	print('HD: continent resources')
	for _, cont in ipairs(self.continentInfo) do
		print('id', cont.id, 'assign amount', cont.numLuxuries, 'plots', cont.num, 'ratio', cont.plotsRatio)
	end
end

------------------------------------------------------------------------------
function ResourceGenerator:__GetLuxuryResources()
	self.aLuxuryIds = {}
	-- Find the Luxury Resources
	-- 寻找奢侈并创建一个奢侈资源id表格
		-- self.iResourcesInDB 表示资源数据库中资源的总数。循环从 0 到 self.iResourcesInDB - 1，逐个检查每个资源。
	for row = 0, self.iResourcesInDB - 1 do
		if (self.eResourceClassType[row] == "RESOURCECLASS_LUXURY" and self.iFrequency[row] > 0) then
			table.insert(self.aLuxuryIds, row)
		end
	end

	-- 打乱奢侈
		-- 对self.aLuxuryIds 表中的元素进行随机打乱（洗牌），并将打乱后的结果重新赋值给 self.aLuxuryIds。
	self.aLuxuryIds = GetShuffledCopyOfTable(self.aLuxuryIds)
	self.iExtraLuxuries = GetShuffledCopyOfTable(self.iExtraLuxuries)

	-- 必须先建好奢侈资源池，再按池子大小决定每块大陆分几种
	self:__PrepareContinentsData(#self.aLuxuryIds);

	-- 初始化和遍历大陆
	local cur_index = 0;
	for i, cont in ipairs(self.continentInfo) do
	
	-- 确定奢侈资源数量
		local num = cont.numLuxuries
		-- 兜底：不管上面怎么分配，都不能取超过资源池剩余的种类数
		if num > #self.aLuxuryIds - cur_index then
			num = #self.aLuxuryIds - cur_index
		end
		if num < 0 then num = 0 end
		cont.numLuxuries = num	-- __PlaceLuxuryResources 用它当除数，必须同步

	-- 准备奢侈资源列表
		local luxuries = {};

	-- 检查可放置地块
		for j = 1, num do
			local lux = self.aLuxuryIds[cur_index + j];
			local numPossiblePlots = 0;
			for i, plot in ipairs(cont.plots) do
				local pPlot = Map.GetPlotByIndex(plot)
				if (pPlot~=nil and pPlot:IsWater() == false) then
					if (ResourceBuilder.CanHaveResource(pPlot, lux)) then
						if (self:__CheckResources(pPlot, lux)) then
							numPossiblePlots = numPossiblePlots + 1;
						end
					end
				end
			end
	
		-- 存储奢侈资源和得分
			table.insert(luxuries, {luxIndex = self.aLuxuryIds[cur_index + j], score = - numPossiblePlots});
		end

	-- 排序奢侈资源
		-- place luxuries with high requirements first
		-- 根据得分对奢侈资源进行排序，得分越高的资源会优先考虑放置（即可用地块越少的资源会优先）。
		table.sort(luxuries, function(a, b) return a.score > b.score; end);

	-- 放置奢侈资源
		local extra = 0;
		for j = 1, num do
			local remains = self:__PlaceLuxuryResources(luxuries[j].luxIndex, i, extra);
			if j < num then
				extra = math.floor(extra + remains / (num - j));
			end
		end

	-- 处理额外奢侈资源
		local maxExtraLuxuries = 2  -- 设置最大放置的额外奢侈资源数量
		local extraCount = 0        -- 记录已放置的额外奢侈资源数量

		for k,iResourceTypeHD in ipairs(self.iExtraLuxuries) do

			if extraCount >= maxExtraLuxuries then
				break  -- 达到最大数量后退出循环
			end

			local extraluxIndex = 0;
			for row = 0, self.iResourcesInDB - 1 do
				if (self.eResourceClassType[row] == "RESOURCECLASS_LUXURY" and self.iFrequency[row] > 0) then
					if(GameInfo.Resources[row].ResourceType == iResourceTypeHD) then
						extraluxIndex = row;
					end
				end
			end

			for j = 1, num do
				if GameInfo.Resources[luxuries[j].luxIndex].ResourceType == iResourceTypeHD then

				elseif j == num and extraluxIndex ~= 0 then
					remains = self:__PlaceLuxuryResources(extraluxIndex, i, extra);
					extra = math.floor(extra + remains);
					extraCount = extraCount + 1  -- 增加已放置的数量
            		if extraCount >= maxExtraLuxuries then
                		break  -- 达到最大数量后退出内层循环
					end
				end
			end
		end

	-- 更新当前大陆索引
		cur_index = cur_index + num;

	end
end

-- ------------------------------------------------------------------------------
function ResourceGenerator:__PlaceLuxuryResources(chosenLuxID, continentID, extra)
	local cont = self.continentInfo[continentID]
	local possiblePlots = {};
	local numToPlace = self.iTargetPercentage / 100 * cont.num * self.iLuxuryPercentage / 100 / cont.numLuxuries + extra;
	for i, plot in ipairs(cont.plots) do
		local pPlot = Map.GetPlotByIndex(plot)
		if (pPlot~=nil and pPlot:IsWater() == false) then
			if (ResourceBuilder.CanHaveResource(pPlot, self.eResourceType[chosenLuxID])) then
				if (self:__CheckResources(pPlot, self.eResourceType[chosenLuxID])) then
					local score = 500
					local adjResources = ResourceBuilder.GetAdjacentResourceCount(pPlot)
					score = score / ((adjResources + 1) * 3.75)
					score = score + TerrainBuilder.GetRandomNumber(200, "Resource Placement Score Adjust") -- origin: 100
					if adjResources <= 1 then
						table.insert(possiblePlots, {plotID=plot, score=score})
					end
				end
			end
		end
	end
	table.sort(possiblePlots, function(a, b) return a.score > b.score; end)
	local numPossiblePlots = #possiblePlots
	local placed = 0;
	for i = 1, numPossiblePlots do
		local pPlot = Map.GetPlotByIndex(possiblePlots[i].plotID);
		if ResourceBuilder.GetAdjacentResourceCount(pPlot) <= 0 then
			ResourceBuilder.SetResourceType(pPlot, self.eResourceType[chosenLuxID], 1);
			placed = placed + 1;
			-- if(GameInfo.Resources[chosenLuxID].ResourceType == "RESOURCE_P0K_PENGUINS") then
			-- 	placed = placed - 0.6;
			-- end
		end
		if placed >= numToPlace or (placed >= (21 + #Map.GetContinentsInUse())) then		--防止丰富单个奢侈过多	注：也不能太少
			break;
		end
	end
	return numToPlace - placed;
end
-- HD rewrite end

-- ------------------------------------------------------------------------------
-- function ResourceGenerator:__GetLuxuryResources()
-- 	local continentsInUse = Map.GetContinentsInUse();	
-- 	self.aLuxuryType = {};
-- 	local max = self.iLuxuriesPerRegion;

-- 	-- Find the Luxury Resources
-- 	for row = 0, self.iResourcesInDB do
-- 		local index = self.aIndex[row]
-- 		if (self.eResourceClassType[row] == "RESOURCECLASS_LUXURY" and self.iFrequency[index] > 0) then
-- 			table.insert(self.aLuxuryType, index);
-- 		end
-- 	end
	
-- 	-- Shuffle the table
-- 	self.aLuxuryType = GetShuffledCopyOfTable(self.aLuxuryType);

-- 	for _, eContinent in ipairs(continentsInUse) do 

-- 		--print ("Retrieved plots for continent: " .. tostring(eContinent));

-- 		self:__ValidLuxuryPlots(eContinent);

-- 		-- next find the valid plots for each of the luxuries
-- 		local failed = 0;
-- 		local iI = 1;
-- 		local index = 1;
-- 		while max >= iI and failed < 2 do 
-- 			local eChosenLux = self.aLuxuryType[self.aIndex[index]];
-- 			local isValid = false;
-- 			if (eChosenLux ~= nil) then
-- 				isValid = true;
-- 			end
			
-- 			if (isValid == true and #self.aLuxuryType > 0) then
-- 				table.remove(self.aLuxuryType,index);
-- 				self:__PlaceLuxuryResources(eChosenLux, eContinent);

-- 				index = index + 1;
-- 				iI = iI + 1;
-- 				failed = 0;
-- 			end

-- 			if index > #self.aLuxuryType then
-- 				index = 1;
-- 				failed = failed + 1;
-- 			elseif (isValid == false) then
-- 				failed = failed + 1;
-- 			end
-- 		end
-- 	end
-- end

-- ------------------------------------------------------------------------------
-- function ResourceGenerator:__ValidLuxuryPlots(eContinent)
-- 	-- go through each plot on the continent and put the luxuries	
-- 	local iSize = #self.aLuxuryType;
-- 	local iBaseScore = 1;
-- 	self.iTotalValidPlots = 0;

-- 	plots = Map.GetContinentPlots(eContinent);
-- 	local iNumPlots = #plots;
	
-- 	for i, plot in ipairs(plots) do

-- 		local bCanHaveSomeResource = false;
-- 		local pPlot = Map.GetPlotByIndex(plot);

-- 		if(pPlot~=nil and pPlot:IsWater() == false) then

-- 			-- See which resources can appear here
-- 			for iI = 1, iSize do
-- 				local bIce = false;

-- 				if(IsAdjacentToIce(pPlot:GetX(), pPlot:GetY()) == true) then
-- 					bIce = true;
-- 				end
			
-- 				if (ResourceBuilder.CanHaveResource(pPlot, self.eResourceType[self.aLuxuryType[iI]]) and bIce == false) then
-- 					row = {};
-- 					row.MapIndex = plot;
-- 					row.Score = iBaseScore;

-- 					table.insert (self.aaPossibleLuxLocs[self.aLuxuryType[iI]], row);
-- 					bCanHaveSomeResource = true;
-- 				end
-- 			end


-- 			if (bCanHaveSomeResource == true) then
-- 				self.iTotalValidPlots = self.iTotalValidPlots + 1;
-- 			end

-- 		end

-- 		-- Compute how many of each resource to place
-- 	end
	
-- 	--This is a fix to make land heavy maps have a more equal amount of luxuries to other maps. Unless it is a legendary start.
-- 	if(self.iWaterLux == 1 and self.uiStartConfig ~= 3) then
-- 		iNumPlots = iNumPlots / 2;
-- 	end
	
-- 	self.iOccurencesPerFrequency = self.iTargetPercentage / 100 * iNumPlots * self.iLuxuryPercentage / 100 / self.iLuxuriesPerRegion;
-- end

-- ------------------------------------------------------------------------------
-- function ResourceGenerator:__PlaceLuxuryResources(eChosenLux, eContinent)
-- 	-- Go through continent placing the chosen luxuries
	
-- 	plots = Map.GetContinentPlots(eContinent);
-- 	--print ("Occurrences per frequency: " .. tostring(self.iOccurencesPerFrequency));
-- 	--print("Resource: ", eChosenLux);

-- 	local iTotalPlaced = 0;

-- 	-- Compute how many to place
-- 	local iNumToPlace = 1;
-- 	if(self.iOccurencesPerFrequency > 1) then
-- 		iNumToPlace = self.iOccurencesPerFrequency;
-- 	end

-- 	-- Score possible locations
-- 	self:__ScoreLuxuryPlots(eChosenLux, eContinent);

-- 	-- Sort and take best score
-- 	table.sort (self.aaPossibleLuxLocs[eChosenLux], function(a, b) return a.Score > b.Score; end);

-- 	for iI = 1, iNumToPlace do
-- 			if (iI <= #self.aaPossibleLuxLocs[eChosenLux]) then
-- 				local iMapIndex = self.aaPossibleLuxLocs[eChosenLux][iI].MapIndex;
-- 				local iScore = self.aaPossibleLuxLocs[eChosenLux][iI].Score;

-- 				-- Place at this location
-- 				local pPlot = Map.GetPlotByIndex(iMapIndex);
-- 				ResourceBuilder.SetResourceType(pPlot, self.eResourceType[eChosenLux], 1);
-- 			iTotalPlaced = iTotalPlaced + 1;
-- 			--print ("   Placed at (" .. tostring(pPlot:GetX()) .. ", " .. tostring(pPlot:GetY()) .. ") with score of " .. tostring(iScore));
-- 		end
-- 	end
-- end

-- ------------------------------------------------------------------------------
-- function ResourceGenerator:__ScoreLuxuryPlots(iResourceIndex, eContinent)
-- 	-- Clear all earlier entries (some might not be valid if resources have been placed
-- 	for k, v in pairs(self.aaPossibleLuxLocs[iResourceIndex]) do
-- 		self.aaPossibleLuxLocs[iResourceIndex][k] = nil;
-- 	end

-- 	plots = Map.GetContinentPlots(eContinent);
-- 	for i, plot in ipairs(plots) do
-- 		local pPlot = Map.GetPlotByIndex(plot);
-- 		local bIce = false;
		
-- 		if(IsAdjacentToIce(pPlot:GetX(), pPlot:GetY()) == true) then
-- 			bIce = true;
-- 		end

-- 		if (ResourceBuilder.CanHaveResource(pPlot, self.eResourceType[iResourceIndex]) and bIce == false) then
-- 			row = {};
-- 			row.MapIndex = plot;
-- 			row.Score = 500;
-- 			row.Score = row.Score / ((ResourceBuilder.GetAdjacentResourceCount(pPlot) + 1) * 3.75);
-- 			row.Score = row.Score + TerrainBuilder.GetRandomNumber(100, "Resource Placement Score Adjust");
			
-- 			if(ResourceBuilder.GetAdjacentResourceCount(pPlot) <= 1 or #self.aaPossibleLuxLocs == 0) then
-- 					table.insert (self.aaPossibleLuxLocs[iResourceIndex], row);
-- 			end
-- 		end
-- 	end
-- end

------------------------------------------------------------------------------
-- HD 海洋奢侈 begin
--
-- 海洋奢侈按海域（游戏里显示的海名）分布：每片海有自己的几种奢侈，优先用别的海还没用过的种类，
-- 同一片海里同种成组出现。海域怎么划分见 OceanUtilities.lua 的 HD_GetSeaRegions。
HD_SEA_LUXURIES = {
	-- 一片海的奢侈数量 = 底数 + 近岸格（TERRAIN_COAST，不挨着冰）* 密度，再按资源丰度设置增减。
	-- 近岸格不到 MinCoast 的小海没有底数；湖泊只算密度。数值按改动前各地图的实际数量拟合，总量大致不变
	PerSea = 0.5,
	Density = 0.04,
	LakeDensity = 0.015,
	-- 开了 Sukritact's Oceans 的海洋模式时用这一组（海洋奢侈的种类更多）
	OceansPerSea = 1,
	OceansDensity = 0.065,
	OceansLakeDensity = 0.025,
	MinCoast = 8,
	-- 海洋模式下全图的海洋奢侈种类 = 大洲数 * 这个数；不开海洋模式时仍由 Resource_SeaLuxuries（iWaterLux）决定
	OceansTypesPerContinent = 2,
	-- 一片海里的奢侈种类：1 种，近岸格每多这么多加 1 种，不超过上限
	CoastPerType = 100,
	MaxTypesPerSea = 3,
	-- 一片海里每种至少这么多个；太小的海攒不够就不放，数量让给下一片海
	MinPerSea = 2,
};

function ResourceGenerator:__GetWaterLuxuryResources()
	local cfg = HD_SEA_LUXURIES;
	local bOceans = GameInfo.Features["FEATURE_SUK_KELP"] ~= nil;
	self.aLuxuryTypeCoast = {};

	-- 全图放几种海洋奢侈
	self.iNumWaterLuxuries = 0;
	if bOceans then
		self.iNumWaterLuxuries = #Map.GetContinentsInUse() * cfg.OceansTypesPerContinent;
	else
		local iSize = Map.GetMapSize() + 1;
		for row in GameInfo.Resource_SeaLuxuries() do
			if (row.MapArgument == self.iWaterLux ) then
				if(iSize <= 1) then
					self.iNumWaterLuxuries = row.Duel;
				elseif(iSize == 2) then
					self.iNumWaterLuxuries = row.Tiny;
				elseif(iSize == 3) then
					self.iNumWaterLuxuries = row.Small;
				elseif(iSize == 4) then
					self.iNumWaterLuxuries = row.Standard;
				elseif(iSize == 5) then
					self.iNumWaterLuxuries = row.Large;
				else
					self.iNumWaterLuxuries = row.Huge;
				end
			end
		end
	end
	if (self.iNumWaterLuxuries == 0) then
		return
	end

	-- 陆地上已经有的奢侈（海陆两用的几种），和只能放在湖里的奢侈
	local onLand = {};
	for i = 0, Map.GetPlotCount() - 1 do
		local pPlot = Map.GetPlotByIndex(i);
		if not pPlot:IsWater() and pPlot:GetResourceCount() > 0 then
			onLand[pPlot:GetResourceType()] = true;
		end
	end
	local lakeOnly = {};
	for row in GameInfo.TypeTags() do
		if row.Tag == "CLASS_SUK_LAKE_ONLY" and GameInfo.Resources[row.Type] ~= nil then
			lakeOnly[GameInfo.Resources[row.Type].Index] = true;
		end
	end
	local types = {};
	for row = 0, self.iResourcesInDB do
		local index = self.aIndex[row];
		if (self.eResourceClassType[row] == "RESOURCECLASS_LUXURY" and self.iSeaFrequency[index] > 0 and not onLand[index]) then
			table.insert(types, index);
		end
	end

	-- 每片海的近岸格数，和每种奢侈在这片海里的合法格
	local seas, lakes = {}, {};
	local validTotal = {};
	for _, r in ipairs(types) do validTotal[r] = 0; end
	for _, region in ipairs(HD_GetSeaRegions()) do
		local bLake = region.Kind == "LAKE";
		local sea = { Kind = region.Kind, First = region.Plots[1], Coast = 0, Valid = {} };
		for _, r in ipairs(types) do sea.Valid[r] = {}; end
		for _, i in ipairs(region.Plots) do
			local pPlot = Map.GetPlotByIndex(i);
			if pPlot:GetTerrainType() == g_TERRAIN_TYPE_COAST and not IsAdjacentToIce(pPlot:GetX(), pPlot:GetY()) then
				sea.Coast = sea.Coast + 1;
				for _, r in ipairs(types) do
					local eResourceType = self.eResourceType[r];
					if (bLake or not lakeOnly[r]) and ResourceBuilder.CanHaveResource(pPlot, eResourceType)
						and self:__CheckResources(pPlot, eResourceType) then
						table.insert(sea.Valid[r], i);
						validTotal[r] = validTotal[r] + 1;
					end
				end
			end
		end
		if sea.Coast > 0 then
			table.insert(bLake and lakes or seas, sea);
		end
	end

	-- 抽出这张图的海洋奢侈，机会和 合法格数 * SeaFrequency 成正比
	local remaining = {};
	for _, r in ipairs(types) do
		if validTotal[r] >= cfg.MinPerSea then table.insert(remaining, r); end
	end
	while #self.aLuxuryTypeCoast < self.iNumWaterLuxuries and #remaining > 0 do
		local k = self:__PickWeighted(remaining, function(r) return validTotal[r] * self.iSeaFrequency[r]; end);
		table.insert(self.aLuxuryTypeCoast, table.remove(remaining, k));
	end

	local used = {};		-- 每种已经分给几片海
	for _, r in ipairs(self.aLuxuryTypeCoast) do used[r] = 0; end
	local fAbundance = self.iTargetPercentage / self.iStandardPercentage;

	-- 大海先挑；同样大小的随机排
	seas = GetShuffledCopyOfTable(seas);
	for k, sea in ipairs(seas) do sea.Order = k; end
	table.sort(seas, function(a, b)
		if a.Coast ~= b.Coast then return a.Coast > b.Coast; end
		return a.Order < b.Order;
	end);
	local fPerSea = bOceans and cfg.OceansPerSea or cfg.PerSea;
	local fDensity = bOceans and cfg.OceansDensity or cfg.Density;
	local fCarry = 0;
	for _, sea in ipairs(seas) do
		local iTypes = math.min(cfg.MaxTypesPerSea, 1 + math.floor(sea.Coast / cfg.CoastPerType));
		local fNum = sea.Coast * fDensity;
		if sea.Coast >= cfg.MinCoast then fNum = fNum + fPerSea; end
		fCarry = self:__PlaceSeaLuxuries(sea, fNum * fAbundance + fCarry, iTypes, cfg.MinPerSea, used);
	end

	lakes = GetShuffledCopyOfTable(lakes);
	fDensity = (bOceans and cfg.OceansLakeDensity or cfg.LakeDensity) * fAbundance;
	fCarry = 0;
	for _, lake in ipairs(lakes) do
		fCarry = self:__PlaceSeaLuxuries(lake, lake.Coast * fDensity + fCarry, 1, 1, used);
	end
end

------------------------------------------------------------------------------
-- 按权重随机选一项，返回下标
function ResourceGenerator:__PickWeighted(list, weightOf)
	local weights = {};
	local iSum = 0;
	for k, v in ipairs(list) do
		weights[k] = math.max(1, math.floor(weightOf(v)));
		iSum = iSum + weights[k];
	end
	local iPick = TerrainBuilder.GetRandomNumber(iSum, "HD Weighted Pick");
	local k = 1;
	while iPick >= weights[k] do
		iPick = iPick - weights[k];
		k = k + 1;
	end
	return k;
end

------------------------------------------------------------------------------
-- 在一片海里放 fNum 个奢侈，最多 iTypes 种，每种至少 iMin 个。返回没放下的数量，由调用者让给下一片海
function ResourceGenerator:__PlaceSeaLuxuries(sea, fNum, iTypes, iMin, used)
	local iNum = math.floor(fNum);
	if iNum < iMin then
		return fNum;
	end
	iTypes = math.min(iTypes, math.floor(iNum / iMin));

	-- 选种类：先选用得最少的，这样海与海之间不容易重复；格子够放的优先
	local chosen = {};
	local taken = {};
	for iSlot = 1, iTypes do
		local list = {};
		for _, iNeed in ipairs({ math.ceil(iNum / iTypes), iMin }) do
			local iLeast = nil;
			for _, r in ipairs(self.aLuxuryTypeCoast) do
				if not taken[r] and #sea.Valid[r] >= iNeed then
					if iLeast == nil or used[r] < iLeast then
						iLeast = used[r];
						list = {};
					end
					if used[r] == iLeast then table.insert(list, r); end
				end
			end
			if #list > 0 then break; end
		end
		if #list == 0 then break; end
		local r = list[self:__PickWeighted(list, function(v) return #sea.Valid[v] * self.iSeaFrequency[v]; end)];
		taken[r] = true;
		table.insert(chosen, r);
	end

	local iPlacedTotal = 0;
	local placedPlots = {};
	local sLog = "";
	for k, r in ipairs(chosen) do
		local iWant = math.ceil((iNum - iPlacedTotal) / (#chosen - k + 1));
		local scores = {};
		for n, i in ipairs(sea.Valid[r]) do
			local pPlot = Map.GetPlotByIndex(i);
			scores[n] = TerrainBuilder.GetRandomNumber(100, "HD Sea Luxury Score")
				- 40 * ResourceBuilder.GetAdjacentResourceCount(pPlot);
			for _, j in ipairs(placedPlots) do
				scores[n] = scores[n] - self:__SeaLuxurySpacing(i, j);
			end
		end
		local iPlaced = 0;
		while iPlaced < iWant do
			-- 每次取分数最高的格子，放下后压低附近格子的分数，让奢侈散开
			local nBest = nil;
			for n, fScore in pairs(scores) do
				if nBest == nil or fScore > scores[nBest] or (fScore == scores[nBest] and n < nBest) then nBest = n; end
			end
			if nBest == nil then break; end
			local iBest = sea.Valid[r][nBest];
			scores[nBest] = nil;
			local pPlot = Map.GetPlotByIndex(iBest);
			if ResourceBuilder.CanHaveResource(pPlot, self.eResourceType[r]) and pPlot:GetResourceCount() == 0 then
				ResourceBuilder.SetResourceType(pPlot, self.eResourceType[r], 1);
				table.insert(placedPlots, iBest);
				iPlaced = iPlaced + 1;
				for n, _ in pairs(scores) do
					scores[n] = scores[n] - self:__SeaLuxurySpacing(sea.Valid[r][n], iBest);
				end
			end
		end
		if iPlaced > 0 then used[r] = used[r] + 1; end
		iPlacedTotal = iPlacedTotal + iPlaced;
		sLog = sLog .. GameInfo.Resources[r].ResourceType .. "=" .. iPlaced .. ",";
	end
	local pFirst = Map.GetPlotByIndex(sea.First);
	print("SEALUX|" .. sea.Kind .. "|x=" .. pFirst:GetX() .. ",y=" .. pFirst:GetY() .. "|coast=" .. sea.Coast .. "|" .. sLog);
	return fNum - iPlacedTotal;
end

-- 附近已经有海洋奢侈时扣的分：相邻 60，隔一格 40，隔两格 20
function ResourceGenerator:__SeaLuxurySpacing(iPlot, iOther)
	return math.max(0, 80 - 20 * Map.GetPlotDistance(iPlot, iOther));
end
-- HD 海洋奢侈 end

------------------------------------------------------------------------------
function ResourceGenerator:__GetStrategicResources()
	local continentsInUse = Map.GetContinentsInUse();	
	self.iNumContinents = #continentsInUse;
	self.aStrategicType = {};

	-- Find the Strategic Resources
	for row = 0, self.iResourcesInDB do
		local index = self.aIndex[row]
		if (self.eResourceClassType[row] == "RESOURCECLASS_STRATEGIC" and self.iFrequency[index] > 0) then
				table.insert(self.aStrategicType, index);
		end
	end

	aWeight = {};
	for row in GameInfo.Resource_Distribution() do
		if (row.Continents == self.iNumContinents) then
			if(self.uiStartConfig == 1 ) then
				for iI = 1, row.Continents do
					table.insert(aWeight, 1);
				end
			else
				for iI = 1, row.Scarce do
					table.insert(aWeight, 1 - row.PercentAdjusted / 100);
				end

				for iI = 1, row.Average do
					table.insert(aWeight, 1);
				end

				for iI = 1, row.Plentiful do
					table.insert(aWeight, 1 + row.PercentAdjusted / 100);
				end
			end
		end
	end

	aWeight	= GetShuffledCopyOfTable(aWeight);

	self.iFrequencyStrategicTotal = 0;
    for i, row in ipairs(self.aStrategicType) do
		self.iFrequencyStrategicTotal = self.iFrequencyStrategicTotal + self.iFrequency[row];
	end

	for index, eContinent in ipairs(continentsInUse) do 
		-- Shuffle the table
		self.aStrategicType = GetShuffledCopyOfTable(self.aStrategicType);
		--print ("Retrieved plots for continent: " .. tostring(eContinent));

		self:__ValidStrategicPlots(aWeight[index], eContinent);

		-- next find the valid plots for each of the strategics
		self:__PlaceStrategicResources(eContinent);
	end
end
------------------------------------------------------------------------------
function ResourceGenerator:__ValidStrategicPlots(iWeight, eContinent)
	-- go through each plot on the continent and find the valid strategic plots
	local iSize = #self.aStrategicType;
	local iBaseScore = 1;
	self.iTotalValidPlots = 0;
	self.aResourcePlacementOrderStrategic = {};
	plots = Map.GetContinentPlots(eContinent);

	-- Find valid spots for land resources first
	for i, plot in ipairs(plots) do
		local bCanHaveSomeResource = false;
		local pPlot = Map.GetPlotByIndex(plot);

		-- See which resources can appear here
		for iI = 1, iSize do
			local eResourceType = self.eResourceType[self.aStrategicType[iI]]
			if (ResourceBuilder.CanHaveResource(pPlot, eResourceType)) then
				if (self:__CheckResources(pPlot, eResourceType)) then
					row = {};
					row.MapIndex = plot;
					row.Score = iBaseScore;
					table.insert (self.aaPossibleStratLocs[self.aStrategicType[iI]], row);
					bCanHaveSomeResource = true;
				end
			end
		end

		if (bCanHaveSomeResource == true) then
			self.iTotalValidPlots = self.iTotalValidPlots + 1;
		end
	end

	for iI = 1, iSize do
		row = {};
		row.ResourceIndex = self.aStrategicType[iI];
		row.NumEntries = #self.aaPossibleStratLocs[iI];
		row.Weight = iWeight or 0;
		table.insert (self.aResourcePlacementOrderStrategic, row);
	end

	table.sort (self.aResourcePlacementOrderStrategic, function(a, b) return a.NumEntries < b.NumEntries; end);

	self.iOccurencesPerFrequency = (#plots) * (self.iTargetPercentage / 100)  * (self.iStrategicPercentage / 100);
end

------------------------------------------------------------------------------
function ResourceGenerator:__PlaceStrategicResources(eContinent)
	-- Go through continent placing the chosen strategic
	for i, row in ipairs(self.aResourcePlacementOrderStrategic) do
		local eResourceType = self.eResourceType[row.ResourceIndex]

		local iNumToPlace;

		-- Compute how many to place
		iNumToPlace = self.iOccurencesPerFrequency * (self.iFrequency[row.ResourceIndex] / self.iFrequencyStrategicTotal) * row.Weight;

		--------------
		--if (GameInfo.Resources[row.ResourceIndex].ResourceType == "RESOURCE_HORSES") or (GameInfo.Resources[row.ResourceIndex].ResourceType == "RESOURCE_IRON") then
		--	iNumToPlace = iNumToPlace * self.iHorsesAndIronMultiply;
		--end


		if (GameInfo.Resources[row.ResourceIndex].ResourceType == "RESOURCE_HORSES")  then
			iNumToPlace = iNumToPlace * self.iHorsesMultiply;
		end

		if (GameInfo.Resources[row.ResourceIndex].ResourceType == "RESOURCE_IRON")  then
			iNumToPlace = iNumToPlace * self.iIronMultiply;
		end

		if (GameInfo.Resources[row.ResourceIndex].ResourceType == "RESOURCE_NITER")  then
			iNumToPlace = iNumToPlace * self.iNiterMultiply;
		end

		if (GameInfo.Resources[row.ResourceIndex].ResourceType == "RESOURCE_COAL")  then
			iNumToPlace = iNumToPlace * self.iCoalMultiply;
		end

		if (GameInfo.Resources[row.ResourceIndex].ResourceType == "RESOURCE_OIL")  then
			iNumToPlace = iNumToPlace * self.iOilMultiply;
		end
		
		if (GameInfo.Resources[row.ResourceIndex].ResourceType == "RESOURCE_ALUMINUM")  then
			iNumToPlace = iNumToPlace * self.iAluminumMultiply;
		end
		--------------
			-- Score possible locations
		self:__ScoreStrategicPlots(row.ResourceIndex, eContinent);

		-- Sort and take best score
		table.sort (self.aaPossibleStratLocs[row.ResourceIndex], function(a, b) return a.Score > b.Score; end);

		if(self.iFrequency[row.ResourceIndex] > 1 and iNumToPlace < 1) then
			iNumToPlace = 1;
		end

		for iI = 1, iNumToPlace do
			if (iI <= #self.aaPossibleStratLocs[row.ResourceIndex]) then
				local iMapIndex = self.aaPossibleStratLocs[row.ResourceIndex][iI].MapIndex;
				local iScore = self.aaPossibleStratLocs[row.ResourceIndex][iI].Score;

				-- Place at this location
				local pPlot = Map.GetPlotByIndex(iMapIndex);
				ResourceBuilder.SetResourceType(pPlot, eResourceType, 1);
--				print ("   Placed at (" .. tostring(pPlot:GetX()) .. ", " .. tostring(pPlot:GetY()) .. ") with score of " .. tostring(iScore));
			end
		end
	end
end

------------------------------------------------------------------------------
function ResourceGenerator:__ScoreStrategicPlots(iResourceIndex, eContinent)
	-- Clear all earlier entries (some might not be valid if resources have been placed
	for k, v in pairs(self.aaPossibleStratLocs[iResourceIndex]) do
		self.aaPossibleStratLocs[iResourceIndex][k] = nil;
	end

	local iBonusAdjacent = 0;

		if( self.iStandardPercentage < self.iTargetPercentage) then
			iBonusAdjacent = 5;
		elseif ( self.iStandardPercentage > self.iTargetPercentage) then
			iBonusAdjacent = -5;
		end

	plots = Map.GetContinentPlots(eContinent);
	for i, plot in ipairs(plots) do
		local pPlot = Map.GetPlotByIndex(plot);
		if (ResourceBuilder.CanHaveResource(pPlot, self.eResourceType[iResourceIndex])) then
			if (self:__CheckResources(pPlot, self.eResourceType[iResourceIndex])) then
				row = {};
				row.MapIndex = plot;
				row.Score = 500;
				row.Score = row.Score / ((ResourceBuilder.GetAdjacentResourceCount(pPlot) + 1) * (15 + iBonusAdjacent));
				row.Score = row.Score + TerrainBuilder.GetRandomNumber(100, "Resource Placement Score Adjust");
				
				if(ResourceBuilder.GetAdjacentResourceCount(pPlot) <= 1 or #self.aaPossibleStratLocs == 0) then
					table.insert (self.aaPossibleStratLocs[iResourceIndex], row);
				end
			end
		end
	end
end

------------------------------------------------------------------------------
function ResourceGenerator:__GetWaterStrategicResources()
	self.aStrategicTypeCoast = {};

	-- Find the Strategic Resources
	for row = 0, self.iResourcesInDB do
		local index = self.aIndex[row]
		if (self.eResourceClassType[row] == "RESOURCECLASS_STRATEGIC" and self.iSeaFrequency[index] > 0) then
			table.insert(self.aStrategicTypeCoast, index);
		end
	end
	
	-- Shuffle the table
	self.aStrategicTypeCoast = GetShuffledCopyOfTable(self.aStrategicTypeCoast);

	-- Find the Map Size
	local iW, iH;
	iW, iH = Map.GetGridSize();
	local iSize = Map.GetMapSize() + 1;

	-- Use the Map Size to Determine the number of Water Strategics
	for row in GameInfo.Resource_SeaStrategics() do
		if (row.MapArgument == self.iWaterLux ) then
			if(iSize <= 1) then
				self.iNumWaterStrategics = row.Duel;
			elseif(iSize == 2) then
				self.iNumWaterStrategics = row.Tiny;
			elseif(iSize == 3) then
				self.iNumWaterStrategics = row.Small;
			elseif(iSize == 4) then
				self.iNumWaterStrategics = row.Standard;
			elseif(iSize == 5) then
				self.iNumWaterStrategics = row.Large;
			else
				self.iNumWaterStrategics = row.Huge;
			end
		end
	end

	if (self.iNumWaterStrategics == 0) then
		return
	end

	local iNumStrategics = math.floor(self.iNumWaterStrategics / 2);
	self.bOdd = false;

	-- Determine if the number of water strategics is odd
	if(self.iNumWaterStrategics % 2 == 1) then
		self.bOdd = true;
		iNumStrategics = iNumStrategics + 1
	end

	

	-- Water plots
	self.iWaterPlots = 0;
	for x = 0, iW - 1 do
		for y = 0, iH - 1 do
			local i = y * iW + x;
			local pPlot = Map.GetPlotByIndex(i);

			if(pPlot~=nil) then
				local terrainType = pPlot:GetTerrainType();
				if(terrainType == g_TERRAIN_TYPE_COAST and IsAdjacentToIce(pPlot:GetX(), pPlot:GetY()) == false) then
					self.iWaterPlots = self.iWaterPlots + 1;
				end
			end
		end
	end


	self.iOccurencesPerFrequency =  self.iTargetPercentage / 100.0 * self.iWaterPlots * self.iStrategicPercentage / 100.0 / iNumStrategics / 12.0;
	
	aStrategics = {};
	aStrategics = self.aStrategicTypeCoast;

	--First go through check the tropics
	for i = 1, iNumStrategics do
		local eChosenStrat  = aStrategics[i];
		if(eChosenStrat == nil)  then
			return;
		else
			self:__SetWaterStrategic(eChosenStrat, 100.0, 35.1);
		end
	end

	aStrategics = self.aStrategicTypeCoast;

	--Then check the equator
	for i = 1, iNumStrategics do		
		local eChosenStrat  = aStrategics[i];
		if(eChosenStrat == nil)  then
			return;
		else
			self:__SetWaterStrategic(eChosenStrat, 35.0, 0.0);
		end
	end
end

------------------------------------------------------------------------------
function ResourceGenerator:__SetWaterStrategic(eChosenStrat, latitudeMax, latitudeMin, index)
	local bOddSwitch = false;
	local bFirst = true;
	local iNumber = 0
	local iW, iH;
	iW, iH = Map.GetGridSize();

	for x = 0, iW - 1 do
		for y = 0, iH - 1 do
			local i = y * iW + x;
			local pPlot = Map.GetPlotByIndex(i);
			-- Water plots
			if(pPlot~=nil and pPlot:IsWater() == true and IsAdjacentToIce(pPlot:GetX(), pPlot:GetY()) == false) then
				local lat = math.abs((iH/2) - y)/(iH/2) * 100.0;
				if(lat < latitudeMax and lat > latitudeMin and iNumber <= self.iOccurencesPerFrequency) then

					-- If the the strategic is placed then it returns true and is removed
					local bChosen = self:__PlaceWaterStrategic(eChosenStrat, pPlot);
					if(bChosen == true) then
						if(bFirst == true) then
							if(self.bOdd == true) then
								bOddSwitch = true;
							else
								if(#self.aStrategicTypeCoast > 0) then
									table.remove(self.aStrategicTypeCoast, 1);
								else
									return;
								end
							end

							bFirst = false;
						end

						iNumber = iNumber + 1;
					end
				end
			end

			if(bOddSwitch == true and self.bOdd == true) then
				self.bOdd  = false;
			end	
		end
	end

	--print("Water Resource: ", eChosenStrat, " number placed = ",  iNumber);
end

------------------------------------------------------------------------------
function ResourceGenerator:__PlaceWaterStrategic(eChosenStrat, pPlot)
	if (ResourceBuilder.CanHaveResource(pPlot, self.eResourceType[eChosenStrat])) then
		if (self:__CheckResources(pPlot, self.eResourceType[eChosenStrat])) then
			-- Randomly detetermine each plot if a water strategic is placed less likely if there are adjacent of the same type

			local iBonusAdjacent = 0;

			if( self.iStandardPercentage < self.iTargetPercentage) then
				iBonusAdjacent = -1.5;
			elseif ( self.iStandardPercentage > self.iTargetPercentage) then
				iBonusAdjacent = -0.5;
			end
				
			local iRandom = 15 * self.iOccurencesPerFrequency + 300;

			--print ("Random Frequency: " , iRandom);

			local score = TerrainBuilder.GetRandomNumber(iRandom, "Resource Placement Score Adjust");
			score = score / ((ResourceBuilder.GetAdjacentResourceCount(pPlot) + 1) * (3.0 + iBonusAdjacent));
				
			if(score >= 85 + 5 * self.iOccurencesPerFrequency) then
				ResourceBuilder.SetResourceType(pPlot, self.eResourceType[eChosenStrat], 1);
				return true
			end
		end
	end

	return false;
end
------------------------------------------------------------------------------
function ResourceGenerator:__GetOtherResources()
	self.aOtherType = {};
	-- Find the other resources
    for row = 0, self.iResourcesInDB do
		local index  = self.aIndex[row];
		if(self.eResourceClassType[index] ~= nil) then
			if (self.eResourceClassType[index] ~= "RESOURCECLASS_STRATEGIC" and self.eResourceClassType[index] ~= "RESOURCECLASS_LUXURY" and self.eResourceClassType[index] ~= "RESOURCECLASS_ARTIFACT") then
				if(self.iFrequency[index] > 0) then
					table.insert(self.aOtherType, index);
				end
			end
		end
	end

	-- Shuffle the table
	self.aOtherType = GetShuffledCopyOfTable(self.aOtherType);

	local iW, iH;
	iW, iH = Map.GetGridSize();

	local iBaseScore = 1;
	self.iTotalValidPlots = 0;
	local iSize = #self.aOtherType;
	local iPlotCount = Map.GetPlotCount();
	for i = 0, iPlotCount - 1 do
		local pPlot = Map.GetPlotByIndex(i);
		local bCanHaveSomeResource = false;

		-- See which resources can appear here
		for iI = 1, iSize do
			if (ResourceBuilder.CanHaveResource(pPlot, self.eResourceType[self.aOtherType[iI]])) then
				if (self:__CheckResources(pPlot, self.eResourceType[self.aOtherType[iI]])) then
					row = {};
					row.MapIndex = i;
					row.Score = iBaseScore;
					table.insert (self.aaPossibleLocs[self.aOtherType[iI]], row);
					bCanHaveSomeResource = true;
				end
			end
		end

		if (bCanHaveSomeResource == true) then
			self.iTotalValidPlots = self.iTotalValidPlots + 1;
		end
	end

	for iI = 1, iSize do
		row = {};
		row.ResourceIndex = self.aOtherType[iI];
		row.NumEntries = #self.aaPossibleLocs[iI];
		table.insert (self.aResourcePlacementOrder, row);
	end

	table.sort (self.aResourcePlacementOrder, function(a, b) return a.NumEntries < b.NumEntries; end);

    for i, row in ipairs(self.aOtherType) do
		self.iFrequencyTotal = self.iFrequencyTotal + self.iFrequency[row];
	end

	--print ("Total frequency: " .. tostring(self.iFrequencyTotal));

	-- Compute how many of each resource to place
	self.iOccurencesPerFrequency = (self.iTargetPercentage / 100 ) * self.iTotalValidPlots * (100 - self.iStrategicPercentage - self.iLuxuryPercentage) / 100 / self.iFrequencyTotal;

	--print ("Occurrences per frequency: " .. tostring(self.iOccurencesPerFrequency));

	-- HD 加成资源池：加成资源的 Frequency 合计超过预算时（例如开了扩展资源包），先定资源池再放置；
	-- 没超过预算就走原来的放置，地图和以前完全一样。
	if HD_BONUS_POOL ~= nil and HD_BONUS_POOL.Enabled and self.iFrequencyTotal > HD_BONUS_POOL.FreqBudget then
		self:__PlaceOtherResourcesPooled();
	else
		self:__PlaceOtherResources();
	end
end
------------------------------------------------------------------------------
function ResourceGenerator:__PlaceOtherResources()

    for i, row in ipairs(self.aResourcePlacementOrder) do

		local eResourceType = self.eResourceType[row.ResourceIndex]

		local iNumToPlace;

		-- Compute how many to place
		iNumToPlace = self.iOccurencesPerFrequency * self.iFrequency[row.ResourceIndex];
		for k,iResourceTypeHD in ipairs(self.iExtraBonusGroupOne) do
			if GameInfo.Resources[row.ResourceIndex].ResourceType == iResourceTypeHD then
				iNumToPlace = iNumToPlace * self.iExtraBonusGroupOneMultiply;
			end
		end
		for k,iResourceTypeHD in ipairs(self.iExtraBonusGroupTwo) do
			if GameInfo.Resources[row.ResourceIndex].ResourceType == iResourceTypeHD then
				iNumToPlace = iNumToPlace * self.iExtraBonusGroupTwoMultiply;
			end
		end
		for k,iResourceTypeHD in ipairs(self.iFewerBonusGroupOne) do
			if GameInfo.Resources[row.ResourceIndex].ResourceType == iResourceTypeHD then
				iNumToPlace = iNumToPlace * self.iFewerBonusGroupOneMultiply;
			end
		end
		for k,iResourceTypeHD in ipairs(self.iFewerBonusGroupTwo) do
			if GameInfo.Resources[row.ResourceIndex].ResourceType == iResourceTypeHD then
				iNumToPlace = iNumToPlace * self.iFewerBonusGroupTwoMultiply;
			end
		end
		
		-- Score possible locations
		self:__ScorePlots(row.ResourceIndex);
	
		-- Sort and take best score
		table.sort (self.aaPossibleLocs[row.ResourceIndex], function(a, b) return a.Score > b.Score; end);

		for iI = 1, iNumToPlace do
			if (iI <= #self.aaPossibleLocs[row.ResourceIndex]) then
				local iMapIndex = self.aaPossibleLocs[row.ResourceIndex][iI].MapIndex;
				local iScore = self.aaPossibleLocs[row.ResourceIndex][iI].Score;

					-- Place at this location
				local pPlot = Map.GetPlotByIndex(iMapIndex);
				ResourceBuilder.SetResourceType(pPlot, eResourceType, 1);
--				print ("   Placed at (" .. tostring(pPlot:GetX()) .. ", " .. tostring(pPlot:GetY()) .. ") with score of " .. tostring(iScore));
			end
		end
	end
end
------------------------------------------------------------------------------
-- HD 加成资源池 begin
--
-- 问题：加成资源总量是固定的，按 Frequency 分给所有种类。扩展资源包把种类翻倍后，每种资源都变稀，
-- 一个文明凑够同种 2 个（行业）/ 3 个（公司）的机会大降，行业类别的份额也跟着漂移。
-- 做法：每块大陆（或全图，见 Scope）先从能在这里出现的加成资源里抽一个子集作为“资源池”，
-- 池子的 Frequency 占比 = FreqBudget / 全部加成资源 Frequency 合计；这块大陆的加成资源总数不变，
-- 只在池子里的种类之间分配，所以池里每种资源的密度回到 Frequency 合计为 FreqBudget 时的水平。
-- 不属于任何大陆的格子（海岸等）不设池，按原规则放。
HD_BONUS_POOL = {
	Enabled = true,
	-- "CONTINENT"：每块大陆各抽一个池；"GLOBAL"：全图陆地共用一个池
	Scope = "CONTINENT",
	-- 池子的 Frequency 预算：取不开扩展资源包时 HD 陆地加成资源的 Frequency 合计（26 种，112）。
	-- 数据库里的合计不超过它时不启用资源池。
	FreqBudget = 112,
	-- 抽池方式（决定哪些资源进池；进池后的数量都按 Frequency 算）：
	--   "TYPE"：每种资源进池概率相同，全图各资源数量比例与原来一致；
	--   "CATEGORY"：按行业类别校正进池概率，让各行业类别的份额接近 CategoryRef；
	--   "FREQ"：按 Frequency（低频资源会被双重压低，仅作对比）
	Mode = "CATEGORY",
	-- CATEGORY 模式下目标份额 = (1 - CategoryBlend) * 参考份额 + CategoryBlend * 当前数据库份额
	CategoryBlend = 0,
	-- 参考份额：不开扩展资源包时各行业类别的 Frequency 质量（每种资源的 Frequency 平分给它的两个类别）。
	-- 蔬菜按不开时是 1，这里给到 4，免得装了蔬菜包却几乎见不到蔬菜
	CategoryRef = {
		STAPLE = 15, BREWING = 13, LEATHER = 9, METALLURGY = 8.5, STATIONERY = 8, FUEL = 7.5,
		CONSTRUCTION = 6.5, FRUIT = 5, AGRICULTURE = 4.5, DELICACY = 4, HOUSEHOLD = 4, CHEMISTRY = 3.5,
		CLOTH = 3, TRANSIT = 3, MINTING = 3, BEAST = 2.5, BEVERAGE = 2.5, MEDICINE = 2.5, ART = 2,
		SEASONING = 2, AQUACULTURE = 2, VEGETABLE = 4,
	},
	-- 参考表里没有的类别（扩展包新增的类别）的参考值
	CategoryRefDefault = 2,
	-- CATEGORY 模式下进池权重再取这个次方。无放回抽样时高权重资源进池概率封顶为 1，
	-- 低权重资源会被“补抽”进来，类别份额回不到目标；大于 1 可以抵消这一点
	CategorySharpness = 2,
	-- 保底：现实里各大洲都有、分布非常广的资源，每块大陆的池子都必带（只要有合法格）
	Always = {
		"RESOURCE_STONE",				-- 安山岩（巨石阵要用）
		"RESOURCE_LIMESTONE",			-- 石灰岩
		"RESOURCE_GRANITE",				-- 花岗岩
		"RESOURCE_WHEAT",				-- 小麦
		"RESOURCE_BARLEY",				-- 大麦
		"RESOURCE_CATTLE",				-- 牛
		"RESOURCE_SHEEP",				-- 绵羊
		"RESOURCE_RICE",				-- 稻米
		"RESOURCE_MAIZE",				-- 玉米
		"RESOURCE_LEU_P0K_POTATOES",	-- 土豆
		"RESOURCE_COPPER",				-- 铜
		"RESOURCE_LEAD",				-- 铅
	},
	-- 保底资源在每块大陆至少放这么多个（2 个同种才能开行业）；多放的从同一块大陆的其他资源里扣
	AlwaysMin = 2,
	-- 在这块大陆上合法格少于此数的资源不进池
	MinValidPlots = 3,
};

-- 额外/减少加成资源组的倍率（与 __PlaceOtherResources 相同）
function ResourceGenerator:__BonusPoolMultiplier(iResourceIndex)
	local sType = GameInfo.Resources[iResourceIndex].ResourceType;
	local fMult = 1;
	for _, t in ipairs(self.iExtraBonusGroupOne) do if sType == t then fMult = fMult * self.iExtraBonusGroupOneMultiply; end end
	for _, t in ipairs(self.iExtraBonusGroupTwo) do if sType == t then fMult = fMult * self.iExtraBonusGroupTwoMultiply; end end
	for _, t in ipairs(self.iFewerBonusGroupOne) do if sType == t then fMult = fMult * self.iFewerBonusGroupOneMultiply; end end
	for _, t in ipairs(self.iFewerBonusGroupTwo) do if sType == t then fMult = fMult * self.iFewerBonusGroupTwoMultiply; end end
	return fMult;
end

-- 抽池权重（进池概率的相对大小；进池后的数量仍按 Frequency 算）：
--   TYPE     = 每种资源一样；
--   FREQ     = 按 Frequency（Frequency 同时影响进池概率和数量，低频资源会被双重压低，仅作对比）；
--   CATEGORY = 行业类别校正系数：迭代比例拟合，使“进池权重 * Frequency”按类别汇总的份额接近目标份额。
-- 返回值已缩放到最大为 1。
function ResourceGenerator:__BonusPoolWeights()
	local cfg = HD_BONUS_POOL;
	local weights = {};
	for _, r in ipairs(self.aOtherType) do
		if cfg.Mode == "FREQ" then
			weights[r] = self.iFrequency[r];
		else
			weights[r] = 1;
		end
	end
	if cfg.Mode == "CATEGORY" and GameInfo.HD_Monopoly_Resource_Categories ~= nil then
		local byType = {};
		local cats = {};
		for _, r in ipairs(self.aOtherType) do
			byType[GameInfo.Resources[r].ResourceType] = r;
			cats[r] = {};
		end
		for row in GameInfo.HD_Monopoly_Resource_Categories() do
			local r = byType[row.ResourceType];
			if r ~= nil then
				table.insert(cats[r], row.Category);
			end
		end
		-- 当前份额与参考份额（只算数据库里出现的类别）
		local cur, ref = {}, {};
		local curSum, refSum = 0, 0;
		for _, r in ipairs(self.aOtherType) do
			local n = #cats[r];
			for _, c in ipairs(cats[r]) do
				if cur[c] == nil then
					cur[c] = 0;
					ref[c] = cfg.CategoryRef[c] or cfg.CategoryRefDefault;
					refSum = refSum + ref[c];
				end
				cur[c] = cur[c] + self.iFrequency[r] / n;
				curSum = curSum + self.iFrequency[r] / n;
			end
		end
		local target, factor = {}, {};
		for c, v in pairs(cur) do
			target[c] = (1 - cfg.CategoryBlend) * ref[c] / refSum + cfg.CategoryBlend * v / curSum;
			factor[c] = 1;
		end
		for iter = 1, 30 do
			local mass, total = {}, 0;
			for _, r in ipairs(self.aOtherType) do
				local n = #cats[r];
				if n > 0 then
					local g = 1;
					for _, c in ipairs(cats[r]) do g = g * factor[c]; end
					weights[r] = g ^ (1 / n);
					for _, c in ipairs(cats[r]) do
						mass[c] = (mass[c] or 0) + weights[r] * self.iFrequency[r] / n;
					end
				end
				total = total + weights[r] * self.iFrequency[r];
			end
			for c, t in pairs(target) do
				if mass[c] ~= nil and mass[c] > 0 then
					factor[c] = factor[c] * t / (mass[c] / total);
				end
			end
		end
	end
	if cfg.Mode == "CATEGORY" and cfg.CategorySharpness ~= nil and cfg.CategorySharpness ~= 1 then
		for _, r in ipairs(self.aOtherType) do weights[r] = weights[r] ^ cfg.CategorySharpness; end
	end
	local fMax = 0;
	for _, r in ipairs(self.aOtherType) do fMax = math.max(fMax, weights[r]); end
	for _, r in ipairs(self.aOtherType) do weights[r] = weights[r] / fMax; end
	return weights;
end

function ResourceGenerator:__PlaceOtherResourcesPooled()
	local cfg = HD_BONUS_POOL;
	local fPoolShare = cfg.FreqBudget / self.iFrequencyTotal;
	local iPlotCount = Map.GetPlotCount();

	-- 分桶：每块大陆一个桶（GLOBAL 时全部大陆一个桶）；不属于大陆的格子一个桶，不设池
	local buckets = {};
	local bucketOf = {};
	local landBucket = nil;
	for _, eContinent in ipairs(Map.GetContinentsInUse()) do
		local b;
		if cfg.Scope == "GLOBAL" then
			if landBucket == nil then
				landBucket = {id = "land", plots = {}, pool = true};
				table.insert(buckets, landBucket);
			end
			b = landBucket;
		else
			b = {id = eContinent, plots = {}, pool = true};
			table.insert(buckets, b);
		end
		for _, iPlot in ipairs(Map.GetContinentPlots(eContinent)) do
			if bucketOf[iPlot] == nil then
				bucketOf[iPlot] = b;
				table.insert(b.plots, iPlot);
			end
		end
	end
	local rest = {id = "rest", plots = {}, pool = false};
	for i = 0, iPlotCount - 1 do
		if bucketOf[i] == nil then
			bucketOf[i] = rest;
			table.insert(rest.plots, i);
		end
	end
	table.insert(buckets, rest);

	-- 每种资源在各桶里的合法格数（__GetOtherResources 已把全图合法格放在 aaPossibleLocs）
	local validTotal = {};
	for _, b in ipairs(buckets) do b.valid = {}; end
	for _, r in ipairs(self.aOtherType) do
		validTotal[r] = #self.aaPossibleLocs[r];
		for _, loc in ipairs(self.aaPossibleLocs[r]) do
			local b = bucketOf[loc.MapIndex];
			b.valid[r] = (b.valid[r] or 0) + 1;
		end
	end

	local weights = self:__BonusPoolWeights();
	local always = {};
	for _, t in ipairs(cfg.Always) do always[t] = true; end

	for _, b in ipairs(buckets) do
		-- 原规则下这个桶里每种资源的期望数量：全图数量 * 该资源合法格落在本桶的比例
		local elig, expect = {}, {};
		local sumExpect = 0;
		local minValid = 1;
		if b.pool then minValid = cfg.MinValidPlots; end
		for _, r in ipairs(self.aOtherType) do
			local v = b.valid[r] or 0;
			if v >= minValid and validTotal[r] > 0 then
				expect[r] = self.iOccurencesPerFrequency * self.iFrequency[r] * v / validTotal[r];
				sumExpect = sumExpect + expect[r];
				table.insert(elig, r);
			end
		end

		-- 抽池
		local pool = {};
		local poolExpect = 0;
		if b.pool then
			local remaining = {};
			for _, r in ipairs(elig) do
				if always[GameInfo.Resources[r].ResourceType] then
					table.insert(pool, r);
					poolExpect = poolExpect + expect[r];
				else
					table.insert(remaining, r);
				end
			end
			local fTarget = fPoolShare * sumExpect;
			while poolExpect < fTarget and #remaining > 0 do
				local iSum = 0;
				local aW = {};
				for k, r in ipairs(remaining) do
					aW[k] = math.max(1, math.floor(weights[r] * 10000 + 0.5));
					iSum = iSum + aW[k];
				end
				local iPick = TerrainBuilder.GetRandomNumber(iSum, "HD Bonus Pool");
				local k = 1;
				while iPick >= aW[k] do
					iPick = iPick - aW[k];
					k = k + 1;
				end
				local r = remaining[k];
				table.remove(remaining, k);
				-- 最后一种如果超出目标比差得还多就不要了
				if #pool > 0 and poolExpect + expect[r] - fTarget > fTarget - poolExpect then
					break;
				end
				table.insert(pool, r);
				poolExpect = poolExpect + expect[r];
			end
		else
			pool = elig;
			poolExpect = sumExpect;
		end

		local fScale = 1;
		if poolExpect > 0 then fScale = sumExpect / poolExpect; end

		-- 合法格少的先放
		table.sort(pool, function(a, c)
			if b.valid[a] ~= b.valid[c] then return b.valid[a] < b.valid[c]; end
			return a < c;
		end);

		local sLog = "";
		local fCarry = 0;
		for _, r in ipairs(pool) do
			local fNum = expect[r] * fScale * self:__BonusPoolMultiplier(r) + fCarry;
			local iNum = math.max(0, math.floor(fNum));
			if b.pool and always[GameInfo.Resources[r].ResourceType] then iNum = math.max(iNum, cfg.AlwaysMin); end
			fCarry = fNum - iNum;
			local eResourceType = self.eResourceType[r];
			local aLocs = {};
			for _, i in ipairs(b.plots) do
				local pPlot = Map.GetPlotByIndex(i);
				if ResourceBuilder.CanHaveResource(pPlot, eResourceType) and self:__CheckResources(pPlot, eResourceType) then
					local fScore = 500 / ((ResourceBuilder.GetAdjacentResourceCount(pPlot) + 1) * 1.1);
					fScore = fScore + TerrainBuilder.GetRandomNumber(100, "Resource Placement Score Adjust");
					table.insert(aLocs, {MapIndex = i, Score = fScore});
				end
			end
			table.sort(aLocs, function(a, c) return a.Score > c.Score; end);
			local iPlaced = 0;
			for k = 1, math.min(iNum, #aLocs) do
				ResourceBuilder.SetResourceType(Map.GetPlotByIndex(aLocs[k].MapIndex), eResourceType, 1);
				iPlaced = iPlaced + 1;
			end
			sLog = sLog .. GameInfo.Resources[r].ResourceType .. "=" .. iPlaced .. "/" .. iNum .. ",";
		end
		print("RESPOOL|" .. tostring(b.id) .. "|plots=" .. #b.plots .. "|elig=" .. #elig .. "|pool=" .. #pool
			.. "|share=" .. string.format("%.3f", (sumExpect > 0 and poolExpect / sumExpect) or 0) .. "|" .. sLog);
	end
end
-- HD 加成资源池 end
------------------------------------------------------------------------------
function ResourceGenerator:__ScorePlots(iResourceIndex)

	local iW, iH;
	iW, iH = Map.GetGridSize();

	-- Clear all earlier entries (some might not be valid if resources have been placed
	for k, v in pairs(self.aaPossibleLocs[iResourceIndex]) do
		self.aaPossibleLocs[iResourceIndex][k] = nil;
	end

	for x = 0, iW - 1 do
		for y = 0, iH - 1 do
			local i = y * iW + x;
			local pPlot = Map.GetPlotByIndex(i);
			if (ResourceBuilder.CanHaveResource(pPlot, self.eResourceType[iResourceIndex])) then
				if (self:__CheckResources(pPlot, self.eResourceType[iResourceIndex])) then
					row = {};
					row.MapIndex = i;
					row.Score = 500;
					row.Score = row.Score / ((ResourceBuilder.GetAdjacentResourceCount(pPlot) + 1) * 1.1);
					row.Score = row.Score + TerrainBuilder.GetRandomNumber(100, "Resource Placement Score Adjust");
					table.insert (self.aaPossibleLocs[iResourceIndex], row);
				end
			end
		end
	end
end
------------------------------------------------------------------------------
function ResourceGenerator:__GetWaterOtherResources()
	self.aOtherTypeWater = {};
	-- Find the other resources
    for row = 0, self.iResourcesInDB do
		local index  =self.aIndex[row];
		if (self.eResourceClassType[index] ~= nil) then
			if (self.eResourceClassType[index] ~= "RESOURCECLASS_STRATEGIC" and self.eResourceClassType[index] ~= "RESOURCECLASS_LUXURY" and self.eResourceClassType[index] ~= "RESOURCECLASS_ARTIFACT") then
				if(self.iSeaFrequency[index] > 0) then
					table.insert(self.aOtherTypeWater, index);
				end
			end
		end
	end

	-- Shuffle the table
	self.aOtherTypeWater = GetShuffledCopyOfTable(self.aOtherTypeWater);

	local iW, iH;
	iW, iH = Map.GetGridSize();

	local iBaseScore = 1;
	self.iTotalValidPlots = 0;
	local iSize = #self.aOtherTypeWater;
	local iPlotCount = Map.GetPlotCount();
	for i = 0, iPlotCount - 1 do
		local pPlot = Map.GetPlotByIndex(i);
		local bCanHaveSomeResource = false;

		-- See which resources can appear here
		for iI = 1, iSize do
			if (ResourceBuilder.CanHaveResource(pPlot, self.eResourceType[self.aOtherTypeWater[iI]])) then
				if (self:__CheckResources(pPlot, self.eResourceType[self.aOtherTypeWater[iI]])) then
					row = {};
					row.MapIndex = i;
					row.Score = iBaseScore;
					table.insert (self.aaPossibleWaterLocs[self.aOtherTypeWater[iI]], row);
					bCanHaveSomeResource = true;
				end
			end
		end

		if (bCanHaveSomeResource == true) then
			self.iTotalValidPlots = self.iTotalValidPlots + 1;
		end
	end

	for iI = 1, iSize do
		row = {};
		row.ResourceIndex = self.aOtherTypeWater[iI];
		row.NumEntries = #self.aaPossibleWaterLocs[iI];
		table.insert (self.aWaterResourcePlacementOrder, row);
	end

	table.sort (self.aWaterResourcePlacementOrder, function(a, b) return a.NumEntries < b.NumEntries; end);
	self.iFrequencyTotalWater = 0;

    for i, row in ipairs(self.aOtherTypeWater) do
		self.iFrequencyTotalWater = self.iFrequencyTotalWater + self.iSeaFrequency[row];
	end

	--print ("Total frequency: " .. tostring(self.iFrequencyTotalWater));

	-- Compute how many of each resource to place
	self.iOccurencesPerFrequency = (self.iTargetPercentage / 100 ) * self.iTotalValidPlots * (100 - self.iStrategicPercentage - self.iLuxuryPercentage) / 100 / self.iFrequencyTotalWater * self.iWaterBonus;

	--print ("Occurrences per frequency: " .. tostring(self.iOccurencesPerFrequency));

	self:__PlaceWaterOtherResources();
end
------------------------------------------------------------------------------
function ResourceGenerator:__PlaceWaterOtherResources()

    for i, row in ipairs(self.aWaterResourcePlacementOrder) do

		local eResourceType = self.eResourceType[row.ResourceIndex]

		local iNumToPlace;

		-- Compute how many to place
		iNumToPlace = self.iOccurencesPerFrequency * self.iSeaFrequency[row.ResourceIndex];
	
		-- Score possible locations
		self:__ScoreWaterPlots(row.ResourceIndex);
	
		-- Sort and take best score
		table.sort (self.aaPossibleWaterLocs[row.ResourceIndex], function(a, b) return a.Score > b.Score; end);

		for iI = 1, iNumToPlace do
			if (iI <= #self.aaPossibleWaterLocs[row.ResourceIndex]) then
				local iMapIndex = self.aaPossibleWaterLocs[row.ResourceIndex][iI].MapIndex;
				local iScore = self.aaPossibleWaterLocs[row.ResourceIndex][iI].Score;

					-- Place at this location
				local pPlot = Map.GetPlotByIndex(iMapIndex);
				ResourceBuilder.SetResourceType(pPlot, eResourceType, 1);
--				print ("   Placed at (" .. tostring(pPlot:GetX()) .. ", " .. tostring(pPlot:GetY()) .. ") with score of " .. tostring(iScore));
			end
		end
	end
end
------------------------------------------------------------------------------
function ResourceGenerator:__ScoreWaterPlots(iResourceIndex)

	local iW, iH;
	iW, iH = Map.GetGridSize();

	-- Clear all earlier entries (some might not be valid if resources have been placed
	for k, v in pairs(self.aaPossibleWaterLocs[iResourceIndex]) do
		self.aaPossibleWaterLocs[iResourceIndex][k] = nil;
	end

	for x = 0, iW - 1 do
		for y = 0, iH - 1 do
			local i = y * iW + x;
			local pPlot = Map.GetPlotByIndex(i);
			if (ResourceBuilder.CanHaveResource(pPlot, self.eResourceType[iResourceIndex])) then
				if (self:__CheckResources(pPlot, self.eResourceType[iResourceIndex])) then
					row = {};
					row.MapIndex = i;
					row.Score = 500;
					row.Score = row.Score / ((ResourceBuilder.GetAdjacentResourceCount(pPlot) + 1) * 1.1);
					row.Score = row.Score + TerrainBuilder.GetRandomNumber(100, "Resource Placement Score Adjust");
					table.insert (self.aaPossibleWaterLocs[iResourceIndex], row);
				end
			end
		end
	end
end
------------------------------------------------------------------------------
function ResourceGenerator:__RemoveOtherDuplicateResources()

	local iW, iH;
	iW, iH = Map.GetGridSize();

	for x = 0, iW - 1 do
		for y = 0, iH - 1 do
			local i = y * iW + x;
			local pPlot = Map.GetPlotByIndex(i);
			if(pPlot:GetResourceCount() > 0) then
				for row = 0, self.iResourcesInDB do
					local index = self.aIndex[row];
					
					if (self.eResourceClassType[index] ~= "RESOURCECLASS_STRATEGIC" and self.eResourceClassType[index] ~= "RESOURCECLASS_LUXURY" and self.eResourceClassType[index] ~= "RESOURCECLASS_ARTIFACT") then
						if(self.eResourceType[index]  == pPlot:GetResourceTypeHash()) then
							local bRemove = self:__RemoveDuplicateResources(pPlot, self.eResourceType[index]);
							if(bRemove == true) then
								ResourceBuilder.SetResourceType(pPlot, -1);
							end
						end
					end		
				end
			end
		end
	end
end
------------------------------------------------------------------------------
function ResourceGenerator:__RemoveDuplicateResources(plot, eResourceType)
	local iCount = 0;
	
	for direction = 0, DirectionTypes.NUM_DIRECTION_TYPES - 1, 1 do
		local adjacentPlot = Map.GetAdjacentPlot(plot:GetX(), plot:GetY(), direction);
		if (adjacentPlot ~= nil) then
			if(adjacentPlot:GetResourceCount() > 0) then
				if(adjacentPlot:GetResourceTypeHash() == eResourceType) then
					iCount = iCount + 1;
				end
			end
		end
	end

	if(iCount >= 2) then
		return true;
	else
		return false;
	end
end

--by txym
--移除指定地形地貌上资源
function ResourceGenerator:__CheckResources(plot, eResourceType)
	
	if (eResourceType ~= -1 and plot:GetTerrainType() ~= -1 and plot:GetFeatureType() ~= -1 and GameInfo.Resources[eResourceType] ~= nil) then
		for row in GameInfo.HD_BanResourcesOnTerrainsOrFeatures() do
			if row.ResourceType == GameInfo.Resources[eResourceType].ResourceType then
				if row.TerrainType == GameInfo.Terrains[plot:GetTerrainType()].TerrainType then
					if row.FeatureType == GameInfo.Features[plot:GetFeatureType()].FeatureType then
						return false;
					end
				end
			end
		end
	end
	
	return true;
end