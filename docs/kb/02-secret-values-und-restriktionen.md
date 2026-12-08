# 02 – Secret Values & Addon-Restriktionen (gilt 1:1 für Forever)

## Blizzards Philosophie (bestimmt, was langfristig funktioniert)

- Addons dürfen Informationen **darstellen** (Position, Größe, Farbe, Sound, Layout), aber nicht zur **Quelle** von Informationen werden, die das Spiel nicht selbst liefert.
- Blizzard nennt das „protected values“: das Spiel kennt einen Wert, lässt ein Addon ihn anzeigen, aber das Addon kann ihn weder lesen noch rekonstruieren.
- Explizit unerwünscht: Mechaniken für den Spieler lösen, automatisch markieren, Bewegungsanweisungen geben, erkennen, wer sonst einen Debuff hat.
- „Disambiguation“ (aus vielen harmlosen Signalen geheime Infos erschließen, z. B. Cast-Timing + Pull + Mob-Level → Zauber) wird von Blizzard aktiv nachgeschlossen (siehe Aura-Container in 12.1). **Keine Features auf solchen Lücken bauen** – sie verschwinden.
- Accessibility-Fälle (Sound/Text-Alerts) lässt Blizzard bewusst zu und baut native Werkzeuge dafür aus.

## Was Secret Values sind

- Kampf-APIs können Secret Values zurückgeben (Beispiel `UnitHealth(unit)`).
- Gilt nur auf **getainteten** Ausführungspfaden – also für jeden Addon-Code. Untainteter (Blizzard-)Code sieht normale Werte.
- Ein unerlaubter Zugriff erzeugt **sofort einen Lua-Fehler** (typisch: „attempt to perform arithmetic on a secret number value“).

### Erlaubt mit Secrets (tainted)
- In Variablen, Upvalues und als **Wert** in Tabellen speichern
- An Lua-Funktionen weiterreichen
- Strings/Zahlen konkatenieren; `string.format`, `string.concat`, `string.join` mit Secrets
- `type(secret)` liefert den echten Typ
- Truthiness-Test bei Nicht-Boolean-Secrets (nil = false, alles andere = true)
- An C-APIs übergeben, die als `SecretArguments = "AllowedWhenTainted"` markiert sind (z. B. `StatusBar:SetValue`, `FontString:SetText`)

### Verboten mit Secrets (tainted)
- Arithmetik
- Vergleiche und Boolean-Tests auf Secret-Booleans
- Längenoperator `#`
- Secret als Tabellen-**Key**
- Indexzugriff/Zuweisung auf ein Secret
- Ein Secret als Funktion aufrufen

### Hilfsfunktionen
- `issecretvalue(v)` – ist der Wert secret?
- `canaccessvalue(v)` – darf der aufrufende Code damit arbeiten?
- `canaccesssecrets()` – darf die aktuelle Funktion überhaupt auf Secrets zugreifen?
- `issecrettable(t)`, `canaccesstable(t)` – für Secret-Tabellen („attempted to index a forbidden table“)
- `secretwrap(...)` – macht Werte secret (zum Testen nützlich)
- Namespaces `C_RestrictedActions` (aktuelle Restriktionszustände abfragen) und `C_Secrets` (Secret-Predicates direkt auswerten)

