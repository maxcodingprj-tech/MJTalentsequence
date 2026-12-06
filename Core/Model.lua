local _, ns = ...
local L = ns.L

-- Liest den Talentbaum aus dem offenen Talentfenster (Forever nutzt C_Traits) und prüft bei der
-- Aufnahme dieselben Regeln wie das Spiel. Alles kommt aus den Baumdaten selbst:
--   * Punkte-Schwellen aus den Bedingungen der Talente (spentAmountRequired),
--   * Voraussetzungen aus den Pfeilen (RequiredForAvailability = alle, SufficientForAvailability = eine),
--   * max. Rang und 51 Punkte gesamt.
-- Zwei Details werden zusätzlich am echten Zustand des Charakters abgelesen (Kalibrierung), statt sie
-- anzunehmen: ob eine Schwelle im eigenen Baum oder über alle Bäume zählt, und ob ein Pfeil die
-- Quelle auf Maximalrang verlangt oder ein Punkt reicht. Ohne Gegenbeweis gilt die Classic-Regel.
local Model = {}
ns.Model = Model

local EDGE = Enum.TraitEdgeType or {}
local EDGE_SUFFICIENT = EDGE.SufficientForAvailability or 2
local EDGE_REQUIRED = EDGE.RequiredForAvailability or 3
local COND_AVAILABLE = Enum.TraitConditionType and Enum.TraitConditionType.Available or 0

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

-- Höchste Punkte-Schwelle aus den Bedingungen eines Talents (0 = keine)
local function GateFromConditions(configID, condIDs, gates)
	local best = 0
	if type(condIDs) ~= "table" then return best end
	for _, condID in ipairs(condIDs) do
		local c = C_Traits.GetConditionInfo(configID, condID)
		local req = c and c.spentAmountRequired
		if type(req) == "number" and req > 0 and (c.isGate or c.type == COND_AVAILABLE) then
			if req > best then best = req end
			gates[#gates + 1] = c
		end
	end
	return best
end

-- Ist die Quelle eines Pfeils erfüllt? (Classic: Maximalrang; per Kalibrierung ggf. ein Punkt)
local function SourceMet(m, src, ranks)
	local sn = m.nodes[src]
	if not sn then return true end   -- Quelle nicht im Fenster: Spiel entscheidet, nicht blockieren
	local r = ranks[src] or 0
	if m.edgeRule == "any" then return r > 0 end
	return r >= sn.maxRanks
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
		configID = configID, treeID = treeID, nodes = {}, groupNames = {},
		gateScope = "group", edgeRule = "max", gateChecks = {},
	}
	if treeID and C_Traits.GetGroupDisplayInfoByTreeID then
		for _, d in ipairs(C_Traits.GetGroupDisplayInfoByTreeID(treeID) or {}) do
			m.groupNames[d.groupID] = d.displayName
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
			local need = math.max(GateFromConditions(configID, info.conditionIDs, gates),
				GateFromConditions(configID, entryConds, gates))
			local n = {
				id = nodeID,
				group = TreeGroup(info.groupIDs),
				groupIDs = info.groupIDs,
				conds = { info.conditionIDs, entryConds },
				maxRanks = info.maxRanks,
				ranks = info.ranksPurchased or 0,
				need = need,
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

	Model.Calibrate(m)
	return m
end

-- Gelernte Punkte pro Baum und gesamt laut Spiel
local function RealSpent(m)
	local spentGroup, spentTotal, ranks = {}, 0, {}
	for id, n in pairs(m.nodes) do
		spentGroup[n.group] = (spentGroup[n.group] or 0) + n.ranks
		spentTotal = spentTotal + n.ranks
		ranks[id] = n.ranks
	end
	return spentGroup, spentTotal, ranks
end

-- Liest die beiden offenen Regel-Details am echten Zustand ab. Nur eindeutige Fälle zählen,
-- und die Abweichung von der Classic-Regel braucht Belege ohne Gegenbeleg.
function Model.Calibrate(m)
	local spentGroup, spentTotal = RealSpent(m)
	local byGroupVotes, byTotalVotes = 0, 0
	for _, gc in ipairs(m.gateChecks) do
		local req, met = gc.cond.spentAmountRequired, gc.cond.isMet
		local byGroup = (spentGroup[gc.node.group] or 0) >= req
		local byTotal = spentTotal >= req
		if byGroup ~= byTotal and type(met) == "boolean" then
			if met == byTotal then byTotalVotes = byTotalVotes + 1 else byGroupVotes = byGroupVotes + 1 end
		end
	end
	m.gateScope = (byTotalVotes > 0 and byGroupVotes == 0) and "total" or "group"

	local anyVotes, maxVotes = 0, 0
	for _, n in pairs(m.nodes) do
		local src = (#n.required + #n.sufficient == 1) and (n.required[1] or n.sufficient[1])
		local sn = src and m.nodes[src]
		if sn and type(n.gameEdgesMet) == "boolean" and sn.ranks > 0 and sn.ranks < sn.maxRanks then
			if n.gameEdgesMet then anyVotes = anyVotes + 1 else maxVotes = maxVotes + 1 end
		end
	end
	m.edgeRule = (anyVotes > 0 and maxVotes == 0) and "any" or "max"
end

-- Vergleicht die Regeln mit dem Spiel für den aktuellen Zustand des Charakters
function Model.Check(m)
	local r = { gateOK = 0, gateAll = 0, edgeOK = 0, edgeAll = 0, bad = {} }
	if not m then return r end
	local spentGroup, spentTotal, ranks = RealSpent(m)
	for _, gc in ipairs(m.gateChecks) do
		if type(gc.cond.isMet) == "boolean" then
			local spent = m.gateScope == "total" and spentTotal or (spentGroup[gc.node.group] or 0)
			r.gateAll = r.gateAll + 1
			if (spent >= gc.cond.spentAmountRequired) == gc.cond.isMet then
				r.gateOK = r.gateOK + 1
			else
				r.bad[gc.node.name] = true
			end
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
	L2("tree group / need", tostring(n.group) .. " / " .. n.need .. " (" .. m.gateScope .. ", edges " .. m.edgeRule .. ")")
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
	if n.need > 0 then
		local spent = m.gateScope == "total" and s.total or (s.groupPts[n.group] or 0)
		if spent < n.need then
			if m.gateScope == "total" then
				return false, L.ERR_GATE_TOTAL:format(n.need), "gate"
			end
			return false, L.ERR_TIER:format(n.need, m.groupNames[n.group] or "?"), "gate"
		end
	end
	local ok, missing = EdgesMet(m, n, s.ranks)
	if not ok then
		local name = m.nodes[missing] and m.nodes[missing].name or "?"
		return false, (m.edgeRule == "any" and L.ERR_PREREQ_ANY or L.ERR_PREREQ):format(name), "prereq"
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
