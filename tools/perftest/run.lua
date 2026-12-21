--------------------------------------------------------------------------------
-- 性能改动等价性测试（BinaryCompress / ResourceCost / RegionalYields）
--
--   cd tools/perftest
--   lua run.lua               # 需要 Lua 5.1（用到 setfenv / loadstring）
--   lua run.lua --selfcheck   # 另外把改动后的代码故意改坏几处，要求测试报 FAIL
--
-- 每个用例：versions/<名字>_before.lua（改动前）对比仓库里当前的 Gameplay/<名字>.lua，
-- 两边吃同一份桩世界，可观察的行为必须逐条一致。
--
-- 如果当前的 Gameplay/<名字>.lua 已经不等于 versions/<名字>_after.lua（后来有人有意改了
-- 玩法），这份证明就不再适用：打印提示、跳过这个用例，不算失败。
--
-- 退出码 0 = 通过（或全部跳过），1 = 有不一致或自检没抓到变异。
--------------------------------------------------------------------------------

local here = arg and arg[0] and arg[0]:match("^(.*)[/\\][^/\\]*$") or "."
local root = here .. "/../.."
local IN_CI = os.getenv("GITHUB_ACTIONS") == "true"

if not (setfenv and loadstring) then
    print("需要 Lua 5.1（当前 " .. _VERSION .. " 没有 setfenv / loadstring）。没有的话用 python drive.py。")
    os.exit(2)
end

local selfcheck = false
for _, a in ipairs(arg or {}) do
    if a == "--selfcheck" then selfcheck = true end
end

dofile(here .. "/common.lua")

local SEED = 20261215

local CASES = {
    {
        name = "BinaryCompress", script = "case_binary_compress.lua",
        mutants = {
            { "if plot:GetProperty(bitKey) ~= bit then", "if (plot:GetProperty(bitKey) or 0) ~= bit then",
              "从没写过的位（nil）当成 0，不再写 0" },
            { "for i=BINARY_COMPRESS_MAX_EXP, 0, -1 do", "for i=BINARY_COMPRESS_MAX_EXP, 1, -1 do",
              "最低位不再处理" },
            { "if bit == 1 then", "if bit == 1 and i > 0 then", "少打印一行（只影响 print）" },
        },
    },
    {
        name = "ResourceCost", script = "case_resource_cost.lua", n = 400, selfN = 100,
        mutants = {
            { "(amount >= v.cost) and 1 or 0", "(amount > v.cost) and 1 or 0", ">= 改成 >" },
            { "sum = 2 * targetRangeCities;", "sum = targetRangeCities;", "每座靶场的消耗 2 改成 1" },
        },
    },
    {
        name = "RegionalYields", script = "case_regional_yields.lua", n = 200, selfN = 60, hdcommon = true,
        mutants = {
            { "NEIGHBORHOOD_DISTRICT_INDEX_SET[uRow.Index] = true;", "-- (unique replacements dropped)",
              "特色社区不再算作社区" },
            { "(NEIGHBORHOOD_DISTRICT_INDEX_SET[districtType] and district:IsComplete() and not district:IsPillaged())",
              "(NEIGHBORHOOD_DISTRICT_INDEX_SET[districtType] and not district:IsPillaged())",
              "未完工的社区也算" },
        },
    },
}

local function readText(path)
    local fh = io.open(path, "rb")
    if not fh then return nil end
    local s = fh:read("*a")
    fh:close()
    if s:sub(1, 3) == "\239\187\191" then s = s:sub(4) end
    return (s:gsub("\r\n", "\n"))      -- Windows 上 git 可能检出成 CRLF，统一成 LF 再比较
end

local function notice(msg)
    print("  注意：" .. msg)
    if IN_CI then print("::warning::" .. msg:gsub("\n", " ")) end
end

