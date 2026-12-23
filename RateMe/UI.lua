-- RateMe : fenêtre principale et petites fenêtres (surfaces du jeu : Theme.lua)
local ADDON, ns = ...
local L = ns.L
local R = ns.R
local UI = {}
ns.UI = UI

local LOGO = "Interface\\AddOns\\RateMe\\Logo"
UI.LOGO = LOGO
UI.LOGO_ROUND = LOGO .. "Round"   -- LogoRound.tga : version ronde, pour le bouton minimap
local SKULL = "Interface\\TargetingFrame\\UI-RaidTargetingIcon_8"

local Kit = ns.Kit
local W, H = 780, 640
local PAD = 10                      -- marge dans le cadre de métal
local TOP = 58                      -- haut des panneaux, sous les onglets
local LIST_W = 420
local ROW_H, ROWS = 34, 14
local DETAIL_W = W - PAD * 2 - 8 - LIST_W

---------------------------------------------------------------------------
-- Palette & polices
---------------------------------------------------------------------------
-- Une seule apparence : celle des fenêtres du jeu (1.9). Les couleurs vives servent à l'information.
-- settings.theme (thèmes de couleur d'avant la 1.9) reste enregistré mais n'est plus lu.
local C = {
    gold = Kit.C.gold, text = Kit.C.ink, muted = Kit.C.mut, input = Kit.C.well,
    border = { 0.36, 0.30, 0.22, 1 }, red = { 1.00, 0.33, 0.28 }, green = { 0.31, 0.86, 0.36 },
}

local FONTS = {
    { id = "arialn",   name = "Moderne",  path = "Fonts\\ARIALN.TTF",   scale = 1 },
    { id = "friz",     name = "WoW",      path = "Fonts\\FRIZQT__.TTF", scale = 0.92 },
    { id = "morpheus", name = "Fantasy",  path = "Fonts\\MORPHEUS.TTF", scale = 1.05 },
    { id = "skurri",   name = "Runique",  path = "Fonts\\SKURRI.TTF",   scale = 1.05 },
}
UI.FONTS = FONTS

local function FindById(list, id)
    for _, x in ipairs(list) do if x.id == id then return x end end
    return list[1]
end

local F = {}
local FONT_SPECS = {   -- nom, taille, couleur (clé de C), police des titres du jeu en « Auto »
    title = { "RateMeFontTitle", 15, "text", true }, big = { "RateMeFontBig", 13, "text", true },
    n = { "RateMeFontNormal", 12, "text" }, s = { "RateMeFontSmall", 11, "muted" },
}
for k, spec in pairs(FONT_SPECS) do F[k] = CreateFont(spec[1]) end
Kit.BODY = F.n                      -- boutons et champs suivent l'option « Police »

-- Met à jour les polices (en direct : tous les textes qui les utilisent suivent) ; "auto" = celles du jeu
function UI:ApplyFont(fontId)
    local auto = not fontId or fontId == "auto"
    local font = FindById(FONTS, fontId)
    for k, spec in pairs(FONT_SPECS) do
        local f = F[k]
        if auto and spec[4] then
            f:SetFont(Kit.TitleFont(), spec[2], "")
        else
            f:SetFont(font.path, math.floor(spec[2] * font.scale + 0.5), "")
        end
        f:SetTextColor(unpack(C[spec[3]]))
        f:SetShadowOffset(1, -1)
        f:SetShadowColor(0, 0, 0, 1)
    end
end

-- Appelé par Core au chargement des données (avant toute création de fenêtre)
function UI:ApplyTheme(_, fontId) self:ApplyFont(fontId) end
UI:ApplyFont("auto")

---------------------------------------------------------------------------
-- Petits outils de skin
---------------------------------------------------------------------------
local function Tex(parent, layer, r, g, b, a)
    local t = parent:CreateTexture(nil, layer or "BACKGROUND")
    t:SetColorTexture(r, g, b, a or 1)
    return t
end

local function Text(parent, font, layer)
    local fs = parent:CreateFontString(nil, layer or "OVERLAY")
    fs:SetFontObject(font)
    fs:SetJustifyH("LEFT")
    return fs
end

-- aplat + bordure 1px (pastilles de couleur, scène de l'aperçu)
local function Skin(f, bg, border)
    f.bg = Tex(f, "BACKGROUND", unpack(bg))
    f.bg:SetAllPoints()
    local edge = Kit.Border(f, border or C.border, 1)
    f.SetBorderColor = function(_, r, g, b, a)
        for _, e in ipairs(edge) do e:SetColorTexture(r, g, b, a or 1) end
    end
end

-- style : "accent" = bouton rouge du jeu (action principale), "danger" = sombre, texte rouge, sinon sombre
local function Button(parent, w, h, label, style)
    local b = Kit.Button(parent, label or "", w, h, style == "accent" and "red" or nil)
    b.SetText = function(self, t) self:SetLabel(t) end
    if style == "danger" then
        b.ink = C.red
        b.Paint()
    end
    return b
end

-- mot à halo : un choix parmi plusieurs, ou une étiquette ; color = halo de cette couleur quand il est allumé
local function Pill(parent, w, h, label, color)
    local b = Kit.Link(parent, label or "", h)
    b:SetWidth(w)
    b.SetText = function(self, t) self:SetLabel(t) end
    b.color = color
    -- libellé trop long (étiquette perso, police large) : plus petit plutôt que coupé
    local function Fit()
        if b.ownFont then return end
        b.label:SetFontObject(F.n)
        local path, size = b.label:GetFont()
        while path and size > 8 and Kit.TextWidth(b.label) > b:GetWidth() - 3 do
            size = size - 1
            b.label:SetFont(path, size, "")
        end
    end
    b.SetOn = function(self, on)
        self.on = on
        Fit()
        Kit.SetActive(self, on, self.color)
    end
    b:SetOn(false)
    return b
end

-- case à cocher du jeu, même usage que Pill (SetOn, .on) ; color = libellé gris, de cette couleur quand elle est cochée
local function Check(parent, label, color)
    local c = Kit.Check(parent, label)
    c.SetOn = function(self, on)
        self.on = on and true or false
        self:SetChecked(self.on)
        local t = not color and C.gold or self.on and color or C.muted
        self.label:SetTextColor(t[1], t[2], t[3])
    end
    c:SetOn(false)
    return c
end

-- titre de section doré, filet qui s'efface vers la droite (width = longueur du filet)
local function Section(parent, label, width)
    local fs = Kit.Title(parent, 12)
    fs:SetText(label)
    local line = Kit.Rule(parent)
    line:SetPoint("TOPLEFT", fs, "BOTTOMLEFT", 0, -3)
    line:SetWidth(width or 200)
    return fs
end

-- zone de texte sur plusieurs lignes : creux sombre
local function Well(parent)
    return Kit.Panel(CreateFrame("Frame", nil, parent))
end

-- habille une fenêtre : pierre, cadre de métal, titre, croix, déplacement ; round = grande fenêtre (logo rond, titre centré)
local function Shell(f, text, round)
    local frame, title = Kit.Window(f, text, round)
    local function Movable(z)
        z:EnableMouse(true)
        z:RegisterForDrag("LeftButton")
        z:SetScript("OnDragStart", function() f:StartMoving() end)
        z:SetScript("OnDragStop", function() f:StopMovingOrSizing() end)
    end
    local band = CreateFrame("Frame", nil, f)
    band:SetPoint("TOPLEFT")
    band:SetPoint("TOPRIGHT", -26, 0)
    band:SetHeight(24)
    Movable(band)
    if round then
        local logo = CreateFrame("Frame", nil, f)
        logo:SetSize(56, 56)
        logo:SetPoint("CENTER", f, "TOPLEFT", 25, -22)
        logo:SetFrameLevel(f:GetFrameLevel() + 5)         -- sous le cerclage du cadre (+10)
        Movable(logo)
        local face = logo:CreateTexture(nil, "ARTWORK")
        face:SetAllPoints()
        face:SetTexture(UI.LOGO_ROUND)
    end
    local close = Kit.Close(frame, 24)
    close:SetPoint("TOPRIGHT", 1, 1)
    close:SetScript("OnClick", function() f:Hide() end)
    return title
end

local function hex(c)
    local f = math.floor
    return string.format("|cff%02x%02x%02x", f(c[1] * 255 + 0.5), f(c[2] * 255 + 0.5), f(c[3] * 255 + 0.5))
end

---------------------------------------------------------------------------
-- État
---------------------------------------------------------------------------
local FILTERS = {
    { "all", "Tous" }, { "group", "Groupe" }, { "inter", "Contacts" },
    { "seen", "Vus" }, { "rated", "Notés" }, { "flagged", "Signalés" },
}
local SORTS = { { "recent", "Récents" }, { "name", "Nom" }, { "rating", "Note" } }
local state = { filter = 1, sort = 1, search = "", offset = 0, list = {}, selected = nil }

local function SplitKey(key)
    local name, realm = key:match("^([^-]+)-(.+)$")
    return name or key, realm
end

local function DisplayName(key)
    local name, realm = SplitKey(key)
    if R:NoRealms() then return R.ShortName(key) end   -- Forever : « Prénom Nom », d'une seule couleur
    if realm and realm ~= R:MyRealm() then
        return name .. hex(C.muted) .. " - " .. realm .. "|r"
    end
    return name
end

local function IsNew(p)
    return R.IsNew and R:IsNew(p) or false
end

-- Historique des groupes : noms de mois gardés en français, traduits à l'affichage
local MONTHS = { "janv.", "févr.", "mars", "avr.", "mai", "juin", "juil.", "août", "sept.", "oct.", "nov.", "déc." }

local function Duration(d)
    d = math.max(0, math.floor((d or 0) / 60))
    if d < 60 then return L["%d min"]:format(math.max(1, d)) end
    return L["%d h %02d"]:format(math.floor(d / 60), d % 60)
end

-- « Gnomeregan · 3 déc. · 25 min »
local function GroupRunText(run)
    local t = date("*t", run.t or 0)
    local day = t.day .. " " .. L[MONTHS[t.month]]
    return (run.where or "?") .. "  ·  " .. day .. "  ·  " .. Duration(run.d)
end

---------------------------------------------------------------------------
-- Fenêtre principale
---------------------------------------------------------------------------
function UI:Create()
    if self.frame then return end

    local f = CreateFrame("Frame", "RateMeFrame", UIParent)
    f:SetSize(W, H)
    f:SetPoint("CENTER")
    f:SetFrameStrata("HIGH")
    f:SetToplevel(true)
    f:SetMovable(true)
    f:EnableMouse(true)
    f:SetClampedToScreen(true)
    f:Hide()
    f:SetScript("OnShow", function() UI:ShowPage(UI.currentPage or "players") end)
    f:SetScale(R.db.settings.scale or 1)
    tinsert(UISpecialFrames, "RateMeFrame")
    Shell(f, "RateMe", true)
    self.frame = f

    -- À droite des onglets : compte du carnet et partage
    local share = Button(f, 92, 20, L["Partager"])
    share:SetPoint("TOPRIGHT", -PAD, -32)
    share:SetScript("OnClick", function() UI:OpenShare("export") end)
    self.subtitle = Text(f, F.s)
    self.subtitle:SetPoint("RIGHT", share, "LEFT", -10, 0)
    self.subtitle:SetJustifyH("RIGHT")

    -- Onglets + pages ----------------------------------------------------------
    self.pages, self.tabs = {}, {}
    local function NewPage(id)
        local page = CreateFrame("Frame", nil, f)
        page:SetPoint("TOPLEFT", 0, 12 - TOP)     -- le contenu des pages commence à -12
        page:SetPoint("BOTTOMRIGHT")
        page:Hide()
        self.pages[id] = page
        return page
    end
    local TABS = { { "players", "Joueurs" }, { "stats", "Stats" }, { "plates", "Nameplates" },
        { "options", "Options" }, { "trash", "Corbeille" } }
    local prev
    for i, t in ipairs(TABS) do
        local tab = Kit.Tab(f, L[t[2]])
        tab:SetPoint("BOTTOMLEFT", prev or f, prev and "BOTTOMRIGHT" or "TOPLEFT", prev and -6 or 60, prev and 0 or -TOP)
        prev = tab
        tab:SetScript("OnClick", function() UI:ShowPage(t[1]) end)
        tab.id = t[1]
        self.tabs[i] = tab
    end
    -- la page « Joueurs » garde les coordonnées d'origine (relatives à la fenêtre)
    local pg = CreateFrame("Frame", nil, f)
    pg:SetAllPoints()
    self.pages.players = pg
    NewPage("stats"); NewPage("plates"); NewPage("options"); NewPage("trash")
    self.currentPage = "players"

    -- Barre d'outils ---------------------------------------------------------
    local search = Kit.Edit(pg, LIST_W - 118 - 28, 20, nil, true)
    search:SetPoint("TOPLEFT", PAD, -TOP - 7)
    local ph = Text(search, F.s)
    ph:SetPoint("LEFT", 24, 0)
    ph:SetPoint("RIGHT", -6, 0)
    ph:SetWordWrap(false)
    ph:SetText(L["Rechercher un nom, une guilde, une note..."])
    search:SetScript("OnTextChanged", function(s)
        state.search = s:GetText()
        ph:SetShown(state.search == "")
        state.offset = 0
        UI:Refresh()
    end)
    search:SetScript("OnEscapePressed", function(s) s:ClearFocus() end)
    search:SetScript("OnEnterPressed", function(s) s:ClearFocus() end)

    local sortBtn = Button(pg, 112, 20, "")
    sortBtn:SetPoint("LEFT", search, "RIGHT", 6, 0)
    local function SortLabel() return hex(C.muted) .. L["Tri :"] .. "|r " .. L[SORTS[state.sort][2]] end
    sortBtn:SetText(SortLabel())
    sortBtn:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    sortBtn:SetScript("OnClick", function(_, btn)
        state.sort = (state.sort - 1 + (btn == "RightButton" and -1 or 1)) % #SORTS + 1
        sortBtn:SetText(SortLabel())
        state.offset = 0
        UI:Refresh()
    end)

    -- « + » : ajouter un joueur par son nom
    local addBtn = Button(pg, 22, 20, "+")
    addBtn:SetPoint("LEFT", sortBtn, "RIGHT", 6, 0)
    addBtn:SetScript("OnClick", function() UI:OpenAdd() end)
    addBtn:HookScript("OnEnter", function(b)
        GameTooltip:SetOwner(b, "ANCHOR_RIGHT")
        GameTooltip:AddLine(L["Ajouter un joueur"])
        GameTooltip:AddLine(L["par son nom, ou clic droit / Ctrl+clic sur son pseudo dans le chat"], 1, 1, 1, true)
        GameTooltip:Show()
    end)
    addBtn:HookScript("OnLeave", function() GameTooltip:Hide() end)
    self.addBtn = addBtn

    -- Filtres
    self.chips = {}
    local chipW = (LIST_W - (#FILTERS - 1) * 6) / #FILTERS
    for i, flt in ipairs(FILTERS) do
        local chip = Pill(pg, chipW, 18, L[flt[2]])
        chip:SetPoint("TOPLEFT", PAD + (i - 1) * (chipW + 6), -TOP - 33)
        chip:SetScript("OnClick", function()
            state.filter = i
            state.offset = 0
            UI:Refresh()
        end)
        self.chips[i] = chip
    end

    -- Liste ------------------------------------------------------------------
    local list = Kit.Panel(CreateFrame("Frame", nil, pg))
    list:SetPoint("TOPLEFT", PAD, -TOP - 56)
    list:SetSize(LIST_W, ROWS * ROW_H + 8)
    list:EnableMouseWheel(true)
    list:SetScript("OnMouseWheel", function(_, delta)
        state.offset = state.offset - delta * 3
        UI:Refresh()
    end)

    local bar = Kit.ScrollBar(list)
    bar:SetPoint("TOPRIGHT", -8, -18)
    bar:SetPoint("BOTTOMRIGHT", -8, 18)
    bar:SetMinMaxValues(0, 0)
    bar:SetValueStep(1)
    bar:SetObeyStepOnDrag(true)
    bar:SetScript("OnValueChanged", function(_, v)
        v = math.floor(v + 0.5)
        if UI.syncBar or v == state.offset then return end   -- changement venu de Refresh
        state.offset = v
        UI:Refresh()
    end)
    self.bar = bar

    self.rows = {}
    for i = 1, ROWS do
        local row = CreateFrame("Button", nil, list)
        row:SetSize(LIST_W - 28, ROW_H)
        row:SetPoint("TOPLEFT", 4, -4 - (i - 1) * ROW_H)
        Kit.Row(row)
        row.class = Kit.ClassIcon(row, 24)
        row.class:SetPoint("LEFT", 6, 0)

        row.name = Text(row, F.n)
        row.name:SetPoint("TOPLEFT", 37, -4)
        -- badge « Nouveau » (niveau max atteint récemment), collé au nom
        row.new = CreateFrame("Frame", nil, row)
        row.new:SetSize(40, 14)
        row.new:SetPoint("LEFT", row.name, "RIGHT", 6, 0)
        row.newText = Text(row.new, F.s)
        row.newText:SetPoint("CENTER")
        row.newText:SetTextColor(unpack(C.green))
        row.info = Text(row, F.s)
        row.info:SetPoint("BOTTOMLEFT", 37, 4)
        row.info:SetPoint("RIGHT", -66, 0)
        row.info:SetWordWrap(false)

        row.badge = CreateFrame("Frame", nil, row)
        row.badge:SetSize(36, 16)
        row.badge:SetPoint("TOPRIGHT", -8, -4)
        row.badgeText = Text(row.badge, F.n)
        row.badgeText:SetPoint("RIGHT")
        row.badgeText:SetTextColor(unpack(C.gold))

        row.skull = row:CreateTexture(nil, "OVERLAY")
        row.skull:SetTexture(SKULL)
        row.skull:SetSize(14, 14)

        row.ago = Text(row, F.s)
        row.ago:SetPoint("BOTTOMRIGHT", -8, 4)
        row.ago:SetJustifyH("RIGHT")

        row:SetScript("OnClick", function(r) UI:Select(r.key) end)
        self.rows[i] = row
    end

    -- Pied de liste
    self.count = Text(pg, F.s)
    self.count:SetPoint("TOPLEFT", list, "BOTTOMLEFT", 4, -9)

    local addTarget = Button(pg, 140, 22, L["+ Ajouter ma cible"], "accent")
    addTarget:SetPoint("TOPRIGHT", list, "BOTTOMRIGHT", 0, -4)
    addTarget:SetScript("OnClick", function()
        local key = R:UnitKey("target")
        if not key then return R.Print(L["cible un joueur d'abord."]) end
        R:FillFromUnit(R:Ensure(key), "target")
        UI:Select(key)
    end)

    self:CreateDetail(pg)
end

---------------------------------------------------------------------------
-- Fiche joueur (colonne de droite)
---------------------------------------------------------------------------
function UI:CreateDetail(f)
    local d = Kit.Panel(CreateFrame("Frame", nil, f))
    d:SetPoint("TOPLEFT", PAD + 8 + LIST_W, -TOP)
    d:SetPoint("BOTTOMRIGHT", -PAD, PAD)
    self.detail = d
    local IW = DETAIL_W - 28   -- largeur intérieure

    -- état vide
    local empty = CreateFrame("Frame", nil, d)
    empty:SetAllPoints()
    local el = empty:CreateTexture(nil, "ARTWORK")
    el:SetTexture(LOGO)
    el:SetSize(72, 72)
    el:SetPoint("CENTER", 0, 40)
    el:SetAlpha(0.35)
    local et = Text(empty, F.s)
    et:SetPoint("TOP", el, "BOTTOM", 0, -14)
    et:SetWidth(IW)
    et:SetJustifyH("CENTER")
    et:SetText(L["Sélectionne un joueur dans la liste\nou fais clic droit > « noter ce joueur »\nsur son portrait."])
    self.empty = empty

    local body = CreateFrame("Frame", nil, d)
    body:SetPoint("TOPLEFT", 14, -14)
    body:SetPoint("BOTTOMRIGHT", -14, 14)
    self.body = body

    -- Nom + badge de note
    self.dName = Text(body, F.title)
    self.dName:SetPoint("TOPLEFT")
    self.dName:SetWidth(IW - 70)
    self.dName:SetWordWrap(false)
    self.dSub = Text(body, F.s)
    self.dSub:SetPoint("TOPLEFT", self.dName, "BOTTOMLEFT", 0, -3)
    self.dSub:SetWidth(IW - 70)

    self.avgNum = Text(body, F.title)
    self.avgNum:SetPoint("TOPRIGHT", 0, 0)
    self.avgNum:SetJustifyH("RIGHT")
    self.avgNum:SetTextColor(unpack(C.gold))
    self.avgStars = Text(body, F.s)
    self.avgStars:SetPoint("TOPRIGHT", self.avgNum, "BOTTOMRIGHT", 0, -2)
    self.avgStars:SetJustifyH("RIGHT")

    self.dInfo = Text(body, F.s)
    self.dInfo:SetPoint("TOPLEFT", self.dSub, "BOTTOMLEFT", 0, -10)
    self.dInfo:SetWidth(IW)
    self.dInfo:SetSpacing(4)

    -- à droite de « 1re rencontre » (2e ligne) : la seule place libre près du nom
    local fix = Kit.Link(body, L["Corriger le nom"], 15)
    fix.label:SetFontObject(F.s)
    fix.Paint()
    fix:FitWidth(10)
    fix:SetPoint("TOPRIGHT", self.dInfo, "TOPRIGHT", 0, -14)
    fix:SetScript("OnClick", function()
        if state.selected then UI:OpenRename(state.selected) end
    end)
    self.renameBtn = fix

    -- Notes par critère
    local secNotes = Section(body, L["Notes"], IW)
    secNotes:SetPoint("TOPLEFT", self.dInfo, "BOTTOMLEFT", 0, -14)
    self.critRows = {}
    local anchor = secNotes
    for _, c in ipairs(R.CRITERIA) do
        local lbl = Text(body, F.n)
        lbl:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, anchor == secNotes and -11 or -8)
        lbl:SetWidth(80)
        lbl:SetText(L[c.label])
        local btns = {}
        for i = 1, 5 do
            local b = CreateFrame("Button", nil, body)
            b:SetSize(17, 17)
            b:SetPoint("LEFT", lbl, "RIGHT", (i - 1) * 22, 0)
            b.tex = b:CreateTexture(nil, "ARTWORK")
            b.tex:SetAllPoints()
            b.tex:SetTexture(R.STAR)
            b:SetScript("OnClick", function()
                local p = R.db.players[state.selected]
                if not p then return end
                local cur = p.ratings and p.ratings[c.key] or 0
                R:SetCriterion(state.selected, c.key, (cur == i) and 0 or i)
                UI:RefreshDetail()
            end)
            b:SetScript("OnEnter", function(s)
                for j, sb in ipairs(btns) do
                    sb.tex:SetDesaturated(j > i)
                    sb.tex:SetAlpha(j <= i and 1 or 0.25)
                end
                GameTooltip:SetOwner(s, "ANCHOR_RIGHT")
                GameTooltip:AddLine(L["%s : %d/5"]:format(L[c.label], i))
                GameTooltip:AddLine(L[c.tip], 1, 1, 1, true)
                GameTooltip:Show()
            end)
            b:SetScript("OnLeave", function() GameTooltip:Hide(); UI:RefreshDetail() end)
            btns[i] = b
        end
        local val = Text(body, F.s)
        val:SetPoint("LEFT", btns[5], "RIGHT", 10, 0)
        self.critRows[#self.critRows + 1] = { key = c.key, btns = btns, val = val }
        anchor = lbl
    end

    -- À éviter
    self.avoid = Check(body, "|T" .. SKULL .. ":12|t " .. L["À ÉVITER  -  alerte s'il rejoint ton groupe"], C.red)
    self.avoid:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, -12)
    self.avoid:SetScript("OnClick", function(s)
        R:SetAvoid(state.selected, not s.on)
        UI:RefreshDetail()
    end)

    -- Étiquettes : grille 4 colonnes, reconstruite quand on ajoute/supprime une étiquette perso
    local secFlags = Section(body, L["Étiquettes"], IW)
    secFlags:SetPoint("TOPLEFT", self.avoid, "BOTTOMLEFT", 0, -14)
    self.secFlags, self.flagBody, self.flagBtns = secFlags, body, {}
    self.flagPW = (IW - 6) / 4
    self:RebuildFlagGrid()
    local flagRows = math.ceil((12 + R.MAX_CUSTOM_FLAGS) / 4)

    -- Commentaire
    local secNote = Section(body, L["Commentaire"], IW)
    secNote:SetPoint("TOPLEFT", secFlags, "BOTTOMLEFT", 0, -18 - flagRows * 22)

    local del = Button(body, 96, 20, L["Oublier"], "danger")
    del:SetPoint("BOTTOMRIGHT")
    del:SetScript("OnClick", function()
        if state.selected then
            -- texte posé à l'affichage : la langue n'est connue qu'après ADDON_LOADED
            StaticPopupDialogs["RATEME_DELETE"].text = L["Oublier %s et sa fiche ?"]
            StaticPopup_Show("RATEME_DELETE", R.ShortName(state.selected), nil, state.selected)
        end
    end)

    self.lootBtn = Button(body, 96, 20, L["Butin"])
    self.lootBtn:SetPoint("BOTTOMLEFT")
    self.lootBtn:SetScript("OnClick", function()
        if state.selected then UI:OpenLoot(state.selected) end
    end)

    -- Derniers groupes : la colonne est pleine, la liste s'affiche en info-bulle (survol ou clic)
    self.groupsBtn = Button(body, 96, 20, L["Groupes (%d)"]:format(0))
    self.groupsBtn:SetPoint("BOTTOM", body, "BOTTOM", 0, 0)
    local function ShowGroups(b)
        local p = state.selected and R.db.players[state.selected]
        if not p then return end
        GameTooltip:SetOwner(b, "ANCHOR_TOP")
        GameTooltip:AddLine(L["Derniers groupes"])
        if p.groups and #p.groups > 0 then
            for i = 1, math.min(5, #p.groups) do
                local run = p.groups[i]
                local col = run.inst and C.gold or C.text
                GameTooltip:AddLine(GroupRunText(run), col[1], col[2], col[3])
            end
        else
            GameTooltip:AddLine(L["Aucun groupe enregistré"], C.muted[1], C.muted[2], C.muted[3])
        end
        GameTooltip:Show()
    end
    self.groupsBtn:HookScript("OnEnter", ShowGroups)
    self.groupsBtn:SetScript("OnClick", ShowGroups)
    self.groupsBtn:HookScript("OnLeave", function() GameTooltip:Hide() end)

    local box = Well(body)
    box:SetPoint("TOPLEFT", secNote, "BOTTOMLEFT", 0, -9)
    box:SetPoint("RIGHT", body, "RIGHT")
    box:SetPoint("BOTTOM", del, "TOP", 0, 10)

    local scroll = CreateFrame("ScrollFrame", nil, box)
    scroll:SetPoint("TOPLEFT", 8, -6)
    scroll:SetPoint("BOTTOMRIGHT", -8, 6)
    local edit = CreateFrame("EditBox", nil, scroll)
    edit:SetMultiLine(true)
    edit:SetAutoFocus(false)
    edit:SetFontObject(F.n)
    edit:SetJustifyH("LEFT")
    edit:SetMaxLetters(500)
    edit:SetWidth(IW - 16)
    scroll:SetScrollChild(edit)
    scroll:SetScript("OnSizeChanged", function(_, w) edit:SetWidth(w) end)
    scroll:EnableMouseWheel(true)
    scroll:SetScript("OnMouseWheel", function(s, delta)
        local max = math.max(0, edit:GetHeight() - s:GetHeight())
        s:SetVerticalScroll(math.max(0, math.min(max, s:GetVerticalScroll() - delta * 14)))
    end)
    -- garde le curseur visible pendant la frappe
    edit:SetScript("OnCursorChanged", function(_, _, y, _, h)
        y = -y
        local top, height = scroll:GetVerticalScroll(), scroll:GetHeight()
        if y < top then scroll:SetVerticalScroll(y)
        elseif y + h > top + height then scroll:SetVerticalScroll(y + h - height) end
    end)
    edit:SetScript("OnEscapePressed", function(s) s:ClearFocus() end)
    edit:SetScript("OnEditFocusGained", function()
        UI.notePh:Hide()
    end)
    edit:SetScript("OnEditFocusLost", function(s)
        UI.notePh:SetShown(s:GetText() == "")
    end)
    edit:SetScript("OnTextChanged", function(s, userInput)
        if userInput and state.selected then R:SetNote(state.selected, s:GetText()) end
    end)
    box:EnableMouse(true)
    box:SetScript("OnMouseDown", function() edit:SetFocus() end)
    self.edit = edit
    self.notePh = Text(box, F.s)
    self.notePh:SetPoint("TOPLEFT", 9, -7)
    self.notePh:SetText(L["Écris ce que tu penses de ce joueur..."])
end

StaticPopupDialogs["RATEME_DELETE"] = {
    text = "Oublier %s et sa fiche ?",   -- remplacé par sa traduction juste avant StaticPopup_Show
    button1 = YES,
    button2 = NO,
    OnAccept = function(self, data)
        data = data or self.data
        R:Delete(data)
        if state.selected == data then state.selected = nil end
        UI:Refresh()
    end,
    timeout = 0,
    whileDead = true,
    hideOnEscape = true,
}

---------------------------------------------------------------------------
-- Rafraîchissement
---------------------------------------------------------------------------
function UI:Refresh()
    if not self.frame or not self.frame:IsShown() then return end
    local page = self.currentPage
    if page == "stats" and self.RefreshStats then return self:RefreshStats()
    elseif page == "plates" then return
    elseif page == "options" and self.RefreshOptions then return self:RefreshOptions()
    elseif page == "trash" and self.RefreshTrash then return self:RefreshTrash() end
    state.list = R:BuildList(FILTERS[state.filter][1], state.search, SORTS[state.sort][1])
    local n = #state.list
    state.offset = math.max(0, math.min(state.offset, n - ROWS))

    for i, chip in ipairs(self.chips) do chip:SetOn(i == state.filter) end

    for i, row in ipairs(self.rows) do
        local key = state.list[state.offset + i]
        local p = key and R.db.players[key]
        if p then
            row.key = key
            local r, g, b = R:ClassColor(p.class)
            row.name:SetText(DisplayName(key))
            row.name:SetTextColor(r, g, b)
            row.class:SetClass(p.class)
            if IsNew(p) then
                row.newText:SetText(L["Nouveau"])
                row.new:SetWidth((row.newText:GetStringWidth() or 30) + 8)
                row.new:Show()
            else
                row.new:Hide()
            end

            local info = {}
            local flags = R:FlagsText(p)
            if flags ~= "" then info[#info + 1] = flags end
            local by = R:SharedReporters(p)
            if #by > 0 then info[#info + 1] = "|cffff5555" .. L["signalé par %s"]:format(table.concat(by, ", ")) .. "|r" end
            if p.note then info[#info + 1] = hex(C.text) .. p.note:gsub("\n", " ") .. "|r" end
            if p.level then info[#info + 1] = L["Niv %s"]:format(p.level) end
            if p.zone then info[#info + 1] = p.zone end
            row.info:SetText(table.concat(info, "  ·  "))

            local bad = R:IsFlagged(p)
            if (p.rating or 0) > 0 then
                row.badgeText:SetText(string.format("%.1f", p.rating) .. " |T" .. R.STAR .. ":11|t")
                row.badge:Show()
            else
                row.badge:Hide()
            end
            row.skull:ClearAllPoints()
            if row.badge:IsShown() then
                row.skull:SetPoint("RIGHT", row.badge, "LEFT", -2, 0)
            else
                row.skull:SetPoint("TOPRIGHT", row, "TOPRIGHT", -8, -4)
            end
            row.skull:SetShown(bad)
            row.ago:SetText(R:Ago(p.last))
            row:SetLights(i, key == state.selected, bad)
            row:Show()
        else
            row:Hide()
        end
    end

    self.syncBar = true
    self.bar:SetMinMaxValues(0, math.max(0, n - ROWS))
    self.bar:SetValue(state.offset)
    self.bar:SetActive(n > ROWS)
    self.syncBar = false

    local total, rated = 0, 0
    for _, p in pairs(R.db.players) do
        total = total + 1
        if R:HasNote(p) then rated = rated + 1 end
    end
    self.subtitle:SetText(L["%d joueurs  ·  %d notés"]:format(total, rated))
    if n == 0 then
        self.count:SetText(L["Aucun joueur ici"])
    else
        self.count:SetText(L["%d-%d sur %d"]:format(state.offset + 1, math.min(n, state.offset + ROWS), n))
    end

    self:RefreshDetail()
end

function UI:RebuildFlagGrid()
    if not self.flagBtns then return end
    local pw = self.flagPW
    for _, pill in ipairs(self.flagBtns) do pill:Hide() end
    for i, fl in ipairs(R.FLAGS) do
        local pill = self.flagBtns[i]
        if not pill then
            pill = Pill(self.flagBody, pw, 18, "")
            pill:SetScript("OnClick", function(s)
                R:SetFlag(state.selected, s.flag, not s.on)
                UI:RefreshDetail()
            end)
            self.flagBtns[i] = pill
        end
        local col, ln = (i - 1) % 4, math.floor((i - 1) / 4)
        pill:ClearAllPoints()
        pill:SetPoint("TOPLEFT", self.secFlags, "BOTTOMLEFT", col * (pw + 2), -9 - ln * 22)
        pill.flag = fl.key
        pill.color = R:FlagColor(fl)
        pill:SetText(R:FlagLabel(fl))   -- étiquettes perso affichées telles quelles
        pill:SetOn(false)
        pill:Show()
    end
end

function UI:RefreshDetail(force)
    local key = state.selected
    local p = key and R.db.players[key]
    self.body:SetShown(p ~= nil)
    self.empty:SetShown(p == nil)
    if not p then return end

    local r, g, b = R:ClassColor(p.class)
    self.dName:SetText(DisplayName(key))
    self.dName:SetTextColor(r, g, b)

    local sub = {}
    if p.level then sub[#sub + 1] = L["Niveau %s"]:format(p.level) end
    if p.race then sub[#sub + 1] = p.race end
    if p.class then sub[#sub + 1] = (LOCALIZED_CLASS_NAMES_MALE and LOCALIZED_CLASS_NAMES_MALE[p.class]) or p.class end
    if p.guild then sub[#sub + 1] = hex(C.green) .. "<" .. p.guild .. ">|r" end
    self.dSub:SetText(table.concat(sub, "  ·  "))

    local m = hex(C.muted)
    local lines = {}
    local ago = R:Ago(p.last)
    lines[#lines + 1] = m .. L["Vu"] .. " |r" .. (p.zone and L["%s  %sà|r  %s"]:format(ago, m, p.zone) or ago)
    lines[#lines + 1] = m .. L["1re rencontre"] .. " |r" .. date(L["%d/%m/%Y"], p.first)
    local since = R.Since60Text and R:Since60Text(p)
    if since then
        local l = since
        if IsNew(p) then l = hex(C.green) .. L["Nouveau"] .. "|r  " .. l end
        lines[#lines + 1] = l
    end
    local c = R:CountsText(p)
    lines[#lines + 1] = m .. L["Interactions"] .. " |r" .. (c ~= "" and c or L["aucune"])
    for _, l in ipairs(R:SharedLines(p)) do lines[#lines + 1] = m .. L["Avis de"] .. " |r" .. l end
    self.dInfo:SetText(table.concat(lines, "\n"))

    if (p.rating or 0) > 0 then
        self.avgNum:SetText(string.format("%.1f", p.rating))
        self.avgStars:SetText(R:Stars(p.rating, 11))
    else
        self.avgNum:SetText(m .. "-|r")
        self.avgStars:SetText(m .. L["pas noté"] .. "|r")
    end

    for _, row in ipairs(self.critRows) do
        local v = p.ratings and p.ratings[row.key] or 0
        for i, btn in ipairs(row.btns) do
            local on = i <= v
            btn.tex:SetDesaturated(not on)
            btn.tex:SetAlpha(on and 1 or 0.25)
        end
        row.val:SetText(v > 0 and (v .. "/5") or "")
    end

    local nLoot = p.loot and #p.loot or 0
    self.lootBtn:SetText(nLoot > 0 and L["Butin (%d)"]:format(nLoot) or (hex(C.muted) .. L["Butin (%d)"]:format(0) .. "|r"))
    local nGroups = p.groups and #p.groups or 0
    self.groupsBtn:SetText(nGroups > 0 and L["Groupes (%d)"]:format(nGroups) or (hex(C.muted) .. L["Groupes (%d)"]:format(0) .. "|r"))
    self.avoid:SetOn(p.avoid and true or false)
    for _, pill in ipairs(self.flagBtns) do
        pill:SetOn(p.flags and p.flags[pill.flag] or false)
    end

    if force or not self.edit:HasFocus() then
        self.edit:SetMaxLetters(math.max(500, R.Letters(p.note or "")))   -- deux fiches réunies : ne pas couper le commentaire
        self.edit:SetText(p.note or "")
    end
    self.notePh:SetShown((p.note or "") == "" and not self.edit:HasFocus())
end

function UI:Select(key)
    state.selected = key
    if self.edit then self.edit:ClearFocus() end
    self:Refresh()
    self:RefreshDetail(true)
end

function UI:ShowPage(id)
    self.currentPage = id
    for pid, page in pairs(self.pages) do page:SetShown(pid == id) end
    for _, tab in ipairs(self.tabs) do tab:SetSelected(tab.id == id) end
    if id == "players" then self:Refresh()
    elseif id == "stats" and self.RefreshStats then self:RefreshStats()
    elseif id == "plates" and self.RefreshPlatesPage then self:RefreshPlatesPage()
    elseif id == "options" and self.RefreshOptions then self:RefreshOptions()
    elseif id == "trash" and self.RefreshTrash then self:RefreshTrash() end
end

function UI:Open(key)
    self:Create()
    self.frame:Show()
    self:ShowPage("players")
    if key then self:Select(key) end
end

function UI:Toggle()
    self:Create()
    self.frame:SetShown(not self.frame:IsShown())
end

---------------------------------------------------------------------------
-- Fenêtre « Partager » : export / import
---------------------------------------------------------------------------
local share = { mode = "export", onlyFlagged = false, code = "" }

-- Petite fenêtre réutilisable : même cadre que la principale, sans rond, titre à gauche (contenu à partir de -32)
function UI:MakeDialog(name, w, h, titleText)
    local d = CreateFrame("Frame", name, UIParent)
    d:SetSize(w, h)
    d:SetPoint("CENTER")
    d:SetFrameStrata("DIALOG")
    d:SetToplevel(true)
    d:SetMovable(true)
    d:EnableMouse(true)
    d:SetClampedToScreen(true)
    d:Hide()
    tinsert(UISpecialFrames, name)
    d.title = Shell(d, titleText)
    return d
end
UI.Skin, UI.Tex, UI.Text, UI.Button, UI.Pill, UI.Check, UI.Section = Skin, Tex, Text, Button, Pill, Check, Section
UI.F, UI.C, UI.hex = F, C, hex

---------------------------------------------------------------------------
-- Fenêtre « Ajouter un joueur »
---------------------------------------------------------------------------
function UI:CreateAdd()
    if self.addDlg then return end
    local d = self:MakeDialog("RateMeAddFrame", 380, 148, L["Ajouter un joueur"])
    d:SetScale(R.db.settings.scale or 1)
    self.addDlg = d

    local help = Text(d, F.s)
    help:SetPoint("TOPLEFT", 16, -34)
    help:SetWidth(348)
    help:SetText(L["Nom du personnage tel qu'il s'affiche en jeu."])

    local box = Kit.Edit(d, 240, 22)
    box:SetPoint("TOPLEFT", 16, -54)
    box:SetMaxLetters(40)
    local ph = Text(box, F.s)
    ph:SetPoint("LEFT", 8, 0)
    ph:SetText(L["ex : Jaina Portvaillant  ou  Thrall"])
    box:SetScript("OnTextChanged", function(s) ph:SetShown(s:GetText() == "") end)
    box:SetScript("OnEscapePressed", function() d:Hide() end)
    d.box = box

    local ok = Button(d, 100, 22, L["Ajouter"], "accent")
    ok:SetPoint("LEFT", box, "RIGHT", 8, 0)
    d.ok = ok

    d.msg = Text(d, F.s)
    d.msg:SetPoint("TOPLEFT", box, "BOTTOMLEFT", 0, -8)
    d.msg:SetWidth(348)

    local tip = Text(d, F.s)
    tip:SetPoint("BOTTOMLEFT", 16, 14)
    tip:SetWidth(348)
    tip:SetText(L["Astuce : clic droit ou %sCtrl + clic|r sur un pseudo dans le chat."]:format(hex(C.text)))

    local function Submit()
        local key, err = R:AddByName(box:GetText())
        if not key then
            d.msg:SetText(hex(C.red) .. err .. "|r")
            return
        end
        box:SetText("")
        box:ClearFocus()
        d:Hide()
        UI:Open(key)
    end
    ok:SetScript("OnClick", Submit)
    box:SetScript("OnEnterPressed", Submit)
end

-- La clé telle qu'on la taperait : « Prénom Nom », et sans mon propre royaume
local function EditName(key)
    if R:NoRealms() then return R.ShortName(key) end
    return key:match("^(.-)%-" .. R:MyRealm():gsub("%p", "%%%0") .. "$") or key
end

-- Ouvre la fenêtre d'ajout (pré-remplie avec ta cible si c'est un joueur)
function UI:OpenAdd()
    self:CreateAdd()
    local d = self.addDlg
    local key = R:UnitKey("target")
    d.box:SetText(key and EditName(key) or "")
    d.msg:SetText("")
    d:Show()
    d.box:SetFocus()
    d.box:HighlightText()
end

---------------------------------------------------------------------------
-- Fenêtre « Corriger le nom » (à nous : les StaticPopup sont partagées avec le jeu)
---------------------------------------------------------------------------
function UI:CreateRename()
    if self.renameDlg then return end
    local d = self:MakeDialog("RateMeRenameFrame", 380, 124, L["Corriger le nom"])
    self.renameDlg = d

    d.who = Text(d, F.n)
    d.who:SetPoint("TOPLEFT", 16, -34)
    d.who:SetWidth(348)
    d.who:SetWordWrap(false)

    local box = Kit.Edit(d, 348, 22)
    box:SetPoint("TOPLEFT", 16, -54)
    box:SetMaxLetters(80)
    d.box = box

    d.msg = Text(d, F.s)
    d.msg:SetPoint("TOPLEFT", box, "BOTTOMLEFT", 0, -8)
    d.msg:SetWidth(348)
    d.msg:SetSpacing(3)

    local ok = Button(d, 100, 22, L["Valider"], "accent")
    ok:SetPoint("BOTTOMRIGHT", -16, 14)
    local cancel = Button(d, 100, 22, L["Annuler"])
    cancel:SetPoint("RIGHT", ok, "LEFT", -8, 0)
    cancel:SetScript("OnClick", function() d:Hide() end)
    d.ok, d.cancel = ok, cancel

    -- text = message ; to = clé à réunir si l'on confirme (sinon nil). Vaut pour le nom tapé à cet instant.
    function d:Say(text, to)
        self.msg:SetText(text)
        self.mergeTo, self.saidFor = to, box:GetText()
        ok:SetText(to and L["Réunir"] or L["Valider"])
        self:SetHeight(124 + (text ~= "" and math.ceil(self.msg:GetStringHeight() or 0) + 6 or 0))
    end

    local function Submit(fromKey)
        local text = box:GetText()
        if text == d.initial then d:Hide() return end                -- rien changé
        local what, to = R:CheckRename(d.key, text)
        if not what then return d:Say(hex(C.red) .. to .. "|r") end
        if what == "merge" then
            -- la fusion ne s'annule pas : il faut un clic sur « Réunir », Entrée ne suffit pas
            if fromKey or d.mergeTo ~= to then
                local src, dst = R.db.players[d.key], R.db.players[to]
                local s = L["%s a déjà une fiche. Réunir les deux ?\nCommentaires, étiquettes, groupes et butin (les plus récents) s'ajoutent. Ça ne s'annule pas."]:format(R:ColorName(to))
                local rating, authors = R:MergeLosses(dst, src)
                if rating then
                    s = s .. "\n" .. hex(C.red) .. L["Deux notes : %s reste (fiche existante), %s est perdue."]:format(dst.rating, rating) .. "|r"
                end
                if authors then
                    s = s .. "\n" .. hex(C.red) .. L["Deux avis de %s : seul le plus récent reste."]:format(table.concat(authors, ", ")) .. "|r"
                end
                return d:Say(s, to)
            end
        end
        d:Hide()
        if what ~= "same" then R:Rename(d.key, to, what == "merge") end
    end
    ok:SetScript("OnClick", function() Submit(false) end)
    box:SetScript("OnEnterPressed", function() Submit(true) end)
    box:SetScript("OnEscapePressed", function() d:Hide() end)
    box:SetScript("OnTextChanged", function(s)
        if d.saidFor and s:GetText() ~= d.saidFor then d:Say("") end     -- autre nom : la question ne vaut plus
    end)
    d:SetScript("OnHide", function() box:ClearFocus() end)
end

function UI:OpenRename(key)
    if not R.db.players[key] then return end
    self:CreateRename()
    local d = self.renameDlg
    d:SetScale(R.db.settings.scale or 1)
    d.key, d.initial = key, EditName(key)
    d.who:SetText(hex(C.muted) .. L["Fiche :"] .. "|r " .. R:ColorName(key, "ffffff"))
    d.box:SetText(d.initial)
    d:Say("")
    d:Show()
    d.box:SetFocus()
    d.box:HighlightText()
end

-- Appelé par R:Rename : tout ce qui montrait l'ancien nom suit
function UI:OnRenamed(from, to)
    local loot = self.lootDlg
    if loot and loot:IsShown() and (loot.key == from or loot.key == to) then self:OpenLoot(to) end
    if state.selected ~= from and state.selected ~= to then return self:Refresh() end
    state.selected = to
    if self.frame then self:Select(to) end
end

function UI:CreateShare()
    if self.share then return end
    local d = self:MakeDialog("RateMeShareFrame", 480, 412, L["Partager avec tes amis"])
    self.share = d

    -- onglets
    local tabExport = Pill(d, 100, 20, L["Exporter"])
    tabExport:SetPoint("TOPLEFT", 12, -32)
    local tabImport = Pill(d, 100, 20, L["Importer"])
    tabImport:SetPoint("LEFT", tabExport, "RIGHT", 6, 0)
    tabExport:SetScript("OnClick", function() UI:OpenShare("export") end)
    tabImport:SetScript("OnClick", function() UI:OpenShare("import") end)
    d.tabExport, d.tabImport = tabExport, tabImport

    d.help = Text(d, F.s)
    d.help:SetPoint("TOPLEFT", tabExport, "BOTTOMLEFT", 4, -8)
    d.help:SetWidth(448)
    d.help:SetSpacing(3)

    -- options d'export
    local optAll = Pill(d, 150, 18, L["Toutes mes notes"])
    optAll:SetPoint("TOPLEFT", d.help, "BOTTOMLEFT", 0, -10)
    local optBad = Pill(d, 150, 18, L["Seulement les signalés"], C.red)
    optBad:SetPoint("LEFT", optAll, "RIGHT", 6, 0)
    optAll:SetScript("OnClick", function() share.onlyFlagged = false; UI:RefreshShare() end)
    optBad:SetScript("OnClick", function() share.onlyFlagged = true; UI:RefreshShare() end)
    d.optAll, d.optBad = optAll, optBad

    -- zone de texte
    local box = Well(d)
    box:SetPoint("TOPLEFT", optAll, "BOTTOMLEFT", 0, -10)
    box:SetPoint("BOTTOMRIGHT", -16, 46)
    local scroll = CreateFrame("ScrollFrame", nil, box)
    scroll:SetPoint("TOPLEFT", 8, -6)
    scroll:SetPoint("BOTTOMRIGHT", -8, 6)
    local edit = CreateFrame("EditBox", nil, scroll)
    edit:SetMultiLine(true)
    edit:SetAutoFocus(false)
    edit:SetFontObject(F.s)
    edit:SetJustifyH("LEFT")
    edit:SetMaxLetters(0)
    edit:SetWidth(430)
    scroll:SetScrollChild(edit)
    scroll:SetScript("OnSizeChanged", function(_, w) edit:SetWidth(w) end)
    scroll:EnableMouseWheel(true)
    scroll:SetScript("OnMouseWheel", function(s, delta)
        local max = math.max(0, edit:GetHeight() - s:GetHeight())
        s:SetVerticalScroll(math.max(0, math.min(max, s:GetVerticalScroll() - delta * 20)))
    end)
    edit:SetScript("OnEscapePressed", function(s) s:ClearFocus() end)
    edit:SetScript("OnTextChanged", function(s, userInput)
        -- en export, la zone est en lecture seule
        if userInput and share.mode == "export" then
            s:SetText(share.code)
            s:HighlightText()
        end
    end)
    edit:SetScript("OnEditFocusGained", function(s)
        if share.mode == "export" then s:HighlightText() end
    end)
    box:EnableMouse(true)
    box:SetScript("OnMouseDown", function() edit:SetFocus() end)
    d.box, d.edit = box, edit

    -- bas de fenêtre
    d.status = Text(d, F.s)
    d.status:SetPoint("BOTTOMLEFT", 16, 20)
    d.status:SetWidth(300)

    local action = Button(d, 140, 22, "", "accent")
    action:SetPoint("BOTTOMRIGHT", -16, 14)
    action:SetScript("OnClick", function()
        if share.mode == "export" then
            edit:SetFocus()
            edit:HighlightText()
            d.status:SetText(hex(C.green) .. L["Sélectionné ! Fais Ctrl+C puis colle-le à tes amis."] .. "|r")
        else
            local n, newOrErr, author = R:Import(edit:GetText())
            if n then
                d.status:SetText(L["%sAvis de %s importés : %d joueurs (%d nouveaux)|r"]:format(
                    hex(C.green), author, n, newOrErr))
                edit:SetText("")
                UI:Refresh()
            else
                d.status:SetText(hex(C.red) .. newOrErr .. "|r")
            end
        end
    end)
    d.action = action
end

function UI:RefreshShare()
    local d = self.share
    d.tabExport:SetOn(share.mode == "export")
    d.tabImport:SetOn(share.mode == "import")
    local export = share.mode == "export"
    d.optAll:SetShown(export)
    d.optBad:SetShown(export)
    d.optAll:SetOn(not share.onlyFlagged)
    d.optBad:SetOn(share.onlyFlagged)
    d.box:ClearAllPoints()
    d.box:SetPoint("TOPLEFT", export and d.optAll or d.help, "BOTTOMLEFT", 0, -10)
    d.box:SetPoint("BOTTOMRIGHT", -16, 46)

    if export then
        d.help:SetText(L["Ce code contient |cffffffffuniquement tes avis|r (notes, étiquettes, commentaires).\nEnvoie-le à tes amis (Discord...) : ils l'importent avec RateMe > Partager > Importer."])
        local code, n = R:Export(share.onlyFlagged)
        share.code = code or ""
        d.edit:SetText(share.code)
        d.action:SetText(L["Tout sélectionner"])
        if n == 0 then
            d.status:SetText(hex(C.muted) .. L["Rien à exporter : note ou signale d'abord des joueurs."] .. "|r")
        else
            d.status:SetText(L["%s%d joueurs  ·  %d caractères|r"]:format(hex(C.muted), n, #share.code))
        end
    else
        d.help:SetText(L["Colle ici le code |cffffffffRM1:...|r d'un ami (Ctrl+V), puis clique sur Importer.\nSes avis s'affichent à côté des tiens, sans jamais les remplacer. Réimporter le met à jour."])
        d.edit:SetText("")
        d.action:SetText(L["Importer"])
        local friends = {}
        for author, info in pairs(R.db.friends or {}) do
            friends[#friends + 1] = R:ColorName(author) .. hex(C.muted) .. " (" .. info.count .. ")"
        end
        table.sort(friends)
        d.status:SetText(#friends > 0 and (hex(C.muted) .. L["Déjà importés : %s"]:format(table.concat(friends, ", ")) .. "|r") or "")
    end
end

---------------------------------------------------------------------------
-- Historique du butin d'un joueur
---------------------------------------------------------------------------
local LOOT_ROWS = 14
function UI:CreateLoot()
    if self.lootDlg then return end
    local d = self:MakeDialog("RateMeLootFrame", 460, 34 + LOOT_ROWS * 22 + 12, L["Butin"])
    d.rows = {}
    for i = 1, LOOT_ROWS do
        local row = CreateFrame("Button", nil, d)
        row:SetSize(440, 22)
        row:SetPoint("TOPLEFT", 10, -31 - (i - 1) * 22)
        Kit.Row(row)
        row:SetLights(i)
        row.text = Text(row, F.s)
        row.text:SetPoint("LEFT", 8, 0)
        row.text:SetWidth(300)
        row.text:SetWordWrap(false)
        row.zone = Text(row, F.s)
        row.zone:SetPoint("RIGHT", -8, 0)
        row.zone:SetJustifyH("RIGHT")
        row.zone:SetWidth(110)
        row.zone:SetWordWrap(false)
        row:HookScript("OnEnter", function(r)
            if r.item then
                GameTooltip:SetOwner(r, "ANCHOR_RIGHT")
                GameTooltip:SetHyperlink(r.item)
                GameTooltip:Show()
            end
        end)
        row:HookScript("OnLeave", function() GameTooltip:Hide() end)
        -- clic = lien de l'objet dans le chat (Maj+clic comme d'habitude)
        row:SetScript("OnClick", function(r) if r.item and IsModifiedClick("CHATLINK") then ChatEdit_InsertLink(r.item) end end)
        d.rows[i] = row
    end
    d.empty = Text(d, F.s)
    d.empty:SetPoint("CENTER", 0, -10)
    d.empty:SetText(L["Aucun butin enregistré pour ce joueur.\n(seuls les objets verts et + en groupe sont notés)"])
    d.empty:SetJustifyH("CENTER")
    self.lootDlg = d
end

function UI:OpenLoot(key)
    self:CreateLoot()
    local d = self.lootDlg
    local p = R.db.players[key]
    local loot = p and p.loot or {}
    d.key = key
    d.title:SetText(L["Butin de %s"]:format(R:ColorName(key)))
    for i, row in ipairs(d.rows) do
        local e = loot[i]
        if e then
            row.item = e.item
            row.text:SetText(ns.Loot:EntryText(e))
            row.zone:SetText(e.zone or "")
            row:Show()
        else
            row.item = nil
            row:Hide()
        end
    end
    d.empty:SetShown(#loot == 0)
    d:SetHeight(34 + math.max(4, math.min(LOOT_ROWS, #loot)) * 22 + 12)   -- juste la place du contenu
    d:Show()
end

function UI:OpenShare(mode)
    self:CreateShare()
    share.mode = mode or "export"
    self.share:Show()
    self:RefreshShare()
    if share.mode == "import" then self.share.edit:SetFocus() end
end
