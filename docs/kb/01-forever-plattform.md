# 01 – Forever als Plattform

## Was Forever technisch ist

- Blizzard (WoWUIDev, 15.09.2026): Forever teilt die Mainline-UI-Architektur inklusive der allermeisten APIs aus 12.1.5. Forever und Midnight sind zwei Game Types innerhalb der Mainline-Familie: `camelot` (Forever) und `standard` (Midnight).
- Die Disarmament-Änderungen aus Midnight (Secret Values usw.) sind in Forever aktiv, ebenso die AuraContainer/AuraButton-Änderungen aus 12.1.0. Künftige Änderungen dieser Art kommen in beide Spiele.
- Laut Ion Hazzikostas/Holly Longdale (BlizzCon-Interview 14.09.2026): Restriktionen werden zwischen Retail und Forever synchron gehalten – was auf Retail eingeführt wird, folgt in Forever mit dem nächsten Patch und umgekehrt.
- Konsequenz: **Für Forever entwickelt man wie für modernes Retail**, nur mit Vanilla-Spielinhalten (Ränge, Pet-Training, Munition …). Retail-Addons sind oft mit kleinen Anpassungen portierbar; Classic-Era-Addons brauchen meist einen Umbau.
- Classic Era, MoP Classic und TBC Anniversary bleiben auf der alten, unrestriktierten API.

## Versionen

| Was | Wert |
|---|---|
| Client | 1.60.1 (Live-Build u. a. 1.60.1.70707, Stand 30.10.2026) |
| TOC-Interface | `16001` |
| Game Type | `camelot`, Alias `forever` (seit Build 70291) |
| Familie | `mainline` |
| `WOW_PROJECT_ID` | `WOW_PROJECT_CAMELOT` = 18 (seit Build 70170) |
| `[Game]`-TOC-Variable | expandiert zu `Camelot` (Wiki: könnte künftig zu `Forever` umbenannt werden) |
| Basis | „Includes all Modern changes up to 12.1.5“ |

Aktuelle Interface-Nummer im Spiel prüfen: `/dump select(4, GetBuildInfo())`

## Installationsordner

- Live: `World of Warcraft\_forever_\Interface\AddOns`, Einstellungen in `_forever_\WTF`.
- Beta lief in `_classic_beta_` (viele Repos deployen dorthin noch).
- Ordner im Battle.net-Launcher verifizieren – frühe Berichte widersprachen sich.

## Flavor-Erkennung in Lua

```lua
-- Robust auch auf Clients, die WOW_PROJECT_CAMELOT nicht kennen:
local IS_FOREVER = WOW_PROJECT_CAMELOT ~= nil and WOW_PROJECT_ID == WOW_PROJECT_CAMELOT
local IS_RETAIL  = WOW_PROJECT_ID == WOW_PROJECT_MAINLINE
local IS_MAINLINE_FAMILY = IS_RETAIL or IS_FOREVER   -- "modern API + Restriktionen"

-- Alternative über Interface-Version:
local toc = select(4, GetBuildInfo())
local IS_FOREVER_BY_TOC = toc > 16000 and toc < 20000
```

Wichtig: Viele Community-Addons haben in der frühen Beta `WOW_PROJECT_MAINLINE` zur Forever-Erkennung genutzt – das ist auf Live falsch. Für Feature-Weichen besser **Capability-Checks** statt Flavor-Checks verwenden:

```lua
local HAS_SECRETS     = type(issecretvalue) == "function"
local HAS_AURA_CONT   = C_UnitAuras and C_UnitAuras.AddAuraSound ~= nil
local HAS_PET_HAPPY   = C_PetInfo and C_PetInfo.GetPetHappiness ~= nil
```

Ruleset-Erkennung (Forever hat Rulesets statt Realm-Typen):

```lua
if C_GameRules.IsGameRuleActive(Enum.GameRule.HardcoreRuleset) then
    -- Hardcore
elseif C_GameRules.IsGameRuleActive(Enum.GameRule.RPRuleset) then
    -- RP
elseif C_GameRules.IsGameRuleActive(Enum.GameRule.PvPRuleset) then
    -- PvP
else
    -- PvE
end
```

