-- 等价性测试：Gameplay/RegionalYields.lua，改动前（versions/RegionalYields_before.lua）对比当前仓库版本。
-- 两个文件整份载入，各放进一个独立环境，喂同一个桩世界。先触发 Events.LoadGameViewStateDone
-- （→ Initialize → InitRegionalBuildingList + 注册事件），然后驱动每回合事件
-- （PlayerTurnStarted / OnPlayerTurnEnded / HD_RefreshRegionalYieldIfPending → RefreshRegionalYieldIfPending →
-- RefreshRegionalYield）、各种"待刷新"事件和直接调用 Utils.RefreshRegionalYield，中间穿插相同的世界变化。
-- 逐条比较：每次 Utils.BinaryCompress 调用（数值、格子、键）、每次 city:SetProperty（深比较）、
-- Utils.RegionalBuildingList、最终城市属性；报错也要两边一致。
-- Utils.IsDistrictType / Utils.GetDistrictIndex 用的是 HD_Common.lua 里的原文（H_HDCOMMON）。
-- 由 run.lua 设置的全局：H_ORIG、H_NEW、H_HDCOMMON（源码文本）、H_SEED、H_N。

R = { mismatches = {}, stats = {} }
local S = { scenarios = 0, edge = 0, random = 0, refreshes = 0, bc = 0, setprop = 0, events = 0,
	nonempty_records = 0, buildings_in_list = 0 }
local CNT = { "print", "lookup", "dist", "getDistrict", "isDistrictType", "replacesRows", "getProperty" }
for _, k in ipairs(CNT) do S["o_" .. k] = 0; S["n_" .. k] = 0 end
R.stats = S

local MAPW, MAPH = 24, 16
local YIELDS = { "YIELD_FOOD", "YIELD_PRODUCTION", "YIELD_GOLD", "YIELD_SCIENCE", "YIELD_CULTURE", "YIELD_FAITH" }
local DISTRICT_POOL = { "DISTRICT_CITY_CENTER", "DISTRICT_NEIGHBORHOOD", "DISTRICT_MBANZA", "DISTRICT_ROYAL_SOCIETY_NBH",
	"DISTRICT_INDUSTRIAL_ZONE", "DISTRICT_HANSA", "DISTRICT_COMMERCIAL_HUB", "DISTRICT_SUGUBA", "DISTRICT_CAMPUS",
	"DISTRICT_HOLY_SITE", "DISTRICT_LAVRA", "DISTRICT_WONDER", "DISTRICT_AQUEDUCT", "DISTRICT_BATH", "DISTRICT_DAM" }
local REPLACES = { { "DISTRICT_MBANZA", "DISTRICT_NEIGHBORHOOD" }, { "DISTRICT_ROYAL_SOCIETY_NBH", "DISTRICT_NEIGHBORHOOD" },
	{ "DISTRICT_HANSA", "DISTRICT_INDUSTRIAL_ZONE" }, { "DISTRICT_SUGUBA", "DISTRICT_COMMERCIAL_HUB" },
	{ "DISTRICT_LAVRA", "DISTRICT_HOLY_SITE" }, { "DISTRICT_BATH", "DISTRICT_AQUEDUCT" },
	{ "DISTRICT_GHOST_NBH", "DISTRICT_NEIGHBORHOOD" } }    -- last one: unique district missing from Districts
local REG_DISTRICTS = { "DISTRICT_INDUSTRIAL_ZONE", "DISTRICT_COMMERCIAL_HUB", "DISTRICT_CAMPUS", "DISTRICT_HOLY_SITE",
	"DISTRICT_DAM", "DISTRICT_NEIGHBORHOOD" }
local TECHS = { "TECH_INDUSTRIALIZATION", "TECH_ELECTRICITY", "TECH_COMPUTERS" }
local CIVICS = { "CIVIC_URBANIZATION", "CIVIC_SOCIAL_MEDIA" }

