local _, ns = ...
local L = ns.L

-- Aufnahme: Klickflächen über den Talent-Buttons fangen die Klicks ab, damit dabei kein echter Punkt
-- vergeben wird. Jede Klickfläche zeichnet das Talent so, wie Blizzard es im aufgenommenen Zustand
-- zeigen würde (wählbar grün, voll gelb, durch Punkte-Schwelle gesperrt ausgegraut mit Schloss-Rahmen,
-- fehlende Voraussetzung grau). Esc beendet die Aufnahme, beim 51. Punkt endet sie von selbst.
local Rec = {}
ns.Recorder = Rec

local recording = false
local active, pool = {}, {}
local muted = {}        -- Blizzard-Regionen/-Frames, die während der Aufnahme unsichtbar sind -> alte Alpha
local keyFrame, modFrame

-- Darstellung wie Blizzards TalentButtonArt (Square-Satz, Camelot)
local ART = {
	maxed = "talents-node-square-yellow",
	normal = "talents-node-square-yellow",
	selectable = "talents-node-square-green",
	disabled = "talents-node-square-gray",
	locked = "talents-node-square-locked",
}
local COLOR = {
	maxed = { 1, 0.82, 0 },
	normal = { 0.1, 1, 0.1 },
	selectable = { 0.1, 1, 0.1 },
	disabled = { 0.5, 0.5, 0.5 },
}

function Rec:IsRecording() return recording end

function Rec:ActiveSpec()
	return (C_SpecializationInfo.GetActiveSpecGroup and C_SpecializationInfo.GetActiveSpecGroup()) or 1
end

function Rec:Toggle()
	if recording then self:Stop() else self:Start() end
end

function Rec:Start(overwrite)
	if recording then return end
	local bar = ns.bar
	if InCombatLockdown() then
		ns.Error(L.ERR_COMBAT)
		return
	end
	if not bar or not bar.tf:IsShown() then
		ns.Error(L.ERR_NOT_OPEN)
		return
	end
	local spec = bar:CurrentSpec()
	if C_SpecializationInfo.GetCombatConfigIDForSpecGroup and not C_SpecializationInfo.GetCombatConfigIDForSpecGroup(spec) then
		ns.Error(L.ERR_NO_CONFIG)
		return
	end
	local steps = ns:GetSteps(spec)
	if #steps >= ns.MAX_POINTS then
		if not overwrite then
			StaticPopup_Show("MJTALENTSEQUENCE_OVERWRITE")
			return
		end
		wipe(steps)
	end
	recording = true
	self.spec = spec
	keyFrame:Show()
	keyFrame:SetPropagateKeyboardInput(true)
	modFrame:RegisterEvent("MODIFIER_STATE_CHANGED")
	ns.Sound("IG_MAINMENU_OPTION_CHECKBOX_ON")
	bar:Refresh()
end

function Rec:Stop()
	if not recording then return end
	recording = false
	keyFrame:Hide()
	modFrame:UnregisterEvent("MODIFIER_STATE_CHANGED")
	self:ReleaseOverlays()
	GameTooltip:Hide()
	local n = #ns:GetSteps(self.spec)
	if n > 0 then ns.Print(L.DONE:format(n, ns.MAX_POINTS)) end
	ns.Sound("IG_MAINMENU_OPTION_CHECKBOX_OFF")
	if ns.bar then ns.bar:Refresh() end
end

