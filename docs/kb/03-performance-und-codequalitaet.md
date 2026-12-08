# 03 – Performance & Codequalität

Die meisten Punkte hier sind etablierte Best Practices für WoW-Lua (Lua 5.1, ein UI-Thread,
alles läuft im Frame-Budget). Sie gelten für Forever genauso wie für Retail. Forever-spezifisch
ist nur, dass die Secret-Value-Regeln einige frühere Optimierungen (Caching/Diffing von
Kampfwerten) unmöglich machen.

## 1. Das Messinstrument zuerst: `C_AddOnProfiler`

- Natives Profiling ohne `scriptProfile`-CVar und ohne `/reload`.
- `C_AddOnProfiler.GetAddOnMetric(addonName, Enum.AddOnProfilerMetric.X)` mit u. a.:
  `SessionAverageTime`, `RecentAverageTime` (letzte 60 Ticks), `EncounterAverageTime`, `LastTime`, `PeakTime`, `CountTimeOver1Ms`, `CountTimeOver5Ms`.
- Weitere: `GetOverallMetric`, `GetApplicationMetric`, `GetTopKAddOnsForMetric`, `CheckForPerformanceMessage` (der Client warnt Nutzer selbst, wenn ein Addon Schwellen überschreitet!).
- Zuordnung: Frames/Timer gehören dem Addon, das sie erzeugt hat; `OnEvent` wird dem Frame-Besitzer angelastet; Tooltip-PostCalls dem, der `Tooltip:Set…` aufruft. Metriken resetten bei `/reload`.
- Feinmessung im Code: `debugprofilestop()` (ms, hochauflösend) um Hot Paths.
- Speicher: `UpdateAddOnMemoryUsage()` + `GetAddOnMemoryUsage(name)`; wachsender Speicher bei konstanter Nutzung = Garbage-Problem.
- **Ziele:** im Leerlauf ~0 ms/Tick; `CountTimeOver1Ms` im normalen Spiel nahe 0; keine Speicherzunahme im Ruhezustand.

## 2. Event-getrieben statt Polling

- Auf Events reagieren, nicht per `OnUpdate` nachsehen. Fast jeder Zustand hat ein Event.
- **Unit-Events filtern:** `frame:RegisterUnitEvent("UNIT_HEALTH", "player", "target")` statt `RegisterEvent` + `if unit ~= ...`. Spart Aufrufe für alle anderen Units (in Gruppen und mit Nameplates enorm).
- Events nur registrieren, solange sie gebraucht werden (z. B. Bag-Events nur bei offenem Fenster; Kampf-Events nur im Kampf; `UnregisterEvent` beim Schließen).
- Ein Frame pro Modul mit Dispatch-Tabelle statt `if event == ... elseif` -Ketten:
  ```lua
  local Events = {}
  local f = CreateFrame("Frame")
  f:SetScript("OnEvent", function(_, event, ...) Events[event](...) end)
  function Events.PLAYER_LOGIN() ... end
  for e in pairs(Events) do f:RegisterEvent(e) end
  ```
- `OnUpdate` nur für echte Animationen/Countdowns und nur, solange sichtbar/aktiv; Script beim Verstecken entfernen (`SetScript("OnUpdate", nil)`) oder Frame verstecken (versteckte Frames erhalten kein `OnUpdate`).
- Für Countdowns lieber native Widgets: `Cooldown`, `StatusBar:SetTimerDuration`, Duration-Objekte.

## 3. Timer, Throttling, Debouncing

- `C_Timer.After(sec, fn)` für einmalige Verzögerung; `C_Timer.NewTimer`/`NewTicker` liefern abbrechbare Handles (`:Cancel()`).
- Burst-Events (z. B. `BAG_UPDATE`, `UNIT_AURA`-artige Flut, `GET_ITEM_INFO_RECEIVED`) **debouncen**: Dirty-Flag setzen, einmal am Ende verarbeiten.
  ```lua
  local pending
  local function Flush() pending = nil; RebuildBags() end
  function Events.BAG_UPDATE() if not pending then pending = true; C_Timer.After(0, Flush) end end
  ```
  (`BAG_UPDATE_DELAYED` existiert genau dafür – bevorzugen, wenn passend.)
- Teure UI-Updates auf sichtbare Frames beschränken (`if not frame:IsShown() then dirty = true return end`, beim `OnShow` nachholen).
- Wenn `OnUpdate` nötig ist: mit Akkumulator drosseln.
  ```lua
  local acc = 0
  frame:SetScript("OnUpdate", function(self, elapsed)
      acc = acc + elapsed
      if acc < 0.1 then return end
      acc = 0
      self:Refresh()
  end)
  ```