local TAGS = {
	"HD_SINGLE_BUILDING_EXTRA_REGIONAL_RANGE_", "HD_SINGLE_DISTRICT_EXTRA_REGIONAL_RANGE_",
	"HD_SINGLE_BUILDING_PROVIDE_REGIONAL_YIELD_BONUS_", "HD_SINGLE_DISTRICT_PROVIDE_REGIONAL_YIELD_BONUS_",
	"HD_ALL_DISTRICTS_PROVIDE_REGIONAL_YIELD_SCALING_FACTOR_", "HD_SINGLE_DISTRICT_PROVIDE_REGIONAL_YIELD_SCALING_FACTOR_",
	"HD_ALL_DISTRICTS_RECEIVE_REGIONAL_YIELD_SCALING_FACTOR_", "HD_SINGLE_DISTRICT_RECEIVE_REGIONAL_YIELD_SCALING_FACTOR_" }

-- ---------------------------------------------------------------- scenario data
local function genGameInfo(rng, opts)
	local gi = {}
	-- Districts in random index order; optionally without DISTRICT_NEIGHBORHOOD
	local ds = {}
	for _, d in ipairs(DISTRICT_POOL) do
		if d == "DISTRICT_CITY_CENTER" or d == "DISTRICT_WONDER" or rng:chance(0.85) then
			if not (opts.noNeighborhood and d == "DISTRICT_NEIGHBORHOOD") then table.insert(ds, d) end
		end
	end
	if opts.forceUniqueNbh then
		for _, d in ipairs({ "DISTRICT_NEIGHBORHOOD", "DISTRICT_MBANZA", "DISTRICT_ROYAL_SOCIETY_NBH" }) do
			local found = false
			for _, x in ipairs(ds) do if x == d then found = true end end
			if not found and not (opts.noNeighborhood and d == "DISTRICT_NEIGHBORHOOD") then table.insert(ds, d) end
		end
	end
	rng:shuffle(ds)
	gi.districts = {}
	for i, d in ipairs(ds) do gi.districts[i] = { DistrictType = d } end
	gi.replaces = {}
	for _, r in ipairs(REPLACES) do
		if rng:chance(0.85) then table.insert(gi.replaces, { CivUniqueDistrictType = r[1], ReplacesDistrictType = r[2] }) end
	end
	rng:shuffle(gi.replaces)
	-- regional buildings
	gi.buildings = { { BuildingType = "BUILDING_MONUMENT", PrereqDistrict = "DISTRICT_CITY_CENTER", Name = "LOC_BUILDING_MONUMENT_NAME" } }
	gi.regYields, gi.regRange = {}, {}
	local nb = opts.nRegional or rng:int(1, 8)
	for b = 1, nb do
		local bt = "BUILDING_REG_" .. b
		local wonder = rng:chance(0.15)
		table.insert(gi.buildings, { BuildingType = bt, IsWonder = wonder, Name = "LOC_" .. bt .. "_NAME",
			PrereqDistrict = (not wonder or rng:chance(0.5)) and rng:pick(REG_DISTRICTS) or nil })
		table.insert(gi.regRange, { BuildingType = bt, RegionalRange = rng:int(2, 7) })
		local ny = rng:int(1, 3)
		for _ = 1, ny do
			table.insert(gi.regYields, { BuildingType = bt, YieldType = rng:pick(YIELDS),
				YieldChange = rng:pick({ 0, 1, 1, 2, 2, 3, 4, 5, 1.5, 6 }), RequiresPower = rng:chance(0.3),
				PrereqTech = rng:chance(0.3) and rng:pick(TECHS) or nil, PrereqCivic = rng:chance(0.2) and rng:pick(CIVICS) or nil })
		end
	end
	if opts.nRegional == 0 then gi.regYields = {} end
	rng:shuffle(gi.buildings)
	rng:shuffle(gi.regYields)
	gi.yieldTypes = {}
	-- all yield types present (as in HD's DB); the edge set "yield type missing" drops one, which makes both
	-- variants raise the same "nil + number" error in the receive loop
	for _, y in ipairs(YIELDS) do
		if not (opts.missingYieldType and y == "YIELD_GOLD") then table.insert(gi.yieldTypes, { YieldType = y }) end
	end
	rng:shuffle(gi.yieldTypes)
	return gi
end

local function hexDist(x1, y1, x2, y2)    -- odd-r offset coordinates -> cube distance
	local function cube(x, y) local q = x - (y - (y % 2)) / 2; return q, y, -q - y end
	local a1, b1, c1 = cube(x1, y1)
	local a2, b2, c2 = cube(x2, y2)
	return math.max(math.abs(a1 - a2), math.abs(b1 - b2), math.abs(c1 - c2))
end

local function genCityProps(rng, gi)
	local props = {}
	local n = rng:int(0, 6)
	for _ = 1, n do
		local tag = rng:pick(TAGS)
		local key
		local b = rng:pick(gi.buildings).BuildingType
		local d = rng:pick(REG_DISTRICTS)
		if rng:chance(0.2) then d = "DISTRICT_WONDER" end
		local y = rng:pick(YIELDS)
		if tag:find("EXTRA_REGIONAL_RANGE") then
			key = tag .. (tag:find("BUILDING") and b or d)
			props[key] = rng:pick({ 0, 1, 1, 2, -1, 3 })
		elseif tag:find("PROVIDE_REGIONAL_YIELD_BONUS") then
			key = tag .. (tag:find("BUILDING") and b or d) .. "_" .. y .. (rng:chance(0.3) and "_POWERED" or "")
			props[key] = rng:pick({ 0, 1, 2, 3, -2, -10 })
		elseif tag:find("^HD_ALL") then
			props[tag .. y] = rng:pick({ 0, 25, 50, 100, -50, -100, -150, 33 })
		else
			props[tag .. d .. "_" .. y] = rng:pick({ 0, 25, 50, 100, -50, -100, -150, 33 })
		end
	end
	return props
end

local function genScenario(rng, opts)
	opts = opts or {}
	local sc = { gi = genGameInfo(rng, opts), players = {} }
	local regIdx = {}            -- regional building positions in gi.buildings (0-based index)
	for i, b in ipairs(sc.gi.buildings) do if b.BuildingType:find("^BUILDING_REG_") then table.insert(regIdx, i - 1) end end
	local districtIdx = {}
	for i, d in ipairs(sc.gi.districts) do districtIdx[d.DistrictType] = i - 1 end
	sc.unknownDistrictType = #sc.gi.districts + 5      -- a district type id not in GameInfo
	local nPlayers = opts.nPlayers or rng:int(1, 3)
	local cityId = 0
	for pid = 0, nPlayers - 1 do
		local p = { cities = {}, techs = {}, civics = {} }
		for i = 0, #TECHS - 1 do p.techs[i] = rng:chance(0.5) end
		for i = 0, #CIVICS - 1 do p.civics[i] = rng:chance(0.5) end
		local nCities = opts.nCities or rng:int(0, 7)
		for _ = 1, nCities do
			cityId = cityId + 1
			local cx, cy = rng:int(0, MAPW - 1), rng:int(0, MAPH - 1)
			local c = { id = cityId * 65536 + pid, x = cx, y = cy, name = "LOC_CITY_" .. cityId, b = {}, props = genCityProps(rng, sc.gi),
				powered = rng:chance(0.5), noPlot = (opts.nilCityPlot and rng:chance(0.3)) or false, districts = {} }
			for _, bi in ipairs(regIdx) do
				if rng:chance(opts.buildingChance or 0.35) then
					c.b[bi] = { pillaged = rng:chance(opts.pillageChance or 0.15),
						loc = rng:int(0, MAPH - 1) * MAPW + rng:int(0, MAPW - 1) }
				end
			end
			-- districts: city center first (index order like the engine), then random others / nil slots
			table.insert(c.districts, { t = districtIdx["DISTRICT_CITY_CENTER"], x = cx, y = cy, complete = true, pillaged = false })
			local nd = opts.nDistricts or rng:int(0, 6)
			for _ = 1, nd do
				if rng:chance(0.08) then
					table.insert(c.districts, false)                          -- GetDistrictByIndex -> nil
				else
					local dt
					if rng:chance(0.45) then
						dt = rng:pick({ "DISTRICT_NEIGHBORHOOD", "DISTRICT_MBANZA", "DISTRICT_ROYAL_SOCIETY_NBH" })
					else
						dt = rng:pick(DISTRICT_POOL)
					end
					local t = districtIdx[dt]
					if t == nil then t = rng:chance(0.5) and sc.unknownDistrictType or districtIdx["DISTRICT_CAMPUS"] or 1 end
					table.insert(c.districts, { t = t, x = math.max(0, math.min(MAPW - 1, cx + rng:int(-3, 3))),
						y = math.max(0, math.min(MAPH - 1, cy + rng:int(-3, 3))),
						complete = rng:chance(0.75), pillaged = rng:chance(0.2) })
				end
			end
			if opts.noDistricts then c.districts = {} end
			table.insert(p.cities, c)
		end
		sc.players[pid] = p
	end
	-- steps
	sc.steps = {}
	local nSteps = opts.nSteps or rng:int(2, 9)
	local turnEvents = { "PlayerTurnStarted", "OnPlayerTurnEnded", "HD_RefreshRegionalYieldIfPending" }
	local pendEvents = { "BuildingAddedToMap", "BuildingPillageStateChanged", "DistrictAddedToMap", "DistrictRemovedFromMap",
		"CityAddedToMap", "GovernorEstablished", "GovernorPromoted", "GovernorChanged", "GovernmentPolicyChanged",
		"UnitGreatPersonActivated", "InfluenceGiven", "PlayerResourceChanged", "ImprovementAddedToMap",
		"ImprovementRemovedFromMap", "ResearchCompleted", "CivicCompleted", "HD_RefreshPlayerResourceDetectIfPending" }
	for _ = 1, nSteps do
		local pid = rng:int(0, nPlayers - 1)
		local r = rng:int(1, 10)
		if r <= 3 then
			table.insert(sc.steps, { kind = "mutate", pid = pid, what = rng:int(1, 7), a = rng:int(1, 1000), b = rng:int(1, 1000), seed = rng:next() })
			table.insert(sc.steps, { kind = "pend", name = rng:pick(pendEvents), pid = pid, imprPid = rng:pick({ pid, -1, "nil" }) })
		elseif r <= 4 then
			table.insert(sc.steps, { kind = "pend", name = rng:pick(pendEvents), pid = pid, imprPid = rng:pick({ pid, -1, "nil" }) })
		elseif r <= 5 then
			table.insert(sc.steps, { kind = "direct", pid = pid })
		end
		table.insert(sc.steps, { kind = "turn", name = rng:pick(turnEvents), pid = pid })
	end
	return sc
end

-- ---------------------------------------------------------------- world (one per variant)
local function newWorld(sc)
	local W = { log = {}, c = {}, players = {}, cities = {}, prints = 0 }
	for _, k in ipairs(CNT) do W.c[k] = 0 end
	local function L(s) table.insert(W.log, s) end
	local plots = {}
	local function plotByIndex(i)
		if i == nil or i < 0 or i >= MAPW * MAPH then return nil end
		if not plots[i] then
			local p = { i = i, x = i % MAPW, y = math.floor(i / MAPW) }
			function p:GetX() return self.x end
			function p:GetY() return self.y end
			function p:GetIndex() return self.i end
			plots[i] = p
		end
		return plots[i]
	end
	W.Map = {
		GetPlotByIndex = plotByIndex,
		GetPlot = function(x, y)
			if x < 0 or y < 0 or x >= MAPW or y >= MAPH then return nil end
			if W.noPlotAt and W.noPlotAt[x .. "," .. y] then return nil end
			return plotByIndex(y * MAPW + x)
		end,
		GetPlotDistance = function(x1, y1, x2, y2) W.c.dist = W.c.dist + 1; return hexDist(x1, y1, x2, y2) end,
	}
	W.noPlotAt = {}
	local function newDistrict(d)
		if not d then return false end
		local o = { t = d.t, x = d.x, y = d.y, complete = d.complete, pillaged = d.pillaged }
		function o:GetType() return self.t end
		function o:IsComplete() return self.complete end
		function o:IsPillaged() return self.pillaged end
		function o:GetX() return self.x end
		function o:GetY() return self.y end
		return o
	end
	local function newCity(pid, c)
		local city = { id = c.id, x = c.x, y = c.y, name = c.name, b = T.copy(c.b), props = T.copy(c.props), powered = c.powered, ds = {} }
		for i, d in ipairs(c.districts) do city.ds[i] = newDistrict(d) end
		if c.noPlot then W.noPlotAt[c.x .. "," .. c.y] = true end
		local bl = {}
		function bl:HasBuilding(i) return city.b[i] ~= nil end
		function bl:IsPillaged(i) return city.b[i] ~= nil and city.b[i].pillaged end
		function bl:GetBuildingLocation(i) return city.b[i] and city.b[i].loc or -1 end
		local dl = {}
		function dl:GetNumDistricts() return #city.ds end
		function dl:GetDistrictByIndex(i) W.c.getDistrict = W.c.getDistrict + 1; return city.ds[i + 1] or nil end
		function city:GetBuildings() return bl end
		function city:GetDistricts() return dl end
		function city:GetID() return self.id end
		function city:GetOwner() return pid end
		function city:GetName() return self.name end
		function city:GetX() return self.x end
		function city:GetY() return self.y end
		function city:GetProperty(k) W.c.getProperty = W.c.getProperty + 1; return self.props[k] end
		function city:SetProperty(k, v)
			L("City" .. self.id .. ".SetProperty " .. k .. " = " .. T.ser(v))
			self.props[k] = T.copy(v)
		end
		W.cities[city.id] = city
		return city
	end
	W.newCity = newCity
	for pid, p in pairs(sc.players) do
		local pl = { techs = T.copy(p.techs), civics = T.copy(p.civics), cities = {} }
		for _, c in ipairs(p.cities) do table.insert(pl.cities, newCity(pid, c)) end
		local cl = { Members = function() return ipairs(pl.cities) end }
		function pl:GetCities() return cl end
		local te = { HasTech = function(_, i) return pl.techs[i] == true end }
		local cu = { HasCivic = function(_, i) return pl.civics[i] == true end }
		function pl:GetTechs() return te end
		function pl:GetCulture() return cu end
		W.players[pid] = pl
	end
	W.Locale = { Lookup = function(s) W.c.lookup = W.c.lookup + 1; return tostring(s) end }
	W.print = function() W.c.print = W.c.print + 1 end
	W.Utils = {
		BinaryCompress = function(amount, plot, key)
			L("BinaryCompress " .. T.ser(amount) .. " plot=" .. (plot and plot:GetIndex() or "nil") .. " " .. tostring(key))
		end,
		IsCityFullyPowered = function(playerId, cityId)
			local c = W.cities[cityId]
			return c ~= nil and c.powered == true
		end,
	}
	return W
end

local function applyMutation(W, sc, op)
	local pl = W.players[op.pid]
	local rng = T.newRng(op.seed)
	if not pl or #pl.cities == 0 then return end
	local city = pl.cities[(op.a % #pl.cities) + 1]
	if op.what == 1 then          -- toggle pillage of a regional building / add one
		local bi = (op.b % #sc.gi.buildings)
		if city.b[bi] then city.b[bi].pillaged = not city.b[bi].pillaged
		elseif sc.gi.buildings[bi + 1].BuildingType:find("^BUILDING_REG_") then
			city.b[bi] = { pillaged = false, loc = rng:int(0, MAPW * MAPH - 1) }
		end
	elseif op.what == 2 then      -- district complete / pillage flip
		local d = city.ds[(op.b % math.max(#city.ds, 1)) + 1]
		if d then d.complete = not d.complete; if rng:chance(0.5) then d.pillaged = not d.pillaged end end
	elseif op.what == 3 then      -- city property churn
		for k, v in pairs(genCityProps(rng, sc.gi)) do city.props[k] = v end
	elseif op.what == 4 then      -- tech / civic gained or lost
		pl.techs[op.b % #TECHS] = not pl.techs[op.b % #TECHS]
		pl.civics[op.a % #CIVICS] = not pl.civics[op.a % #CIVICS]
	elseif op.what == 5 then      -- power flip
		city.powered = not city.powered
	elseif op.what == 6 then      -- a new neighborhood next to the city
		local types = {}
		for i, d in ipairs(sc.gi.districts) do
			if d.DistrictType == "DISTRICT_NEIGHBORHOOD" or d.DistrictType == "DISTRICT_MBANZA" or d.DistrictType == "DISTRICT_ROYAL_SOCIETY_NBH" then
				table.insert(types, i - 1)
			end
		end
		if #types > 0 then
			table.insert(city.ds, { t = rng:pick(types), x = math.max(0, math.min(MAPW - 1, city.x + rng:int(-6, 6))),
				y = math.max(0, math.min(MAPH - 1, city.y + rng:int(-6, 6))), complete = true, pillaged = false,
				GetType = function(s) return s.t end, IsComplete = function(s) return s.complete end,
				IsPillaged = function(s) return s.pillaged end, GetX = function(s) return s.x end, GetY = function(s) return s.y end })
		end
	elseif op.what == 7 then      -- remove a city
		table.remove(pl.cities, (op.b % #pl.cities) + 1)
	end
end

local function loadVariant(src, sc, W)
	local C = {}
	local g = sc.gi
	local techs, civics = {}, {}
	for i, t in ipairs(TECHS) do techs[i] = { TechnologyType = t } end
	for i, t in ipairs(CIVICS) do civics[i] = { CivicType = t } end
	local gi = {
		HD_BuildingRegionalYields = T.giTable("HD_BuildingRegionalYields", T.copy(g.regYields), nil, C),
		HD_BuildingRegionalRange = T.giTable("HD_BuildingRegionalRange", T.copy(g.regRange), "BuildingType", C),
		HD_BuildingRegionalYieldTypes = T.giTable("HD_BuildingRegionalYieldTypes", T.copy(g.yieldTypes), "YieldType", C),
		Buildings = T.giTable("Buildings", T.copy(g.buildings), "BuildingType", C),
		Districts = T.giTable("Districts", T.copy(g.districts), "DistrictType", C),
		DistrictReplaces = T.giTable("DistrictReplaces", T.copy(g.replaces), nil, C),
		Technologies = T.giTable("Technologies", techs, "TechnologyType", C),
		Civics = T.giTable("Civics", civics, "CivicType", C),
	}
	local U = W.Utils
	-- verbatim HD_Common.lua Utils.GetDistrictIndex / Utils.IsDistrictType, same GameInfo
	T.loadInto(H_HDCOMMON, "@HD_Common.lua", T.newEnv({ Utils = U, GameInfo = gi }))
	local realIsDistrictType = U.IsDistrictType
	local baseNbh = gi.Districts["DISTRICT_NEIGHBORHOOD"]
	U.IsDistrictType = function(t, target, noUnique)
		W.c.isDistrictType = W.c.isDistrictType + 1
		local r = realIsDistrictType(t, target, noUnique)
		if r and (baseNbh == nil or t ~= baseNbh.Index) then W.uniqueNbhTrue = (W.uniqueNbhTrue or 0) + 1 end
		return r
	end
	local env = T.newEnv({ GameInfo = gi, Players = W.players, Map = W.Map, print = W.print, Locale = W.Locale,
		GameEvents = T.recEvents(), Events = T.recEvents(), ExposedMembers = { DLHD = { Utils = U } } })
	T.loadInto(src, "@RegionalYields.lua", env)
	-- count refreshes reached through RefreshRegionalYieldIfPending (it calls the global by name)
	local f = env.RefreshRegionalYield
	W.refreshViaPending = 0
	env.RefreshRegionalYield = function(...) W.refreshViaPending = W.refreshViaPending + 1; return f(...) end
	W.env, W.C = env, C
	return env
end

local function cityState(W)
	local st = {}
	for id, c in pairs(W.cities) do st[id] = c.props end
	return T.ser(st)
end

local function mismatch(tag, msg) table.insert(R.mismatches, tag .. ": " .. msg) end

local function runScenario(tag, sc)
	local Wo, Wn = newWorld(sc), newWorld(sc)
	local eo, en = loadVariant(H_ORIG, sc, Wo), loadVariant(H_NEW, sc, Wn)
	local function check(where)
		local i, a, b = T.diffLog(Wo.log, Wn.log)
		if i then mismatch(tag, where .. " log#" .. i .. " orig=" .. tostring(a) .. " | new=" .. tostring(b)); return false end
		if cityState(Wo) ~= cityState(Wn) then mismatch(tag, where .. " final city properties differ"); return false end
		return true
	end
	local function both(fn)
		local okO, errO = pcall(fn, eo, Wo)
		local okN, errN = pcall(fn, en, Wn)
		if okO ~= okN or (not okO and T.normErr(errO) ~= T.normErr(errN)) then
			mismatch(tag, "error behaviour differs: orig=" .. tostring(errO) .. " new=" .. tostring(errN))
			return false
		end
		if not okO then R.errors = (R.errors or 0) + 1; R.errmsg = R.errmsg or {}; local m = T.normErr(errO):match("^[^\n]*"); R.errmsg[m] = (R.errmsg[m] or 0) + 1 end
		return true
	end
	-- loading registered only LoadGameViewStateDone; fire it
	if not both(function(e) T.fire(e.Events, "LoadGameViewStateDone") end) then return end
	if T.ser(eo.Utils.RegionalBuildingList) ~= T.ser(en.Utils.RegionalBuildingList) then
		mismatch(tag, "Utils.RegionalBuildingList differs"); return
	end
	for _, ev in ipairs({ "PlayerTurnStarted", "OnPlayerTurnEnded", "HD_RefreshRegionalYieldIfPending", "BuildingPillageStateChanged",
		"HD_RefreshPlayerResourceDetectIfPending" }) do
		if T.handlerCount(eo.GameEvents, ev) ~= T.handlerCount(en.GameEvents, ev) then mismatch(tag, "GameEvents handler count " .. ev) end
	end
	for _, ev in ipairs({ "BuildingAddedToMap", "DistrictAddedToMap", "ImprovementRemovedFromMap", "CivicCompleted", "PlayerResourceChanged" }) do
		if T.handlerCount(eo.Events, ev) ~= T.handlerCount(en.Events, ev) then mismatch(tag, "Events handler count " .. ev) end
	end
	for si, st in ipairs(sc.steps) do
		local nlog = #Wo.log
		if st.kind == "mutate" then
			applyMutation(Wo, sc, st); applyMutation(Wn, sc, st)
		elseif st.kind == "pend" then
			local pid = st.pid
			local args
			if st.name == "BuildingAddedToMap" then args = { 0, 0, 1, pid, 0, 0 }
			elseif st.name == "GovernorEstablished" then args = { pid, 1, pid, 2 }
			elseif st.name == "InfluenceGiven" then args = { 99, pid }
			elseif st.name == "ImprovementAddedToMap" then args = { 0, 0, 3, pid }
			elseif st.name == "ImprovementRemovedFromMap" then
				local ip = st.imprPid
				if ip == "nil" then ip = nil end
				args = { 0, 0, ip }
			else args = { pid, 1, 2, 3, 4, 5, 6 } end
			if not both(function(e)
				local evs = rawget(e.Events, st.name) and e.Events or e.GameEvents
				T.fire(evs, st.name, unpack(args))
			end) then return end
			S.events = S.events + 1
		elseif st.kind == "direct" then
			if not both(function(e) e.Utils.RefreshRegionalYield(st.pid) end) then return end
			S.refreshes = S.refreshes + 1
		else
			if not both(function(e) T.fire(e.GameEvents, st.name, st.pid) end) then return end
			S.events = S.events + 1
		end
		if not check("step " .. si .. " " .. st.kind .. " " .. tostring(st.name) .. "(" .. st.pid .. ")") then return end
	end
	-- final: refresh every player directly twice (second on unchanged state)
	for pid in pairs(Wo.players) do
		for _ = 1, 2 do
			if not both(function(e) e.Utils.RefreshRegionalYield(pid) end) then return end
			S.refreshes = S.refreshes + 1
		end
		if not check("final direct refresh P" .. pid) then return end
	end
	if Wo.refreshViaPending ~= Wn.refreshViaPending then mismatch(tag, "pending-refresh count differs") end
	S.refreshes = S.refreshes + Wo.refreshViaPending
	S.unique_nbh_true = (S.unique_nbh_true or 0) + (Wo.uniqueNbhTrue or 0)
	for _, l in ipairs(Wo.log) do
		if l:find("^BinaryCompress") then S.bc = S.bc + 1 else S.setprop = S.setprop + 1
			if not l:find("= {}$") then S.nonempty_records = S.nonempty_records + 1 end
		end
	end
	for k in pairs(eo.Utils.RegionalBuildingList) do S.buildings_in_list = S.buildings_in_list + 1 end
	local rowsO = Wo.C.rows_DistrictReplaces or 0
	local rowsN = Wn.C.rows_DistrictReplaces or 0
	Wo.c.replacesRows, Wn.c.replacesRows = rowsO, rowsN
	for _, k in ipairs(CNT) do S["o_" .. k] = S["o_" .. k] + Wo.c[k]; S["n_" .. k] = S["n_" .. k] + Wn.c[k] end
	S.scenarios = S.scenarios + 1
end

function H_Run()
	local rng = T.newRng(H_SEED)
	local edges = {
		{ "no DISTRICT_NEIGHBORHOOD in GameInfo.Districts", { noNeighborhood = true, forceUniqueNbh = true } },
		{ "unique neighborhoods forced present", { forceUniqueNbh = true, nCities = 5 } },
		{ "no regional buildings", { nRegional = 0 } },
		{ "all regional buildings pillaged", { pillageChance = 1.0, buildingChance = 0.8 } },
		{ "cities without districts", { noDistricts = true } },
		{ "city plot nil (Map.GetPlot guard)", { nilCityPlot = true, nCities = 5 } },
		{ "zero cities", { nCities = 0 } },
		{ "yield type missing from HD_BuildingRegionalYieldTypes (error path)", { missingYieldType = true, nCities = 4 } },
		{ "dense: many cities, many buildings", { nCities = 20, nRegional = 10, buildingChance = 0.6, nDistricts = 8, nPlayers = 2 } },
	}
	for _, e in ipairs(edges) do
		for rep = 1, 8 do       -- 原 Havok 版每组 15 次；这里减半，让 CI 一次跑完在半分钟内
			runScenario("edge[" .. e[1] .. "]#" .. rep, genScenario(rng, e[2]))
			S.edge = S.edge + 1
		end
	end
	for i = 1, H_N do
		runScenario("random#" .. i, genScenario(rng))
		S.random = S.random + 1
	end
end

-- 结果摘要（原来在 Python 驱动里，这里搬成 Lua，两个入口共用）
function H_Report()
	local i = function(k) return S[k] or 0 end
	local out = {}
	local function P(fmt, ...) out[#out + 1] = string.format(fmt, ...) end
	P("  场景 %d 个（边界 %d，随机 %d），种子 %d；定义的区域建筑累计 %d 个",
		i("scenarios"), i("edge"), i("random"), H_SEED, i("buildings_in_list"))
	P("  触发事件 %d 次；RefreshRegionalYield 执行 %d 次（经待刷新逻辑 + 直接调用）；两边以相同报错结束 %d 次",
		i("events"), i("refreshes"), R.errors or 0)
	P("  比较了 Utils.BinaryCompress %d 次、city:SetProperty（记录）%d 次（非空记录 %d），" ..
		"特色社区被改动前 IsDistrictType 认作社区 %d 次", i("bc"), i("setprop"), i("nonempty_records"), i("unique_nbh_true"))
	local function red(name, k)
		local o, n = i("o_" .. k), i("n_" .. k)
		P("  %-36s 改动前 %9d -> 改动后 %9d（-%.1f%%）", name, o, n, o > 0 and 100 * (1 - n / o) or 0)
	end
	red("print 调用", "print")
	red("Locale.Lookup 调用", "lookup")
	red("Utils.IsDistrictType 调用", "isDistrictType")
	red("扫描 GameInfo.DistrictReplaces 行数", "replacesRows")
	red("GetDistrictByIndex 调用", "getDistrict")
	red("Map.GetPlotDistance 调用", "dist")
	red("city:GetProperty 调用", "getProperty")
	local msgs = {}
	for msg in pairs(R.errmsg or {}) do msgs[#msgs + 1] = msg end
	table.sort(msgs)
	for _, msg in ipairs(msgs) do P("  两边一致的报错（%d 次）：%s", R.errmsg[msg], msg) end
	return out
end
