local _, ns = ...
local L = ns.L

-- Liest den Talentbaum aus dem offenen Talentfenster (Forever nutzt C_Traits) und prüft bei der
-- Aufnahme die Classic-Regeln – ausschließlich gegen die aufgenommenen Punkte, nie gegen das, was der
-- Charakter schon gelernt hat:
--   * Punkte-Schwelle im eigenen Baum, der höchste Wert aus drei unabhängigen Quellen:
--       a) Reihe × 5 (Reihe aus posY bzw. der Bildschirmhöhe; das Raster wird an exakten Spielwerten geeicht),
--       b) exakt aus dem Spiel, solange die Reihe beim Charakter noch zu ist: Restmenge + echte Punkte im Baum,
--       c) gemerkter Wert je Bedingung (accountweit), damit es auch bei schon offenen Reihen stimmt,
--   * Voraussetzungen aus den Pfeilen (RequiredForAvailability = alle, SufficientForAvailability = eine),
--     Quelle jeweils auf Maximalrang,
--   * max. Rang und 51 Punkte gesamt.
-- Wichtig: spentAmountRequired der Spiel-Bedingungen ist die RESTMENGE („Spend %d more points…“) und hängt
-- vom echten Stand ab. Deshalb wird daraus immer erst die Gesamtschwelle berechnet; die Aufnahme selbst zählt
-- danach nur ihre eigenen Punkte.
local Model = {}
ns.Model = Model

local EDGE = Enum.TraitEdgeType or {}
local EDGE_SUFFICIENT = EDGE.SufficientForAvailability or 2
local EDGE_REQUIRED = EDGE.RequiredForAvailability or 3
local COND_AVAILABLE = Enum.TraitConditionType and Enum.TraitConditionType.Available or 0
local POINTS_PER_TIER = 5

local function SpellForNode(configID, info)
	local entryID = (info.activeEntry and info.activeEntry.entryID) or (info.entryIDs and info.entryIDs[1])
	if not entryID then return end
	local entry = C_Traits.GetEntryInfo(configID, entryID)
	if not entry or not entry.definitionID then return end
	local def = C_Traits.GetDefinitionInfo(entry.definitionID)
	if not def then return nil, nil, nil, entry.conditionIDs end
	local spellID = def.spellID
	local icon = def.overrideIcon or (spellID and C_Spell.GetSpellTexture(spellID))
	local name = def.overrideName or (spellID and C_Spell.GetSpellName(spellID))
	return spellID, icon, name, entry.conditionIDs
end

