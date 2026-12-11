-- RateMe : pages Stats / Options / Corbeille de la fenêtre principale
local ADDON, ns = ...
local L = ns.L
local R = ns.R
local UI = ns.UI
local C, F = UI.C, UI.F
local Skin, Tex, Text, Button, Pill, Section, hex = UI.Skin, UI.Tex, UI.Text, UI.Button, UI.Pill, UI.Section, UI.hex

local PAD = 16
local PAGE_W = 780

local function Panel(parent, w, h)
    local p = CreateFrame("Frame", nil, parent)
    p:SetSize(w, h)
    Skin(p, C.panel, C.border)
    return p
end

---------------------------------------------------------------------------
-- STATS
---------------------------------------------------------------------------
local function Tile(parent, w, label, color)
    local t = Panel(parent, w, 72)
    t.value = Text(t, F.title)
    t.value:SetPoint("TOPLEFT", 14, -12)
    t.value:SetTextColor(unpack(color))
    t.label = Text(t, F.s)
    t.label:SetPoint("BOTTOMLEFT", 14, 12)
    t.label:SetText(label)
    local bar = Tex(t, "ARTWORK", unpack(color))
    bar:SetPoint("TOPLEFT"); bar:SetPoint("BOTTOMLEFT"); bar:SetWidth(3)
    return t
end

