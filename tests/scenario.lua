local function check(cond, msg) if not cond then error("FAIL: " .. msg, 2) end log("ok", msg) end
local function lastErr() for i = #LOG, 1, -1 do if LOG[i]:match("^ERR") then return LOG[i] end end end
local function lastChat() for i = #LOG, 1, -1 do if LOG[i]:match("^CHAT") then return LOG[i] end end end
-- Untermenü einer Sequenz im Menü: Eintrag „<Name>  (n/51)…“, darin label
function seqItem(name, label)
	for _, t in ipairs(MENU_ORDER) do
		if t:sub(1, #name + 3) == name .. "  (" then return MENU[t].children[label] end
	end
end

-- Vorgänger MJTalentPath war noch installiert (Migrations-Stub lädt seine Daten)
MJTalentPathDB = { tooltips = true, minimal = false }
MJTalentPathCharDB = { version = 1, specs = { [1] = { steps = { { node = 101, spell = 10100 }, { node = "kaputt" } } } } }

FireEvent("ADDON_LOADED", "MJTalentSequence")
FireEvent("PLAYER_LOGIN")
local ns = NS
check(MJTalentSequenceDB.tooltips == true and MJTalentSequenceDB.minimal == false, "DB mit Defaults initialisiert")
check(#ns:GetSteps(1) == 1 and ns:GetSteps(1)[1].node == 101, "Reihenfolge aus MJTalentPath übernommen, kaputter Schritt verworfen")
check(MJTalentSequenceCharDB.legacyImported, "Übernahme nur einmal")
check(lastChat() and lastChat():match("taken over"), "Hinweis zur Übernahme im Chat")
check(SETTINGS_REG and SETTINGS_REG.minimal and SETTINGS_REG.tooltips and CATEGORY_NAME == "MJ Talent Sequence", "Einstellungen beim Login registriert")
wipe(ns:GetSteps(1))

-- Slash und AddOn-Menü öffnen die Einstellungen, bevor das Talentfenster je geladen war
SlashCmdList.MJTALENTSEQUENCE("")
check(LOG[#LOG] == "OPEN_SETTINGS 42", "/mjts öffnet Einstellungen")
MJTalentSequence_OnAddonCompartmentClick()
check(LOG[#LOG] == "OPEN_SETTINGS 42", "AddOn-Menü öffnet Einstellungen")
SlashCmdList.MJTALENTSEQUENCE("check")
check(lastChat():match("Open the talent window"), "/mjts check ohne Talentfenster gibt Hinweis")

LoadPlayerSpells()
check(ns.bar and MJTalentSequenceBar and MJTalentSequenceSide, "Leiste am Talentfenster angelegt")
local tf = PlayerSpellsFrame.TalentsFrame
local Rec = ns.Recorder
Rec:Start()
check(not Rec:IsRecording() and lastErr():match("Open the talent window"), "Aufnahme bei geschlossenem Fenster abgelehnt")

tf:Show(); Flush()
check(MJTalentSequenceBar:IsShown(), "Leiste sichtbar")
check(MJTalentSequenceBar.Empty:IsShown(), "Leerer Zustand zeigt Hinweis")

local function click(id) Rec:Add(id) end
local function state(id) local o = FIND_OVERLAY(id); return o and o.state, o end

-- Aufnahme
MJTalentSequenceBar.RecordButton:GetScript("OnClick")(MJTalentSequenceBar.RecordButton, "LeftButton")
check(Rec:IsRecording(), "Aufnahme läuft")
check(MJTalentSequenceBar.RecTint:IsShown(), "Rote Tönung während Aufnahme")

-- Darstellung im Baum: gesperrt = ausgegraut, wählbar = grün
local st, o = state(103)
check(st == "locked" and o.Icon._desat and o.Dim:IsShown() and o.Dim._alpha == 0.7 and o.Border._atlas == "talents-node-square-locked",
	"Reihe 2 ohne Punkte: ausgegraut mit Schloss-Rahmen (" .. tostring(st) .. ")")
st, o = state(101)
check(st == "selectable" and not o.Icon._desat and not o.Dim:IsShown() and o.Border._atlas == "talents-node-square-green" and o.Spend:GetText() == "0",
	"Reihe 1: wählbar, farbig, grüne 0")
check(state(114) == "locked", "114 vor 5 Punkten durch Schwelle gesperrt")
check(tf.buttons[101].SpendText._alpha == 0 and tf.buttons[101].Glow._alpha == 0 and tf.gates[1]._alpha == 0,
	"Echte Rangzahl, Leuchten und Schwellen-Kästchen während der Aufnahme ausgeblendet")

click(103)
check(lastErr() and lastErr():match("5 points in Assassination"), "Reihe 2 braucht 5 Punkte")
check(#ns:GetSteps(1) == 0, "nichts eingetragen")
for _ = 1, 5 do click(101) end
st, o = state(101)
check(st == "maxed" and o.Border._atlas == "talents-node-square-yellow" and o.Spend:GetText() == "5", "101 voll: gelb, 5")
check(state(103) == "selectable", "Reihe 2 nach 5 Punkten wählbar")
st, o = state(114)
check(st == "disabled" and o.Icon._desat and o.Dim._alpha == 0.25 and o.Border._atlas == "talents-node-square-gray",
	"114: Schwelle erfüllt, aber Voraussetzung fehlt -> grau")
click(101)
check(lastErr():match("max rank"), "Maximalrang greift")
click(114)
check(lastErr():match("Requires Spell11300 at max rank"), "Voraussetzung 113 fehlt")
click(104); click(104)
check(state(104) == "selectable" and FIND_OVERLAY(104).Spend:GetText() == "2", "104 teilweise: wählbar, 2")
click(104)
check(#ns:GetSteps(1) == 8, "8 Schritte")
check(state(105) == "locked", "Reihe 3 bei 8 Punkten gesperrt")
click(105)
check(lastErr():match("10 points"), "Reihe 3 braucht 10")
click(102); click(102)
check(state(105) == "selectable", "Reihe 3 bei 10 Punkten wählbar")
click(107)
check(lastErr():match("20 points"), "Reihe 5 braucht 20")
Rec:Undo()
check(#ns:GetSteps(1) == 9, "Undo entfernt letzten Schritt")
check(state(105) == "locked", "Nach Undo Reihe 3 wieder gesperrt")
check(state(201) == "selectable" and state(203) == "locked", "Andere Bäume eigene Schwellen")

-- Esc beendet
RunScript(Rec.keyFrame, "OnKeyDown", "A")
check(Rec:IsRecording() and Rec.keyFrame._propagate == true, "Andere Tasten gehen weiter ans Spiel")
RunScript(Rec.keyFrame, "OnKeyDown", "ESCAPE")
check(not Rec:IsRecording() and Rec.keyFrame._propagate == false, "Esc beendet Aufnahme und wird abgefangen")
check(FIND_OVERLAY(101) == nil, "Klickflächen entfernt")
check(tf.buttons[101].SpendText._alpha == 1 and tf.buttons[101].spendTextShadows[2]._alpha == 1 and tf.gates[2]._alpha == 1,
	"Blizzard-Teile nach der Aufnahme wiederhergestellt")
check(lastChat():match("saved: 9/51"), "Chat-Meldung mit Punktzahl")
Flush()
check(ns.bar.slots[1].group.isNext and ns.bar.slots[1].group.first == 1, "Nächstes Talent: erste Gruppe")

-- Fortschritt: Charakter hat 101 x3 gelernt
PURCHASED[101] = 3
ns.bar:Refresh()
local s1 = ns.bar.slots[1]
check(s1.group.first == 1 and s1.group.last == 5 and not s1.group.done and s1.group.isNext, "Gruppe 10-14 ist nächste")
check(s1.Label:GetText() == "10-14", "Label 10-14")
check(ns.bar.treeGlow:IsShown(), "Nächstes Talent im Baum hervorgehoben")
check(ns.bar.slots[1].Glow:IsShown(), "Leiste leuchtet bei freiem Punkt")
UNSPENT = 0; ns.bar:Refresh()
check(not ns.bar.treeGlow:IsShown(), "Kein Leuchten im Baum ohne freien Punkt")
check(not ns.bar.slots[1].Glow:IsShown(), "Kein Leuchten in der Leiste ohne freien Punkt")
UNSPENT = 1
CAN_PURCHASE[101] = false; ns.bar:Refresh()
check(not ns.bar.treeGlow:IsShown() and not ns.bar.slots[1].Glow:IsShown(), "Kein Leuchten, wenn das Spiel das Talent gerade nicht erlaubt")
CAN_PURCHASE[101] = nil
-- Einstieg mitten im Leveln: alles schon Gelernte ist erledigt, das nächste ist das erste fehlende
PURCHASED = { [101] = 5, [104] = 3 }
ns.bar:Refresh()
check(ns.bar.slots[1].group.done and ns.bar.slots[2].group.done, "Bereits gelernte Talente als erledigt markiert")
check(ns.bar.slots[3].group.first == 9 and ns.bar.slots[3].group.isNext and not ns.bar.slots[3].group.done, "Nächstes = erstes nicht gelerntes (102)")
PURCHASED = { [101] = 3 }

-- Gespeicherte Reihenfolge, die nach den Regeln nicht geht (z. B. nach einem Patch) -> rot markiert
local saved = ns:GetSteps(1)
local backup = {}
for i, s in ipairs(saved) do backup[i] = s end
table.insert(saved, 1, { node = 105, spell = 10500 })
table.insert(saved, 2, { node = 999, spell = 99900 })
ns.bar:Refresh()
check(ns.bar.slots[1].group.invalid and ns.bar.slots[1].Border._atlas == "talents-node-square-red", "Unmöglicher Schritt rot markiert")
check(ns.bar.slots[2].group.invalid and ns.bar.slots[2].group.invalid:match("no longer part"), "Unbekanntes Talent erkannt")
check(ns.bar.slots[1].group.isNext and not ns.bar.slots[2].group.isNext, "Unbekanntes Talent wird nie das nächste")
wipe(saved); for i, s in ipairs(backup) do saved[i] = s end
ns.bar:Refresh()
check(not ns.bar.slots[1].group.invalid, "Gültige Reihenfolge ohne Markierung")

-- Minimal Footprint über die Einstellungsseite
SetSetting("minimal", true); Flush()
check(MJTalentSequenceSide:IsShown() and not MJTalentSequenceBar:IsShown(), "Kompakt: Seitenleiste statt voller Leiste")
local side = ns.bar.sideSlots
check(side[1]:IsShown() and side[1].group.first == 1 and side[1].group.isNext, "Kompakt: 1. Symbol = nächstes Talent")
check(side[2]:IsShown() and side[2].group.first == 6, "Kompakt: 2. Symbol = das danach")
check(not ns.bar.side.EmptySlot:IsShown(), "Kompakt: kein Platzhalter bei vorhandener Reihenfolge")
-- Leere Reihenfolge im Kompakt-Modus: Platzhalter, Rahmen-Ecken überlappen nicht
local keep = {}
for i, st in ipairs(ns:GetSteps(1)) do keep[i] = st end
wipe(ns:GetSteps(1)); ns.bar:Refresh()
local sb = ns.bar.side
local h = sb._h
check(sb.EmptySlot:IsShown() and h >= 80, "Kompakt leer: Platzhalter statt Mini-Leiste (Höhe " .. tostring(h) .. ")")
check(sb.Border.tl._h + sb.Border.bl._h <= h + 16 + 0.01, "Kompakt leer: Rahmen-Ecken passen übereinander")
for i, st in ipairs(keep) do ns:GetSteps(1)[i] = st end
ns.bar:Refresh()
check(not sb.EmptySlot:IsShown() and sb._h > h, "Kompakt: mit Reihenfolge wieder volle Höhe")
Rec:Start()
check(MJTalentSequenceBar:IsShown() and not MJTalentSequenceSide:IsShown(), "Aufnahme nutzt die volle Leiste")
Rec:Stop()
check(MJTalentSequenceSide:IsShown(), "Nach Aufnahme wieder kompakt")
PURCHASED = { [101] = 5, [104] = 3, [102] = 1 }; ns.bar:Refresh()
check(not side[1]:IsShown() and ns.bar.side.Done:IsShown(), "Alles gelernt: Häkchen statt Talenten")
-- Menü schaltet über dieselbe Einstellung (Einstellungsseite bleibt synchron)
ns.bar:OpenMenu(MJTalentSequenceBar.SettingsButton)
MENU["Compact side panel (Minimal Footprint)"].set()
check(MJTalentSequenceDB.minimal == false and SETTINGS_REG.minimal:GetValue() == false, "Menü schaltet Kompakt-Modus aus")
Flush()
check(MJTalentSequenceBar:IsShown() and not MJTalentSequenceSide:IsShown(), "Wieder volle Leiste")
PURCHASED = { [101] = 3 }; ns.bar:Refresh()

-- Fortsetzen und bis 51 aufnehmen -> automatisches Ende
Rec:Start()
check(Rec:IsRecording(), "Fortsetzen")
local order = { 102, 102, 102, 103, 103, 103, 103, 103, 105, 105, 105, 105, 105, 106, 106, 106, 106, 106, 107, 107, 107, 108, 108, 108, 108, 108 }
for _, id in ipairs(order) do click(id) end
click(109)
check(#ns:GetSteps(1) == 36, "36 Punkte in Assassination (" .. #ns:GetSteps(1) .. ")")
for _ = 1, 5 do click(201) end
for _ = 1, 5 do click(202) end
for _ = 1, 4 do click(203) end
check(#ns:GetSteps(1) == 50, "50 Punkte")
click(203)
check(not Rec:IsRecording(), "Aufnahme endet automatisch beim 51. Punkt")
check(#ns:GetSteps(1) == 51, "51 Punkte gespeichert")

-- Voraussetzung Pfeil
local m = ns.model
local ok, err = ns.Model.CanAdd(m, { ranks = {}, groupPts = { [1] = 30 }, total = 30 }, 107)
check(not ok and err:match("Requires Spell10400 at max rank"), "Voraussetzungs-Pfeil greift: " .. tostring(err))

-- Schwelle kommt aus der Reihe im Baum, nicht aus der Restmenge des Spiels (Vigor-Fall)
check(m.nodes[111].tier == 6 and m.nodes[111].need == 30, "Talent 111: unterste Reihe = 30 Punkte")
check(not ns.Model.CanAdd(m, { ranks = {}, groupPts = { [1] = 29 }, total = 29 }, 111), "29 Punkte reichen nicht")
check(ns.Model.CanAdd(m, { ranks = {}, groupPts = { [1] = 30 }, total = 30 }, 111), "30 Punkte reichen")
check(not ns.Model.CanAdd(m, { ranks = {}, groupPts = { [2] = 30 }, total = 30 }, 103), "Punkte in anderem Baum zählen nicht")

local lines = 0
ns.Model.AddDebugLines(m, 111, { AddLine = function() lines = lines + 1 end, AddDoubleLine = function() lines = lines + 1 end }, ns.Model.Simulate(m, {}))
check(lines >= 7, "Debug-Zeilen für Talent: " .. lines)

-- Reihen: aus der Bildschirmposition, ohne posY (wie im echten Forever-Client beobachtet)
check(m.rowSource == "posY", "Reihen aus posY")
NO_POSY = true
local mp = ns.Model.Build(tf)
check(mp.rowSource == "screen" and mp.nodes[105].need == 10 and mp.nodes[111].need == 30 and mp.nodes[101].need == 0, "Ohne posY: Schwellen 0/10/30 aus der Bildschirmposition")
NO_POSY = nil; NO_SCREEN = true
mp = ns.Model.Build(tf)
check(mp.rowSource == "posY" and mp.nodes[105].need == 10 and mp.nodes[111].need == 30, "Ohne Bildschirmposition: posY")
NO_SCREEN = nil
-- Ingame 06.12.: ein Ausreißer-Button hat die Reihen-Erkennung ausgehebelt; Charakter hat 7 Punkte, Reihe 2
-- ist also beim Charakter offen und es ist nichts gemerkt -> Raster an den exakten Spielwerten eichen
wipe(MJTalentSequenceDB.gateCache)
OUTLIER = true
PURCHASED = { [101] = 5, [102] = 2 }
mp = ns.Model.Build(tf)
check(mp.gridSource == "game" and mp.nodes[103].need == 5 and mp.nodes[104].need == 5 and mp.nodes[203].need == 5,
	"Reihe 2 = 5 auch wenn beim Charakter offen (Raster aus Spielwerten, trotz Ausreißer)")
check(mp.nodes[105].need == 10 and mp.nodes[111].need == 30 and mp.nodes[101].need == 0, "Übrige Reihen 0/10/30")
wipe(MJTalentSequenceDB.gateCache)
NO_POSY = true
PURCHASED = { [101] = 5, [102] = 5, [103] = 5, [105] = 5, [106] = 5, [107] = 3, [108] = 5, [109] = 1, [111] = 1,
	[201] = 5, [202] = 5, [203] = 5, [301] = 5, [310] = 1 }   -- alles offen: keine Spielwerte, nur Positionen
mp = ns.Model.Build(tf)
check(mp.gridSource == "positions" and mp.nodes[103].need == 5 and mp.nodes[111].need == 30, "Ohne Spielwerte: Raster aus Positionen trotz Ausreißer")
OUTLIER, NO_POSY = nil, nil
PURCHASED = { [101] = 3 }
check(mp.nodes[105].need == 10, "Unsichtbarer Button ohne Position stört die Reihen nicht")
-- Weder Position noch posY: Schwelle aus dem Spiel (Restmenge + echte Punkte) und gemerkte Werte
wipe(MJTalentSequenceDB.gateCache)
NO_POSY, NO_SCREEN = true, true
PURCHASED = { [101] = 5, [102] = 2 }   -- 7 Punkte: Reihe 2 offen, ab Reihe 3 zu
mp = ns.Model.Build(tf)
check(mp.nodes[105].need == 10 and mp.nodes[107].need == 20 and mp.nodes[111].need == 30, "Ohne Positionen: offene Reihen exakt aus Restmenge + echten Punkten")
check(mp.nodes[103].need == 0, "Schon erfüllte Reihe ohne gemerkten Wert unbekannt")
PURCHASED = {}
ns.Model.Build(tf)                       -- frischer Charakter: alle Reihen zu -> werden gemerkt
PURCHASED = { [101] = 5, [102] = 2 }
mp = ns.Model.Build(tf)
check(mp.nodes[103].need == 5 and mp.nodes[105].need == 10, "Gemerkte Schwelle gilt auch für schon erfüllte Reihen")
NO_POSY, NO_SCREEN = nil, nil
PURCHASED = { [101] = 3 }

-- Bug 06.12.: Charakter hat schon Punkte vergeben -> die Aufnahme darf sie nicht mitzählen
PURCHASED = { [101] = 5, [102] = 4, [104] = 3, [105] = 5, [106] = 3 }   -- 20 Punkte im Baum
local mr = ns.Model.Build(tf)
check(mr.nodes[105].need == 10 and mr.nodes[107].need == 20 and mr.nodes[109].need == 30,
	"Schwellen unabhängig von gelernten Punkten (10/20/30)")
local s0 = ns.Model.Simulate(mr, {})
local ok3, err3 = ns.Model.CanAdd(mr, s0, 105)
check(not ok3 and err3:match("10 points"), "Ohne aufgenommene Punkte bleibt Reihe 3 gesperrt")
check(not ns.Model.CanAdd(mr, { ranks = { [104] = 3 }, groupPts = { [1] = 19 }, total = 19 }, 107), "Reihe 5 braucht 20 aufgenommene Punkte")
check(not ns.Model.CanAdd(mr, s0, 114), "Voraussetzung zählt nur aufgenommene Ränge")
PURCHASED = { [101] = 3 }

-- /mjts check vergleicht mit dem Spiel (auch mit Restmengen bei offenen Schwellen)
PURCHASED = { [101] = 5, [113] = 2, [104] = 3 }
SlashCmdList.MJTALENTSEQUENCE("check")
check(lastChat():match("Rules match the game"), "Prüfung: Regeln stimmen (" .. lastChat() .. ")")
MISREPORT[105] = true
SlashCmdList.MJTALENTSEQUENCE("check")
check(lastChat():match("differ") and lastChat():match("Spell10500"), "Prüfung meldet Abweichung mit Talentname")
MISREPORT[105] = nil
PURCHASED = { [101] = 3 }

-- Vollständig -> fragt: Bearbeiten / Neu aufnehmen / Abbrechen
local full = {}
for i, st in ipairs(ns:GetSteps(1)) do full[i] = st end
Rec:Start()
check(POPUP == "MJTALENTSEQUENCE_OVERWRITE" and not Rec:IsRecording(), "Vollständige Reihenfolge: Rückfrage")
AcceptPopup()
check(Rec:IsRecording() and #ns:GetSteps(1) == 51 and Rec.cursor == nil, "Bearbeiten behält die Reihenfolge")
local steps1 = ns:GetSteps(1)

-- Bearbeiten: hinten ist voll
click(102)
check(#steps1 == 51 and lastErr():match("All 51"), "Volle Reihenfolge: hinten anfügen geht nicht")
-- Entfernen, das spätere Schritte bricht, wird abgelehnt
Rec:RemoveAt(1)
check(#steps1 == 51 and lastErr():match("Can't remove") and lastErr():match("level"), "Entfernen, das Spätere bricht, wird abgelehnt: " .. lastErr())
-- Letzten Punkt per Rechtsklick auf sein Symbol entfernen
local lastSlot
for _, sl in ipairs(ns.bar.slots) do if sl:IsShown() and sl.group and sl.group.last == 51 then lastSlot = sl end end
lastSlot:GetScript("OnClick")(lastSlot, "RightButton")
check(#steps1 == 50, "Rechtsklick auf Symbol entfernt diesen Punkt")
-- Einfügemarke per Klick aufs erste Symbol
local firstSlot = ns.bar.slots[1]
firstSlot:GetScript("OnClick")(firstSlot, "LeftButton")
check(Rec.cursor == 1 and ns.bar.cursorMark:IsShown(), "Klick auf Symbol setzt Einfügemarke (sichtbar)")
check(state(103) == "locked", "Baum zeigt Stand an der Marke (vor Stufe 10: Reihe 2 gesperrt)")
check(state(101) ~= "selectable", "101 schon voll in der Reihenfolge: an der Marke nicht wählbar")
local before102 = 0
for _, st in ipairs(steps1) do if st.node == 102 then before102 = before102 + 1 end end
click(102)
check(#steps1 == 51 and steps1[1].node == 102 and Rec.cursor == 2, "Einfügen an der Marke, Marke rückt weiter")
check(next(ns.Model.Validate(ns.model, steps1)) == nil, "Nach dem Einfügen ist alles gültig")
click(113)
check(#steps1 == 51 and lastErr():match("All 51"), "Einfügen bei voller Reihenfolge abgelehnt")
Rec:Undo()
check(#steps1 == 50 and steps1[1].node ~= 102 and Rec.cursor == 1, "Rechtsklick im Baum nimmt den Schritt vor der Marke zurück, Marke rückt mit")
Rec:RemoveAt(50)
check(#steps1 == 49, "Noch einen Punkt hinten entfernt")
click(113); click(113)
check(steps1[1].node == 113 and steps1[2].node == 113 and Rec.cursor == 3 and #steps1 == 51, "Mehrere Einfügungen nacheinander an der Marke")
-- Klick auf den Platzhalter: wieder hinten anfügen
ns.bar.placeholder:GetScript("OnClick")(ns.bar.placeholder, "LeftButton")
check(Rec.cursor == nil and not ns.bar.cursorMark:IsShown(), "Platzhalter-Klick: wieder hinten anfügen")
check(next(ns.Model.Validate(ns.model, steps1)) == nil, "Reihenfolge nach Bearbeiten gültig")
Rec:Stop()
check(Rec.cursor == nil, "Stop löscht die Marke")

-- Neu aufnehmen (dritter Knopf)
wipe(steps1); for i, st in ipairs(full) do steps1[i] = st end
Rec:Start()
AltPopup()
check(Rec:IsRecording() and #ns:GetSteps(1) == 0, "Neu aufnehmen leert die Reihenfolge")

-- Schon gelernte Talente: kleines Abzeichen mit echtem Rang
ns.bar:Refresh()
check(FIND_OVERLAY(101).Learned:IsShown() and FIND_OVERLAY(101).Learned:GetText() == "3", "Abzeichen zeigt gelernten Rang 3")
check(not FIND_OVERLAY(102).Learned:IsShown(), "Kein Abzeichen bei ungelerntem Talent")
-- Charakter hat schon 7 Punkte im Baum: Aufnahme zählt nur ihre eigenen Punkte
PURCHASED = { [101] = 5, [102] = 2 }
ns.bar:Refresh()
for _ = 1, 3 do click(101) end
check(state(103) == "locked" and FIND_OVERLAY(103).Dim:IsShown(), "3 aufgenommene + 7 echte Punkte: Reihe 2 bleibt ausgegraut")
click(103)
check(#ns:GetSteps(1) == 3 and lastErr():match("5 points"), "Reihe 2 lässt sich nicht aufnehmen")
click(101); click(101)
check(state(103) == "selectable", "Erst nach 5 aufgenommenen Punkten frei")
wipe(ns:GetSteps(1)); PURCHASED = { [101] = 3 }; ns.bar:Refresh()

-- Kampf beendet Aufnahme
COMBAT = true
FireEvent("PLAYER_REGEN_DISABLED")
check(not Rec:IsRecording(), "Kampf beendet Aufnahme")
Rec:Start()
check(not Rec:IsRecording() and lastErr():match("combat"), "Start im Kampf abgelehnt")
COMBAT = false

-- Secondary Spec getrennt
tf:SetTab(2); Flush()
check(ns.bar:CurrentSpec() == 2 and #ns:GetSteps(2) == 0, "Secondary hat eigene Reihenfolge")
Rec:Start(); click(301); Rec:Stop()
check(#ns:GetSteps(2) == 1 and #ns:GetSteps(1) == 0, "Pro Spec gespeichert")
-- Dual Spec: Reihenfolge hängt an der Spec, Leuchten nur für die aktive
ns:GetSteps(1)[1] = { node = 102, spell = 10200 }
UNSPENT = 1
SPEC_GROUP = 2; FireEvent("ACTIVE_TALENT_GROUP_CHANGED"); Flush()
check(ns.bar.slots[1].group.node == 301 and ns.bar.treeGlow:IsShown(), "Aktive Spec 2, Tab 2: Reihenfolge von Spec 2, Baum leuchtet")
tf:SetTab(1); Flush()
check(ns.bar.slots[1].group.node == 102 and not ns.bar.treeGlow:IsShown(), "Tab 1 bei aktiver Spec 2: Reihenfolge von Spec 1, kein Leuchten")
SPEC_GROUP = 1; FireEvent("ACTIVE_TALENT_GROUP_CHANGED"); Flush()
check(ns.bar.treeGlow:IsShown(), "Nach Wechsel zurück auf Spec 1 leuchtet Tab 1 wieder")
tf:SetTab(2); Flush()
wipe(ns:GetSteps(1))
NO_CONFIG[2] = true
Rec:Start()
check(not Rec:IsRecording() and lastErr():match("no talent tree"), "Spec ohne Talentbaum wird nicht aufgenommen")
NO_CONFIG[2] = nil
-- Tab-Wechsel während der Aufnahme beendet sie
Rec:Start()
tf:SetTab(1)
check(not Rec:IsRecording(), "Tab-Wechsel beendet Aufnahme")
tf:SetTab(2); Flush()

-- Menü: Leeren (nur aktiv, wenn es etwas zu leeren gibt)
ns.bar:OpenMenu(MJTalentSequenceBar.SettingsButton)
check(seqItem("Secondary", "Clear…") and seqItem("Secondary", "Clear…").enabled, "Leeren aktiv, Eintrag nennt die Sequenz")
seqItem("Secondary", "Clear…").fn()
check(POPUP == "MJTALENTSEQUENCE_CLEAR" and POPUP_TEXT:match('"Secondary"'), "Leeren fragt nach, mit Namen der Sequenz")
AcceptPopup()
check(#ns:GetSteps(2) == 0, "Geleert")
ns.bar:OpenMenu(MJTalentSequenceBar.SettingsButton)
check(not seqItem("Secondary", "Clear…").enabled, "Leeren deaktiviert bei leerer Reihenfolge")
check(seqItem("Secondary", "Clear…"):TooltipText() == "The sequence is empty.", "Ausgegrauter Eintrag erklärt den Grund im Tooltip")
tf:SetTab(1); Flush()

-- Fenster schließen beendet Aufnahme
Rec:Start()
tf:Hide()
check(not Rec:IsRecording(), "Fenster zu beendet Aufnahme")

-- Talent-Tooltip während der Aufnahme auch bei ausgeschalteten Tooltips
MJTalentSequenceDB.tooltips = false
tf:Show(); Flush(); Rec:Start()
TT = {}
GameTooltip = setmetatable({ NumLines = function() return TT.lines or 0 end, SetSpellByID = function(_, id) TT.spell = id; TT.lines = 1 end, SetText = function(_, t) TT.text = t; TT.lines = 1 end, Show = function() TT.shown = true end }, { __index = function() return function() end end })
FIND_OVERLAY(101):GetScript("OnEnter")(FIND_OVERLAY(101))
check(TT.shown and TT.spell == 10100, "Talent-Tooltip zeigt Name/Zauber trotz ausgeschalteter Tooltips")
-- Klick über die Klickfläche (Links = Punkt, Rechts = zurück)
FIND_OVERLAY(101):GetScript("OnClick")(FIND_OVERLAY(101), "LeftButton")
check(#ns:GetSteps(1) == 1, "Linksklick auf Talent nimmt auf")
FIND_OVERLAY(101):GetScript("OnClick")(FIND_OVERLAY(101), "RightButton")
check(#ns:GetSteps(1) == 0, "Rechtsklick auf Talent nimmt zurück")
Rec:Stop()
MJTalentSequenceDB.tooltips = true

-- Tooltip-Umschalter
SHIFT = true
ns:GetSteps(1)[1] = { node = 102, spell = 10200 }
ns.bar:Refresh()
local slotClick = ns.bar.slots[1]:GetScript("OnClick")
slotClick(ns.bar.slots[1], "LeftButton")
check(MJTalentSequenceDB.tooltips == false and SETTINGS_REG.tooltips:GetValue() == false, "Shift-Klick schaltet Tooltips aus")
MJTalentSequenceBar.RecordButton:GetScript("OnClick")(MJTalentSequenceBar.RecordButton, "LeftButton")
check(MJTalentSequenceDB.tooltips == true and not Rec:IsRecording(), "Shift-Klick auf Aufnahme-Knopf schaltet sie wieder ein")
SHIFT = false

-- Fehler im Lesen des Baums: Leiste verschwindet, Fehler wird genau einmal gemeldet
local realBuild = ns.Model.Build
ns.Model.Build = function() error("kaputt") end
ns.bar:Refresh(); ns.bar:Refresh()
check(not MJTalentSequenceBar:IsShown() and #ERRORS == 1, "Fehler isoliert und einmal gemeldet (" .. #ERRORS .. ")")
ns.Model.Build = realBuild
ns.bar:Refresh()
check(MJTalentSequenceBar:IsShown(), "Leiste nach behobenem Fehler wieder da")

-- Speicher: viele Aktualisierungen erzeugen keine neuen Klickflächen
Rec:Start()
local before = #ALL_BUTTONS
for _ = 1, 30 do ns.bar:Refresh() end
check(#ALL_BUTTONS == before, "Klickflächen werden wiederverwendet")
Rec:Stop()


-- Import aus dem Wowhead-Talentrechner
local p = ns.Model.ParseWowhead("https://www.wowhead.com/forever/talent-calc/druid/vgakgd050022-50230302123110124011-055_t0/0BEF1AC2BC1DFHjKnprSMttttwz")
check(p and p.class == "druid" and p.ranks[1] == "050022" and p.ranks[2] == "50230302123110124011" and p.ranks[3] == "055"
	and p.order == "0BEF1AC2BC1DFHjKnprSMttttwz", "Echter Forever-Link (Druide) wird gelesen")
local p2 = ns.Model.ParseWowhead("https://www.wowhead.com/forever/talent-calc/druid/050022-5023")
check(p2 and p2.order == nil and p2.ranks[1] == "050022" and p2.ranks[2] == "5023", "Link ohne Reihenfolge wird gelesen (Reihenfolge wird erzeugt)")
check(not ns.Model.ParseWowhead("https://www.wowhead.com/forever/talent-calc/druid/000-000"), "Link ohne Punkte: abgelehnt")
check(not ns.Model.ParseWowhead("hallo"), "Kein Link: abgelehnt")

tf:SetTab(1); tf:Show(); Flush()
wipe(ns:GetSteps(1))
local URL = "https://www.wowhead.com/forever/talent-calc/rogue/vgakgd500051-5_t0/0AE1A0f"
ns.DoImport(URL)
local imp = ns:GetSteps(1)
check(#imp == 16 and imp[1].node == 101 and imp[5].node == 101 and imp[6].node == 103 and imp[10].node == 103
	and imp[11].node == 201 and imp[16].node == 104, "Import: Reihenfolge 101×5, 103×5, 201×5, 104×1 (" .. #imp .. ")")
check(lastChat():match("imported: 16/51"), "Import meldet Punktzahl")
ns.DoImport(URL)
check(POPUP == "MJTALENTSEQUENCE_IMPORT_REPLACE", "Import über bestehende Reihenfolge fragt nach")
AcceptPopup()
check(#ns:GetSteps(1) == 16, "Ersetzen nach Bestätigung")
local n0 = #ns:GetSteps(1)
ns.DoImport("https://www.wowhead.com/forever/talent-calc/druid/500051-5/0AE1A0f")
check(lastErr():match("different class") and #ns:GetSteps(1) == n0, "Andere Klasse: abgelehnt, nichts geändert")
ns.DoImport("https://www.wowhead.com/forever/talent-calc/rogue/005-5/0C1A")
check(lastErr():match("match your talent tree") and #ns:GetSteps(1) == n0, "Rang passt nicht zum Baum: abgelehnt")
ns.DoImport("https://www.wowhead.com/forever/talent-calc/rogue/500051-5/0EA1A0f")
check(lastErr():match("breaks the talent rules at level 10"), "Reihenfolge gegen die Regeln: abgelehnt mit Stufe")
ns.DoImport("https://www.wowhead.com/forever/talent-calc/rogue/500051-5/0Ae1A0f")
check(lastErr():match("match your talent tree"), "Reihenfolge passt nicht zu den Endrängen: abgelehnt")
ns.ShowImport()
check(POPUP == "MJTALENTSEQUENCE_IMPORT", "Menü/Befehl öffnet den Import-Dialog")
tf:Hide()
ns.ShowImport()
check(lastErr():match("Open the talent window"), "Import ohne Talentfenster: Hinweis")

---------------------------------------------------------------- 1.2.0: Zahnrad-Knopf, mehrere Sequenzen
tf:SetTab(1); tf:Show(); Flush()
local bar = MJTalentSequenceBar
local function findSeq(name) for i, q in ipairs(ns:Sequences()) do if q.name == name then return i, q end end end
local function entry(i)
	local q = ns:Sequences()[i]
	local want = ("%s  (%d/51)"):format(q.name, #q.steps)
	for _, t in ipairs(MENU_ORDER) do if t == want or t:sub(1, #want + 2) == want .. "  " then return MENU[t] end end
end
local function item(label) return seqItem(ns:SequenceName(ns.bar:ShownSpec()), label) end

-- Rechtsklick auf den Aufnahme-Knopf tut nichts mehr (hat früher das Menü geöffnet und dabei manchmal
-- die Aufnahme-Rückfrage ausgelöst)
ResetPopups(); MENU, MENU_OPEN = nil, false
bar.RecordButton:GetScript("OnClick")(bar.RecordButton, "RightButton")
check(not Rec:IsRecording() and POPUP == nil and MENU == nil, "Rechtsklick auf Aufnahme-Knopf: keine Aufnahme, kein Menü")

-- Zahnrad: Klick öffnet, nochmal Klick schließt; Mausklick darauf schließt das Menü nicht vorab
local cog = bar.SettingsButton
check(cog and cog.Icon._atlas == "QuestLog-icon-setting" and MJTalentSequenceSide.SettingsButton, "Zahnrad-Knopf in Leiste und Seitenleiste")
check(cog:HandlesGlobalMouseEvent("LeftButton", "GLOBAL_MOUSE_DOWN") and not cog:HandlesGlobalMouseEvent("LeftButton", "GLOBAL_MOUSE_UP"), "Zahnrad fängt den globalen Mausklick ab")
cog:GetScript("OnClick")(cog, "LeftButton")
check(MENU_OPEN and MENU["Import (Wowhead / Icy Veins)…"] and MENU["Check addon rules against the game (diagnostics)"], "Zahnrad öffnet das Menü")
check(not MENU["Settings…"], "Kein Eintrag, der Blizzards Einstellungsfenster öffnet (schließt das Talentfenster)")
local order = table.concat(MENU_ORDER, "|")
check(order:match("^#MJ Talent Sequence|#Active sequence – primary spec|"), "Menü beginnt mit den Sequenzen der Spec (" .. order .. ")")
cog:GetScript("OnClick")(cog, "LeftButton")
check(not MENU_OPEN, "Zweiter Klick schließt das Menü")
SHIFT = true
cog:GetScript("OnClick")(cog, "LeftButton")
check(MJTalentSequenceDB.tooltips == false and not MENU_OPEN, "Shift-Klick aufs Zahnrad schaltet Tooltips")
cog:GetScript("OnClick")(cog, "LeftButton")
SHIFT = false
check(MJTalentSequenceDB.tooltips == true, "Tooltips wieder an")
MENU["Check addon rules against the game (diagnostics)"].fn()
check(lastChat():match("Rules match") or lastChat():match("Nothing to compare"), "Regel-Prüfung aus dem Menü")

-- Neue leere Sequenz: wird aktiv, alte bleibt erhalten
local primary = ns:GetSequence(1)
local nPrimary = #primary.steps
check(nPrimary == 16, "Ausgangslage: aktive Sequenz mit 16 Schritten")
ns.bar:OpenMenu(cog)
MENU["New empty sequence"].fn()
local cur, ci = ns:GetSequence(1)
check(cur ~= primary and #cur.steps == 0 and cur.name:match("^Sequence %d+$") and lastChat():match("New sequence"), "Neue leere Sequenz aktiv")
check(bar.Empty:IsShown(), "Leiste zeigt leere Sequenz")
Rec:Start(); click(101); click(101)
check(#cur.steps == 2 and #primary.steps == nPrimary, "Aufnahme landet in der neuen Sequenz")
-- Wechsel während der Aufnahme beendet sie und zeigt die andere Sequenz
ns.bar:OpenMenu(cog)
local pi = findSeq(primary.name)
check(entry(pi) and entry(pi).radio and not entry(pi).get() and entry(ci).get(), "Sequenzen als Auswahl im Menü, aktive markiert")
entry(pi).set()
check(not Rec:IsRecording() and ns:GetSteps(1) == primary.steps and lastChat():match("Now using"), "Wechsel beendet Aufnahme und aktiviert die Sequenz")
check(ns.bar.slots[1].group.node == 101 and ns.bar.slots[1].group.last == 5, "Leiste zeigt die gewählte Sequenz")

-- Kopie ist unabhängig
ns.bar:OpenMenu(cog)
item("Copy").fn()
local copy = ns:GetSequence(1)
check(copy ~= primary and copy.name == primary.name .. " (copy)" and #copy.steps == nPrimary, "Kopie mit allen Schritten")
copy.steps[1].node = 999
check(primary.steps[1].node == 101, "Kopie teilt keine Schritte mit dem Original")
copy.steps[1].node = 101
ns:SetActiveSequence(1, ns:AddSequence(copy.name, {}))
check(ns:GetSequence(1).name == primary.name .. " (copy) 2", "Gleicher Name bekommt eine Nummer")

-- Umbenennen
ns.bar:OpenMenu(cog)
item("Rename…").fn()
check(POPUP == "MJTALENTSEQUENCE_RENAME" and POPUP_FRAME:GetEditBox():GetText() == primary.name .. " (copy) 2", "Umbenennen fragt mit dem alten Namen")
AcceptPopup("  Holy |cffff0000PvP  ")
check(ns:GetSequence(1).name == "Holy cffff0000PvP", "Name bereinigt (Leerzeichen, Farbcodes)")
ns.bar:OpenMenu(cog)
item("Rename…").fn()
AcceptPopup("   ")
check(ns:GetSequence(1).name == "Holy cffff0000PvP", "Leerer Name ändert nichts")
ns.bar:OpenMenu(cog)
item("Rename…").fn()
AcceptPopup(primary.name:upper())
check(ns:GetSequence(1).name == primary.name:upper() .. " 2", "Vorhandener Name (auch anders geschrieben) bekommt eine Nummer")
ns.bar:OpenMenu(cog)
item("Rename…").fn()
AcceptPopup(string.rep("x", 60))
check(#ns:GetSequence(1).name == 40, "Name auf 40 Zeichen gekürzt")

-- Secondary kann dieselbe Sequenz verwenden
tf:SetTab(2); Flush()
ns.bar:OpenMenu(cog)
check(table.concat(MENU_ORDER, "|"):find("#Active sequence – secondary spec", 1, true), "Menü auf dem Secondary-Tab")
entry(pi).set()
check(ns:GetSteps(2) == primary.steps, "Secondary nutzt die Sequenz von Primary")

-- Löschen: nur mit Rückfrage; beide Specs, die sie benutzt haben, bekommen verschiedene andere
local count = #ns:Sequences()
ns.bar:OpenMenu(cog)
item("Delete…").fn()
check(POPUP == "MJTALENTSEQUENCE_DELETE" and POPUP_TEXT:find(primary.name, 1, true), "Löschen fragt mit Namen nach")
CancelPopup()
check(#ns:Sequences() == count, "Abbrechen löscht nichts")
ns.bar:OpenMenu(cog)
item("Delete…").fn()
AcceptPopup()
check(#ns:Sequences() == count - 1 and not findSeq(primary.name), "Sequenz gelöscht")
check(ns.cdb.active[1] and ns.cdb.active[2] and ns.cdb.active[1] ~= ns.cdb.active[2], "Beide Specs zeigen danach auf verschiedene vorhandene Sequenzen")
-- Löschen einer unbenutzten Sequenz: die Auswahl beider Specs bleibt dieselbe (Indizes rücken nach)
while #ns:Sequences() < 3 do ns:AddSequence("Extra", {}) end
local seqA, seqC = ns:Sequences()[1], ns:Sequences()[3]
ns:SetActiveSequence(1, 3); ns:SetActiveSequence(2, 1)
ns:DeleteSequence(2)
check(ns:GetSequence(1) == seqC and ns:GetSequence(2) == seqA, "Löschen einer anderen Sequenz ändert die Auswahl nicht")
while #ns:Sequences() > 1 do ns:DeleteSequence(#ns:Sequences()) end
ns.bar:OpenMenu(cog)
check(not item("Delete…").enabled, "Letzte Sequenz lässt sich nicht löschen")
tf:SetTab(1); Flush()

-- Import als neue Sequenz statt Ersetzen
local before1 = ns:GetSequence(1)
before1.steps[1] = { node = 102, spell = 10200 }
ns.DoImport(URL)
check(POPUP == "MJTALENTSEQUENCE_IMPORT_REPLACE" and POPUP_TEXT:find(before1.name, 1, true), "Import fragt: ersetzen oder neue Sequenz")
AltPopup()
local imported = ns:GetSequence(1)
check(imported ~= before1 and imported.name == "WH-Assassination" and #imported.steps == 16 and #before1.steps == 1, "Import als neue Sequenz „WH-<Baum mit den meisten Punkten>“, alte bleibt")
check(POPUP == "MJTALENTSEQUENCE_NAME_IMPORT" and POPUP_FRAME:GetEditBox():GetText() == "WH-Assassination" and POPUP_TEXT:find("suggested", 1, true), "Nach dem Import: Name vorgeschlagen, änderbar")
AcceptPopup("Mein Import")
check(imported.name == "Mein Import", "Eigener Name übernommen")

-- Umstellung der Daten aus 1.1 (Reihenfolge je Spec) beim Laden
MJTalentPathCharDB = nil
MJTalentSequenceCharDB = { version = 1, legacyImported = true, specs = { [1] = { steps = { { node = 101, spell = 10100 }, { node = 101 }, { node = "x" } } }, [2] = { steps = { { node = 301 } } } } }
FireEvent("ADDON_LOADED", "MJTalentSequence")
local c = MJTalentSequenceCharDB
check(c.version == 2 and c.specs == nil and #c.sequences == 2, "1.1-Daten: zwei Sequenzen, alte Ablage entfernt")
check(c.sequences[c.active[1]].name == "Primary" and #ns:GetSteps(1) == 2 and c.sequences[c.active[2]].name == "Secondary" and ns:GetSteps(2)[1].node == 301,
	"1.1-Daten: Primary/Secondary je Spec aktiv")
MJTalentSequenceCharDB = { version = 1, specs = { [2] = { steps = { { node = 301 } } } } }
FireEvent("ADDON_LOADED", "MJTalentSequence")
check(#ns:Sequences() == 1 and ns:GetSteps(2)[1].node == 301 and #ns:GetSteps(1) == 0 and #ns:Sequences() == 2, "Nur Secondary vorhanden: Primary wird erst bei Bedarf angelegt")
MJTalentSequenceCharDB = { version = 2, sequences = { "kaputt", { name = 5, steps = { { node = "a" }, { node = 103 } } }, { name = "Ok", steps = {} } }, active = { [1] = 7, [2] = 2 } }
FireEvent("ADDON_LOADED", "MJTalentSequence")
c = MJTalentSequenceCharDB
check(#c.sequences == 2 and c.sequences[1].name == "Sequence 1" and #c.sequences[1].steps == 1 and c.active[1] == nil and c.active[2] == 1,
	"Kaputte Sequenzen bereinigt, ungültige Auswahl verworfen, Auswahl rückt mit (" .. tostring(c.active[2]) .. ")")
check(ns:GetSteps(2)[1].node == 103, "Secondary zeigt nach dem Bereinigen weiter dieselbe Sequenz")
tf:Show(); Flush()
check(MJTalentSequenceBar:IsShown() and #ERRORS == 1, "Leiste läuft nach dem Neuladen ohne Fehler")

---------------------------------------------------------------- 1.2.0: Abgleich mit der echten Skillung
tf:SetTab(1); tf:Show(); Flush()
local function S(...) local t = {} for _, spec in ipairs({ ... }) do for _ = 1, spec[2] do t[#t + 1] = { node = spec[1], spell = spec[1] * 100 } end end return t end
local function nodes(steps) local t = {} for i, st in ipairs(steps) do t[i] = st.node end return table.concat(t, ",") end
local function setSteps(t) local st = ns:GetSteps(1); wipe(st); for i, x in ipairs(t) do st[i] = x end; ns.bar:Refresh() end
local m

-- Beispiel von Max: 201 (Sequenz: Stufe 20) schon mit Stufe 15 gelernt, 102 noch nicht
PURCHASED = { [101] = 5, [201] = 1 }
setSteps(S({ 101, 5 }, { 102, 5 }, { 201, 1 }))
m = ns.Model.Build(tf)
local out, info = ns.Model.Adjust(m, ns:GetSteps(1))
check(nodes(out) == "101,101,101,101,101,201,102,102,102,102,102" and info.changed and info.early == 1 and info.extra == 0 and info.dropped == 0,
	"Früher gelernter Punkt rückt nach vorne, Rest behält Reihenfolge (" .. nodes(out) .. ")")
check(bar.Warn:IsShown() and ns.bar.deviation, "Warnsymbol bei Abweichung")
ResetPopups()
bar.Warn:GetScript("OnClick")(bar.Warn, "LeftButton")
check(POPUP == "MJTALENTSEQUENCE_ADJUST" and POPUP_TEXT:match("You learned 1 points earlier") and POPUP_TEXT:match("Adjust automatically"), "Klick aufs Warnsymbol fragt nach")
AcceptPopup()
check(nodes(ns:GetSteps(1)) == "101,101,101,101,101,201,102,102,102,102,102" and lastChat():match("adjusted to your learned talents: 11/51"), "Anpassen ordnet die Sequenz um")
check(not bar.Warn:IsShown() and ns.bar.slots[3].group.isNext and ns.bar.slots[3].group.node == 102, "Danach keine Warnung, nächstes Talent stimmt")

-- Gleiche Talente in anderer Reihenfolge innerhalb der schon gelernten Punkte: keine Abweichung
PURCHASED = { [101] = 1, [102] = 1 }
setSteps(S({ 102, 1 }, { 101, 1 }, { 101, 1 }))
check(not bar.Warn:IsShown() and not select(2, ns.Model.Adjust(ns.Model.Build(tf), ns:GetSteps(1))).changed, "Reihenfolge der gelernten Punkte untereinander egal")
-- Ohne gelernte Punkte und bei leerer Sequenz: keine Warnung
PURCHASED = {}
ns.bar:Refresh()
check(not bar.Warn:IsShown(), "Nichts gelernt: keine Warnung")
PURCHASED = { [101] = 2 }
setSteps({})
check(not bar.Warn:IsShown(), "Leere Sequenz: keine Warnung")

-- Punkte, die nicht in der Sequenz sind: werden eingefügt; „Neue Sequenz“ lässt das Original stehen
PURCHASED = { [101] = 5, [102] = 2 }
setSteps(S({ 101, 5 }, { 103, 5 }))
local orig = ns:GetSequence(1)
out, info = ns.Model.Adjust(ns.Model.Build(tf), orig.steps)
check(info.extra == 2 and nodes(out) == "101,101,101,101,101,102,102,103,103,103,103,103", "Zusätzliche Punkte stehen dort, wo sie gelernt sein müssen")
bar.Warn:GetScript("OnClick")(bar.Warn, "LeftButton")
check(POPUP_TEXT:match("2 of your points aren't in the sequence"), "Hinweis: Sequenz so nicht erreichbar")
AltPopup()
local adj = ns:GetSequence(1)
check(adj ~= orig and adj.name == orig.name .. " (adjusted)" and #adj.steps == 12 and #orig.steps == 10, "Als neue Sequenz angepasst, Original unverändert")

-- Schwelle nur durch zusätzliche Punkte erfüllt: Reihenfolge bleibt regelgerecht
PURCHASED = { [102] = 5, [103] = 1 }
out, info = ns.Model.Adjust(ns.Model.Build(tf), S({ 101, 5 }, { 103, 1 }))
check(nodes(out) == "102,102,102,102,102,103,101,101,101,101,101" and next(ns.Model.Validate(ns.Model.Build(tf), out)) == nil, "Angepasste Reihenfolge verletzt keine Regel")

-- Mehr als 51 Punkte: hinten fällt etwas weg
PURCHASED = { [113] = 2 }
out, info = ns.Model.Adjust(ns.Model.Build(tf), full)
check(#full == 51 and #out == 51 and info.dropped == 2 and out[1].node == 113 and out[2].node == 113, "Über 51 Punkte: die letzten fallen weg")
-- Unbekanntes Talent in der Sequenz: kein Anpassen
check(ns.Model.Adjust(ns.Model.Build(tf), { { node = 9999 } }) == nil, "Unbekanntes Talent: kein Anpassen")

-- Während der Aufnahme zählt die echte Skillung nicht: keine Warnung
PURCHASED = { [101] = 5, [201] = 1 }
setSteps(S({ 101, 5 }, { 102, 5 }, { 201, 1 }))
check(bar.Warn:IsShown(), "Warnung vor der Aufnahme")
Rec:Start()
check(not bar.Warn:IsShown(), "Keine Warnung während der Aufnahme")
Rec:Stop()

-- Kompakt-Modus zeigt die Warnung in der Seitenleiste
SetSetting("minimal", true); Flush()
check(MJTalentSequenceSide.Warn:IsShown(), "Warnung auch in der Seitenleiste")
SetSetting("minimal", false); Flush()

-- Wechsel auf eine abweichende Sequenz fragt gleich nach
local other = ns:AddSequence("Andere", S({ 101, 5 }, { 102, 5 }, { 201, 1 }))
setSteps(S({ 101, 5 }, { 201, 1 }))
check(not bar.Warn:IsShown(), "Passende Sequenz: keine Warnung")
ResetPopups()
ns.bar:OpenMenu(bar.SettingsButton)
entry(other).set()
check(POPUP == "MJTALENTSEQUENCE_ADJUST", "Wechsel auf abweichende Sequenz fragt nach")
CancelPopup()
check(nodes(ns:GetSteps(1)) == "101,101,101,101,101,102,102,102,102,102,201", "Abbrechen ändert nichts")
PURCHASED = {}
ns.bar:Refresh()

---------------------------------------------------------------- 1.2.0: Wowhead-Link ohne Reihenfolge
tf:SetTab(1); tf:Show(); Flush()
setSteps({})
-- Zwei Bäume geskillt: Auswahl des Start-Baums
local NOORDER = "https://www.wowhead.com/forever/talent-calc/rogue/500051-5"
MENU = nil
ns.DoImport(NOORDER)
check(MENU and MENU["Assassination  (11 points)"] and MENU["Combat  (5 points)"] and MENU_ORDER[1] == "#Start with which tree?", "Mehrere Bäume: fragt nach dem Start-Baum")
check(#ns:GetSteps(1) == 0, "Vor der Auswahl wird nichts importiert")
MENU["Combat  (5 points)"].fn()
check(nodes(ns:GetSteps(1)) == "201,201,201,201,201,101,101,101,101,101,104,103,103,103,103,103" and lastChat():match("imported: 16/51"),
	"Start mit Combat, dann Assassination; Ein-Punkt-Talent sobald frei (" .. nodes(ns:GetSteps(1)) .. ")")
local hinted = false
for i = #LOG, math.max(1, #LOG - 5), -1 do if LOG[i]:match("had no talent order") then hinted = true end end
check(hinted, "Hinweis im Chat: Reihenfolge wurde erzeugt")
setSteps({})
ns.DoImport(NOORDER, 1)
check(nodes(ns:GetSteps(1)) == "101,101,101,101,101,104,103,103,103,103,103,201,201,201,201,201", "Start mit Assassination")
-- Voraussetzung zuerst, damit das Ziel früher frei wird; Ziel sofort, sobald frei
setSteps({})
ns.DoImport("https://www.wowhead.com/forever/talent-calc/rogue/5020001")
check(nodes(ns:GetSteps(1)) == "113,113,101,101,101,114,101,101", "Voraussetzung vor anderen, Ziel sobald frei (" .. nodes(ns:GetSteps(1)) .. ")")
check(next(ns.Model.Validate(ns.Model.Build(tf), ns:GetSteps(1))) == nil, "Erzeugte Reihenfolge ist regelgerecht")
-- Unstimmige Ränge ohne Reihenfolge: abgelehnt
ns.DoImport("https://www.wowhead.com/forever/talent-calc/rogue/9")
check(lastErr():match("match your talent tree"), "Rang über Maximum: abgelehnt")
ns.DoImport("https://www.wowhead.com/forever/talent-calc/rogue/000000000001")
check(lastErr():match("match your talent tree") and #ns:GetSteps(1) == 8, "Nur ein Talent der letzten Reihe (Schwelle unerreichbar): abgelehnt, nichts geändert")

---------------------------------------------------------------- 1.2.0: Automatisch an die Skillung anpassen (nur Anzeige)
PURCHASED = { [101] = 5, [201] = 1 }
setSteps(S({ 101, 5 }, { 102, 5 }, { 201, 1 }))
check(bar.Warn:IsShown(), "Ohne Option: Warnung")
ns.bar:OpenMenu(bar.SettingsButton)
MENU["Show adjusted to my learned talents"].set()
Flush()
check(MJTalentSequenceDB.autoAdjust and SETTINGS_REG.autoAdjust:GetValue(), "Option im Menü, Einstellungsseite synchron")
check(bar.Warn.mode == "info" and bar.Warn:IsShown() and bar.Warn.Icon._atlas == "glueannouncementpopup-icon-info" and ns.bar.slots[2].group.node == 201 and ns.bar.slots[3].group.isNext and ns.bar.slots[3].group.node == 102 and ns.bar.adjustedView,
	"Mit Option: Leiste zeigt angepasste Fassung, Info- statt Warnsymbol")
ResetPopups(); MENU_OPEN = false
bar.Warn:GetScript("OnClick")(bar.Warn, "LeftButton")
check(MENU_OPEN and POPUP == nil, "Info-Symbol öffnet das Menü (dort ist die Option), keine Rückfrage")
MENU_OPEN = false
check(nodes(ns:GetSteps(1)) == "101,101,101,101,101,102,102,102,102,102,201", "Gespeicherte Sequenz bleibt unverändert")
ResetPopups()
ns.bar:OfferAdjust()
check(POPUP == nil, "Mit Option keine Rückfrage")
Rec:Start()
check(ns.bar.slots[2].group.node == 102 and not ns.bar.adjustedView, "Aufnahme zeigt die gespeicherte Sequenz")
Rec:Stop()
SetSetting("autoAdjust", false); Flush()
check(bar.Warn:IsShown() and bar.Warn.mode == "warn" and bar.Warn.Icon._atlas == "services-icon-warning" and not ns.bar.adjustedView, "Option aus: wieder Warnung")
PURCHASED = {}
ns.bar:Refresh()

---------------------------------------------------------------- 1.2.0: Import aus dem Icy-Veins-Rechner
-- Echter Link von Max: jedes Zeichen ist ein Punkt, alle Zeichen sind in der Tabelle bekannt
local IV = "https://www.icy-veins.com/wow-forever/rogue-talent-calculator#tc-iihhhmmmpp66nnjrvvwwwSStuuuuusssssx2222233377555c8a~70755-6b631983"
local ivp = ns.Model.ParseIcyVeins(IV)
check(ivp and ivp.class == "rogue" and #ivp.order == 51, "Icy-Veins-Link gelesen (Klasse, 51 Punkte, Version abgeschnitten)")
local known, perNode = true, {}
for ch in ivp.order:gmatch(".") do
	local id = ns.ICY_VEINS.rogue[ch]
	if not id then known = false else perNode[id] = (perNode[id] or 0) + 1 end
end
check(known and perNode[113635] == 2 and perNode[105724] == 1, "Alle Zeichen bekannt (Dual Wield Specialization 2×, Adrenaline Rush 1×)")
local classes, ids, dupes = 0, {}, 0
for _, map in pairs(ns.ICY_VEINS) do
	classes = classes + 1
	for _, id in pairs(map) do if ids[id] then dupes = dupes + 1 end; ids[id] = true end
end
check(classes == 9 and dupes == 0, "Tabelle für alle 9 Klassen, jede TraitNodeID nur einmal")
check(not ns.Model.ParseIcyVeins("https://www.wowhead.com/forever/talent-calc/rogue/500051-5"), "Wowhead-Link ist kein Icy-Veins-Link")

-- Import gegen den Mock-Baum (eigene Zuordnung für die Mock-Talente)
local realRogue = ns.ICY_VEINS.rogue
ns.ICY_VEINS.rogue = { a = 101, b = 102, c = 103, d = 201, x = 9999 }
setSteps({})
ns.DoImport("https://www.icy-veins.com/wow-forever/rogue-talent-calculator#tc-aaaaaccdb~70755-6b631983")
check(nodes(ns:GetSteps(1)) == "101,101,101,101,101,103,103,201,102" and lastChat():match("imported: 9/51"), "Icy Veins: Reihenfolge genau übernommen")
check(ns:GetSequence(1).name == "ICV-Assassination" and POPUP == "MJTALENTSEQUENCE_NAME_IMPORT", "Icy Veins in leere Sequenz: Name „ICV-<Baum>“ und Namensfrage")
CancelPopup()
check(ns:GetSequence(1).name == "ICV-Assassination", "Abbrechen behält den Standardnamen")
ns.DoImport("#tc-aaaaab")
check(POPUP == "MJTALENTSEQUENCE_IMPORT_REPLACE", "Ohne Klasse im Link: eigene Klasse, Rückfrage beim Ersetzen")
AcceptPopup()
check(nodes(ns:GetSteps(1)) == "101,101,101,101,101,102" and ns:GetSequence(1).name == "ICV-Assassination" and POPUP ~= "MJTALENTSEQUENCE_NAME_IMPORT", "Ersetzt, Name bleibt, keine Namensfrage")
local n6 = #ns:GetSteps(1)
ns.DoImport("https://www.icy-veins.com/wow-forever/druid-talent-calculator#tc-aaaaa")
check(lastErr():match("different class") and #ns:GetSteps(1) == n6, "Icy Veins andere Klasse: abgelehnt")
ns.DoImport("https://www.icy-veins.com/wow-forever/rogue-talent-calculator#tc-aaZ")
check(lastErr():match("doesn't know yet") and #ns:GetSteps(1) == n6, "Unbekanntes Zeichen: abgelehnt mit Hinweis aufs Update")
ns.DoImport("https://www.icy-veins.com/wow-forever/rogue-talent-calculator#tc-ax")
check(lastErr():match("match your talent tree"), "Talent nicht im Baum: abgelehnt")
ns.DoImport("https://www.icy-veins.com/wow-forever/rogue-talent-calculator#tc-aaaaaa")
check(lastErr():match("match your talent tree"), "Mehr Ränge als möglich: abgelehnt")
ns.DoImport("https://www.icy-veins.com/wow-forever/rogue-talent-calculator#tc-caaaaa")
check(lastErr():match("breaks the talent rules at level 10") and #ns:GetSteps(1) == n6, "Regelverstoß: abgelehnt mit Stufe")
ns.ICY_VEINS.rogue = realRogue

---------------------------------------------------------------- 1.2.0: Vorschau der Sequenz im Baum
tf:SetTab(1); tf:Show(); Flush()
PURCHASED = { [102] = 2 }
setSteps(S({ 101, 5 }, { 103, 2 }, { 201, 1 }))
SetSetting("minimal", true); Flush()
ns.bar:OpenMenu(bar.SettingsButton)
check(MENU["Preview sequence in the tree"] and not MENU["Preview sequence in the tree"].get(), "Vorschau im Menü")
MENU["Preview sequence in the tree"].set()
check(Rec:IsPreviewing() and not Rec:IsRecording() and lastChat():match("Preview on"), "Vorschau startet mit Hinweis")
check(bar.ModeHint:IsShown() and bar.ModeHint:GetText():find("Esc: end preview", 1, true), "Leiste zeigt in der Vorschau, wie man sie beendet")
check(MJTalentSequenceBar:IsShown() and not MJTalentSequenceSide:IsShown() and bar.PreviewTint:IsShown() and not bar.RecTint:IsShown(), "Vorschau nutzt die volle Leiste, blau getönt")
st, o = state(101)
check(st == "maxed" and o.Level:GetText() == "10-14" and o.Spend:GetText() == "5", "Geplantes Talent: voll, Stufen 10-14")
st, o = state(103)
check(st == "normal" and o.Level:GetText() == "15-16", "Teilweise geplant: Rang 2, Stufen 15-16")
st, o = state(102)
check(st == "disabled" and o.Level:GetText() == "" and o.Learned:GetText() == "2", "Nicht geplant: ausgegraut, schon gelernt sichtbar")
check(FIND_OVERLAY(201).Level:GetText() == "17", "Andere Bäume ebenso")
-- Klick auf ein Talent im Baum nimmt nichts auf
local before = #ns:GetSteps(1)
FIND_OVERLAY(105):GetScript("OnClick")(FIND_OVERLAY(105), "LeftButton")
FIND_OVERLAY(101):GetScript("OnClick")(FIND_OVERLAY(101), "RightButton")
check(#ns:GetSteps(1) == before, "Klicks im Baum ändern in der Vorschau nichts")
-- Stand bis zu einem Symbol
ns.bar.slots[1]:GetScript("OnClick")(ns.bar.slots[1], "LeftButton")
check(Rec.previewUpto == 5 and state(103) == "disabled" and FIND_OVERLAY(103).Level:GetText() == "" and ns.bar.slots[2].Icon._alpha == 0.35, "Klick auf Symbol: Stand bis Stufe 14, spätere blasser")
ns.bar.slots[1]:GetScript("OnClick")(ns.bar.slots[1], "LeftButton")
check(Rec.previewUpto == nil and state(103) == "normal", "Nochmal: ganze Sequenz")
-- Esc beendet, Blizzard-Teile wieder sichtbar
Rec.keyFrame:GetScript("OnKeyDown")(Rec.keyFrame, "ESCAPE")
check(not Rec:IsPreviewing() and not FIND_OVERLAY(101) and tf.buttons[101].SpendText._alpha == 1 and MJTalentSequenceSide:IsShown(), "Esc beendet Vorschau, alles zurückgesetzt, wieder kompakt")
-- Aufnahme beendet die Vorschau, Tab-Wechsel / Fenster schließen / Kampf ebenso
Rec:StartPreview(); Rec:Start()
check(Rec:IsRecording() and not Rec:IsPreviewing() and not bar.PreviewTint:IsShown(), "Aufnahme beendet die Vorschau")
Rec:Stop()
Rec:StartPreview(); tf:SetTab(2); Flush()
check(not Rec:IsPreviewing() and not FIND_OVERLAY(101), "Tab-Wechsel beendet die Vorschau")
tf:SetTab(1); Flush()
Rec:StartPreview(); tf:Hide()
check(not Rec:IsPreviewing(), "Fenster schließen beendet die Vorschau")
tf:Show(); Flush()
Rec:StartPreview(); COMBAT = true; FireEvent("PLAYER_REGEN_DISABLED")
check(not Rec:IsPreviewing(), "Kampf beendet die Vorschau")
Rec:StartPreview()
check(not Rec:IsPreviewing() and lastErr():match("combat"), "Vorschau im Kampf abgelehnt")
COMBAT = false
SetSetting("minimal", false); Flush()
PURCHASED = {}
ns.bar:Refresh()

---------------------------------------------------------------- 1.2.0: Review – Rückfragen treffen immer die gezeigte Sequenz
tf:SetTab(1); tf:Show(); Flush(); ResetPopups()
while #ns:Sequences() > 1 do ns:DeleteSequence(#ns:Sequences()) end
local A = ns:GetSequence(1)
A.name = "A"; setSteps(S({ 101, 5 }))
local B = ns.cdb.sequences[ns:AddSequence("B", S({ 102, 3 }))]
-- Leeren-Rückfrage für A offen, dann auf B gewechselt: Bestätigen leert A, nicht B
ns.bar:OpenMenu(bar.SettingsButton)
seqItem("A", "Clear…").fn()
ns:SetActiveSequence(1, ns:IndexOfSequence(B)); ns.bar:Refresh()
AcceptPopup()
check(#A.steps == 0 and #B.steps == 3, "Offene Leeren-Rückfrage leert die Sequenz, deren Namen sie zeigt")
-- Umbenennen erneut geöffnet (für eine andere Sequenz): die alte Rückfrage wird abgebrochen, nur B ändert sich
ns:SetActiveSequence(1, ns:IndexOfSequence(A)); ns.bar:OpenMenu(bar.SettingsButton)
seqItem("A", "Rename…").fn()
ns:SetActiveSequence(1, ns:IndexOfSequence(B)); ns.bar:OpenMenu(bar.SettingsButton)
seqItem("B", "Rename…").fn()
check(#POPUPS == 1 and POPUP_FRAME:GetEditBox():GetText() == "B", "Zweites Umbenennen ersetzt das erste")
AcceptPopup("B2")
check(A.name == "A" and B.name == "B2", "Nur die zuletzt gezeigte Sequenz umbenannt")
-- Löschen-Rückfrage für eine inzwischen gelöschte Sequenz: tut nichts
local C = ns.cdb.sequences[ns:AddSequence("C", {})]
ns:SetActiveSequence(1, ns:IndexOfSequence(C)); ns.bar:OpenMenu(bar.SettingsButton)
seqItem("C", "Delete…").fn()
ns:DeleteSequence(ns:IndexOfSequence(C))
local nSeq = #ns:Sequences()
AcceptPopup()
check(#ns:Sequences() == nSeq and ns:IndexOfSequence(A) and ns:IndexOfSequence(B), "Löschen einer schon gelöschten Sequenz: nichts passiert")
check(DELETE == "Delete" and StaticPopupDialogs.MJTALENTSEQUENCE_DELETE.button1 == DELETE, "Löschen-Knopf mit Blizzards Text")

-- Zwei Rückfragen gleichzeitig: Import-Ersetzen bleibt beim ursprünglichen Ziel
ns:SetActiveSequence(1, ns:IndexOfSequence(B)); ns.bar:Refresh()
ns.DoImport(URL)
check(POPUP == "MJTALENTSEQUENCE_IMPORT_REPLACE" and POPUP_TEXT:find('"B2"', 1, true), "Import fragt für B2")
ns:SetActiveSequence(1, ns:IndexOfSequence(A)); ns.bar:OpenMenu(bar.SettingsButton)
setSteps(S({ 101, 2 }))
seqItem("A", "Clear…").fn()
check(#POPUPS == 2 and POPUP == "MJTALENTSEQUENCE_CLEAR", "Zwei Rückfragen offen")
AcceptPopup()
check(#A.steps == 0 and POPUP == "MJTALENTSEQUENCE_IMPORT_REPLACE", "Leeren betrifft nur A, Import-Frage bleibt offen")
AcceptPopup()
check(#B.steps == 16 and #A.steps == 0 and ns:GetSequence(1) == B, "Ersetzen trifft B2 (gezeigt), nicht die inzwischen aktive A")
check(POPUP == nil, "Ersetzen fragt nicht nach einem Namen")

-- Import beendet eine laufende Aufnahme
ns:SetActiveSequence(1, ns:IndexOfSequence(A)); ns.bar:Refresh()
Rec:Start(); click(101)
check(Rec:IsRecording(), "Aufnahme läuft")
ns.DoImport(URL)
check(not Rec:IsRecording() and POPUP == "MJTALENTSEQUENCE_IMPORT_REPLACE", "Import beendet die Aufnahme vor der Rückfrage")
CancelPopup()
check(#A.steps == 1, "Abbrechen: Aufnahme gespeichert, nichts importiert")

-- Name nach Import: Enter speichert; danach keine weitere Rückfrage, Abweichung nur als Warnsymbol
setSteps({})
PURCHASED = { [101] = 5, [201] = 1 }
ns.DoImport(URL)
check(POPUP == "MJTALENTSEQUENCE_NAME_IMPORT", "Namensfrage nach Import")
EnterPopup("Mit Enter")
check(A.name == "Mit Enter" and POPUP == nil, "Enter speichert den Namen")
Flush()
check(POPUP == nil and bar.Warn:IsShown() and bar.Warn.mode == "warn", "Nach dem Import keine Anpassen-Rückfrage, nur das Warnsymbol")
ResetPopups()
ns.DoImport(URL)
AcceptPopup()
Flush()
check(POPUP == nil and bar.Warn:IsShown(), "Auch beim Ersetzen keine Anpassen-Rückfrage")
bar.Warn:GetScript("OnClick")(bar.Warn, "LeftButton")
check(POPUP == "MJTALENTSEQUENCE_ADJUST" and POPUP_DATA.seq == A and StaticPopupDialogs.MJTALENTSEQUENCE_ADJUST.button2 == "Keep as is",
	"Warnsymbol fragt für genau diese Sequenz, Knopf „So lassen“ statt „Abbrechen“")
CancelPopup()
PURCHASED = {}; ns.bar:Refresh()

-- Anpassen-Frage für eine inzwischen gelöschte Sequenz: nichts passiert
PURCHASED = { [101] = 5, [201] = 1 }
local D = ns.cdb.sequences[ns:AddSequence("D", S({ 101, 5 }, { 102, 5 }, { 201, 1 }))]
ns:SetActiveSequence(1, ns:IndexOfSequence(D)); ns.bar:Refresh()
bar.Warn:GetScript("OnClick")(bar.Warn, "LeftButton")
check(POPUP == "MJTALENTSEQUENCE_ADJUST", "Anpassen-Frage für D")
ns:DeleteSequence(ns:IndexOfSequence(D))
local nBefore = #ns:Sequences()
AltPopup()
check(#ns:Sequences() == nBefore, "Gelöschte Sequenz: Anpassen legt nichts an")
PURCHASED = {}; ns.bar:Refresh()

-- Tooltip und Anzeige legen keine Sequenz an (Secondary ohne Sequenz)
ns.cdb.active[2] = nil
local nS = #ns:Sequences()
tf:SetTab(2); Flush()
bar.RecordButton:GetScript("OnEnter")(bar.RecordButton)
bar.SettingsButton:GetScript("OnEnter")(bar.SettingsButton)
check(#ns:Sequences() == nS and ns.cdb.active[2] == nil and bar.Empty:IsShown(), "Leere Spec: Anzeigen und Tooltips legen nichts an")
ns.bar:OpenMenu(bar.SettingsButton)
check(not MENU["Preview sequence in the tree"].enabled and MENU["Preview sequence in the tree"]:TooltipText() == "The sequence is empty.", "Vorschau ohne Sequenz ausgegraut, mit Grund")
check(#ns:Sequences() == nS, "Auch das Menü legt nichts an")
tf:SetTab(1); Flush()

-- Menü gehört dem Talentfenster; Zahnrad der Seitenleiste öffnet statt zu schließen
MENU_OPEN = false
bar.SettingsButton:GetScript("OnClick")(bar.SettingsButton, "LeftButton")
check(MENU_OPEN and MENU_OWNER == tf, "Menü am Talentfenster verankert")
MJTalentSequenceSide.SettingsButton:GetScript("OnClick")(MJTalentSequenceSide.SettingsButton, "LeftButton")
check(MENU_OPEN and ns.bar.menuOwner == MJTalentSequenceSide.SettingsButton, "Anderer Knopf: Menü neu geöffnet, nicht geschlossen")
MENU_OPEN = false

-- Betrachten eines anderen Spielers beendet die Vorschau
setSteps(S({ 101, 5 }))
Rec:StartPreview()
check(Rec:IsPreviewing(), "Vorschau läuft")
tf.IsInspecting = function() return true end
ns.bar:Refresh(); Flush()
check(not Rec:IsPreviewing() and not MJTalentSequenceBar:IsShown(), "Betrachten (Inspect): Vorschau beendet, Leiste aus")
tf.IsInspecting = function() return false end
ns.bar:Refresh(); Flush()

-- Aufnahme-Knopf: Tooltip-Titel nach Zustand
local function recTitle()
	local t
	local old = GameTooltip.SetText
	GameTooltip.SetText = function(_, s) t = s end
	bar.RecordButton:GetScript("OnEnter")(bar.RecordButton)
	GameTooltip.SetText = old
	return t
end
setSteps({})
check(recTitle() == "Record sequence", "Tooltip: leer -> Aufnehmen")
setSteps(S({ 101, 5 }))
check(recTitle() == "Continue recording (5/51)", "Tooltip: teilweise -> Fortsetzen mit Stand")
Rec:Start()
check(recTitle():match("^Finish recording"), "Tooltip: während Aufnahme -> Beenden")
Rec:Stop()
check(lastChat():find('Sequence "Mit Enter" saved: 5/51', 1, true), "Ende der Aufnahme nennt die Sequenz")

---------------------------------------------------------------- 1.2.0: Rückmeldungen aus Max' Ingame-Test
-- Klickflächen erben Blizzards Ausblenden gesperrter Talente nicht (sonst scheint das echte Talent durch)
setSteps(S({ 101, 5 }))
Rec:StartPreview()
local o101 = FIND_OVERLAY(101)
check(o101 and o101._ignoreParentAlpha == true and FIND_OVERLAY(109)._ignoreParentAlpha == true, "Vorschau: Overlays ignorieren Blizzards Alpha")
Rec:StopPreview()
Rec:Start()
check(FIND_OVERLAY(103)._ignoreParentAlpha == true, "Aufnahme: Overlays ignorieren Blizzards Alpha")
Rec:Stop()

-- Zahnrad und Aufnahme-Knopf in der vollen Leiste etwa gleich groß
check(bar.SettingsButton._h == 30 and bar.SettingsButton.Icon._w == 16, "Volle Leiste: Zahnrad halbe Höhe, größeres Symbol")

-- Hinweise bleiben einzeilig: lang, sonst kurz, sonst nichts
bar.Track:SetWidth(1200)
Rec:StartPreview()
check(bar.ModeHint:GetText() == "Preview  ·  Click an icon: tree up to that level  ·  Esc: end preview", "Breite Leiste: ganzer Vorschau-Hinweis")
bar.Track:SetWidth(200)
ns.bar:Refresh()
check(bar.ModeHint:GetText() == "Esc: end preview", "Schmale Leiste: nur die Kurzform (" .. tostring(bar.ModeHint:GetText()) .. ")")
bar.Track:SetWidth(130)
ns.bar:Refresh()
check(bar.ModeHint:GetText() == "", "Kein Platz: kein Hinweis statt umgebrochener Zeilen")
Rec:StopPreview()
bar.Track:SetWidth(170)
Rec:Start()
check(ns.bar.placeholder.Hint:GetText() == "Esc: finish", "Aufnahme bei wenig Platz: Kurzform")
Rec:Stop()
bar.Track:SetWidth(0)

-- Töne: einer pro Aktion, keiner, wo Menü oder Rückfrage schon selbst klicken
SOUNDS = {}
bar.RecordButton:GetScript("OnClick")(bar.RecordButton, "LeftButton")
check(Rec:IsRecording() and #SOUNDS == 1, "Aufnahme-Knopf: genau ein Ton")
SOUNDS = {}
Rec.keyFrame:GetScript("OnKeyDown")(Rec.keyFrame, "ESCAPE")
check(not Rec:IsRecording() and #SOUNDS == 1, "Esc: genau ein Ton")
SOUNDS = {}
ns.bar:OpenMenu(bar.SettingsButton)
MENU["Preview sequence in the tree"].set()
check(Rec:IsPreviewing() and #SOUNDS == 0, "Vorschau übers Menü: kein eigener Ton (das Menü klickt schon)")
Rec:StopPreview()
setSteps(full)
SOUNDS = {}
bar.RecordButton:GetScript("OnClick")(bar.RecordButton, "LeftButton")
check(POPUP == "MJTALENTSEQUENCE_OVERWRITE" and #SOUNDS == 0, "Volle Sequenz: Rückfrage ohne zusätzlichen Ton")
AcceptPopup()
check(Rec:IsRecording() and #SOUNDS == 0, "Aufnahme aus der Rückfrage: kein zusätzlicher Ton")
Rec:Stop()

-- Untermenü je Sequenz: verwalten, ohne sie vorher auszuwählen
ResetPopups()
while #ns:Sequences() > 1 do ns:DeleteSequence(#ns:Sequences()) end
local X = ns:GetSequence(1); X.name = "X"; setSteps(S({ 101, 3 }))
local Y = ns.cdb.sequences[ns:AddSequence("Y", S({ 102, 2 }))]
ns.bar:OpenMenu(bar.SettingsButton)
local order = table.concat(MENU_ORDER, "|")
check(not order:find("Manage sequences", 1, true) and order:find("New empty sequence", 1, true), "Kein „Sequenzen verwalten“ mehr, „Neue leere Sequenz“ direkt im Menü")
check(seqItem("Y", "Copy") and seqItem("Y", "Rename…") and seqItem("Y", "Clear…") and seqItem("Y", "Delete…"), "Jede Sequenz hat ihr Untermenü")
seqItem("Y", "Rename…").fn()
AcceptPopup("Y neu")
check(Y.name == "Y neu" and ns:GetSequence(1) == X, "Umbenennen über das Untermenü, aktive Sequenz bleibt")
ns.bar:OpenMenu(bar.SettingsButton)
seqItem("Y neu", "Copy").fn()
local Yc = ns:GetSequence(1)
check(Yc.name == "Y neu (copy)" and #Yc.steps == 2 and Yc.steps[1].node == 102, "Kopieren kopiert genau diese Sequenz und aktiviert die Kopie")
ns.bar:OpenMenu(bar.SettingsButton)
seqItem("X", "Clear…").fn()
check(POPUP_TEXT:find('"X"', 1, true), "Leeren fragt mit dem Namen der Sequenz aus dem Untermenü")
AcceptPopup()
check(#X.steps == 0 and #Yc.steps == 2, "Nur X geleert")
ns.bar:OpenMenu(bar.SettingsButton)
check(not seqItem("X", "Clear…").enabled and not seqItem("X", "Copy").enabled and seqItem("X", "Copy"):TooltipText() == "The sequence is empty.", "Leere Sequenz: Kopieren/Leeren grau mit Grund")
seqItem("X", "Delete…").fn()
AcceptPopup()
check(not ns:IndexOfSequence(X) and ns:GetSequence(1) == Yc, "Löschen über das Untermenü")
-- Auswahl einer Sequenz mit Untermenü schließt das Menü (sonst bleibt die alte Auswahl markiert stehen)
ns.bar:OpenMenu(bar.SettingsButton)
local selY
for _, t in ipairs(MENU_ORDER) do if t:sub(1, 7) == "Y neu  " then selY = MENU[t] end end
check(selY and selY.radio and next(selY.children) and selY.respondIfSubmenu == true, "Sequenz mit Untermenü darf auf Klick reagieren (Menü schließt, keine veraltete Auswahl)")
check(StaticPopupDialogs.MJTALENTSEQUENCE_IMPORT.text:find("Copy Link", 1, true) and StaticPopupDialogs.MJTALENTSEQUENCE_IMPORT.text:find("address bar", 1, true), "Import-Dialog sagt, woher die Links kommen")
check(#ERRORS == 1, "Keine Lua-Fehler im ganzen Szenario")