## TOC-Strategien

**A) Nur Forever (empfohlen für neue Forever-Addons):** eine einzige `MyAddon.toc`

```
## Interface: 16001
## Title: MyAddon
## AllowLoadGameType: forever
## ExcludeLoadGameType: standard, classic
```
`ExcludeLoadGameType` ist nötig, weil Clients, die `forever` nicht kennen, unbekannte Game Types als „erfüllt“ werten und das Addon sonst trotzdem laden.

**B) Multi-Flavor mit einer TOC:** kommagetrennte Interfaces + Inline-Direktiven

```
## Interface: 120105, 16001, 11509
ForeverOnly.lua [AllowLoadGameType forever][ExcludeLoadGameType standard, classic]
[Family]\Compat.lua          # lädt Mainline\Compat.lua bzw. Classic\Compat.lua
```
Bei flavor-abhängigen Metadaten die Forever-Zeile **zuerst** schreiben, weil auf anderen Clients die unbekannte Bedingung als erfüllt gilt und spätere Zeilen frühere überschreiben.

**C) Separate TOC-Datei:** `MyAddon_Camelot.toc` (Client akzeptiert auch `_Forever.toc`, aber der BigWigs-Packager erkennt nur `_Camelot.toc`). Priorität: Game-Suffix > Family-Suffix (`_Mainline.toc`) > TOC ohne Suffix. Achtung: `_Mainline.toc` würde auch auf Forever greifen.

Nützliche Direktiven (alle Mainline): `IconTexture`/`IconAtlas`, `Category`, `Group`, `AddonCompartmentFunc`, `LoadOnDemand`, `LoadWith`, `OptionalDeps`, `LoadSavedVariablesFirst`, `SavedVariables`, `SavedVariablesPerCharacter`, `DefaultState`, `X-…`-Metadaten, Variablen `[Family]`, `[Game]`, `[TextLocale]`, `[RegionalTextLocale]`.

Regeln: Ordnername = TOC-Name; nur Lua/XML listen; Backslashes in Pfaden; Zeilen max. 1024 Zeichen; `/reload` erkennt neue Dateien, gelöschte/umbenannte TOCs brauchen Neustart; neue Fonts/Texturen erst nach Neustart. Ein Kommentar vor `## Interface:` kann laut Community-Berichten dazu führen, dass die Zeile ignoriert wird – `## Interface:` immer als erste Zeile.

## Forever-spezifische APIs (Auswahl aus dem Diff 12.1.5 → 1.60.1)

Vanilla-Systeme, die es auf Retail nicht gibt:
- Pets (Jäger): `C_PetInfo.GetPetHappiness`, `GetPetLoyalty`, `GetPetTrainingPoints`, `GetPetFoodTypes`, `CanPetEatItem`; Stall: `C_StableInfo.*`
- Skills/Berufe: `C_SkillInfo.GetNumSkillLines`, `GetSkillLineInfo`, `GetSkillLineInfoByID`, `AbandonSkill`, Header-Expand/Collapse
- Zauber-Ränge: `C_SpellBook.IsSpellBookItemLowRank`
- Munition/Ausrüstung: `C_PaperDollInfo.AmmoNeeded`, `C_Item.GetWeaponEnchantInfo`, `C_Spell.CancelItemTempEnchantment`, `C_Spell.CancelAutoRepeatSpell`
- Swing-Timer: `C_SwingTimer.IsTargetWithinSwingRange`, `EnableRangeCheck`
- Quests: `C_QuestLog.GetQuestTimers`, `IsEliteQuest`, `GetTrivialRange`
- Stats: `GetManaRegenFromSpirit`, `GetHealthRegenFromSpirit`, `GetCritChanceFromStat`, `GetSpellCritChanceFromStat`, `GetRangedHitModifier`, `GetArmorPenetration` …
- Rulesets/Preset: `C_GameRules.IsHardcoreActive`, `IsSelfFoundAllowed`, `GetForeverExperiencePreset`
- Talente: `C_SpecializationInfo.SetActiveSpecGroup`, `HasPlayerEarnedATalentPoint`
- Sonstiges: `C_Trainer.GetTrainerType`, `C_Spell.GetItemCooldown`, `C_ActionBar.ShouldShowKeyring`
- Lua: `import(moduleName)` (Modul-Referenz, früher `require`) – im Wiki inzwischen als „Removed“ kategorisiert, also **nicht darauf bauen**; klassisches Addon-Namespace-Muster verwenden.

