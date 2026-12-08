# 04 – Projekt-Template & Entwicklungs-Workflow

## Ordnerstruktur (Vorschlag)

```
MyAddon/                      <- Addon-Ordner (im Repo WoWAddons: ein Unterordner pro Addon)
├─ MyAddon.toc
├─ Core/
│  ├─ Init.lua                <- Namespace, Flavor-/Capability-Flags, Event-Dispatcher
│  ├─ Database.lua            <- SavedVariables, Defaults, Migrationen
│  ├─ Secret.lua              <- Secret-sichere Helfer (issecretvalue-Guards)
│  └─ Combat.lua              <- InCombatLockdown-Queue
├─ Modules/
│  └─ <Feature>.lua           <- je Feature ein Modul, eigene Events
├─ UI/
│  ├─ Templates.xml           <- nur falls XML-Templates nötig
│  └─ Options.lua             <- Settings-API, lazy
├─ Locales/
│  ├─ enUS.lua
│  └─ deDE.lua
├─ Media/                     <- Texturen (.tga/.blp), Sounds (.ogg), Fonts
├─ Libs/                      <- per .pkgmeta externals, nicht einchecken
├─ docs/                      <- Konzept, Entscheidungen (nicht im Paket)
├─ tests/                     <- Smoke-Test mit WoW-Mock (nicht im Paket)
├─ .pkgmeta
├─ .luacheckrc
└─ CHANGELOG.md
```

## TOC-Vorlage (Forever-only)

```
## Interface: 16001
## Title: MyAddon
## Notes: Kurzbeschreibung
## Notes-deDE: Kurzbeschreibung auf Deutsch
## Author: Max
## Version: @project-version@
## Category: <aus Warcraft Wiki "Addon Categories">
## IconTexture: Interface\AddOns\MyAddon\Media\icon
## AllowLoadGameType: forever
## ExcludeLoadGameType: standard, classic
## SavedVariables: MyAddonDB
## SavedVariablesPerCharacter: MyAddonCharDB
## AddonCompartmentFunc: MyAddon_OnCompartmentClick
## X-Curse-Project-ID: <id>
## X-Wago-ID: <id>

Locales\enUS.lua
Locales\deDE.lua [AllowLoadTextLocale deDE]
Core\Init.lua
Core\Secret.lua
Core\Combat.lua
Core\Database.lua
Modules\Feature.lua
UI\Options.lua
```
(`@project-version@` ersetzt der BigWigs-Packager. Locale-Dateien per Inline-Direktive `[AllowLoadTextLocale …]` nur für die passende Client-Sprache laden; enUS immer als Fallback zuerst.)

## Core-Skelett

```lua
-- Core/Init.lua
local addonName, ns = ...
ns.name = addonName

-- Flavor & Capabilities
ns.IS_FOREVER = WOW_PROJECT_CAMELOT ~= nil and WOW_PROJECT_ID == WOW_PROJECT_CAMELOT
ns.HAS_SECRETS = type(issecretvalue) == "function"

-- Event-Dispatcher: ns:On("EVENT", fn), ns:OnUnit("UNIT_X", fn, "player")
local frame = CreateFrame("Frame")
local handlers = {}

frame:SetScript("OnEvent", function(_, event, ...)
    local list = handlers[event]
    for i = 1, #list do list[i](event, ...) end
end)

function ns:On(event, fn)
    local list = handlers[event]
    if not list then list = {}; handlers[event] = list; frame:RegisterEvent(event) end
    list[#list + 1] = fn
end

function ns:OnUnit(event, fn, unit1, unit2)
    -- eigener Frame je Unit-Event, damit der Unit-Filter greift
    local f = CreateFrame("Frame")
    f:RegisterUnitEvent(event, unit1, unit2)
    f:SetScript("OnEvent", function(_, e, ...) fn(e, ...) end)
    return f
end

ns:On("ADDON_LOADED", function(_, name)
    if name ~= addonName then return end
    ns:InitDB()
    frame:UnregisterEvent("ADDON_LOADED")
end)

ns:On("PLAYER_LOGIN", function()
    -- Module aktivieren; UI erst bei Bedarf bauen
    for _, m in ipairs(ns.modules or {}) do if m.OnEnable then m:OnEnable() end end
end)
```

