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
- Regeln (Core/Model.lua):
  - Schwelle = höchstes `spentAmountRequired` der Gate-/Available-Bedingungen von Node und Entry.
  - Pfeile: `RequiredForAvailability` = alle Quellen, `SufficientForAvailability` = eine.
  - Max. Rang, 51 Punkte gesamt.
  - **Kalibrierung am echten Zustand:** (a) zählt die Schwelle pro Baum oder über alle Bäume (`cond.isMet`),
    (b) braucht ein Pfeil die Quelle auf Maximalrang oder reicht ein Punkt (`meetsEdgeRequirements`). Nur eindeutige
    Fälle zählen, Abweichung von Classic nur mit Beleg ohne Gegenbeleg.
  - `/mjts check` vergleicht die Regeln mit dem Spiel für den aktuellen Charakter.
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

## SavedVariables
- `MJTalentSequenceDB` (Account): `tooltips`, `minimal`, `version`, `legacyImported`.
- `MJTalentSequenceCharDB` (Charakter): `specs[1|2].steps = { {node, spell}, … }`, `version`, `legacyImported`.
- Übernahme aus MJTalentPath: `## OptionalDeps: MJTalentPath`; solange der alte Ordner (als Stub nur mit den
  SavedVariables) installiert ist, werden dessen Daten beim ersten Login je Charakter einmal übernommen.

## Testplan
- Ohne Spiel: `python tests/run.py` (eigenes Repo `maxcodingprj-tech/MJTalentsequence`; im Sammel-Repo
  `python tools/run_harness.py MJTalentSequence/tests/smoke_harness.lua MJTalentSequence`)
  (100 Prüfungen, inkl. Locales-Vollständigkeit).
- Ingame (BugSack offen):
  1. Login mit Stub → Chat-Hinweis „übernommen“, Leiste zeigt alte Reihenfolge.
  2. Neue Aufnahme auf einem frischen Twink: Reihe 2 ausgegraut mit Schloss, nach 5 Punkten grün; Talent mit Pfeil
     grau, bis die Quelle voll ist; Esc beendet; echte Rangzahlen danach wieder da.
  3. `/mjts check` auf mehreren Klassen → „Rules match the game“.
  4. Level-up mit freiem Punkt → nächstes Talent leuchtet; Punkt verteilen (ohne Übernehmen) → Haken.
  5. Secondary-Tab, Minimal Footprint, Einstellungsseite, AddOn-Menü, Kampf während Aufnahme.

## Stand
- 1.0.0 (06.12.2026): Review + Umbenennung, Smoke-Test grün, Ingame-Test steht aus. Eigenes öffentliches Repo
  `maxcodingprj-tech/MJTalentsequence` (MIT), Logo von Max (`docs/logo.svg`), daraus auch das Addon-Icon
  `Media/icon.tga`; Release per Tag `v*` über BigWigs-Packager.
- Offen: Rahmen der Leiste passt noch nicht ganz zum Fenster-Rahmen; Idee für später: Export/Import als Text, um
  Reihenfolgen zu teilen.
