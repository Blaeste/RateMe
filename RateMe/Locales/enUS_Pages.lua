-- RateMe : traductions anglaises (Pages). Voir SPEC_I18N.md.
local _, ns = ...
local E = ns.L_EN

---------------------------------------------------------------------------
-- Stats
---------------------------------------------------------------------------
E["Pas encore de données"] = "No data yet"
E["joueurs dans ton carnet"] = "players in your book"
E["joueurs notés"] = "players rated"
E["joueurs signalés"] = "players flagged"
E["alertes déclenchées"] = "alerts triggered"
E["Avec qui tu joues le plus"] = "Who you play with most"
E["Tes meilleurs joueurs"] = "Your top-rated players"
E["Répartition des notes"] = "Rating breakdown"
E["Classes rencontrées"] = "Classes met"
E["%d fois"] = "%dx"

---------------------------------------------------------------------------
-- Options : interrupteurs (TOGGLES, libellé + description)
---------------------------------------------------------------------------
E["Alertes & affichage"] = "Alerts & display"
E["Popup « Noter ton groupe »"] = "\"Rate your group\" popup"
E["à la fin d'un donjon ou quand tu quittes le groupe"] = "after a dungeon or when you leave the group"
E["Alerte : signalé à proximité"] = "Alert: flagged player nearby"
E["toast + son quand un joueur signalé est près de toi"] = "toast + sound when a flagged player is near you"
E["Alerte : un signalé te chuchote"] = "Alert: flagged player whispers you"
E["toast avec ses flags avant que tu répondes"] = "toast with their flags before you reply"
E["Bandeau sur la fenêtre d'échange"] = "Banner on the trade window"
E["avertit si ton partenaire d'échange est signalé"] = "warns if your trade partner is flagged"
E["Icônes dans le chat"] = "Chat icons"
E["crâne / étoile devant les messages"] = "skull / star before messages"
E["Masquer les messages des évités"] = "Hide messages from avoided players"
E["canaux, dire, crier, émotes, chuchotements reçus"] = "channels, say, yell, emotes, incoming whispers"
E["Seulement les joueurs que tu as marqués « À éviter » toi-même.\n\nMasqué : canaux, dire, crier, émotes et chuchotements reçus.\n\nToujours visible : groupe, raid, instance, guilde, officiers, et les chuchotements d'un membre de ton groupe. Les bulles au-dessus des têtes restent aussi.\n\nSi l'alerte « un signalé te chuchote » est cochée, elle te dit qu'un message a été masqué (au plus une fois toutes les 10 min par joueur). Sinon, rien ne te prévient."] = "Only players you marked \"Avoid\" yourself.\n\nHidden: channels, say, yell, emotes and incoming whispers.\n\nAlways visible: party, raid, instance, guild, officers, and whispers from a member of your group. Speech bubbles above heads stay too.\n\nIf the \"a flagged player whispers you\" alert is on, it tells you a message was hidden (at most once every 10 min per player). Otherwise nothing warns you."
E["Journal du butin"] = "Loot log"
E["Need / Greed / gains des membres du groupe"] = "Need / Greed / wins of group members"
E["Note dans l'infobulle"] = "Rating in tooltip"
E["au survol d'un joueur"] = "when hovering a player"
E["Enregistrer les joueurs juste vus"] = "Record players just seen"
E["survol et cible (sinon : groupe, chuchot, échange)"] = "hover and target (else: group, whisper, trade)"
E["Bouton sur la minimap"] = "Minimap button"

---------------------------------------------------------------------------
-- Options : police, thème, langue
---------------------------------------------------------------------------
E["Police"] = "Font"
E["Moderne"] = "Modern"
E["Runique"] = "Runic"
-- « WoW » et « Fantasy » sont identiques en anglais
E["Thème"] = "Theme"
E["Nuit violette"] = "Violet Night"
E["Minuit"] = "Midnight"
E["Braise"] = "Ember"
E["Émeraude"] = "Emerald"
E["Néon"] = "Neon"
E["Classique"] = "Classic"
E["Clair"] = "Light"
E["Appliquer (recharge l'UI)"] = "Apply (reloads UI)"
E["Actuel : %s"] = "Current: %s"
E["Recharger l'UI"] = "Reload UI"
E["Prendra effet après rechargement"] = "Takes effect after reload"
E["Changer de langue recharge l'interface. Recharger maintenant ?"] = "Changing the language reloads the interface. Reload now?"

---------------------------------------------------------------------------
-- Options : nettoyage, taille, étiquettes perso
---------------------------------------------------------------------------
E["Supprimer les fiches vides après"] = "Delete empty entries after"
E["1 jour"] = "1 day"
E["3 jours"] = "3 days"
E["7 jours"] = "7 days"
E["30 jours"] = "30 days"
E["Jamais"] = "Never"
E["Fiche vide = ni note, ni étiquette, ni commentaire. Les vraies rencontres passent par la corbeille (7 jours)."] = "Empty entry = no rating, tag or comment. Real encounters go to the trash first (7 days)."
E["Taille de la fenêtre"] = "Window size"
E["Tes étiquettes perso (%d max)"] = "Your custom tags (%d max)"
E["Supprimer"] = "Delete"
E["Nom (ex : Vend des enchants)"] = "Name (e.g. Sells enchants)"
E["Compte comme signalement"] = "Counts as a flag"
E["Ajouter"] = "Add"
E["Étiquette ajoutée ! Elle apparaît sur les fiches."] = "Tag added! It now shows on player entries."
E["signalement"] = "flag"
E["neutre / positif"] = "neutral / positive"

