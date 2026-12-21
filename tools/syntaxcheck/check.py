# -*- coding: utf-8 -*-
"""没有 Lua 5.1 解释器时的入口，CI 也用它。

    pip install lupa
    python check.py               # 检查仓库里所有被 git 跟踪的 .lua
    python check.py --selfcheck   # 另外验证剥离器不会把真错误藏起来

和 `lua check.lua` 等价，但固定用 lupa 自带的 Lua 5.1 运行时（lupa.lua51），
不受系统里装的是哪个版本影响。退出码 0 = 通过，1 = 有失败。
"""
import os
import subprocess
import sys

try:
    import lupa.lua51 as lupa51
except ImportError:
    sys.exit("需要 lupa（2.x，带 lua51 运行时）：pip install lupa")

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = subprocess.run(["git", "-C", HERE, "rev-parse", "--show-toplevel"],
                      check=True, capture_output=True, text=True).stdout.strip()
FILES = subprocess.run(["git", "-C", ROOT, "ls-files", "-z", "*.lua"],
                       check=True, capture_output=True).stdout.decode("utf-8").split("\0")
FILES = [f for f in FILES if f]

lua = lupa51.LuaRuntime(unpack_returned_tuples=True)
g = lua.globals()
g.CHECK_ROOT = ROOT.replace("\\", "/")
g.CHECK_FILES = lua.table_from(FILES)
# os.exit 会把 Python 进程一起带走，换成抛错并把码存下来
lua.execute("""
    local code
    os.exit = function(c) code = c; error("__harness_exit__", 0) end
    __harness_code = function() return code end
""")
g.arg = lua.table_from({0: os.path.join(HERE, "check.lua").replace("\\", "/"),
                        **{i + 1: a for i, a in enumerate(sys.argv[1:])}})

with open(os.path.join(HERE, "check.lua"), encoding="utf-8") as fh:
    src = fh.read()
try:
    lua.execute(src)
except lupa51.LuaError as exc:
    if "__harness_exit__" not in str(exc):
        print("LUA ERROR:", exc)
        sys.exit(2)
sys.exit(lua.eval("__harness_code()") or 0)
