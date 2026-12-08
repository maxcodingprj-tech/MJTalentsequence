-- Minimaler WoW-Mock für den MJ-Talent-Sequence-Smoke-Test (Lua 5.1)
LOG = {}
local function log(...) local t = {} for i = 1, select("#", ...) do t[i] = tostring((select(i, ...))) end LOG[#LOG + 1] = table.concat(t, " ") end
_G.log = log

function wipe(t) for k in pairs(t) do t[k] = nil end return t end
format = string.format

local Obj = {}
local MT = { __index = function(t, k)
	local v = rawget(Obj, k)
	if v ~= nil then return v end
	if type(k) == "string" and k:match("^%u") then return function() end end
	return nil
end }
local function New(kind, parent)
	return setmetatable({ _kind = kind, _parent = parent, _shown = true, _alpha = 1, _scripts = {}, _hooks = {}, _w = 0, _h = 0, _level = parent and (parent._level or 1) + 1 or 1, _events = {} }, MT)
end
_G.NewObj = New
local function Run(self, name, ...)
	if self._scripts[name] then self._scripts[name](self, ...) end
	for _, fn in ipairs(self._hooks[name] or {}) do fn(self, ...) end
end
_G.RunScript = Run
function Obj:SetScript(n, fn) self._scripts[n] = fn end
function Obj:GetScript(n) return self._scripts[n] end
function Obj:HookScript(n, fn) self._hooks[n] = self._hooks[n] or {}; table.insert(self._hooks[n], fn) end
local function ParentsShown(o) local p = o._parent while p do if not p._shown then return false end p = p._parent end return true end
function Obj:Show() if self._shown then return end self._shown = true; if ParentsShown(self) then Run(self, "OnShow") end end
function Obj:Hide() if not self._shown then return end self._shown = false; Run(self, "OnHide") end
function Obj:SetShown(v) if v then self:Show() else self:Hide() end end
function Obj:IsShown() return self._shown end
function Obj:IsVisible() return self._shown and ParentsShown(self) end
function Obj:SetParent(p) self._parent = p end
function Obj:GetParent() return self._parent end
function Obj:SetText(t) self._text = t end
-- Textbreite grob wie SystemFont klein: 5 px je Zeichen (UTF-8-Folgebytes zählen nicht)
function Obj:GetUnboundedStringWidth() local t = self._text or ""; return #t:gsub("[\128-\191]", "") * 5 end
function Obj:GetStringWidth() local w = self:GetUnboundedStringWidth(); if self._w and self._w > 0 then return math.min(w, self._w) end return w end
function Obj:SetIgnoreParentAlpha(v) self._ignoreParentAlpha = v end
function Obj:GetText() return self._text end
function Obj:SetWidth(w) self._w = w end
function Obj:GetWidth() return self._w end
function Obj:SetHeight(h) self._h = h end
function Obj:GetHeight() return self._h end
function Obj:SetSize(w, h) self._w, self._h = w, h end
function Obj:SetAlpha(a) self._alpha = a end
function Obj:GetAlpha() return self._alpha end
function Obj:SetDesaturated(v) self._desat = v and true or false end
function Obj:GetFrameLevel() return self._level end
function Obj:SetFrameLevel(l) self._level = l end
function Obj:RegisterEvent(e) self._events[e] = true; EVENT_FRAMES[self] = true end
function Obj:UnregisterEvent(e) self._events[e] = nil end
function Obj:CreateTexture() return New("Texture", self) end
function Obj:CreateFontString() return New("FontString", self) end
function Obj:CreateMaskTexture() return New("MaskTexture", self) end
function Obj:SetAtlas(a) assert(ATLAS[a], "unknown atlas " .. tostring(a)); self._atlas = a end
function Obj:CreateAnimationGroup() local g = New("AnimationGroup", self); function g:CreateAnimation() return New("Animation", g) end return g end
function Obj:SetPropagateKeyboardInput(v) assert(not COMBAT, "SetPropagateKeyboardInput in combat"); self._propagate = v end
function Obj:IsMouseOver() return self._mouseOver or false end
function Obj:SetFontObject(f) assert(type(f) == "string" or type(f) == "table") end
function Obj:SetTextColor(r, g, b) self._color = { r, g, b } end

EVENT_FRAMES = {}
function FireEvent(e, ...) for f in pairs(EVENT_FRAMES) do if f._events[e] then Run(f, "OnEvent", e, ...) end end end

local TEMPLATES = {
	NineSlicePanelTemplate = function(f) f.TopLeftCorner = New("Texture", f); f.TopRightCorner = New("Texture", f); f.TopEdge = New("Texture", f); f.BottomRightCorner = New("Texture", f); f.RightEdge = New("Texture", f) end,
}
ALL_BUTTONS = {}
function CreateFrame(kind, name, parent, template)
	local f = New(kind, parent)
	if template then for t in template:gmatch("[^,%s]+") do assert(TEMPLATES[t], "unknown template " .. t); TEMPLATES[t](f) end end
	if name then _G[name] = f end
	if kind == "Button" then ALL_BUTTONS[#ALL_BUTTONS + 1] = f end
	return f
end
UIParent = New("Frame")
NineSliceUtil = { ApplyLayoutByName = function(f, name) assert(name == "ButtonFrameTemplateNoPortrait") end }
ATLAS = {
	["talents-node-square-gray"] = { width = 44, height = 44 }, ["talents-node-square-yellow"] = { width = 44, height = 44 },
	["talents-node-square-green"] = { width = 44, height = 44 }, ["talents-node-square-ghost"] = { width = 44, height = 44 },
	["talents-node-square-red"] = { width = 44, height = 44 }, ["talents-node-square-locked"] = { width = 44, height = 44 },
	["talents-node-square-greenglow"] = { width = 60, height = 60 },
	["Talents-Checkmark-c60"] = { width = 20, height = 15 }, ["QuestLog-icon-setting"] = { width = 15, height = 16 }, ["services-icon-warning"] = { width = 42, height = 37 }, ["glueannouncementpopup-icon-info"] = { width = 21, height = 21 }, ["UI-Frame-Metal-CornerBottomLeft"] = { width = 40, height = 40 }, ["_UI-Frame-Metal-EdgeBottom"] = { width = 32, height = 12 }, ["!UI-Frame-Metal-EdgeLeft"] = { width = 9, height = 64 },
}
C_Texture = { GetAtlasInfo = function(a) return ATLAS[a] end }

TIMERS = {}
C_Timer = { After = function(_, fn) TIMERS[#TIMERS + 1] = fn end }
function Flush() for _ = 1, 20 do if #TIMERS == 0 then return end local l = TIMERS; TIMERS = {}; for _, fn in ipairs(l) do fn() end end end

ERRORS = {}
function geterrorhandler() return function(err) ERRORS[#ERRORS + 1] = err end end

function hooksecurefunc(t, name, fn) local orig = t[name]; t[name] = function(...) local r = { orig(...) }; fn(...); return unpack(r) end end
DEFAULT_CHAT_FRAME = { AddMessage = function(_, m) log("CHAT", m) end }
UIErrorsFrame = { AddMessage = function(_, m) log("ERR", m) end }
SOUNDKIT = { UI_CLASS_TALENT_NODE_SPEND = 1, UI_CLASS_TALENT_NODE_REFUND = 2, IG_MAINMENU_OPTION_CHECKBOX_ON = 3, IG_MAINMENU_OPTION_CHECKBOX_OFF = 4 }
SOUNDS = {}
function PlaySound(id) SOUNDS[#SOUNDS + 1] = id end
YES, NO = "Yes", "No"
StaticPopupDialogs = {}
POPUP = nil
-- Wie Blizzard_StaticPopup (Branch forever): bis zu 4 Dialoge gleichzeitig; derselbe Dialog erneut gezeigt ->
-- alter wird versteckt (OnHide) und mit "override" abgebrochen (OnCancel); dialog.data wird an OnShow/OnAccept/
-- OnAlt/OnCancel/OnHide durchgereicht; nach Annehmen/Abbrechen versteckt sich der Dialog (OnHide).
-- POPUP/POPUP_TEXT/POPUP_FRAME = oberster offener Dialog.
POPUPS = {}
local function TopPopup()
	local d = POPUPS[#POPUPS]
	POPUP, POPUP_TEXT, POPUP_FRAME, POPUP_DATA = d and d.which, d and d.text, d and d.frame, d and d.data
end
local function HidePopup(d)
	for i, x in ipairs(POPUPS) do if x == d then table.remove(POPUPS, i) break end end
	local info = StaticPopupDialogs[d.which]
	if info.OnHide then info.OnHide(d.frame, d.data) end
	TopPopup()
end
function StaticPopup_Show(w, arg1, arg2, data)
	local info = StaticPopupDialogs[w]
	assert(info, "unknown popup " .. tostring(w))
	for _, d in ipairs(POPUPS) do
		if d.which == w then
			HidePopup(d)
			if info.OnCancel then info.OnCancel(d.frame, d.data, "override") end
			break
		end
	end
	if #POPUPS >= 4 then if info.OnCancel then info.OnCancel(nil, data) end return nil end
	local box = New("EditBox")
	local frame = New("Frame")
	function frame:GetEditBox() return box end
	function box:GetParent() return frame end
	local d = { which = w, frame = frame, data = data, text = info.text:format(arg1, arg2) }
	function frame:Hide() HidePopup(d) end
	frame.data = data
	POPUPS[#POPUPS + 1] = d
	TopPopup()
	if info.OnShow then info.OnShow(frame, data) end
	return frame
end
function ResetPopups() POPUPS = {}; TopPopup() end
local function Top() local d = POPUPS[#POPUPS]; assert(d, "no popup open"); return d end
-- text: Eingabe ins Textfeld (nur bei hasEditBox)
function AcceptPopup(text)
	local d = Top()
	if text then d.frame:GetEditBox():SetText(text) end
	local keep = StaticPopupDialogs[d.which].OnAccept(d.frame, d.data)
	if not keep then HidePopup(d) end
end
function EnterPopup(text)
	local d = Top()
	local box = d.frame:GetEditBox()
	if text then box:SetText(text) end
	StaticPopupDialogs[d.which].EditBoxOnEnterPressed(box, d.data)
end
function AltPopup() local d = Top(); StaticPopupDialogs[d.which].OnAlt(d.frame, d.data, "clicked"); HidePopup(d) end
function CancelPopup()
	local d = Top()
	HidePopup(d)
	if StaticPopupDialogs[d.which].OnCancel then StaticPopupDialogs[d.which].OnCancel(d.frame, d.data, "clicked") end
end
CANCEL, ACCEPT, OKAY, DELETE = "Cancel", "Accept", "Okay", "Delete"
function GameTooltip_AddNormalLine(tt, text) TOOLTIP_LINES = TOOLTIP_LINES or {}; TOOLTIP_LINES[#TOOLTIP_LINES + 1] = text end
function UnitClass() return "Rogue", "ROGUE" end
GameTooltip = setmetatable({}, { __index = function() return function() end end })
function GameTooltip_Hide() end
COMBAT = false
function InCombatLockdown() return COMBAT end
SHIFT = false
function IsShiftKeyDown() return SHIFT end
function IsAltKeyDown() return false end
-- Wie Blizzard_Menu: jedes Element kann selbst wieder Einträge bekommen (Untermenü). MENU[text] = Element,
-- MENU_ORDER = Texte in Reihenfolge (Titel als "#Titel", Trennlinie als "--")
MenuUtil = { CreateContextMenu = function(owner, gen)
	MENU, MENU_ORDER = {}, {}
	local compositor
	-- parent: Element, an dem das neue hängt (Untermenü) – dort zusätzlich unter children[text]
	local function elem(parent, t)
		local e = setmetatable({ text = t, enabled = true, children = {} }, { __index = compositor })
		if parent and parent.children then parent.children[t] = e end
		function e:SetEnabled(v) self.enabled = v end
		function e:SetTooltip(fn) self.tooltipFn = fn end
		function e:SetShouldRespondIfSubmenu(v) self.respondIfSubmenu = v end
		function e:TooltipText() if not self.tooltipFn then return nil end TOOLTIP_LINES = {}; self.tooltipFn(GameTooltip, self); return table.concat(TOOLTIP_LINES, "\n") end
		MENU[t] = e
		MENU_ORDER[#MENU_ORDER + 1] = t
		return e
	end
	compositor = {
		CreateTitle = function(_, t) MENU_ORDER[#MENU_ORDER + 1] = "#" .. t end,
		CreateDivider = function() MENU_ORDER[#MENU_ORDER + 1] = "--" end,
		CreateButton = function(self, t, fn) local e = elem(self, t); e.fn = fn; return e end,
		CreateCheckbox = function(self, t, get, set) local e = elem(self, t); e.get, e.set = get, set; return e end,
		CreateRadio = function(self, t, get, set) local e = elem(self, t); e.get, e.set = get, set; e.radio = true; return e end,
	}
	MENU_OPEN, MENU_OWNER = true, owner
	gen(owner, setmetatable({}, { __index = compositor }))
	return {}
end }
-- GetOpenMenu liefert wie im Spiel ein Objekt mit GetOwnerRegion (der Frame aus CreateContextMenu)
local openMenu = { GetOwnerRegion = function() return MENU_OWNER end }
Menu = { GetManager = function() return {
	IsAnyMenuOpen = function() return MENU_OPEN end,
	CloseMenus = function() MENU_OPEN = false end,
	GetOpenMenu = function() return MENU_OPEN and openMenu or nil end,
} end }
EventUtil = { ContinueOnAddOnLoaded = function(name, fn) PENDING_ADDON = fn end }
PLAYERSPELLS_LOADED = false
C_AddOns = { IsAddOnLoaded = function(n) return n == "Blizzard_PlayerSpells" and PLAYERSPELLS_LOADED end }
Enum = { TraitEdgeType = { VisualOnly = 0, SufficientForAvailability = 2, RequiredForAvailability = 3, MutuallyExclusive = 4 } }

---------------------------------------------------------------- Talentbaum
-- id = { group, tier, maxRanks, [edgeTo] }  Schwelle im Spiel = tier*5 Punkte im eigenen Baum
TREE = {
	[101] = { 1, 0, 5 }, [102] = { 1, 0, 5 }, [103] = { 1, 1, 5 }, [104] = { 1, 1, 3, 107 }, [105] = { 1, 2, 5 },
	[106] = { 1, 3, 5 }, [107] = { 1, 4, 3 }, [108] = { 1, 5, 5, 109 }, [109] = { 1, 6, 1 },
	[111] = { 1, 6, 1 }, -- wie Vigor: unterste Reihe, 30 Punkte
	[113] = { 1, 0, 2, 114 }, [114] = { 1, 1, 1 }, -- Voraussetzung ohne Schwellen-Problem
	[120] = { 1, 2, 1 }, -- unsichtbarer Button ohne Position (wie im Forever-Client)
	[130] = { 1, 0, 1 }, -- Ausreißer: sichtbarer Button weit weg vom Raster (nur mit OUTLIER)
	[201] = { 2, 0, 5 }, [202] = { 2, 0, 5 }, [203] = { 2, 1, 5 }, [210] = { 2, 6, 1 },
	[301] = { 3, 0, 5 }, [310] = { 3, 6, 1 },
}
-- Spalte je Talent: Reihenfolge innerhalb von Baum und Reihe nach ID
COL = {}
do
	local byRow = {}
	for id, t in pairs(TREE) do
		local key = t[1] * 100 + t[2]
		byRow[key] = byRow[key] or {}
		table.insert(byRow[key], id)
	end
	for _, ids in pairs(byRow) do
		table.sort(ids)
		for c, id in ipairs(ids) do COL[id] = c - 1 end
	end
end
PURCHASED = {}
CAN_PURCHASE = {}     -- [id] = false -> Spiel sagt: gerade nicht kaufbar
MISREPORT = {}        -- [id] = true -> Spiel meldet für dieses Talent die Schwelle umgekehrt (Prüfung testen)
SPEC_GROUP = 1
NO_CONFIG = {}
C_SpecializationInfo = {
	GetActiveSpecGroup = function() return SPEC_GROUP end,
	GetCombatConfigIDForSpecGroup = function(g) if NO_CONFIG[g] then return nil end return 76 + g end,
}
local function Sources(id)
	local list = {}
	for src, t in pairs(TREE) do if t[4] == id then list[#list + 1] = src end end
	return list
end
local function EdgesMetFor(id)
	for _, src in ipairs(Sources(id)) do
		local r = PURCHASED[src] or 0
		if r < TREE[src][3] then return false end
	end
	return true
end
C_Traits = {
	GetNodeInfo = function(configID, id)
		local t = TREE[id]
		if not t then return { ID = 0 } end
		local edges = {}
		if t[4] then edges[1] = { targetNode = t[4], type = 3 } end
		local need = t[2] * 5
		return { ID = id, isVisible = true, groupIDs = { t[1] }, posY = (not NO_POSY) and ((id == 130 and OUTLIER) and -40000 or (2130 + t[2] * 600 + (id % 3))) or nil, posX = (t[1] - 1) * 4000 + COL[id] * 600, maxRanks = t[3], ranksPurchased = PURCHASED[id] or 0,
			entryIDs = { id * 10 }, visibleEdges = edges, conditionIDs = need > 0 and { id * 1000 + need } or {},
			canPurchaseRank = CAN_PURCHASE[id] ~= false, meetsEdgeRequirements = EdgesMetFor(id) }
	end,
	GetConditionInfo = function(_, condID)
		local need = condID % 1000
		local id = (condID - need) / 1000
		local spent = 0
		for nid, r in pairs(PURCHASED) do if TREE[nid][1] == TREE[id][1] then spent = spent + r end end
		local met = spent >= need
		if MISREPORT[id] then met = not met end
		-- wie im Spiel: Restmenge („Spend %d more points“), erfüllt -> 0
		return { condID = condID, isGate = true, type = 0, spentAmountRequired = math.max(0, need - spent), isMet = met }
	end,
	GetTreeCurrencyInfo = function() return { { traitCurrencyID = 9, spent = 3, quantity = UNSPENT or 1 } } end,
	GetEntryInfo = function(_, entryID) return { definitionID = entryID + 1 } end,
	GetDefinitionInfo = function(defID) return { spellID = (defID - 1) / 10 * 100 } end,
	GetGroupDisplayInfoByTreeID = function() return { { groupID = 1, displayName = "Assassination" }, { groupID = 2, displayName = "Combat" }, { groupID = 3, displayName = "Subtlety" } } end,
}
C_Spell = { GetSpellTexture = function(id) return 1000 + id end, GetSpellName = function(id) return "Spell" .. id end }

function LoadPlayerSpells()
	PLAYERSPELLS_LOADED = true
	PlayerSpellsFrame = CreateFrame("Frame", "PlayerSpellsFrame", UIParent)
	local tf = CreateFrame("Frame", nil, PlayerSpellsFrame)
	PlayerSpellsFrame.TalentsFrame = tf
	tf._shown = false
	tf._w = 1212
	tf.secondarySpecTabID = 2
	tf.tab = 1
	tf.buttons = {}
	for id in pairs(TREE) do
		local b = CreateFrame("Button", nil, tf)
		b.nodeID = id
		b._w = 40
		b.Icon = New("Texture", b); b.Icon._w = 36
		b.SpendText = New("FontString", b)
		b.spendTextShadows = { New("FontString", b), New("FontString", b) }
		b.Glow = New("Texture", b)
		function b:GetNodeID() return self.nodeID end
		-- Bildschirmposition wie im Spiel: Reihen ~72 Einheiten auseinander, oberste Reihe oben
		local tier = TREE[id][2]
		function b:GetTop()
			if NO_SCREEN or self.hiddenNode then return nil end
			if self.nodeID == 130 and OUTLIER then return 4000 end
			return 900 - tier * 72 + (self.nodeID % 2) * 0.00006
		end
		if id == 120 then b.hiddenNode = true; b._shown = false end
		tf.buttons[id] = b
	end
	-- Schwellen-Kästchen wie Blizzards gatePool
	tf.gates = { New("Frame", tf), New("Frame", tf) }
	tf.gatePool = { EnumerateActive = function() local i = 0; return function() i = i + 1; return tf.gates[i] end end }
	function tf:GetConfigID() return 76 + self.tab end
	function tf:GetTalentTreeID() return 5 end
	function tf:GetTab() return self.tab end
	function tf:SetTab(t) self.tab = t end
	function tf:IsInspecting() return false end
	function tf:ShouldHideSingleRankNumbers() return false end
	function tf:GetTalentButtonByNodeID(id) return self.buttons[id] end
	function tf:EnumerateAllTalentButtons()
		local ids = {}
		for id in pairs(self.buttons) do ids[#ids + 1] = id end
		table.sort(ids)
		local i = 0
		return function() i = i + 1; return ids[i] and self.buttons[ids[i]] end
	end
	function tf:LoadTalentTreeInternal() end
	if PENDING_ADDON then PENDING_ADDON() end
end

-- Klickfläche über einem Talent-Button finden
function FIND_OVERLAY(id)
	for _, o in ipairs(ALL_BUTTONS) do
		if o.nodeID == id and o._parent and o._parent.nodeID == id and o ~= o._parent and o._shown then return o end
	end
end

SlashCmdList = {}
Settings = {
	VarType = { Boolean = "boolean" },
	RegisterVerticalLayoutCategory = function(name) CATEGORY_NAME = name; return { GetID = function() return 42 end }, {} end,
	RegisterAddOnSetting = function(cat, var, key, tbl, t, name, default)
		assert(type(tbl[key]) == type(default), "setting type mismatch " .. key)
		local st = { key = key, tbl = tbl }
		function st:SetValueChangedCallback(fn) self.cb = fn end
		function st:SetValue(v) self.tbl[self.key] = v; if self.cb then self.cb(self, v) end end
		function st:GetValue() return self.tbl[self.key] end
		SETTINGS_REG = SETTINGS_REG or {}
		SETTINGS_REG[key] = st
		return st
	end,
	CreateCheckbox = function() end,
	RegisterAddOnCategory = function() end,
	OpenToCategory = function(id) log("OPEN_SETTINGS", id) end,
}
function SetSetting(key, v) SETTINGS_REG[key]:SetValue(v) end
