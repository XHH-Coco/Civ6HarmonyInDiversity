-- 等价性测试：Gameplay/BinaryCompress.lua，改动前（versions/BinaryCompress_before.lua）对比当前仓库版本。
-- 两个文件整份载入（顶层的 Events / GameEvents 注册用空桩接住），各取出 Utils.BinaryCompress。
-- 对每一组（旧值, 新值）：
--   * 先用改动前的函数写入旧值，得到"改动前代码留下的格子状态"（旧值为 nil 表示从没写过的空格子）；
--   * 在这个状态的两份拷贝上，分别用改动前 / 改动后的函数写入新值；
--   * 比较最终格子属性，必须完全一致（nil 和 0 也要区分）；print 输出也必须逐行一致；
--   * 统计 plot:SetProperty 次数和"需求翻转"次数（某一位跨过 PropertyMinimum=1 的阈值，
--     游戏里每次翻转就是一个修正效果被移除或重新应用）。
-- 最后再跑一条连续写入的数值链，两边每一步之后都必须一致。
-- 由 run.lua 设置的全局：H_ORIG、H_NEW（源码文本）、H_SEED。

R = { mismatches = {} }
local MAX_EXP = 14      -- GlobalParameters.HD_BINARY_COMPRESS_MAX_EXP（2026-12-13 那局的数据库里的值）
local KEY = "HD_PLOT_BINARY_COMPRESS_TEST"

-- 实机 Lua.log 里观察到的同一个键的相邻两次取值（第 79～81 回合回合结束窗口）
local OBSERVED = {
	-- 城市正宜居度（BinaryCompress.lua CityPositiveAmenitySetProperty）
	{ 15, 12 }, { 16, 13 }, { 13, 12 }, { 15, 13 }, { 13, 12 }, { 15, 13 }, { 13, 12 }, { 15, 13 }, { 13, 12 },
	{ 27, 26 }, { 24, 23 }, { 19, 18 },
	-- 雷纳国际商路金币（Governors.lua MerchantRefreshTradeYieldProperty）
	{ 1664, 1595 }, { 1595, 1514 },
	-- 圣巴西尔大教堂文化和信仰（Wonders.lua RefreshStBasils）
	{ 129, 137 }, { 129, 137 },
	-- 平伽拉巨作数量（Governors.lua EducatorRefreshGreatWorkProperty）
	{ 28, 19 }, { 19, 27 },
}

local EDGE = { { nil, 0 }, { nil, 7 }, { 0, 0 }, { 5, 5 }, { -3, 4 }, { 4, -3 }, { 2.5, 3 }, { 32767, 40000 },
	{ 40000, 32767 }, { 0, 32767 }, { 32767, 0 } }

local function pairSets(seed)
	local rng = T.newRng(seed)
	local function uniform() return rng:next() / 2147483647 end
	local small, wide = {}, {}
	for k = 1, 2000 do      -- 区域产出一类的总量，每回合变化 1%～10%
		local a = rng:int(5, 400)
		local d = math.max(1, math.floor(a * (0.01 + 0.09 * uniform()) + 0.5))
		small[k] = { a, uniform() < 0.6 and a + d or math.max(0, a - d) }
	end
	for k = 1, 2000 do wide[k] = { rng:int(0, 1023), rng:int(0, 1023) } end
	return {
		{ "实机观察值", OBSERVED },
		{ "小幅变化", small },
		{ "0～1023 均匀", wide },
		{ "边界值", EDGE },
	}
end

