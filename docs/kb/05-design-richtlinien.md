# 05 – Design-Richtlinien für alle Addons in diesem Projekt

Grundsatz (Vorgabe von Max): **Jedes Addon muss optisch zu WoW Forever passen, und das Interface soll einheitlich bleiben.**

## Was „Forever-Look“ bedeutet

- Forever nutzt die moderne (Mainline-)UI-Engine, aber mit eigenen „Camelot“-Overrides für Shared-Templates (z. B. `SharedUIPanelTemplates`, NineSlice-Layouts) und ein **bronzefarbenes** Grundthema (Rahmen, Buttons, Fenster).
- Spieler können per Experience Preset zwischen „Classic“- und „Enhanced“-Layout wählen; die Optik der Rahmen bleibt dabei modern-bronze.
- Viele Spieler nutzen Reskins (z. B. Pewter = Bronze→Zinn-Umfärbung, ClassicUI Forever, EraUI, ClueUI). Ein Addon sollte daher **mit** dem Standard-Look gehen und nicht dagegen.

## Farbschema (aus Max' Screenshots, 7.11.2026)

Abgeleitet aus Game Menu, Optionsfenster, Karte/Questlog und HUD des Live-Clients. Werte sind gemessene Pixelfarben (gerundet); sie dienen nur dort, wo kein Blizzard-Template/-Atlas passt (z. B. eigene Hintergrundflächen).

| Rolle | Farbe | Wo gesehen | In Lua |
|---|---|---|---|
| Fenster-Hintergrund | `#26201C` (warmes Dunkelbraun, leicht transparent) | Optionsfenster | `0.15, 0.13, 0.11, 0.9` |
| Fenster-Hintergrund, wärmer | `#2A190B` | Game Menu | `0.16, 0.10, 0.04, 0.9` |
| Listen-/Questlog-Hintergrund | `#1A1817` | Questlog | `0.10, 0.09, 0.09, 0.9` |
| Titelleiste / Kopfzeilen-Balken | `#23130B` bzw. `#1F1006` | Optionen, Questlog-Header | – |
| Bronze-Rahmen hell / mittel / dunkel | `#876742` / `#6D512B` / `#573315` | Fenster- und Buttonränder | nur via NineSlice/Atlas |
| Gold-Text (Labels, Titel) | `#FFD100` | überall | `NORMAL_FONT_COLOR` / `GameFontNormal` |
| Weiß (Überschriften, Button-Text) | `#FFFFFF` | „Controls“, Button-Texte | `HIGHLIGHT_FONT_COLOR` / `GameFontHighlight` |
| Button-Rot | `#690000`–`#7C0404` | Game Menu, „Defaults“, „Close“ | `UIPanelButtonTemplate` |
| Auswahl-Hinterlegung | `#3E3211` (dunkles Gold) | gewählte Kategorie in Optionen | – |
| Checkbox-Feld / Haken | `#130F0B` / `#FBDB00` | Optionen | `UICheckButtonTemplate` |
| Erledigt/positiv | `#40BF40` | Questlog | `GREEN_FONT_COLOR` |

Wichtige Erkenntnisse:
- **Standard-Buttons sind in Forever rot** mit Bronzerand und weißer Schrift (`UIPanelButtonTemplate` bekommt das automatisch). Nicht nachbauen, Template nutzen.
- Fenster sind **dunkelbraun und leicht durchscheinend**, nicht schwarz und nicht grau. Eigene Flächen also warm-braun statt neutral-dunkel einfärben.
- Text-Hierarchie: **Weiß** für große Überschriften, **Gold** für Kategorien, Labels und Titel. Grau nur für Deaktiviertes.
- Akzente sparsam: Grün nur für „erledigt/positiv“, Rot für Buttons und Fehler.

## Kleine Icon-/Kanal-Buttons: Bronze-Rahmen (Standard seit MJChat v0.2)

- Für kleine quadratische Buttons (Leisten, Schnellzugriffe) die Rahmen der Forever-Aktionsleisten verwenden: `UI-HUD-ActionBar-IconFrame` (normal), `-Down` (gedrückt), `-Mouseover` (Hover, auch als „aktiv“-Markierung mit ADD), `-Background` (Hintergrund); Seitenverhältnis 46×45.
- Fertige Umsetzung: `MJChat/UI/Widgets.lua` (`ns:CreateBronzeButton`, `ns:SetButtonIcon`, `ns:SetButtonLabel`) – in neue Addons übernehmen statt neu bauen.
- Ausklapp-Menüs an solchen Buttons: gleiche Bronze-Buttons, Tooltips abschaltbar machen (siehe nächster Abschnitt).

## Tooltips auf der Spieloberfläche (Vorgabe von Max, 14.11.2026)

Alles, was direkt auf der Spieloberfläche liegt (HUD-Leisten, Buttons, Symbole – nicht das Optionsfenster), bekommt
**Tooltips nur, wenn sie nötig sind**. Versehentliches Drüberfahren im Kampf soll nichts aufpoppen lassen.

