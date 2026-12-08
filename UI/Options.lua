local _, ns = ...
local L = ns.L

-- Einstellungen (Optionen > AddOns > MJ Talent Sequence). Alle Wege (Seite, Zahnrad-Menü,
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

---------------------------------------------------------------- Import aus dem Wowhead-Talentrechner
local pendingImport

local function PopupEditBox(popup)
	return (popup.GetEditBox and popup:GetEditBox()) or popup.editBox or popup.EditBox
end

-- asNew: als eigene Sequenz anlegen und aktivieren, statt die aktive zu ersetzen
local function ApplyImport(steps, spec, asNew)
	if asNew then
		ns:SetActiveSequence(spec, ns:AddSequence(L.SEQ_IMPORT_NAME, {}))
	end
	local target = ns:GetSteps(spec)
	wipe(target)
	for i, st in ipairs(steps) do target[i] = st end
	ns.Print(L.IMPORTED:format(#steps, ns.MAX_POINTS))
	if asNew then ns.Print(L.SEQ_CREATED:format(ns:GetSequence(spec).name)) end
	if ns.bar then ns.bar:OfferAdjust() end
end

function ns.DoImport(text)
	local bar = ns.bar
	if not bar or not bar.tf:IsShown() then
		ns.Error(L.ERR_NOT_OPEN)
		return
	end
	local parsed, err = ns.Model.ParseWowhead(text)
	if not parsed then
		ns.Error(err)
		ns.Print(err)
		return
	end
	local _, classToken = UnitClass("player")
	if classToken and parsed.class ~= classToken:lower() then
		ns.Error(L.IMPORT_WRONG_CLASS)
		ns.Print(L.IMPORT_WRONG_CLASS)
		return
	end
	ns.Recorder:Stop()
	local spec = bar:CurrentSpec()
	local steps
	steps, err = ns.Model.ImportWowhead(ns.Model.Build(bar.tf), parsed)
	if not steps then
		ns.Error(err)
		ns.Print(err)
		return
	end
	if #ns:GetSteps(spec) > 0 then
		pendingImport = { steps = steps, spec = spec }
		StaticPopup_Show("MJTALENTSEQUENCE_IMPORT_REPLACE", ns:GetSequence(spec).name)
	else
		ApplyImport(steps, spec)
	end
end

function ns.ShowImport()
	if not ns.bar or not ns.bar.tf:IsShown() then
		ns.Error(L.ERR_NOT_OPEN)
		return
	end
	StaticPopup_Show("MJTALENTSEQUENCE_IMPORT")
end

StaticPopupDialogs.MJTALENTSEQUENCE_IMPORT = {
	text = L.IMPORT_PROMPT,
	button1 = L.BUTTON_IMPORT,
	button2 = CANCEL,
	hasEditBox = true,
	editBoxWidth = 360,
	maxLetters = 0,
	OnShow = function(self)
		local eb = PopupEditBox(self)
		if eb then eb:SetText(""); eb:SetFocus() end
	end,
	OnAccept = function(self)
		local eb = PopupEditBox(self)
		ns.DoImport(eb and eb:GetText() or "")
	end,
	EditBoxOnEnterPressed = function(self)
		local text = self:GetText()
		self:GetParent():Hide()
		ns.DoImport(text)
	end,
	EditBoxOnEscapePressed = function(self) self:GetParent():Hide() end,
	timeout = 0,
	whileDead = true,
	hideOnEscape = true,
	preferredIndex = 3,
}

StaticPopupDialogs.MJTALENTSEQUENCE_IMPORT_REPLACE = {
	text = L.CONFIRM_IMPORT_REPLACE,
	button1 = L.BUTTON_REPLACE,
	button2 = CANCEL,
	button3 = L.BUTTON_IMPORT_NEW,
	OnAccept = function()
		if pendingImport then ApplyImport(pendingImport.steps, pendingImport.spec) end
		pendingImport = nil
	end,
	OnAlt = function()
		if pendingImport then ApplyImport(pendingImport.steps, pendingImport.spec, true) end
		pendingImport = nil
	end,
	OnCancel = function() pendingImport = nil end,
	timeout = 0,
	whileDead = true,
	hideOnEscape = true,
	preferredIndex = 3,
}
