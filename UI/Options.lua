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
	Add("autoAdjust", L.SETTING_AUTO_ADJUST, L.SETTING_AUTO_ADJUST_TIP)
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

local function PopupEditBox(popup)
	return (popup.GetEditBox and popup:GetEditBox()) or popup.editBox or popup.EditBox
end

-- Standardname eines Imports: Quelle + Baum mit den meisten Punkten, z. B. „WH-Assassination“, „ICV-Combat“
function ns.ImportName(steps, source)
	local m = ns.model
	local pts, best = {}, nil
	for _, st in ipairs(steps) do
		local n = m and m.nodes[st.node]
		if n then pts[n.group] = (pts[n.group] or 0) + 1 end
	end
	for _, g in ipairs(m and m.groupOrder or {}) do
		if (pts[g] or 0) > 0 and (not best or pts[g] > pts[best]) then best = g end
	end
	local tree = best and m.groupNames[best]
	return tree and (source .. "-" .. tree) or source
end

-- data = { steps, spec, source, seq }: seq = Ziel beim Ersetzen (Tabelle, wie beim Öffnen der Rückfrage).
-- asNew: als eigene Sequenz anlegen und aktivieren. Neue (oder bisher leere) Sequenzen bekommen den
-- Standardnamen und gleich die Frage nach einem eigenen Namen.
local function ApplyImport(data, asNew)
	ns.Recorder:Stop()
	ns.Recorder:StopPreview(true)
	local steps, spec = data.steps, data.spec
	local name = ns.ImportName(steps, data.source or "WH")
	local seq = data.seq
	if asNew then
		seq = ns.cdb.sequences[ns:AddSequence(name, {})]
	elseif not seq then
		seq = ns:GetSequence(spec)
	elseif not ns:IndexOfSequence(seq) then
		return   -- Ziel wurde inzwischen gelöscht
	end
	local fresh = asNew or #seq.steps == 0
	if fresh and not asNew then ns:RenameSequence(ns:IndexOfSequence(seq), name) end
	ns:SetActiveSequence(spec, ns:IndexOfSequence(seq))
	wipe(seq.steps)
	for i, st in ipairs(steps) do seq.steps[i] = st end
	ns.Print(L.IMPORTED:format(seq.name, #steps, ns.MAX_POINTS))
	if not ns.bar then return end
	-- Keine Anpassen-Rückfrage hinterher (zu viele Fenster nacheinander): Weicht die Sequenz von den gelernten
	-- Talenten ab, zeigt die Leiste das Warnsymbol.
	ns.bar:Refresh()
	if fresh then
		StaticPopup_Show("MJTALENTSEQUENCE_NAME_IMPORT", seq.name, nil, { seq = seq })
	end
end

local function Fail(err)
	ns.Error(err)
	ns.Print(err)
end

-- firstTree: bei Links ohne Reihenfolge der Baum (Index wie im Link), mit dem begonnen wird
function ns.DoImport(text, firstTree)
	local bar = ns.bar
	if not bar or not bar.tf:IsShown() then
		ns.Error(L.ERR_NOT_OPEN)
		return
	end
	local _, classToken = UnitClass("player")
	local myClass = classToken and classToken:lower()

	-- Icy Veins: Reihenfolge steht immer im Link
	local icy = ns.Model.ParseIcyVeins(text)
	if icy then
		if icy.class and myClass and icy.class ~= myClass then return Fail(L.IMPORT_WRONG_CLASS) end
		ns.Recorder:Stop()
		local steps, e = ns.Model.ImportIcyVeins(ns.Model.Build(bar.tf), icy, icy.class or myClass)
		if not steps then return Fail(e) end
		return ns.FinishImport(steps, bar:CurrentSpec(), "ICV")
	end

	local parsed, err = ns.Model.ParseWowhead(text)
	if not parsed then return Fail(err) end
	if myClass and parsed.class ~= myClass then return Fail(L.IMPORT_WRONG_CLASS) end
	ns.Recorder:Stop()
	local m = ns.Model.Build(bar.tf)

	-- Ohne Reihenfolge und mehrere Bäume geskillt: kurz fragen, wo es losgeht
	if not parsed.order and not firstTree then
		local final, points = ns.Model.WowheadRanks(m, parsed)
		if not final then return Fail(points) end
		local trees = {}
		for t = 1, 3 do
			if (points[t] or 0) > 0 then trees[#trees + 1] = t end
		end
		if #trees > 1 then
			ns.AskStartTree(m, trees, points, text)
			return
		end
		firstTree = trees[1]
	end

	local spec = bar:CurrentSpec()
	local steps
	steps, err = ns.Model.ImportWowhead(m, parsed, firstTree)
	if not steps then return Fail(err) end
	if not parsed.order then ns.Print(L.IMPORT_GENERATED) end
	ns.FinishImport(steps, spec, "WH")
end

-- Fertige Schritte übernehmen: in eine leere Sequenz direkt, sonst Ersetzen / Als neue importieren
function ns.FinishImport(steps, spec, source)
	local seq = ns:PeekSequence(spec)
	local data = { steps = steps, spec = spec, source = source, seq = seq }
	if seq and #seq.steps > 0 then
		StaticPopup_Show("MJTALENTSEQUENCE_IMPORT_REPLACE", seq.name, nil, data)
	else
		ApplyImport(data, false)
	end
end

-- Auswahl des Start-Baums als kleines Menü (Namen und Punkte kommen erst aus dem Link)
function ns.AskStartTree(m, trees, points, text)
	local names = {}
	for k, g in ipairs(m.groupOrder) do names[k] = m.groupNames[g] end
	local owner = ns.bar.frame:IsShown() and ns.bar.frame or ns.bar.side
	MenuUtil.CreateContextMenu(owner, function(_, root)
		root:CreateTitle(L.IMPORT_START_TREE)
		for _, t in ipairs(trees) do
			root:CreateButton(L.IMPORT_TREE_ENTRY:format(names[t] or ("#" .. t), points[t]), function()
				ns.DoImport(text, t)
			end)
		end
	end)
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
	button3 = L.BUTTON_IMPORT_AS_NEW,
	OnAccept = function(_, data) if data then ApplyImport(data, false) end end,
	OnAlt = function(_, data) if data then ApplyImport(data, true) end end,
	timeout = 0,
	whileDead = true,
	hideOnEscape = true,
	preferredIndex = 3,
}

-- Namensfrage direkt nach einem Import: wie Umbenennen, nur mit passendem Text
do
	local d = {}
	for k, v in pairs(StaticPopupDialogs.MJTALENTSEQUENCE_RENAME) do d[k] = v end
	d.text = L.IMPORT_NAME_PROMPT
	d.button1 = L.BUTTON_SAVE_NAME
	StaticPopupDialogs.MJTALENTSEQUENCE_NAME_IMPORT = d
end