## 4. Lua-Mikro-Performance (wirkt nur in Hot Paths – erst messen)

- Häufig genutzte Globals als Upvalues cachen: `local UnitHealth, pairs, floor = UnitHealth, pairs, math.floor`. Globale Lookups sind Hash-Zugriffe auf `_G`.
  - **Ausnahme:** Funktionen, die man hooken lassen will oder die Blizzard später ersetzt, nicht im Dateikopf cachen.
- Keine Tabellen/Closures pro Aufruf in Hot Paths erzeugen (Event-Handler, OnUpdate, Tooltip-Hooks). Tabellen wiederverwenden (`wipe(t)`), Funktionen einmal definieren.
- Strings in Schleifen nicht mit `..` aufbauen → Teile in Tabelle sammeln, `table.concat`.
- `ipairs`/numerische Schleifen für Arrays, `pairs` nur für Hash-Tabellen; `#t` bei sehr großen Tabellen zwischenspeichern.
- `select("#", ...)`/`select(i, ...)` in Schleifen über viele Varargs vermeiden – einmal in lokale Variablen entpacken.
- `GetTime()` einmal pro Handler lesen und weiterreichen.
- Teure Lookups (Item-/Spell-Infos) cachen – aber nur Nicht-Secret-Daten; `C_Item`-Infos können asynchron sein (`Item:CreateFromItemID(id):ContinueOnItemLoad(fn)` statt Polling).
- **Kein** manuelles `collectgarbage("collect")` – blockiert den Client. Garbage vermeiden statt aufräumen.

## 5. Frames & Rendering

- Frames nie zerstören (geht nicht) → **wiederverwenden**: `CreateFramePool`/`CreateObjectPool` (FrameXML Pools), Acquire/Release statt CreateFrame bei jeder Liste.
- Lange Listen mit `ScrollBox` + DataProvider (virtualisiert, nur sichtbare Zeilen existieren) statt hunderter Frames.
- UI erst beim ersten Öffnen bauen (Lazy Init), nicht bei `PLAYER_LOGIN`.
- **Dropdowns mit langen Listen (Blizzard-Menü, `WowStyle1DropdownTemplate`):**
  - `SetupMenu(generator)` baut die komplette Menübeschreibung sofort, wenn der Button `IsShown()` ist. Das ist das eigene Flag, auch wenn das Elternfenster versteckt ist.
  - Gebaut wird außerdem bei jedem `OnShow` und jedem Öffnen. Die Beschreibung bleibt als `menuDescription` hängen, jeder Eintrag sind mehrere Tabellen und Closures.
  - Bei hunderten Einträgen × mehreren Dropdowns sind das schnell zweistellige MB (MJChat ≤ 0.6.1).
  - Muster: Den Generator nur während `OpenMenu` füllen (Instanz-Override mit Flag), den Text per `OverrideText` selbst setzen und bei `DropdownButtonMixin.Event.OnMenuClose` `menuDescription = nil` setzen. Fertige Umsetzung: `MJChat/UI/Options.lua`.
- Speicher im Mock messen: `collectgarbage("count")` vor/nach vielen Events, mit `collectgarbage("stop")` für die Müllrate. Der Mock darf selbst keinen Müll erzeugen (Stub-Funktionen cachen).
- Selten genutzte Teile (Optionen, große Datenbanken) als **LoadOnDemand**-Addon auslagern und per `C_AddOns.LoadAddOn` laden; `LoadWith` für Abhängigkeiten an Blizzard-Addons.
- Große statische Daten (z. B. Quest-/Item-Datenbanken) kompakt speichern (Arrays statt verschachtelter Tabellen mit String-Keys, Strings deduplizieren) und lazy dekodieren.
- `SetPoint`-Ketten flach halten; wiederholtes Re-Layout (Größen/Anker in jedem Update neu setzen) vermeiden – nur bei Änderung.
- Pixel-genaue Layouts: Regions haben `SetRoundLayoutToNearestPixel` (12.1.5, native Alternative zu Lua-Pixel-Snapping).

## 6. SavedVariables

- Defaults nicht in die SavedVariables kopieren, sondern per Metatable/Merge zur Laufzeit ergänzen → kleine Dateien, Default-Änderungen greifen auch für Bestandsnutzer.
- Schema-Version speichern und Migrationen einmalig beim Laden durchführen.
- Nichts Sitzungsabhängiges speichern (in Forever z. B. obfuskierte GUID-Teile, Layer-Infos).
- Auf Forever gibt es realmlose Rulesets: Realm-basierte Profil-Keys prüfen (AceDB ≥ rev 36).
- `LoadSavedVariablesFirst: 1`, wenn Dateien beim Laden schon Config brauchen.

