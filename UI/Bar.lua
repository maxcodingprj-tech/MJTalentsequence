local _, ns = ...
local L = ns.L

-- Leiste unter dem Talentfenster: Aufnahme-Button links, rechts die Talent-Reihenfolge.
-- Gleiche Talente hintereinander werden zu einem Symbol zusammengefasst (z. B. Stufe 10–14).
local Bar = {}
ns.Bar = Bar

local BAR_HEIGHT = 64
local TRACK_LEFT = 50
local REC_WIDTH = 30
local COG_HEIGHT = 30   -- volle Leiste: Zahnrad und Aufnahme-Knopf je etwa halbe Höhe
local SIDE_WIDTH = 58
local BRONZE = { 0.62, 0.46, 0.27 }
local BRONZE_DARK = { 0.24, 0.17, 0.09 }
local REC_RED = { 0.85, 0.2, 0.12 }
local SQUARE = {
	gray = "talents-node-square-gray",
	yellow = "talents-node-square-yellow",
	green = "talents-node-square-green",
	ghost = "talents-node-square-ghost",
	glow = "talents-node-square-greenglow",
	red = "talents-node-square-red",
}
local ICON_NATIVE = 36   -- Blizzards Talent-Icons sind 36 px, die Rahmen-Atlanten passen dazu

local function SetScaledAtlas(tex, atlas, iconSize)
	tex:SetAtlas(atlas)
	local info = C_Texture.GetAtlasInfo(atlas)
	if info and info.width then
		local f = iconSize / ICON_NATIVE
		tex:SetSize(info.width * f, info.height * f)
	else
		tex:SetSize(iconSize + 8, iconSize + 8)
	end
end

local function Pulse(tex, from, to, duration)
	local ag = tex:CreateAnimationGroup()
	ag:SetLooping("BOUNCE")
	local a = ag:CreateAnimation("Alpha")
	a:SetFromAlpha(from)
	a:SetToAlpha(to)
	a:SetDuration(duration)
	return ag
end

function Bar:CurrentSpec()
	local tf = self.tf
	local tab = tf and tf.GetTab and tf:GetTab()
	if tab and tab == tf.secondarySpecTabID then return 2 end
	return 1
end

---------------------------------------------------------------- Bausteine
-- Hintergrund + Forever-Metallrahmen; die offene Seite „wächst“ aus dem Fensterrand
local function DecoratePanel(f, hidePieces, custom)
	local bg = f:CreateTexture(nil, "BACKGROUND")
	bg:SetTexture("Interface\\FrameGeneral\\UI-Background-Rock", "REPEAT", "REPEAT")
	bg:SetHorizTile(true)
	bg:SetVertTile(true)
	bg:SetAllPoints()
	bg:SetVertexColor(0.6, 0.6, 0.6)

	local shade = f:CreateTexture(nil, "BACKGROUND", nil, 1)
	shade:SetAllPoints()
	shade:SetColorTexture(0, 0, 0, 0.35)

	f.RecTint = f:CreateTexture(nil, "BACKGROUND", nil, 2)
	f.RecTint:SetAllPoints()
	f.RecTint:SetColorTexture(0.6, 0.05, 0.05, 0.18)
	f.RecTint:Hide()

	f.PreviewTint = f:CreateTexture(nil, "BACKGROUND", nil, 2)
	f.PreviewTint:SetAllPoints()
	f.PreviewTint:SetColorTexture(0.1, 0.3, 0.7, 0.18)
	f.PreviewTint:Hide()

	if custom then return end
	local border = CreateFrame("Frame", nil, f, "NineSlicePanelTemplate")
	NineSliceUtil.ApplyLayoutByName(border, "ButtonFrameTemplateNoPortrait")
	border:SetFrameLevel(f:GetFrameLevel() + 4)
	for _, piece in ipairs(hidePieces) do
		if border[piece] then border[piece]:Hide() end
	end
end

-- Rahmen der Seitenleiste aus Forevers Metallteilen: unten wie die Fensterkante, oben dieselbe
-- Kante gespiegelt (die normale Oberkante hat einen dicken Titelbalken), rechts offen – die
-- Kanten enden unter dem Fensterrand.
local function Piece(owner, atlas, flipV, tileH, tileV)
	local t = owner:CreateTexture(nil, "OVERLAY")
	if flipV then t:SetTexCoord(0, 1, 1, 0) end   -- wie NineSlice: Koordinaten vor dem Atlas setzen
	t:SetAtlas(atlas, true)
	if tileH then t:SetHorizTile(true) end
	if tileV then t:SetVertTile(true) end
	return t
end

local function DecorateSideBorder(s)
	-- Alles rechts der linken Fensterkante wird abgeschnitten, damit nichts ins Talentfenster ragt
	local clip = CreateFrame("Frame", nil, s)
	clip:SetPoint("TOPLEFT", s, "TOPLEFT", -20, 20)
	clip:SetPoint("BOTTOMLEFT", s, "BOTTOMLEFT", -20, -20)
	clip:SetPoint("RIGHT", PlayerSpellsFrame, "LEFT", 4, 0)
	clip:SetClipsChildren(true)
	clip:SetFrameLevel(s:GetFrameLevel() + 4)
	local b = CreateFrame("Frame", nil, clip)
	b:SetAllPoints(s)
	b:SetFrameLevel(clip:GetFrameLevel())
	s.Border = {
		tl = Piece(b, "UI-Frame-Metal-CornerBottomLeft", true),
		bl = Piece(b, "UI-Frame-Metal-CornerBottomLeft"),
		left = Piece(b, "!UI-Frame-Metal-EdgeLeft", false, false, true),
		top = Piece(b, "_UI-Frame-Metal-EdgeBottom", true, true),
		bottom = Piece(b, "_UI-Frame-Metal-EdgeBottom", false, true),
	}
end

-- Native Größe eines Atlas (Fallback: aktuelle Größe der Textur)
local function AtlasSize(tex, atlas)
	local info = C_Texture.GetAtlasInfo(atlas)
	if info and info.width and info.width > 0 then return info.width, info.height end
	return tex:GetWidth() or 0, tex:GetHeight() or 0
end

-- Rahmen an die Höhe der Seitenleiste anpassen: Die Eckstücke sind höher als eine kurze Leiste und
-- würden sich sonst überlappen (sichtbare Balken). Alle Teile werden gemeinsam verkleinert, bis die
-- beiden Ecken übereinander Platz haben.
local function LayoutSideBorder(s, height)
	local p = s.Border
	if not p then return end
	local cw, ch = AtlasSize(p.tl, "UI-Frame-Metal-CornerBottomLeft")
	local _, eh = AtlasSize(p.top, "_UI-Frame-Metal-EdgeBottom")
	local lw = AtlasSize(p.left, "!UI-Frame-Metal-EdgeLeft")
	local f = 1
	if ch > 8 then f = math.max(0.2, math.min(1, height / (2 * ch - 16))) end
	local o = 8 * f
	p.tl:SetSize(cw * f, ch * f)
	p.bl:SetSize(cw * f, ch * f)
	p.tl:ClearAllPoints()
	p.tl:SetPoint("TOPLEFT", s, "TOPLEFT", -o, o)
	p.bl:ClearAllPoints()
	p.bl:SetPoint("BOTTOMLEFT", s, "BOTTOMLEFT", -o, -o)
	p.left:SetWidth(lw * f)
	p.left:ClearAllPoints()
	p.left:SetPoint("TOPLEFT", p.tl, "BOTTOMLEFT")
	p.left:SetPoint("BOTTOMLEFT", p.bl, "TOPLEFT")
	p.top:SetHeight(eh * f)
	p.top:ClearAllPoints()
	p.top:SetPoint("TOPLEFT", p.tl, "TOPRIGHT")
	p.top:SetPoint("TOPRIGHT", s, "TOPRIGHT", 0, o)
	p.bottom:SetHeight(eh * f)
	p.bottom:ClearAllPoints()
	p.bottom:SetPoint("BOTTOMLEFT", p.bl, "BOTTOMRIGHT")
	p.bottom:SetPoint("BOTTOMRIGHT", s, "BOTTOMRIGHT", 0, -o)
