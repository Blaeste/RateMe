-- RateMe : langues. Chargé en premier.
-- Les clés sont le texte FRANÇAIS d'origine ; les traductions anglaises sont dans Locales\enUS_*.lua.
--   local L = ns.L
--   b:SetText(L["Terminé"])
--   Print(L["%s a quitté le groupe"]:format(name))
-- Une clé sans traduction s'affiche telle quelle (en français) : jamais d'erreur ni de texte vide.
local ADDON, ns = ...

local EN = {}
ns.L_EN = EN

ns.LANGS = { "auto", "fr", "en" }

-- "auto" = langue du client (frFR -> français, tout le reste -> anglais)
function ns.ResolveLang(lang)
    if lang == "fr" or lang == "en" then return lang end
    return GetLocale() == "frFR" and "fr" or "en"
end

ns.lang = ns.ResolveLang("auto")

-- appelé par Core à ADDON_LOADED avec R.db.settings.lang
-- Un seul appel compte : celui d'ADDON_LOADED. Les fenêtres sont construites dans cette
-- langue ; un changement de réglage ensuite ne s'applique qu'après /reload (pas de mélange).
function ns.SetLanguage(lang)
    if ns.loadedLang then return end
    ns.lang = ns.ResolveLang(lang)
    ns.loadedLang = ns.lang
end

ns.L = setmetatable({}, {
    __index = function(_, k)
        if ns.lang == "en" then return EN[k] or k end
        return k
    end,
    __newindex = function() error("RateMe: ns.L est en lecture seule, écris dans ns.L_EN", 2) end,
})
