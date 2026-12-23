-- RateMe : traductions anglaises (UI). Voir SPEC_I18N.md.
-- Fichiers couverts : UI.lua, Alerts.lua, GroupRate.lua, Nameplates.lua
local _, ns = ...
local E = ns.L_EN

---------------------------------------------------------------------------
-- UI.lua : tables du haut de fichier (texte français gardé, traduit à l'affichage)
---------------------------------------------------------------------------
-- Onglets
E["Joueurs"] = "Players"
E["Stats"] = "Stats"
E["Nameplates"] = "Nameplates"
E["Options"] = "Options"
E["Corbeille"] = "Trash"
-- Filtres (chips)
E["Tous"] = "All"
E["Groupe"] = "Group"
E["Contacts"] = "Contacts"
E["Vus"] = "Seen"
E["Notés"] = "Rated"
E["Signalés"] = "Flagged"
-- Tris
E["Tri :"] = "Sort:"
E["Récents"] = "Recent"
E["Nom"] = "Name"
E["Note"] = "Rating"
-- Thèmes et polices (UI.THEMES / UI.FONTS) : affichés par Pages.lua avec L[th.name] / L[fo.name]
E["Nuit violette"] = "Violet Night"
E["Minuit"] = "Midnight"
E["Braise"] = "Ember"
E["Émeraude"] = "Emerald"
E["Néon"] = "Neon"
E["Classique"] = "Classic"
E["Clair"] = "Light"
E["Moderne"] = "Modern"
E["WoW"] = "WoW"
E["Fantasy"] = "Fantasy"
E["Runique"] = "Runic"

---------------------------------------------------------------------------
-- UI.lua : fenêtre principale
---------------------------------------------------------------------------
E["Partager"] = "Share"
E["Rechercher un nom, une guilde, une note..."] = "Search a name, a guild, a note..."
E["Ajouter un joueur"] = "Add a player"
E["par son nom, ou clic droit / Ctrl+clic sur son pseudo dans le chat"] = "by name, or right-click / Ctrl+click their name in chat"
E["+ Ajouter ma cible"] = "+ Add my target"
E["cible un joueur d'abord."] = "target a player first."
E["%d joueurs  ·  %d notés"] = "%d players  ·  %d rated"
E["Aucun joueur ici"] = "No players here"
E["%d-%d sur %d"] = "%d-%d of %d"
E["signalé par %s"] = "flagged by %s"
E["Niv %s"] = "Lvl %s"

---------------------------------------------------------------------------
-- UI.lua : fiche joueur
---------------------------------------------------------------------------
E["Sélectionne un joueur dans la liste\nou fais clic droit > « noter ce joueur »\nsur son portrait."] = "Select a player in the list\nor right-click > \"rate this player\"\non their portrait."
E["Notes"] = "Ratings"
E["%s : %d/5"] = "%s: %d/5"
E["À ÉVITER  -  alerte s'il rejoint ton groupe"] = "AVOID  -  alert if they join your group"
E["Étiquettes"] = "Tags"
E["Commentaire"] = "Comment"
E["Oublier"] = "Forget"
E["Oublier %s et sa fiche ?"] = "Forget %s and their profile?"
E["Butin"] = "Loot"
E["Butin (%d)"] = "Loot (%d)"
E["Écris ce que tu penses de ce joueur..."] = "Write what you think of this player..."
E["Niveau %s"] = "Level %s"
E["Vu"] = "Seen"
E["%s  %sà|r  %s"] = "%s  %sin|r  %s"
E["1re rencontre"] = "First met"
E["%d/%m/%Y"] = "%m/%d/%Y"
E["Interactions"] = "Interactions"
E["aucune"] = "none"
E["Avis de"] = "Review by"
E["pas noté"] = "not rated"

---------------------------------------------------------------------------
-- UI.lua : fenêtre « Ajouter un joueur »
---------------------------------------------------------------------------
E["Nom du personnage tel qu'il s'affiche en jeu."] = "Character name, as shown in game."
E["ex : Jaina Portvaillant  ou  Thrall"] = "e.g. Jaina Proudmoore  or  Thrall"
E["Ajouter"] = "Add"
E["Astuce : clic droit ou %sCtrl + clic|r sur un pseudo dans le chat."] = "Tip: right-click or %sCtrl + click|r a name in chat."

---------------------------------------------------------------------------
-- UI.lua : fenêtre « Corriger le nom »
---------------------------------------------------------------------------
E["Corriger le nom"] = "Fix name"
E["Fiche :"] = "Profile:"
E["Valider"] = "OK"
E["Annuler"] = "Cancel"
E["Réunir"] = "Merge"
E["%s a déjà une fiche. Réunir les deux ?\nCommentaires, étiquettes, groupes et butin (les plus récents) s'ajoutent. Ça ne s'annule pas."] = "%s already has a profile. Merge both?\nComments, tags, groups and loot (most recent) are combined. This can't be undone."
E["Deux notes : %s reste (fiche existante), %s est perdue."] = "Two ratings: %s stays (existing profile), %s is lost."
E["Deux avis de %s : seul le plus récent reste."] = "Two reviews by %s: only the latest one stays."

---------------------------------------------------------------------------
-- UI.lua : fenêtre « Partager »
---------------------------------------------------------------------------
E["Partager avec tes amis"] = "Share with your friends"
E["Exporter"] = "Export"
E["Importer"] = "Import"
E["Toutes mes notes"] = "All my ratings"
E["Seulement les signalés"] = "Flagged only"
E["Sélectionné ! Fais Ctrl+C puis colle-le à tes amis."] = "Selected! Press Ctrl+C, then paste it to your friends."
E["%sAvis de %s importés : %d joueurs (%d nouveaux)|r"] = "%sImported %s's reviews: %d players (%d new)|r"
E["Ce code contient |cffffffffuniquement tes avis|r (notes, étiquettes, commentaires).\nEnvoie-le à tes amis (Discord...) : ils l'importent avec RateMe > Partager > Importer."] = "This code contains |cffffffffonly your reviews|r (ratings, tags, comments).\nSend it to your friends (Discord...): they import it with RateMe > Share > Import."
E["Tout sélectionner"] = "Select all"
E["Rien à exporter : note ou signale d'abord des joueurs."] = "Nothing to export: rate or flag some players first."
E["%s%d joueurs  ·  %d caractères|r"] = "%s%d players  ·  %d characters|r"
E["Colle ici le code |cffffffffRM1:...|r d'un ami (Ctrl+V), puis clique sur Importer.\nSes avis s'affichent à côté des tiens, sans jamais les remplacer. Réimporter le met à jour."] = "Paste a friend's |cffffffffRM1:...|r code here (Ctrl+V), then click Import.\nTheir reviews show next to yours and never replace them. Importing again updates them."
E["Déjà importés : %s"] = "Already imported: %s"

---------------------------------------------------------------------------
-- UI.lua : historique du butin
---------------------------------------------------------------------------
E["Butin de %s"] = "Loot from %s"
E["Aucun butin enregistré pour ce joueur.\n(seuls les objets verts et + en groupe sont notés)"] = "No loot recorded for this player.\n(only green+ items looted in a group are logged)"

---------------------------------------------------------------------------
-- Alerts.lua
---------------------------------------------------------------------------
E["À éviter"] = "Avoid"
E["(signalé par %s)"] = "(flagged by %s)"
E["%s est dans le coin"] = "%s is nearby"
E["%s te chuchote"] = "%s is whispering you"
E["Message masqué"] = "Message hidden"
E["ATTENTION"] = "WARNING"

---------------------------------------------------------------------------
-- GroupRate.lua
---------------------------------------------------------------------------
E["%s a quitté le groupe"] = "%s left the group"
E["Clic : noter  ·  clic droit : ignorer"] = "Click: rate  ·  right-click: dismiss"
E["a quitté le groupe"] = "left the group"
E["Noter ton groupe"] = "Rate your group"
E["Éviter"] = "Avoid"
E["Fiche"] = "Profile"
E["Terminé"] = "Done"
E["Ne plus proposer"] = "Don't ask again"
E["popup de fin de groupe désactivé (/rate popup pour le remettre)."] = "end-of-group popup disabled (/rate popup to turn it back on)."
E["Fin de %s"] = "End of %s"
E["Une étoile = note rapide (affine ensuite dans la fiche)"] = "One star = quick rating (fine-tune it in the profile)"
E["tu n'es pas en groupe."] = "you are not in a group."

---------------------------------------------------------------------------
-- Nameplates.lua
---------------------------------------------------------------------------
E["Signalé"] = "Flagged"

-- Libellés de R.FLAGS / R.CRITERIA : traduits une seule fois, dans enUS_Core.lua.

---------------------------------------------------------------------------
-- 1.8 : historique des groupes, niveau max, « Nouveau » (UI.lua, Nameplates.lua)
---------------------------------------------------------------------------
E["Nouveau"] = "New"
E["Groupes (%d)"] = "Groups (%d)"
E["Derniers groupes"] = "Recent groups"
E["Aucun groupe enregistré"] = "No group recorded"
E["%d min"] = "%d min"
E["%d h %02d"] = "%dh %02d"
E["janv."] = "Jan"
E["févr."] = "Feb"
E["mars"] = "Mar"
E["avr."] = "Apr"
E["mai"] = "May"
E["juin"] = "Jun"
E["juil."] = "Jul"
E["août"] = "Aug"
E["sept."] = "Sep"
E["oct."] = "Oct"
E["nov."] = "Nov"
E["déc."] = "Dec"
