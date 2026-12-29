-------------------------
-- Civ 6 Map Utilities --
-------------------------

include "MapEnums.lua"

-------------------------------------------------------------------------------------------
function ApplyTectonics(args, plotTypes)
	local args = args or {};
	local adjustment = args.world_age or 2; -- Default to 4 Billion Years old.
	--
	--
	local extra_mountains = args.extra_mountains or 0;
	local grain_amount = args.grain_amount or 3;
	local adjust_plates = args.adjust_plates or 2.0;
	local shift_plot_types = args.shift_plot_types or false; -- Default to false for tectonics pass. Land/sea already generated.
	local tectonic_islands = args.tectonic_islands or false;
	local iFlags = args.iFlags or {};
	local hills_ridge_flags = args.hills_ridge_flags or iFlags;
	local peaks_ridge_flags = args.peaks_ridge_flags or iFlags;
	local fracXExp = args.fracXExp or -1;
	local fracYExp = args.fracYExp or -1;
    local blendRidge = args.blendRidge or 5;
	local blendFract = args.blendFract or 5;
	
	if adjustment < 3 then
		adjust_plates = adjust_plates * 0.75;
	elseif adjustment > 3 then 
		adjust_plates = adjust_plates * 1.5;
	end
	--
	-- Set values for hills and mountains according to World Age chosen by user.
	-- Apply adjustment to hills and peaks settings.
	local hillsBottom1 = 28 - adjustment;
	local hillsTop1 = 28 + adjustment;
	local hillsBottom2 = 72 - adjustment;
	local hillsTop2 = 72 + adjustment;
	local hillsClumps = 1 + adjustment;
	local hillsNearMountains = 91 - (adjustment * 2) - extra_mountains;
	-- local mountains = 97 - adjustment - extra_mountains; -- original setting
	local mountains = 97 - adjustment - extra_mountains;

	-- Hills and Mountains handled differently according to map size
--	local WorldSizeTypes = {};
--	for row in GameInfo.Worlds() do
	--	WorldSizeTypes[row.Type] = row.ID;
--	end
--	local sizekey = Map.GetWorldSize();
	-- Fractal Grains
