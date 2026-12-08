# MJ Talent Sequence – Konzept (vorher MJTalentPath)

Talent-Reihenfolge (Leveling Path) direkt im Forever-Talentfenster aufnehmen und beim Leveln abarbeiten.
Seit 06.12.2026 öffentlich auf CurseForge (Name so gewählt, dass man es über „Talent“ findet; „Talent Sequence“
allein ist auf CurseForge schon ein Classic-Addon).

## Idee (Max)
- Leiste unter dem Talentfenster; links ein schmaler senkrechter Aufnahme-Knopf in Bronze, rot pulsierend nur
  während der Aufnahme. Kein Status-Text.
- Während der Aufnahme Talente anklicken → Reihenfolge. Esc beendet, nach 51 Punkten (Stufe 10–60) automatisch.
- Pro Charakter und pro Spec (Primary/Secondary) gespeichert.
- Sperren müssen für alle Klassen stimmen → nur aus den Baumdaten des Spiels ableiten, nie schätzen.
- **Während der Aufnahme zeigt der Baum den geplanten Stand** (Wunsch 06.12.): gesperrte Talente (zu wenig Punkte
  im Baum) ausgegraut, wie im Spiel.
- Leuchten (Leiste + Baum) nur bei freiem Talentpunkt; schon gelernte Talente zählen als erledigt.
- „Minimal Footprint“: kleine Seitenleiste mit Aufnahme-Knopf und den nächsten zwei Talenten.
- Tooltips per Shift-Klick oder Einstellung abschaltbar.
- Verworfen: Screenshot-Bilder im Spiel (Addons können keine Bilder aus der Zwischenablage laden).

## Technik
- Talentfenster = `PlayerSpellsFrame.TalentsFrame` (Blizzard_PlayerSpells, LoadOnDemand), Camelot-Variante auf
  **C_Traits**. Quelle: wow-ui-source Branch `forever` (`Blizzard_PlayerSpells/Camelot`, `Blizzard_SharedTalentUI`).
- Tabs: `primarySpecTabID`/`secondarySpecTabID`, Config pro Tab über
  `C_SpecializationInfo.GetCombatConfigIDForSpecGroup(tabID)` (nil = Spec hat noch keinen Baum → keine Aufnahme).
- Bäume: `C_Traits.GetGroupDisplayInfoByTreeID`; als Baum zählt die Gruppe mit Baum-Überschrift (Vigor-Fix).
- Rangstand: `ranksPurchased` (inkl. noch nicht übernommener Änderungen), freie Punkte:
  `GetTreeCurrencyInfo(configID, treeID, false)[1].quantity`.
- Regeln (Core/Model.lua), **nur gegen die aufgenommenen Punkte** (Bug 06.12.: echte Punkte wurden mitgezählt):
  - Schwelle im eigenen Baum = höchster Wert aus drei Quellen (Ingame 06.12.: nur über Positionen blieb alles offen –
    vermutlich weil versteckte Buttons ohne Position den Weg abgeschaltet haben):
    a) Reihe × 5. Position aus `posY` (im Client vorhanden, Raster 600, oberste Reihe 2130 – Ingame-Tooltip 06.12.),
       sonst Bildschirmhöhe der sichtbaren Buttons; nie gemischt. Das Raster (oberste Reihe + Abstand) wird an den
       exakten/gemerkten Werten geeicht (zwei verschiedene Schwellen genügen, alle bekannten müssen passen); nur ohne
       solche Werte geometrisch (Abstand ≥ halber Median, oberste Reihe = oberste Position mit ≥ 2 Talenten).
       Die erste Version (kleinste Lücke, 3 % Toleranz) wurde im Spiel von einem Ausreißer-Button ausgehebelt.
    b) exakt aus dem Spiel bei noch geschlossener Reihe: Restmenge + echte Punkte im Baum (nur glatte 5er),
    c) gemerkt je Bedingung (`MJTalentSequenceDB.gateCache[condID]`, accountweit) – jede Reihe hat im Spiel eine eigene
       Bedingung (Jäger BM: 42818/42817/42816/…), so stimmt es auch bei schon offenen Reihen.
    Alt-Tooltip zeigt alle drei Werte und die Positionsquelle.
  - **`spentAmountRequired` ist die Restmenge** (`TALENT_FRAME_GATE_TOOLTIP_FORMAT` = „Spend %d more points to unlock
    this row“) und hängt vom echten Stand ab. Daraus kam der Fehler – und auch die frühere falsche Annahme
    „Vigor braucht nur 10“ (Vigor ist das 31-Punkte-Talent, Schwelle 30). Nur noch für `/mjts check`.
  - Pfeile: `RequiredForAvailability` = alle Quellen, `SufficientForAvailability` = eine, jeweils Maximalrang.
  - Max. Rang, 51 Punkte gesamt. Keine Kalibrierung am echten Zustand mehr.
  - `/mjts check`: erfüllt laut Spiel ⇔ genug echte Punkte im Baum; offene Schwelle: echte Punkte + Restmenge = Schwelle;
    Pfeile gegen `meetsEdgeRequirements`.