-- Schwellen-Bedingungen eines Talents sammeln (nur zum Gegenprüfen, siehe oben)
local function CollectGates(configID, condIDs, gates)
	if type(condIDs) ~= "table" then return end
	for _, condID in ipairs(condIDs) do
		local c = C_Traits.GetConditionInfo(configID, condID)
		if c and (c.isGate or (c.type == COND_AVAILABLE and c.spentAmountRequired)) then
			gates[#gates + 1] = c
		end
	end
end

-- Ist die Quelle eines Pfeils erfüllt? (Classic: Maximalrang)
local function SourceMet(m, src, ranks)
	local sn = m.nodes[src]
	if not sn then return true end   -- Quelle nicht im Fenster: Spiel entscheidet, nicht blockieren
	return (ranks[src] or 0) >= sn.maxRanks
end

-- Pfeile eines Talents erfüllt? Liefert false + Name der fehlenden Quelle
local function EdgesMet(m, n, ranks)
	for _, src in ipairs(n.required) do
		if not SourceMet(m, src, ranks) then return false, src end
	end
	if #n.sufficient > 0 then
		for _, src in ipairs(n.sufficient) do
			if SourceMet(m, src, ranks) then return true end
		end
		return false, n.sufficient[1]
	end
	return true
end

function Model.Build(tf)
	local configID = tf.GetConfigID and tf:GetConfigID()
	if not configID then return nil end
	local treeID = tf.GetTalentTreeID and tf:GetTalentTreeID()

	local m = {
		configID = configID, treeID = treeID, nodes = {}, groupNames = {}, groupOrder = {},
		gateChecks = {},
	}
	if treeID and C_Traits.GetGroupDisplayInfoByTreeID then
		for _, d in ipairs(C_Traits.GetGroupDisplayInfoByTreeID(treeID) or {}) do
			m.groupNames[d.groupID] = d.displayName
			m.groupOrder[#m.groupOrder + 1] = d.groupID
		end
	end

	-- Baum eines Talents: die Gruppe, die als Baum-Überschrift angezeigt wird
	local function TreeGroup(groupIDs)
		if type(groupIDs) ~= "table" then return 0 end
		for _, g in ipairs(groupIDs) do
			if m.groupNames[g] then return g end
		end
		return groupIDs[1] or 0
	end

	for btn in tf:EnumerateAllTalentButtons() do
		local nodeID = btn.GetNodeID and btn:GetNodeID()
		local info = nodeID and C_Traits.GetNodeInfo(configID, nodeID)
		if info and info.ID and info.ID ~= 0 and (info.maxRanks or 0) > 0 and info.isVisible ~= false then
			local spellID, icon, name, entryConds = SpellForNode(configID, info)
			local gates = {}
			CollectGates(configID, info.conditionIDs, gates)
			CollectGates(configID, entryConds, gates)
			local n = {
				id = nodeID,
				group = TreeGroup(info.groupIDs),
				groupIDs = info.groupIDs,
				conds = { info.conditionIDs, entryConds },
				maxRanks = info.maxRanks,
				ranks = info.ranksPurchased or 0,
				posY = type(info.posY) == "number" and info.posY or nil,
				posX = type(info.posX) == "number" and info.posX or nil,
				screenTop = btn.GetTop and btn:GetTop() or nil,
				screenLeft = btn.GetLeft and btn:GetLeft() or nil,
				shown = not btn.IsShown or btn:IsShown(),
				need = 0,
				spellID = spellID,
				icon = icon or 134400,
				name = name or "?",
				required = {},     -- alle müssen erfüllt sein
				sufficient = {},   -- eine muss erfüllt sein
				edges = {},
				-- Zustand laut Spiel (für Kalibrierung, Prüfung und das Leuchten)
				canPurchase = info.canPurchaseRank,
				gameEdgesMet = info.meetsEdgeRequirements,
			}
			for _, e in ipairs(info.visibleEdges or {}) do
				if e.targetNode and (e.type == EDGE_REQUIRED or e.type == EDGE_SUFFICIENT) then
					n.edges[#n.edges + 1] = e
				end
			end
			m.nodes[nodeID] = n
			for _, c in ipairs(gates) do m.gateChecks[#m.gateChecks + 1] = { node = n, cond = c } end
		end
	end

	-- Voraussetzungen (Pfeil Quelle -> Ziel)
	for id, n in pairs(m.nodes) do
		for _, e in ipairs(n.edges) do
			local t = m.nodes[e.targetNode]
			if t then
				local list = e.type == EDGE_SUFFICIENT and t.sufficient or t.required
				list[#list + 1] = id
			end
		end
	end
	for _, n in pairs(m.nodes) do
		table.sort(n.required)
		table.sort(n.sufficient)
	end

	Model.AssignTiers(m)
	return m
end

-- Position jedes Talents für die Reihen: posY aus den Baumdaten (sauberes Raster), sonst die Bildschirmhöhe der
-- sichtbaren Buttons. Beides wird nie gemischt (verschiedene Maßstäbe). Größer = weiter unten.
local function PickRowY(m)
	local withPosY, withScreen = 0, 0
	for _, n in pairs(m.nodes) do
		if n.posY then withPosY = withPosY + 1 end
		if n.shown and type(n.screenTop) == "number" then withScreen = withScreen + 1 end
	end
	m.rowSource = (withPosY >= 2 and "posY") or (withScreen >= 2 and "screen") or "none"
	for _, n in pairs(m.nodes) do
		if m.rowSource == "posY" then
			n.rowY = n.posY
		elseif m.rowSource == "screen" then
			n.rowY = (n.shown and type(n.screenTop) == "number") and -n.screenTop or nil
		else
			n.rowY = nil
		end
	end
end

-- Raster (oberste Reihe + Reihenabstand) an exakten Schwellen aus dem Spiel eichen: zwei Talente mit
-- verschiedener bekannter Schwelle genügen. Gilt nur, wenn alle bekannten Werte dazu passen.
local function GridFromKnown(m, known)
	local lo, hi
	for _, k in ipairs(known) do
		if not lo or k.need < lo.need then lo = k end
		if not hi or k.need > hi.need then hi = k end
	end
	if not lo or hi.need == lo.need then return end
	local gap = (hi.y - lo.y) / ((hi.need - lo.need) / POINTS_PER_TIER)
	if not (gap > 0) then return end
	local top = lo.y - (lo.need / POINTS_PER_TIER) * gap
	local agree = 0
	for _, k in ipairs(known) do
		if math.floor((k.y - top) / gap + 0.5) * POINTS_PER_TIER == k.need then agree = agree + 1 end
	end
	if agree < #known then return end
	return top, gap
end

-- Rückfall ohne exakte Werte: Raster aus den Positionen. Reihenabstand = kleinster Abstand, der mindestens
-- halb so groß ist wie der typische (Median) – so stören weder Rundungsreste noch einzelne Ausreißer.
local function GridFromPositions(m)
	local ys = {}
	for _, n in pairs(m.nodes) do
		if n.rowY then ys[#ys + 1] = math.floor(n.rowY * 2 + 0.5) / 2 end
	end
	table.sort(ys)
	local diffs = {}
	for i = 2, #ys do
		local d = ys[i] - ys[i - 1]
		if d >= 1 then diffs[#diffs + 1] = d end
	end
	if #diffs == 0 then return end
	table.sort(diffs)
	local median = diffs[math.floor((#diffs + 1) / 2)]
	local gap
	for _, d in ipairs(diffs) do
		if d >= median * 0.5 then gap = d break end
	end
	-- oberste Reihe: die oberste Position, die mindestens zwei Talente teilen (einzelne Ausreißer zählen nicht)
	local counts = {}
	for _, y in ipairs(ys) do
		local key = math.floor(y / (gap * 0.25) + 0.5)
		counts[key] = (counts[key] or 0) + 1
	end
	local top
	for _, y in ipairs(ys) do
		if counts[math.floor(y / (gap * 0.25) + 0.5)] >= 2 then top = y break end
	end
	return top or ys[1], gap
end

function Model.AssignTiers(m)
	PickRowY(m)
	local spentGroup = Model.RealSpent(m)
	local cache = ns.db and ns.db.gateCache
	for _, gc in ipairs(m.gateChecks) do
		local c, n = gc.cond, gc.node
		local rest = c.spentAmountRequired
		-- Reihe beim Charakter noch zu: Gesamtschwelle = Restmenge + echte Punkte im Baum (nur glatte 5er,
		-- sonst passt etwas nicht zusammen und der Wert wird ignoriert)
		if c.isMet == false and type(rest) == "number" and rest > 0 then
			local exact = rest + (spentGroup[n.group] or 0)
			if exact % POINTS_PER_TIER == 0 then
				n.needGame = math.max(n.needGame or 0, exact)
				if cache and c.condID then cache[c.condID] = exact end
			end
		end
		local known = cache and c.condID and cache[c.condID]
		if type(known) == "number" then n.needCache = math.max(n.needCache or 0, known) end
	end

	-- Raster eichen: exakte Werte aus dem Spiel (oder gemerkte) samt Position
	local known = {}
	for _, n in pairs(m.nodes) do
		local exact = n.needGame or n.needCache
		if exact and n.rowY then known[#known + 1] = { y = n.rowY, need = exact } end
	end
	local top, gap = GridFromKnown(m, known)
	m.gridSource = top and "game" or nil
	if not top then
		top, gap = GridFromPositions(m)
		m.gridSource = top and "positions" or "none"
	end
	for _, n in pairs(m.nodes) do
		n.tier = (top and gap and n.rowY) and math.max(0, math.floor((n.rowY - top) / gap + 0.5)) or nil
		n.needRow = (n.tier or 0) * POINTS_PER_TIER
		n.need = math.max(n.needRow, n.needGame or 0, n.needCache or 0)
	end
end



-- Gelernte Punkte pro Baum und gesamt laut Spiel
function Model.RealSpent(m)
	local spentGroup, spentTotal, ranks = {}, 0, {}
	for id, n in pairs(m.nodes) do
		spentGroup[n.group] = (spentGroup[n.group] or 0) + n.ranks
		spentTotal = spentTotal + n.ranks
		ranks[id] = n.ranks
	end
	return spentGroup, spentTotal, ranks
end

-- Vergleicht die Regeln mit dem Spiel für den aktuellen Zustand des Charakters
function Model.Check(m)
	local r = { gateOK = 0, gateAll = 0, edgeOK = 0, edgeAll = 0, bad = {} }
	if not m then return r end
	local spentGroup, _, ranks = Model.RealSpent(m)
	-- Schwelle: erfüllt laut Spiel <=> genug Punkte im Baum; noch offen -> Restmenge muss genau passen
	for _, gc in ipairs(m.gateChecks) do
		local c, n = gc.cond, gc.node
		if type(c.isMet) == "boolean" then
			local spent = spentGroup[n.group] or 0
			local ok = (spent >= n.need) == c.isMet
			if ok and not c.isMet and type(c.spentAmountRequired) == "number" then
				ok = spent + c.spentAmountRequired == n.need
			end
			r.gateAll = r.gateAll + 1
			if ok then r.gateOK = r.gateOK + 1 else r.bad[n.name] = true end
		end
	end
	for _, n in pairs(m.nodes) do
		if #n.required + #n.sufficient > 0 and type(n.gameEdgesMet) == "boolean" then
			r.edgeAll = r.edgeAll + 1
			if (EdgesMet(m, n, ranks)) == n.gameEdgesMet then
				r.edgeOK = r.edgeOK + 1
			else
				r.bad[n.name] = true
			end
		end
	end
	return r
end

-- Rohdaten eines Talents für den Tooltip (Alt gedrückt halten), um Abweichungen zum Spiel zu finden
function Model.AddDebugLines(m, nodeID, tooltip, s)
	local n = m and m.nodes[nodeID]
	if not n then return end
	local function L2(a, b) tooltip:AddDoubleLine(a, b, 0.6, 0.8, 1, 1, 1, 1) end
	tooltip:AddLine(" ")
	L2("nodeID", nodeID)
	L2("groupIDs", table.concat(n.groupIDs or {}, ", "))
	L2("tree / tier / need", tostring(n.group) .. " / " .. tostring(n.tier) .. " / " .. n.need)
	L2("need row / game / saved", n.needRow .. " / " .. tostring(n.needGame) .. " / " .. tostring(n.needCache))
	L2("row " .. m.rowSource .. " / grid " .. tostring(m.gridSource), ("%s (top %s, posY %s)"):format(tostring(n.rowY), tostring(n.screenTop), tostring(n.posY)))
	L2("recorded in group / total", (s.groupPts[n.group] or 0) .. " / " .. s.total)
	L2("req / suff", table.concat(n.required, ",") .. " / " .. table.concat(n.sufficient, ","))
	L2("game: canPurchase / edgesMet", tostring(n.canPurchase) .. " / " .. tostring(n.gameEdgesMet))
	for k, list in ipairs(n.conds) do
		for _, condID in ipairs(list or {}) do
			local c = C_Traits.GetConditionInfo(m.configID, condID)
			if c then
				L2((k == 1 and "node" or "entry") .. " cond " .. condID,
					("t%s gate%s suff%s met%s spent%s cur%s lvl%s"):format(tostring(c.type), tostring(c.isGate and 1 or 0),
						tostring(c.isSufficient and 1 or 0), tostring(c.isMet and 1 or 0), tostring(c.spentAmountRequired),
						tostring(c.traitCurrencyID), tostring(c.playerLevel)))
			end
		end
	end
end

-- Freie Talentpunkte laut Spiel (inkl. noch nicht übernommener Änderungen)
function Model.UnspentPoints(m)
	if not m or not m.treeID or not C_Traits.GetTreeCurrencyInfo then return 0 end
	local info = C_Traits.GetTreeCurrencyInfo(m.configID, m.treeID, false)
	local q = info and info[1] and info[1].quantity
	return type(q) == "number" and q or 0
end

-- Virtueller Zustand nach den ersten `upto` Schritten
function Model.Simulate(m, steps, upto)
	local s = { ranks = {}, groupPts = {}, total = 0 }
	for i = 1, math.min(upto or #steps, #steps) do
		Model.Apply(m, s, steps[i].node)
	end
	return s
end

function Model.Apply(m, s, nodeID)
	local n = m and m.nodes[nodeID]
	local g = n and n.group or 0
	s.ranks[nodeID] = (s.ranks[nodeID] or 0) + 1
	s.groupPts[g] = (s.groupPts[g] or 0) + 1
	s.total = s.total + 1
end

-- Darf der nächste Punkt in dieses Talent? Liefert ok, Fehlertext, Grund
-- Grund: "unknown" | "full" | "maxed" | "gate" | "prereq"
function Model.CanAdd(m, s, nodeID)
	local n = m and m.nodes[nodeID]
	if not n then return false, L.ERR_UNKNOWN_NODE, "unknown" end
	if s.total >= ns.MAX_POINTS then
		return false, L.ERR_FULL:format(ns.MAX_POINTS), "full"
	end
	if (s.ranks[nodeID] or 0) >= n.maxRanks then
		return false, L.ERR_MAXED:format(n.name), "maxed"
	end
	if n.need > 0 and (s.groupPts[n.group] or 0) < n.need then
		return false, L.ERR_TIER:format(n.need, m.groupNames[n.group] or "?"), "gate"
	end
	local ok, missing = EdgesMet(m, n, s.ranks)
	if not ok then
		local name = m.nodes[missing] and m.nodes[missing].name or "?"
		return false, L.ERR_PREREQ:format(name), "prereq"
	end
	return true
end

-- Prüft eine gespeicherte Reihenfolge Schritt für Schritt gegen den aktuellen Baum (z. B. nach einem
-- Patch). Liefert bad[i] = Fehlertext für jeden Schritt, der an seiner Stelle nicht möglich ist.
function Model.Validate(m, steps)
	local bad = {}
	if not m then return bad end
	local s = { ranks = {}, groupPts = {}, total = 0 }
	for i, step in ipairs(steps) do
		local ok, err = Model.CanAdd(m, s, step.node)
		if not ok then bad[i] = err end
		Model.Apply(m, s, step.node)
	end
	return bad
end

-- Welche Schritte hat der Charakter schon gelernt? Liefert done[i] und den Index des nächsten Schritts.
-- Schritte mit Talenten, die es im Baum nicht mehr gibt, werden übersprungen.
function Model.Progress(m, steps)
	local done, used, nextIndex = {}, {}, nil
	for i, step in ipairs(steps) do
		local n = m and m.nodes[step.node]
		used[step.node] = (used[step.node] or 0) + 1
		done[i] = n ~= nil and used[step.node] <= n.ranks
		if not done[i] and not nextIndex and n then nextIndex = i end
	end
	return done, nextIndex
end

---------------------------------------------------------------- Bearbeiten
-- Einfügen an Position pos (der neue Schritt wird Schritt pos). Einfügen fügt nur Punkte vor späteren Schritten
-- hinzu; die bleiben also gültig, solange Gesamtzahl und Maximalrang passen.
function Model.CanInsert(m, steps, pos, nodeID)
	local n = m and m.nodes[nodeID]
	if not n then return false, L.ERR_UNKNOWN_NODE, "unknown" end
	if #steps >= ns.MAX_POINTS then
		return false, L.ERR_FULL:format(ns.MAX_POINTS), "full"
	end
	local total = 0
	for _, st in ipairs(steps) do
		if st.node == nodeID then total = total + 1 end
	end
	if total >= n.maxRanks then
		return false, L.ERR_MAXED:format(n.name), "maxed"
	end
	return Model.CanAdd(m, Model.Simulate(m, steps, pos - 1), nodeID)
end

-- Schritt i entfernen: verboten, wenn dadurch ein späterer, bisher gültiger Schritt unmöglich würde
function Model.CanRemove(m, steps, i)
	if not steps[i] then return false end
	local before = Model.Validate(m, steps)
	local rest = {}
	for k, st in ipairs(steps) do
		if k ~= i then rest[#rest + 1] = st end
	end
	local after = Model.Validate(m, rest)
	for j = i, #rest do
		if after[j] and not before[j + 1] then
			return false, L.ERR_REMOVE_BREAKS:format(ns.LevelForStep(j + 1), after[j])
		end
	end
	return true
end

---------------------------------------------------------------- Abgleich mit der echten Skillung
-- Sequenz an die echte Skillung anpassen, ohne ihre Reihenfolge umzuwerfen: Vorne stehen alle Punkte, die der
-- Charakter schon hat – in der Reihenfolge der Sequenz, Punkte, die die Sequenz gar nicht enthält, dort, wo die
-- Regeln sie zuerst erlauben. Dahinter folgt der Rest der Sequenz unverändert („Lücken füllen“). Mehr als 51 Punkte:
-- die letzten fallen weg. Rückgabe: neue Schritte + Info { changed, early, extra, dropped } oder nil, wenn die
-- Sequenz unbekannte Talente enthält oder die echte Skillung sich nach unseren Regeln nicht ordnen lässt.
function Model.Adjust(m, steps)
	if not m then return nil end
	local planned = {}
	for _, st in ipairs(steps) do
		if not m.nodes[st.node] then return nil end
		planned[st.node] = (planned[st.node] or 0) + 1
	end

	-- Schon gelernte Punkte der Sequenz (Reihenfolge der Sequenz) und der Rest
	local list, rest, used = {}, {}, {}
	for i, st in ipairs(steps) do
		used[st.node] = (used[st.node] or 0) + 1
		if used[st.node] <= m.nodes[st.node].ranks then
			list[#list + 1] = { node = st.node, spell = st.spell, from = i }
		else
			rest[#rest + 1] = st
		end
	end
	local learnedInSeq = #list
	local early = 0
	for _, c in ipairs(list) do
		if c.from > learnedInSeq then early = early + 1 end
	end

	-- Punkte, die die Sequenz nicht (oder nicht so oft) enthält: nach Baum, Reihe, Spalte
	local order = {}
	for k, g in ipairs(m.groupOrder) do order[g] = k end
	local extras = {}
	for id, n in pairs(m.nodes) do
		for _ = 1, (n.ranks or 0) - (planned[id] or 0) do
			extras[#extras + 1] = { node = id, spell = n.spellID, n = n }
		end
	end
	table.sort(extras, function(a, b)
		local ga, gb = order[a.n.group] or 99, order[b.n.group] or 99
		if ga ~= gb then return ga < gb end
		if a.n.need ~= b.n.need then return a.n.need < b.n.need end
		local xa, xb = a.n.posX or 0, b.n.posX or 0
		if xa ~= xb then return xa < xb end
		return a.node < b.node
	end)
	for _, e in ipairs(extras) do list[#list + 1] = e end

	-- Immer den frühesten Punkt nehmen, den die Regeln schon erlauben (die echte Skillung ist gültig, also geht das auf)
	local s = { ranks = {}, groupPts = {}, total = 0 }
	local out = {}
	while #list > 0 do
		local pick
		for k, c in ipairs(list) do
			if Model.CanAdd(m, s, c.node) then pick = k break end
		end
		if not pick then return nil end
		local c = table.remove(list, pick)
		Model.Apply(m, s, c.node)
		out[#out + 1] = { node = c.node, spell = c.spell }
	end

	-- Rest der Sequenz in unveränderter Reihenfolge
	local dropped = 0
	for _, st in ipairs(rest) do
		if #out >= ns.MAX_POINTS then
			dropped = dropped + 1
		else
			out[#out + 1] = { node = st.node, spell = st.spell }
		end
	end

	local changed = #out ~= #steps
	for i = 1, #out do
		if changed then break end
		if out[i].node ~= steps[i].node then changed = true end
	end
	return out, { changed = changed, early = early, extra = #extras, dropped = dropped }
end


---------------------------------------------------------------- Import (Wowhead-Talentrechner)
-- Link: …/talent-calc/<klasse>/<präfix><ränge baum1>-<baum2>-<baum3>[_…]/<reihenfolge>
--   Ränge: je Talent eine Ziffer, Talente pro Baum nach Reihe, dann Spalte durchnummeriert.
--   Reihenfolge: Ziffer = Baum wechseln (0, 1, 2); Buchstabe = Talent (Alphabet unten, ohne leicht
--   verwechselbare Zeichen); klein = 1 Punkt, groß = bis zum Endrang des Talents auffüllen.
-- Format wie im MIT-lizenzierten Addon „Talent Sequence“ dokumentiert, am Forever-Rechner geprüft.
local WOWHEAD_ALPHABET = "abcdefghjkmnpqrstvwzxy"

function Model.ParseWowhead(text)
	if type(text) ~= "string" then return nil, L.IMPORT_INVALID end
	text = text:gsub("%s", "")
	local class, rest = text:match("talent%-calc/(%a+)/([^%?#]+)")
	if not class then return nil, L.IMPORT_INVALID end
	local build, order = rest:match("^([^/]+)/([^/]*)")
	build = build or rest
	if order == "" then order = nil end   -- ohne Reihenfolge: wird beim Import erzeugt (Model.GenerateOrder)
	build = build:gsub("_.*$", "")            -- Zusätze wie „_t0“
	build = build:gsub("^%a+", "")            -- Präfix vor den Ziffern (Forever-Rechner)
	local ranks = {}
	for part in (build .. "-"):gmatch("([^%-]*)%-") do ranks[#ranks + 1] = part end
	if #ranks == 0 or #ranks > 3 or not build:match("^[%d%-]*$") then return nil, L.IMPORT_INVALID end
	if order and not order:match("^[%w]+$") then return nil, L.IMPORT_INVALID end
	if not build:match("[1-9]") then return nil, L.IMPORT_INVALID end
	return { class = class:lower(), ranks = ranks, order = order }
end

-- Talente eines Baums in Wowhead-Reihenfolge (Reihe, dann Spalte)
local function TreeLists(m)
	local order = {}
	if #m.groupOrder > 0 then
		for _, g in ipairs(m.groupOrder) do order[#order + 1] = g end
	else
		-- ohne Baum-Überschriften: Bäume von links nach rechts
		local minX = {}
		for _, n in pairs(m.nodes) do
			local x = n.posX or n.screenLeft
			if x and (not minX[n.group] or x < minX[n.group]) then minX[n.group] = x end
		end
		for g in pairs(minX) do order[#order + 1] = g end
		table.sort(order, function(a, b) return minX[a] < minX[b] end)
	end
	local lists = {}
	for t, g in ipairs(order) do
		local list = {}
		for _, n in pairs(m.nodes) do
			if n.group == g and n.shown and n.tier then list[#list + 1] = n end
		end
		local useScreen = m.rowSource == "screen"
		table.sort(list, function(a, b)
			if a.tier ~= b.tier then return a.tier < b.tier end
			local ax = useScreen and a.screenLeft or a.posX or a.screenLeft or 0
			local bx = useScreen and b.screenLeft or b.posX or b.screenLeft or 0
			if ax ~= bx then return ax < bx end
			return a.id < b.id
		end)
		lists[t] = list
	end
	return lists
end

-- Wandelt einen gelesenen Link in Schritte um. Jede Unstimmigkeit (Ränge passen nicht zum Baum,
-- Reihenfolge widerspricht den Endrängen, Regeln verletzt) bricht ab, statt etwas Falsches zu speichern.
-- Endränge aus dem Link: final[nodeID] = Rang, points[Baum-Index] = Punkte; nil + Fehler bei Unstimmigkeit
function Model.WowheadRanks(m, parsed)
	if not m then return nil, L.ERR_NOT_OPEN end
	local lists = TreeLists(m)
	local final, points, total = {}, {}, 0
	for t, digits in ipairs(parsed.ranks) do
		local list = lists[t]
		if #digits > 0 and (not list or #digits > #list) then return nil, L.IMPORT_MISMATCH end
		for i = 1, #digits do
			local r = tonumber(digits:sub(i, i))
			if r > 0 then
				local n = list[i]
				if r > n.maxRanks then return nil, L.IMPORT_MISMATCH end
				final[n.id] = r
				points[t] = (points[t] or 0) + r
				total = total + r
			end
		end
	end
	if total == 0 or total > ns.MAX_POINTS then return nil, L.IMPORT_MISMATCH end
	return final, points, lists
end

-- Reihenfolge erzeugen, wenn der Link keine enthält („Faustregel“): Bäume nacheinander, zuerst der gewählte, dann
-- die übrigen nach Punkten. Im Baum bei jedem Punkt das erste, was die Regeln erlauben, in dieser Rangfolge:
-- 1. Talente mit nur einem Punkt (meist Fähigkeiten/Capstones) – sobald sie frei sind,
-- 2. Talente, die eine Voraussetzung hatten (jetzt freigeschaltet),
-- 3. Voraussetzungen für noch offene Talente (damit diese früher frei werden),
-- 4. angefangene Talente fertig machen,
-- 5. sonst von oben nach unten, links nach rechts.
-- Da die Endränge gültig sind und Punkte nie etwas sperren, geht das immer auf.
function Model.GenerateOrder(m, final, lists, firstTree)
	local trees = {}
	for t in ipairs(lists) do trees[#trees + 1] = t end
	local pts = {}
	for t, list in ipairs(lists) do
		pts[t] = 0
		for _, n in ipairs(list) do pts[t] = pts[t] + (final[n.id] or 0) end
	end
	table.sort(trees, function(a, b)
		if a == firstTree or b == firstTree then return a == firstTree end
		if pts[a] ~= pts[b] then return pts[a] > pts[b] end
		return a < b
	end)

	local s = { ranks = {}, groupPts = {}, total = 0 }
	local steps = {}
	local function Unlocks(n)
		for _, e in ipairs(n.edges) do
			local t = m.nodes[e.targetNode]
			if t and (final[t.id] or 0) > (s.ranks[t.id] or 0) then return true end
		end
		return false
	end
	local function Class(n)
		if final[n.id] == 1 then return 1 end
		if #n.required > 0 or #n.sufficient > 0 then return 2 end
		if Unlocks(n) then return 3 end
		if (s.ranks[n.id] or 0) > 0 then return 4 end
		return 5
	end
	for _, t in ipairs(trees) do
		local list = lists[t]
		while true do
			local best, bestKey
			for pos, n in ipairs(list) do
				if (final[n.id] or 0) > (s.ranks[n.id] or 0) and Model.CanAdd(m, s, n.id) then
					local key = Class(n) * 1000 + pos   -- pos: Reihe, dann Spalte (TreeLists)
					if not bestKey or key < bestKey then best, bestKey = n, key end
				end
			end
			if not best then break end
			Model.Apply(m, s, best.id)
			steps[#steps + 1] = { node = best.id, spell = best.spellID }
		end
		for _, n in ipairs(list) do
			if (final[n.id] or 0) ~= (s.ranks[n.id] or 0) then return nil, L.IMPORT_MISMATCH end
		end
	end
	return steps
end

function Model.ImportWowhead(m, parsed, firstTree)
	local final, points, lists = Model.WowheadRanks(m, parsed)
	if not final then return nil, points end
	if not parsed.order then
		local steps, err = Model.GenerateOrder(m, final, lists, firstTree)
		if not steps then return nil, err end
		local bad = Model.Validate(m, steps)
		for i = 1, #steps do
			if bad[i] then return nil, L.IMPORT_RULES:format(ns.LevelForStep(i), bad[i]) end
		end
		return steps
	end
	local steps, count, tab = {}, {}, nil
	for ch in parsed.order:gmatch(".") do
		if ch:match("%d") then
			tab = tonumber(ch) + 1
		else
			local idx = WOWHEAD_ALPHABET:find(ch:lower(), 1, true)
			local n = tab and idx and lists[tab] and lists[tab][idx]
			if not n then return nil, L.IMPORT_MISMATCH end
			local times = 1
			if ch:match("%u") then times = (final[n.id] or 0) - (count[n.id] or 0) end
			if times < 1 then return nil, L.IMPORT_MISMATCH end
			for _ = 1, times do
				count[n.id] = (count[n.id] or 0) + 1
				steps[#steps + 1] = { node = n.id, spell = n.spellID }
			end
		end
	end
	if #steps == 0 or #steps > ns.MAX_POINTS then return nil, L.IMPORT_MISMATCH end
	for id, r in pairs(final) do
		if count[id] ~= r then return nil, L.IMPORT_MISMATCH end
	end
	for id, c in pairs(count) do
		if final[id] ~= c then return nil, L.IMPORT_MISMATCH end
	end
	local bad = Model.Validate(m, steps)
	for i = 1, #steps do
		if bad[i] then return nil, L.IMPORT_RULES:format(ns.LevelForStep(i), bad[i]) end
	end
	return steps
end

---------------------------------------------------------------- Import (Icy-Veins-Talentrechner)
-- Link: …/wow-forever/<klasse>-talent-calculator#tc-<ein Zeichen je Punkt, in Vergabe-Reihenfolge>[~<version>]
-- Zuordnung Zeichen -> Talent über ns.ICY_VEINS (Core/IcyVeinsData.lua). Ohne Klasse im Link gilt die eigene.
function Model.ParseIcyVeins(text)
	if type(text) ~= "string" then return nil end
	text = text:gsub("%s", "")
	local code = text:match("#tc%-([%w]+)") or text:match("^tc%-([%w]+)")
	if not code then return nil end
	local class = text:match("(%a+)%-talent%-calculator")
	return { class = class and class:lower() or nil, order = code }
end

function Model.ImportIcyVeins(m, parsed, class)
	if not m then return nil, L.ERR_NOT_OPEN end
	local map = ns.ICY_VEINS and ns.ICY_VEINS[class]
	if not map then return nil, L.IMPORT_MISMATCH end
	if #parsed.order > ns.MAX_POINTS then return nil, L.IMPORT_MISMATCH end
	local steps, count = {}, {}
	for ch in parsed.order:gmatch(".") do
		local id = map[ch]
		if not id then return nil, L.IMPORT_UNKNOWN_TALENT end
		local n = m.nodes[id]
		if not n then return nil, L.IMPORT_MISMATCH end
		count[id] = (count[id] or 0) + 1
		if count[id] > n.maxRanks then return nil, L.IMPORT_MISMATCH end
		steps[#steps + 1] = { node = id, spell = n.spellID }
	end
	local bad = Model.Validate(m, steps)
	for i = 1, #steps do
		if bad[i] then return nil, L.IMPORT_RULES:format(ns.LevelForStep(i), bad[i]) end
	end
	return steps
end
