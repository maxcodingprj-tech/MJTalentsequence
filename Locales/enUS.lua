local _, ns = ...
ns.L = ns.L or {}
local L = ns.L

-- Leiste
L.EMPTY = "No talent sequence yet. Click the record button on the left and click your talents in the order you want to learn them."
L.EMPTY_RECORDING = "Click your talents in the order you want to learn them."
L.HINT_RECORDING = "Right-click: undo  ·  Esc: stop"
L.LEVEL = "Level %d"
L.LEVELS = "Levels %d–%d"
L.RANK = "Rank %d/%d"
L.RANKS = "Ranks %d–%d/%d"
L.NEXT = "Next talent"
L.NOT_PURCHASABLE = "You can't learn this talent right now."
L.TOOLTIP_HINT = "Shift-click: hide tooltips"
L.TOOLTIPS_OFF = "Tooltips hidden. Shift-click the record button or an icon to show them again."
L.TOOLTIPS_ON = "Tooltips shown."
L.RECORDED = "Recorded: %d/%d"

-- Aufnahme-Knopf
L.TOOLTIP_RECORD = "Record your talent order"
L.TOOLTIP_RECORD_HINT = "Shift-click: hide tooltips"
L.TOOLTIP_STOP = "Stop recording (Esc)"

-- Regeln
L.ERR_FULL = "All %d talent points are already in the sequence."
L.ERR_MAXED = "%s is already at max rank."
L.ERR_TIER = "Requires %d points in %s."
L.ERR_PREREQ = "Requires %s at max rank."
L.ERR_UNKNOWN_NODE = "This talent is no longer part of the talent tree."
L.STEP_INVALID = "Not possible at this point of the sequence:"
L.ERR_COMBAT = "Not possible in combat."
L.ERR_NOT_OPEN = "Open the talent window first."
L.ERR_NO_CONFIG = "This specialization has no talent tree yet."

-- Menü, Rückfragen, Chat
L.MENU_CLEAR = "Clear sequence…"
L.MENU_TOOLTIPS = "Show tooltips"

L.CONFIRM_OVERWRITE = "Your talent sequence is complete.\nEdit it, or record a new one? Recording a new one replaces the current sequence."
L.CONFIRM_CLEAR = "Clear all talents from the sequence \"%s\"?"
L.DONE = "Talent sequence saved: %d/%d points."
L.MIGRATED = "Your talent sequence from MJTalentPath was imported. You can delete the MJTalentPath folder now."

-- Einstellungen
L.SETTING_MINIMAL = "Minimal Footprint"
L.SETTING_MINIMAL_TIP = "Shows only the record button and your next two talents in a small panel on the left of the talent window. While recording, the full bar below the window is used."
L.SETTING_TOOLTIPS_TIP = "Tooltips on the bar and on the record button. Shift-click toggles them as well. Talent tooltips while recording are always shown."

-- Befehle
L.SLASH_HELP = "/mjts – settings  ·  /mjts import – import from Wowhead or Icy Veins  ·  /mjts check – compare the rules with the game"
L.CHECK_NO_TREE = "Open the talent window (N), then run /mjts check again."
L.CHECK_OK = "Rules match the game: %d/%d tier requirements, %d/%d prerequisites."
L.CHECK_BAD = "Rules differ from the game (%d/%d tier requirements, %d/%d prerequisites match). Affected: %s"
L.CHECK_NOTHING = "Nothing to compare yet – spend a few talent points first."
L.BUTTON_EDIT = "Edit"
L.BUTTON_RECORD_NEW = "Record new"
L.HINT_INSERT = "Inserting at level %d  ·  Click the + slot to add at the end"
L.SLOT_EDIT_HINT = "Click: insert new talents before this one  ·  Right-click: remove this point"
L.LEARNED = "Already learned: %d/%d"
L.ERR_REMOVE_BREAKS = "Can't remove this point: level %d would no longer be possible (%s)"
L.MENU_IMPORT = "Import (Wowhead / Icy Veins)…"
L.BUTTON_IMPORT = "Import"
L.IMPORT_PROMPT = "Paste a link from the WoW Forever talent calculator of Wowhead or Icy Veins.\nIf a Wowhead link has no \"Talent Order\", a sensible order is created for you."
L.IMPORT_INVALID = "That doesn't look like a link from the Wowhead or Icy Veins talent calculator."
L.IMPORT_MISMATCH = "The link doesn't match your talent tree (different class or game version?). Nothing was imported."
L.IMPORT_RULES = "The imported order breaks the talent rules at level %d: %s"
L.IMPORT_WRONG_CLASS = "That link is for a different class."
L.CONFIRM_IMPORT_REPLACE = "Replace the sequence \"%s\" with the imported one, or import it as a new sequence?"
L.IMPORTED = "Talent sequence imported: %d/%d points."

