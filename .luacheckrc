std = "lua51"
max_line_length = false
self = false

exclude_files = { ".release/", "Libs/", "tests/" }

-- Globals, die MJ Talent Sequence bewusst anlegt bzw. schreibt
globals = {
	"MJTalentSequenceDB", "MJTalentSequenceCharDB",
	"MJTalentSequence_OnAddonCompartmentClick",
	"SLASH_MJTALENTSEQUENCE1", "SLASH_MJTALENTSEQUENCE2",
	"SlashCmdList", "StaticPopupDialogs",
}

-- WoW-API, die gelesen wird (MJTalentPath*: nur für die einmalige Übernahme, per rawget)
read_globals = {
	"CreateFrame", "UIParent", "PlayerSpellsFrame", "DEFAULT_CHAT_FRAME", "UIErrorsFrame",
	"GameTooltip", "GameTooltip_Hide", "C_Timer", "C_Traits", "C_Spell", "C_Texture", "C_AddOns",
	"C_SpecializationInfo", "C_EventUtils", "Enum", "EventUtil", "MenuUtil", "Settings", "NineSliceUtil",
	"SOUNDKIT", "PlaySound", "StaticPopup_Show", "YES", "NO", "InCombatLockdown",
	"IsShiftKeyDown", "UnitClass", "CANCEL", "IsAltKeyDown", "hooksecurefunc", "geterrorhandler", "wipe",
}