--local sizevalues = {
	-- 	[WorldSizeTypes.WORLDSIZE_DUEL]     = 3,
	-- 	[WorldSizeTypes.WORLDSIZE_TINY]     = 3,
	-- 	[WorldSizeTypes.WORLDSIZE_SMALL]    = 4,
	-- 	[WorldSizeTypes.WORLDSIZE_STANDARD] = 4,
	-- 	[WorldSizeTypes.WORLDSIZE_LARGE]    = 5,
	-- 	[WorldSizeTypes.WORLDSIZE_HUGE]		= 5
	-- }; 
	-- local grain = 3;
	-- Tectonics Plate Counts
	--local platevalues = {
	-- 	[WorldSizeTypes.WORLDSIZE_DUEL]		= 6,
	-- 	[WorldSizeTypes.WORLDSIZE_TINY]     = 9,
	-- 	[WorldSizeTypes.WORLDSIZE_SMALL]    = 12,
	-- 	[WorldSizeTypes.WORLDSIZE_STANDARD] = 18,
	-- 	[WorldSizeTypes.WORLDSIZE_LARGE]    = 24,
	-- 	[WorldSizeTypes.WORLDSIZE_HUGE]     = 30
	-- }; 
	local numPlates = 9;
	-- Add in any plate count modifications passed in from the map script.
	numPlates = numPlates * adjust_plates;

	-- Generate fractals to govern hills and mountains
	hillsFrac = Fractal.Create(args.iW, args.iH, grain_amount, iFlags, fracXExp, fracYExp);
	mountainsFrac = Fractal.Create(args.iW, args.iH, grain_amount, iFlags, fracXExp, fracYExp);

	-- for x = 0, args.iW - 1 do
	-- 	local str = ""
	-- 	for y = 0, args.iH - 1 do
	-- 		local mountainVal = mountainsFrac:GetHeight(x, y);
	-- 		str = str .. ' '..tostring(mountainVal)
	-- 	end
	-- 	print(str)
	-- end
	-- print('---------------------------------------------------------------------------------------')
	-- for x = 0, args.iW - 1 do
	-- 	local str = ""
	-- 	for y = 0, args.iH - 1 do
	-- 		local hillVal = hillsFrac:GetHeight(x, y);
	-- 		str = str .. ' '.. tostring(hillVal)
	-- 	end
	-- 	print(str)
	-- end

	-- Use Brian's tectonics method to weave ridgelines in to the fractals.
	hillsFrac:BuildRidges(numPlates, iFlags, blendRidge, blendFract);
	mountainsFrac:BuildRidges(numPlates, peaks_ridge_flags, blendRidge, blendFract);

	-- Get height values for plot types
	local iHillsBottom1 = hillsFrac:GetHeight(hillsBottom1);
	local iHillsTop1 = hillsFrac:GetHeight(hillsTop1);
	local iHillsBottom2 = hillsFrac:GetHeight(hillsBottom2);
	local iHillsTop2 = hillsFrac:GetHeight(hillsTop2);
	local iHillsClumps = mountainsFrac:GetHeight(hillsClumps);
	local iHillsNearMountains = mountainsFrac:GetHeight(hillsNearMountains);
	local iMountainThreshold = mountainsFrac:GetHeight(mountains);
	local iPassThreshold = hillsFrac:GetHeight(hillsNearMountains);

	-- Get height values for tectonic islands
	local iMountain100 = mountainsFrac:GetHeight(100);
	local iMountain99 = mountainsFrac:GetHeight(99);
	local iMountain97 = mountainsFrac:GetHeight(97);
	local iMountain95 = mountainsFrac:GetHeight(95);

	--[[ Activate printout for debugging only.
	print("-"); print("--- Tectonics Readout ---");
	print("- World Age Setting:", args.world_age);
	print("- Mountain Threshold:", mountains);
	print("- Foot Hills Threshold:", hillsNearMountains);
	print("- Clumps of Hills %:", hillsClumps);
	print("- Loose Hills %:", 4 * adjustment);
	print("- Tectonic Plate Count:", numPlates);
	print("- Tectonic Islands?", tectonic_islands);
	print("- MountainThreshold?", iMountainThreshold);
	print("- - - - - - - - - - - - - - - - -");
	]]--

	-- Main loop
	for x = 0, args.iW - 1 do
		for y = 0, args.iH - 1 do
			local mountainVal = mountainsFrac:GetHeight(x, y);
			local hillVal = hillsFrac:GetHeight(x, y);		
			local i = y * args.iW + x + 1;
			if (plotTypes[i] == g_PLOT_TYPE_OCEAN) then
				-- No hills or mountains here, but check for tectonic islands if that setting is active.
				if tectonic_islands then -- Build islands in oceans along tectonic ridge lines
					local mountainVal = mountainsFrac:GetHeight(x, y);
					if (mountainVal == iMountain100) then -- Isolated peak in the ocean
						plotTypes[i] = g_PLOT_TYPE_MOUNTAIN;
					elseif (mountainVal == iMountain99) then
						plotTypes[i] = g_PLOT_TYPE_HILLS;
					elseif (mountainVal == iMountain97) or (mountainVal == iMountain95) then
						plotTypes[i] = g_PLOT_TYPE_LAND;
					end
				end
			else
				if (mountainVal >= iMountainThreshold) then
					if (hillVal >= iPassThreshold) then -- Mountain Pass though the ridgeline
						plotTypes[i] = g_PLOT_TYPE_HILLS;
					else -- Mountain
						plotTypes[i] = g_PLOT_TYPE_MOUNTAIN;
					end
				elseif (mountainVal >= iHillsNearMountains) then
					plotTypes[i] = g_PLOT_TYPE_HILLS; -- Foot hills
				else
					if ((hillVal >= iHillsBottom1 and hillVal <= iHillsTop1) or (hillVal >= iHillsBottom2 and hillVal <= iHillsTop2)) then
						plotTypes[i] = g_PLOT_TYPE_HILLS;
					else
						plotTypes[i] = g_PLOT_TYPE_LAND;
					end
				end
			end
		end
	end
	
	--Remove Random Coastal Mountains
	local plot_size = args.iW*args.iH;
	for x = 0, args.iW - 1 do
		for y = 0, args.iH - 1 do
			local i = y * args.iW + x + 1;
			-- due to the original adjacent mountain count was somehow malfunctioning here, hand write a loop
			if(plotTypes[i] == g_PLOT_TYPE_MOUNTAIN) then
				local iAdjMountainCount = 0;
				for dx=-1,1 do
					for dy=-1,1 do
						if (math.abs(dx+dy) ~= 2) then
							local j = i+dy*args.iW + dx;
							if(j>0 and j<plot_size) then
								--print("i=",i,"j=",j, plotTypes[i], plotTypes[j]);
								if(plotTypes[j] == g_PLOT_TYPE_MOUNTAIN) then
									iAdjMountainCount = iAdjMountainCount + 1;
								end
							end
						end
					end
				end
				-- if in a very mountainous area, bias the mountain threshold by number of adjacent mountains.
				if (iAdjMountainCount > 3) then
					local new_thresh = iMountainThreshold + iAdjMountainCount*4 - 4;
					local mountainVal = mountainsFrac:GetHeight(x, y);
					if (mountainVal < new_thresh) then
						plotTypes[i] = g_PLOT_TYPE_HILLS;
					end
				end
				--print("Removed. X: ", x, " Y: ", y);
			end
		end
	end

	return plotTypes;