-- Sequenzen (1.2.0)
L.SEQ_DEFAULT = "Sequence %d"
L.SEQ_PRIMARY = "Primary"
L.SEQ_SECONDARY = "Secondary"
L.SEQ_COPY_NAME = "%s (copy)"
L.SEQ_CURRENT = "Sequence: %s"
L.SEQ_ENTRY = "%s  (%d/%d)"
L.SEQ_FOR_PRIMARY = "Sequence for Primary"
L.SEQ_FOR_SECONDARY = "Sequence for Secondary"
L.SEQ_SWITCHED = "Now using the sequence \"%s\"."
L.SEQ_CREATED = "New sequence \"%s\" created."
L.SEQ_RENAME_PROMPT = "New name for the sequence \"%s\":"
L.CONFIRM_DELETE = "Delete the sequence \"%s\"? This can't be undone."
L.TOOLTIP_MENU = "Menu and settings"
L.TOOLTIP_MENU_HINT = "Switch or manage sequences, import, options"
L.MENU_MANAGE = "Manage sequence"
L.MENU_SEQ_NEW = "New empty sequence"
L.MENU_SEQ_COPY = "Copy this sequence"
L.MENU_SEQ_RENAME = "Rename…"
L.MENU_SEQ_DELETE = "Delete sequence…"
L.MENU_CHECK = "Compare rules with the game"
L.BUTTON_REPLACE = "Replace"
L.BUTTON_IMPORT_NEW = "New sequence"

-- Abgleich mit der echten Skillung (1.2.0)
L.DEV_TITLE = "This sequence doesn't match the talents you already have."
L.DEV_EARLY = "%d of your points come later in the sequence – you learned them earlier."
L.DEV_EXTRA = "%d of your points aren't in the sequence at all – it can't be followed exactly any more."
L.DEV_DROPPED = "Adjusting drops the last %d points of the sequence (more than 51)."
L.DEV_ORDER = "Your points are in a different order than the sequence."
L.DEV_CLICK = "Click: adjust automatically"
L.ADJUST_EXPLAIN = "Adjust automatically? Points you already have move to the front, the rest of the sequence keeps its order."
L.BUTTON_ADJUST = "Adjust"
L.SEQ_ADJUSTED_NAME = "%s (adjusted)"
L.ADJUSTED = "Sequence \"%s\" adjusted to your talents: %d/%d points."

-- Import ohne Reihenfolge, automatisch anpassen (1.2.0)
L.IMPORT_START_TREE = "Start with which tree?"
L.IMPORT_TREE_ENTRY = "%s  (%d points)"
L.IMPORT_GENERATED = "The link had no talent order – created one: tree by tree, single-point talents as soon as they unlock, then top to bottom. You can edit it any time."
L.SETTING_AUTO_ADJUST = "Adjust to my talents automatically"
L.SETTING_AUTO_ADJUST_TIP = "If your learned talents differ from the sequence, the bar shows the sequence adjusted to them (learned points first, the rest in its order). The saved sequence itself stays unchanged."
L.ADJUSTED_VIEW = "Shown adjusted to your talents – the saved sequence is unchanged."
L.IMPORT_UNKNOWN_TALENT = "The link contains talents this version of the addon doesn't know yet. Nothing was imported – please update the addon."

-- Vorschau im Baum (1.2.0)
L.MENU_PREVIEW = "Preview sequence in the tree"
L.PREVIEW_ON = "Preview: the tree shows your sequence with the level of each talent. Click an icon in the bar to see the state up to that level. Esc ends the preview."
L.PREVIEW_PLANNED = "In the sequence: %s (rank %d/%d)"
L.PREVIEW_NOT_PLANNED = "Not in the sequence"
L.SLOT_PREVIEW_HINT = "Click: show the tree up to here (again: whole sequence)"
