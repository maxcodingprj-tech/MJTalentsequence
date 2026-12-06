local _, ns = ...
local L = ns.L

-- Einstellungen (Optionen > AddOns > MJ Talent Sequence). Alle Wege (Seite, Rechtsklick-Menü,
-- Shift-Klick) laufen über ns.SetOption, damit die Einstellungsseite immer den echten Wert zeigt.
local settings = {}

local function Changed()
	if ns.bar then ns.bar:QueueRefresh() end
end

function ns.SetOption(key, value)
	local setting = settings[key]
	if setting and setting.SetValue then
		setting:SetValue(value)   -- schreibt ns.db[key] und ruft Changed auf
	else
		ns.db[key] = value
		Changed()
	end
end

function ns.RegisterSettings()
	if ns.settingsCategory or not Settings or not Settings.RegisterVerticalLayoutCategory then return end
	local category = Settings.RegisterVerticalLayoutCategory(ns.TITLE)
	local function Add(key, name, tip)
		local setting = Settings.RegisterAddOnSetting(category, "MJTALENTSEQUENCE_" .. key:upper(), key, ns.db,
			Settings.VarType.Boolean, name, ns.DEFAULTS[key])
		setting:SetValueChangedCallback(Changed)
		Settings.CreateCheckbox(category, setting, tip)
		settings[key] = setting
	end
	Add("minimal", L.SETTING_MINIMAL, L.SETTING_MINIMAL_TIP)
	Add("tooltips", L.MENU_TOOLTIPS, L.SETTING_TOOLTIPS_TIP)
	Settings.RegisterAddOnCategory(category)
	ns.settingsCategory = category
end

function ns.OpenSettings()
	if not ns.settingsCategory then ns.RegisterSettings() end
	if ns.settingsCategory and Settings.OpenToCategory then
		Settings.OpenToCategory(ns.settingsCategory:GetID())
	end
end

-- /mjts check: Regeln des Addons mit dem echten Zustand im Spiel vergleichen
function ns.CheckRules()
	local tf = ns.bar and ns.bar.tf
	if not tf or not tf:IsShown() then
		ns.Print(L.CHECK_NO_TREE)
		return
	end
	local m = ns.Model.Build(tf)
	local r = ns.Model.Check(m)
	if r.gateAll + r.edgeAll == 0 then
		ns.Print(L.CHECK_NOTHING)
	elseif r.gateOK == r.gateAll and r.edgeOK == r.edgeAll then
		ns.Print(L.CHECK_OK:format(r.gateOK, r.gateAll, r.edgeOK, r.edgeAll))
	else
		local names = {}
		for name in pairs(r.bad) do names[#names + 1] = name end
		table.sort(names)
		ns.Print(L.CHECK_BAD:format(r.gateOK, r.gateAll, r.edgeOK, r.edgeAll, table.concat(names, ", ")))
	end
end