---------------------------------------------------------------------------
-- Nameplates
---------------------------------------------------------------------------
E["Afficher le résumé"] = "Show summary"
E["Tout le monde"] = "Everyone"
E["Seulement signalés"] = "Flagged only"
E["Désactivé"] = "Off"
E["Position de l'ancre"] = "Anchor position"
E["Au-dessus"] = "Above"
E["En dessous"] = "Below"
E["À gauche"] = "Left"
E["À droite"] = "Right"
E["Centre"] = "Center"
E["Décalage fin (Maj + clic : x10)"] = "Fine offset (Shift + click: x10)"
-- « Horizontal » / « Vertical » sont identiques en anglais
E["Recentrer"] = "Re-center"
E["Taille du texte"] = "Text size"
E["Opacité"] = "Opacity"
E["Quand afficher"] = "When to show"
E["Partout"] = "Everywhere"
E["En instance"] = "In instances"
E["Hors instance"] = "Open world"
E["Pendant les combats"] = "During combat"
E["décoché : le résumé se cache dès que tu entres en combat"] = "unticked: the summary hides as soon as you enter combat"
E["Réglages par défaut"] = "Restore defaults"
E["Aperçu en direct"] = "Live preview"
E["Bien noté"] = "Well rated"
E["Signalé"] = "Flagged"
E["Signalé par un ami"] = "Flagged by a friend"
E["Contenu"] = "Content"
E["Note en étoiles"] = "Star rating"
E["les étoiles à côté du nom"] = "stars next to the name"
E["Note en chiffre"] = "Numeric rating"
E["ex : 4.2"] = "e.g. 4.2"
E["Étiquette positive"] = "Positive tag"
E["ex : Bon heal, Sympa..."] = "e.g. Good healer, Friendly..."
E["Détail des signalements"] = "Flag details"
E["sinon juste « Signalé »"] = "otherwise just \"Flagged\""
E["Amis qui l'ont signalé"] = "Friends who flagged them"
E["quand le signalement vient d'un ami"] = "when the flag comes from a friend"
E["Fond sombre"] = "Dark background"
E["derrière le texte"] = "behind the text"
E["Barre de couleur"] = "Color bar"
E["or = bien noté, rouge = signalé"] = "gold = well rated, red = flagged"
E["Erreur : %s"] = "Error: %s"
E["Résumé désactivé"] = "Summary disabled"
E["Rien ne s'affiche pour ce joueur avec ces réglages"] = "Nothing shows for this player with these settings"
E["%sCaché en ce moment|r (combat ou type de zone)"] = "%sHidden right now|r (combat or zone type)"
E["Joueur signalé"] = "Flagged player"
E["Joueur bien noté"] = "Well-rated player"

---------------------------------------------------------------------------
-- Corbeille
---------------------------------------------------------------------------
E["Vider la corbeille"] = "Empty trash"
E["Vider définitivement la corbeille de RateMe ?"] = "Permanently empty the RateMe trash?"
E["Restaurer"] = "Restore"
E["La corbeille est vide."] = "The trash is empty."
E["%d fiche(s)  ·  supprimées définitivement au bout de 7 jours  ·  molette pour défiler"] = "%d entry(ies)  ·  permanently deleted after 7 days  ·  scroll to browse"
E["suppression auto (fiche vide)"] = "auto-deleted (empty entry)"
E["supprimée à la main"] = "deleted manually"

---------------------------------------------------------------------------
-- Journal du butin (LootLog.lua)
---------------------------------------------------------------------------
E["%d/%m %H:%M"] = "%m/%d %H:%M"
E["a gagné"] = "won"
E["Need sur"] = "Need on"
E["Greed sur"] = "Greed on"
E["Désenchanter sur"] = "Disenchant on"
E["a looté"] = "looted"

---------------------------------------------------------------------------
-- 1.8 : Options (partage, recherche de groupe, niveau max, seuils du popup)
---------------------------------------------------------------------------
E["Partage & données"] = "Sharing & data"
E["Partage auto avec mes amis"] = "Auto-share with my friends"
E["échange tes avis avec tes amis qui ont RateMe"] = "swap ratings with friends who use RateMe"
E["… et ma guilde"] = "… and my guild"
E["aussi avec les membres de ta guilde"] = "also with your guild members"
E["Notes dans la recherche de groupe"] = "Ratings in the Group Finder"
E["candidats et chefs de groupe"] = "applicants and group leaders"
E["Date du niveau max"] = "Max level date"
E["lue dans les hauts faits des joueurs croisés"] = "from the achievements of players you meet"
E["Nouveau pendant"] = "New for"
E["14 jours"] = "14 days"
E["Popup : temps minimum avec un joueur"] = "Popup: minimum time with a player"
E["Monde ouvert"] = "Open world"
-- « 1 min », « 3 min »… sont identiques en anglais

---------------------------------------------------------------------------
-- 1.8 : Nameplates
---------------------------------------------------------------------------
E["Étiquette « Nouveau »"] = "\"New\" tag"
E["niveau max atteint il y a peu"] = "reached max level recently"

---------------------------------------------------------------------------
-- 1.8 : LFG.lua (mêmes clés et traductions que Locales\enUS_Core.lua)
---------------------------------------------------------------------------
E["RateMe : À ÉVITER"] = "RateMe: AVOID"
E["RateMe : %s"] = "RateMe: %s"
-- Level60.lua n'affiche aucun texte
