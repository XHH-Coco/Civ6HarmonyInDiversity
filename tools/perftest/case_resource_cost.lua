-- 等价性测试：Gameplay/ResourceCost.lua，改动前（versions/ResourceCost_before.lua）对比当前仓库版本。
-- 两个文件都整份载入（包括顶层的 TARGET_RANGE 查找、局部的 sync 重入保护、两个匿名的 GameEvents 回调），
-- 各放进一个独立环境，喂同一个桩世界，然后触发回调。
-- 逐条比较：ChangeResourceAmount 调用、print 输出、值有变化的 SetProperty、每一步之后的完整状态。
-- 由 run.lua 设置的全局：H_ORIG、H_NEW（源码文本）、H_SEED、H_N（随机场景数）。

R = { mismatches = {}, stats = {}, probe = {} }
local S = { scenarios = 0, edge = 0, random = 0, events = 0, steps = 0,
	ow = 0, nw = 0, ow_ss = 0, nw_ss = 0, ss_calls = 0, ow_first = 0, nw_first = 0,
	changes = 0, prints = 0, reentrant_blocked = 0, err_events = 0,
	with_tr = 0, without_tr = 0, nonmajor_events = 0, missing_player_events = 0 }
R.stats = S

local STRATEGIC = { "RESOURCE_HORSES", "RESOURCE_IRON", "RESOURCE_NITER", "RESOURCE_COAL", "RESOURCE_OIL",
	"RESOURCE_ALUMINUM", "RESOURCE_URANIUM" }
local OTHER = { { "RESOURCE_WHEAT", "RESOURCECLASS_BONUS" }, { "RESOURCE_SILK", "RESOURCECLASS_LUXURY" },
	{ "RESOURCE_STONE", "RESOURCECLASS_BONUS" }, { "RESOURCE_ANTIQUITY_SITE", "RESOURCECLASS_ARTIFACT" } }
local KEY = "PLAYER_HAS_ENOUGH_"

-- ---------------------------------------------------------------- scenario data
local function genResources(rng, mode)
	local list = {}
	if mode == "none" then
		-- no strategic resource at all
	else
		for _, t in ipairs(STRATEGIC) do
			if mode == "all" or rng:chance(0.8) then table.insert(list, { t, "RESOURCECLASS_STRATEGIC" }) end
		end
	end
	for _, o in ipairs(OTHER) do if rng:chance(0.7) then table.insert(list, { o[1], o[2] }) end end
	rng:shuffle(list)
	local rows = {}
	for i, r in ipairs(list) do rows[i] = { ResourceType = r[1], ResourceClassType = r[2] } end
	return rows
end

local function propVal(rng)
	local x = rng:int(0, 9)
	if x <= 3 then return nil elseif x <= 6 then return 0 elseif x <= 8 then return 1 else return 2 end
end