-- Panneau de barres horizontales (classement / répartition)
local function BarPanel(parent, w, title, nRows)
    local p = Panel(parent, w, 44 + nRows * 26)
    local sec = Section(p, title)
    sec:SetPoint("TOPLEFT", 14, -14)
    p.rows = {}
    for i = 1, nRows do
        local row = CreateFrame("Button", nil, p)
        row:SetSize(w - 28, 22)
        row:SetPoint("TOPLEFT", 14, -36 - (i - 1) * 26)
        row.label = Text(row, F.n)
        row.label:SetPoint("LEFT")
        row.label:SetWidth(120)
        row.label:SetWordWrap(false)
        row.track = Tex(row, "BACKGROUND", 1, 1, 1, 0.05)
        row.track:SetPoint("LEFT", 128, 0)
        row.track:SetSize(w - 28 - 128 - 50, 10)
        row.fill = Tex(row, "ARTWORK", 1, 1, 1, 1)
        row.fill:SetPoint("LEFT", row.track, "LEFT")
        row.fill:SetHeight(10)
        row.value = Text(row, F.s)
        row.value:SetPoint("RIGHT")
        row.value:SetJustifyH("RIGHT")
        row:SetScript("OnClick", function(r) if r.key then UI:Open(r.key) end end)
        p.rows[i] = row
    end
    p.empty = Text(p, F.s)
    p.empty:SetPoint("CENTER", 0, -10)
    p.empty:SetText(L["Pas encore de données"])
    -- data = { {label=, value=, text=, color={r,g,b}, key=} }
    p.SetData = function(self, data)
        local max = 0
        for _, d in ipairs(data) do max = math.max(max, d.value) end
        for i, row in ipairs(self.rows) do
            local d = data[i]
            if d then
                row.label:SetText(d.label)
                row.label:SetTextColor(unpack(d.labelColor or C.text))
                row.value:SetText(d.text or tostring(d.value))
                local c = d.color or C.accent
                row.fill:SetColorTexture(c[1], c[2], c[3], 0.85)
                row.fill:SetWidth(math.max(2, row.track:GetWidth() * (max > 0 and d.value / max or 0)))
                row.key = d.key
                row:Show()
            else
                row:Hide()
            end
        end
        self.empty:SetShown(#data == 0)
    end
    return p
end

function UI:CreateStatsPage()
    if self.stats then return end
    local page = self.pages.stats
    local s = {}
    self.stats = s
    local tw = (PAGE_W - PAD * 2 - 12 * 3) / 4
    s.tPlayers = Tile(page, tw, L["joueurs dans ton carnet"], C.accent)
    s.tRated = Tile(page, tw, L["joueurs notés"], C.gold)
    s.tFlagged = Tile(page, tw, L["joueurs signalés"], C.red)
    s.tAlerts = Tile(page, tw, L["alertes déclenchées"], C.green)
    for i, t in ipairs({ s.tPlayers, s.tRated, s.tFlagged, s.tAlerts }) do
        t:SetPoint("TOPLEFT", PAD + (i - 1) * (tw + 12), -12)
    end
    local pw = (PAGE_W - PAD * 2 - 12) / 2
    s.most = BarPanel(page, pw, L["Avec qui tu joues le plus"], 6)
    s.most:SetPoint("TOPLEFT", PAD, -98)
    s.best = BarPanel(page, pw, L["Tes meilleurs joueurs"], 6)
    s.best:SetPoint("TOPLEFT", PAD + pw + 12, -98)
    s.dist = BarPanel(page, pw, L["Répartition des notes"], 5)
    s.dist:SetPoint("TOPLEFT", s.most, "BOTTOMLEFT", 0, -12)
    s.classes = BarPanel(page, pw, L["Classes rencontrées"], 5)
    s.classes:SetPoint("TOPLEFT", s.best, "BOTTOMLEFT", 0, -12)
end

function UI:RefreshStats()
    self:CreateStatsPage()
    local s = self.stats
    local total, rated, flagged = 0, 0, 0
    local byGroup, byRating, dist, classes = {}, {}, { 0, 0, 0, 0, 0 }, {}
    for key, p in pairs(R.db.players) do
        if not R:IsEnemy(p) then
            total = total + 1
            if (p.rating or 0) > 0 then
                rated = rated + 1
                local r = math.max(1, math.min(5, math.floor(p.rating + 0.5)))
                dist[r] = dist[r] + 1
                byRating[#byRating + 1] = key
            end
            if R:IsFlagged(p) then flagged = flagged + 1 end
            if (p.counts.group or 0) > 0 then byGroup[#byGroup + 1] = key end
            if p.class then classes[p.class] = (classes[p.class] or 0) + 1 end
        end
    end
    s.tPlayers.value:SetText(total)
    s.tRated.value:SetText(rated)
    s.tFlagged.value:SetText(flagged)
    s.tAlerts.value:SetText((R.db.stats and R.db.stats.alerts) or 0)

    local db = R.db.players
    local function PlayerRow(key, value, text)
        local p = db[key]
        local r, g, b = R:ClassColor(p.class)
        return { label = R.ShortName(key), labelColor = { r, g, b }, value = value, text = text, color = { r, g, b }, key = key }
    end

    table.sort(byGroup, function(a, b) return (db[a].counts.group or 0) > (db[b].counts.group or 0) end)
    local most = {}
    for i = 1, math.min(6, #byGroup) do
        local n = db[byGroup[i]].counts.group
        most[i] = PlayerRow(byGroup[i], n, L["%d fois"]:format(n))
    end
    s.most:SetData(most)

    table.sort(byRating, function(a, b)
        if db[a].rating ~= db[b].rating then return db[a].rating > db[b].rating end
        return (db[a].counts.group or 0) > (db[b].counts.group or 0)
    end)
    local best = {}
    for i = 1, math.min(6, #byRating) do
        local p = db[byRating[i]]
        best[i] = PlayerRow(byRating[i], p.rating, string.format("%.1f", p.rating))
        best[i].color = C.gold
    end
    s.best:SetData(best)

    local d = {}
    for i = 5, 1, -1 do
        d[#d + 1] = { label = string.rep("|T" .. R.STAR .. ":12|t", i), value = dist[i], color = C.gold }
    end
    if rated == 0 then d = {} end
    s.dist:SetData(d)

    local cl = {}
    for class, n in pairs(classes) do
        local r, g, b = R:ClassColor(class)
        local name = (LOCALIZED_CLASS_NAMES_MALE and LOCALIZED_CLASS_NAMES_MALE[class]) or class
        cl[#cl + 1] = { label = name, labelColor = { r, g, b }, value = n, color = { r, g, b } }
    end
    table.sort(cl, function(a, b) return a.value > b.value end)
    for i = #cl, 6, -1 do cl[i] = nil end
    s.classes:SetData(cl)
end

---------------------------------------------------------------------------
-- OPTIONS
---------------------------------------------------------------------------
local TOGGLES = {
    { "popup",        "Popup « Noter ton groupe »",        "à la fin d'un donjon ou quand tu quittes le groupe" },
    { "alertNear",    "Alerte : signalé à proximité",      "toast + son quand un joueur signalé est près de toi" },
    { "alertWhisper", "Alerte : un signalé te chuchote",   "toast avec ses flags avant que tu répondes" },
    { "alertTrade",   "Bandeau sur la fenêtre d'échange",  "avertit si ton partenaire d'échange est signalé" },
    { "chat",         "Icônes dans le chat",               "crâne / étoile devant les messages" },
    { "lootlog",      "Journal du butin",                  "Need / Greed / gains des membres du groupe" },
    { "tooltip",      "Note dans l'infobulle",             "au survol d'un joueur" },
    { "trackSeen",    "Enregistrer les joueurs juste vus", "survol et cible (sinon : groupe, chuchot, échange)" },
    { "minimap",      "Bouton sur la minimap",             "" },
}

-- Réglages 1.8 (défauts posés par Core ; repris ici si Core ne les a pas encore)
local TOGGLES_18 = {
    { "sync",      "Partage auto avec mes amis",        "échange tes avis avec tes amis qui ont RateMe" },
    { "syncGuild", "… et ma guilde",                    "aussi avec les membres de ta guilde" },
    { "lfg",       "Notes dans la recherche de groupe", "candidats et chefs de groupe" },
    { "lvl60",     "Date du niveau max",                "lue dans les hauts faits des joueurs croisés" },
}
local SETTING_DEFAULTS = {
    sync = false, syncGuild = false, lfg = true, lvl60 = true,
    newDays = 7, popupMinInstance = 180, popupMinWorld = 300,
}
local function SettingOn(k)
    local v = R.db.settings[k]
    if v == nil then v = SETTING_DEFAULTS[k] end
    return v and true or false
end

local function Choice(parent, options, getter, setter, w, refresh)
    local pills = {}
    for i, o in ipairs(options) do
        local pill = Pill(parent, w or 60, 22, L[o[2]], C.accent)
        if i == 1 then pill:SetPoint("TOPLEFT") else pill:SetPoint("LEFT", pills[i - 1], "RIGHT", 6, 0) end
        pill:SetScript("OnClick", function()
            setter(o[1])
            if refresh then refresh() else UI:RefreshOptions() end
        end)
        pill.value = o[1]
        pills[i] = pill
    end
    local holder = { pills = pills }
    holder.Refresh = function()
        for _, pill in ipairs(pills) do pill:SetOn(pill.value == getter()) end
    end
    return holder
end

function UI:CreateOptionsPage()
    if self.opts then return end
    local page = self.pages.options
    local o = { toggles = {} }
    self.opts = o
    local colW = (PAGE_W - PAD * 2 - 12) / 2

    -- Colonne gauche : interrupteurs. Elle défile à la molette (1.8 : trop de réglages pour 590 px).
    local left = Panel(page, colW, 590)
    left:SetPoint("TOPLEFT", PAD, -12)
    local scroll = CreateFrame("ScrollFrame", nil, left)
    scroll:SetPoint("TOPLEFT", 1, -1)
    scroll:SetPoint("BOTTOMRIGHT", -1, 1)
    local lc = CreateFrame("Frame", nil, scroll)      -- contenu défilant
    lc:SetSize(colW - 2, 590)
    scroll:SetScrollChild(lc)
    local thumb = Tex(left, "OVERLAY", unpack(C.accent))
    thumb:SetWidth(3)
    o.scroll, o.thumb = scroll, thumb

    local y = -14                                      -- curseur vertical dans lc
    local function AddSection(text)
        local s = Section(lc, text)
        s:SetPoint("TOPLEFT", 14, y)
        y = y - 22
        return s
    end
    local function AddToggle(t)
        local label = Text(lc, F.n)
        label:SetPoint("TOPLEFT", 14, y)
        label:SetText(L[t[2]])
        local desc = Text(lc, F.s)
        desc:SetPoint("TOPLEFT", label, "BOTTOMLEFT", 0, -3)
        desc:SetWidth(colW - 100)
        desc:SetWordWrap(false)
        desc:SetText(L[t[3]])
        local sw = Pill(lc, 54, 22, "ON", C.green)
        sw:SetPoint("TOPRIGHT", -14, y)
        sw:SetScript("OnClick", function()
            R.db.settings[t[1]] = not SettingOn(t[1])
            if t[1] == "minimap" and ns.Minimap then ns.Minimap:Update() end
            if t[1] == "lvl60" then R:Changed(true) end   -- « Nouveau » sur les nameplates
            if (t[1] == "sync" or t[1] == "syncGuild") and ns.Sync then ns.Sync:OnSettingChanged() end
            UI:RefreshOptions()
        end)
        sw.setting, sw.label, sw.desc = t[1], label, desc
        o.toggles[#o.toggles + 1] = sw
        y = y - 38
        return sw
    end
    -- choix sur une ligne, avec un libellé à gauche (ex. seuils du popup)
    local function AddChoiceRow(labelText, options, key, w)
        local label = Text(lc, F.n)
        label:SetPoint("TOPLEFT", 14, y - 4)
        label:SetWidth(100)
        label:SetWordWrap(false)
        label:SetText(L[labelText])
        local h = CreateFrame("Frame", nil, lc)
        h:SetSize(colW - 28 - 110, 22)
        h:SetPoint("TOPLEFT", 124, y)
        local c = Choice(h, options,
            function() return R.db.settings[key] or SETTING_DEFAULTS[key] end,
            function(v)
                R.db.settings[key] = v
                if key == "newDays" then R:Changed(true) end   -- « Nouveau » visible sur les nameplates
            end, w)
        y = y - 30
        return c, label
    end

    AddSection(L["Alertes & affichage"])
    for _, t in ipairs(TOGGLES) do AddToggle(t) end

    -- Partage & données (1.8)
    y = y - 6
    AddSection(L["Partage & données"])
    for _, t in ipairs(TOGGLES_18) do AddToggle(t) end
    o.newDays, o.newDaysLabel = AddChoiceRow("Nouveau pendant", { { 3, "3 jours" }, { 7, "7 jours" }, { 14, "14 jours" } }, "newDays", 62)

    -- Seuils du popup « Noter ton groupe » (1.8, valeurs en secondes)
    y = y - 12
    AddSection(L["Popup : temps minimum avec un joueur"])
    o.popupInst = AddChoiceRow("En instance", { { 60, "1 min" }, { 180, "3 min" }, { 300, "5 min" }, { 600, "10 min" } }, "popupMinInstance", 52)
    o.popupWorld = AddChoiceRow("Monde ouvert", { { 180, "3 min" }, { 300, "5 min" }, { 600, "10 min" }, { 900, "15 min" } }, "popupMinWorld", 52)

    -- Police (appliquée en direct)
    y = y - 12
    local secFont = AddSection(L["Police"])
    local fontHolder = CreateFrame("Frame", nil, lc)
    fontHolder:SetSize(340, 22)
    fontHolder:SetPoint("TOPLEFT", secFont, "BOTTOMLEFT", 0, -8)
    local fontOpts = { { "auto", "Auto" } }
    for _, fo in ipairs(UI.FONTS) do fontOpts[#fontOpts + 1] = { fo.id, fo.name } end
    o.font = Choice(fontHolder, fontOpts,
        function() return R.db.settings.font end,
        function(v)
            R.db.settings.font = v
            local theme
            for _, t in ipairs(UI.THEMES) do if t.id == R.db.settings.theme then theme = t end end
            UI:ApplyFont(v == "auto" and (theme and theme.font or "arialn") or v)
        end, 62)
    -- chaque pilule est écrite dans sa propre police
    for i, pill in ipairs(o.font.pills) do
        local fo = UI.FONTS[i - 1]
        if fo then pill:GetFontString():SetFont(fo.path, 11, "") end
    end

    -- Langue (titre bilingue exprès : retrouvable même si l'interface est dans la mauvaise langue)
    -- « Français » / « English » ne se traduisent pas ; « Auto (client) » est identique dans les deux langues.
    local secLang = Section(lc, "Langue / Language")
    secLang:SetPoint("TOPLEFT", fontHolder, "BOTTOMLEFT", 0, -18)
    local langHolder = CreateFrame("Frame", nil, lc)
    langHolder:SetSize(340, 22)
    langHolder:SetPoint("TOPLEFT", secLang, "BOTTOMLEFT", 0, -8)
    o.lang = Choice(langHolder, { { "auto", "Auto (client)" }, { "fr", "Français" }, { "en", "English" } },
        function() return R.db.settings.lang or "auto" end,
        function(v)
            R.db.settings.lang = v
            if ns.ResolveLang(v) ~= ns.lang then
                StaticPopupDialogs["RATEME_RELOAD_LANG"].text = L["Changer de langue recharge l'interface. Recharger maintenant ?"]
                StaticPopup_Show("RATEME_RELOAD_LANG")
            end
        end, 100)
    o.langReload = Button(lc, 150, 24, L["Recharger l'UI"], "accent")
    o.langReload:SetPoint("TOPLEFT", langHolder, "BOTTOMLEFT", 0, -8)
    o.langReload:SetScript("OnClick", function() ReloadUI() end)
    o.langMsg = Text(lc, F.s)
    o.langMsg:SetPoint("LEFT", o.langReload, "RIGHT", 10, 0)
    o.langMsg:SetWidth(colW - 28 - 160)

    -- hauteur réelle du contenu : police (22+8) + langue (18+titre+8+22) + bouton (8+24) + marge
    local contentH = -y + 30 + 18 + 14 + 8 + 22 + 8 + 24 + 16
    lc:SetHeight(contentH)
    local viewH = 588
    local maxScroll = math.max(0, contentH - viewH)
    local function SetScroll(v)
        v = math.max(0, math.min(maxScroll, v))
        scroll:SetVerticalScroll(v)
        if maxScroll > 0 then
            local th = math.max(30, viewH * viewH / contentH)
            thumb:SetHeight(th)
            thumb:ClearAllPoints()
            thumb:SetPoint("TOPRIGHT", left, "TOPRIGHT", -2, -1 - (viewH - th) * v / maxScroll)
            thumb:Show()
        else
            thumb:Hide()
        end
    end
    scroll:EnableMouseWheel(true)
    scroll:SetScript("OnMouseWheel", function(_, delta) SetScroll(scroll:GetVerticalScroll() - delta * 40) end)
    SetScroll(0)

    -- Colonne droite
    local right = Panel(page, colW, 590)
    right:SetPoint("TOPLEFT", PAD + colW + 12, -12)

    -- Thèmes : cartes d'aperçu dessinées avec les couleurs de chaque thème
    local secTheme = Section(right, L["Thème"])
    secTheme:SetPoint("TOPLEFT", 14, -14)
    o.themeCards = {}
    o.pendingTheme = nil
    local cw = (colW - 28 - 18) / 4
    for i, th in ipairs(UI.THEMES) do
        local card = CreateFrame("Button", nil, right)
        card:SetSize(cw, 46)
        local col, ln = (i - 1) % 4, math.floor((i - 1) / 4)
        card:SetPoint("TOPLEFT", secTheme, "BOTTOMLEFT", col * (cw + 6), -8 - ln * 52)
        Skin(card, th.panel, th.border)
        local head = Tex(card, "ARTWORK", unpack(th.header))
        head:SetPoint("TOPLEFT", 1, -1); head:SetPoint("TOPRIGHT", -1, -1); head:SetHeight(10)
        local line = Tex(card, "OVERLAY", unpack(th.accent))
        line:SetPoint("TOPLEFT", head, "BOTTOMLEFT"); line:SetPoint("TOPRIGHT", head, "BOTTOMRIGHT"); line:SetHeight(2)
        for d, key in ipairs({ "accent", "gold", "red", "green" }) do
            local dot = Tex(card, "OVERLAY", unpack(th[key]))
            dot:SetSize(8, 8)
            dot:SetPoint("TOPRIGHT", card, "TOPRIGHT", -6 - (4 - d) * 11, -17)
        end
        local name = card:CreateFontString(nil, "OVERLAY")
        name:SetFontObject(F.s)
        name:SetPoint("BOTTOMLEFT", 6, 5)
        name:SetText(L[th.name])
        name:SetTextColor(unpack(th.text))
        card:SetScript("OnClick", function()
            o.pendingTheme = th.id
            UI:RefreshOptions()
        end)
        card.theme = th
        o.themeCards[i] = card
    end
    o.apply = Button(right, 200, 24, L["Appliquer (recharge l'UI)"], "accent")
    o.apply:SetPoint("TOPLEFT", secTheme, "BOTTOMLEFT", 0, -8 - 2 * 52 - 2)
    o.apply:SetScript("OnClick", function()
        if o.pendingTheme and o.pendingTheme ~= R.db.settings.theme then
            R.db.settings.theme = o.pendingTheme
            ReloadUI()
        end
    end)
    o.themeMsg = Text(right, F.s)
    o.themeMsg:SetPoint("LEFT", o.apply, "RIGHT", 10, 0)
    o.themeMsg:SetWidth(colW - 28 - 210)

    local secPrune = Section(right, L["Supprimer les fiches vides après"])
    secPrune:SetPoint("TOPLEFT", o.apply, "BOTTOMLEFT", 0, -18)
    local pruneHolder = CreateFrame("Frame", nil, right)
    pruneHolder:SetSize(340, 22)
    pruneHolder:SetPoint("TOPLEFT", secPrune, "BOTTOMLEFT", 0, -8)
    o.prune = Choice(pruneHolder, { { 1, "1 jour" }, { 3, "3 jours" }, { 7, "7 jours" }, { 30, "30 jours" }, { 0, "Jamais" } },
        function() return R.db.settings.pruneDays end,
        function(v) R.db.settings.pruneDays = v end, 62)
    local pruneHelp = Text(right, F.s)
    pruneHelp:SetPoint("TOPLEFT", pruneHolder, "BOTTOMLEFT", 0, -6)
    pruneHelp:SetWidth(colW - 28)
    pruneHelp:SetText(L["Fiche vide = ni note, ni étiquette, ni commentaire. Les vraies rencontres passent par la corbeille (7 jours)."])

    local secScale = Section(right, L["Taille de la fenêtre"])
    secScale:SetPoint("TOPLEFT", pruneHelp, "BOTTOMLEFT", 0, -18)
    local scaleHolder = CreateFrame("Frame", nil, right)
    scaleHolder:SetSize(340, 22)
    scaleHolder:SetPoint("TOPLEFT", secScale, "BOTTOMLEFT", 0, -8)
    o.scale = Choice(scaleHolder, { { 0.8, "80%" }, { 0.9, "90%" }, { 1, "100%" }, { 1.1, "110%" }, { 1.2, "120%" } },
        function() return R.db.settings.scale end,
        function(v)
            R.db.settings.scale = v
            UI.frame:SetScale(v)
            if UI.share then UI.share:SetScale(v) end
            if UI.lootDlg then UI.lootDlg:SetScale(v) end
        end, 62)

    -- Étiquettes perso
    local secCustom = Section(right, L["Tes étiquettes perso (%d max)"]:format(R.MAX_CUSTOM_FLAGS))
    secCustom:SetPoint("TOPLEFT", scaleHolder, "BOTTOMLEFT", 0, -22)
    o.customRows = {}
    for i = 1, R.MAX_CUSTOM_FLAGS do
        local row = CreateFrame("Frame", nil, right)
        row:SetSize(colW - 28, 24)
        row:SetPoint("TOPLEFT", secCustom, "BOTTOMLEFT", 0, -8 - (i - 1) * 28)
        row.pill = Pill(row, 150, 22, "", C.accent)
        row.pill:SetPoint("LEFT")
        row.pill:EnableMouse(false)
        row.kind = Text(row, F.s)
        row.kind:SetPoint("LEFT", row.pill, "RIGHT", 10, 0)
        row.del = Button(row, 80, 22, L["Supprimer"], "danger")
        row.del:SetPoint("RIGHT")
        row.del:SetScript("OnClick", function()
            if row.flagKey then
                R:RemoveCustomFlag(row.flagKey)
                UI:RebuildFlagGrid()
                UI:RefreshOptions()
            end
        end)
        o.customRows[i] = row
    end

    -- formulaire d'ajout
    local formY = -8 - R.MAX_CUSTOM_FLAGS * 28 - 8
    local name = CreateFrame("EditBox", nil, right)
    name:SetSize(150, 26)
    name:SetPoint("TOPLEFT", secCustom, "BOTTOMLEFT", 0, formY)
    Skin(name, C.input, C.border)
    name:SetFontObject(F.n)
    name:SetTextInsets(8, 8, 0, 0)
    name:SetAutoFocus(false)
    name:SetMaxLetters(14)
    local ph = Text(name, F.s)
    ph:SetPoint("LEFT", 8, 0)
    ph:SetText(L["Nom (ex : Vend des enchants)"])
    name:SetScript("OnTextChanged", function(s) ph:SetShown(s:GetText() == "") end)
    name:SetScript("OnEscapePressed", function(s) s:ClearFocus() end)
    name:SetScript("OnEditFocusGained", function(s) s:SetBorderColor(unpack(C.accent)) end)
    name:SetScript("OnEditFocusLost", function(s) s:SetBorderColor(unpack(C.border)) end)
    o.name = name

    o.color = 6
    o.swatches = {}
    for i, col in ipairs(R.FLAG_COLORS) do
        local sw = CreateFrame("Button", nil, right)
        sw:SetSize(20, 20)
        sw:SetPoint("LEFT", name, "RIGHT", 10 + (i - 1) * 24, 0)
        Skin(sw, { col[1], col[2], col[3], 1 }, C.border)
        sw:SetScript("OnClick", function() o.color = i; UI:RefreshOptions() end)
        o.swatches[i] = sw
    end

    o.bad = Pill(right, 120, 22, L["Compte comme signalement"], C.red)
    o.bad:SetPoint("TOPLEFT", name, "BOTTOMLEFT", 0, -10)
    o.bad:SetWidth(170)
    o.bad:SetScript("OnClick", function(s) s:SetOn(not s.on) end)

    local add = Button(right, 100, 24, L["Ajouter"], "accent")
    add:SetPoint("LEFT", o.bad, "RIGHT", 10, 0)
    o.msg = Text(right, F.s)
    o.msg:SetPoint("TOPLEFT", o.bad, "BOTTOMLEFT", 0, -10)
    o.msg:SetWidth(colW - 28)
    add:SetScript("OnClick", function()
        local ok, err = R:AddCustomFlag(name:GetText(), o.color, o.bad.on)
        if ok then
            name:SetText("")
            name:ClearFocus()
            o.bad:SetOn(false)
            o.msg:SetText(hex(C.green) .. L["Étiquette ajoutée ! Elle apparaît sur les fiches."] .. "|r")
            UI:RebuildFlagGrid()
        else
            o.msg:SetText(hex(C.red) .. L[err] .. "|r")
        end
        UI:RefreshOptions()
    end)
end

-- texte posé juste avant l'affichage (la langue n'est connue qu'à ADDON_LOADED)
StaticPopupDialogs["RATEME_RELOAD_LANG"] = {
    text = "",
    button1 = ACCEPT,
    button2 = CANCEL,
    OnAccept = function() ReloadUI() end,
    timeout = 0,
    whileDead = true,
    hideOnEscape = true,
}

function UI:RefreshOptions()
    self:CreateOptionsPage()
    local o, s = self.opts, R.db.settings
    for _, sw in ipairs(o.toggles) do
        local on = SettingOn(sw.setting)
        sw:SetText(on and "ON" or "OFF")
        sw:SetOn(on)
        -- « … et ma guilde » n'a de sens que si le partage auto est actif
        local usable = sw.setting ~= "syncGuild" or SettingOn("sync")
        if usable then sw:Enable() else sw:Disable() end
        sw:SetAlpha(usable and 1 or 0.4)
        sw.label:SetAlpha(usable and 1 or 0.4)
        sw.desc:SetAlpha(usable and 1 or 0.4)
    end
    o.newDays.Refresh()
    o.newDaysLabel:SetAlpha(SettingOn("lvl60") and 1 or 0.5)
    o.popupInst.Refresh()
    o.popupWorld.Refresh()
    o.font.Refresh()
    o.lang.Refresh()
    local langPending = ns.ResolveLang(s.lang or "auto") ~= ns.lang
    if langPending then o.langReload:Enable() else o.langReload:Disable() end
    o.langReload:SetAlpha(langPending and 1 or 0.4)
    o.langMsg:SetText(langPending and L["Prendra effet après rechargement"] or "")
    local current = s.theme
    local pending = o.pendingTheme or current
    for _, card in ipairs(o.themeCards) do
        if card.theme.id == pending then
            card:SetBorderColor(1, 1, 1, 1)
        else
            card:SetBorderColor(unpack(card.theme.border))
        end
    end
    local function ThemeName(id)
        for _, t in ipairs(UI.THEMES) do if t.id == id then return L[t.name] end end
        return id
    end
    if pending ~= current then
        o.apply:Enable()
        o.apply:SetAlpha(1)
        o.themeMsg:SetText(ThemeName(current) .. " -> " .. hex(C.text) .. ThemeName(pending) .. "|r")
    else
        o.apply:Disable()
        o.apply:SetAlpha(0.4)
        o.themeMsg:SetText(L["Actuel : %s"]:format(ThemeName(current)))
    end
    o.prune.Refresh()
    o.scale.Refresh()
    local custom = R.db.customFlags or {}
    for i, row in ipairs(o.customRows) do
        local f = custom[i]
        if f then
            row.flagKey = f.key
            row.pill.color = R:FlagColor(f)
            row.pill:SetText(f.label)
            row.pill:SetOn(true)
            row.kind:SetText(f.bad and (hex(C.red) .. L["signalement"] .. "|r") or (hex(C.muted) .. L["neutre / positif"] .. "|r"))
            row:Show()
        else
            row.flagKey = nil
            row:Hide()
        end
    end
    for i, sw in ipairs(o.swatches) do
        if i == o.color then sw:SetBorderColor(1, 1, 1, 1) else sw:SetBorderColor(unpack(C.border)) end
    end
end

---------------------------------------------------------------------------
-- NAMEPLATES : position de l'ancre, contenu, quand afficher + aperçu en direct
---------------------------------------------------------------------------
local NP_CONTENT = {
    { "stars",     "Note en étoiles",              "les étoiles à côté du nom" },
    { "number",    "Note en chiffre",              "ex : 4.2" },
    { "good",      "Étiquette positive",           "ex : Bon heal, Sympa..." },
    { "new",       "Étiquette « Nouveau »",        "niveau max atteint il y a peu" },
    { "bad",       "Détail des signalements",      "sinon juste « Signalé »" },
    { "reporters", "Amis qui l'ont signalé",       "quand le signalement vient d'un ami" },
    { "bg",        "Fond sombre",                  "la « pilule » derrière le texte" },
    { "bar",       "Barre de couleur",             "or = bien noté, rouge = signalé" },
}
local NP_SAMPLES = { { "good", "Bien noté" }, { "bad", "Signalé" }, { "friend", "Signalé par un ami" } }

-- Faux joueurs pour l'aperçu (utilisent les vraies étiquettes)
local function Sample(kind)
    local good, bad1, bad2
    for _, f in ipairs(R.FLAGS) do
        if f.bad then
            if not bad1 then bad1 = f.key elseif not bad2 then bad2 = f.key end
        elseif not good then
            good = f.key
        end
    end
    if kind == "good" then
        -- niveau max atteint il y a 2 jours : montre l'étiquette « Nouveau » si elle est activée
        return { rating = 4.4, counts = {}, flags = good and { [good] = true } or nil,
            lvl60 = time() - 2 * 86400, lvl60src = "ach" }, "Lumiwen"
    elseif kind == "bad" then
        local fl = {}
        if bad1 then fl[bad1] = true end
        if bad2 then fl[bad2] = true end
        return { rating = 1.6, counts = {}, flags = fl }, "Grokdur"
    end
    return { rating = 0, counts = {}, shared = { ["Léa-" .. R:MyRealm()] = { flags = bad1 and { [bad1] = true } or nil, avoid = not bad1 } } }, "Zarkhan"
end

local function NPSet(k, v)
    R.db.settings.np[k] = v
    UI:RefreshPlatesPage()                          -- les boutons d'abord : ils réagissent quoi qu'il arrive
    if ns.Plates then ns.Plates:RefreshAll() end
end

function UI:CreatePlatesPage()
    if self.platesPage then return end
    local page = self.pages.plates
    local n = { sample = "good", toggles = {} }
    self.platesPage = n
    local colW = (PAGE_W - PAD * 2 - 12) / 2
    local refresh = function() UI:RefreshPlatesPage(); if ns.Plates then ns.Plates:RefreshAll() end end

    -- Colonne gauche : mode + position ---------------------------------------
    local left = Panel(page, colW, 590)
    left:SetPoint("TOPLEFT", PAD, -12)

    local function Holder(anchor, gap)
        local h = CreateFrame("Frame", nil, left)
        h:SetSize(colW - 28, 22)
        h:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, gap or -8)
        return h
    end

    local secMode = Section(left, L["Afficher le résumé"])
    secMode:SetPoint("TOPLEFT", 14, -14)
    local hMode = Holder(secMode)
    n.mode = Choice(hMode, { { "all", "Tout le monde" }, { "bad", "Seulement signalés" }, { "off", "Désactivé" } },
        function() return R.db.settings.plates end,
        function(v) R.db.settings.plates = v end, 108, refresh)

    local secAnchor = Section(left, L["Position de l'ancre"])
    secAnchor:SetPoint("TOPLEFT", hMode, "BOTTOMLEFT", 0, -20)
    local hAnchor = Holder(secAnchor)
    n.anchor = Choice(hAnchor, { { "TOP", "Au-dessus" }, { "BOTTOM", "En dessous" }, { "LEFT", "À gauche" },
        { "RIGHT", "À droite" }, { "CENTER", "Centre" } },
        function() return R.db.settings.np.anchor end,
        function(v) R.db.settings.np.anchor = v end, 62, refresh)

    -- décalage fin X / Y (Maj + clic = pas de 10)
    local secOff = Section(left, L["Décalage fin (Maj + clic : x10)"])
    secOff:SetPoint("TOPLEFT", hAnchor, "BOTTOMLEFT", 0, -20)
    n.offsets = {}
    local prev = secOff
    for i, axis in ipairs({ { "x", "Horizontal" }, { "y", "Vertical" } }) do
        local row = CreateFrame("Frame", nil, left)
        row:SetSize(colW - 28, 24)
        row:SetPoint("TOPLEFT", prev, "BOTTOMLEFT", 0, i == 1 and -8 or -6)
        local label = Text(row, F.n)
        label:SetPoint("LEFT")
        label:SetText(L[axis[2]])
        local minus = Button(row, 26, 22, "-")
        minus:SetPoint("LEFT", 100, 0)
        local val = Text(row, F.n)
        val:SetPoint("LEFT", minus, "RIGHT", 0, 0)
        val:SetWidth(52)
        val:SetJustifyH("CENTER")
        local plus = Button(row, 26, 22, "+")
        plus:SetPoint("LEFT", val, "RIGHT", 0, 0)
        local function Step(dir)
            local step = (IsShiftKeyDown() and 10 or 1) * dir
            local v = math.max(-100, math.min(100, (R.db.settings.np[axis[1]] or 0) + step))
            NPSet(axis[1], v)
        end
        minus:SetScript("OnClick", function() Step(-1) end)
        plus:SetScript("OnClick", function() Step(1) end)
        row.val, row.minus, row.plus, row.axis = val, minus, plus, axis[1]
        n.offsets[i] = row
        prev = row
    end
    local reset = Button(left, 120, 22, L["Recentrer"])
    reset:SetPoint("TOPLEFT", prev, "BOTTOMLEFT", 0, -8)
    reset:SetScript("OnClick", function()
        R.db.settings.np.x, R.db.settings.np.y = 0, 0
        refresh()
    end)
    n.reset = reset

    local secSize = Section(left, L["Taille du texte"])
    secSize:SetPoint("TOPLEFT", reset, "BOTTOMLEFT", 0, -20)
    local hSize = Holder(secSize)
    n.size = Choice(hSize, { { 9, "9" }, { 10, "10" }, { 11, "11" }, { 13, "13" }, { 15, "15" }, { 18, "18" } },
        function() return R.db.settings.np.size end,
        function(v) R.db.settings.np.size = v end, 46, refresh)

    local secAlpha = Section(left, L["Opacité"])
    secAlpha:SetPoint("TOPLEFT", hSize, "BOTTOMLEFT", 0, -20)
    local hAlpha = Holder(secAlpha)
    n.alpha = Choice(hAlpha, { { 0.4, "40%" }, { 0.6, "60%" }, { 0.8, "80%" }, { 1, "100%" } },
        function() return R.db.settings.np.alpha end,
        function(v) R.db.settings.np.alpha = v end, 62, refresh)

    local secWhen = Section(left, L["Quand afficher"])
    secWhen:SetPoint("TOPLEFT", hAlpha, "BOTTOMLEFT", 0, -20)
    local hWhere = Holder(secWhen)
    n.where = Choice(hWhere, { { "all", "Partout" }, { "instance", "En instance" }, { "world", "Hors instance" } },
        function() return R.db.settings.np.where end,
        function(v) R.db.settings.np.where = v end, 96, refresh)
    local combatLabel = Text(left, F.n)
    combatLabel:SetPoint("TOPLEFT", hWhere, "BOTTOMLEFT", 0, -14)
    combatLabel:SetText(L["Pendant les combats"])
    local combatDesc = Text(left, F.s)
    combatDesc:SetPoint("TOPLEFT", combatLabel, "BOTTOMLEFT", 0, -3)
    combatDesc:SetText(L["OFF : le résumé se cache dès que tu entres en combat"])
    n.combat = Pill(left, 54, 22, "ON", C.green)
    n.combat:SetPoint("TOPRIGHT", combatLabel, "TOPLEFT", colW - 28, 2)
    n.combat:SetScript("OnClick", function() NPSet("combat", not R.db.settings.np.combat) end)

    local defaults = Button(left, 170, 24, L["Réglages par défaut"], "danger")
    defaults:SetPoint("BOTTOMLEFT", 14, 14)
    defaults:SetScript("OnClick", function()
        for k, v in pairs(R.NP_DEFAULTS) do R.db.settings.np[k] = v end
        R.db.settings.plates = "all"
        refresh()
    end)

    -- Colonne droite : aperçu + contenu ---------------------------------------
    local right = Panel(page, colW, 590)
    right:SetPoint("TOPLEFT", PAD + colW + 12, -12)

    local secPrev = Section(right, L["Aperçu en direct"])
    secPrev:SetPoint("TOPLEFT", 14, -14)
    local stage = CreateFrame("Frame", nil, right)
    stage:SetSize(colW - 28, 150)
    stage:SetPoint("TOPLEFT", secPrev, "BOTTOMLEFT", 0, -8)
    Skin(stage, { 0.16, 0.20, 0.17, 1 }, C.border)          -- « sol » vert sombre façon monde du jeu
    -- fausse nameplate : nom + barre de vie
    local plate = CreateFrame("Frame", nil, stage)
    plate:SetSize(150, 26)
    plate:SetPoint("CENTER", 0, -4)
    local pname = plate:CreateFontString(nil, "OVERLAY")
    pname:SetFont("Fonts\\FRIZQT__.TTF", 10, "OUTLINE")
    pname:SetPoint("TOP")
    local hp = Tex(plate, "ARTWORK", 0.15, 0.75, 0.2, 1)
    hp:SetPoint("BOTTOMLEFT"); hp:SetPoint("BOTTOMRIGHT"); hp:SetHeight(9)
    local hpBorder = Tex(plate, "BACKGROUND", 0, 0, 0, 1)
    hpBorder:SetPoint("TOPLEFT", hp, "TOPLEFT", -1, 1); hpBorder:SetPoint("BOTTOMRIGHT", hp, "BOTTOMRIGHT", 1, -1)
    n.plate, n.pname = plate, pname
    n.caption = Text(stage, F.s)
    n.caption:SetPoint("BOTTOM", 0, 8)
    n.caption:SetJustifyH("CENTER")

    local hSample = CreateFrame("Frame", nil, right)
    hSample:SetSize(colW - 28, 22)
    hSample:SetPoint("TOPLEFT", stage, "BOTTOMLEFT", 0, -8)
    n.sampleChoice = Choice(hSample, NP_SAMPLES, function() return n.sample end,
        function(v) n.sample = v end, 108, function() UI:RefreshPlatesPage() end)

    local secContent = Section(right, L["Contenu"])
    secContent:SetPoint("TOPLEFT", hSample, "BOTTOMLEFT", 0, -20)
    for i, t in ipairs(NP_CONTENT) do
        local y = -8 - (i - 1) * 36
        local label = Text(right, F.n)
        label:SetPoint("TOPLEFT", secContent, "BOTTOMLEFT", 0, y)
        label:SetText(L[t[2]])
        local desc = Text(right, F.s)
        desc:SetPoint("TOPLEFT", label, "BOTTOMLEFT", 0, -2)
        desc:SetText(L[t[3]])
        local sw = Pill(right, 54, 22, "ON", C.green)
        sw:SetPoint("TOPRIGHT", label, "TOPLEFT", colW - 28, 2)
        sw:SetScript("OnClick", function() NPSet(t[1], not R.db.settings.np[t[1]]) end)
        sw.setting = t[1]
        n.toggles[i] = sw
    end
end

-- Met à jour l'aperçu (appelé aussi par Plates:RefreshAll)
function UI:RefreshPlatePreview()
    local n = self.platesPage
    if not n or not self.pages or not self.pages.plates:IsShown() then return end
    local p, name = Sample(n.sample)
    n.pname:SetText(name)
    local flagged = R:IsFlagged(p)
    local okRender, shown = pcall(ns.Plates.Render, ns.Plates, n.plate, p, true)
    if not okRender then        -- jamais bloquant : on affiche l'erreur dans l'aperçu
        n.caption:SetText(hex(C.red) .. L["Erreur : %s"]:format(tostring(shown)) .. "|r")
        return
    end
    local tag = n.plate.RateMeTag
    if tag then   -- dans l'aperçu, le résumé reste dans la fenêtre (pas au-dessus des autres)
        tag:SetFrameStrata(self.frame:GetFrameStrata())
        tag:SetFrameLevel(n.plate:GetFrameLevel() + 5)
    end
    if not shown then
        n.caption:SetText(R.db.settings.plates == "off" and L["Résumé désactivé"]
            or L["Rien ne s'affiche pour ce joueur avec ces réglages"])
    elseif not ns.Plates:Allowed() then
        n.caption:SetText(L["%sCaché en ce moment|r (combat ou type de zone)"]:format(hex(C.gold)))
    else
        n.caption:SetText(flagged and L["Joueur signalé"] or L["Joueur bien noté"])
    end
end

function UI:RefreshPlatesPage()
    self:CreatePlatesPage()
    local n, s = self.platesPage, R.db.settings
    local np = s.np
    n.mode.Refresh(); n.anchor.Refresh(); n.size.Refresh(); n.alpha.Refresh(); n.where.Refresh()
    n.sampleChoice.Refresh()
    for _, row in ipairs(n.offsets) do
        local v = np[row.axis] or 0
        row.val:SetText((v > 0 and "+" or "") .. v)
    end
    local function Switch(sw, on)
        sw:SetText(on and "ON" or "OFF")
        sw:SetOn(on and true or false)
    end
    Switch(n.combat, np.combat)
    for _, sw in ipairs(n.toggles) do Switch(sw, np[sw.setting]) end
    self:RefreshPlatePreview()
end

---------------------------------------------------------------------------
-- CORBEILLE
---------------------------------------------------------------------------
local TRASH_ROWS, TRASH_H = 15, 34

function UI:CreateTrashPage()
    if self.trashPage then return end
    local page = self.pages.trash
    local t = { offset = 0 }
    self.trashPage = t

    t.info = Text(page, F.s)
    t.info:SetPoint("TOPLEFT", PAD, -20)
    t.info:SetWidth(520)

    local empty = Button(page, 150, 26, L["Vider la corbeille"], "danger")
    empty:SetPoint("TOPRIGHT", -PAD, -12)
    empty:SetScript("OnClick", function()
        StaticPopupDialogs["RATEME_EMPTY_TRASH"].text = L["Vider définitivement la corbeille de RateMe ?"]
        StaticPopup_Show("RATEME_EMPTY_TRASH")
    end)

    local list = Panel(page, PAGE_W - PAD * 2, TRASH_ROWS * TRASH_H + 8)
    list:SetPoint("TOPLEFT", PAD, -48)
    list:EnableMouseWheel(true)
    list:SetScript("OnMouseWheel", function(_, delta)
        t.offset = t.offset - delta * 3
        UI:RefreshTrash()
    end)
    t.rows = {}
    for i = 1, TRASH_ROWS do
        local row = CreateFrame("Frame", nil, list)
        row:SetSize(PAGE_W - PAD * 2 - 8, TRASH_H - 3)
        row:SetPoint("TOPLEFT", 4, -4 - (i - 1) * TRASH_H)
        Tex(row, "BACKGROUND", unpack(C.row)):SetAllPoints()
        row.bar = Tex(row, "ARTWORK", 1, 1, 1, 1)
        row.bar:SetPoint("TOPLEFT"); row.bar:SetPoint("BOTTOMLEFT"); row.bar:SetWidth(3)
        row.name = Text(row, F.n)
        row.name:SetPoint("LEFT", 12, 0)
        row.name:SetWidth(200)
        row.info = Text(row, F.s)
        row.info:SetPoint("LEFT", 220, 0)
        row.info:SetWidth(380)
        row.info:SetWordWrap(false)
        row.restore = Button(row, 100, 24, L["Restaurer"], "accent")
        row.restore:SetPoint("RIGHT", -6, 0)
        row.restore:SetScript("OnClick", function()
            if row.key then
                R:Restore(row.key)
                UI:RefreshTrash()
            end
        end)
        t.rows[i] = row
    end
    t.empty = Text(list, F.s)
    t.empty:SetPoint("CENTER")
    t.empty:SetText(L["La corbeille est vide."])
end

StaticPopupDialogs["RATEME_EMPTY_TRASH"] = {
    text = "Vider définitivement la corbeille de RateMe ?",   -- remplacé par L[...] au clic (langue connue seulement à ADDON_LOADED)
    button1 = YES,
    button2 = NO,
    OnAccept = function() R:EmptyTrash(); UI:RefreshTrash() end,
    timeout = 0,
    whileDead = true,
    hideOnEscape = true,
}

function UI:RefreshTrash()
    self:CreateTrashPage()
    local t = self.trashPage
    local trash = R.db.trash or {}
    local keys = {}
    for key in pairs(trash) do keys[#keys + 1] = key end
    table.sort(keys, function(a, b) return trash[a].t > trash[b].t end)
    local n = #keys
    t.offset = math.max(0, math.min(t.offset, n - TRASH_ROWS))
    t.info:SetText(L["%d fiche(s)  ·  supprimées définitivement au bout de 7 jours  ·  molette pour défiler"]:format(n))
    for i, row in ipairs(t.rows) do
        local key = keys[t.offset + i]
        local e = key and trash[key]
        if e then
            local p = e.p
            local r, g, b = R:ClassColor(p.class)
            row.key = key
            row.bar:SetColorTexture(r, g, b, 1)
            row.name:SetText(R.ShortName(key))
            row.name:SetTextColor(r, g, b)
            local why = e.why == "auto" and L["suppression auto (fiche vide)"] or L["supprimée à la main"]
            local extra = (p.rating or 0) > 0 and ("  ·  " .. hex(C.gold) .. string.format("%.1f", p.rating) .. "|r") or ""
            row.info:SetText(why .. "  ·  " .. R:Ago(e.t) .. extra)
            row:Show()
        else
            row.key = nil
            row:Hide()
        end
    end
    t.empty:SetShown(n == 0)
end