- Dual Spec: Reihenfolge je Spec-Gruppe (Tab-ID = Spec-Gruppe); Leiste zeigt immer den angesehenen Tab, das Leuchten
  nur für die aktive Spec; Aktualisierung bei `ACTIVE_TALENT_GROUP_CHANGED`/`ACTIVE_PLAYER_SPECIALIZATION_CHANGED`/
  `PLAYER_TALENT_UPDATE` (nur registriert, wenn der Client das Event kennt).
- Kompakt-Modus: Rahmen der Seitenleiste wird mit der Höhe skaliert (Ecken sonst höher als die leere Leiste),
  Platzhalter bei leerer Reihenfolge.
- Aufnahme ohne echtes Skillen: eigene Klickflächen über den Talent-Buttons (Links = Punkt, Rechts = zurück).
  Jede Klickfläche zeichnet den geplanten Zustand wie Blizzards `CalculateVisualState`/`ApplyVisualState`:
  `maxed` gelb, `selectable` grün (Rangzahl grün, auch 0), `normal` gelb, `locked` (Schwelle) Atlas
  `talents-node-square-locked` + entsättigt + Abdunklung 0.7, `disabled` (Voraussetzung) grau + entsättigt + 0.25.
  Blizzards echte Rangzahl (+Schatten), Leuchten, SelectableIcon, Ghost und die Schwellen-Kästchen (`gatePool`)
  werden per Alpha ausgeblendet und beim Ende exakt zurückgesetzt. Alt halten = Rohdaten im Tooltip.
- Gespeicherte Reihenfolge wird bei jedem Zeichnen gegen den Baum geprüft (`Model.Validate`): unmögliche Schritte rot
  mit Grund, unbekannte Talente nie „nächstes“.
- Leuchten nur, wenn `unspent > 0` und das Spiel das Talent kaufen lässt (`canPurchaseRank`).
- Esc: Keyboard-Frame (FULLSCREEN_DIALOG) mit `SetPropagateKeyboardInput`; Aufnahme endet bei Kampfbeginn,
  Tab-Wechsel und Schließen des Fensters. `MODIFIER_STATE_CHANGED` nur während der Aufnahme registriert.
- Fehlerisolierung: `Bar:Refresh` läuft in `ns.SafeCall` – bei einem Fehler verschwindet die Leiste, der Fehler
  geht einmal an `geterrorhandler()` (BugSack).
- Einstellungen: native Settings-API, alle Wege über `ns.SetOption` (Seite bleibt synchron).

