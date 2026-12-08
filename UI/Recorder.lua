local _, ns = ...
local L = ns.L

-- Aufnahme: Klickflächen über den Talent-Buttons fangen die Klicks ab, damit dabei kein echter Punkt
-- vergeben wird. Jede Klickfläche zeichnet das Talent so, wie Blizzard es im aufgenommenen Zustand
-- zeigen würde (wählbar grün, voll gelb, durch Punkte-Schwelle gesperrt ausgegraut mit Schloss-Rahmen,
-- fehlende Voraussetzung grau). Esc beendet die Aufnahme, beim 51. Punkt endet sie von selbst.
-- Bearbeiten: Eine Einfügemarke (cursor = Index des nächsten neuen Schritts) erlaubt, mitten in der
-- Reihenfolge einzufügen; der Baum zeigt dann den Stand an der Marke. Ein kleines blaues Abzeichen zeigt den
-- Rang, den der Charakter wirklich schon gelernt hat.
local Rec = {}
ns.Recorder = Rec

local recording = false
local previewing = false   -- Vorschau: Sequenz im Baum anzeigen, nur ansehen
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
function Rec:IsPreviewing() return previewing end

function Rec:ActiveSpec()
	return (C_SpecializationInfo.GetActiveSpecGroup and C_SpecializationInfo.GetActiveSpecGroup()) or 1
end

-- Töne nur bei direkter Bedienung (Aufnahme-Knopf, Esc): Menü und Rückfragen klicken schon selbst,
-- sonst klingt es doppelt.
function Rec:Toggle()
	if recording then
		self:Stop()
		ns.Sound("IG_MAINMENU_OPTION_CHECKBOX_OFF")
	else
		self:Start()
		if recording then ns.Sound("IG_MAINMENU_OPTION_CHECKBOX_ON") end
	end
end

-- mode: nil = normal (bei vollständiger Reihenfolge wird gefragt), "edit" = vollständige Reihenfolge bearbeiten,
-- "overwrite" = neu aufnehmen
function Rec:Start(mode)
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
	if previewing then self:StopPreview() end
	local steps = ns:GetSteps(spec)
	if mode == "overwrite" then
		wipe(steps)
	elseif #steps >= ns.MAX_POINTS and mode ~= "edit" then
		StaticPopup_Show("MJTALENTSEQUENCE_OVERWRITE")
		return
	end
	recording = true
	self.spec = spec
	self.cursor = nil
	keyFrame:Show()
	keyFrame:SetPropagateKeyboardInput(true)
	modFrame:RegisterEvent("MODIFIER_STATE_CHANGED")
	bar:Refresh()
end

function Rec:Stop()
	if not recording then return end
	recording = false
	self.cursor = nil
	keyFrame:Hide()
	modFrame:UnregisterEvent("MODIFIER_STATE_CHANGED")
	self:ReleaseOverlays()
	GameTooltip:Hide()
	local n = #ns:GetSteps(self.spec)
	if n > 0 then ns.Print(L.DONE:format(ns:SequenceName(self.spec), n, ns.MAX_POINTS)) end
	if ns.bar then ns.bar:Refresh() end
end

---------------------------------------------------------------- Vorschau im Baum
-- Zeigt die angezeigte Sequenz im Talentbaum (wie die Aufnahme, aber nur zum Ansehen): geplante Talente farbig mit
-- Rang und Stufe(n), alles andere ausgegraut. Klick auf ein Symbol in der Leiste = Stand bis dahin. Esc beendet.
function Rec:StartPreview()
	if recording or previewing then return end
	local bar = ns.bar
	if InCombatLockdown() then
		ns.Error(L.ERR_COMBAT)
		return
	end
	if not bar or not bar.tf:IsShown() then
		ns.Error(L.ERR_NOT_OPEN)
		return
	end
	previewing = true
	self.previewUpto = nil
	keyFrame:Show()
	keyFrame:SetPropagateKeyboardInput(true)
	ns.Print(L.PREVIEW_ON)
	bar:Refresh()
end

function Rec:StopPreview(silent)
	if not previewing then return end
	previewing = false
	self.previewUpto = nil
	if not recording then keyFrame:Hide() end
	self:ReleaseOverlays()
	GameTooltip:Hide()
	if not silent and ns.bar then ns.bar:Refresh() end
end

function Rec:TogglePreview()
	if previewing then self:StopPreview() else self:StartPreview() end
end

-- Vorschau bis Schritt i (nil = ganze Sequenz)
function Rec:SetPreviewUpto(i)
	if not previewing then return end
	self.previewUpto = i
	ns.bar:Refresh()
end