end
------------------------------------------------------------------------------
function AddLonelyMountains(plotTypes, mountainRatio)
	local iW, iH = Map.GetGridSize();
	local iTotalLandPlots= 0;
	local iTotalMountains = 0;
	local vIndices = {};

	for iX = 0, iW - 1 do
		for iY = 0, iH - 1 do
			local index = (iY * iW) + iX;

			if plotTypes[index] ~= g_PLOT_TYPE_OCEAN then
				iTotalLandPlots = iTotalLandPlots + 1;

				if (plotTypes[index] == g_PLOT_TYPE_MOUNTAIN) then
					iTotalMountains = iTotalMountains + 1;
				else
					table.insert(vIndices, index);
				end
			end
		end
	end

	local iExistingRatio = iTotalLandPlots / iTotalMountains;
	print("Existing Ratio", iExistingRatio);

	local iNewMountains = math.floor(iTotalLandPlots / mountainRatio) - iTotalMountains;
	if (iNewMountains >= 0) then
		print("New Mountains ", iNewMountains);
	else
		iNewMountains = 0;
	end
	
	local iMountainsSet = 0;
	local aShuffledIndices =  GetShuffledCopyOfTable(vIndices);
	for i, index in ipairs(aShuffledIndices) do
		local pPlot = Map.GetPlotByIndex(index);

		if(CanAddLonelyMountains(plotTypes, pPlot) ) then
			iMountainsSet = iMountainsSet + 1;
			plotTypes[index] = g_PLOT_TYPE_MOUNTAIN;
		end

		if (iMountainsSet > iNewMountains) then
			break;
		end;
	end

	print("Mountain Set", iMountainsSet);

	return plotTypes;
end