### Wann Werte secret werden (Secret Predicates, Auswahl)
| Predicate | Greift wenn |
|---|---|
| SecretWhenInCombat | Kampf-Restriktion aktiv |
| SecretWhenUnitAuraRestricted / SecretWhenAurasRestricted | Kampf, Encounter, Challenge Mode, PvP-Match |
| SecretWhenCooldownsRestricted | dito; einzelne Spells können „nie/immer secret“ sein |
| SecretOnRestrictedMaps | Spieler ist in Dungeon/Raid |
| SecretInChatMessagingLockdown | Encounter/Challenge/PvP und kommunikationsbeschränkte Maps |
| SecretWhenUnitIdentityRestricted | Unit nicht spielergesteuert und nicht in Gruppe (z. B. `UnitName` eines Mobs im Kampf) |
| SecretWhenUnitHealthMaxRestricted / PowerMax | Unit nicht spielergesteuert |
| SecretWhenUnitSpellCastRestricted | Cast-Infos einer Unit ≠ Spieler/Pet |
| SecretWhenUnitComparisonRestricted | Unit-Vergleiche auf restriktierten Maps; zusammengesetzte Tokens (`boss1target`) immer secret |
| SecretWhenUnitThreat*Restricted | abhängig von den übergebenen Unit-Tokens |

Faustregel: **Daten über den eigenen Charakter/Pet und die eigene Gruppe sind am offensten, Daten über NPCs/Gegner im Kampf am stärksten geschützt.** Open-World außerhalb des Kampfs ist weitgehend frei.

Manche APIs haben Preconditions statt Secrets und liefern dann einfach nichts (`ReturnNothing`) oder werfen (`Error`), z. B. `RequiresNonSecretAura`, `RequiresUnitIdentityAccess`, `RequiresComparableUnitTokens`.

## Secret Aspects & Secret Anchors (wichtig für Frames!)

- Übergibt man ein Secret an eine Widget-Methode, bekommt das Widget einen **Secret Aspect**. Danach liefern die zugehörigen Getter ebenfalls Secrets.
  - Beispiel: `fs:SetText(UnitName("target"))` → Text-Aspect → `fs:GetText()` ist secret.
  - Aspects u. a.: Text, Shown, Scale, Alpha, VertexColor, BarValue, Cooldown, CooldownStyle, TexCoords, Rotation, FrameLevel, FrameStrata (Forever), Desaturation, RadialProgress, ButtonState …
- Aspects lassen sich nur über `obj:SetToDefaults()` zurücksetzen. Testen: `obj:HasSecretAspect(aspect)`, `obj:HasAnySecretAspect()`.
- APIs ohne eigenen Aspect (z. B. `StatusBar:SetValue(secret)`) markieren das **ganze Objekt** als „has secret values“ (`obj:HasSecretValues()`).
  - Dann werden auch **Anker/Positionen secret** – und das propagiert auf alles, was daran geankert ist.
  - Messen (`GetWidth`, `GetPoint`, …) liefert danach Secrets; `ScriptRegion:IsAnchoringSecret()` prüft das; Anker neu setzen kann den Zustand zurücksetzen.
- **Designregel:** Layout-Berechnungen nie auf Frames stützen, die Secrets anzeigen. Layout aus eigenen Konstanten/Einstellungen berechnen, Secret-Anzeige in „Blatt“-Widgets am Ende der Anker-Kette halten.
- *Forbidden Aspects* (12.1) verbieten bestimmte Operationen komplett (Script-Hooks, Parent ändern, Animationsziele ändern, SetTexture …) – v. a. auf Blizzard-eigenen Aura-/Nameplate-Objekten.

## Werkzeuge, um Secrets trotzdem sinnvoll anzuzeigen

