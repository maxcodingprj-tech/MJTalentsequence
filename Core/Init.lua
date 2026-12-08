local addonName, ns = ...
ns.name = addonName
ns.TITLE = "MJ Talent Sequence"
ns.L = setmetatable(ns.L or {}, { __index = function(_, k) return k end })

ns.MAX_POINTS = 51   -- Stufe 10 bis 60, ein Punkt pro Stufe
ns.FIRST_LEVEL = 10

function ns.LevelForStep(i)
	return ns.FIRST_LEVEL + i - 1
end

---------------------------------------------------------------- Events
local frame = CreateFrame("Frame")
local handlers = {}

frame:SetScript("OnEvent", function(_, event, ...)
	local list = handlers[event]
	if not list then return end
	for i = 1, #list do list[i](event, ...) end
end)

function ns:On(event, fn)
	local list = handlers[event]
	if not list then
		list = {}
		handlers[event] = list
		frame:RegisterEvent(event)
	end
	list[#list + 1] = fn
end

-- Wie ns:On, aber nur für Events, die dieser Client kennt (unbekannte Events werfen sonst einen Fehler)
function ns:OnIfValid(event, fn)
	if C_EventUtils and C_EventUtils.IsEventValid and not C_EventUtils.IsEventValid(event) then return end
	self:On(event, fn)
end

---------------------------------------------------------------- Ausgaben
function ns.Print(msg)
	DEFAULT_CHAT_FRAME:AddMessage("|cffd8b25f" .. ns.TITLE .. "|r: " .. msg)
end

function ns.Error(msg)
	if UIErrorsFrame then
		UIErrorsFrame:AddMessage(msg, 1, 0.1, 0.1, 1)
	else
		ns.Print(msg)
	end
end

function ns.Sound(key)
	local id = SOUNDKIT and SOUNDKIT[key]
	if id then PlaySound(id) end
end

-- Fehler im UI-Code einmal melden (BugSack sieht ihn trotzdem), statt bei jedem Event erneut zu werfen
local reported = {}
function ns.SafeCall(fn, ...)
	local ok, err = pcall(fn, ...)
	if not ok then
		err = tostring(err)
		if not reported[err] then
			reported[err] = true
			local handler = geterrorhandler and geterrorhandler()
			if handler then handler(err) end
		end
	end
	return ok
end

---------------------------------------------------------------- SavedVariables
ns.DEFAULTS = { tooltips = true, minimal = false, autoAdjust = false }

-- Nur gültige Schritte behalten: { node = Zahl, spell = Zahl|nil }, höchstens MAX_POINTS
local function CleanSteps(list)
	local out = {}
	if type(list) ~= "table" then return out end
	for _, step in ipairs(list) do
		if #out >= ns.MAX_POINTS then break end
		if type(step) == "table" and type(step.node) == "number" then
			out[#out + 1] = { node = step.node, spell = type(step.spell) == "number" and step.spell or nil }
		end
	end
	return out
end

local function CleanSpecs(specs)
	local out = {}
	if type(specs) ~= "table" then return out end
	for _, spec in ipairs({ 1, 2 }) do
		local s = specs[spec]
		if type(s) == "table" then out[spec] = { steps = CleanSteps(s.steps) } end
	end
	return out
end

local function HasSteps(list)
	for _, s in pairs(list) do
		if s.steps and #s.steps > 0 then return true end
	end
	return false
end

ns.MAX_NAME = 40

local function CleanName(name)
	if type(name) ~= "string" then return nil end
	name = name:gsub("[%c|]", ""):match("^%s*(.-)%s*$")
	if name == "" then return nil end
	if #name > ns.MAX_NAME then name = name:sub(1, ns.MAX_NAME) end
	return name
end

-- Mehrere Sequenzen pro Charakter (ab 1.2.0): sequences = { {name, steps}, … }, active[1|2] = Index.
-- Die Bäume gehören zur Klasse, deshalb kann jede Spec-Gruppe jede Sequenz verwenden.
-- Rückgabe: bereinigte Liste + Zuordnung alter Index -> neuer Index (für die Auswahl je Spec)
local function CleanSequences(list)
	local out, remap = {}, {}
	if type(list) ~= "table" then return out, remap end
	for i, seq in ipairs(list) do
		if type(seq) == "table" then
			out[#out + 1] = { name = CleanName(seq.name) or ns.L.SEQ_DEFAULT:format(#out + 1), steps = CleanSteps(seq.steps) }
			remap[i] = #out
		end
	end
	return out, remap
end

local function SpecName(spec)
	return spec == 2 and ns.L.SEQ_SECONDARY or ns.L.SEQ_PRIMARY
end

-- Alte Ablage specs[1|2].steps (1.0/1.1, MJTalentPath) als Sequenzen anhängen
local function AppendSpecs(c, specs)
	for _, spec in ipairs({ 1, 2 }) do
		local s = specs[spec]
		if s and #s.steps > 0 then
			c.sequences[#c.sequences + 1] = { name = ns:UniqueName(SpecName(spec)), steps = s.steps }
			c.active[spec] = #c.sequences
		end
	end
end

local function InitDB()
	local db = MJTalentSequenceDB
	if type(db) ~= "table" then db = {} end
	local c = MJTalentSequenceCharDB
	if type(c) ~= "table" then c = {} end
	ns.cdb = c

	local oldSpecs = CleanSpecs(c.specs)
	local remap
	c.sequences, remap = CleanSequences(c.sequences)
	local active = type(c.active) == "table" and c.active or {}
	c.active = {}
	for _, spec in ipairs({ 1, 2 }) do
		local i = active[spec]
		if type(i) == "number" and remap[i] then c.active[spec] = remap[i] end
	end
	-- Umstellung 1.1 -> 1.2: Reihenfolge je Spec wird zur Sequenz „Primary“/„Secondary“
	if c.specs ~= nil then
		AppendSpecs(c, oldSpecs)
		c.specs = nil
	end

	-- Einmalige Übernahme aus dem Vorgänger MJTalentPath (dessen Daten sind nur geladen,
	-- solange der alte Ordner noch installiert ist; OptionalDeps sorgt für die Reihenfolge)
	local oldChar, oldAcc = rawget(_G, "MJTalentPathCharDB"), rawget(_G, "MJTalentPathDB")
	if not db.legacyImported and type(oldAcc) == "table" then
		if type(oldAcc.tooltips) == "boolean" then db.tooltips = oldAcc.tooltips end
		if type(oldAcc.minimal) == "boolean" then db.minimal = oldAcc.minimal end
		db.legacyImported = true
	end
	if not c.legacyImported and type(oldChar) == "table" then
		local old = CleanSpecs(oldChar.specs)
		if HasSteps(old) and not HasSteps(c.sequences) then
			AppendSpecs(c, old)
			ns.migrated = true
		end
		c.legacyImported = true
	end

	for k, v in pairs(ns.DEFAULTS) do
		if type(db[k]) ~= type(v) then db[k] = v end
	end
	-- Gemerkte Punkte-Schwellen je Spiel-Bedingung (condID -> Punkte), accountweit
	if type(db.gateCache) ~= "table" then db.gateCache = {} end
	db.version, c.version = 1, 2
	MJTalentSequenceDB, MJTalentSequenceCharDB = db, c
	ns.db, ns.cdb = db, c
end

---------------------------------------------------------------- Sequenzen
function ns:Sequences()
	return self.cdb.sequences
end

-- Name, den noch keine Sequenz trägt (sonst „Name 2“, „Name 3“ …)
function ns:UniqueName(base)
	local taken = {}
	for _, seq in ipairs(self.cdb.sequences) do taken[seq.name:lower()] = true end
	base = CleanName(base) or ns.L.SEQ_DEFAULT:format(#self.cdb.sequences + 1)
	if not taken[base:lower()] then return base end
	for n = 2, 999 do
		local name = ("%s %d"):format(base:sub(1, ns.MAX_NAME - 4), n)
		if not taken[name:lower()] then return name end
	end
	return base
end

function ns:AddSequence(name, steps)
	local list = self.cdb.sequences
	list[#list + 1] = { name = self:UniqueName(name), steps = steps or {} }
	return #list
end

-- Aktive Sequenz einer Spec-Gruppe (1 = Primary, 2 = Secondary); fehlt sie, wird sie angelegt
function ns:GetSequence(specGroup)
	local c = self.cdb
	local i = c.active[specGroup]
	if not (i and c.sequences[i]) then
		i = self:AddSequence(SpecName(specGroup))
		c.active[specGroup] = i
	end
	return c.sequences[i], i
end

-- Liste der Schritte { node = nodeID, spell = spellID } der aktiven Sequenz einer Spec-Gruppe
function ns:GetSteps(specGroup)
	return (self:GetSequence(specGroup)).steps
end

-- Nur nachsehen, nichts anlegen (Anzeige, Tooltips, Menü): Sequenz + Index oder nil
function ns:PeekSequence(specGroup)
	local i = self.cdb.active[specGroup]
	local seq = i and self.cdb.sequences[i]
	if seq then return seq, i end
end

local NO_STEPS = setmetatable({}, { __newindex = function() error("read-only") end })
function ns:PeekSteps(specGroup)
	local seq = self:PeekSequence(specGroup)
	return seq and seq.steps or NO_STEPS
end

-- Index einer Sequenz (Tabelle) oder nil, falls sie inzwischen gelöscht wurde
function ns:IndexOfSequence(seq)
	for i, s in ipairs(self.cdb.sequences) do
		if s == seq then return i end
	end
end

-- Name der aktiven Sequenz zum Anzeigen (ohne etwas anzulegen)
function ns:SequenceName(specGroup)
	local seq = self:PeekSequence(specGroup)
	return seq and seq.name or SpecName(specGroup)
end

function ns:SetActiveSequence(specGroup, index)
	if self.cdb.sequences[index] then self.cdb.active[specGroup] = index end
end

function ns:RenameSequence(index, name)
	local seq = self.cdb.sequences[index]
	name = CleanName(name)
	if not seq or not name then return false end
	if name:lower() ~= seq.name:lower() then name = self:UniqueName(name) end
	seq.name = name
	return true
end

-- Sequenz löschen; Spec-Gruppen, die sie benutzt haben, wechseln auf eine andere (die nicht schon die
-- andere Spec-Gruppe benutzt), sonst wird beim nächsten Zugriff eine leere angelegt
function ns:DeleteSequence(index)
	local c = self.cdb
	if not c.sequences[index] then return false end
	table.remove(c.sequences, index)
	local orphaned = {}
	for _, spec in ipairs({ 1, 2 }) do
		local i = c.active[spec]
		if i == index then
			c.active[spec] = nil
			orphaned[#orphaned + 1] = spec
		elseif i and i > index then
			c.active[spec] = i - 1
		end
	end
	for _, spec in ipairs(orphaned) do
		local other = c.active[3 - spec]
		for i = 1, #c.sequences do
			if i ~= other then c.active[spec] = i break end
		end
	end
	return true
end

---------------------------------------------------------------- Start
ns:On("ADDON_LOADED", function(_, name)
	if name == addonName then InitDB() end
end)

ns:On("PLAYER_LOGIN", function()
	if ns.RegisterSettings then ns.RegisterSettings() end
	if ns.migrated then ns.Print(ns.L.MIGRATED) end

	local function Attach()
		local tf = PlayerSpellsFrame and PlayerSpellsFrame.TalentsFrame
		if tf and not ns.bar then ns.SafeCall(ns.Bar.Create, ns.Bar, tf) end
	end
	if C_AddOns.IsAddOnLoaded("Blizzard_PlayerSpells") then
		Attach()
	else
		EventUtil.ContinueOnAddOnLoaded("Blizzard_PlayerSpells", Attach)
	end
end)

---------------------------------------------------------------- Befehle
local function Slash(msg)
	msg = (msg or ""):lower():match("^%s*(.-)%s*$")
	if msg == "check" then
		ns.CheckRules()
	elseif msg == "import" then
		ns.ShowImport()
	elseif msg == "help" or msg == "?" then
		ns.Print(ns.L.SLASH_HELP)
	else
		ns.OpenSettings()
	end
end

SLASH_MJTALENTSEQUENCE1 = "/mjts"
SLASH_MJTALENTSEQUENCE2 = "/talentsequence"
SlashCmdList.MJTALENTSEQUENCE = Slash

-- Eintrag im AddOn-Menü der Minimap
function MJTalentSequence_OnAddonCompartmentClick()
	ns.OpenSettings()
end
