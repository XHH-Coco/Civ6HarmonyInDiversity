# -*- coding: utf-8 -*-
"""没有 Lua 5.1 解释器时的替代入口，CI 也用它。

    pip install lupa
    python drive.py               # 等价于 lua run.lua
    python drive.py --selfcheck   # 等价于 lua run.lua --selfcheck

固定用 lupa 自带的 Lua 5.1 运行时（lupa.lua51），和游戏内嵌的语言版本对齐；
测试本身用到 setfenv / loadstring，也只能在 5.1 上跑。退出码 0 = 通过，1 = 有不一致。
"""
import os
import sys

try:
    import lupa.lua51 as lupa51
except ImportError:
    sys.exit("需要 lupa（2.x，带 lua51 运行时）：pip install lupa")

HERE = os.path.dirname(os.path.abspath(__file__))

lua = lupa51.LuaRuntime(unpack_returned_tuples=True)
# os.exit 会把 Python 进程一起带走，换成抛错并把码存下来
lua.execute("""
    local code
    os.exit = function(c) code = c; error("__harness_exit__", 0) end
    __harness_code = function() return code end
""")
lua.globals().arg = lua.table_from({0: os.path.join(HERE, "run.lua").replace("\\", "/"),
                                    **{i + 1: a for i, a in enumerate(sys.argv[1:])}})

with open(os.path.join(HERE, "run.lua"), encoding="utf-8") as fh:
    src = fh.read()
try:
    lua.execute(src)
except lupa51.LuaError as exc:
    if "__harness_exit__" not in str(exc):
        print("LUA ERROR:", exc)
        sys.exit(2)
sys.exit(lua.eval("__harness_code()") or 0)
