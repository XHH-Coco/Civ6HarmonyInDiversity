--------------------------------------------------------------------------------
-- 全仓库 Lua 语法检查（原版 Lua 5.1）
--
--   cd tools/syntaxcheck
--   lua check.lua               # 检查仓库里所有被 git 跟踪的 .lua
--   lua check.lua --selfcheck   # 另外验证剥离器不会把真错误藏起来
--
-- 每个文件：去掉 UTF-8 BOM → 剥掉 Havok 类型标注（strip.lua）→ loadstring 编译。
-- 只编译不执行。退出码 0 = 全部通过，1 = 有文件编译失败或自检失败。
--
-- 由 check.py 调用时，文件列表和仓库根目录由 Python 传进来（全局 CHECK_FILES /
-- CHECK_ROOT）；直接用 lua 跑时自己调 git ls-files。
--------------------------------------------------------------------------------

local here = arg and arg[0] and arg[0]:match("^(.*)[/\\][^/\\]*$") or "."
local strip = dofile(here .. "/strip.lua")
local compile = loadstring or load
local IN_CI = os.getenv("GITHUB_ACTIONS") == "true"

local selfcheck = false
for _, a in ipairs(arg or {}) do
    if a == "--selfcheck" then selfcheck = true end
end

if _VERSION ~= "Lua 5.1" then
    print("注意：当前解释器是 " .. _VERSION .. "，不是 5.1。新版本语法更宽（goto、整数除法等），"
        .. "结论只对 5.1 有效；请用 Lua 5.1 或 python check.py。")
end

local function readFile(path)
    local fh = io.open(path, "rb")
    if not fh then return nil end
    local s = fh:read("*a")
    fh:close()
    return s
end

local function noBom(s)
    if s:sub(1, 3) == "\239\187\191" then return s:sub(4) end
    return s
end