local function genScenario(rng, opts)
	opts = opts or {}
	local sc = { resources = genResources(rng, opts.resMode or (rng:chance(0.1) and "all" or "some")) }
	local buildings = { { BuildingType = "BUILDING_MONUMENT" }, { BuildingType = "BUILDING_BARRACKS" } }
	sc.hasTR = opts.hasTR
	if sc.hasTR == nil then sc.hasTR = rng:chance(0.75) end
	if sc.hasTR then table.insert(buildings, rng:int(1, #buildings + 1), { BuildingType = "BUILDING_JNR_TARGET_RANGE" }) end
	table.insert(buildings, { BuildingType = "BUILDING_STABLE" })
	sc.buildings = buildings
	local trIndex = nil
	for i, b in ipairs(buildings) do if b.BuildingType == "BUILDING_JNR_TARGET_RANGE" then trIndex = i - 1 end end
	sc.trIndex = trIndex
	sc.players = {}
	local nextX = 0
	local nPlayers = opts.nPlayers or rng:int(1, 4)
	for pid = 0, nPlayers - 1 do
		local p = { major = (opts.allMajor or rng:chance(0.8)), props = {}, amounts = {}, cities = {} }
		local nCities = opts.nCities or rng:int(0, 9)
		for c = 1, nCities do
			local city = { x = nextX, y = pid, b = {} }
			nextX = nextX + 1
			for bi = 0, #buildings - 1 do
				if rng:chance(bi == trIndex and (opts.trChance or 0.5) or 0.3) then city.b[bi] = true end
			end
			city.plotProps = {}
			table.insert(p.cities, city)
		end
		for i, r in ipairs(sc.resources) do
			local idx = i - 1
			p.amounts[idx] = opts.amount or rng:pick({ 0, 0, 1, 2, 2, 3, 4, 4, 5, 6, 8, 10, 12, 16, 20, 40 })
			if opts.preProps ~= false then
				p.props[KEY .. r.ResourceType] = propVal(rng)
				for _, city in ipairs(p.cities) do city.plotProps[KEY .. r.ResourceType] = propVal(rng) end
			end
		end
		sc.players[pid] = p
	end
	sc.missingPid = nPlayers + 3                     -- Players[] has no entry here
	sc.reentrant = opts.reentrant
	if sc.reentrant == nil then sc.reentrant = rng:chance(0.2) end

	-- steps: events interleaved with identical state mutations
	sc.steps = {}
	local nSteps = opts.nSteps or rng:int(1, 10)
	for _ = 1, nSteps do
		if rng:chance(0.35) then
			local op = { kind = "mutate", pid = rng:int(0, nPlayers - 1), what = rng:int(1, 6),
				r = rng:int(0, math.max(#sc.resources - 1, 0)), v = rng:int(0, 12), c = rng:int(1, 10),
				pv = propVal(rng), x = nextX }
			nextX = nextX + 1
			table.insert(sc.steps, op)
		end
		local pid
		if rng:chance(0.05) then pid = sc.missingPid else pid = rng:int(0, nPlayers - 1) end
		local name = rng:chance(0.5) and "PlayerTurnStartComplete" or "PlayerTurnStarted"
		table.insert(sc.steps, { kind = "event", name = name, pid = pid })
		if rng:chance(0.3) then table.insert(sc.steps, { kind = "event", name = name, pid = pid }) end  -- repeated call
	end
	return sc
end

-- ---------------------------------------------------------------- world (one per variant)
local function newWorld(sc)
	local W = { log = {}, writes = 0, changes = 0, prints = {}, players = {}, plots = {}, reentrantBlocked = 0 }
	local function L(s) table.insert(W.log, s) end
	local function propObj(name, props)
		local o = { props = props }
		function o:GetProperty(k) return self.props[k] end
		function o:SetProperty(k, v)
			W.writes = W.writes + 1
			-- only value-changing writes go into the compared log (a same-value write leaves the state as it was);
			-- the raw call count is kept separately in W.writes
			if self.props[k] ~= v then L(name .. ".Set " .. k .. "=" .. T.ser(v)) end
			self.props[k] = v
		end
		return o
	end
	local function plotAt(x, y, props)
		local id = x .. "," .. y
		if not W.plots[id] then W.plots[id] = propObj("Plot" .. id, props or {}) end
		return W.plots[id]
	end
	W.plotAt = plotAt
	local function newCity(c)
		local city = { x = c.x, y = c.y, b = T.copy(c.b), nilPlot = c.nilPlot }
		local bset = { HasBuilding = function(_, idx) return city.b[idx] == true end }
		function city:GetBuildings() return bset end
		function city:GetLocation() return { x = self.x, y = self.y } end
		if not c.nilPlot then plotAt(c.x, c.y, T.copy(c.plotProps)) end
		return city
	end
	W.newCity = newCity
	for pid, p in pairs(sc.players) do
		local pl = propObj("P" .. pid, T.copy(p.props))
		pl.major = p.major
		pl.amounts = T.copy(p.amounts)
		pl.cities = {}
		for _, c in ipairs(p.cities) do table.insert(pl.cities, newCity(c)) end
		function pl:IsMajor() return self.major end
		local cities = { Members = function() return ipairs(pl.cities) end }
		function pl:GetCities() return cities end
		local res = {}
		function res:GetResourceAmount(id) return pl.amounts[id] or 0 end
		function res:ChangeResourceAmount(id, amt)
			W.changes = W.changes + 1
			L("Change P" .. pid .. " id=" .. T.ser(id) .. " amt=" .. T.ser(amt))
			pl.amounts[id] = (pl.amounts[id] or 0) + amt
			if sc.reentrant and W.fireReentrant then
				-- simulate an engine event re-entering the script while it runs (guarded by `sync`)
				local before = #W.log
				W.fireReentrant(pid)
				if #W.log == before then W.reentrantBlocked = W.reentrantBlocked + 1 end
			end
		end
		function pl:GetResources() return res end
		W.players[pid] = pl
	end
	W.Map = { GetPlot = function(x, y)
		local id = x .. "," .. y
		return W.plots[id]
	end }
	W.print = function(...)
		local t = {}
		for i = 1, select("#", ...) do t[i] = T.normErr(tostring(select(i, ...))) end
		local s = table.concat(t, "\t")
		table.insert(W.prints, s)
		L("print " .. s)
	end
	return W
end

local function applyMutation(W, sc, op)
	local pl = W.players[op.pid]
	if not pl then return end
	local res = sc.resources[op.r + 1]
	if op.what == 1 and res then
		pl.amounts[op.r] = op.v
	elseif op.what == 2 and #pl.cities > 0 and sc.trIndex then
		local city = pl.cities[((op.c - 1) % #pl.cities) + 1]
		city.b[sc.trIndex] = not city.b[sc.trIndex] or nil
	elseif op.what == 3 and res then
		pl.props[KEY .. res.ResourceType] = op.pv
	elseif op.what == 4 and res and #pl.cities > 0 then
		local city = pl.cities[((op.c - 1) % #pl.cities) + 1]
		W.plotAt(city.x, city.y).props[KEY .. res.ResourceType] = op.pv
	elseif op.what == 5 then
		local c = { x = op.x, y = 100 + op.pid, b = {}, plotProps = {} }
		if sc.trIndex and op.v % 2 == 0 then c.b[sc.trIndex] = true end
		table.insert(pl.cities, W.newCity(c))
	elseif op.what == 6 and #pl.cities > 0 then
		table.remove(pl.cities, ((op.c - 1) % #pl.cities) + 1)
	end
end

local function loadVariant(src, sc, W)
	local C = {}
	local gi = {
		Resources = T.giTable("Resources", T.copy(sc.resources), "ResourceType", C),
		Buildings = T.giTable("Buildings", T.copy(sc.buildings), "BuildingType", C),
	}
	local env = T.newEnv({ GameInfo = gi, Players = W.players, Map = W.Map, print = W.print,
		GameEvents = T.recEvents(), Events = T.recEvents(), ExposedMembers = {} })
	T.loadInto(src, "@ResourceCost.lua", env)     -- 两边用同一个 chunk 名，报错文本可直接比较
	W.env, W.gi, W.C = env, gi, C
	W.fireReentrant = function(pid)
		T.fire(env.GameEvents, "PlayerTurnStarted", pid)
		T.fire(env.GameEvents, "PlayerTurnStartComplete", pid)
	end
	return env
end

local function finalState(W)
	local st = { players = {}, plots = {} }
	for pid, pl in pairs(W.players) do st.players[pid] = { props = pl.props, amounts = pl.amounts } end
	for id, p in pairs(W.plots) do st.plots[id] = p.props end
	return T.ser(st)
end

local function mismatch(tag, msg)
	table.insert(R.mismatches, tag .. ": " .. msg)
end

local function runScenario(tag, sc, probe)
	local Wo, Wn = newWorld(sc), newWorld(sc)
	local eo, en = loadVariant(H_ORIG, sc, Wo), loadVariant(H_NEW, sc, Wn)
	local bad = false
	local function check(where)
		local i, a, b = T.diffLog(Wo.log, Wn.log)
		if i then mismatch(tag, where .. " log#" .. i .. " orig=" .. tostring(a) .. " new=" .. tostring(b)); bad = true; return false end
		local fo, fn = finalState(Wo), finalState(Wn)
		if fo ~= fn then mismatch(tag, where .. " final state differs"); bad = true; return false end
		return true
	end
	-- handler registration must match (2 handlers, same events)
	for _, ev in ipairs({ "PlayerTurnStartComplete", "PlayerTurnStarted" }) do
		if T.handlerCount(eo.GameEvents, ev) ~= T.handlerCount(en.GameEvents, ev) then
			mismatch(tag, "handler count for " .. ev); bad = true
		end
	end
	if probe then
		-- out-of-domain probe: just report whether results match
		for _, st in ipairs(sc.steps) do
			if st.kind == "event" then T.fire(eo.GameEvents, st.name, st.pid); T.fire(en.GameEvents, st.name, st.pid) end
		end
		local i, a, b = T.diffLog(Wo.log, Wn.log)
		local same = (i == nil) and finalState(Wo) == finalState(Wn)
		table.insert(R.probe, string.format("%s: %s%s", tag, same and "same" or "DIFFERENT",
			same and "" or (" (log#" .. tostring(i) .. " orig=" .. tostring(a) .. " | new=" .. tostring(b) .. ")")))
		return
	end
	local first = true
	for si, st in ipairs(sc.steps) do
		if st.kind == "mutate" then
			applyMutation(Wo, sc, st); applyMutation(Wn, sc, st)
		else
			local w0o, w0n = Wo.writes, Wn.writes
			local p0 = #Wo.prints
			T.fire(eo.GameEvents, st.name, st.pid)
			T.fire(en.GameEvents, st.name, st.pid)
			S.events = S.events + 1
			if #Wo.prints > p0 then S.err_events = S.err_events + 1 end
			local pl = Wo.players[st.pid]
			if not pl then S.missing_player_events = S.missing_player_events + 1
			elseif not pl.major then S.nonmajor_events = S.nonmajor_events + 1 end
			if first and pl and pl.major then
				S.ow_first, S.nw_first = S.ow_first + (Wo.writes - w0o), S.nw_first + (Wn.writes - w0n)
				first = false
			end
			if not check("step " .. si .. " " .. st.name .. "(" .. st.pid .. ")") then return end
		end
		S.steps = S.steps + 1
	end
	-- steady state: unchanged state, call twice; second call counts as "unchanged turn"
	for pid, pl in pairs(Wo.players) do
		if pl.major then
			T.fire(eo.GameEvents, "PlayerTurnStartComplete", pid); T.fire(en.GameEvents, "PlayerTurnStartComplete", pid)
			local w0o, w0n = Wo.writes, Wn.writes
			T.fire(eo.GameEvents, "PlayerTurnStartComplete", pid); T.fire(en.GameEvents, "PlayerTurnStartComplete", pid)
			S.ow_ss, S.nw_ss = S.ow_ss + (Wo.writes - w0o), S.nw_ss + (Wn.writes - w0n)
			S.ss_calls = S.ss_calls + 1
			if not check("steady-state P" .. pid) then return end
		end
	end
	-- direct global call path (RefreshResourceCost / SyncRefreshResourceCost are globals too)
	for pid in pairs(Wo.players) do
		eo.SyncRefreshResourceCost(pid, true); en.SyncRefreshResourceCost(pid, true)
		if not check("direct SyncRefreshResourceCost P" .. pid) then return end
	end
	S.ow, S.nw = S.ow + Wo.writes, S.nw + Wn.writes
	S.changes = S.changes + Wo.changes
	S.prints = S.prints + #Wo.prints
	S.reentrant_blocked = S.reentrant_blocked + Wo.reentrantBlocked
	if Wo.reentrantBlocked ~= Wn.reentrantBlocked then mismatch(tag, "re-entrancy guard behaviour differs") end
	if sc.hasTR then S.with_tr = S.with_tr + 1 else S.without_tr = S.without_tr + 1 end
	S.scenarios = S.scenarios + 1
end

function H_Run()
	local rng = T.newRng(H_SEED)
	-- edge scenarios
	local edges = {
		{ "no strategic resources", { resMode = "none" } },
		{ "no TARGET_RANGE in GameInfo", { hasTR = false, resMode = "all" } },
		{ "TR in every city, amount == cost boundary", { hasTR = true, trChance = 1.0, resMode = "all", nCities = 3, amount = 6, allMajor = true } },
		{ "TR in every city, amount = cost-1", { hasTR = true, trChance = 1.0, resMode = "all", nCities = 3, amount = 5, allMajor = true } },
		{ "zero cities", { nCities = 0, allMajor = true } },
		{ "no pre-existing properties", { preProps = false, allMajor = true } },
		{ "all amounts 0", { amount = 0, allMajor = true, hasTR = true, trChance = 0.7 } },
		{ "many cities", { nCities = 40, allMajor = true, hasTR = true } },
		{ "re-entrant ChangeResourceAmount", { reentrant = true, allMajor = true, hasTR = true, trChance = 1.0, amount = 40 } },
		{ "single player single city", { nPlayers = 1, nCities = 1, allMajor = true } },
	}
	for i, e in ipairs(edges) do
		for rep = 1, 10 do      -- 原 Havok 版每组 20 次；这里减半，让 CI 一次跑完在半分钟内
			local sc = genScenario(rng, e[2])
			runScenario("edge[" .. e[1] .. "]#" .. rep, sc)
			S.edge = S.edge + 1
		end
	end
	for i = 1, H_N do
		runScenario("random#" .. i, genScenario(rng))
		S.random = S.random + 1
	end
	-- out-of-domain probe: a city whose location has no plot (Map.GetPlot -> nil); cannot happen for a live city
	for i = 1, 20 do
		local sc = genScenario(rng, { allMajor = true, nCities = 3, hasTR = true })
		local p = sc.players[0]
		p.cities[2].nilPlot = true
		runScenario("probe nil city plot #" .. i, sc, true)
	end
end

-- 结果摘要（原来在 Python 驱动里，这里搬成 Lua，两个入口共用）
function H_Report()
	local i = function(k) return S[k] or 0 end
	local out = {}
	local function P(fmt, ...) out[#out + 1] = string.format(fmt, ...) end
	local function red(o, n)
		return string.format("改动前 %d -> 改动后 %d（-%.1f%%）", o, n, o > 0 and 100 * (1 - n / o) or 0)
	end
	P("  场景 %d 个（边界 %d，随机 %d；有 TARGET_RANGE %d，没有 %d），种子 %d",
		i("scenarios"), i("edge"), i("random"), i("with_tr"), i("without_tr"), H_SEED)
	P("  触发事件 %d 次（非主要文明 %d，玩家不存在 %d，pcall 报错被打印 %d），中间穿插状态变化，另加稳态和直接调用",
		i("events"), i("nonmajor_events"), i("missing_player_events"), i("err_events"))
	P("  比较了 ChangeResourceAmount %d 次、print %d 行；被 sync 拦下的重入 %d 次",
		i("changes"), i("prints"), i("reentrant_blocked"))
	P("  SetProperty 全部调用：        %s", red(i("ow"), i("nw")))
	P("  SetProperty 每场景首次刷新：  %s", red(i("ow_first"), i("nw_first")))
	P("  SetProperty 状态不变时刷新（%d 次）：%s", i("ss_calls"), red(i("ow_ss"), i("nw_ss")))
	local diff = 0
	for _, p in ipairs(R.probe) do if p:find("DIFFERENT", 1, true) then diff = diff + 1 end end
	P("  域外探针（城市所在格 Map.GetPlot 为 nil，活着的城市不可能出现；不计入结论）：%d 次，%d 次不同" ..
		"（改动前：写到一半 pcall 报错；改动后：跳过这一格）", #R.probe, diff)
	return out
end
