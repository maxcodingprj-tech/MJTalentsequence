"""Smoke-Test ohne Spiel (Lua 5.1 über das Python-Paket lupa).

Aufruf (im Repo-Root):  pip install lupa  &&  python tests/run.py
Lädt die Addon-Dateien in TOC-Reihenfolge gegen tests/wow_mock.lua und spielt tests/scenario.lua durch.
"""
import os
import sys
from lupa.lua51 import LuaRuntime

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
lua = LuaRuntime()
src = open(os.path.join(ROOT, "tests", "smoke_harness.lua"), encoding="utf-8").read()
fn = lua.execute("return function(src, dir) local f = assert(loadstring(src, 'harness')); return f(dir) end")
try:
    fn(src, ROOT)
except Exception as e:  # Lua-Fehler lesbar ausgeben, Exit-Code != 0 für CI
    print(e)
    sys.exit(1)
