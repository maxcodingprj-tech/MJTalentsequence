# WoW Forever Addon-Entwicklung – Wissensbasis (Index)

Stand: 6. November 2026 (Forever ist seit 4./5. Nov. 2026 live, Client 1.60.1, Interface 16001).
Forever ist zwei Tage alt – APIs und Restriktionen ändern sich noch. Vor jeder größeren
Entscheidung die Quellen in den Einzeldokumenten gegenprüfen.

## Dokumente

| Datei | Inhalt |
|---|---|
| 01-forever-plattform.md | Was Forever technisch ist, TOC, Interface-Nummer, Flavor-Erkennung, Ordner, Packaging, Forever-spezifische APIs, bekannte Stolperfallen |
| 02-secret-values-und-restriktionen.md | „Addon Disarmament“ aus Midnight: Secret Values, Aspects, Restriktionszustände, AuraContainer, Damage-Meter-API, Chat-Sperre, Chatfenster aus Addon-Code, was erlaubt/verboten ist, Test-CVars |
| 03-performance-und-codequalitaet.md | Lua-5.1-/WoW-Performance, Event-Architektur, Speicher, Taint/Combat-Lockdown, Profiling |
| 04-projekt-template-und-workflow.md | Ordnerstruktur, TOC-Vorlage, Core-Skelett, Tooling (VS Code, LuaLS, luacheck, Packager), Release-Checkliste |
| 05-design-richtlinien.md | Forever-Look, Farbpalette aus Live-Screenshots, Regeln für Templates, Atlanten und Fonts |

## Die 10 wichtigsten Fakten

1. **Forever läuft auf dem modernen (Mainline-)Client**, nicht auf dem Classic-Era-Client. Es teilt die UI-Architektur und fast alle APIs von Retail 12.1.5. Classic-Era-Addons laufen nicht unverändert.
2. **Interface-Nummer: `16001`.** Game Type `camelot` (Alias `forever`), Familie `mainline`.
3. **Erkennung in Lua:** `WOW_PROJECT_ID == WOW_PROJECT_CAMELOT` (Wert 18). Frühe Beta-Builds lieferten noch 1 (Mainline) – Code, der auf `WOW_PROJECT_MAINLINE` prüft, erkennt Forever **nicht**.
4. **Alle Midnight-Restriktionen gelten auch in Forever** (Secret Values, kein `COMBAT_LOG_EVENT_UNFILTERED` für Addons, AuraContainer-Pflicht für Auren). Blizzard synchronisiert künftige Restriktionen zwischen Retail und Forever.
5. **Grundprinzip von Blizzard:** Addons dürfen Informationen *anders darstellen*, aber nicht *berechnen, kombinieren oder daraus Handlungsanweisungen ableiten*.
6. Kampfwerte (Health, Power, Namen, Auren, Casts, Cooldowns …) sind im Kampf/Encounter/Instanz oft **secret**: speichern und an bestimmte Widget-APIs weiterreichen geht, rechnen/vergleichen wirft sofort einen Lua-Fehler.
7. **Komfort-Addons (Quests, Karten, Taschen, Auktionshaus, Tooltips außerhalb Kampf, Chat) sind kaum betroffen** – dort ist Forever der dankbarste Markt.
8. Inhaltlich ist Forever Vanilla-nah: Zauber-Ränge, Pet-Happiness/Loyalty/Training Points, Munition, Skill-Lines, Waffen-Enchants, Swing-Timer-API, Rulesets – dafür gibt es eigene Forever-APIs.
9. **Performance-Grundregeln:** event-getrieben statt OnUpdate-Polling, `RegisterUnitEvent`, Upvalue-Caching, keine Tabellen-Churn in Hot Paths, Frame-Pools, Throttling, nichts Schweres in `PLAYER_LOGIN`. Messen mit `C_AddOnProfiler`.
10. **Packaging:** BigWigs Packager (≥ v2.6.1) erkennt `_Camelot.toc` (nicht `_Forever.toc`); CurseForge erkennt 16xxx-Interfaces automatisch als Forever.

## Wichtigste Referenzen

- Warcraft Wiki – TOC format: https://warcraft.wiki.gg/wiki/TOC_format
- Warcraft Wiki – WOW_PROJECT_ID: https://warcraft.wiki.gg/wiki/WOW_PROJECT_ID
- Warcraft Wiki – Patch 1.60.1/API changes: https://warcraft.wiki.gg/wiki/Patch_1.60.1/API_changes
- Warcraft Wiki – Secret Values: https://warcraft.wiki.gg/wiki/Secret_Values
- Warcraft Wiki – Patch 12.1.0/API changes (AuraContainer): https://warcraft.wiki.gg/wiki/Patch_12.1.0/API_changes
- Blizzard – Combat Philosophy and Addon Disarmament in Midnight: https://news.blizzard.com/en-us/article/24246290/combat-philosophy-and-addon-disarmament-in-midnight
- Blizzard UI-Quellcode (Forever-Branch): https://github.com/Gethe/wow-ui-source (Branch `forever`)
- API-Diff 12.1.5 → 1.60.1: https://github.com/Ketho/BlizzardInterfaceResources/compare/12.1.5..1.60.1
- Community: WoWUIDev-Discord (Blizzards API-Patchnotes werden dort zuerst gepostet)
