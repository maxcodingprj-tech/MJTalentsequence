local _, ns = ...
ns.L = ns.L or {}
local L = ns.L

-- Leiste
L.EMPTY = "Noch keine Talent-Reihenfolge. Klicke links auf den Aufnahme-Knopf und dann deine Talente in der gewünschten Reihenfolge."
L.EMPTY_RECORDING = "Klicke deine Talente in der Reihenfolge an, in der du sie lernen willst."
L.HINT_RECORDING = "Rechtsklick: zurück  ·  Esc: beenden"
L.LEVEL = "Stufe %d"
L.LEVELS = "Stufen %d–%d"
L.RANK = "Rang %d/%d"
L.RANKS = "Ränge %d–%d/%d"
L.NEXT = "Nächstes Talent"
L.NOT_PURCHASABLE = "Dieses Talent kannst du gerade nicht lernen."
L.TOOLTIP_HINT = "Shift-Klick: Tooltips ausblenden"
L.TOOLTIPS_OFF = "Tooltips ausgeblendet. Shift-Klick auf den Aufnahme-Knopf oder ein Symbol blendet sie wieder ein."
L.TOOLTIPS_ON = "Tooltips eingeblendet."
L.RECORDED = "Aufgenommen: %d/%d"

-- Aufnahme-Knopf
L.TOOLTIP_RECORD = "Talent-Reihenfolge aufnehmen"
L.TOOLTIP_RECORD_HINT = "Rechtsklick: Menü  ·  Shift-Klick: Tooltips aus"
L.TOOLTIP_STOP = "Aufnahme beenden (Esc)"

-- Regeln
L.ERR_FULL = "Alle %d Talentpunkte sind schon in der Reihenfolge."
L.ERR_MAXED = "%s hat bereits den höchsten Rang."
L.ERR_TIER = "Benötigt %d Punkte in %s."
L.ERR_PREREQ = "Benötigt %s auf höchstem Rang."
L.ERR_UNKNOWN_NODE = "Dieses Talent gibt es im Talentbaum nicht mehr."
L.STEP_INVALID = "An dieser Stelle der Reihenfolge nicht möglich:"
L.ERR_COMBAT = "Im Kampf nicht möglich."
L.ERR_NOT_OPEN = "Öffne zuerst das Talentfenster."
L.ERR_NO_CONFIG = "Diese Spezialisierung hat noch keinen Talentbaum."

-- Menü, Rückfragen, Chat
L.MENU_CLEAR = "Reihenfolge löschen"
L.MENU_TOOLTIPS = "Tooltips anzeigen"
L.MENU_SETTINGS = "Einstellungen …"
L.CONFIRM_OVERWRITE = "Deine Talent-Reihenfolge ist vollständig.\nBearbeiten oder neu aufnehmen? Neu aufnehmen ersetzt die aktuelle Reihenfolge."
L.CONFIRM_CLEAR = "Talent-Reihenfolge für diese Spezialisierung löschen?"
L.DONE = "Talent-Reihenfolge gespeichert: %d/%d Punkte."
L.MIGRATED = "Deine Talent-Reihenfolge aus MJTalentPath wurde übernommen. Den Ordner MJTalentPath kannst du jetzt löschen."

-- Einstellungen
L.SETTING_MINIMAL = "Minimal Footprint (kompakt)"
L.SETTING_MINIMAL_TIP = "Zeigt nur den Aufnahme-Knopf und die nächsten zwei Talente in einer kleinen Leiste links am Talentfenster. Beim Aufnehmen wird die volle Leiste unter dem Fenster verwendet."
L.SETTING_TOOLTIPS_TIP = "Tooltips in der Leiste und am Aufnahme-Knopf. Shift-Klick schaltet sie ebenfalls um. Talent-Tooltips während der Aufnahme bleiben immer an."

-- Befehle
L.SLASH_HELP = "/mjts – Einstellungen  ·  /mjts import – aus Wowhead importieren  ·  /mjts check – Regeln mit dem Spiel vergleichen"
L.CHECK_NO_TREE = "Öffne das Talentfenster (N) und gib dann /mjts check noch einmal ein."
L.CHECK_OK = "Regeln stimmen mit dem Spiel überein: %d/%d Punkte-Schwellen, %d/%d Voraussetzungen."
L.CHECK_BAD = "Regeln weichen vom Spiel ab (%d/%d Punkte-Schwellen, %d/%d Voraussetzungen stimmen). Betroffen: %s"
L.CHECK_NOTHING = "Noch nichts zu vergleichen – vergib zuerst ein paar Talentpunkte."
L.BUTTON_EDIT = "Bearbeiten"
L.BUTTON_RECORD_NEW = "Neu aufnehmen"
L.HINT_INSERT = "Einfügen bei Stufe %d  ·  Klick auf das +-Feld: hinten anfügen"
L.SLOT_EDIT_HINT = "Klick: neue Talente vor diesem einfügen  ·  Rechtsklick: diesen Punkt entfernen"
L.LEARNED = "Schon gelernt: %d/%d"
L.ERR_REMOVE_BREAKS = "Punkt kann nicht entfernt werden: Stufe %d wäre dann nicht mehr möglich (%s)"
L.MENU_IMPORT = "Aus Wowhead importieren …"
L.BUTTON_IMPORT = "Importieren"
L.IMPORT_PROMPT = "Füge einen Link aus dem WoW-Forever-Talentrechner von Wowhead ein.\nÖffne dort zuerst den Bereich „Talent Order“, damit der Link die Reihenfolge enthält."
L.IMPORT_INVALID = "Das sieht nicht nach einem Link aus dem Wowhead-Talentrechner aus."
L.IMPORT_NO_ORDER = "Der Link enthält keine Reihenfolge. Öffne im Wowhead-Rechner den Bereich „Talent Order“ und kopiere den Link erneut."
L.IMPORT_MISMATCH = "Der Link passt nicht zu deinem Talentbaum (andere Klasse oder Spielversion?). Nichts wurde importiert."
L.IMPORT_RULES = "Die importierte Reihenfolge verletzt bei Stufe %d die Talentregeln: %s"
L.IMPORT_WRONG_CLASS = "Dieser Link ist für eine andere Klasse."
L.CONFIRM_IMPORT_REPLACE = "Talent-Reihenfolge dieser Spezialisierung durch die importierte ersetzen?"
L.IMPORTED = "Talent-Reihenfolge importiert: %d/%d Punkte."