-- out.cur 是当前这次调用的 print 记录，调用方每次换一张新表
local function loadVariant(src, out)
	local stubEvent = setmetatable({}, { __index = function(t, k)
		local ev = { Add = function() end, Remove = function() end, Call = function() end }
		rawset(t, k, ev)
		return ev
	end })
	local env = T.newEnv({
		ExposedMembers = {},
		GlobalParameters = { HD_BINARY_COMPRESS_MAX_EXP = MAX_EXP },
		Events = stubEvent,
		GameEvents = stubEvent,
		print = function(...)
			local t = {}
			for i = 1, select("#", ...) do t[i] = tostring(select(i, ...)) end
			out.cur[#out.cur + 1] = table.concat(t, "\t")
		end,
	})
	T.loadInto(src, "@BinaryCompress.lua", env)
	return env.ExposedMembers.DLHD.Utils.BinaryCompress
end

local function newPlot()
	local p = { props = {}, writes = 0, flips = 0 }
	function p:GetProperty(k) return self.props[k] end
	function p:SetProperty(k, v)
		self.writes = self.writes + 1
		if k:sub(1, 6) ~= "TOTAL_" then
			local was = (self.props[k] or 0) >= 1
			local now = (v or 0) >= 1
			if was ~= now then self.flips = self.flips + 1 end
		end
		self.props[k] = v
	end
	return p
end

local function copyPlot(src)
	local p = newPlot()
	for k, v in pairs(src.props) do p.props[k] = v end
	return p
end

local function samePlot(a, b) return T.ser(a.props) == T.ser(b.props) end

local function samePrints(a, b)
	if #a ~= #b then return false end
	for i = 1, #a do if a[i] ~= b[i] then return false end end
	return true
end

function H_Run()
	local Po, Pn = { cur = {} }, { cur = {} }
	local ORIG, NEW = loadVariant(H_ORIG, Po), loadVariant(H_NEW, Pn)
	R.sets = {}
	for _, set in ipairs(pairSets(H_SEED)) do
		local name, list = set[1], set[2]
		local tot = { name = name, pairs = 0, skip = 0, ow = 0, of = 0, nw = 0, nf = 0, prints = 0 }
		for _, pr in ipairs(list) do
			local a, b = pr[1], pr[2]
			local tag = name .. " " .. tostring(a) .. "->" .. tostring(b)
			local base = newPlot()
			if a ~= nil then ORIG(a, base, KEY) end
			local po, pn = copyPlot(base), copyPlot(base)
			Po.cur, Pn.cur = {}, {}
			ORIG(b, po, KEY)
			NEW(b, pn, KEY)
			if not samePlot(po, pn) then
				R.mismatches[#R.mismatches + 1] = tag .. "：最终格子属性不同 改动前=" .. T.ser(po.props) .. " 改动后=" .. T.ser(pn.props)
			elseif not samePrints(Po.cur, Pn.cur) then
				R.mismatches[#R.mismatches + 1] = tag .. "：print 输出不同"
			end
			tot.pairs = tot.pairs + 1
			tot.prints = tot.prints + #Po.cur
			if po.writes == 0 then tot.skip = tot.skip + 1 end
			tot.ow, tot.of = tot.ow + po.writes, tot.of + po.flips
			tot.nw, tot.nf = tot.nw + pn.writes, tot.nf + pn.flips
		end
		R.sets[#R.sets + 1] = tot
	end
	-- 连续写入链：两边各自从空格子一路写下去，每一步之后都要一致
	local chain = { 0, 5, 252, 253, 107, 107, 32767, 40000, -3, 2.5, 0, 1 }
	local co, cn = newPlot(), newPlot()
	for _, v in ipairs(chain) do
		Po.cur, Pn.cur = {}, {}
		ORIG(v, co, KEY)
		NEW(v, cn, KEY)
		if not samePlot(co, cn) then R.mismatches[#R.mismatches + 1] = "数值链写到 " .. v .. " 时格子属性不同"
		elseif not samePrints(Po.cur, Pn.cur) then R.mismatches[#R.mismatches + 1] = "数值链写到 " .. v .. " 时 print 输出不同" end
	end
	R.chain = #chain
end

function H_Report()
	local out = {}
	for _, t in ipairs(R.sets) do
		local n = math.max(t.pairs - t.skip, 1)
		out[#out + 1] = string.format(
			"  %-14s %5d 组（值没变跳过 %4d）| 每次有效调用：写入 %5.2f -> %5.2f，翻转 %5.2f -> %5.2f" ..
			"（翻转 -%.0f%%，写入 -%.0f%%）| print %d 行一致",
			t.name, t.pairs, t.skip, t.ow / n, t.nw / n, t.of / n, t.nf / n,
			100 * (1 - t.nf / math.max(t.of, 1)), 100 * (1 - t.nw / math.max(t.ow, 1)), t.prints)
	end
	out[#out + 1] = string.format("  数值链 %d 步，每一步之后两边格子属性一致", R.chain)
	return out
end
