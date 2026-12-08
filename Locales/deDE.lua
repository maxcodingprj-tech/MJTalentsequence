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
L.TOOLTIP_RECORD_HINT = "Shift-Klick: Tooltips aus"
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
L.MENU_CLEAR = "Sequenz leeren …"
L.MENU_TOOLTIPS = "Tooltips anzeigen"

L.CONFIRM_OVERWRITE = "Deine Talent-Reihenfolge ist vollständig.\nBearbeiten oder neu aufnehmen? Neu aufnehmen ersetzt die aktuelle Reihenfolge."
L.CONFIRM_CLEAR = "Alle Talente aus der Sequenz „%s“ entfernen?"
L.DONE = "Talent-Reihenfolge gespeichert: %d/%d Punkte."
L.MIGRATED = "Deine Talent-Reihenfolge aus MJTalentPath wurde übernommen. Den Ordner MJTalentPath kannst du jetzt löschen."

-- Einstellungen
L.SETTING_MINIMAL = "Minimal Footprint (kompakt)"
L.SETTING_MINIMAL_TIP = "Zeigt nur den Aufnahme-Knopf und die nächsten zwei Talente in einer kleinen Leiste links am Talentfenster. Beim Aufnehmen wird die volle Leiste unter dem Fenster verwendet."
L.SETTING_TOOLTIPS_TIP = "Tooltips in der Leiste und am Aufnahme-Knopf. Shift-Klick schaltet sie ebenfalls um. Talent-Tooltips während der Aufnahme bleiben immer an."

-- Befehle
L.SLASH_HELP = "/mjts – Einstellungen  ·  /mjts import – aus Wowhead oder Icy Veins importieren  ·  /mjts check – Regeln mit dem Spiel vergleichen"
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
L.MENU_IMPORT = "Importieren (Wowhead / Icy Veins) …"
L.BUTTON_IMPORT = "Importieren"
L.IMPORT_PROMPT = "Füge einen Link aus dem WoW-Forever-Talentrechner von Wowhead oder Icy Veins ein.\nHat ein Wowhead-Link keine „Talent Order“, wird eine sinnvolle Reihenfolge erzeugt."
L.IMPORT_INVALID = "Das sieht nicht nach einem Link aus dem Talentrechner von Wowhead oder Icy Veins aus."
L.IMPORT_MISMATCH = "Der Link passt nicht zu deinem Talentbaum (andere Klasse oder Spielversion?). Nichts wurde importiert."
L.IMPORT_RULES = "Die importierte Reihenfolge verletzt bei Stufe %d die Talentregeln: %s"
L.IMPORT_WRONG_CLASS = "Dieser Link ist für eine andere Klasse."
L.CONFIRM_IMPORT_REPLACE = "Sequenz „%s“ durch die importierte ersetzen oder als neue Sequenz importieren?"
L.IMPORTED = "Talent-Reihenfolge importiert: %d/%d Punkte."

-- Sequenzen (1.2.0)
L.SEQ_DEFAULT = "Sequenz %d"
L.SEQ_PRIMARY = "Primär"
L.SEQ_SECONDARY = "Sekundär"
L.SEQ_COPY_NAME = "%s (Kopie)"
L.SEQ_CURRENT = "Sequenz: %s"
L.SEQ_ENTRY = "%s  (%d/%d)"
L.SEQ_FOR_PRIMARY = "Sequenz für Primär"
L.SEQ_FOR_SECONDARY = "Sequenz für Sekundär"
L.SEQ_SWITCHED = "Aktive Sequenz: „%s“."
L.SEQ_CREATED = "Neue Sequenz „%s“ angelegt."
L.SEQ_RENAME_PROMPT = "Neuer Name für die Sequenz „%s“:"
L.CONFIRM_DELETE = "Sequenz „%s“ löschen? Das lässt sich nicht rückgängig machen."
L.TOOLTIP_MENU = "Menü und Einstellungen"
L.TOOLTIP_MENU_HINT = "Sequenz wechseln oder verwalten, Import, Optionen"
L.MENU_MANAGE = "Sequenz verwalten"
L.MENU_SEQ_NEW = "Neue leere Sequenz"
L.MENU_SEQ_COPY = "Diese Sequenz kopieren"
L.MENU_SEQ_RENAME = "Umbenennen …"
L.MENU_SEQ_DELETE = "Sequenz löschen …"
L.MENU_CHECK = "Regeln mit dem Spiel vergleichen"
L.BUTTON_REPLACE = "Ersetzen"
L.BUTTON_IMPORT_NEW = "Neue Sequenz"

-- Abgleich mit der echten Skillung (1.2.0)
L.DEV_TITLE = "Diese Sequenz passt nicht zu den Talenten, die du schon hast."
L.DEV_EARLY = "%d deiner Punkte kommen in der Sequenz erst später – du hast sie früher gelernt."
L.DEV_EXTRA = "%d deiner Punkte sind gar nicht in der Sequenz – so lässt sie sich nicht mehr genau abarbeiten."
L.DEV_DROPPED = "Beim Anpassen fallen die letzten %d Punkte der Sequenz weg (mehr als 51)."
L.DEV_ORDER = "Deine Punkte liegen in einer anderen Reihenfolge als in der Sequenz."
L.DEV_CLICK = "Klick: automatisch anpassen"
L.ADJUST_EXPLAIN = "Automatisch anpassen? Punkte, die du schon hast, rücken nach vorne, der Rest der Sequenz behält seine Reihenfolge."
L.BUTTON_ADJUST = "Anpassen"
L.SEQ_ADJUSTED_NAME = "%s (angepasst)"
L.ADJUSTED = "Sequenz „%s“ an deine Talente angepasst: %d/%d Punkte."

-- Import ohne Reihenfolge, automatisch anpassen (1.2.0)
L.IMPORT_START_TREE = "Mit welchem Baum beginnen?"
L.IMPORT_TREE_ENTRY = "%s  (%d Punkte)"
L.IMPORT_GENERATED = "Der Link hatte keine Reihenfolge – sie wurde erzeugt: Baum für Baum, Ein-Punkt-Talente sobald sie frei sind, sonst von oben nach unten. Du kannst sie jederzeit bearbeiten."
L.SETTING_AUTO_ADJUST = "Automatisch an meine Skillung anpassen"
L.SETTING_AUTO_ADJUST_TIP = "Weichen deine gelernten Talente von der Sequenz ab, zeigt die Leiste die an sie angepasste Fassung (gelernte Punkte zuerst, der Rest in seiner Reihenfolge). Die gespeicherte Sequenz bleibt unverändert."
L.ADJUSTED_VIEW = "Angepasst an deine Skillung angezeigt – die gespeicherte Sequenz bleibt unverändert."
L.IMPORT_UNKNOWN_TALENT = "Der Link enthält Talente, die diese Version des Addons noch nicht kennt. Nichts wurde importiert – bitte das Addon aktualisieren."

-- Vorschau im Baum (1.2.0)
L.MENU_PREVIEW = "Sequenz im Baum anzeigen (Vorschau)"
L.PREVIEW_ON = "Vorschau: Der Baum zeigt deine Sequenz mit der Stufe je Talent. Klick auf ein Symbol in der Leiste zeigt den Stand bis zu dieser Stufe. Esc beendet die Vorschau."
L.PREVIEW_PLANNED = "In der Sequenz: %s (Rang %d/%d)"
L.PREVIEW_NOT_PLANNED = "Nicht in der Sequenz"
L.SLOT_PREVIEW_HINT = "Klick: Baum bis hierher zeigen (nochmal: ganze Sequenz)"
