-- Smoke-Test MJ Talent Sequence (Lua 5.1).
-- Aufruf: python tools/run_harness.py MJTalentSequence/tests/smoke_harness.lua MJTalentSequence
--
-- Lädt die Addon-Dateien in TOC-Reihenfolge gegen einen WoW-Mock (wow_mock.lua) und spielt Login,
-- Übernahme aus MJTalentPath, Aufnahme mit Regeln und Darstellung, Fortschritt, Schwellen unabhängig vom echten Stand,
-- Prüfung, Spec-Wechsel, Menü, Einstellungen und Fehlerisolierung durch (scenario.lua).
-- Danach: deDE muss dieselben Schlüssel haben wie enUS.
local ADDON_DIR = ...
local TESTS = ADDON_DIR .. "/tests/"
local ADDON = "MJTalentSequence"

local function read(path)
	local f = assert(io.open(path, "r"), "fehlt: " .. path)
	local s = f:read("*a")
	f:close()
	return s
end

local function tocFiles()
	local files = {}
	for line in read(ADDON_DIR .. "/" .. ADDON .. ".toc"):gmatch("[^\r\n]+") do
		line = line:gsub("^%s+", ""):gsub("%s+$", "")
		if line ~= "" and not line:match("^#") then
			local localeOnly = line:match("AllowLoadTextLocale")
			line = line:gsub("%s*%[.*%]$", ""):gsub("\\", "/")
			files[#files + 1] = { path = line, localeOnly = localeOnly }
		end
	end
	return files
end

local function exec(src, name, ...)
	local fn = assert(loadstring(src, "@" .. name))
	return fn(...)
end

-- Lauf 1: enUS-Client, komplettes Szenario
exec(read(TESTS .. "wow_mock.lua"), "wow_mock.lua")
NS = {}
for _, f in ipairs(tocFiles()) do
	if not f.localeOnly then
		exec(read(ADDON_DIR .. "/" .. f.path), f.path, ADDON, NS)
		print("loaded:", f.path)
	end
end
local ok, err = pcall(exec, read(TESTS .. "scenario.lua"), "scenario.lua")
local passed = 0
for _, entry in ipairs(LOG) do if entry:match("^ok") then passed = passed + 1 end end
if not ok then
	for _, entry in ipairs(LOG) do print("LOG", entry) end
	error(err, 0)
end
print(("Szenario: %d Prüfungen grün"):format(passed))

-- Lauf 2: deDE hat alle Schlüssel von enUS (und keine zusätzlichen)
local en, de = {}, {}
exec(read(ADDON_DIR .. "/Locales/enUS.lua"), "enUS", ADDON, { L = en })
exec(read(ADDON_DIR .. "/Locales/deDE.lua"), "deDE", ADDON, { L = de })
local missing = {}
for k in pairs(en) do if de[k] == nil then missing[#missing + 1] = "deDE fehlt " .. k end end
for k in pairs(de) do if en[k] == nil then missing[#missing + 1] = "enUS fehlt " .. k end end
for k, v in pairs(en) do
	local _, a = v:gsub("%%[ds]", "")
	local _, b = (de[k] or ""):gsub("%%[ds]", "")
	if de[k] and a ~= b then missing[#missing + 1] = "Platzhalter ungleich " .. k end
end
assert(#missing == 0, table.concat(missing, "\n"))
print("Locales: deDE und enUS vollständig")