end

local function Circle(owner, layer, sub, size, color)
	local tex = owner:CreateTexture(nil, layer, nil, sub)
	tex:SetSize(size, size)
	tex:SetColorTexture(color[1], color[2], color[3], color[4] or 1)
	local mask = owner:CreateMaskTexture()
	mask:SetTexture("Interface\\CHARACTERFRAME\\TempPortraitAlphaMask", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
	mask:SetAllPoints(tex)
	tex:AddMaskTexture(mask)
	return tex
end

-- Name der Sequenz, die gerade angezeigt bzw. aufgenommen wird
function Bar:ShownSpec()
	return ns.Recorder:IsRecording() and ns.Recorder.spec or self:CurrentSpec()
end

-- Dezenter Bronze-Knopf; während der Aufnahme pulsiert er rot. Nur Linksklick: Das Menü hat einen
-- eigenen Knopf (Rechtsklick hier hat früher ab und zu die Aufnahme-Rückfrage ausgelöst).
function Bar:CreateRecordButton(parent, anchor)
	local rec = CreateFrame("Button", nil, parent)
	rec:SetFrameLevel(parent:GetFrameLevel() + 2)
	rec:RegisterForClicks("LeftButtonUp")

	rec.Bg = rec:CreateTexture(nil, "BACKGROUND", nil, 3)
	rec.Bg:SetAllPoints()
	rec.Bg:SetColorTexture(0.08, 0.06, 0.05, 0.9)

	rec.Ring = Circle(rec, "ARTWORK", 0, 15, BRONZE_DARK)
	rec.Ring:SetPoint("CENTER", -1, 0)
	rec.Dot = Circle(rec, "ARTWORK", 1, 9, BRONZE)
	rec.Dot:SetPoint("CENTER", rec.Ring)
	rec.DotAnim = Pulse(rec.Dot, 0.35, 1, 0.6)
	rec.Hover = Circle(rec, "HIGHLIGHT", 0, 9, { 1, 0.85, 0.55, 0.45 })
	rec.Hover:SetPoint("CENTER", rec.Ring)
	rec.Hover:SetBlendMode("ADD")

	rec:SetScript("OnClick", function(btn, mouse)
		if mouse ~= "LeftButton" then return end
		if IsShiftKeyDown() then
			Bar:ToggleTooltips(btn)
		else
			ns.Recorder:Toggle()
			GameTooltip:Hide()
			if btn:IsMouseOver() then btn:GetScript("OnEnter")(btn) end
		end
	end)
	rec:SetScript("OnEnter", function(btn)
		if not ns.db.tooltips then return end
		GameTooltip:SetOwner(btn, anchor or "ANCHOR_LEFT")
		local spec = Bar:ShownSpec()
		local n = #ns:PeekSteps(spec)
		local title = L.TOOLTIP_RECORD
		if ns.Recorder:IsRecording() then
			title = L.TOOLTIP_STOP
		elseif n >= ns.MAX_POINTS then
			title = L.TOOLTIP_EDIT
		elseif n > 0 then
			title = L.TOOLTIP_CONTINUE:format(n, ns.MAX_POINTS)
		end
		GameTooltip:SetText(title)
		GameTooltip:AddLine(L.SEQ_CURRENT:format(ns:SequenceName(spec)), 1, 0.82, 0)
		if Bar.adjustedView and not ns.Recorder:IsRecording() then GameTooltip:AddLine(L.ADJUSTED_VIEW, 0.45, 0.75, 1, true) end
		GameTooltip:AddLine(L.TOOLTIP_HINT, 0.5, 0.5, 0.5)
		GameTooltip:Show()
	end)
	rec:SetScript("OnLeave", GameTooltip_Hide)
	return rec
end

-- Kleiner Knopf mit Zahnrad über dem Aufnahme-Knopf: öffnet das Menü mit allen Einstellungen
-- (Blizzards Einstellungsfenster würde das Talentfenster schließen). Nochmal klicken schließt es.
local COG_ATLAS = "QuestLog-icon-setting"
function Bar:CreateSettingsButton(parent, anchor, iconSize)
	local b = CreateFrame("Button", nil, parent)
	b:SetFrameLevel(parent:GetFrameLevel() + 2)
	b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	b.Bg = b:CreateTexture(nil, "BACKGROUND", nil, 3)
	b.Bg:SetAllPoints()
	b.Bg:SetColorTexture(0.08, 0.06, 0.05, 0.9)
	b.Icon = b:CreateTexture(nil, "ARTWORK")
	b.Icon:SetAtlas(COG_ATLAS)
	b.Icon:SetSize(iconSize or 13, iconSize or 13)
	b.Icon:SetPoint("CENTER", -1, 0)
	b.Icon:SetVertexColor(BRONZE[1] + 0.25, BRONZE[2] + 0.25, BRONZE[3] + 0.2)
	b.Hover = b:CreateTexture(nil, "HIGHLIGHT")
	b.Hover:SetAtlas(COG_ATLAS)
	b.Hover:SetAllPoints(b.Icon)
	b.Hover:SetBlendMode("ADD")
	b.Hover:SetAlpha(0.5)
	-- Mausklick auf den Knopf schließt das offene Menü nicht vorab (sonst öffnet der Klick es gleich wieder)
	function b:HandlesGlobalMouseEvent(button, event)
		return event == "GLOBAL_MOUSE_DOWN" and (button == "LeftButton" or button == "RightButton")
	end
	b:SetScript("OnClick", function(btn, mouse)
		if mouse == "LeftButton" and IsShiftKeyDown() then
			Bar:ToggleTooltips(btn)
			return
		end
		GameTooltip:Hide()
		Bar:ToggleMenu(btn)
	end)
	b:SetScript("OnEnter", function(btn)
		if not ns.db.tooltips then return end
		GameTooltip:SetOwner(btn, anchor or "ANCHOR_LEFT")
		GameTooltip:SetText(L.TOOLTIP_MENU)
		GameTooltip:AddLine(L.SEQ_CURRENT:format(ns:SequenceName(Bar:ShownSpec())), 1, 0.82, 0)
		GameTooltip:AddLine(L.TOOLTIP_MENU_HINT, 0.5, 0.5, 0.5, true)
		GameTooltip:AddLine(L.TOOLTIP_HINT, 0.5, 0.5, 0.5)
		GameTooltip:Show()
	end)
	b:SetScript("OnLeave", GameTooltip_Hide)
	return b
end

-- Bronzene Trennlinie zwischen Zahnrad und Aufnahme-Knopf
local function Divider(owner, a, b)
	local d = owner:CreateTexture(nil, "ARTWORK", nil, 2)
	d:SetColorTexture(BRONZE[1], BRONZE[2], BRONZE[3], 0.45)
	d:SetHeight(1)
	d:SetPoint("LEFT", a, "BOTTOMLEFT", 2, 0)
	d:SetPoint("RIGHT", b or a, "BOTTOMRIGHT", -3, 0)
	return d
end

function Bar:SetRecordState(rec, recording)
	if recording then
		rec.Dot:SetColorTexture(REC_RED[1], REC_RED[2], REC_RED[3])
		rec.DotAnim:Play()
	else
		rec.DotAnim:Stop()
		rec.Dot:SetAlpha(1)
		rec.Dot:SetColorTexture(BRONZE[1], BRONZE[2], BRONZE[3])
	end
end

---------------------------------------------------------------- Aufbau
function Bar:Create(tf)
	self.tf = tf
	ns.bar = self

	local f = CreateFrame("Frame", "MJTalentSequenceBar", tf)
	self.frame = f
	f:SetHeight(BAR_HEIGHT)
	f:SetPoint("TOPLEFT", PlayerSpellsFrame, "BOTTOMLEFT", -4, -1)
	f:SetPoint("TOPRIGHT", PlayerSpellsFrame, "BOTTOMRIGHT", -2, -1)
	f:EnableMouse(true)

	-- Forever-Metallrahmen; oben offen, damit die Leiste unter dem Fensterrand „herauswächst“
	DecoratePanel(f, { "TopLeftCorner", "TopRightCorner", "TopEdge" })

	-- Senkrechter Streifen, der den linken Rahmen verbreitert: oben das Zahnrad (Menü), darunter der
	-- Aufnahme-Knopf, beide gleich groß, dazwischen eine Trennlinie
	local cog = self:CreateSettingsButton(f, "ANCHOR_LEFT", 16)
	f.SettingsButton = cog
	cog:SetPoint("TOPLEFT", 4, 0)
	cog:SetSize(REC_WIDTH, COG_HEIGHT)
	local rec = self:CreateRecordButton(f, "ANCHOR_LEFT")
	f.RecordButton = rec
	rec:SetPoint("TOPLEFT", cog, "BOTTOMLEFT", 0, -1)
	rec:SetPoint("BOTTOMLEFT", 4, 0)
	rec:SetWidth(REC_WIDTH)
	f.StripDivider = Divider(f, cog)
	rec.Edge = rec:CreateTexture(nil, "ARTWORK")
	rec.Edge:SetAtlas("!UI-Frame-Metal-EdgeLeft", true)
	rec.Edge:SetVertTile(true)
	rec.Edge:SetPoint("TOPLEFT", cog, "TOPRIGHT", -4, 0)
	rec.Edge:SetPoint("BOTTOMLEFT", rec, "BOTTOMRIGHT", -4, 0)

	-- Spur mit den Talent-Symbolen
	local track = CreateFrame("Frame", nil, f)
	f.Track = track
	track:SetPoint("TOPLEFT", TRACK_LEFT, -9)
	track:SetPoint("BOTTOMRIGHT", -16, 6)
	track:SetFrameLevel(f:GetFrameLevel() + 3)

	f.ModeHint = track:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
	f.ModeHint:SetJustifyH("LEFT")
	f.ModeHint:Hide()

	f.Empty = track:CreateFontString(nil, "OVERLAY", "GameFontDisable")
	f.Empty:SetJustifyH("LEFT")
	f.Empty:SetWordWrap(true)

	-- Hinweis „Sequenz weicht von deiner Skillung ab“ rechts in der Leiste
	f.Warn = self:CreateWarnButton(f, "ANCHOR_TOP")
	f.Warn:SetPoint("RIGHT", -12, 2)

	self.slots = {}
	self:CreatePlaceholder()
	self:CreateSidePanel()

	-- Hervorhebung des nächsten Talents im Baum
	self:CreateTreeGlow()

	-- Aktualisieren
	local function Queue() Bar:QueueRefresh() end
	tf:HookScript("OnShow", Queue)
	tf:HookScript("OnHide", function()
		ns.Recorder:Stop()
		ns.Recorder:StopPreview(true)
		Bar:HideTreeGlow()
	end)
	if tf.SetTab then
		hooksecurefunc(tf, "SetTab", function()
			if ns.Recorder:IsRecording() and ns.Recorder.spec ~= Bar:CurrentSpec() then
				ns.Recorder:Stop()
			end
			ns.Recorder:StopPreview(true)
			Queue()
		end)
	end
	if tf.LoadTalentTreeInternal then
		hooksecurefunc(tf, "LoadTalentTreeInternal", Queue)
	end
	local function QueueIfShown() if tf:IsShown() then Queue() end end
	ns:On("TRAIT_CONFIG_UPDATED", QueueIfShown)
	ns:On("TRAIT_NODE_CHANGED", QueueIfShown)
	ns:On("PLAYER_LEVEL_UP", QueueIfShown)
	-- Dual Spec: Wechsel der aktiven Spezialisierung (Leuchten gilt nur für die aktive)
	ns:OnIfValid("ACTIVE_TALENT_GROUP_CHANGED", QueueIfShown)
	ns:OnIfValid("ACTIVE_PLAYER_SPECIALIZATION_CHANGED", QueueIfShown)
	ns:OnIfValid("PLAYER_TALENT_UPDATE", QueueIfShown)

	if tf:IsShown() then Queue() else f:Hide() end
end

function Bar:QueueRefresh()
	if self.pending then return end
	self.pending = true
	C_Timer.After(0, function()
		self.pending = false
		self:Refresh()
	end)
end

-- Neu zeichnen; ein Fehler versteckt nur die Leiste und wird einmal gemeldet, statt bei jedem Event
-- erneut zu werfen
function Bar:Refresh()
	if not ns.SafeCall(self.RefreshInternal, self) then
		self.frame:Hide()
		self.side:Hide()
		self:HideTreeGlow()
		ns.Recorder:ReleaseOverlays()
	end
end

---------------------------------------------------------------- Symbole
local function SlotOnEnter(slot)
	local g = slot.group
	-- Rote Schritte erklären sich immer (auch bei ausgeschalteten Tooltips)
	if not g or not (ns.db.tooltips or g.invalid) then return end
	GameTooltip:SetOwner(slot, slot:GetParent() == Bar.side and "ANCHOR_LEFT" or "ANCHOR_TOP")
	if g.spell then
		GameTooltip:SetSpellByID(g.spell)
	else
		GameTooltip:SetText(g.name or "?")
	end
	GameTooltip:AddLine(" ")
	local l1, l2 = ns.LevelForStep(g.first), ns.LevelForStep(g.last)
	local levels = l1 == l2 and L.LEVEL:format(l1) or L.LEVELS:format(l1, l2)
	local ranks = g.rankFrom == g.rankTo and L.RANK:format(g.rankTo, g.maxRanks) or L.RANKS:format(g.rankFrom, g.rankTo, g.maxRanks)
	GameTooltip:AddDoubleLine(levels, ranks, 1, 0.82, 0, 1, 1, 1)
	if g.invalid then
		GameTooltip:AddLine(L.STEP_INVALID, 1, 0.2, 0.2)
		GameTooltip:AddLine(g.invalid, 1, 0.2, 0.2, true)
	end
	if g.isNext then
		GameTooltip:AddLine(L.NEXT, 0.1, 1, 0.1)
		if g.canPurchase == false and g.unspent > 0 then GameTooltip:AddLine(L.NOT_PURCHASABLE, 0.6, 0.6, 0.6, true) end
	end
	if ns.Recorder:IsRecording() then
		GameTooltip:AddLine(L.SLOT_EDIT_HINT, 0.5, 0.5, 0.5, true)
	elseif ns.Recorder:IsPreviewing() then
		GameTooltip:AddLine(L.SLOT_PREVIEW_HINT, 0.5, 0.5, 0.5, true)
	end
	GameTooltip:Show()
end

function Bar:ToggleTooltips(owner)
	ns.SetOption("tooltips", not ns.db.tooltips)
	GameTooltip:Hide()
	ns.Print(ns.db.tooltips and L.TOOLTIPS_ON or L.TOOLTIPS_OFF)
	if ns.db.tooltips and owner:GetScript("OnEnter") then owner:GetScript("OnEnter")(owner) end
end

-- Während der Aufnahme: Linksklick setzt die Einfügemarke vor dieses Symbol (nochmal = Marke weg),
-- Rechtsklick entfernt den letzten Punkt dieses Symbols. Shift-Linksklick schaltet immer die Tooltips.
local function SlotOnClick(slot, mouse)
	local g = slot.group
	if mouse == "LeftButton" and IsShiftKeyDown() then
		Bar:ToggleTooltips(slot)
	elseif g and ns.Recorder:IsPreviewing() and mouse == "LeftButton" then
		-- Vorschau: Stand bis zu diesem Symbol; nochmal = ganze Sequenz
		local R = ns.Recorder
		R:SetPreviewUpto(R.previewUpto ~= g.last and g.last or nil)
		if slot:IsMouseOver() and slot:IsShown() then SlotOnEnter(slot) end
	elseif g and ns.Recorder:IsRecording() and slot:GetParent() ~= Bar.side then
		if mouse == "RightButton" then
			ns.Recorder:RemoveAt(g.last)
		else
			ns.Recorder:SetCursor(ns.Recorder.cursor ~= g.first and g.first or nil)
		end
		if slot:IsMouseOver() and slot:IsShown() then SlotOnEnter(slot) end
	end
end

function Bar:AcquireSlot(pool, parent, i)
	local slot = pool[i]
	if slot then return slot end
	slot = CreateFrame("Button", nil, parent)
	slot:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	slot.Icon = slot:CreateTexture(nil, "ARTWORK")
	slot.Icon:SetPoint("TOP")
	slot.Icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
	slot.Border = slot:CreateTexture(nil, "OVERLAY", nil, 1)
	slot.Border:SetPoint("CENTER", slot.Icon)
	slot.Glow = slot:CreateTexture(nil, "OVERLAY", nil, 2)
	slot.Glow:SetPoint("CENTER", slot.Icon)
	slot.Glow:SetBlendMode("ADD")
	slot.GlowAnim = Pulse(slot.Glow, 0.3, 1, 0.8)
	slot.Highlight = slot:CreateTexture(nil, "HIGHLIGHT")
	slot.Highlight:SetTexture("Interface\\Buttons\\ButtonHilight-Square")
	slot.Highlight:SetBlendMode("ADD")
	slot.Highlight:SetAllPoints(slot.Icon)
	slot.Label = slot:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	slot.Label:SetPoint("TOP", slot.Icon, "BOTTOM", 0, -1)
	slot:SetScript("OnEnter", SlotOnEnter)
	slot:SetScript("OnLeave", GameTooltip_Hide)
	slot:SetScript("OnClick", SlotOnClick)
	pool[i] = slot
	return slot
end

function Bar:StyleSlot(slot, g, icon, smallFont, unspent, recording)
	slot.group = g
	slot.Icon:SetSize(icon, icon)
	slot.Icon:SetTexture(g.icon)
	slot.Label:SetFontObject(smallFont and "SystemFont_Tiny" or "GameFontHighlightSmall")
	local l1, l2 = ns.LevelForStep(g.first), ns.LevelForStep(g.last)
	slot.Label:SetText(l1 == l2 and tostring(l1) or (l1 .. "-" .. l2))

	local atlas = SQUARE.gray
	if g.invalid and not g.done then
		atlas = SQUARE.red
	elseif g.done then
		atlas = SQUARE.yellow
	elseif g.isNext or recording then
		atlas = SQUARE.green
	end
	SetScaledAtlas(slot.Border, atlas, icon)
	slot.Icon:SetDesaturated(g.done)
	slot.Icon:SetAlpha(g.done and 0.55 or 1)
	slot.Label:SetTextColor(g.isNext and 0.1 or (g.done and 0.6 or 1), g.isNext and 1 or (g.done and 0.6 or 0.82), g.isNext and 0.1 or (g.done and 0.6 or 0))

	if g.isNext and unspent > 0 and g.canPurchase ~= false then
		SetScaledAtlas(slot.Glow, SQUARE.glow, icon)
		slot.Glow:Show()
		slot.GlowAnim:Play()
	else
		slot.GlowAnim:Stop()
		slot.Glow:Hide()
	end
	slot:Show()
end

---------------------------------------------------------------- Kompakte Seitenleiste (Minimal Footprint)
function Bar:CreateSidePanel()
	local s = CreateFrame("Frame", "MJTalentSequenceSide", self.tf)
	s:SetWidth(SIDE_WIDTH)
	s:SetHeight(40)
	s:SetPoint("TOPRIGHT", PlayerSpellsFrame, "TOPLEFT", 8, -120)
	s:EnableMouse(true)
	DecoratePanel(s, nil, true)
	DecorateSideBorder(s)

	local cog = self:CreateSettingsButton(s, "ANCHOR_LEFT")
	s.SettingsButton = cog
	cog:SetPoint("TOPLEFT", 6, -6)
	cog:SetPoint("TOPRIGHT", -4, -6)
	cog:SetHeight(16)
	local rec = self:CreateRecordButton(s, "ANCHOR_LEFT")
	s.RecordButton = rec
	rec:SetPoint("TOPLEFT", cog, "BOTTOMLEFT", 0, -1)
	rec:SetPoint("TOPRIGHT", cog, "BOTTOMRIGHT", 0, -1)
	rec:SetHeight(24)
	s.CogDivider = Divider(s, cog)

	s.Divider = s:CreateTexture(nil, "ARTWORK")
	s.Divider:SetColorTexture(BRONZE[1], BRONZE[2], BRONZE[3], 0.45)
	s.Divider:SetHeight(1)
	s.Divider:SetPoint("TOPLEFT", rec, "BOTTOMLEFT", 2, -2)
	s.Divider:SetPoint("TOPRIGHT", rec, "BOTTOMRIGHT", -2, -2)

	s.Done = s:CreateTexture(nil, "ARTWORK")
	s.Done:SetAtlas("Talents-Checkmark-c60", true)

	-- Leerer Zustand: ein schwacher Platzhalter statt einer zusammengeschrumpften Leiste
	local e = CreateFrame("Frame", nil, s)
	e:SetSize(SIDE_WIDTH - 10, 44)
	e.Border = e:CreateTexture(nil, "ARTWORK")
	e.Border:SetPoint("TOP", 0, 4)
	SetScaledAtlas(e.Border, SQUARE.ghost, 30)
	e.Border:SetAlpha(0.6)
	-- Einzige Erklärung im leeren Kompakt-Modus -> immer an
	e:SetScript("OnEnter", function(frame)
		GameTooltip:SetOwner(frame, "ANCHOR_LEFT")
		GameTooltip:SetText(L.EMPTY_SIDE, 1, 1, 1, 1, true)
		GameTooltip:Show()
	end)
	e:SetScript("OnLeave", GameTooltip_Hide)
	e:Hide()
	s.EmptySlot = e

	s.Warn = self:CreateWarnButton(s, "ANCHOR_LEFT")

	self.sideSlots = {}
	s:Hide()
	self.side = s
end

function Bar:RenderSide(groups, steps, nextIndex, unspent)
	local s = self.side
	local list = {}
	if nextIndex then
		for i, g in ipairs(groups) do
			if g.isNext then
				list[1], list[2] = g, groups[i + 1]
				break
			end
		end
	end

	local icon, y = 30, -55
	for k = 1, 2 do
		local slot = self:AcquireSlot(self.sideSlots, s, k)
		local g = list[k]
		if g then
			slot:ClearAllPoints()
			slot:SetSize(SIDE_WIDTH - 10, icon + 14)
			slot:SetPoint("TOP", 1, y)
			self:StyleSlot(slot, g, icon, false, unspent, false)
			y = y - (icon + 20)
		else
			slot.group = nil
			slot:Hide()
		end
	end

	-- Noch nichts aufgenommen: Platzhalter
	if #steps == 0 then
		s.EmptySlot:ClearAllPoints()
		s.EmptySlot:SetPoint("TOP", 1, y)
		s.EmptySlot:Show()
		y = y - (icon + 20)
	else
		s.EmptySlot:Hide()
	end

	-- Alles gelernt: Häkchen statt Talenten
	if #steps > 0 and not nextIndex then
		s.Done:ClearAllPoints()
		s.Done:SetPoint("TOP", 1, y - 4)
		s.Done:Show()
		y = y - 26
	else
		s.Done:Hide()
	end
	-- Sequenz weicht von der Skillung ab: Warnsymbol
	self:SetWarnMode(s.Warn, self.warnMode)
	if self.warnMode then
		s.Warn:ClearAllPoints()
		s.Warn:SetPoint("TOP", 1, y - 2)
		y = y - 24
	end
	local height = -y + 4
	if height ~= s.layoutHeight then
		s:SetHeight(height)
		LayoutSideBorder(s, height)
		s.layoutHeight = height
	end
end

function Bar:CreatePlaceholder()
	-- Einfügemarke: senkrechte, goldene Linie vor dem Symbol, an dem eingefügt wird
	local track = self.frame.Track
	local c = track:CreateTexture(nil, "OVERLAY", nil, 5)
	c:SetColorTexture(1, 0.82, 0, 1)
	c:SetWidth(3)
	c:Hide()
	self.cursorMark = c
	c.Anim = Pulse(c, 0.4, 1, 0.6)

	-- Platzhalter hinten: Klick = wieder hinten anhängen
	local p = CreateFrame("Button", nil, track)
	p:RegisterForClicks("LeftButtonUp")
	p:SetScript("OnClick", function() ns.Recorder:SetCursor(nil) end)
	p.Border = p:CreateTexture(nil, "ARTWORK")
	p.Border:SetPoint("TOP", 0, 4)
	p.Anim = Pulse(p.Border, 0.25, 0.9, 0.7)
	p.Label = p:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
	p.Hint = p:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
	p.Hint:SetJustifyH("LEFT")
	p:Hide()
	self.placeholder = p
end

---------------------------------------------------------------- Baum-Hervorhebung
function Bar:CreateTreeGlow()
	local g = CreateFrame("Frame")
	g:Hide()
	g.Tex = g:CreateTexture(nil, "OVERLAY")
	g.Tex:SetAtlas(SQUARE.glow)
	g.Tex:SetBlendMode("ADD")
	g.Tex:SetVertexColor(1, 0.85, 0.35)
	g.Tex:SetPoint("CENTER")
	g.Anim = Pulse(g.Tex, 0.35, 1, 0.8)
	self.treeGlow = g
end

function Bar:ShowTreeGlow(nodeID)
	local btn = self.tf:GetTalentButtonByNodeID(nodeID)
	local g = self.treeGlow
	if not btn then return self:HideTreeGlow() end
	g:SetParent(btn)
	g:ClearAllPoints()
	g:SetAllPoints(btn)
	g:SetFrameLevel(btn:GetFrameLevel() + 5)
	SetScaledAtlas(g.Tex, SQUARE.glow, (btn:GetWidth() or 40) * ICON_NATIVE / 40)
	g:Show()
	g.Anim:Play()
end

function Bar:HideTreeGlow()
	local g = self.treeGlow
	if g then
		g.Anim:Stop()
		g:Hide()
	end
end

---------------------------------------------------------------- Menü
-- Alles Wichtige direkt hier, damit man das Talentfenster nicht verlassen muss: Sequenz wählen und
-- verwalten, Vorschau, Import, Anzeige-Optionen, Diagnose.
local function MenuManager()
	return Menu and Menu.GetManager and Menu.GetManager()
end

-- Unser Menü offen? (gehört dem Talentfenster und wurde von diesem Knopf geöffnet)
function Bar:IsMenuOpenFrom(owner)
	local mgr = MenuManager()
	local open = mgr and mgr.GetOpenMenu and mgr:GetOpenMenu()
	if not open then return false end
	local region = open.GetOwnerRegion and open:GetOwnerRegion()
	return region == self.tf and self.menuOwner == owner
end

function Bar:ToggleMenu(owner)
	if self:IsMenuOpenFrom(owner) then
		MenuManager():CloseMenus()
		self.menuOwner = nil
		return
	end
	self:OpenMenu(owner)
end

function Bar:SelectSequence(spec, index)
	if ns.cdb.active[spec] == index then return end
	ns.Recorder:Stop()
	ns:SetActiveSequence(spec, index)
	ns.Print(L.SEQ_SWITCHED:format(ns.cdb.sequences[index].name))
	self:OfferAdjust()
end

-- copyFrom: Sequenz (Tabelle), deren Schritte übernommen werden; nil = leer
function Bar:NewSequence(spec, copyFrom)
	ns.Recorder:Stop()
	local cur = copyFrom and ns:IndexOfSequence(copyFrom) and copyFrom
	local steps = {}
	if cur then
		for i, st in ipairs(cur.steps) do steps[i] = { node = st.node, spell = st.spell } end
	end
	local name = cur and L.SEQ_COPY_NAME:format(cur.name) or L.SEQ_DEFAULT:format(#ns:Sequences() + 1)
	local index = ns:AddSequence(name, steps)
	ns:SetActiveSequence(spec, index)
	ns.Print(L.SEQ_CREATED:format(ns.cdb.sequences[index].name))
	self:OfferAdjust()
	return index
end

-- Grund als Tooltip an einem (ausgegrauten) Menüeintrag
local function Tip(element, text)
	if element and element.SetTooltip and text then
		element:SetTooltip(function(tooltip) GameTooltip_AddNormalLine(tooltip, text, true) end)
	end
end

local function Enable(element, enabled, reason)
	if element and element.SetEnabled then element:SetEnabled(enabled) end
	if not enabled then Tip(element, reason) end
end

function Bar:OpenMenu(owner)
	local spec = self:ShownSpec()
	local seq = ns:PeekSequence(spec)
	local list = ns:Sequences()
	local hasSteps = seq and #seq.steps > 0
	local other = ns.cdb.active[3 - spec]
	self.menuOwner = owner
	-- Besitzer ist das Talentfenster: Das Menü bleibt offen, auch wenn ein Haken die Leiste umschaltet
	MenuUtil.CreateContextMenu(self.tf, function(_, root)
		root:CreateTitle(ns.TITLE)

		-- Aktive Sequenz dieser Spec-Gruppe. Jede Sequenz hat ihr eigenes Untermenü (Maus drüber) zum Verwalten,
		-- so muss man sie dafür nicht erst auswählen; Klick wählt sie aus.
		root:CreateTitle(spec == 2 and L.SEQ_FOR_SECONDARY or L.SEQ_FOR_PRIMARY)
		for i, q in ipairs(list) do
			local text = L.SEQ_ENTRY:format(q.name, #q.steps, ns.MAX_POINTS)
			if other == i then text = text .. "  " .. (spec == 2 and L.SEQ_ALSO_PRIMARY or L.SEQ_ALSO_SECONDARY) end
			local radio = root:CreateRadio(text,
				function() return ns.cdb.active[spec] == i end,
				function() Bar:SelectSequence(spec, i) end)
			-- Hat der Eintrag ein Untermenü, ignoriert Blizzards Menü die Antwort „schließen“, solange das nicht
			-- erlaubt ist – dann blieb das Menü offen und zeigte die alte Auswahl. Auswahl schließt das Menü.
			if radio.SetShouldRespondIfSubmenu then radio:SetShouldRespondIfSubmenu(true) end
			Enable(radio:CreateButton(L.MENU_SEQ_COPY, function() Bar:NewSequence(spec, q) end),
				#q.steps > 0, L.MENU_DISABLED_EMPTY)
			radio:CreateButton(L.MENU_SEQ_RENAME, function()
				StaticPopup_Show("MJTALENTSEQUENCE_RENAME", q.name, nil, { seq = q })
			end)
			Enable(radio:CreateButton(L.MENU_CLEAR, function()
				StaticPopup_Show("MJTALENTSEQUENCE_CLEAR", q.name, nil, { seq = q })
			end), #q.steps > 0, L.MENU_DISABLED_EMPTY)
			Enable(radio:CreateButton(L.MENU_SEQ_DELETE, function()
				StaticPopup_Show("MJTALENTSEQUENCE_DELETE", q.name, nil, { seq = q })
			end), #list > 1, L.MENU_DISABLED_LAST)
		end
		root:CreateButton(L.MENU_SEQ_NEW, function() Bar:NewSequence(spec) end)

		root:CreateDivider()
		Enable(root:CreateCheckbox(L.MENU_PREVIEW,
			function() return ns.Recorder:IsPreviewing() end,
			function() ns.Recorder:TogglePreview() end), hasSteps or ns.Recorder:IsPreviewing(), L.MENU_DISABLED_EMPTY)
		root:CreateButton(L.MENU_IMPORT, function() ns.ShowImport() end)

		root:CreateDivider()
		root:CreateTitle(L.MENU_DISPLAY)
		Tip(root:CreateCheckbox(L.SETTING_MINIMAL,
			function() return ns.db.minimal end,
			function() ns.SetOption("minimal", not ns.db.minimal) end), L.SETTING_MINIMAL_TIP)
		Tip(root:CreateCheckbox(L.MENU_TOOLTIPS,
			function() return ns.db.tooltips end,
			function() ns.SetOption("tooltips", not ns.db.tooltips) end), L.SETTING_TOOLTIPS_TIP)
		Tip(root:CreateCheckbox(L.SETTING_AUTO_ADJUST,
			function() return ns.db.autoAdjust end,
			function() ns.SetOption("autoAdjust", not ns.db.autoAdjust) end), L.SETTING_AUTO_ADJUST_TIP)

		root:CreateDivider()
		Tip(root:CreateButton(L.MENU_CHECK, function() ns.CheckRules() end), L.MENU_CHECK_TIP)
	end)
end

---------------------------------------------------------------- Abgleich mit der Skillung
-- Warnsymbol: Die Sequenz passt nicht (mehr) zu den schon gelernten Talenten. Klick bietet „Anpassen“ an:
-- gelernte Punkte rücken nach vorne, der Rest der Sequenz bleibt in seiner Reihenfolge (Model.Adjust).
-- Bei der Option „angepasst anzeigen“ steht dort stattdessen ein blaues Info-Symbol.
local WARN_ATLAS = "services-icon-warning"
local INFO_ATLAS = "glueannouncementpopup-icon-info"

local function DeviationLines(info)
	local lines = {}
	if info.early > 0 then lines[#lines + 1] = L.DEV_EARLY:format(info.early) end
	if info.extra > 0 then lines[#lines + 1] = L.DEV_EXTRA:format(info.extra) end
	if info.dropped > 0 then lines[#lines + 1] = L.DEV_DROPPED:format(info.dropped) end
	if #lines == 0 then lines[1] = L.DEV_ORDER end
	return lines
end

function Bar:CreateWarnButton(parent, anchor)
	local b = CreateFrame("Button", nil, parent)
	b:SetSize(20, 20)
	b:SetFrameLevel(parent:GetFrameLevel() + 6)
	b:RegisterForClicks("LeftButtonUp")
	b.Icon = b:CreateTexture(nil, "ARTWORK")
	b.Icon:SetAtlas(WARN_ATLAS)
	b.Icon:SetAllPoints()
	b.Hover = b:CreateTexture(nil, "HIGHLIGHT")
	b.Hover:SetAtlas(WARN_ATLAS)
	b.Hover:SetAllPoints()
	b.Hover:SetBlendMode("ADD")
	b.Hover:SetAlpha(0.4)
	b:SetScript("OnClick", function(btn)
		GameTooltip:Hide()
		if btn.mode == "info" then
			Bar:ToggleMenu(btn)
		else
			Bar:ShowAdjust()
		end
	end)
	-- Erklärt einen Zustand -> immer an, auch bei ausgeschalteten Tooltips
	b:SetScript("OnEnter", function(btn)
		GameTooltip:SetOwner(btn, anchor or "ANCHOR_TOP")
		if btn.mode == "info" then
			GameTooltip:SetText(L.ADJUSTED_VIEW_TITLE, 0.45, 0.75, 1)
			GameTooltip:AddLine(L.ADJUSTED_VIEW, 1, 1, 1, true)
			GameTooltip:AddLine(L.ADJUSTED_VIEW_CLICK, 0.5, 0.5, 0.5, true)
		else
			local info = Bar.deviation
			if not info then return end
			GameTooltip:SetText(L.DEV_TITLE, 1, 0.82, 0)
			for _, line in ipairs(DeviationLines(info)) do GameTooltip:AddLine(line, 1, 1, 1, true) end
			GameTooltip:AddLine(L.DEV_CLICK, 0.1, 1, 0.1, true)
		end
		GameTooltip:Show()
	end)
	b:SetScript("OnLeave", GameTooltip_Hide)
	b:Hide()
	return b
end

-- mode: "warn" (Abweichung), "info" (angepasste Anzeige) oder nil (nichts)
function Bar:SetWarnMode(b, mode)
	b.mode = mode
	if mode then
		local atlas = mode == "info" and INFO_ATLAS or WARN_ATLAS
		b.Icon:SetAtlas(atlas)
		b.Hover:SetAtlas(atlas)
	end
	b:SetShown(mode ~= nil)
end

-- Rückfrage „Anpassen“ für die Sequenz des angezeigten Tabs (nur, wenn sie abweicht)
function Bar:ShowAdjust()
	local info = self.deviation
	if not info or ns.Recorder:IsRecording() then return end
	local spec = self:CurrentSpec()
	local seq = ns:PeekSequence(spec)
	if not seq then return end
	local text = L.DEV_TITLE .. "\n\n" .. table.concat(DeviationLines(info), "\n") .. "\n\n" .. L.ADJUST_EXPLAIN
	StaticPopup_Show("MJTALENTSEQUENCE_ADJUST", text, nil, { spec = spec, seq = seq })
end

-- Nach Wechsel, Kopie oder Import: bei Abweichung gleich nachfragen
function Bar:OfferAdjust()
	self:Refresh()
	if ns.db.autoAdjust then return end
	if self.deviation then self:ShowAdjust() end
end

-- data = { spec, seq } vom Öffnen der Rückfrage: Es wird genau diese Sequenz angepasst
function Bar:ApplyAdjust(data, asNew)
	if not data or not ns:IndexOfSequence(data.seq) then return end
	if data.spec ~= self:CurrentSpec() or not self.tf:IsShown() then return end
	ns.Recorder:Stop()
	local seq = data.seq
	local out, info = ns.Model.Adjust(ns.Model.Build(self.tf), seq.steps)
	if not out or not info.changed then return end
	if asNew then
		local index = ns:AddSequence(L.SEQ_ADJUSTED_NAME:format(seq.name), out)
		ns:SetActiveSequence(data.spec, index)
		seq = ns.cdb.sequences[index]
		ns.Print(L.SEQ_CREATED:format(seq.name))
	else
		wipe(seq.steps)
		for i, st in ipairs(out) do seq.steps[i] = st end
	end
	ns.Print(L.ADJUSTED:format(seq.name, #out, ns.MAX_POINTS))
	self:Refresh()
end

StaticPopupDialogs.MJTALENTSEQUENCE_ADJUST = {
	text = "%s",
	button1 = L.BUTTON_ADJUST,
	button2 = L.BUTTON_KEEP,
	button3 = L.BUTTON_ADJUST_COPY,
	OnAccept = function(_, data) Bar:ApplyAdjust(data, false) end,
	OnAlt = function(_, data) Bar:ApplyAdjust(data, true) end,
	timeout = 0,
	whileDead = true,
	hideOnEscape = true,
	preferredIndex = 3,
}

-- Rückfragen zum Verwalten: Die Sequenz (Tabelle) steckt in den Daten der Rückfrage, so trifft eine noch offene
-- Rückfrage nie eine andere Sequenz als die, deren Namen sie zeigt. Gelöscht -> nichts tun.
local function PopupEditBox(popup)
	return (popup.GetEditBox and popup:GetEditBox()) or popup.editBox or popup.EditBox
end

local function DoRename(data, text)
	local i = data and ns:IndexOfSequence(data.seq)
	if i and ns:RenameSequence(i, text) then Bar:Refresh() end
end

StaticPopupDialogs.MJTALENTSEQUENCE_RENAME = {
	text = L.SEQ_RENAME_PROMPT,
	button1 = L.BUTTON_RENAME,
	button2 = CANCEL,
	hasEditBox = true,
	maxLetters = ns.MAX_NAME,
	OnShow = function(self, data)
		local eb = PopupEditBox(self)
		if eb then
			eb:SetText(data and data.seq and data.seq.name or "")
			eb:SetFocus()
			if eb.HighlightText then eb:HighlightText() end
		end
	end,
	OnAccept = function(self, data)
		local eb = PopupEditBox(self)
		DoRename(data, eb and eb:GetText() or "")
	end,
	EditBoxOnEnterPressed = function(self, data)
		local text = self:GetText()
		self:GetParent():Hide()
		DoRename(data, text)
	end,
	EditBoxOnEscapePressed = function(self) self:GetParent():Hide() end,
	timeout = 0,
	whileDead = true,
	hideOnEscape = true,
	preferredIndex = 3,
}

StaticPopupDialogs.MJTALENTSEQUENCE_CLEAR = {
	text = L.CONFIRM_CLEAR,
	button1 = L.BUTTON_CLEAR,
	button2 = CANCEL,
	OnAccept = function(_, data)
		local seq = data and data.seq
		if seq and ns:IndexOfSequence(seq) then
			ns.Recorder:Stop()
			wipe(seq.steps)
			Bar:Refresh()
		end
	end,
	timeout = 0,
	whileDead = true,
	hideOnEscape = true,
	preferredIndex = 3,
}

StaticPopupDialogs.MJTALENTSEQUENCE_DELETE = {
	text = L.CONFIRM_DELETE,
	button1 = DELETE or L.BUTTON_DELETE,
	button2 = CANCEL,
	OnAccept = function(_, data)
		local i = data and ns:IndexOfSequence(data.seq)
		if i and #ns:Sequences() > 1 then
			ns.Recorder:Stop()
			ns.Recorder:StopPreview(true)
			ns:DeleteSequence(i)
			Bar:Refresh()
		end
	end,
	timeout = 0,
	whileDead = true,
	hideOnEscape = true,
	preferredIndex = 3,
}

---------------------------------------------------------------- Zeichnen
local function BuildGroups(m, steps, done, nextIndex, bad, unspent)
	local groups, seen = {}, {}
	local i = 1
	while i <= #steps do
		local node = steps[i].node
		local j = i
		while j < #steps and steps[j + 1].node == node do j = j + 1 end
		local n = m and m.nodes[node]
		local before = seen[node] or 0
		seen[node] = before + (j - i + 1)
		local allDone, invalid = true, nil
		for k = i, j do
			if not done[k] then allDone = false end
			invalid = invalid or bad[k]
		end
		groups[#groups + 1] = {
			first = i, last = j, node = node,
			spell = steps[i].spell or (n and n.spellID),
			icon = (n and n.icon) or (steps[i].spell and C_Spell.GetSpellTexture(steps[i].spell)) or 134400,
			name = n and n.name,
			maxRanks = n and n.maxRanks or seen[node],
			rankFrom = before + 1, rankTo = seen[node],
			done = allDone,
			invalid = invalid,
			isNext = nextIndex ~= nil and nextIndex >= i and nextIndex <= j,
			canPurchase = n and n.canPurchase,
			unspent = unspent,
		}
		i = j + 1
	end
	return groups
end

-- Hinweis in einer Zeile: lang, wenn er passt, sonst die Kurzform, sonst nichts (nie umbrechen)
local function FitText(fs, width, long, short)
	width = math.max(width, 1)
	fs:SetWidth(width)
	fs:SetWordWrap(false)
	for _, text in ipairs({ long, short }) do
		fs:SetText(text)
		if fs:GetUnboundedStringWidth() <= width then return text end
	end
	fs:SetText("")
	return ""
end

function Bar:RefreshInternal()
	local f, tf = self.frame, self.tf
	if not tf:IsShown() or (tf.IsInspecting and tf:IsInspecting()) then
		f:Hide()
		self.side:Hide()
		self:HideTreeGlow()
		ns.Recorder:Stop()
		ns.Recorder:StopPreview(true)
		ns.Recorder:ReleaseOverlays()
		return
	end

	local m = ns.Model.Build(tf)
	ns.model = m
	local recording = ns.Recorder:IsRecording()
	local stored = recording and ns:GetSteps(ns.Recorder.spec) or ns:PeekSteps(self:CurrentSpec())
	local steps = stored

	-- Abgleich mit der echten Skillung (beim Aufnehmen zählt nur die Aufnahme). Mit „Automatisch anpassen“ wird
	-- die angepasste Fassung nur angezeigt, die gespeicherte Sequenz bleibt unverändert.
	local dev
	if not recording and #steps > 0 then
		local adjusted, info = ns.Model.Adjust(m, steps)
		if info and info.changed then
			if ns.db.autoAdjust then
				steps = adjusted
			else
				dev = info
			end
		end
	end
	self.deviation = dev
	self.adjustedView = steps ~= stored
	self.warnMode = dev and "warn" or (self.adjustedView and "info" or nil)

	local done, nextIndex
	if recording then
		done, nextIndex = {}, nil
	else
		done, nextIndex = ns.Model.Progress(m, steps)
	end
	local unspent = ns.Model.UnspentPoints(m)
	local groups = BuildGroups(m, steps, done, nextIndex, ns.Model.Validate(m, steps), unspent)

	self:SetWarnMode(f.Warn, self.warnMode)
	f.Track:SetPoint("BOTTOMRIGHT", self.warnMode and -40 or -16, 6)

	-- Aufnahme-Zustand (rot) bzw. Vorschau (blau)
	local previewing = ns.Recorder:IsPreviewing()
	f.RecTint:SetShown(recording)
	f.PreviewTint:SetShown(previewing)
	self:SetRecordState(f.RecordButton, recording)
	self:SetRecordState(self.side.RecordButton, recording)

	-- Minimal Footprint: kleine Seitenleiste; zum Aufnehmen immer die volle Leiste
	if ns.db.minimal and not recording and not previewing then
		f:Hide()
		self.side:Show()
		self:RenderSide(groups, steps, nextIndex, unspent)
	else
		self.side:Hide()
		f:Show()
		self:RenderFull(groups, steps, recording, unspent)
	end

	-- Aufnahme-Overlays bzw. Hervorhebung im Baum
	if recording or previewing then
		self:HideTreeGlow()
		ns.Recorder:SyncOverlays(tf, m, steps)
	else
		ns.Recorder:ReleaseOverlays()
		local nextNode = nextIndex and m and m.nodes[steps[nextIndex].node]
		if nextNode and unspent > 0 and nextNode.canPurchase ~= false and self:CurrentSpec() == ns.Recorder:ActiveSpec() then
			self:ShowTreeGlow(nextNode.id)
		else
			self:HideTreeGlow()
		end
	end
end

function Bar:RenderFull(groups, steps, recording, unspent)
	local f, tf = self.frame, self.tf
	-- Raster
	local trackWidth = f.Track:GetWidth()
	if not trackWidth or trackWidth < 100 then trackWidth = (tf:GetWidth() or 1200) - TRACK_LEFT - 20 end
	local count = #groups + (recording and 1 or 0)
	local cell = math.floor(trackWidth / math.max(count, 1))
	cell = math.max(18, math.min(cell, 46))
	local icon = math.max(14, math.min(32, cell - 8))
	local smallFont = icon < 24

	local cursor = recording and ns.Recorder.cursor or nil
	local previewUpto = ns.Recorder:IsPreviewing() and ns.Recorder.previewUpto or nil
	local cursorX
	for i, g in ipairs(groups) do
		local slot = self:AcquireSlot(self.slots, f.Track, i)
		slot:ClearAllPoints()
		slot:SetSize(cell, icon + 14)
		slot:SetPoint("TOPLEFT", (i - 1) * cell, 0)
		self:StyleSlot(slot, g, icon, smallFont, unspent, recording)
		-- Symbole hinter der Marke rücken beim Einfügen nach hinten: etwas blasser
		if cursor and g.first >= cursor then
			slot.Icon:SetAlpha(0.55)
			if g.first == cursor then cursorX = (i - 1) * cell end
		end
		-- Vorschau bis zu einem Schritt: spätere Symbole blasser
		if previewUpto and g.first > previewUpto then slot.Icon:SetAlpha(0.35) end
	end
	local mark = self.cursorMark
	if cursorX then
		mark:ClearAllPoints()
		mark:SetPoint("TOP", f.Track, "TOPLEFT", cursorX + 1, 3)
		mark:SetHeight(icon + 6)
		mark:Show()
		mark.Anim:Play()
	else
		mark.Anim:Stop()
		mark:Hide()
	end
	for i = #groups + 1, #self.slots do
		self.slots[i].group = nil
		self.slots[i]:Hide()
	end

	-- Platzhalter für den nächsten Punkt während der Aufnahme
	local p = self.placeholder
	if recording and (#steps < ns.MAX_POINTS or cursor) then
		local x = #groups * cell
		p:ClearAllPoints()
		p:SetPoint("TOPLEFT", x, 0)
		p:SetSize(cell, icon + 14)
		SetScaledAtlas(p.Border, SQUARE.ghost, icon)
		p.Border:ClearAllPoints()
		p.Border:SetPoint("CENTER", p, "TOP", 0, -icon / 2)
		p.Label:SetFontObject(smallFont and "SystemFont_Tiny" or "GameFontNormalSmall")
		p.Label:ClearAllPoints()
		p.Label:SetPoint("TOP", p, "TOP", 0, -icon - 1)
		p.Label:SetText(cursor and "+" or ns.LevelForStep(#steps + 1))
		p:SetAlpha(cursor and 0.6 or 1)
		local hintWidth = trackWidth - x - cell - 8
		p.Hint:ClearAllPoints()
		p.Hint:SetPoint("LEFT", p, "TOPRIGHT", 8, -icon / 2)
		p.Hint:SetWidth(math.max(hintWidth, 1))
		local hint = L.HINT_RECORDING
		if cursor then hint = L.HINT_INSERT:format(ns.LevelForStep(cursor)) end
		if #steps == 0 then hint = L.EMPTY_RECORDING end
		FitText(p.Hint, hintWidth, hint, L.HINT_RECORDING_SHORT)
		p:Show()
		p.Anim:Play()
	else
		p.Anim:Stop()
		p:Hide()
	end

	-- Vorschau: Hinweis hinter dem letzten Symbol
	local mh = f.ModeHint
	if ns.Recorder:IsPreviewing() then
		local x = #groups * cell + 8
		local width = trackWidth - x
		mh:ClearAllPoints()
		mh:SetPoint("LEFT", f.Track, "TOPLEFT", x, -icon / 2)
		FitText(mh, width, L.HINT_PREVIEW, L.HINT_PREVIEW_SHORT)
		mh:Show()
	else
		mh:Hide()
	end

	-- Leerer Zustand
	if #steps == 0 and not recording then
		f.Empty:ClearAllPoints()
		f.Empty:SetPoint("LEFT", f.Track, "LEFT", 0, 0)
		f.Empty:SetWidth(trackWidth)
		f.Empty:SetText(L.EMPTY)
		f.Empty:Show()
	else
		f.Empty:Hide()
	end
end
