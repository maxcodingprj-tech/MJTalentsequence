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
L.TOOLTIP_RECORD_HINT = "Right-click: menu  ·  Shift-click: hide tooltips"
L.TOOLTIP_STOP = "Stop recording (Esc)"

-- Regeln
L.ERR_FULL = "All %d talent points are already in the sequence."
L.ERR_MAXED = "%s is already at max rank."
L.ERR_TIER = "Requires %d points in %s."
L.ERR_GATE_TOTAL = "Requires %d spent talent points."
L.ERR_PREREQ = "Requires %s at max rank."
L.ERR_PREREQ_ANY = "Requires a point in %s."
L.ERR_UNKNOWN_NODE = "This talent is no longer part of the talent tree."
L.STEP_INVALID = "Not possible at this point of the sequence:"
L.ERR_COMBAT = "Not possible in combat."
L.ERR_NOT_OPEN = "Open the talent window first."
L.ERR_NO_CONFIG = "This specialization has no talent tree yet."

-- Menü, Rückfragen, Chat
L.MENU_CLEAR = "Clear sequence"
L.MENU_TOOLTIPS = "Show tooltips"
L.MENU_SETTINGS = "Settings…"
L.CONFIRM_OVERWRITE = "Your talent sequence is complete.\nRecord a new one? The current sequence will be replaced."
L.CONFIRM_CLEAR = "Clear the talent sequence for this specialization?"
L.DONE = "Talent sequence saved: %d/%d points."
L.MIGRATED = "Your talent sequence from MJTalentPath was imported. You can delete the MJTalentPath folder now."

-- Einstellungen
L.SETTING_MINIMAL = "Minimal Footprint"
L.SETTING_MINIMAL_TIP = "Shows only the record button and your next two talents in a small panel on the left of the talent window. While recording, the full bar below the window is used."
L.SETTING_TOOLTIPS_TIP = "Tooltips on the bar and on the record button. Shift-click toggles them as well. Talent tooltips while recording are always shown."

-- Befehle
L.SLASH_HELP = "/mjts – settings  ·  /mjts check – compare the rules with the game"
L.CHECK_NO_TREE = "Open the talent window (N), then run /mjts check again."
L.CHECK_OK = "Rules match the game: %d/%d tier requirements, %d/%d prerequisites."
L.CHECK_BAD = "Rules differ from the game (%d/%d tier requirements, %d/%d prerequisites match). Affected: %s"
L.CHECK_NOTHING = "Nothing to compare yet – spend a few talent points first."
