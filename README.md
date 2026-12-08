# MJ Talent Sequence

**Record your talent order right in the WoW Forever talent window – then follow it point by point while you level.**

No website, no import strings, no guessing. Open your talents, click the record button, click your talents in the order you want to learn them. MJ Talent Sequence checks every click against the real rules of the talent tree, so the sequence you record is always one you can actually play.

## Features

- **Record in the talent window itself.** Click the slim record button on the left of the bar, then click talents. Left-click adds a point, right-click takes the last one back, Esc stops. Recording ends on its own at 51 points (level 10–60).
- **The tree shows your planned state, not your real one.** While recording, every talent is drawn the way the game would show it after the points you have recorded: green when you can take it, gold when it's maxed, greyed out and locked when the tree doesn't have enough points yet, grey when a prerequisite is missing. The real rank numbers and tier boxes are hidden until you stop.
- **Rules straight from the talent tree.** Tier requirements (5 points per row in that tree), prerequisite arrows and max ranks are read from the tree itself – so it works for every class. While recording, only the points you record count; talents your character already has are ignored. `/mjts check` compares the rules with the game for your character, if you ever want to be sure.
- **Import from Wowhead or Icy Veins.** Paste a link from either WoW Forever talent calculator. Icy Veins links always carry the order. Wowhead links: with a "Talent Order" it is taken over exactly; without one, a sensible levelling order is built for you (you pick the tree to start with). Everything is checked against the rules.
- **Preview a sequence in the tree.** See the planned tree before you level: planned talents with their target rank and the levels they are learned at. Click an icon in the bar to see the tree up to that level.
- **Edit any time.** While recording, click an icon in the bar to insert talents before it, right-click to remove a point. Changes that would break a later step are refused with the reason.
- **See what you already have.** While recording, talents your character has already learned show a small blue rank badge.
- **Follow it while levelling.** A bar below the talent window shows the whole sequence with the level for each point. Talents you already have are ticked off, the next one is highlighted in the bar and glows in the tree – but only when you actually have a free talent point.
- **Starts where you are.** Already level 25? Everything you've learned counts as done, the next talent is the first one you're missing.
- **As many sequences as you like.** Keep a levelling sequence, a respec plan and a few experiments side by side, saved per character. Switch them in the cog menu; hover a sequence there to copy, rename, clear or delete it – nothing gets overwritten by accident.
- **Dual spec:** primary and secondary specialization each pick their own sequence (or share one). The glow follows your active spec.
- **Minimal Footprint** (optional): a small panel next to the window with just the record button and your next two talents.
- **Fits your talents.** Already spent points differently than the sequence? A warning icon shows it, and one click moves the points you already have to the front – the rest of the sequence keeps its order. Or let the bar simply show the sequence adjusted to your talents, without changing it.
- **Warns about broken sequences.** If a talent changes in a patch, the affected step is marked red with the reason.
- Tooltips everywhere, and they can be turned off (cog menu, or Shift-click the record button).
- English and German.

## Screenshots

![Preview a sequence in the tree](https://raw.githubusercontent.com/maxcodingprj-tech/MJTalentsequence/main/docs/screenshots/preview.jpg)
![Follow the sequence while levelling](https://raw.githubusercontent.com/maxcodingprj-tech/MJTalentsequence/main/docs/screenshots/levelling.jpg)
![Warning when your learned talents differ from the sequence](https://raw.githubusercontent.com/maxcodingprj-tech/MJTalentsequence/main/docs/screenshots/adjust.jpg)
![Minimal Footprint side panel](https://raw.githubusercontent.com/maxcodingprj-tech/MJTalentsequence/main/docs/screenshots/minimal-footprint.jpg)
![Cog menu with several sequences](https://raw.githubusercontent.com/maxcodingprj-tech/MJTalentsequence/main/docs/screenshots/menu.jpg)
![Import from Wowhead or Icy Veins](https://raw.githubusercontent.com/maxcodingprj-tech/MJTalentsequence/main/docs/screenshots/import.jpg)

## How to use

1. Open the talent window (`N`).
2. Click the record button on the left of the bar below the window.
3. Click your talents in the order you want to learn them. Right-click to undo, Esc to stop.
4. Level up: the next talent glows when you have a free point.

The small cog above the record button opens the menu: pick sequences (hover one to manage it), preview a sequence in the tree, import from Wowhead or Icy Veins, display options and a rule check – all without leaving the talent window.

## Where do I get an import link?

- **Wowhead** (WoW Forever talent calculator): build your talents, click **Share**, then **Copy Link**. Open the "Talent Order" panel first if you want the exact order – without it, a levelling order is suggested.
- **Icy Veins** (WoW Forever talent calculator): open the build in the calculator and copy the address from your browser's address bar (it ends in `#tc-…`).

Paste the link via the cog menu › *Import (Wowhead / Icy Veins)…* or `/mjts import`.

## Commands

- `/mjts` – settings (also in *Options › AddOns* and the AddOn menu on the minimap)
- `/mjts import` – import a sequence from the Wowhead or Icy Veins talent calculator
- `/mjts check` – compare the addon's rules with the game for your character

## Good to know

- The addon never spends, refunds or applies talent points. It only records and shows.
- Made for **World of Warcraft: Forever** and its standard talent window. It doesn't load on other game versions; addons that replace the talent window aren't supported.
- Source code and issues: https://github.com/maxcodingprj-tech/MJTalentsequence (MIT License)

---

## Deutsch

**Talent-Reihenfolge direkt im Talentfenster aufnehmen und beim Leveln Punkt für Punkt abarbeiten.**

Talentfenster öffnen, links auf den Aufnahme-Knopf klicken, Talente in der gewünschten Reihenfolge anklicken (Rechtsklick: zurück, Esc: beenden). Das Zahnrad über dem Aufnahme-Knopf öffnet das Menü: beliebig viele Sequenzen pro Charakter anlegen, wechseln, kopieren, umbenennen, löschen, Vorschau im Baum, Import aus Wowhead und Icy Veins (auch Wowhead-Links ohne Reihenfolge) und alle Optionen. Passen deine gelernten Talente nicht zur Sequenz, zeigt ein Warnsymbol das an und passt sie auf Klick an. Während der Aufnahme zeigt der Baum den geplanten Stand: grün wählbar, gold voll, ausgegraut und gesperrt, wenn im Baum noch Punkte fehlen. Die Regeln kommen aus den Daten des Spiels und gelten für alle Klassen. Beim Leveln zeigt die Leiste unter dem Fenster die nächsten Talente; das nächste leuchtet, sobald ein Talentpunkt frei ist. `/mjts` öffnet die Einstellungen, `/mjts check` vergleicht die Regeln mit dem Spiel.

**Import-Links:** Wowhead-Talentrechner (Forever): „Share“ → „Copy Link“. Icy Veins: den Build im Rechner öffnen und die Adresse aus der Adresszeile des Browsers kopieren. Entworfen für das Standard-Talentfenster von WoW Forever.
