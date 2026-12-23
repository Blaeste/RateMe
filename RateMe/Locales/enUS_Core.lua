-- RateMe : traductions anglaises (Core). Voir SPEC_I18N.md.
local _, ns = ...
local E = ns.L_EN

---------------------------------------------------------------------------
-- Constantes de Core.lua (gardées en français dans les tables, traduites à l'affichage)
---------------------------------------------------------------------------
-- R.FLAGS[].label  ("Griefer", "AFK / Leech" : identiques en anglais)
E["Ninja loot"] = "Ninja looter"
E["Kill steal"] = "Kill stealer"
E["Toxique"] = "Toxic"
E["Arnaqueur"] = "Scammer"
E["Rage quit"] = "Rage quitter"
E["Mendiant"] = "Beggar"
E["Bon tank"] = "Good tank"
E["Bon heal"] = "Good healer"
E["Bon DPS"] = "Good DPS"
E["Sympa"] = "Nice"

-- R.CRITERIA[].label / .tip  ("Skill", "Friendly", "Teamplay" : identiques)
E["Fiable"] = "Reliable"
E["Ambiance"] = "Fun"
E["Joue bien, maîtrise sa classe"] = "Plays well, knows their class"
E["Sympa, poli, agréable"] = "Nice, polite, pleasant"
E["Ne quitte pas en plein donjon, tient parole"] = "Doesn't leave mid-dungeon, keeps their word"
E["Communique, joue pour le groupe"] = "Communicates, plays for the group"
E["Drôle, bonne humeur"] = "Funny, good mood"

-- R.KIND_LABEL
E["groupe"] = "group"
E["chuchot"] = "whisper"
E["échange"] = "trade"
E["vu"] = "seen"

-- format de date (R:Ago)
E["%d/%m/%y"] = "%m/%d/%y"

---------------------------------------------------------------------------
-- Core.lua
---------------------------------------------------------------------------
-- étiquettes perso
E["Donne un nom à l'étiquette."] = "Give the tag a name."
E["Nom trop long (14 caractères max)."] = "Name too long (14 characters max)."
E["Maximum %d étiquettes perso."] = "Maximum %d custom tags."
E["Cette étiquette existe déjà."] = "This tag already exists."

-- ajout d'un joueur
E["Nom invalide."] = "Invalid name."
E["C'est toi !"] = "That's you!"
E["Il manque le nom de famille."] = "The last name is missing."
E["Cette fiche n'existe plus."] = "This profile no longer exists."
E["%s a déjà une fiche notée : sa note reste %s, celle de la corbeille (%s) est oubliée."] = "%s already has a rated profile: its rating stays %s, the one from the trash (%s) is dropped."
E["Ce joueur est de l'autre faction."] = "This player is from the other faction."
E["Tape le nom d'un joueur."] = "Type a player name."
E["Nom invalide : des lettres uniquement (et -Royaume si besoin)."] = "Invalid name: letters only (plus -Realm if needed)."
E["« %s » : un nom de personnage fait entre 2 et 12 lettres."] = "\"%s\": a character name is 2 to 12 letters long."

-- R:Ago
E["à l'instant"] = "just now"
E["%d min"] = "%d min"
E["%d h"] = "%d h"
E["%d j"] = "%d d"

-- arrivée dans le groupe
E["ATTENTION : %s est signalé par %s !"] = "WARNING: %s is reported by %s!"
E["ATTENTION : %s est marqué « à éviter » !"] = "WARNING: %s is marked \"avoid\"!"
E["ATTENTION : %s est signalé !"] = "WARNING: %s is reported!"
E["déjà rencontré : %s"] = "met before: %s"

-- infobulle et menu clic droit
E["RateMe : À ÉVITER"] = "RateMe: AVOID"
E["RateMe : %s"] = "RateMe: %s"
E["%s : voir sa fiche"] = "%s: view profile"
E["%s : ajouter / noter ce joueur"] = "%s: add / rate this player"

-- commandes /rate
E["cible un joueur d'abord."] = "target a player first."
E["%s noté %s"] = "%s rated %s"
E["%s - %s : %s"] = "%s - %s: %s"
E["effacé"] = "cleared"
E["usage : /rate oublieami <nom de l'ami>"] = "usage: /rate oublieami <friend name>"
E["%d avis de %s supprimés."] = "%d reviews from %s removed."
E["tout (étoiles + flags)"] = "everything (stars + tags)"
E["seulement les joueurs signalés"] = "reported players only"
E["désactivé"] = "off"
E["résumé sur les nameplates : %s"] = "nameplate summary: %s"
E["popup « Noter ton groupe » : %s"] = "\"Rate your group\" popup: %s"
E["icônes dans le chat : %s"] = "chat icons: %s"
E["journal du butin : %s"] = "loot log: %s"
E["bouton minimap : %s"] = "minimap button: %s"
E["suivi des joueurs juste vus (survol/cible) : %s"] = "tracking players only seen (mouseover/target): %s"
E["note dans l'infobulle : %s"] = "rating in tooltip: %s"
E["%d fiches vides de plus de %s j supprimées."] = "%d empty profiles older than %s days removed."
E["suppression auto des fiches vides : %s"] = "auto-delete empty profiles: %s"
E["après %s jour(s)"] = "after %s day(s)"
E["désactivée"] = "off"
E["langue : %s (réglage : %s)"] = "language: %s (setting: %s)"
E["choix : /rate lang auto | fr | en  (auto = langue du client)"] = "options: /rate lang auto | fr | en  (auto = client language)"
E["tape /reload pour appliquer la nouvelle langue."] = "type /reload to apply the new language."
E["usage : /rate lang [auto|fr|en]"] = "usage: /rate lang [auto|fr|en]"

-- /rate help (les sous-commandes ne se traduisent pas ; « add » et « loot » sont des alias qui existent déjà)
E["commandes :"] = "commands:"
E["  /rate - ouvrir la liste"] = "  /rate - open the list"
E["  /rate ajout [nom] - ajouter un joueur par son nom (ou clic droit / Ctrl+clic sur son pseudo dans le chat)"] = "  /rate add [name] - add a player by name (or right-click / Ctrl+click their name in chat)"
E["  /rate note [1-5] [texte] - noter ta cible (sans chiffre : ouvre sa fiche)"] = "  /rate note [1-5] [text] - rate your target (no number: opens their profile)"
E["  /rate skill|friendly|fiable|teamplay|ambiance [1-5] - noter un critère de ta cible"] = "  /rate skill|friendly|reliable|teamplay|fun [1-5] - rate one criterion of your target"
E["  /rate export | import - partager tes avis avec tes amis"] = "  /rate export | import - share your reviews with friends"
E["  /rate oublieami <nom> - supprimer les avis importés d'un ami"] = "  /rate oublieami <name> - delete reviews imported from a friend"
E["  /rate plates [all|bad|off] - résumé sur les nameplates (tout / signalés / rien)"] = "  /rate plates [all|bad|off] - nameplate summary (all / reported / none)"
E["  /rate popup - popup « Noter ton groupe » ON/OFF  (/rate popup test pour l'essayer)"] = "  /rate popup - \"Rate your group\" popup ON/OFF  (/rate popup test to try it)"
E["  /rate chat - icônes devant les messages ON/OFF"] = "  /rate chat - icons in front of chat messages ON/OFF"
E["  /rate butin - journal du butin ON/OFF"] = "  /rate loot - loot log ON/OFF"
E["  /rate minimap - afficher/masquer le bouton de la minimap"] = "  /rate minimap - show/hide the minimap button"
E["  /rate vus - activer/désactiver le suivi survol/cible"] = "  /rate vus - toggle mouseover/target tracking"
E["  /rate tooltip - afficher/masquer la note dans l'infobulle"] = "  /rate tooltip - show/hide the rating in tooltips"
E["  /rate purge [jours] - supprimer maintenant les fiches vides"] = "  /rate purge [days] - delete empty profiles now"
E["  /rate auto [jours] - délai avant suppression des fiches vides (défaut 1, 0 = jamais)"] = "  /rate auto [days] - delay before empty profiles are deleted (default 1, 0 = never)"
E["  /rate lang [auto|fr|en] - langue de l'addon (auto = celle du client)"] = "  /rate lang [auto|fr|en] - addon language (auto = client language)"

---------------------------------------------------------------------------
-- Share.lua
---------------------------------------------------------------------------
E["À éviter"] = "Avoid"
E["« %s »"] = "\"%s\""
E["%s : %s"] = "%s: %s"
E["Code invalide : il doit commencer par RM1: et être copié en entier."] = "Invalid code: it must start with RM1: and be copied in full."
E["Code incomplet ou abîmé : recopie-le en entier."] = "Code incomplete or damaged: copy it again in full."
E["Version de code inconnue."] = "Unknown code version."
E["Code sans auteur."] = "Code has no author."
E["C'est ton propre code, rien à importer."] = "That's your own code, nothing to import."

---------------------------------------------------------------------------
-- Minimap.lua
---------------------------------------------------------------------------
E["Clic gauche : ouvrir la liste"] = "Left-click: open the list"
E["Clic droit : noter ma cible"] = "Right-click: rate my target"
E["Glisser : déplacer le bouton"] = "Drag: move the button"

---------------------------------------------------------------------------
-- 1.8 (Core.lua : niveau max, info-bulle, /rate sync)
---------------------------------------------------------------------------
E["Niveau %d depuis %s"] = "Level %d for %s"
E["Niveau %d depuis %s (env.)"] = "Level %d for %s (approx.)"
E["Nouveau"] = "New"
E["partage auto avec les amis : %s"] = "auto-share with friends: %s"
E["(+ guilde)"] = "(+ guild)"
E["  /rate sync [on|off] - partage auto avec tes amis (sans argument : état + envoi)"] = "  /rate sync [on|off] - auto-share with your friends (no argument: status + send)"
