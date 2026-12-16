-- 三个等价性测试共用的小工具。原版 Lua 5.1 即可运行（loadstring / setfenv）。

T = T or {}

-- 确定性随机数（Park-Miller 最小标准生成器）。乘积不超过 2^53，双精度下精确，
-- 所以换哪个 Lua 实现结果都一样；不用 math.random 就是为了这个。
function T.newRng(seed)
	local r = { s = (seed % 2147483646) + 1 }
	function r:next()
		self.s = (16807 * self.s) % 2147483647
		return self.s
	end
	function r:int(a, b) return a + (self:next() % (b - a + 1)) end      -- inclusive
	function r:chance(p) return (self:next() % 1000000) < p * 1000000 end
	function r:pick(t) return t[self:int(1, #t)] end
	function r:shuffle(t)
		for i = #t, 2, -1 do local j = self:int(1, i); t[i], t[j] = t[j], t[i] end
		return t
	end
	return r
end

-- 规范序列化：带类型标记（nil、0、false、"0" 互不相同），键排序，数字精确。
-- 两边的状态序列化后逐字比较，pairs 的遍历顺序不影响结果。
local function keystr(k)
	if type(k) == "number" then return "n" .. string.format("%.17g", k) end
	return type(k):sub(1, 1) .. tostring(k)
end
function T.ser(v, depth)
	depth = depth or 0
	if depth > 40 then return "<deep>" end
	local tv = type(v)
	if tv == "nil" then return "nil" end
	if tv == "number" then return "n" .. string.format("%.17g", v) end
	if tv == "string" then return string.format("%q", v) end
	if tv == "boolean" then return tostring(v) end
	if tv == "table" then
		local keys = {}
		for k in pairs(v) do table.insert(keys, k) end
		table.sort(keys, function(a, b) return keystr(a) < keystr(b) end)
		local parts = {}
		for _, k in ipairs(keys) do
			table.insert(parts, "[" .. keystr(k) .. "]=" .. T.ser(v[k], depth + 1))
		end
		return "{" .. table.concat(parts, ",") .. "}"
	end
	return "<" .. tv .. ">"
end

-- 可记录的 Events / GameEvents 桩：ev.Add 存下回调，T.fire 按注册顺序调用。
function T.recEvents()
	return setmetatable({}, { __index = function(t, k)
		local ev = { handlers = {} }
		ev.Add = function(fn) table.insert(ev.handlers, fn) end
		ev.Remove = function(fn)
			for i = #ev.handlers, 1, -1 do if ev.handlers[i] == fn then table.remove(ev.handlers, i) end end
		end
		ev.Call = function(...) for _, fn in ipairs(ev.handlers) do fn(...) end end
		rawset(t, k, ev)
		return ev
	end })
end
function T.fire(events, name, ...)
	local ev = rawget(events, name)
	if ev == nil then return 0 end
	local hs = {}
	for i, fn in ipairs(ev.handlers) do hs[i] = fn end
	for _, fn in ipairs(hs) do fn(...) end
	return #hs
end
function T.handlerCount(events, name)
	local ev = rawget(events, name)
	return ev and #ev.handlers or 0
end

-- 仿 GameInfo 表：行的 Index 从 0 起；t() 遍历行，t[键] / t[Index] 查找。
-- counters（可选）记录 iter_<表名>、rows_<表名>、lookup_<表名> 次数。
function T.giTable(name, rows, keyField, counters)
	local byKey, byIndex = {}, {}
	for i, row in ipairs(rows) do
		if row.Index == nil then row.Index = i - 1 end
		byIndex[row.Index] = row
		if keyField and row[keyField] ~= nil then byKey[row[keyField]] = row end
	end
	local c = counters or {}
	return setmetatable({}, {
		__call = function()
			c["iter_" .. name] = (c["iter_" .. name] or 0) + 1
			local i = 0
			return function()
				i = i + 1
				if rows[i] then c["rows_" .. name] = (c["rows_" .. name] or 0) + 1 end
				return rows[i]
			end
		end,
		__index = function(_, k)
			c["lookup_" .. name] = (c["lookup_" .. name] or 0) + 1
			if type(k) == "number" then return byIndex[k] end
			return byKey[k]
		end,
	})
end

-- 把一段 Lua 源码（文本）载入一个新环境，找不到的名字回落到 _G（内置函数）。
-- 先去掉 UTF-8 BOM。
function T.loadInto(src, chunkname, env)
	if src:sub(1, 3) == "\239\187\191" then src = src:sub(4) end
	local chunk, err = loadstring(src, chunkname)
	if not chunk then error(err) end
	setfenv(chunk, env)
	chunk()
	return env
end
function T.newEnv(fields)
	local env = {}
	for k, v in pairs(fields) do env[k] = v end
	return setmetatable(env, { __index = _G })
end

-- 去掉报错里的 "文件:行号:" 前缀，两个版本的报错只按内容比较。
function T.normErr(msg)
	msg = tostring(msg)
	msg = msg:gsub("(%.lua):%d+:", "%1:")
	msg = msg:gsub("(%[string [^%]]*%]):%d+:", "%1:")
	return msg
end

function T.copy(v)
	if type(v) ~= "table" then return v end
	local o = {}
	for k, x in pairs(v) do o[k] = T.copy(x) end
	return o
end

-- 两份日志（字符串数组）第一处不同的位置；完全相同返回 nil。
function T.diffLog(a, b)
	local n = math.max(#a, #b)
	for i = 1, n do
		if a[i] ~= b[i] then return i, a[i], b[i] end
	end
	return nil
end