function Rec:Add(nodeID)
	if not recording then return end
	local m = ns.model
	if not m then return end
	local steps = ns:GetSteps(self.spec)
	local ok, err = ns.Model.CanAdd(m, ns.Model.Simulate(m, steps), nodeID)
	if not ok then
		if err then ns.Error(err) end
		return
	end
	steps[#steps + 1] = { node = nodeID, spell = m.nodes[nodeID].spellID }
	ns.Sound("UI_CLASS_TALENT_NODE_SPEND")
	if #steps >= ns.MAX_POINTS then
		self:Stop()
	else
		ns.bar:Refresh()
	end
end

function Rec:Undo()
	if not recording then return end
	local steps = ns:GetSteps(self.spec)
	if #steps == 0 then return end
	table.remove(steps)
	ns.Sound("UI_CLASS_TALENT_NODE_REFUND")
	ns.bar:Refresh()
end

function Rec:Clear()
	local spec = recording and self.spec or ns.bar:CurrentSpec()
	wipe(ns:GetSteps(spec))
	ns.bar:Refresh()
end

---------------------------------------------------------------- Blizzard-Teile ausblenden
-- Rangzahl, Leuchten und Schwellen-Kästchen zeigen den echten Zustand des Charakters und würden der
-- Aufnahme widersprechen. Sie werden nur unsichtbar gemacht (Alpha) und danach exakt zurückgesetzt.
local function Mute(obj)
	if type(obj) == "table" and type(obj.SetAlpha) == "function" and muted[obj] == nil then
		muted[obj] = obj:GetAlpha()
		obj:SetAlpha(0)
	end
end

local function MuteButton(btn)
	Mute(btn.SpendText)
	if type(btn.spendTextShadows) == "table" then
		for _, shadow in ipairs(btn.spendTextShadows) do Mute(shadow) end
	end
	Mute(btn.Glow)
	Mute(btn.SelectableIcon)
	Mute(btn.Ghost)
end

local function UnmuteAll()
	for obj, alpha in pairs(muted) do
		obj:SetAlpha(alpha)
		muted[obj] = nil
	end
end

---------------------------------------------------------------- Klickflächen
-- Ersetzt Blizzards Talent-Tooltip (den die Klickfläche verdeckt) und bleibt deshalb immer an,
-- auch wenn die Zusatz-Tooltips des Addons ausgeschaltet sind.
local function OverlayOnEnter(o)
	local m = ns.model
	local n = m and m.nodes[o.nodeID]
	if not n then return end
	local s = ns.Model.Simulate(m, ns:GetSteps(Rec.spec))
	GameTooltip:SetOwner(o, "ANCHOR_RIGHT")
	if n.spellID then GameTooltip:SetSpellByID(n.spellID) end
	if GameTooltip:NumLines() == 0 then GameTooltip:SetText(n.name, 1, 1, 1) end
	GameTooltip:AddLine(" ")
	GameTooltip:AddLine(L.RECORDED:format(s.ranks[o.nodeID] or 0, n.maxRanks), 1, 0.82, 0)
	local ok, err = ns.Model.CanAdd(m, s, o.nodeID)
	if not ok and err then GameTooltip:AddLine(err, 1, 0.2, 0.2, true) end
	if IsAltKeyDown() then ns.Model.AddDebugLines(m, o.nodeID, GameTooltip, s) end
	GameTooltip:Show()
end

local function OverlayOnClick(o, mouse)
	if mouse == "RightButton" then
		Rec:Undo()
	else
		Rec:Add(o.nodeID)
	end
	if o:IsMouseOver() and o:IsShown() then OverlayOnEnter(o) end
end

local function Acquire()
	local o = table.remove(pool)
	if not o then
		o = CreateFrame("Button")
		o:RegisterForClicks("LeftButtonUp", "RightButtonUp")
		-- Eigenes Icon über Blizzards Icon (zeigt den aufgenommenen statt den echten Zustand)
		o.Icon = o:CreateTexture(nil, "ARTWORK", nil, 0)
		o.Dim = o:CreateTexture(nil, "ARTWORK", nil, 1)
		o.Dim:SetColorTexture(0, 0, 0, 1)
		o.Border = o:CreateTexture(nil, "ARTWORK", nil, 2)
		o.Border:SetPoint("CENTER", o.Icon)
		o.Spend = o:CreateFontString(nil, "OVERLAY", "SystemFont16_Shadow_ThickOutline")
		o.Spend:SetJustifyH("CENTER")
		o.Highlight = o:CreateTexture(nil, "HIGHLIGHT")
		o.Highlight:SetTexture("Interface\\Buttons\\ButtonHilight-Square")
		o.Highlight:SetBlendMode("ADD")
		o:SetScript("OnEnter", OverlayOnEnter)
		o:SetScript("OnLeave", GameTooltip_Hide)
		o:SetScript("OnClick", OverlayOnClick)
	end
	active[#active + 1] = o
	return o
end

function Rec:ReleaseOverlays()
	for i = #active, 1, -1 do
		local o = active[i]
		o:Hide()
		o:ClearAllPoints()
		o:SetParent(nil)
		o.nodeID, o.state = nil, nil
		pool[#pool + 1] = o
		active[i] = nil
	end
	UnmuteAll()
end

-- Zustand eines Talents nach den bisher aufgenommenen Schritten (wie Blizzards CalculateVisualState)
local function StateFor(m, s, id, n)
	local r = s.ranks[id] or 0
	if r >= n.maxRanks then return "maxed" end
	local ok, _, reason = ns.Model.CanAdd(m, s, id)
	if ok then return "selectable" end
	if r > 0 then return "normal" end
	if reason == "gate" then return "locked" end
	return "disabled"
end
Rec.StateFor = StateFor

local function StyleOverlay(o, btn, n, r, state, hideSingle)
	local bi = btn.Icon
	local size = bi and bi.GetWidth and bi:GetWidth() or 36
	if not size or size <= 0 then size = 36 end
	o.Icon:ClearAllPoints()
	o.Icon:SetPoint("CENTER", bi or btn)
	o.Icon:SetSize(size, size)
	o.Icon:SetTexture(n.icon)
	o.Dim:ClearAllPoints()
	o.Dim:SetAllPoints(o.Icon)
	o.Highlight:ClearAllPoints()
	o.Highlight:SetAllPoints(o.Icon)

	-- Ausgegraut wie im Spiel: gesperrt (Schwelle) stark abgedunkelt, sonst leicht
	local dimmed = state == "locked" or state == "disabled"
	o.Icon:SetDesaturated(dimmed)
	o.Dim:SetShown(dimmed)
	o.Dim:SetAlpha(state == "locked" and 0.7 or 0.25)
	o.Border:SetAtlas(ART[state], true)

	-- Rangzahl wie Blizzard: bei Fortschritt oder wählbar, bei 1-Rang-Talenten ggf. ohne Zahl
	local text = ""
	if (r > 0 or state == "selectable") and not (hideSingle and n.maxRanks == 1 and r <= 1) then
		text = tostring(r)
	end
	o.Spend:SetText(text)
	local c = COLOR[state] or COLOR.disabled
	o.Spend:SetTextColor(c[1], c[2], c[3])
	o.Spend:ClearAllPoints()
	o.Spend:SetPoint("BOTTOM", o, "BOTTOM", 11, 4)
	o.state = state
end

function Rec:SyncOverlays(tf, m, steps)
	self:ReleaseOverlays()
	if not m then return end
	local s = ns.Model.Simulate(m, steps)
	local hideSingle = tf.ShouldHideSingleRankNumbers and tf:ShouldHideSingleRankNumbers() or false
	for btn in tf:EnumerateAllTalentButtons() do
		local id = btn.GetNodeID and btn:GetNodeID()
		local n = id and m.nodes[id]
		if n and btn:IsShown() then
			local o = Acquire()
			o:SetParent(btn)
			o:SetAllPoints(btn)
			o:SetFrameLevel(btn:GetFrameLevel() + 20)
			o.nodeID = id
			MuteButton(btn)
			StyleOverlay(o, btn, n, s.ranks[id] or 0, StateFor(m, s, id, n), hideSingle)
			o:Show()
		end
	end
	-- Schwellen-Kästchen im Baum zeigen den echten Stand -> während der Aufnahme ausblenden
	if tf.gatePool and tf.gatePool.EnumerateActive then
		for gate in tf.gatePool:EnumerateActive() do Mute(gate) end
	end
end

-- Tooltip neu zeichnen, wenn Alt gedrückt/losgelassen wird (Rohdaten ein/aus)
modFrame = CreateFrame("Frame")
modFrame:SetScript("OnEvent", function()
	for _, o in ipairs(active) do
		if o:IsShown() and o:IsMouseOver() then OverlayOnEnter(o) break end
	end
end)

---------------------------------------------------------------- Esc & Kampf
keyFrame = CreateFrame("Frame", nil, UIParent)
keyFrame:Hide()
keyFrame:SetFrameStrata("FULLSCREEN_DIALOG")
keyFrame:EnableKeyboard(true)
Rec.keyFrame = keyFrame
keyFrame:SetScript("OnKeyDown", function(self, key)
	if InCombatLockdown() then return end
	if key == "ESCAPE" then
		self:SetPropagateKeyboardInput(false)
		Rec:Stop()
	else
		self:SetPropagateKeyboardInput(true)
	end
end)

ns:On("PLAYER_REGEN_DISABLED", function() Rec:Stop() end)

---------------------------------------------------------------- Rückfragen
StaticPopupDialogs.MJTALENTSEQUENCE_OVERWRITE = {
	text = L.CONFIRM_OVERWRITE,
	button1 = YES,
	button2 = NO,
	OnAccept = function() Rec:Start(true) end,
	timeout = 0,
	whileDead = true,
	hideOnEscape = true,
	preferredIndex = 3,
}

StaticPopupDialogs.MJTALENTSEQUENCE_CLEAR = {
	text = L.CONFIRM_CLEAR,
	button1 = YES,
	button2 = NO,
	OnAccept = function() Rec:Clear() end,
	timeout = 0,
	whileDead = true,
	hideOnEscape = true,
	preferredIndex = 3,
}
