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
- **Nach dem Anlegen:** Projekt-ID als `## X-Curse-Project-ID: <id>` in die TOC eintragen.

## Spätere Versionen automatisch (GitHub Actions)
1. Auf CurseForge unter *Account › API Tokens* ein Token erzeugen.
2. Im GitHub-Repo unter *Settings › Secrets and variables › Actions* als `CF_API_TOKEN` speichern.
3. `CHANGELOG.md` ergänzen, committen, Tag setzen und pushen: `git tag v1.0.1 && git push origin v1.0.1`.
   Der Workflow `.github/workflows/release.yml` testet, baut das ZIP (Version = Tag), legt ein GitHub-Release an
   und lädt zu CurseForge hoch.

Ähnliche Projekte auf CurseForge (zur Abgrenzung, Stand 06.12.2026): „Talent Sequence“ (Classic, Import aus Wowhead),
„TalentPath Forever“, „Forever Talents“, „Talent Guide“. Unterschied: MJ Talent Sequence nimmt die Reihenfolge
direkt im Talentfenster auf und prüft jeden Klick gegen die Regeln des Baums.