- **StatusBar:** `bar:SetMinMaxValues(0, UnitHealthMax(u)); bar:SetValue(UnitHealth(u))` funktioniert mit Secrets.
- **Text:** `fs:SetText(secret)` / `fs:SetFormattedText("%s", secret)` / `string.format` – aber keine eigene Formatierung, die rechnet (keine Abkürzungen per Division, keine Prozent-Berechnung).
- **Curves / ColorCurves:** `C_CurveUtil.CreateCurve()`, `C_CurveUtil.CreateColorCurve()` – native Kurvenobjekte, die einen Secret-Wert auf Farbe/Wert abbilden (z. B. Health-Bar grün→rot), ohne dass Lua den Wert sieht.
- **Durations:** `C_DurationUtil.CreateDuration()`; Duration-Objekte rechnen nativ auf Secrets und lassen sich an `StatusBar:SetTimerDuration()` übergeben (Cast-/Timer-Balken).
- **Cooldowns:** `Cooldown:SetCooldown(...)` akzeptiert Secrets (setzt Cooldown-Aspect).
- **Boolean-Varianten:** `SetAlphaFromBoolean`, `SetVertexColorFromBoolean` – Sichtbarkeit/Farbe aus einem Secret-Boolean ohne `if`.
- **Lokalisierte Zahlen/Strings:** `C_Intl`-Funktionen akzeptieren seit 12.1.5 Secret-Strings.
- Blizzard liefert zunehmend native Bausteine (`UnitFrameUtil`, z. B. `UpdateUnitPvPIndicator`, Raid-Rollen-Icons) – vor Eigenbau prüfen, ob es einen gibt.

### Muster: Secret-sicherer Code für mehrere Flavors

```lua
local issecretvalue = issecretvalue or function() return false end

local function SafeNumber(v)
    -- nur rechnen, wenn erlaubt; sonst nil -> Aufrufer zeigt nur an
    if v == nil or issecretvalue(v) then return nil end
    return v
end

local function UpdateHealth(self, unit)
    local cur, max = UnitHealth(unit), UnitHealthMax(unit)
    self.Bar:SetMinMaxValues(0, max)   -- ok mit Secrets
    self.Bar:SetValue(cur)             -- ok mit Secrets
    local c, m = SafeNumber(cur), SafeNumber(max)
    if c and m and m > 0 then
        self.Text:SetFormattedText("%d%%", c / m * 100)
    else
        self.Text:SetText(cur)         -- Rohwert durchreichen, keine Mathematik
    end
end
```

## Auren: AuraContainer (seit 12.1, Pflicht in Forever)

- Die alte Methode (UnitAura-Scan, `UNIT_AURA` auswerten) funktioniert im restriktierten Zustand nicht mehr verlässlich. Auren werden über **AuraContainer + AuraButton** angezeigt: das Addon beschreibt Filter und liefert Widgets, das Spiel befüllt sie – das Addon sieht die Aura-Daten nie.
- Grundablauf:
  1. `CreateFrame("AuraContainer", name, parent, "CustomAuraContainerTemplate")`
  2. `container:SetUnit("target")`, `container:AddAuraFilter("HELPFUL", { maxFrameCount = N })`
  3. Pro Slot `CreateFrame("AuraButton", nil, container, "CustomAuraButtonTemplate")`, Icon-Texture via `button:SetIcon(tex)`, Dauer-FontString via `button:SetDurationText(fs)`, dann `container:AddAuraFrame(button)`
- Weitere Button-APIs: `AddDispelTypeTexture` (ersetzt das entfernte `SetAuraBorder`), `AddPandemicRegion`, `AddPandemicActiveAnimation` (+ Enter/Leave), `SetCasterName`.
- Sound auf Aura: `C_UnitAuras.AddAuraSound(...)` mit optionalem `throttleSeconds`.
- Blizzard sperrt Änderungen an Aura-Displays, solange Aura-Restriktionen aktiv sind (Kampf, Encounter, M+, PvP) → Konfigurationsänderungen bis Kampfende puffern.
- Der Spieler sieht nur **seine eigenen** Debuffs als Aura-Info; wer im Raid welchen Debuff hat, ist nicht ermittelbar.

## Kampflog & Damage Meter