-- Einfügemarke: Index, an dem der nächste Schritt eingefügt wird (nil = hinten anhängen)
function Rec:SetCursor(index)
	if not recording then return end
	local steps = ns:GetSteps(self.spec)
	if index and (index < 1 or index > #steps) then index = nil end
	self.cursor = index
	ns.bar:Refresh()
end

function Rec:Add(nodeID)
	if not recording then return end
	local m = ns.model
	if not m then return end
	local steps = ns:GetSteps(self.spec)
	local pos = self.cursor
	local ok, err
	if pos then
		ok, err = ns.Model.CanInsert(m, steps, pos, nodeID)
	else
		ok, err = ns.Model.CanAdd(m, ns.Model.Simulate(m, steps), nodeID)
	end
	if not ok then
		if err then ns.Error(err) end
		return
	end
	local step = { node = nodeID, spell = m.nodes[nodeID].spellID }
	if pos then
		table.insert(steps, pos, step)
		self.cursor = pos + 1
	else
		steps[#steps + 1] = step
	end
	ns.Sound("UI_CLASS_TALENT_NODE_SPEND")
	if not pos and #steps >= ns.MAX_POINTS then
		self:Stop()
	else
		ns.bar:Refresh()
	end
end

-- Schritt i entfernen (nur wenn danach alle späteren Schritte noch möglich sind)
function Rec:RemoveAt(i)
	if not recording then return end
	local m = ns.model
	local steps = ns:GetSteps(self.spec)
	if not steps[i] then return end
	local ok, err = ns.Model.CanRemove(m, steps, i)
	if not ok then
		if err then ns.Error(err) end
		return
	end
	table.remove(steps, i)
	if self.cursor and self.cursor > i then self.cursor = self.cursor - 1 end
	if self.cursor and self.cursor > #steps then self.cursor = nil end
	ns.Sound("UI_CLASS_TALENT_NODE_REFUND")
	ns.bar:Refresh()
end

-- Rechtsklick im Baum: den zuletzt hinzugefügten Schritt zurücknehmen (an der Marke: den davor)
function Rec:Undo()
	if not recording then return end
	local steps = ns:GetSteps(self.spec)
	if self.cursor then
		if self.cursor > 1 then self:RemoveAt(self.cursor - 1) end
		return
	end
	if #steps == 0 then return end
	table.remove(steps)
	ns.Sound("UI_CLASS_TALENT_NODE_REFUND")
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
local function PreviewOnEnter(o, m, n)
	GameTooltip:SetOwner(o, "ANCHOR_RIGHT")
	if n.spellID then GameTooltip:SetSpellByID(n.spellID) end
	if GameTooltip:NumLines() == 0 then GameTooltip:SetText(n.name, 1, 1, 1) end
	GameTooltip:AddLine(" ")
	local lv = o.levels
	if lv then
		local text = lv.first == lv.last and L.LEVEL:format(lv.first) or L.LEVELS:format(lv.first, lv.last)
		GameTooltip:AddLine(L.PREVIEW_PLANNED:format(text, lv.ranks, n.maxRanks), 1, 0.82, 0)
	else
		GameTooltip:AddLine(L.PREVIEW_NOT_PLANNED, 0.6, 0.6, 0.6)
	end
	if n.ranks > 0 then GameTooltip:AddLine(L.LEARNED:format(n.ranks, n.maxRanks), 0.45, 0.75, 1) end
	GameTooltip:Show()
end

local function OverlayOnEnter(o)
	local m = ns.model
	local n = m and m.nodes[o.nodeID]
	if not n then return end
	if previewing then return PreviewOnEnter(o, m, n) end
	local steps = ns:GetSteps(Rec.spec)
	local s = ns.Model.Simulate(m, steps, Rec.cursor and Rec.cursor - 1 or nil)
	GameTooltip:SetOwner(o, "ANCHOR_RIGHT")
	if n.spellID then GameTooltip:SetSpellByID(n.spellID) end
	if GameTooltip:NumLines() == 0 then GameTooltip:SetText(n.name, 1, 1, 1) end
	GameTooltip:AddLine(" ")
	GameTooltip:AddLine(L.RECORDED:format(s.ranks[o.nodeID] or 0, n.maxRanks), 1, 0.82, 0)
	if n.ranks > 0 then GameTooltip:AddLine(L.LEARNED:format(n.ranks, n.maxRanks), 0.45, 0.75, 1) end
	local ok, err
	if Rec.cursor then
		ok, err = ns.Model.CanInsert(m, steps, Rec.cursor, o.nodeID)
	else
		ok, err = ns.Model.CanAdd(m, s, o.nodeID)
	end
	if not ok and err then GameTooltip:AddLine(err, 1, 0.2, 0.2, true) end
	if IsAltKeyDown() then ns.Model.AddDebugLines(m, o.nodeID, GameTooltip, s) end
	GameTooltip:Show()
end

local function OverlayOnClick(o, mouse)
	if previewing then return end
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
		-- Schon gelernt (echter Rang des Charakters): kleines blaues Abzeichen oben links
		o.Learned = o:CreateFontString(nil, "OVERLAY", "SystemFont_Outline_Small")
		o.Learned:SetTextColor(0.45, 0.75, 1)
		-- Vorschau: Stufe(n), auf denen das Talent laut Sequenz gelernt wird
		o.Level = o:CreateFontString(nil, "OVERLAY", "SystemFont_Outline_Small")
		o.Level:SetTextColor(1, 0.82, 0)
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
		o.nodeID, o.state, o.levels = nil, nil, nil
		o.Level:SetText("")
		pool[#pool + 1] = o
		active[i] = nil
	end
	UnmuteAll()
end

-- Zustand eines Talents nach den bisher aufgenommenen Schritten (wie Blizzards CalculateVisualState)
local function StateFor(m, s, id, n, steps, cursor)
	local r = s.ranks[id] or 0
	if r >= n.maxRanks then return "maxed" end
	local ok, _, reason = ns.Model.CanAdd(m, s, id)
	-- An der Einfügemarke zusätzlich: insgesamt schon voll oder Reihenfolge voll -> nicht wählbar
	if ok and cursor and not ns.Model.CanInsert(m, steps, cursor, id) then
		return r > 0 and "normal" or "disabled"
	end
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
	o.Learned:ClearAllPoints()
	o.Learned:SetPoint("TOPLEFT", o.Icon, "TOPLEFT", 1, -1)
	o.Learned:SetText(n.ranks > 0 and tostring(n.ranks) or "")
	o.Learned:SetShown(n.ranks > 0)
	o.state = state
end

function Rec:SyncOverlays(tf, m, steps)
	self:ReleaseOverlays()
	if not m then return end
	local cursor = self.cursor
	local upto = previewing and math.min(self.previewUpto or #steps, #steps) or nil
	local s = ns.Model.Simulate(m, steps, previewing and upto or (cursor and cursor - 1 or nil))
	-- Vorschau: erste/letzte Stufe je Talent bis zum gewählten Schritt
	local levels = {}
	if previewing then
		for i = 1, upto do
			local id = steps[i].node
			local lv = levels[id]
			if not lv then
				lv = { first = ns.LevelForStep(i), ranks = 0 }
				levels[id] = lv
			end
			lv.last = ns.LevelForStep(i)
			lv.ranks = lv.ranks + 1
		end
	end
	local hideSingle = tf.ShouldHideSingleRankNumbers and tf:ShouldHideSingleRankNumbers() or false
	for btn in tf:EnumerateAllTalentButtons() do
		local id = btn.GetNodeID and btn:GetNodeID()
		local n = id and m.nodes[id]
		if n and btn:IsShown() then
			local o = Acquire()
			o:SetParent(btn)
			-- Blizzard blendet gesperrte Talente halb aus; das darf die Klickfläche nicht erben, sonst scheint
			-- das echte Talent durch
			if o.SetIgnoreParentAlpha then o:SetIgnoreParentAlpha(true) end
			o:SetAllPoints(btn)
			o:SetFrameLevel(btn:GetFrameLevel() + 20)
			o.nodeID = id
			MuteButton(btn)
			local r = s.ranks[id] or 0
			local state
			if previewing then
				-- Nur geplante Talente farbig, alles andere ausgegraut
				state = r >= n.maxRanks and "maxed" or (r > 0 and "normal" or "disabled")
			else
				state = StateFor(m, s, id, n, steps, cursor)
			end
			StyleOverlay(o, btn, n, r, state, hideSingle)
			o.levels = levels[id]
			local lv = levels[id]
			o.Level:ClearAllPoints()
			o.Level:SetPoint("TOP", o.Icon, "BOTTOM", 0, -2)
			o.Level:SetText(lv and (lv.first == lv.last and tostring(lv.first) or (lv.first .. "-" .. lv.last)) or "")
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
		if recording then Rec:Stop() else Rec:StopPreview() end
		ns.Sound("IG_MAINMENU_OPTION_CHECKBOX_OFF")
	else
		self:SetPropagateKeyboardInput(true)
	end
end)

ns:On("PLAYER_REGEN_DISABLED", function()
	if recording then ns.Print(L.REC_STOPPED_COMBAT) end
	Rec:Stop()
	Rec:StopPreview()
end)

---------------------------------------------------------------- Rückfragen
StaticPopupDialogs.MJTALENTSEQUENCE_OVERWRITE = {
	text = L.CONFIRM_OVERWRITE,
	button1 = L.BUTTON_EDIT,
	button2 = CANCEL,
	button3 = L.BUTTON_RECORD_NEW,
	OnAccept = function() Rec:Start("edit") end,
	OnAlt = function() Rec:Start("overwrite") end,
	timeout = 0,
	whileDead = true,
	hideOnEscape = true,
	preferredIndex = 3,
}
