# Hinweise für Claude – MJ Talent Sequence

Öffentliches WoW-Forever-Addon von Max (CurseForge-Projekt 1856355, MIT). Talent-Reihenfolge direkt im
Talentfenster aufnehmen, beim Leveln abarbeiten, aus Wowhead importieren, nachträglich bearbeiten.

## Arbeitsweise
- Sprache mit Max: **Deutsch**. Code-Kommentare auf Deutsch. Texte im Spiel immer in `Locales/enUS.lua`
  (Fallback) **und** `Locales/deDE.lua` – der Smoke-Test prüft, dass beide dieselben Schlüssel und Platzhalter haben.
- Nutzer auf CurseForge: Änderungen müssen stabil sein. Lieber eine Aktion mit Begründung ablehnen, als eine kaputte
  Reihenfolge zu speichern.
- Optik muss zu WoW Forever passen (Bronze/Metallrahmen, Talent-Atlanten von Blizzard) – `docs/kb/05`.
  Tooltips auf der Spieloberfläche nur wo nötig und abschaltbar (Shift-Klick / Einstellung).
- Max testet im Spiel; vor dem Release immer seinen Ingame-Test abwarten.

## Nach jeder Änderung
1. Test ohne Spiel: `python tests/run.py` (braucht `pip install lupa`). Neue Funktionen/Fehler immer mit Fällen in
   `tests/scenario.lua` abdecken; der Mock (`tests/wow_mock.lua`) muss sich so verhalten wie das echte Spiel
   (Blizzard-Quellcode prüfen, nicht raten).
2. `CHANGELOG.md` (Englisch, oben neue Version) und `docs/KONZEPT.md` (Entscheidungen, Testplan, Stand) pflegen.
3. Commit + Push auf `main`.
4. Release: Tag `vX.Y.Z` auf `main` → GitHub Action (`.github/workflows/release.yml`, BigWigs-Packager) testet, baut
   das ZIP und lädt es zu CurseForge hoch (Secret `CF_API_TOKEN`). **Den Tag setzt Max** (oder Claude, falls die
   Umgebung Tag-Pushes erlaubt) – erst nach seinem Ingame-Test.

## Ins Spiel bringen
- Ideal: Der AddOns-Ordner zeigt per Junction auf dieses Repo, dann reicht im Spiel `/reload`:
  `C:\Program Files (x86)\World of Warcraft\_forever_\Interface\AddOns\MJTalentSequence` → Klon dieses Repos.
- `@project-version@` in der TOC ersetzt erst der Packager; lokal zeigt das Spiel diesen Platzhalter – das ist ok.
- Neustart des Spiels statt `/reload` nötig bei: neuen/umbenannten Dateien in der TOC, neuen Texturen, geänderten
  TOC-Feldern (z. B. SavedVariables). Max immer sagen, was nötig ist.
- SavedVariables (`WTF`) nie anfassen; Migrationen laufen im Addon (`Core/Init.lua`).

## Aufbau
- `Core/Init.lua` – Namespace, Events, SavedVariables (`MJTalentSequenceDB` Account, `MJTalentSequenceCharDB` pro
  Charakter: `specs[1|2].steps = {{node, spell}, …}`), einmalige Übernahme aus dem Vorgänger MJTalentPath, Befehle
  `/mjts`, `/mjts import`, `/mjts check`, AddOn-Menü.
- `Core/Model.lua` – liest den Talentbaum (C_Traits) und prüft die Regeln; Bearbeiten (`CanInsert`/`CanRemove`);
  Wowhead-Import (`ParseWowhead`/`ImportWowhead`).
- `UI/Recorder.lua` – Aufnahme: Klickflächen über den Talent-Buttons, Darstellung des geplanten Stands,
  Einfügemarke, Abzeichen „schon gelernt“, Esc.
- `UI/Bar.lua` – Leiste unter dem Fenster, kompakte Seitenleiste (Minimal Footprint), Leuchten, Menü.
- `UI/Options.lua` – Einstellungen (Settings-API, alles über `ns.SetOption`), `/mjts check`, Import-Dialoge.

## Harte Lehren (nicht wieder einbauen)
- **`spentAmountRequired` der Spiel-Bedingungen ist die RESTMENGE** („Spend %d more points…“), nicht die Schwelle.
  Daraus kamen zwei Fehler (echte Punkte zählten mit; „Vigor braucht nur 10“ – falsch, 30).
- Schwelle = Reihe × 5 im eigenen Baum, höchster Wert aus: Reihen-Raster (posY bzw. Bildschirmhöhe, **geeicht an
  exakten Spielwerten**), exakt aus dem Spiel bei geschlossener Reihe (Rest + echte Punkte im Baum), gemerkt je
  Bedingung (`MJTalentSequenceDB.gateCache`). Einzelne Ausreißer-Buttons im Fenster haben eine naive
  Reihen-Erkennung schon einmal komplett ausgehebelt – Änderungen hier nur mit Tests.
- Beim Aufnehmen zählt **nur**, was aufgenommen ist – nie der echte Stand des Charakters.
- Blizzard-Teile (Rangzahl, Leuchten, Schwellen-Kästchen) während der Aufnahme nur per Alpha ausblenden und exakt
  zurücksetzen; nie Blizzard-Funktionen ersetzen (Taint), nur `hooksecurefunc`/`HookScript`.
- Wowhead-Link: Ränge je Baum nach (Reihe, Spalte); Reihenfolge: Ziffer = Baum, Buchstabe = Talent (Alphabet
  `abcdefghjkmnpqrstvwz…`, 20. = `z`), klein = 1 Punkt, groß = bis Endrang. Bei jeder Unstimmigkeit abbrechen.

## Nachschlagen
- Blizzard-UI-Quellcode: `Gethe/wow-ui-source`, Branch **`forever`** (`Blizzard_PlayerSpells/Camelot`,
  `Blizzard_SharedTalentUI`). Atlanten/GlobalStrings: `Ketho/BlizzardInterfaceResources`, Branch `forever`.
- Wissensbasis zu WoW Forever (Plattform, Secret Values, Performance, Design): `docs/kb/` (Kopie aus Max' Sammel-Repo
  `MaxGroiss/WoWAddons`; dort ist der Release-Teil in `04` auf das Sammel-Repo bezogen – für dieses Repo gilt oben).
- Konzept, Entscheidungen, Testplan, offene Punkte: `docs/KONZEPT.md`. CurseForge-Angaben: `docs/CURSEFORGE.md`.