## 7. Taint & Combat Lockdown (sauberer Code = taint-freier Code)

- Keine Blizzard-Globals überschreiben; keine globalen Variablen anlegen außer bewusst (SavedVariables, Slash-Commands, `AddonCompartmentFunc`). Alles über den Addon-Namespace `local addonName, ns = ...`.
- Blizzard-Funktionen nur mit `hooksecurefunc` (Post-Hook) erweitern, nie ersetzen. Frame-Scripts mit `frame:HookScript` statt `SetScript` auf fremden Frames.
- Tooltips: `TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.X, fn)` statt `OnTooltipSetItem`-Hooks; schnell bleiben, da bei jedem Hover aufgerufen.
- Geschützte Aktionen (Secure Frames bewegen/zeigen, Attribute setzen, Bindings) **nicht im Kampf**: `InCombatLockdown()` prüfen, Änderungen in eine Queue legen und bei `PLAYER_REGEN_ENABLED` abarbeiten.
  ```lua
  local queue = {}
  local function RunOOC(fn) if InCombatLockdown() then queue[#queue+1] = fn else fn() end end
  function Events.PLAYER_REGEN_ENABLED() for i = 1, #queue do queue[i]() end wipe(queue) end
  ```
- Für Klick-Aktionen Secure-Templates (`SecureActionButtonTemplate`, `SecureUnitButtonTemplate`) verwenden; Konfiguration nur außerhalb des Kampfs.
- Neue Forbidden Aspects: auf Blizzards Aura-/Nameplate-Objekten keine Scripts hooken/ändern – es wird blockiert.
- Optionen über die native `Settings`-API registrieren (`Settings.RegisterVerticalLayoutCategory`/`RegisterCanvasLayoutCategory` + `Settings.RegisterAddOnCategory`), nicht über alte `InterfaceOptions_*`-Funktionen.

## 8. Robustheit

- Bei Multi-Flavor: Capability-Checks (`if C_Foo and C_Foo.Bar then`) statt Versionsnummern.
- Fehlerisolierung: optionale/experimentelle Features in `pcall`/`xpcall` kapseln, Fehler einmal loggen, Feature deaktivieren statt jeden Frame zu werfen.
- `ADDON_LOADED` korrekt filtern (`if name ~= addonName then return end`), danach unregistern. Alternativ `EventUtil.ContinueOnAddOnLoaded(addonName, fn)`.
- Lokalisierung: `GetLocale()`, Fallback auf enUS; keine Spiel-Strings hart kodieren, sondern `GlobalStrings`/IDs nutzen (Spell-/Item-IDs statt Namen).
- Chat-Ausgaben sparsam; Debug-Logging hinter Flag.

## 9. Anti-Patterns (Checkliste beim Review)

- [ ] `OnUpdate` läuft dauerhaft, auch wenn Frame unsichtbar/Feature inaktiv
- [ ] `RegisterEvent("UNIT_…")` ohne Unit-Filter
- [ ] Tabellen/Closures in Event-Handlern oder Tooltip-Hooks erzeugt
- [ ] String-Konkatenation in Schleifen
- [ ] UI wird bei Login vollständig gebaut, obwohl selten genutzt
- [ ] Arithmetik/Vergleiche auf möglicherweise secret Werten ohne `issecretvalue`-Guard
- [ ] Layout-Berechnung abhängig von Frames, die Secrets anzeigen
- [ ] Globale Variablen ohne Präfix / überschriebene Blizzard-Funktionen
- [ ] Geschützte Frame-Operationen ohne `InCombatLockdown()`-Prüfung
- [ ] Teure Arbeit bei jedem `BAG_UPDATE` statt gebündelt
- [ ] Polling auf Item-/Spell-Daten statt Callbacks
- [ ] Features, die auf Info-Lücken (Disambiguation) bauen

## Quellen

- https://warcraft.wiki.gg/wiki/API:C_AddOnProfiler.GetAddOnMetric
- https://warcraft.wiki.gg/wiki/API_C_AddOnProfiler.CheckForPerformanceMessage
- https://warcraft.wiki.gg/wiki/Patch_12.1.5/API_changes (SetRoundLayoutToNearestPixel)
- https://warcraft.wiki.gg/wiki/TOC_format (LoadOnDemand, LoadWith, LoadSavedVariablesFirst)
- Allgemein: Warcraft Wiki „Secure Execution and Tainting“, Blizzard FrameXML (wow-ui-source) für Pools/ScrollBox/Settings
