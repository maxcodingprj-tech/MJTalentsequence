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
ns.DEFAULTS = { tooltips = true, minimal = false }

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

local function HasSteps(specs)
	for _, s in pairs(specs) do
		if s.steps and #s.steps > 0 then return true end
	end
	return false
end

local function InitDB()
	local db = MJTalentSequenceDB
	if type(db) ~= "table" then db = {} end
	local c = MJTalentSequenceCharDB
	if type(c) ~= "table" then c = {} end
	c.specs = CleanSpecs(c.specs)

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
		if HasSteps(old) and not HasSteps(c.specs) then
			c.specs = old
			ns.migrated = true
		end
		c.legacyImported = true
	end

	for k, v in pairs(ns.DEFAULTS) do
		if type(db[k]) ~= type(v) then db[k] = v end
	end
	-- Gemerkte Punkte-Schwellen je Spiel-Bedingung (condID -> Punkte), accountweit
	if type(db.gateCache) ~= "table" then db.gateCache = {} end
	db.version, c.version = 1, 1
	MJTalentSequenceDB, MJTalentSequenceCharDB = db, c
	ns.db, ns.cdb = db, c
end

-- Liste der Schritte { node = nodeID, spell = spellID } einer Spec-Gruppe (1 = Primary, 2 = Secondary)
function ns:GetSteps(specGroup)
	local s = self.cdb.specs[specGroup]
	if not s then
		s = { steps = {} }
		self.cdb.specs[specGroup] = s
	end
	return s.steps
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