```lua
-- Core/Database.lua
local _, ns = ...
local DEFAULTS = { version = 1, profile = { scale = 1, locked = false } }

local function ApplyDefaults(db, defaults)
    for k, v in pairs(defaults) do
        if type(v) == "table" then
            if type(db[k]) ~= "table" then db[k] = {} end
            ApplyDefaults(db[k], v)
        elseif db[k] == nil then
            db[k] = v
        end
    end
end

function ns:InitDB()
    MyAddonDB = MyAddonDB or {}
    ApplyDefaults(MyAddonDB, DEFAULTS)
    -- Migrationen: if MyAddonDB.version < 2 then ... end
    ns.db = MyAddonDB
end
```
(Hinweis: Diese einfache Variante schreibt Defaults in die Datei. Für schlanke SavedVariables Defaults per `setmetatable(db, {__index = defaults})` auflösen oder AceDB-3.0 ≥ rev 36 nutzen.)

```lua
-- Core/Combat.lua
local _, ns = ...
local queue = {}
function ns:RunOutOfCombat(fn)
    if InCombatLockdown() then queue[#queue + 1] = fn else fn() end
end
ns:On("PLAYER_REGEN_ENABLED", function()
    for i = 1, #queue do queue[i]() end
    wipe(queue)
end)
```

```lua
-- Core/Secret.lua
local _, ns = ...
local issecretvalue = issecretvalue or function() return false end
function ns.IsUsable(v) return v ~= nil and not issecretvalue(v) end
```

## Bibliotheken

- Ace3 (AceAddon, AceDB, AceConfig, AceEvent, AceComm) läuft auf Forever – **AceDB-3.0 ≥ Revision 36**.
- LibStub, CallbackHandler, LibSharedMedia, LibDataBroker/LibDBIcon sind üblich; Version mit Mainline-12.1.x-Support nehmen.
- Weniger ist mehr: Jede Lib kostet Ladezeit und Speicher. Kleine Addons kommen gut ohne Ace aus (natives `Settings`, eigener Dispatcher).
- Libs per `.pkgmeta` als externals einbinden, nicht ins Repo kopieren.

## Tooling

- **VS Code + „WoW API“-Extension von Ketho** (LuaLS-Annotationen für API, Widgets, Events, Enums, CVars, GlobalStrings; aktiviert sich automatisch in Ordnern mit `.toc`).
- **Blizzard-Quellcode lokal:** `wow-ui-source`, Branch `forever` – zum Nachschlagen von Templates, Mixins und wie Blizzard Secret-Werte selbst anzeigt.
- **API-Diffs:** `Ketho/BlizzardInterfaceResources` (Vergleich 12.1.5..1.60.1).
- **luacheck** mit WoW-Globals (`std = "lua51"`, `globals`/`read_globals` für WoW-API; viele Projekte nutzen fertige `.luacheckrc`-Vorlagen).
- **Smoke-Test ohne Spiel** (im Repo `WoWAddons`): `tools/lua_syntax_check.py` und `tools/run_harness.py` mit einem WoW-Mock pro Addon (`<Addon>/tests/smoke_harness.lua`), Lua 5.1 über das Python-Paket `lupa`. Mock-Rückgabewerte so setzen, wie Blizzards eigener Code sie auswertet (siehe Dok. 02, PerformEmote).
- **Ingame:** BugGrabber + BugSack (Fehler sammeln statt Popups), `/dump`, `/tinspect`, `/fstack` (Frame-Stack), `/etrace` (Event-Trace), `/reload`. Für Secrets: die `addon…RestrictionsForced`-CVars (siehe Dok. 02).
- **Optional für KI-gestütztes Coden:** MCP-Server mit WoW-API-Daten existieren (z. B. `wow-api-mcp`, liest die Ketho-Annotationen; `wow-addon-api-mcp` mit Secret-/Restriktions-Metadaten). Vor Nutzung prüfen, ob sie 1.60.1/Forever abdecken.

## Dev-Loop (Windows)

1. Repo außerhalb des WoW-Ordners klonen.
2. Junction pro Addon in den AddOns-Ordner legen:
   `mklink /J "C:\Program Files (x86)\World of Warcraft\_forever_\Interface\AddOns\MyAddon" "D:\dev\WoWAddons\MyAddon"`
3. Code ändern → ingame `/reload` (neue Texturen/Fonts/TOC-Umbenennungen: Client-Neustart).
4. BugSack offen halten; Restriktions-CVars für Kampf-Features einschalten.
5. `C_AddOnProfiler` bzw. ein Profiler-Addon (z. B. TomoDiag) für CPU-Messungen.