Vollständige Liste: Patch 1.60.1/API changes im Warcraft Wiki (176 hinzugefügte globale APIs).

Praxis-Hinweis aus Community-Ports (z. B. Decursive): Für Klassen, Zauber, Dispels und Ränge Forever wie Classic behandeln, für Auren/Kampfdaten aber den modernen restriktierten Pfad verwenden.

## Bekannte Stolperfallen (Beta-Patchnotes für Addon-Autoren)

- **GUIDs:** Server-ID und Spawn-ID in Creature-/Vehicle-/Pet-/GameObject-GUIDs sind obfuskiert (Layer-Erkennung verhindert). Innerhalb der eigenen Session stabil und eindeutig, Format unverändert – aber nicht sessionübergreifend speichern oder zwischen Spielern vergleichen.
- **`GetFrameStrata`** kann für Frames mit `FrameStrata`-Secret-Aspect secret zurückgeben.
- **Chat:** `SendChatMessage` mit `EMOTE` braucht außerhalb von Instanzen ein Hardware-Event (wie `SAY`/`YELL`). Trial-Accounts können keine Addon-Messages senden.
- **Unitframes:** Player-, Target-, Pet-, ToT-, Totem- und Focus-Frame sowie Minimap-Header wurden in Forever neu geskinnt und umstrukturiert – Skins/Anchors an Blizzard-Frames prüfen.
- **Nameplates:** werden für Nicht-Ziele weit über/unter dem Spieler ausgeblendet (`nameplateMaxVerticalDistance`, `nameplateMaxVerticalDistanceAtMaxRange`).
- `C_PvP.IsWarModeFeatureEnabled` gibt in Forever `false` zurück.
- `UnitName("player")` vor `PLAYER_LOGIN` war in der Beta fehlerhaft – Spielerdaten erst ab `PLAYER_LOGIN` lesen.
- Edit-Mode-Layouts werden pro UI-Typ (Maus/Tastatur vs. Gamepad) gespeichert – Forever hat Controller-Support.
- Retail-Systeme, die in Forever nicht laden (z. B. `Blizzard_GarrisonUI`), können Template-Vererbung brechen – nur Templates nutzen, die in Forever existieren.
- **Ace3:** Auf Forever AceDB-3.0 ≥ Revision 36 verwenden (Fix für Realm-Keys/realmlose Rulesets).

## Packaging & Distribution

- **BigWigs Packager ≥ v2.6.1** unterstützt Forever; erkennt `_Camelot.toc`, nicht `_Forever.toc`.
- **CurseForge** erkennt eine 16xxx-Interface-Nummer automatisch als Forever (Community-Befund).
- **WoWInterface:** Uploads für Forever werden laut Community-Befund vom Packager übersprungen.
- Das ältere `toc-interface-updater`-Action ist eingestellt → `McTalian-WoW-Addons/wow-build-tools/toc/update@v1` (unterstützt 1.60.x).
- Nutzer installieren über CurseForge-/Wago-App mit gewählter „WoW Forever“-Installation.

## Quellen

- https://warcraft.wiki.gg/wiki/Patch_1.60.1/API_changes
- https://warcraft.wiki.gg/wiki/TOC_format
- https://warcraft.wiki.gg/wiki/WOW_PROJECT_ID
- https://kami-labs.fr/en/wow-classic/wow-forever-addons-restreints-comme-sur-midnight/
- https://lfcarry.com/guides/wow-forever-addons
- https://github.com/Shtian/bff-wow/issues/3 (Packager/CurseForge-Befunde)
- https://github.com/Cidan/tv/releases (Template-/Packager-Erfahrungen)
- https://github.com/Bl4ut0/Decursive/releases (Port-Erfahrungen, AceDB rev 36)
- https://github.com/Mctalian/toc-interface-updater/releases/tag/v1