-- 从 HD_Common.lua 里切出 GetDistrictIndex / IsDistrictType 两个函数（从定义行到下一个顶格的 end）
local function districtHelpers(src)
    local lines = {}
    for l in (src .. "\n"):gmatch("(.-)\n") do lines[#lines + 1] = l end
    local out = {}
    for _, head in ipairs({ "Utils.GetDistrictIndex = function", "Utils.IsDistrictType = function" }) do
        local i
        for k, l in ipairs(lines) do if l:sub(1, #head) == head then i = k; break end end
        if not i then return nil end
        local j
        for k = i + 1, #lines do
            if lines[k] == "end" or lines[k]:match("^end[^%w_]") then j = k; break end
        end
        if not j then return nil end
        local part = {}
        for k = i, j do part[#part + 1] = lines[k] end
        out[#out + 1] = table.concat(part, "\n")
    end
    return table.concat(out, "\n\n") .. "\n"
end

-- 跑一个用例；newSrc 是"改动后"那一边的源码。返回 不一致列表, 摘要行（出错时返回错误信息）
local function runCase(c, newSrc, n, hdcommon)
    H_ORIG, H_NEW, H_SEED, H_N, H_HDCOMMON = c.before, newSrc, SEED, n, hdcommon
    local ok, err = pcall(function()
        dofile(here .. "/" .. c.script)
        H_Run()
    end)
    if not ok then return nil, nil, tostring(err) end
    return R.mismatches, H_Report()
end

local failed, ran, skipped = 0, 0, 0
local clock0 = os.clock()

for _, c in ipairs(CASES) do
    print(("== %s =="):format(c.name))
    local file = "Gameplay/" .. c.name .. ".lua"
    c.before = readText(here .. "/versions/" .. c.name .. "_before.lua")
    local after = readText(here .. "/versions/" .. c.name .. "_after.lua")
    c.current = readText(root .. "/" .. file)
    if not (c.before and after) then
        print("  缺少 versions/" .. c.name .. "_before.lua 或 _after.lua")
        failed = failed + 1
    elseif not c.current then
        notice(file .. " 已不存在，这份等价性证明不再适用，跳过。")
        skipped = skipped + 1
    elseif c.current ~= after then
        notice(file .. " 已经不等于 tools/perftest/versions/" .. c.name .. "_after.lua（后来有过修改），"
            .. "这份等价性证明不再适用，跳过。要重新证明，就把新的改动前 / 改动后版本放进 versions/。")
        skipped = skipped + 1
    else
        local hd
        if c.hdcommon then
            hd = readText(here .. "/versions/HD_Common_districts.lua")
            local cur = readText(root .. "/Gameplay/HD_Common.lua")
            if not cur or districtHelpers(cur) ~= hd then
                notice("Gameplay/HD_Common.lua 里的 Utils.GetDistrictIndex / Utils.IsDistrictType 和改动时不一样了。"
                    .. "RegionalYields 的改动把\"是不是社区\"的判断内联成了 NEIGHBORHOOD_DISTRICT_INDEX_SET，"
                    .. "请人工确认它是否需要跟着改。本测试仍用改动时的版本（versions/HD_Common_districts.lua）。")
            end
        end
        c.hd = hd
        local t0 = os.clock()
        local mm, lines, err = runCase(c, c.current, c.n, hd)
        ran = ran + 1
        if err then
            print("  运行出错：" .. err)
            failed = failed + 1
        else
            for _, l in ipairs(lines) do print(l) end
            for i = 1, math.min(#mm, 20) do print("  不一致  " .. mm[i]) end
            print(("  不一致 %d 处，用时 %.1f 秒 → %s"):format(#mm, os.clock() - t0, #mm == 0 and "PASS" or "FAIL"))
            if #mm > 0 then failed = failed + 1 end
            c.ok = true
        end
    end
end

if selfcheck then
    print("")
    print("== 自检：把改动后的代码故意改坏，测试必须报 FAIL ==")
    for _, c in ipairs(CASES) do
        if c.ok then
            for i, m in ipairs(c.mutants) do
                local old, new, desc = m[1], m[2], m[3]
                local s, e = c.current:find(old, 1, true)
                local again = s and c.current:find(old, e + 1, true)
                local verdict
                if not s or again then
                    verdict = "替换目标没有恰好出现一次 → 自检失败"
                    failed = failed + 1
                else
                    local mutated = c.current:sub(1, s - 1) .. new .. c.current:sub(e + 1)
                    local mm, _, err = runCase(c, mutated, c.selfN or c.n, c.hd)
                    if err or #mm > 0 then
                        verdict = err and "抓到（运行出错）" or ("抓到（不一致 %d 处）"):format(#mm)
                    else
                        verdict = "没抓到！"
                        failed = failed + 1
                    end
                end
                print(("  %-15s 变异 %d  %-28s %s"):format(c.name, i, desc, verdict))
            end
        end
    end
end

print("")
print(("用例 %d 个：运行 %d，跳过 %d；总用时 %.1f 秒"):format(#CASES, ran, skipped, os.clock() - clock0))
print("RESULT: " .. (failed == 0 and "PASS" or "FAIL"))
os.exit(failed == 0 and 0 or 1)