- `COMBAT_LOG_EVENT_UNFILTERED` ist für Addons nicht mehr nutzbar; `CombatLogGetCurrentEventInfo()` liefert Secrets. `COMBAT_LOG_EVENT_INTERNAL_UNFILTERED` ist engine-intern – nicht verwenden.
- Meter bauen auf **`C_DamageMeter`** auf (z. B. `C_DamageMeter.GetCombatSessionFromType(Enum.DamageMeterSessionType.Current, metric)`), Events `DAMAGE_METER_CURRENT_SESSION_UPDATED`, `DAMAGE_METER_COMBAT_SESSION_UPDATED`, `DAMAGE_METER_RESET`. Daten werden serverseitig erfasst.
- Im Kampf sind u. a. `name`, `totalAmount`, `amountPerSecond` und `maxAmount` secret; Klasse, Spec-Icon, GUID, `isLocalPlayer` nicht. Die Reihenfolge ist von der API vorsortiert – **nicht selbst sortieren/summieren**, keine Prozent- oder Total-Zeile im Kampf. Nach Kampfende sind alle Werte lesbar.
- Typischer Bug aus Ports: Snapshot-Diffing (`total - snapshot`, `delta > 0`) auf Secrets → Fehler.

## Kommunikation

- `SecretInChatMessagingLockdown`: in Encounters, M+, PvP-Matches und auf kommunikationsbeschränkten Maps (Dungeon/Raid) sind Chat-bezogene Daten restriktiert. Addon-Kommunikation dort **nicht als verlässlich einplanen**.
- Trial-Accounts können in Forever keine Addon-Messages senden.

### Chat-Sperre und die Chat-Eingabezeile (verifiziert im forever-Quellcode, Nov. 2026)

- Abfrage: `C_ChatInfo.InChatMessagingLockdown()` bzw. `C_RestrictedActions.IsAddOnRestrictionActive(Enum.AddOnRestrictionType.Chat)`; Event `ADDON_RESTRICTION_STATE_CHANGED(type, state)` (`Enum.AddOnRestrictionState`: Inactive, Activating, Active). Test: `/console addonChatRestrictionsForced 1`.
- Während der Sperre werden Sende-Aufrufe aus Addon-Code blockiert; eingehende Whisper liefern Text und Absender als Secrets.
- Kanal und Standardkanal der Eingabezeile sind Frame-Attribute (`chatType`, `stickyType`). Setzt Addon-Code den Kanal (auch indirekt über `ChatFrameUtil.OpenChat`), ist der Wert getaintet; beim Senden wird er zum Standardkanal. Unter Sperre blockiert das dann auch Blizzards eigenes Senden.
- Sicher sind: Blizzard-Bindings (`REPLY`, `REPLY2`, `OPENCHAT`) und Emotes über `C_ChatInfo.PerformEmote` (berühren die Eingabezeile nicht).
- **`C_ChatInfo.PerformEmote` gibt „restricted“ zurück, nicht „success“** – trotz des Namens in der API-Doku.
  - `true` heißt: nicht ausgeführt. So wertet es Blizzards `ChatFrameEditBox.lua` aus.
  - Ingame bestätigt (MJChat, Nov. 2026): Ein erfolgreiches Emote liefert `false`.
- Regel für Chat-Addons: Eingabezeile unter Sperre nie anfassen; wo möglich Blizzard-Bindings statt eigener Funktionen belegen.

### Chatfenster aus Addon-Code verändern (MJChat-Erfahrungen, Nov. 2026)

- Nachrichtenlisten (`messageTypeList`, `channelList`) über `AddMessageGroup`/`AddChannel` aus Addon-Code sind bis zum nächsten `/reload` getaintet → nach dem Umbau ein Neuladen anbieten. Nach dem Reload baut Blizzard sie aus den Server-Einstellungen sauber auf.
- Die Breite von `ChatFrame1` gehört dem **Bearbeitungsmodus** (Edit-Mode-Einstellung). `FCF_RestorePositionAndDimensions` überspringt ChatFrame1. Eigene Breiten nach dem Anwenden des Layouts setzen: `hooksecurefunc(ChatFrame1, "UpdateSystemSettingWidth", …)` und `EventRegistry` „EditMode.Enter“/„EditMode.Exit“.
- `FCF_FadeInChatFrame`/`FCF_FadeOutChatFrame`/`UIFrameFade*` **nicht aus Addon-Code aufrufen**. Sie schreiben in die gemeinsame `FADEFRAMES`-Liste, die Blizzard extra mit `securecallfunction` gegen Taint abschirmt. Für eigene Flächen Alpha und Farbe vom Blizzard-Hintergrund nur **lesen**.
- Fenster-Felder (`oldAlpha`, `hasBeenFaded`, `buttonSide` …) nicht beschreiben; die liest Blizzards Chat-Code in seinen Update-Schleifen.

