# CurseForge – Angaben zum Anlegen des Projekts

- **Name:** MJ Talent Sequence
- **Game / Klasse:** World of Warcraft → Addons
- **Kategorie:** Class (zusätzlich passend: Miscellaneous)
- **Summary (Kurzbeschreibung, Englisch):**
  Record your talent order right in the WoW Forever talent window, then follow it point by point while levelling.
- **Avatar:** `docs/logo.png` (400×400, aus `docs/logo.svg`, eigene Grafik von Max, keine Blizzard-Assets)
- **Description:** Inhalt von `README.md` (Englisch zuerst, Deutsch darunter) – CurseForge-Editor akzeptiert Markdown.
- **License:** MIT (Datei `LICENSE` liegt im Paket)
- **Source:** https://github.com/maxcodingprj-tech/MJTalentsequence
- **Datei (erster Upload von Hand):** `MJTalentSequence-1.0.0.zip` (Ordner `MJTalentSequence/` im ZIP-Root, Changelog im Paket)
  - Release-Typ: Release
  - Game Version: die aktuelle WoW-Forever-Version auswählen (Interface 16001)
  - Changelog: Abschnitt „1.0.0“ aus `CHANGELOG.md`
- **Projekt-ID:** 1856355 (steht als `## X-Curse-Project-ID` in der TOC)

## Spätere Versionen automatisch (GitHub Actions)
1. Auf CurseForge unter *Account › API Tokens* ein Token erzeugen.
2. Im GitHub-Repo unter *Settings › Secrets and variables › Actions* als `CF_API_TOKEN` speichern.
3. `CHANGELOG.md` ergänzen, committen, Tag setzen und pushen: `git tag v1.0.1 && git push origin v1.0.1`.
   Der Workflow `.github/workflows/release.yml` testet, baut das ZIP (Version = Tag), legt ein GitHub-Release an
   und lädt zu CurseForge hoch.

Ähnliche Projekte auf CurseForge (zur Abgrenzung, Stand 06.12.2026): „Talent Sequence“ (Classic, Import aus Wowhead),
„TalentPath Forever“, „Forever Talents“, „Talent Guide“. Unterschied: MJ Talent Sequence nimmt die Reihenfolge
direkt im Talentfenster auf und prüft jeden Klick gegen die Regeln des Baums.

## Release 1.2.0 – Ablauf
1. Max macht den Ingame-Test mit `docs/testplan.html` (alle Haken, BugSack ohne Fehler).
2. In `CHANGELOG.md` „1.2.0 (unreleased)“ durch das Datum ersetzen (Format wie oben: `## 1.2.0 (TT.MM.JJJJ)`).
3. Branch `claude/project-thread-idquul` nach `main` mergen (1.1.0 wurde nie getaggt, sein Inhalt geht mit 1.2.0 raus).
4. Auf Max' Wort: `git tag v1.2.0 && git push origin v1.2.0` → Action testet, baut, lädt hoch.
5. Auf CurseForge prüfen: Datei „Release“, richtige Game Version, Changelog sichtbar.
6. **Beschreibung** auf CurseForge aus `README.md` aktualisieren (neu: Vorschau, mehrere Sequenzen, Icy Veins,
   Anpassen an gelernte Talente).
7. **Screenshots** aus dem Testplan (Abschnitt „Screenshots für CurseForge“) unter *Images* hochladen, jeweils mit
   kurzem englischem Titel; das stärkste Bild (Aufnahme mit grünem/gesperrtem Baum oder Vorschau) als erstes.

## Auf der CurseForge-Seite deutlich machen
- Woher die Links kommen (steht auch in README und im Import-Dialog): Wowhead „Share“ → „Copy Link“;
  Icy Veins: Build im Rechner öffnen, Adresse aus der Browserzeile kopieren.
- Entworfen für das **Standard-Talentfenster von WoW Forever**; Addons, die das Talentfenster ersetzen oder
  umbauen, werden nicht unterstützt.
- Screenshots: Max' Aufnahmen liegen in `C:\Users\mag01\Desktop\MJTSScreenS`, eine Auswahl als JPG in
  `docs/screenshots/` (für die README). `Menu.png` und `Link.png` zeigen den Stand vor der Menü-/Dialog-Änderung
  vom 08.12. – vor dem Upload neu aufnehmen.

## Vorschlag Summary ab 1.2.0 (max. ~120 Zeichen)
Record, preview and follow your talent order right in the WoW Forever talent window – import from Wowhead or Icy Veins.