------------------------------------------------------------------------------
-- HD：打散成片的丘陵。在 AddTerrainFromContinents 之后、AddRivers 之前调用：
-- 前者会沿大陆交界再撒一遍丘陵，放在它前面会被抵消。
-- args.maxNeighbors：一格丘陵周围最多留几格丘陵，默认 2。
-- args.move：true 时把多出来的丘陵挪到 2～4 格外的空旷平地，丘陵总量基本不变；false 时直接改成平地。
-- 从最密的开始处理，同样密的顺序由地图随机数决定。不动水面和山脉。
-- 直接改地图上的地形；plotTypes 和 terrainTypes 一起更新，后面的悬崖要用。
function ScatterHills(plotTypes, terrainTypes, args)
	args = args or {};
	local iMax = args.maxNeighbors or 2;
	local bMove = args.move;
	local iW, iH = Map.GetGridSize();
	local iNumPlots = iW * iH;
	local tNeighbors = {};
	local tHills = {};
	local tFlat = {};
	local iMoved, iFlattened = 0, 0;

	for i = 0, iNumPlots - 1 do
		local pPlot = Map.GetPlotByIndex(i);
		if pPlot:IsHills() then
			tHills[i] = true;
		elseif not pPlot:IsWater() and not pPlot:IsMountain() then
			tFlat[i] = true;
		end
	end

	local function Neighbors(index)
		local list = tNeighbors[index];
		if list == nil then
			list = {};
			local pPlot = Map.GetPlotByIndex(index);
			for direction = 0, DirectionTypes.NUM_DIRECTION_TYPES - 1, 1 do
				local pAdjacent = Map.GetAdjacentPlot(pPlot:GetX(), pPlot:GetY(), direction);
				if pAdjacent ~= nil then
					table.insert(list, pAdjacent:GetIndex());
				end
			end
			tNeighbors[index] = list;
		end
		return list;
	end

	local function CountHills(index)
		local iCount = 0;
		for _, j in ipairs(Neighbors(index)) do
			if tHills[j] then
				iCount = iCount + 1;
			end
		end
		return iCount;
	end

	-- 平地、旁边最多 1 格丘陵，而且放上去以后旁边的丘陵也不超标
	local function CanPlace(index)
		if not tFlat[index] or CountHills(index) > 1 then
			return false;
		end
		for _, j in ipairs(Neighbors(index)) do
			if tHills[j] and CountHills(j) >= iMax then
				return false;
			end
		end
		return true;
	end

	local function SetHills(index, bHills)
		tHills[index] = bHills or nil;
		tFlat[index] = (not bHills) or nil;
	end

	-- 由近到远找一圈，近的一圈有合适的就在里面随机挑一格
	local function FindNewPlace(index)
		local tSeen = {[index] = true};
		local ring = {index};
		for iDistance = 1, 4 do
			local nextRing = {};
			local candidates = {};
			for _, i in ipairs(ring) do
				for _, j in ipairs(Neighbors(i)) do
					if not tSeen[j] then
						tSeen[j] = true;
						table.insert(nextRing, j);
						if iDistance >= 2 and CanPlace(j) then
							table.insert(candidates, j);
						end
					end
				end
			end
			if #candidates > 0 then
				return candidates[1 + TerrainBuilder.GetRandomNumber(#candidates, "Scatter Hills - Lua")];
			end
			ring = nextRing;
		end
		return nil;
	end

	for iLevel = 6, iMax + 1, -1 do
		local crowded = {};
		for i = 0, iNumPlots - 1 do
			if tHills[i] and CountHills(i) == iLevel then
				table.insert(crowded, i);
			end
		end
		for _, i in ipairs(GetShuffledCopyOfTable(crowded)) do
			-- 旁边的刚被处理过，可能已经不挤了；还超标的留给下一档
			if CountHills(i) == iLevel then
				SetHills(i, false);
				local iNew = nil;
				if bMove then
					iNew = FindNewPlace(i);
				end
				if iNew ~= nil then
					SetHills(iNew, true);
					iMoved = iMoved + 1;
				else
					iFlattened = iFlattened + 1;
				end
			end
		end
	end

	-- 最后一次写进地图。边读边写会让引擎反复重算，巨大尺寸要多花二十多秒
	for i = 0, iNumPlots - 1 do
		local pPlot = Map.GetPlotByIndex(i);
		if tHills[i] and not pPlot:IsHills() then
			terrainTypes[i] = pPlot:GetTerrainType() + g_TERRAIN_BASE_TO_HILLS_DELTA;
			plotTypes[i] = g_PLOT_TYPE_HILLS;
			TerrainBuilder.SetTerrainType(pPlot, terrainTypes[i]);
		elseif tFlat[i] and pPlot:IsHills() then
			terrainTypes[i] = pPlot:GetTerrainType() - g_TERRAIN_BASE_TO_HILLS_DELTA;
			plotTypes[i] = g_PLOT_TYPE_LAND;
			TerrainBuilder.SetTerrainType(pPlot, terrainTypes[i]);
		end
	end

	print("Scatter Hills: moved ", iMoved, " flattened ", iFlattened);

	return plotTypes;
end

------------------------------------------------------------------------------
function CanAddLonelyMountains(plotTypes, plot)
	local iX = plot:GetX();
	local iY = plot:GetY();

	if(plotTypes[plot:GetIndex()] == g_PLOT_TYPE_OCEAN or plotTypes[plot:GetIndex()] == g_PLOT_TYPE_MOUNTAIN) then
		return false
	end

	for direction = 0, DirectionTypes.NUM_DIRECTION_TYPES - 1, 1 do
		adjacentPlot = Map.GetAdjacentPlot(iX, iY, direction);

		if (adjacentPlot ~= nil) then
			if (plotTypes[adjacentPlot:GetIndex()] == g_PLOT_TYPE_OCEAN) then
				return false;
			end

			if (plotTypes[adjacentPlot:GetIndex()] == g_PLOT_TYPE_MOUNTAIN) then
				return false;
			end
		else
			return false
		end
	end

	return true
end

------------------------------------------------------------------------------
function RemoveCoastalMountains(plotTypes, terrainTypes)
	local mountainsTransformed = 0;
	local iW, iH = Map.GetGridSize();
	
	for iX = 0, iW - 1 do
		for iY = 0, iH - 1 do
			local index = (iY * iW) + iX;

			if plotTypes[index] == g_PLOT_TYPE_MOUNTAIN then
				-- print('mountain', iX, " ", iY);
				if IsAdjacentToShallowWater(terrainTypes, iX, iY) then
					plotTypes[index] = g_PLOT_TYPE_HILLS;
					mountainsTransformed = mountainsTransformed + 1;
					print(iX, " ", iY);
				end
			end
		end
	end

	AreaBuilder.Recalculate();
	local biggest_area = Areas.FindBiggestArea(false);
		
	-- Printout for debug use only
	print("- Mountains Transformed: ", mountainsTransformed);
	print("- - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -");

	return plotTypes;
end
------------------------------------------------------------------------------
function AddCliffs(plotTypes, terrainTypes)
	local iW, iH = Map.GetGridSize();
	for iX = 0, iW - 1 do
		for iY = 0, iH - 1 do
			local index = (iY * iW) + iX;
			if (plotTypes[index] == g_PLOT_TYPE_HILLS and AdjacentToSaltWater(iX, iY) == true and IsAdjacentToIce(iX, iY) ==  false) then
				if(IsAdjacentToRiver(iX, iY) == false) then
					local pPlot = Map.GetPlotByIndex(index);
					local area = pPlot:GetArea();
					if (area:GetPlotCount() > 1 and not area:HasNoFlatCoast()) then
						SetCliff(terrainTypes, iX, iY);
					end
				end
			end
		end
	end
end
------------------------------------------------------------------------------
function SetCliff(terrainTypes, iX, iY)
	local iW, iH = Map.GetGridSize();
	local adjacentPlot;	
	local pPlot = Map.GetPlot(iX,iY);

	for direction = 0, DirectionTypes.NUM_DIRECTION_TYPES - 1, 1 do
		adjacentPlot = Map.GetAdjacentPlot(iX, iY, direction);
		if (adjacentPlot ~= nil) then
			if (adjacentPlot:IsWater() == true) then
				if(direction == DirectionTypes.DIRECTION_NORTHEAST) then
					TerrainBuilder.SetNEOfCliff(adjacentPlot, true);
				elseif(direction == DirectionTypes.DIRECTION_EAST) then
					TerrainBuilder.SetWOfCliff(pPlot, true); 
				elseif(direction == DirectionTypes.DIRECTION_SOUTHEAST) then
					TerrainBuilder.SetNWOfCliff(pPlot, true); 
				elseif(direction == DirectionTypes.DIRECTION_SOUTHWEST) then
					TerrainBuilder.SetNEOfCliff(pPlot, true); 
				elseif(direction == DirectionTypes.DIRECTION_WEST) then
					TerrainBuilder.SetWOfCliff(adjacentPlot, true); 
				elseif(direction == DirectionTypes.DIRECTION_NORTHWEST) then
					TerrainBuilder.SetNWOfCliff(adjacentPlot, true); 
				end
			end
		end
	end
end