local function listFiles(root)
    local cmd = 'git -C "' .. root .. '" ls-files "*.lua"'
    local p = assert(io.popen(cmd), "跑不了 git：" .. cmd)
    local files = {}
    for line in p:lines() do
        line = line:gsub("\r$", "")
        if line ~= "" then files[#files + 1] = line end
    end
    p:close()
    return files
end

-- 编译一段源码：先原样编译，不行再剥标注后编译。
-- 返回 ok, err, 剥掉的标注数, 分类计数, 原样能否编译
local function check(src, name)
    src = noBom(src)
    local f = compile(src, "@" .. name)
    if f then
        return true, nil, 0, {}, true
    end
    local out, n, kinds = strip(src)
    local g, err = compile(out, "@" .. name)
    return g ~= nil, err, n, kinds, false
end

--------------------------------------------------------------------------------
-- 主检查
--------------------------------------------------------------------------------

local root = CHECK_ROOT or (here .. "/../..")
local files = CHECK_FILES or listFiles(root)
local bad, plain, annotated, total = {}, 0, 0, 0
local byKind = {}
local invariantBroken = {}

for _, rel in ipairs(files) do
    local src = readFile(root .. "/" .. rel)
    if not src then
        bad[#bad + 1] = rel .. ": 读不了文件"
    else
        local ok, err, n, kinds, rawOk = check(src, rel)
        if rawOk then
            plain = plain + 1
            -- 原样就能编译的文件里不可能有标注（标注在 5.1 里都是语法错误），
            -- 剥离器对它们必须一个字节都不改
            local out, m = strip(noBom(src))
            if m ~= 0 or out ~= noBom(src) then invariantBroken[#invariantBroken + 1] = rel end
        elseif ok then
            annotated = annotated + 1
            total = total + n
            for k, v in pairs(kinds) do byKind[k] = (byKind[k] or 0) + v end
        else
            bad[#bad + 1] = err
            if IN_CI then
                local file, line, msg = tostring(err):match("^(.-):(%d+): (.*)$")
                if file then print(("::error file=%s,line=%s::%s"):format(file, line, msg)) end
            end
        end
    end
end

print(("文件 %d 个：原样通过 %d，剥标注后通过 %d，失败 %d"):format(#files, plain, annotated, #bad))
print(("剥掉的标注 %d 处：local %d，函数参数 %d，for 变量 %d，返回值 %d"):format(total,
    byKind["local"] or 0, byKind.param or 0, byKind["for"] or 0, byKind["return"] or 0))
for _, e in ipairs(bad) do print("  失败  " .. tostring(e)) end
for _, f in ipairs(invariantBroken) do print("  剥离器改动了一个原本就能编译的文件  " .. f) end

local failed = #bad + #invariantBroken

--------------------------------------------------------------------------------
-- 自检：剥离器不能把真正的语法错误藏起来，也不能误伤合法代码
--------------------------------------------------------------------------------

if selfcheck then
    print("")
    print("-- 自检 --")
    local sfail = 0
    local function expect(desc, cond)
        print(("  %-4s %s"):format(cond and "通过" or "失败", desc))
        if not cond then sfail = sfail + 1 end
    end

    -- 1) 小片段：剥完能编译的 / 剥完仍然报错的 / 一个字节都不该动的
    local good = {
        { "local a:table, b : number = {}, 1", "多个名字" },
        { "local function f(x :object, y:string, ...) return x end", "local function 参数" },
        { "M = {}; function M.a.b:c(p:number) return self:d(p) end", "方法定义 + 方法调用" },
        { "local g = function(cb:ifunction) cb() end", "匿名函数参数" },
        { "for i:number = 1, 3 do end; for _, v:table in ipairs({}) do end", "两种 for" },
        { "function f(a) : number return a end", "返回值标注" },
        { "local t = {}\nlocal x\n:\nnumber\n= 1", "跨行标注（行号保持）" },
    }
    for _, g in ipairs(good) do
        local ok, err = check(g[1], "snippet")
        expect("能编译：" .. g[2], ok)
    end
    local untouched = {
        { "local s = obj:Get(); obj:Set('k', 1); obj:Do{1}; obj:Do'x'", "方法调用" },
        { "local s = 'local x:table = 1'; local t = \"for i:number\"", "字符串里的冒号" },
        { "-- local x:table\n--[==[ local y:number ]==]\nlocal z = 1", "注释里的冒号" },
        { "local s = [=[ function f(a:number) ]=]", "长字符串里的冒号" },
        { "local s = 'a\\\r\nlocal b:table'", "CRLF 续行的字符串" },
    }
    for _, u in ipairs(untouched) do
        local out, n = strip(u[1])
        expect("不改动：" .. u[2], out == u[1] and n == 0)
    end
    local broken = {
        { "x:number = 1", "普通赋值上的标注（仓库里没有这种写法，剥离器不处理，必须报错）" },
        { "local a : = 1", "冒号后面没有类型" },
        { "local a:table = {", "缺右括号" },
        { "local function f(a:number) return a", "缺 end" },
        { "local s = 'unterminated", "未闭合字符串" },
        { "local a:table:number = 1", "两个标注叠在一起" },
    }
    for _, b in ipairs(broken) do
        local ok = check(b[1], "snippet")
        expect("报错：" .. b[2], not ok)
    end

    -- 2) 真实文件注入错误：从带标注的文件里挑几个，在指定行塞一行错误代码，
    --    要求编译失败，并且报错行号就是注入的那一行（证明剥离不移位）
    local picked = {}
    for _, rel in ipairs(files) do
        local src = readFile(root .. "/" .. rel)
        if src and not compile(noBom(src), "x") then picked[#picked + 1] = { rel, noBom(src) } end
        if #picked >= 4 then break end
    end
    local injections = {
        { "local = 1", "local 后面没有名字" },
        { "if true then", "缺 end" },
        { "x = (1 +)", "表达式缺操作数" },
        { "g_value:number = 5", "全局赋值上的标注" },
    }
    for i, p in ipairs(picked) do
        local lines = {}
        for l in (p[2] .. "\n"):gmatch("(.-)\r?\n") do lines[#lines + 1] = l end
        local inj = injections[i]
        local at = math.max(1, math.floor(#lines / 2))
        -- 插在一个空行或顶层语句前比较稳妥：找中间往后第一行以非空白开头且不是 end/else 的行
        while at < #lines and not (lines[at]:match("^[%a_]") and not lines[at]:match("^end")
            and not lines[at]:match("^else")) do at = at + 1 end
        table.insert(lines, at, inj[1])
        local ok, err = check(table.concat(lines, "\n"), p[1])
        local line = tonumber(tostring(err):match(":(%d+):"))
        -- "缺 end" 一类错误报在文件尾，不要求行号相等
        local lineOk = inj[2] == "缺 end" or line == at
        expect(("注入 %s → %s 第 %d 行（报在第 %s 行）"):format(inj[2], p[1], at, tostring(line)), (not ok) and lineOk)
    end

    print(sfail == 0 and "自检：全部符合预期" or ("自检：%d 项不符合预期"):format(sfail))
    failed = failed + sfail
end

print("RESULT: " .. (failed == 0 and "PASS" or "FAIL"))
os.exit(failed == 0 and 0 or 1)
