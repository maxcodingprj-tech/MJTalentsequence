# MJ Talent Sequence

## 1.2.0 (08.12.2026)

### New
- **Multiple sequences:** keep as many talent sequences per character as you like (levelling, respec plans,
  experiments). Primary and secondary spec each pick one, or share the same. Create, copy, rename, clear and
  delete them in the cog menu (hover a sequence for its options). Your existing sequences become "Primary" and "Secondary".
- **Preview a sequence in the tree:** *Preview sequence in the tree* (menu) shows the planned tree: planned
  talents with their target rank and the levels they are learned at, everything else greyed out. Click an icon in
  the bar to see the tree up to that level. Nothing can be changed during the preview; Esc ends it.
- **Cog menu:** a small cog above the record button opens the menu. Everything is in there – sequences, preview,
  import, display options, rule check – so you never have to leave the talent window (Blizzard's settings window
  closes it).
- **Sequence vs. your learned talents:** if the talents you already have don't match the sequence (a point learned
  earlier than planned, or points the sequence doesn't contain), a warning icon appears on the bar. Click it to
  adjust the sequence: points you already have move to the front, the rest keeps its order. *Adjust a copy* keeps
  the original. Switching, copying or importing a sequence asks right away.
- **"Show adjusted to my learned talents"** (menu and settings): the bar follows your learned talents without
  touching the saved sequence – handy if you deviate a little but want to keep the original. A blue info icon
  shows when this is active.
- **Import from Icy Veins:** links from the Icy Veins WoW Forever talent calculator (`…-talent-calculator#tc-…`)
  are imported with their exact order.
- **Wowhead links without a talent order** can be imported now. If points are spread over several trees, you pick
  the tree to start with. The order is built tree by tree: single-point talents as soon as they unlock, then talents
  behind a prerequisite, prerequisites themselves, finishing started talents, otherwise top to bottom.
- Importing into a sequence that already has talents offers *Replace* or *Import as new*. New imports are named
  after source and main tree (e.g. `WH-Combat`, `ICV-Assassination`) and you can type your own name right away.

### Improved
- Hover a sequence in the menu to copy, rename, clear or delete it – no need to switch to it first.
- The import dialog explains where to get the links (Wowhead: *Share › Copy Link*; Icy Veins: the address of
  the build in the calculator).
- Fewer pop-ups and sounds: after an import there is no extra *Adjust?* question (the warning icon shows a
  mismatch), and each action plays at most one sound. The adjust question's third button is now *Keep as is*.
- Cog and record button are the same size in the full bar.
- Clearer labels everywhere: menu entries name the sequence they act on (*Clear "Primary"…*), greyed-out entries
  explain why, confirmation buttons say what they do (*Erase and record new*, *Replace*, *Adjust this one*).
- The record button tooltip tells you what a click does right now (record, continue at n/51, edit, finish).
- The bar shows how to end recording or preview (Esc), also in narrow windows.
- Chat messages name the sequence (*Sequence "WH-Combat" saved: 51/51 points*).
- Recording stopped by combat now says so – your points are kept.

### Fixed
- Right-clicking the record button no longer opens the menu; it sometimes ended up asking to record instead.
- Confirmations that stay open while you switch sequences now always act on the sequence named in them.
- Importing while recording ends the recording first.
- Inspecting another player ends a running preview or recording.
- Locked talents no longer shine through the recording / preview overlay.
- Picking a sequence in the menu now closes it, instead of leaving the old selection checked until reopened.
- Bar hints never wrap onto a second line; in narrow windows the short form is shown.

## 1.1.0 (07.12.2026 – not released separately, included in 1.2.0)

- **Import from Wowhead:** paste a link from the Wowhead WoW Forever talent calculator (with the "Talent Order"
  panel open) via the menu or `/mjts import`. The order is mapped onto your in-game talent tree and checked
  against the rules; links that don't match your tree are refused instead of imported half-right.
- **Edit a sequence:** while recording, click an icon in the bar to place an insert marker before it – new
  talents are inserted there and the tree shows the state at that point. Right-click an icon to remove that point.
  Edits that would make a later step impossible are refused with the reason. A complete sequence now offers
  *Edit* or *Record new*.
- **Already learned talents** are marked with a small blue rank badge while recording, and listed in the tooltip.

## 1.0.0 (06.12.2026)

First public release (formerly MJTalentPath).

- Renamed to **MJ Talent Sequence** (`/mjts`). Sequences from MJTalentPath are imported once automatically
  while the old MJTalentPath folder is still installed.
- Recording now shows the planned state in the talent tree the way the game would: talents locked by a tier
  requirement are greyed out with the lock border, missing prerequisites are grey, available talents green,
  maxed talents gold. The real rank numbers, glows and tier boxes are hidden while recording and restored after.
- Fixed: the settings page and `/mjts` did nothing (settings were never registered).
- The bar and the settings page now always agree (menu, Shift-click and settings use the same setting).
- Fixed: tier requirements were read from the game's "points still needed" value, so talents you had already
  spent counted towards the recording (a row needing 10 points could unlock after 3 recorded points). Recording
  now ignores your learned talents completely: tier requirement = row × 5 points recorded in that tree.
- Dual spec: each specialization has its own sequence; the bar always shows the sequence of the tab you're
  looking at, the tree glow only appears for your active specialization and follows spec switches.
- Compact mode (Minimal Footprint): the panel frame scales with the panel and shows a placeholder when nothing
  is recorded yet, instead of overlapping frame pieces.
- New `/mjts check` compares the rules with the game for your character.
- Saved sequences are checked against the current tree: impossible steps are marked red with the reason,
  talents that no longer exist are skipped.
- The next talent only glows when the game actually lets you learn it.
- "Clear sequence" is disabled when there is nothing to clear; recording is refused when the talent window
  is closed or the specialization has no talent tree yet.
- Entry in the AddOn menu (minimap), own addon icon in the AddOn list.
- Errors in the UI are isolated: the bar hides and the error is reported once instead of on every event.
- Fewer event registrations while not recording.

## Vorgänger MJTalentPath (privat)

- 1.1: senkrechter Aufnahme-Knopf, Schwellen aus Spieldaten (Vigor-Fix), farbige Icons beim Aufnehmen,
  Leuchten nur bei freiem Punkt, Minimal Footprint, Bronze-Knopf.
- 1.0: erste Version.