## Packaging & Release

- **BigWigs Packager** (GitHub Action `BigWigsMods/packager`, ≥ v2.6.1): baut ZIP aus Git-Tag, ersetzt `@project-version@`, lädt zu CurseForge/Wago/GitHub hoch.
- Für eine separate Forever-TOC das Suffix `_Camelot.toc` verwenden (nicht `_Forever.toc`).
- CurseForge ordnet 16xxx-Interfaces automatisch Forever zu.
- TOC-Interface-Bumps automatisieren: `McTalian-WoW-Addons/wow-build-tools/toc/update@v1`.
- Im Sammel-Repo `WoWAddons` liegen mehrere Addons in Unterordnern. GitHub Actions laufen nur aus `.github/workflows/` im Repo-Root → pro Addon einen eigenen Workflow mit eigenem Tag-Muster anlegen (z. B. `MJChat-v*`) und den Packager auf den Unterordner zeigen lassen.
- **Entscheidung (08.11.2026):** Kein CurseForge, kein Release-Workflow – nur zwei Nutzer. ZIPs werden lokal mit `tools/build_zip.py <Addon>` gebaut und direkt weitergegeben (Details im Root-`README.md`). Erkenntnisse aus dem verworfenen Workflow-Versuch: Der BigWigs-Packager braucht ein Git-Repo als `topdir` (`-t` auf einen Unterordner ohne `.git` geht nicht) – bei einem Sammel-Repo müsste man den Addon-Ordner in ein temporäres Repo kopieren und dort die reine Versionsnummer taggen. Token-Variable heißt inzwischen `CF_API_TOKEN` (`CF_API_KEY` veraltet). Releases privater GitHub-Repos sind nur mit Login herunterladbar.

Minimal-`.github/workflows/release.yml` (Einzel-Repo):
```yaml
name: Release
on:
  push:
    tags: ["*"]
jobs:
  release:
    runs-on: ubuntu-latest
    env:
      CF_API_KEY: ${{ secrets.CF_API_KEY }}
      WAGO_API_TOKEN: ${{ secrets.WAGO_API_TOKEN }}
      GITHUB_OAUTH: ${{ secrets.GITHUB_TOKEN }}
    steps:
      - uses: actions/checkout@v4
        with:
          fetch-depth: 0
      - uses: BigWigsMods/packager@v2
```
(Version des Packagers vor Nutzung prüfen; Forever-Support ab v2.6.1.)

## Release-Checkliste

- [ ] `## Interface: 16001` (bzw. aktuelle Nummer per `/dump select(4, GetBuildInfo())`) als erste Zeile
- [ ] Lädt ohne Fehler bei frischen SavedVariables und mit alten SavedVariables (Migration)
- [ ] Alle Features einmal mit allen `addon…RestrictionsForced = 1` getestet – keine Secret-Fehler
- [ ] Kein Lua-Fehler beim Betreten/Verlassen des Kampfs, bei `/reload` im Kampf, bei Gruppenwechsel
- [ ] Geschützte Frame-Operationen nur außerhalb des Kampfs
- [ ] `C_AddOnProfiler`: Leerlauf ≈ 0 ms, keine Ticks > 5 ms im Normalbetrieb
- [ ] Speicherverbrauch stabil im Leerlauf
- [ ] Keine unbeabsichtigten Globals (luacheck sauber)
- [ ] enUS-Fallback für alle Strings vorhanden
- [ ] Funktioniert in allen Rulesets (Normal, PvP, RP, Hardcore) und mit „Classic“- und „Enhanced“-Preset
- [ ] Funktioniert mit Gamepad-UI, falls das Addon Frames anfasst
- [ ] CHANGELOG gepflegt, Tag gesetzt

## Quellen

- https://marketplace.visualstudio.com/items?itemName=Ketho.wow-api
- https://github.com/Gethe/wow-ui-source (Branch forever)
- https://github.com/Ketho/BlizzardInterfaceResources/compare/12.1.5..1.60.1
- https://warcraft.wiki.gg/wiki/Using_the_BigWigs_Packager_with_GitHub_Actions
- https://github.com/Bl4ut0/Decursive/releases (AceDB rev 36, Packager v2.6.1)
- https://github.com/Cidan/tv/releases (Packager-Suffix-Verhalten)
- https://glama.ai/mcp/servers/u00zai4bth (wow-api-mcp), https://glama.ai/mcp/servers/ugzoiks4sm (wow-addon-api-mcp)
