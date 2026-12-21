--------------------------------------------------------------------------------
-- Havok Script 类型标注剥离器
--
--   local strip = dofile("strip.lua")
--   local out, n, kinds = strip(src)      -- n = 剥掉的标注个数
--
-- 游戏内嵌的 Havok Script 接受 `名字 : 类型` 形式的标注，原版 Lua 5.1 不认。
-- 在本仓库里出现的位置只有三种：
--
--   local city:table = ...                     local 声明（可以一次声明多个名字）
--   function F(curPlot :object, n:number)      函数参数（具名函数和匿名函数都算）
--   for _, idx:number in ipairs(t) do          for 循环变量（数值 for 和泛型 for）
--
-- 另外支持 `function F(...) : 类型` 这种返回值标注（仓库里目前一处都没有，
-- 但它在原版 Lua 里同样是语法错误，所以顺手处理，不会误伤）。
--
-- 只在这几个位置、且 `:` 紧跟在一个名字（或参数表的 `)`）后面、`:` 后面也是一个
-- 名字时才剥。这几处的 `:` 在原版 Lua 里都是语法错误，所以剥离器只会改掉
-- "原本编译不过"的地方：方法调用 `a:b(...)`、方法定义 `function a:b()`、
-- 字符串和注释里的冒号一律不碰。
--
-- 剥的方式是把 `: 类型` 换成等长空格（换行保留），行号和列号都不变，
-- 编译报错的位置可以直接对回原文件。
--------------------------------------------------------------------------------

local KEYWORDS = {}
for w in ([[and break do else elseif end false for function if in local nil not or
            repeat return then true until while]]):gmatch("%a+") do
    KEYWORDS[w] = true
end

-- 长括号 [[ / [=[ / [==[ ...：返回结束位置（含），没找到结尾就返回 #src
local function longBracketEnd(src, i)
    local eq = src:match("^%[(=*)%[", i)
    if not eq then return nil end
    local close = "]" .. eq .. "]"
    local _, e = src:find(close, i + #eq + 2, true)
    return e or #src
end

-- 词法切分。返回 token 数组，每个 token = { t = 类型, s = 起点, e = 终点, v = 文本 }
-- 类型：name / kw / num / str / op（注释和空白直接跳过，不进数组）
local function tokenize(src)
    local toks = {}
    local i, n = 1, #src
    while i <= n do
        local c = src:sub(i, i)
        if c:match("%s") then
            i = i + 1
        elseif src:sub(i, i + 1) == "--" then
            local e = longBracketEnd(src, i + 2)
            if e then
                i = e + 1
            else
                local nl = src:find("\n", i, true)
                i = (nl or n) + 1
            end
        elseif c == "'" or c == '"' then
            local j = i + 1
            while j <= n do
                local d = src:sub(j, j)
                if d == "\\" then
                    -- 反斜杠续行：\ 后面的 \r\n 算一个换行
                    j = j + (src:sub(j + 1, j + 2) == "\r\n" and 3 or 2)
                elseif d == c or d == "\n" or d == "\r" then
                    break          -- 未闭合的字符串交给编译器报错
                else
                    j = j + 1
                end
            end
            toks[#toks + 1] = { t = "str", s = i, e = math.min(j, n) }
            i = j + 1
        elseif c == "[" and src:match("^%[=*%[", i) then
            local e = longBracketEnd(src, i)
            toks[#toks + 1] = { t = "str", s = i, e = e }
            i = e + 1
        elseif c:match("[%a_]") then
            local s, e = src:find("^[%w_]+", i)
            local v = src:sub(s, e)
            toks[#toks + 1] = { t = KEYWORDS[v] and "kw" or "name", s = s, e = e, v = v }
            i = e + 1
        elseif c:match("%d") or (c == "." and src:sub(i + 1, i + 1):match("%d")) then
            -- 和 Lua 5.1 的 read_numeral 一致：数字和点，可选指数符号，再吃掉后续字母数字
            local j = i
            while j <= n and src:sub(j, j):match("[%d%.]") do j = j + 1 end
            if src:sub(j, j):match("[eE]") then
                j = j + 1
                if src:sub(j, j):match("[%+%-]") then j = j + 1 end
            end
            while j <= n and src:sub(j, j):match("[%w_]") do j = j + 1 end
            toks[#toks + 1] = { t = "num", s = i, e = j - 1 }
            i = j
        else
            local op = src:match("^%.%.%.", i) or src:match("^[=~<>]=", i) or src:match("^%.%.", i) or c
            toks[#toks + 1] = { t = "op", s = i, e = i + #op - 1, v = op }
            i = i + #op
        end
    end
    return toks
end

local function strip(src)
    local toks = tokenize(src)
    local cuts = {}                 -- { s, e, kind }
    local function isOp(k, v) local t = toks[k]; return t and t.t == "op" and t.v == v end
    local function isName(k) local t = toks[k]; return t and t.t == "name" end

    -- 位置 k 是名字时，看它后面是不是 `: 类型`；是就记下来，返回类型之后的位置
    local function annot(k, kind)
        if isOp(k, ":") and isName(k + 1) then
            cuts[#cuts + 1] = { toks[k].s, toks[k + 1].e, kind }
            return k + 2
        end
        return k
    end

    -- 名字列表：NAME [: T] { , NAME [: T] }
    local function nameList(k, kind)
        while isName(k) do
            k = annot(k + 1, kind)
            if not isOp(k, ",") then break end
            k = k + 1
        end
        return k
    end

    local function funcHeader(k)
        -- 可选函数名：NAME { . NAME } [ : NAME ]，这里的冒号是方法定义，不是标注
        if isName(k) then
            k = k + 1
            while isOp(k, ".") and isName(k + 1) do k = k + 2 end
            if isOp(k, ":") and isName(k + 1) then k = k + 2 end
        end
        if not isOp(k, "(") then return k end
        k = k + 1
        while true do
            if isName(k) then
                k = annot(k + 1, "param")
            elseif isOp(k, "...") then
                k = annot(k + 1, "param")
            end
            if isOp(k, ",") then k = k + 1 else break end
        end
        if isOp(k, ")") then
            k = annot(k + 1, "return")
        end
        return k
    end

    local k = 1
    while k <= #toks do
        local t = toks[k]
        if t.t == "kw" and t.v == "local" and not (toks[k + 1] and toks[k + 1].v == "function") then
            k = nameList(k + 1, "local")
        elseif t.t == "kw" and t.v == "for" then
            k = nameList(k + 1, "for")
        elseif t.t == "kw" and t.v == "function" then
            k = funcHeader(k + 1)
        else
            k = k + 1
        end
    end

    if #cuts == 0 then return src, 0, {} end
    local parts, pos, kinds = {}, 1, {}
    for _, c in ipairs(cuts) do
        parts[#parts + 1] = src:sub(pos, c[1] - 1)
        parts[#parts + 1] = (src:sub(c[1], c[2]):gsub("[^\r\n]", " "))
        pos = c[2] + 1
        kinds[c[3]] = (kinds[c[3]] or 0) + 1
    end
    parts[#parts + 1] = src:sub(pos)
    return table.concat(parts), #cuts, kinds
end

return strip