## Was praktisch weiterhin gut geht

- Quest-, Karten-, Navigations-, Taschen-, Bank-, Auktionshaus-, Berufe-, Tooltip-, Chat-, Gilden-, Sammlungs-, Kalender-Addons
- Unitframes/Raidframes/Nameplates im Sinne von **Layout und Optik** (mit Secret-fähigen Widgets)
- Boss-Timer über die native Encounter-/Timeline-Infrastruktur
- Alles außerhalb des Kampfs und außerhalb restriktierter Instanzen

## Was nicht (mehr) geht

- Eigene Kampflog-Parser, eigene DPS-Berechnung im Kampf
- WeakAuras-artige Logik („wenn HP < 20 %, dann …“) im Kampf; WeakAuras selbst hat keine offizielle Forever-Version (Community-Port: Musca Auras)
- Aura-Scanning von Gruppenmitgliedern/Gegnern im Kampf
- Interrupt-/Cooldown-Tracker anderer Spieler: gefährdet; Blizzard hat weitere Restriktionen für Interrupt-Tracker angekündigt (zuerst Retail, dann Forever)
- Layer-Erkennung über GUIDs

## Testen ohne Raid

Diese CVars simulieren Restriktionen (nicht persistent über Neustarts):

```
/console addonCombatRestrictionsForced 1
/console addonEncounterRestrictionsForced 1
/console addonMapRestrictionsForced 1
/console addonChatRestrictionsForced 1
/console addonPvPMatchRestrictionsForced 1
/console addonChallengeModeRestrictionsForced 1
```
Workflow: jedes Feature einmal mit allen Flags = 1 durchspielen. Jeder Lua-Fehler ist ein Bug, der im echten Kampf auftritt.

Mock-Tests: Rückgabewerte von Blizzard-APIs im Mock so setzen, wie Blizzards eigener Code sie auswertet, nicht wie die API-Doku sie benennt. Der PerformEmote-Fehler fiel im Mock nicht auf, weil der Mock `true` zurückgab.

## Quellen

- https://warcraft.wiki.gg/wiki/Secret_Values
- https://warcraft.wiki.gg/wiki/Secret_aspects
- https://warcraft.wiki.gg/wiki/Patch_12.1.0/API_changes und /notes
- https://warcraft.wiki.gg/wiki/Patch_12.1.5/API_changes/notes
- https://warcraft.wiki.gg/wiki/Damage_Meter
- https://news.blizzard.com/en-us/article/24246290/combat-philosophy-and-addon-disarmament-in-midnight
- https://kami-labs.fr/en/wow-classic/wow-forever-addons-restreints-comme-sur-midnight/
- https://www.curseforge.com/wow/addons/recount-revived (C_DamageMeter-Port-Erfahrungen)
- https://github.com/Xerrion/DragonShout/issues/28 (CLEU-Wegfall)
- https://github.com/Bl4ut0/Decursive/releases (AuraContainer-Port)
- wow-ui-source (Branch forever): Blizzard_ChatFrameBase/Shared/ChatFrameEditBox.lua (PerformEmote-Auswertung), Blizzard_SharedXMLBase/FrameUtil.lua (UIFrameFade), Blizzard_EditMode/Shared/EditModeSystemTemplates.lua (EditModeChatFrameSystemMixin)
