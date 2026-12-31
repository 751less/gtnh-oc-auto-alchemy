"""Run the Ballad of Alchemy Lua test suite with an embedded Lua 5.3 runtime."""

from pathlib import Path

from lupa.lua53 import LuaRuntime


def main() -> None:
    root = Path(__file__).resolve().parents[1]
    test_file = Path(__file__).with_name("run.lua")
    runtime = LuaRuntime(unpack_returned_tuples=True)
    runtime.globals().ALCHEMY_ROOT = str(root).replace("\\", "/")
    runtime.execute(test_file.read_text(encoding="utf-8"))


if __name__ == "__main__":
    main()