- Nötig heißt: Das Element erklärt sich nicht selbst, und die Info gibt es sonst nirgends (z. B. Zustand + Bedienung
  eines Schalters, Item-Daten). Reine Wiederholung des Namens oder Deko-Infos → kein Tooltip.
- **Gibt es einen Tooltip, muss er abschaltbar sein:**
  - immer eine Checkbox in den Einstellungen (z. B. MJChat „Tooltips anzeigen“, MJThreat „Tooltip am Button“), und
  - bei einzelnen Buttons zusätzlich direkt am Element per **Shift+Linksklick** (MJThreat An/Aus-Button). Beide Wege
    über dieselbe Settings-Variable, damit sie sich mitziehen; beim Umschalten kurzer Chat-Hinweis, wie man ihn
    wieder einschaltet (ohne Tooltip gibt es sonst keinen Hinweis).
  - Alternative, wenn die Info nur selten gebraucht wird: Tooltip **nur bei gehaltener Shift-Taste** (MJSwap-Slots,
    `MODIFIER_STATE_CHANGED`). Das gilt als „aus“ im Normalfall und braucht keinen eigenen Schalter.
- Tooltips im Optionsfenster (Blizzard-Settings) sind davon ausgenommen.

## Regeln

1. **Blizzard-Templates statt eigener Texturen.** Buttons, Fenster, Rahmen, Checkboxen, Slider, Dropdowns von Blizzard-Templates erben (`UIPanelButtonTemplate`, `ButtonFrameTemplate`/`PortraitFrameTemplate`, NineSlice-Layouts, `Settings`-Controls). In Forever bekommen diese automatisch den Camelot-Skin – und Reskin-Addons greifen meist auch auf unsere Frames.
2. **Blizzard-Atlanten und -Icons** (`SetAtlas`, Spell-/Item-Icons) statt selbst gemalter Grafiken. Nur Atlanten verwenden, die im `forever`-Branch von wow-ui-source existieren.
3. **Blizzard-Fontobjekte** (`GameFontNormal` = Gold, `GameFontHighlight` = Weiß, `GameFontNormalSmall` …) statt eigener Fonts/Farben. Farben für Chat-Typen aus `ChatTypeInfo` lesen, nicht hart kodieren.
4. **Eigene Farbflächen nur aus der Tabelle oben**, wenn kein Template passt (z. B. deckendere Unterlage für ein Rad oder ein Panel).
5. **Zurückhaltend:** keine Neon-Farben, keine Flat-Design-Fremdkörper, keine übergroßen Elemente. Tooltips über `GameTooltip`, auf der Spieloberfläche nur wenn nötig und abschaltbar (Abschnitt oben).
6. **Positionierung im Blizzard-Stil:** frei verschiebbar (Drag mit Modifier oder Lock-Option), Position in SavedVariables; wenn sinnvoll, später Edit-Mode-Integration prüfen.
7. **Controller beachten:** Forever hat Gamepad-UI. Wichtige Funktionen auch per Keybind erreichbar machen, nicht nur per Maus.
8. Vor Eigenbau im `forever`-Branch von wow-ui-source nachsehen, wie Blizzard ein ähnliches Element gebaut hat, und dieses Muster übernehmen.
9. Screenshot-Check vor Release: einmal mit Standard-UI, einmal mit einem verbreiteten Reskin (z. B. Pewter oder ClassicUI Forever).

## Projekt-Logos (CurseForge)

Gilt nur für die Logos auf CurseForge, nicht für die Ingame-Optik.

- Ablage: `<Addon>/docs/logo.png` (400×400, CurseForge skaliert darauf) und `logo.svg` (Quelle). `docs/` ist per `.pkgmeta` nicht im Paket.
- Einheitlicher Rahmen: dunkler Schiefergrund, goldener Ring aus 8 Segmenten, goldene Eckbeschläge, Randleisten und Rauten-Nieten.
- In der Mitte ein symbolisches Gold-Motiv mit Lichtkante und leichtem Schein, **ohne Addon-Namen, ohne Sterne**. MJChat: zwei Sprechblasen; MJSwap: zwei versetzte Slots (Schild, Schwert) mit Wechselpfeilen.
- Eigene Grafik, keine Spiel-Icons (CurseForge lehnt allgemeine Spielgrafiken als Logo ab).
- Neues Addon: `logo.svg` eines bestehenden Addons kopieren und nur das Motiv in der Mitte tauschen. Motiv innerhalb von ca. r = 115 um die Mitte halten und bei 32 px prüfen.

## Quellen

- Screenshots des Live-Clients von Max (7.11.2026): HUD, Game Menu, Optionen, Karte & Questlog
- https://www.curseforge.com/wow/addons/pewter (Forever-UI ist bronzefarben)
- https://github.com/Cidan/tv/releases (Camelot-Overrides für SharedUIPanelTemplates/NineSlice)
- https://conquestcapped.com/guides/wow-forever/wow-forever-classic-look/ (Presets, Edit Mode)