## 1.1.0 – Import, Bearbeiten, gelernte Talente (Wünsche 07.12.)
- **Wowhead-Import** (`Model.ParseWowhead`/`ImportWowhead`, Menü + `/mjts import`): Link
  `…/talent-calc/<klasse>/<präfix><ränge>-<ränge>-<ränge>[_…]/<reihenfolge>`. Ränge: eine Ziffer je Talent, pro Baum nach
  Reihe, dann Spalte. Reihenfolge: Ziffer = Baum, Buchstabe = Talent (Alphabet `abcdefghjkmnpqrstvwz…`), klein = 1 Punkt,
  groß = bis Endrang. Quelle: MIT-Addon „Talent Sequence“ (Fusionpit), am echten Druiden-Link von Max geprüft
  (51 Punkte, alle Endränge stimmen; 20. Talent = `z`). Zuordnung zum Baum im Spiel: sichtbare Talente je Baum nach
  (Reihe, `posX`) sortiert, Bäume in Überschriften-Reihenfolge. Abbruch statt Halbimport bei: anderer Klasse, Rang >
  Maximalrang, Reihenfolge ≠ Endränge, Regelverstoß (mit Stufe). Icy Veins: noch offen (Beispiel-Link nötig).
- **Bearbeiten** (Max' Wahl: Einfügemarke): während der Aufnahme Klick auf ein Symbol = Marke davor (nochmal = weg),
  Klick auf das +-Feld = hinten anfügen, Rechtsklick auf Symbol = dessen letzten Punkt entfernen, Rechtsklick im Baum =
  Schritt vor der Marke zurück. Einfügen prüft Regeln am Stand vor der Marke + Gesamt-Maximalrang + 51; Entfernen wird
  abgelehnt, wenn ein späterer, bisher gültiger Schritt ungültig würde. Baum zeigt den Stand an der Marke, Symbole
  hinter der Marke blasser, goldene Markenlinie. Vollständige Reihenfolge: Rückfrage Bearbeiten / Neu aufnehmen / Abbrechen.
- **Schon gelernt** (Max' Wahl: kleine Markierung): blaues Rang-Abzeichen oben links am Talent während der Aufnahme,
  Tooltip „Schon gelernt: x/y“.

## 1.2.0 – Mehrere Sequenzen, Zahnrad-Menü (Wünsche 08.12.)
- **Mehrere Sequenzen pro Charakter** („Playground“ zum Testen, Respec-Pläne): `MJTalentSequenceCharDB.sequences =
  { {name, steps}, … }`, `active[1|2]` = Index je Spec-Gruppe. Bäume gehören zur Klasse, deshalb kann jede Spec jede
  Sequenz nutzen (auch beide dieselbe). Fehlt die Auswahl einer Spec, wird beim ersten Zugriff eine leere
  „Primary“/„Secondary“ angelegt (so bleibt das alte Verhalten „jede Spec hat ihre eigene“ der Standard).
  Namen: max. 40 Zeichen, Steuer-/Farbcodes (`|`) entfernt, doppelte (ohne Groß/Klein) bekommen „ 2“, „ 3“ ….
  Löschen: nur mit Rückfrage und nie die letzte; Specs, die sie benutzt haben, wechseln auf eine andere (nicht auf
  die der anderen Spec). Wechsel/Löschen beendet eine laufende Aufnahme.
- **Umstellung** beim Laden: `specs[1|2].steps` (1.0/1.1) → Sequenzen „Primary“/„Secondary“, `specs` wird entfernt,
  `version = 2`. Die MJTalentPath-Übernahme läuft über denselben Weg.
- **Zahnrad-Knopf** (`QuestLog-icon-setting`, bronze getönt) als schmaler Balken über dem Aufnahme-Knopf, in der
  Leiste und in der Seitenleiste. Klick öffnet/schließt das Menü (`HandlesGlobalMouseEvent`, sonst schließt Blizzards
  Menü beim Mausdruck und der Klick öffnet es gleich wieder). Shift-Klick = Tooltips.
- **Aufnahme-Knopf nur noch Linksklick.** Fehler (Max 08.12.): Rechtsklick fürs Menü hat manchmal die Rückfrage
  „vollständig – bearbeiten/neu aufnehmen?“ ausgelöst, also `Rec:Start`. Ursache nicht sicher reproduziert;
  vermutlich der Klick zum Schließen des Menüs, der auf dem Aufnahme-Knopf landete. Getrennte Knöpfe lösen das.
- **Menü statt Blizzard-Einstellungen** (das Einstellungsfenster schließt das Talentfenster): Sequenzen (Auswahl),
  „Sequenz verwalten“ (neu, kopieren, umbenennen, leeren, löschen; seit dem Ingame-Test als Untermenü je Sequenz), Wowhead-Import, Regel-Prüfung, Minimal Footprint,
  Tooltips. Die Blizzard-Seite bleibt für `/mjts` und das AddOn-Menü.
- Import in eine nicht leere Sequenz: *Ersetzen* (Name bleibt) oder *Neue Sequenz*. Neue oder bisher leere Sequenz:
  Standardname `WH-<Baum>` bzw. `ICV-<Baum>` (Baum mit den meisten Punkten, Name aus dem Spiel) und gleich die
  Umbenennen-Frage (Wunsch Max 08.12.).
- **Abgleich mit der echten Skillung** (Wunsch 08.12.: „wir ändern die Reihenfolge nicht, füllen nur die Lücken“):
  `Model.Adjust` – vorne alle schon gelernten Punkte in der Reihenfolge der Sequenz, Punkte, die die Sequenz nicht
  enthält (nach Baum, Reihe, Spalte), werden gierig dort eingeordnet, wo die Regeln sie zuerst erlauben; dahinter der
  Rest der Sequenz unverändert, über 51 fällt hinten weg. Der Rest kann dadurch nie ungültig werden (vor jedem
  Rest-Schritt stehen mindestens dieselben Punkte wie vorher). Abweichung = Ergebnis ≠ Sequenz; Reihenfolge
  innerhalb der gelernten Punkte ist egal. Anzeige: Warnsymbol (`services-icon-warning`) rechts in der Leiste bzw.
  unten in der Seitenleiste, nie während der Aufnahme, nicht bei leerer Sequenz. Klick → Rückfrage *Anpassen* /
  *Neue Sequenz* („… (angepasst)“) / *Abbrechen*. Nach Wechsel, Kopie und Import wird bei Abweichung sofort gefragt.
  Unbekannte Talente in der Sequenz → kein Anpassen (rot markiert wie bisher).
- **Option „Automatisch an meine Skillung anpassen“** (`autoAdjust`, Standard aus; Menü + Einstellungsseite): Die Leiste
  zeigt das Ergebnis von `Model.Adjust`, die gespeicherte Sequenz bleibt unverändert (Max: „abweichen, aber die
  Sequenz behalten“). Keine Warnung, keine Rückfrage; Aufnahme zeigt immer die gespeicherte Sequenz.
  Record-Tooltip nennt die angepasste Anzeige.
- **Wowhead-Link ohne Reihenfolge** (`Model.WowheadRanks` + `Model.GenerateOrder`): Mehrere Bäume mit Punkten →
  kleines Menü „Mit welchem Baum beginnen?“ (mit Punktzahl). Bäume nacheinander (gewählter, dann nach Punkten). Im Baum
  je Punkt das erste Erlaubte nach Rangfolge: 1. Endrang 1 (Fähigkeiten/Capstones), 2. Talente mit Voraussetzung,
  3. Voraussetzungen offener Talente, 4. angefangene fertig machen, 5. Reihe, dann Spalte. Faustregel nach Max'
  Wunsch; kein Abbild eines Guides. Bleibt ein Endrang unerreichbar → Abbruch; Ergebnis wird zusätzlich validiert.
- **Icy-Veins-Import** (`Model.ParseIcyVeins`/`ImportIcyVeins`, Daten `Core/IcyVeinsData.lua`): Link
  `…/wow-forever/<klasse>-talent-calculator#tc-<Zeichen>~<version>`; jedes Zeichen = ein Punkt in Vergabe-Reihenfolge.
  Die Zeichen (`urlId`) sind **nicht** aus der Position ableitbar (z. B. Schurke „R“ = Relentless Strikes), stehen aber
  mit der `nodeId` (= TraitNodeID) im JSON des Rechners. Geprüft 08.12.: über alle 22 Versionen und 9 Klassen nie
  geändert → feste Tabelle im Addon. Abbruch bei unbekanntem Zeichen (Hinweis „Addon aktualisieren“), Talent nicht im
  Baum, Rang zu hoch, Regelverstoß. Ohne Klasse im Link (nur `#tc-…`) gilt die eigene.
  Tabelle neu erzeugen (Browser-Konsole auf icy-veins.com, dort sind die Dateien erreichbar):
  `base="https://static.icy-veins.com/r2/icydb/wowf/talents"`, `index.json` → `latest`/`versions`, je Klasse
  `<base>/<version>/<klasse>.json` → `talentGroups[].talents[]` mit `urlId` und `nodeId`; über alle Versionen auf
  Widersprüche prüfen, dann als `ns.ICY_VEINS[klasse][urlId] = nodeId` eintragen.

- **Vorschau im Baum** (Wunsch 08.12.): Menü-Haken „Vorschau der Sequenz im Baum“. Nutzt die Overlays der Aufnahme:
  geplante Talente voll/teilweise mit Zielrang und Stufen („10-14“), alles andere ausgegraut, Klicks im Baum tun
  nichts. Klick auf ein Symbol der Leiste = Stand bis dort (spätere Symbole blasser), nochmal = ganze Sequenz.
  Leiste blau getönt mit Hinweis „Esc: Vorschau beenden“; endet bei Esc, Aufnahme, Tab-Wechsel, Fenster zu, Kampf,
  Inspect. Kompakt-Modus nutzt während der Vorschau die volle Leiste.
- **UX-Prüfung** (eigener Agent, 08.12., gegen Blizzard-UI-Konventionen, Ziel „nirgends raten müssen“): Einheitliche
  Begriffe („sequence“/„Sequenz“; „learned talents“/„gelernte Talente“), Menüeinträge nennen die Sequenz
  (*„Primary“ leeren…*), ausgegraute Einträge erklären den Grund im Tooltip, Knöpfe sagen, was sie tun (*Löschen und
  neu aufnehmen*, *Ersetzen*, *Als neue importieren*, *Diese anpassen* / *Kopie anpassen*), Menü gegliedert
  (Sequenzen · Verwalten · Vorschau/Import · Anzeige · Diagnose), Aufnahme-Tooltip je Zustand (aufnehmen /
  fortsetzen n/51 / bearbeiten / beenden), Esc-Hinweis auch bei schmalem Fenster, Chat nennt die Sequenz, Info-Symbol
  (blau) statt Warnung bei „angepasst anzeigen“ (Klick öffnet das Menü mit der Option). Bewusst nicht umgesetzt:
  Reihenfolge der Knöpfe in Rückfragen (Blizzard-Standard: Bestätigen links), Tastenkürzel, Gedankenstriche in Texten.
- **Code-Review** (08.12.): Rückfragen tragen ihre Sequenz als `data` (StaticPopup reicht sie an alle Callbacks
  weiter) – vorher konnte eine offene Rückfrage nach einem Wechsel die falsche Sequenz treffen, ein erneut geöffneter
  Dialog (Blizzard bricht den alten mit „override“ ab) den Zustand löschen, zwei Rückfragen sich gegenseitig stören.
  Import beendet Aufnahme/Vorschau; Ersetzen trifft die gezeigte Sequenz; Tooltips/Anzeige legen keine leere Sequenz
  mehr an (`PeekSequence`/`PeekSteps`); Bereinigen der Daten verschiebt die Auswahl mit; Menü gehört dem
  Talentfenster (`GetOpenMenu():GetOwnerRegion()`), damit es offen bleibt, wenn ein Haken die Leiste umschaltet;
  Inspect beendet Vorschau und Aufnahme.

- **Ingame-Test Max (08.12.), umgesetzt:** Overlays ignorieren Blizzards Alpha (`SetIgnoreParentAlpha`; gesperrte
  Talente sind halb ausgeblendet, das hat die Klickfläche geerbt → echtes Talent schien durch). Volle Leiste:
  Zahnrad und Aufnahme-Knopf je halbe Höhe. Hinweise in der Leiste nie umbrechen (`FitText`: lang → kurz → nichts,
  gemessen mit `GetUnboundedStringWidth`). Anpassen-Rückfrage: „So lassen“ statt „Abbrechen“. Töne: nur bei direkter
  Bedienung (Aufnahme-Knopf, Esc), nicht bei Menü/Rückfrage (die klicken selbst → klang doppelt); nach Import keine
  Anpassen-Rückfrage mehr (zu viele Fenster nacheinander), nur das Warnsymbol. Verwalten per Untermenü an jeder
  Sequenz (Radio mit Kindern – Blizzards Menü unterstützt das, Klick wählt weiter aus) statt „Sequenzen verwalten“.
  Import-Dialog/README/CurseForge erklären die Link-Herkunft; Hinweis „Standard-Talentfenster“.
  Nicht testbar bei Max: Fenster skalieren (geht im Forever-Client nicht), Dual Spec (noch nicht freigeschaltet).

## SavedVariables
- `MJTalentSequenceDB` (Account): `tooltips`, `minimal`, `autoAdjust`, `version`, `legacyImported`, `gateCache`.
- `MJTalentSequenceCharDB` (Charakter, `version = 2`): `sequences = { {name, steps = { {node, spell}, … }}, … }`,
  `active[1|2]` (Index), `legacyImported`. Bis 1.1 (`version = 1`): `specs[1|2].steps`.
- Übernahme aus MJTalentPath: `## OptionalDeps: MJTalentPath`; solange der alte Ordner (als Stub nur mit den
  SavedVariables) installiert ist, werden dessen Daten beim ersten Login je Charakter einmal übernommen.

## Testplan
- Ohne Spiel: `python tests/run.py` (eigenes Repo `maxcodingprj-tech/MJTalentsequence`; im Sammel-Repo
  `python tools/run_harness.py MJTalentSequence/tests/smoke_harness.lua MJTalentSequence`)
  (316 Prüfungen, inkl. Locales-Vollständigkeit).
- Ingame ab 1.2.0: **`docs/testplan.html`** (im Browser öffnen, Haken bleiben gespeichert) – alle Tests zum
  Abhaken plus Screenshot-Aufgaben für die CurseForge-Seite. Bei jeder neuen Funktion dort ergänzen.
- Ingame (BugSack offen):
  1. Login mit Stub → Chat-Hinweis „übernommen“, Leiste zeigt alte Reihenfolge.
  2. Neue Aufnahme auf einem Charakter mit schon vergebenen Punkten (Schwellen dürfen erst mit aufgenommenen Punkten
     aufgehen) und auf einem frischen Twink: Reihe 2 ausgegraut mit Schloss, nach 5 Punkten grün; Talent mit Pfeil
     grau, bis die Quelle voll ist; Esc beendet; echte Rangzahlen danach wieder da.
  3. `/mjts check` auf mehreren Klassen → „Rules match the game“.
  4. Level-up mit freiem Punkt → nächstes Talent leuchtet; Punkt verteilen (ohne Übernehmen) → Haken.
  5. Secondary-Tab, Minimal Footprint, Einstellungsseite, AddOn-Menü, Kampf während Aufnahme.
  6. (1.2.0) Nach `/reload`: alte Reihenfolge heißt „Primary“. Zahnrad öffnet/schließt das Menü (auch in der
     Seitenleiste); neue Sequenz, aufnehmen, zurückwechseln, kopieren, umbenennen (Umlaute), löschen; Secondary auf
     dieselbe Sequenz stellen; Rechtsklick auf den Aufnahme-Knopf tut nichts; Optik des Zahnrad-Balkens.
     Abgleich: Charakter mit Punkten, Sequenz kopieren und darin einen gelernten Punkt nach hinten verschieben →
     Warnsymbol, Anpassen; Sequenz mit fehlendem gelernten Talent → „nicht in der Sequenz“, Neue Sequenz.
     Option „Automatisch anpassen“ an/aus. Wowhead-Link ohne Reihenfolge (ein Baum / mehrere Bäume mit Auswahl),
     erzeugte Reihenfolge im Spiel auf Plausibilität prüfen. Icy-Veins-Link von Max (Schurke) importiert:
     funktioniert (08.12.) → `nodeId` = TraitNodeID im Spiel bestätigt.

## Stand
- 1.0.0 (06.12.2026): Review + Umbenennung, Ingame getestet (Schwellen, Kompakt-Modus), Smoke-Test grün.
  Auf CurseForge freigegeben am 07.12.2026 (Projekt-ID 1856355). Eigenes öffentliches Repo
  `maxcodingprj-tech/MJTalentsequence` (MIT), Logo von Max (`docs/logo.svg`), daraus auch das Addon-Icon
  `Media/icon.tga`; Release per Tag `v*` über BigWigs-Packager.
- 1.1.0 (07.12.2026): Wowhead-Import, Einfügemarke, Abzeichen „schon gelernt“. Smoke-Test grün (150 Prüfungen),
  bei Max eingespielt, **Ingame-Test und Tag `v1.1.0` stehen aus**.
- Ab 08.12.2026 Weiterentwicklung in Claude-Code-Sessions direkt in diesem Repo (Regeln: `CLAUDE.md`).
- 1.2.0 (08.12.2026, Branch `claude/project-thread-idquul`): mehrere Sequenzen, Zahnrad-Menü, Rechtsklick-Fehler.
  Abgleich mit der Skillung (Anpassen + Option), Wowhead ohne Reihenfolge, Icy-Veins-Import (neue Datei in der TOC →
  Neustart nötig), Vorschau im Baum, UX-Prüfung und Code-Review umgesetzt. Smoke-Test grün (317 Prüfungen). Ingame-Test und Nachtest von Max bestanden (08.12.); nicht testbar: Dual Spec
  (bei Max noch nicht freigeschaltet), Fenster skalieren. **Veröffentlicht am 08.12.2026: nach `main`, Tag `v1.2.0`**
  (enthält auch 1.1.0, das nie einzeln getaggt wurde).

## Offen
1. ~~Ingame-Test 1.1.0~~ – mit 1.2.0 getestet und veröffentlicht.
2. Wowhead-Import an mehreren Klassen im Spiel prüfen (Zuordnung Wowhead-Index → Talent über Reihe/Spalte;
   Alphabet über 20 Talente pro Baum hinaus nur geraten: `x`, `y`).
3. ~~Icy-Veins-Import~~ – erledigt in 1.2.0, im Spiel bestätigt (08.12.).
4. Rahmen der Leiste passt noch nicht ganz zum Fenster-Rahmen.
5. Idee: Export/Import als Text, um Reihenfolgen zu teilen.
6. ~~Release 1.2.0~~ – erledigt 08.12.2026. Offen: Screenshots und Beschreibung auf der CurseForge-Seite
   aktualisieren (Max), Dual Spec im Spiel prüfen, sobald freigeschaltet.
