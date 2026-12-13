-- RateMe : interface au design "flat" sombre, sans templates Blizzard
local ADDON, ns = ...
local L = ns.L
local R = ns.R
local UI = {}
ns.UI = UI

local LOGO = "Interface\\AddOns\\RateMe\\Logo"
UI.LOGO = LOGO
UI.LOGO_ROUND = LOGO .. "Round"   -- LogoRound.tga : version ronde, pour le bouton minimap
local SKULL = "Interface\\TargetingFrame\\UI-RaidTargetingIcon_8"

local W, H = 780, 660
local PAD = 16
local LIST_W = 420
local ROW_H, ROWS = 34, 14
local DETAIL_W = W - PAD * 3 - LIST_W

---------------------------------------------------------------------------
-- Palette & polices
---------------------------------------------------------------------------
-- Thèmes : mêmes clés partout. Le thème choisi est recopié DANS la table C au chargement
-- (C garde son identité : tous les fichiers qui la référencent voient les nouvelles couleurs).
local THEMES = {
    { id = "violet", name = "Nuit violette", font = "arialn",
        bg = { 0.067, 0.071, 0.094, 0.97 }, header = { 0.095, 0.100, 0.135, 1 }, panel = { 0.105, 0.112, 0.150, 1 },
        row = { 0.130, 0.138, 0.182, 1 }, rowBad = { 0.20, 0.10, 0.12, 1 }, input = { 0.060, 0.064, 0.086, 1 },
        btn = { 0.160, 0.168, 0.220, 1 }, border = { 0.200, 0.210, 0.275, 1 }, accent = { 0.545, 0.424, 1.000 },
        gold = { 1.000, 0.824, 0.353 }, text = { 0.910, 0.915, 0.950 }, muted = { 0.560, 0.580, 0.660 },
        red = { 1.000, 0.330, 0.330 }, green = { 0.300, 0.850, 0.540 } },
    { id = "midnight", name = "Minuit", font = "arialn",
        bg = { 0.05, 0.07, 0.11, 0.97 }, header = { 0.07, 0.10, 0.16, 1 }, panel = { 0.08, 0.11, 0.17, 1 },
        row = { 0.10, 0.14, 0.21, 1 }, rowBad = { 0.22, 0.09, 0.11, 1 }, input = { 0.04, 0.06, 0.09, 1 },
        btn = { 0.12, 0.17, 0.26, 1 }, border = { 0.16, 0.23, 0.34, 1 }, accent = { 0.20, 0.75, 1.00 },
        gold = { 1.00, 0.82, 0.35 }, text = { 0.90, 0.94, 0.98 }, muted = { 0.52, 0.62, 0.74 },
        red = { 1.00, 0.35, 0.38 }, green = { 0.30, 0.88, 0.62 } },
    { id = "ember", name = "Braise", font = "arialn",
        bg = { 0.08, 0.06, 0.05, 0.97 }, header = { 0.12, 0.08, 0.06, 1 }, panel = { 0.13, 0.09, 0.07, 1 },
        row = { 0.17, 0.12, 0.09, 1 }, rowBad = { 0.26, 0.08, 0.07, 1 }, input = { 0.06, 0.04, 0.03, 1 },
        btn = { 0.21, 0.14, 0.10, 1 }, border = { 0.30, 0.20, 0.14, 1 }, accent = { 1.00, 0.45, 0.15 },
        gold = { 1.00, 0.80, 0.30 }, text = { 0.97, 0.92, 0.88 }, muted = { 0.68, 0.58, 0.50 },
        red = { 1.00, 0.30, 0.30 }, green = { 0.45, 0.85, 0.40 } },
    { id = "emerald", name = "Émeraude", font = "arialn",
        bg = { 0.04, 0.08, 0.07, 0.97 }, header = { 0.06, 0.11, 0.09, 1 }, panel = { 0.07, 0.13, 0.11, 1 },
        row = { 0.09, 0.17, 0.14, 1 }, rowBad = { 0.24, 0.09, 0.10, 1 }, input = { 0.03, 0.06, 0.05, 1 },
        btn = { 0.11, 0.21, 0.17, 1 }, border = { 0.15, 0.29, 0.23, 1 }, accent = { 0.20, 0.90, 0.60 },
        gold = { 1.00, 0.85, 0.40 }, text = { 0.90, 0.97, 0.94 }, muted = { 0.52, 0.68, 0.61 },
        red = { 1.00, 0.35, 0.35 }, green = { 0.35, 0.95, 0.55 } },
    { id = "neon", name = "Néon", font = "arialn",
        bg = { 0.02, 0.02, 0.04, 0.97 }, header = { 0.05, 0.03, 0.08, 1 }, panel = { 0.05, 0.04, 0.09, 1 },
        row = { 0.08, 0.06, 0.13, 1 }, rowBad = { 0.25, 0.04, 0.12, 1 }, input = { 0.02, 0.02, 0.03, 1 },
        btn = { 0.10, 0.07, 0.16, 1 }, border = { 0.35, 0.10, 0.45, 1 }, accent = { 1.00, 0.20, 0.80 },
        gold = { 0.20, 1.00, 0.95 }, text = { 0.95, 0.95, 1.00 }, muted = { 0.55, 0.50, 0.70 },
        red = { 1.00, 0.25, 0.40 }, green = { 0.30, 1.00, 0.60 } },
    { id = "classic", name = "Classique", font = "friz",
        bg = { 0.12, 0.09, 0.06, 0.97 }, header = { 0.20, 0.14, 0.08, 1 }, panel = { 0.16, 0.12, 0.08, 1 },
        row = { 0.22, 0.16, 0.10, 1 }, rowBad = { 0.32, 0.10, 0.08, 1 }, input = { 0.08, 0.06, 0.04, 1 },
        btn = { 0.28, 0.20, 0.12, 1 }, border = { 0.55, 0.42, 0.20, 1 }, accent = { 1.00, 0.82, 0.00 },
        gold = { 1.00, 0.82, 0.00 }, text = { 0.98, 0.92, 0.78 }, muted = { 0.72, 0.62, 0.46 },
        red = { 1.00, 0.30, 0.25 }, green = { 0.40, 0.90, 0.30 } },
    { id = "light", name = "Clair", font = "arialn", noShadow = true,
        bg = { 0.95, 0.95, 0.97, 0.98 }, header = { 0.89, 0.89, 0.93, 1 }, panel = { 1.00, 1.00, 1.00, 1 },
        row = { 0.94, 0.94, 0.97, 1 }, rowBad = { 1.00, 0.88, 0.88, 1 }, input = { 0.97, 0.97, 0.99, 1 },
        btn = { 0.90, 0.90, 0.94, 1 }, border = { 0.80, 0.80, 0.86, 1 }, accent = { 0.42, 0.30, 0.90 },
        gold = { 0.80, 0.52, 0.00 }, text = { 0.12, 0.12, 0.16 }, muted = { 0.42, 0.43, 0.50 },
        red = { 0.85, 0.15, 0.15 }, green = { 0.10, 0.60, 0.30 } },
}
UI.THEMES = THEMES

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

local C = {}
local function CopyTheme(theme)
    for k, v in pairs(theme) do
        if type(v) == "table" then C[k] = { v[1], v[2], v[3], v[4] } end
    end
    C.noShadow = theme.noShadow
end
CopyTheme(THEMES[1])

local F = {}
local FONT_SPECS = {   -- nom, taille, couleur (clé de C)
    title = { "RateMeFontTitle", 20, "text" }, big = { "RateMeFontBig", 17, "text" },
    n = { "RateMeFontNormal", 13, "text" }, s = { "RateMeFontSmall", 11, "muted" },
    sec = { "RateMeFontSection", 10, "accent" },
}
for k, spec in pairs(FONT_SPECS) do F[k] = CreateFont(spec[1]) end

-- Met à jour les polices (en direct : tous les textes qui les utilisent suivent)
function UI:ApplyFont(fontId)
    local font = FindById(FONTS, fontId)
    for k, spec in pairs(FONT_SPECS) do
        local f = F[k]
        f:SetFont(font.path, math.floor(spec[2] * font.scale + 0.5), "")
        f:SetTextColor(unpack(C[spec[3]]))
        if C.noShadow then
            f:SetShadowOffset(0, 0)
        else
            f:SetShadowOffset(1, -1)
            f:SetShadowColor(0, 0, 0, 0.7)
        end
    end
end

-- Appelé par Core au chargement des données (avant toute création de fenêtre)
function UI:ApplyTheme(themeId, fontId)
    local theme = FindById(THEMES, themeId)
    CopyTheme(theme)
    self:ApplyFont((fontId and fontId ~= "auto") and fontId or theme.font)
end
UI:ApplyFont("arialn")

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

-- fond + bordure 1px
local function Skin(f, bg, border)
    f.bg = Tex(f, "BACKGROUND", unpack(bg))
    f.bg:SetAllPoints()
    local edges = {}
    local spec = {
        { "TOPLEFT", "TOPRIGHT", false }, { "BOTTOMLEFT", "BOTTOMRIGHT", false },
        { "TOPLEFT", "BOTTOMLEFT", true }, { "TOPRIGHT", "BOTTOMRIGHT", true },
    }
    for i, s in ipairs(spec) do
        local e = f:CreateTexture(nil, "BORDER")
        e:SetPoint(s[1]); e:SetPoint(s[2])
        if s[3] then e:SetWidth(1) else e:SetHeight(1) end
        edges[i] = e
    end
    f.SetBorderColor = function(self, r, g, b, a)
        for _, e in ipairs(edges) do e:SetColorTexture(r, g, b, a or 1) end
    end
    f:SetBorderColor(unpack(border or C.border))
end

local function Button(parent, w, h, label, style)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(w, h)
    Skin(b, C.btn, C.border)
    local fs = Text(b, F.n)
    fs:SetPoint("CENTER")
    fs:SetJustifyH("CENTER")
    b:SetFontString(fs)
    b:SetText(label or "")
    local hl = Tex(b, "HIGHLIGHT", 1, 1, 1, 0.07)
    hl:SetAllPoints()
    if style == "accent" then
        b.bg:SetColorTexture(C.accent[1], C.accent[2], C.accent[3], 0.25)
        b:SetBorderColor(unpack(C.accent))
    elseif style == "danger" then
        b.bg:SetColorTexture(C.red[1], C.red[2], C.red[3], 0.10)
        b:SetBorderColor(C.red[1], C.red[2], C.red[3], 0.6)
        fs:SetTextColor(unpack(C.red))
    end
    return b
end

-- bouton « pilule » on/off
local function Pill(parent, w, h, label, color)
    local b = Button(parent, w, h, label)
    local fs = b:GetFontString()
    fs:SetFontObject(F.s)
    b.color = color
    b.SetOn = function(self, on)
        self.on = on
        local col = self.color
        if on then
            self.bg:SetColorTexture(col[1], col[2], col[3], 0.9)
            self:SetBorderColor(col[1], col[2], col[3], 1)
            fs:SetTextColor(0.06, 0.06, 0.09)
        else
            self.bg:SetColorTexture(unpack(C.btn))
            self:SetBorderColor(unpack(C.border))
            fs:SetTextColor(unpack(C.muted))
        end
    end
    b:SetOn(false)
    return b
end

local function Section(parent, label)
    local fs = Text(parent, F.sec)
    fs:SetText(label:upper())
    return fs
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
    Skin(f, C.bg, { 0, 0, 0, 1 })
    -- ombre portée douce
    local shadow = Tex(f, "BACKGROUND", 0, 0, 0, 0.45)
    shadow:SetDrawLayer("BACKGROUND", -8)
    shadow:SetPoint("TOPLEFT", -6, 6)
    shadow:SetPoint("BOTTOMRIGHT", 6, -6)
    self.frame = f

    -- En-tête ------------------------------------------------------------
    local header = CreateFrame("Frame", nil, f)
    header:SetPoint("TOPLEFT", 1, -1)
    header:SetPoint("TOPRIGHT", -1, -1)
    header:SetHeight(50)
    Tex(header, "BACKGROUND", unpack(C.header)):SetAllPoints()
    local line = Tex(header, "ARTWORK", unpack(C.accent))
    line:SetPoint("BOTTOMLEFT"); line:SetPoint("BOTTOMRIGHT"); line:SetHeight(2)
    header:EnableMouse(true)
    header:RegisterForDrag("LeftButton")
    header:SetScript("OnDragStart", function() f:StartMoving() end)
    header:SetScript("OnDragStop", function() f:StopMovingOrSizing() end)

    local logo = header:CreateTexture(nil, "ARTWORK")
    logo:SetTexture(LOGO)
    logo:SetSize(32, 32)
    logo:SetPoint("LEFT", PAD - 2, 0)

    local title = Text(header, F.title)
    title:SetPoint("TOPLEFT", logo, "TOPRIGHT", 10, 0)
    title:SetText("Rate" .. hex(C.gold) .. "Me|r")
    self.subtitle = Text(header, F.s)
    self.subtitle:SetPoint("BOTTOMLEFT", logo, "BOTTOMRIGHT", 10, 1)

    local close = CreateFrame("Button", nil, header)
    close:SetSize(30, 30)
    close:SetPoint("RIGHT", -10, 0)
    local cx = Text(close, F.big)
    cx:SetPoint("CENTER")
    cx:SetText("X")
    cx:SetTextColor(unpack(C.muted))
    close:SetScript("OnEnter", function() cx:SetTextColor(unpack(C.red)) end)
    close:SetScript("OnLeave", function() cx:SetTextColor(unpack(C.muted)) end)
    close:SetScript("OnClick", function() f:Hide() end)

    local share = Button(header, 110, 26, L["Partager"], "accent")
    share:SetPoint("RIGHT", close, "LEFT", -8, 0)
    share:SetScript("OnClick", function() UI:OpenShare("export") end)

    -- Onglets + pages ----------------------------------------------------------
    self.pages, self.tabs = {}, {}
    local function NewPage(id)
        local page = CreateFrame("Frame", nil, f)
        page:SetPoint("TOPLEFT", 0, -52)
        page:SetPoint("BOTTOMRIGHT")
        page:Hide()
        self.pages[id] = page
        return page
    end
    local TABS = { { "players", "Joueurs" }, { "stats", "Stats" }, { "plates", "Nameplates" },
        { "options", "Options" }, { "trash", "Corbeille" } }
    for i, t in ipairs(TABS) do
        local tab = Pill(header, 74, 24, L[t[2]], C.accent)
        tab:SetPoint("LEFT", header, "CENTER", -190 + (i - 1) * 78, 0)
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
    local search = CreateFrame("EditBox", nil, pg)
    search:SetSize(LIST_W - 128 - 36, 28)
    search:SetPoint("TOPLEFT", PAD, -64)
    Skin(search, C.input, C.border)
    search:SetFontObject(F.n)
    search:SetTextInsets(26, 8, 0, 0)
    search:SetAutoFocus(false)
    local icon = search:CreateTexture(nil, "OVERLAY")
    icon:SetTexture("Interface\\Common\\UI-Searchbox-Icon")
    icon:SetSize(14, 14)
    icon:SetPoint("LEFT", 7, -1)
    icon:SetVertexColor(unpack(C.muted))
    local ph = Text(search, F.s)
    ph:SetPoint("LEFT", 26, 0)
    ph:SetText(L["Rechercher un nom, une guilde, une note..."])
    search:SetScript("OnTextChanged", function(s)
        state.search = s:GetText()
        ph:SetShown(state.search == "")
        state.offset = 0
        UI:Refresh()
    end)
    search:SetScript("OnEditFocusGained", function(s) s:SetBorderColor(unpack(C.accent)) end)
    search:SetScript("OnEditFocusLost", function(s) s:SetBorderColor(unpack(C.border)) end)
    search:SetScript("OnEscapePressed", function(s) s:ClearFocus() end)
    search:SetScript("OnEnterPressed", function(s) s:ClearFocus() end)

    local sortBtn = Button(pg, 120, 28, "")
    sortBtn:SetPoint("LEFT", search, "RIGHT", 8, 0)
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
    local addBtn = Button(pg, 28, 28, "+", "accent")
    addBtn:SetPoint("LEFT", sortBtn, "RIGHT", 8, 0)
    addBtn:GetFontString():SetFontObject(F.big)
    addBtn:SetScript("OnClick", function() UI:OpenAdd() end)
    addBtn:SetScript("OnEnter", function(b)
        GameTooltip:SetOwner(b, "ANCHOR_RIGHT")
        GameTooltip:AddLine(L["Ajouter un joueur"])
        GameTooltip:AddLine(L["par son nom, ou clic droit / Ctrl+clic sur son pseudo dans le chat"], 1, 1, 1, true)
        GameTooltip:Show()
    end)
    addBtn:SetScript("OnLeave", function() GameTooltip:Hide() end)
    self.addBtn = addBtn

    -- Filtres en « chips »
    self.chips = {}
    local chipW = (LIST_W - (#FILTERS - 1) * 6) / #FILTERS
    for i, flt in ipairs(FILTERS) do
        local chip = Pill(pg, chipW, 22, L[flt[2]], C.accent)
        chip:SetPoint("TOPLEFT", PAD + (i - 1) * (chipW + 6), -100)
        chip:SetScript("OnClick", function()
            state.filter = i
            state.offset = 0
            UI:Refresh()
        end)
        self.chips[i] = chip
    end

    -- Liste ------------------------------------------------------------------
    local list = CreateFrame("Frame", nil, pg)
    list:SetPoint("TOPLEFT", PAD, -132)
    list:SetSize(LIST_W, ROWS * ROW_H + 8)
    Skin(list, C.panel, C.border)
    list:EnableMouseWheel(true)
    list:SetScript("OnMouseWheel", function(_, delta)
        state.offset = state.offset - delta * 3
        UI:Refresh()
    end)

    -- petite barre de défilement (indicateur)
    self.track = Tex(list, "ARTWORK", 1, 1, 1, 0.05)
    self.track:SetPoint("TOPRIGHT", -3, -4)
    self.track:SetPoint("BOTTOMRIGHT", -3, 4)
    self.track:SetWidth(3)
    self.thumb = Tex(list, "OVERLAY", unpack(C.accent))
    self.thumb:SetWidth(3)

    self.rows = {}
    for i = 1, ROWS do
        local row = CreateFrame("Button", nil, list)
        row:SetSize(LIST_W - 16, ROW_H - 3)
        row:SetPoint("TOPLEFT", 4, -4 - (i - 1) * ROW_H)
        row.bg = Tex(row, "BACKGROUND", unpack(C.row))
        row.bg:SetAllPoints()
        Tex(row, "HIGHLIGHT", 1, 1, 1, 0.05):SetAllPoints()
        row.sel = Tex(row, "BORDER", C.accent[1], C.accent[2], C.accent[3], 0.22)
        row.sel:SetAllPoints()
        row.bar = Tex(row, "ARTWORK", 1, 1, 1, 1)
        row.bar:SetPoint("TOPLEFT"); row.bar:SetPoint("BOTTOMLEFT"); row.bar:SetWidth(3)

        row.name = Text(row, F.n)
        row.name:SetPoint("TOPLEFT", 12, -4)
        -- badge « Nouveau » (niveau max atteint récemment), collé au nom
        row.new = CreateFrame("Frame", nil, row)
        row.new:SetSize(40, 14)
        row.new:SetPoint("LEFT", row.name, "RIGHT", 6, 0)
        Tex(row.new, "BACKGROUND", C.green[1], C.green[2], C.green[3], 0.18):SetAllPoints()
        row.newText = Text(row.new, F.s)
        row.newText:SetPoint("CENTER")
        row.newText:SetTextColor(unpack(C.green))
        row.info = Text(row, F.s)
        row.info:SetPoint("BOTTOMLEFT", 12, 4)
        row.info:SetWidth(LIST_W - 130)
        row.info:SetWordWrap(false)

        row.badge = CreateFrame("Frame", nil, row)
        row.badge:SetSize(36, 16)
        row.badge:SetPoint("TOPRIGHT", -8, -4)
        Tex(row.badge, "BACKGROUND", C.gold[1], C.gold[2], C.gold[3], 0.15):SetAllPoints()
        row.badgeText = Text(row.badge, F.s)
        row.badgeText:SetPoint("CENTER")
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
    self.count:SetPoint("TOPLEFT", list, "BOTTOMLEFT", 2, -12)

    local addTarget = Button(pg, 140, 26, L["+ Ajouter ma cible"], "accent")
    addTarget:SetPoint("TOPRIGHT", list, "BOTTOMRIGHT", 0, -6)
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
    local d = CreateFrame("Frame", nil, f)
    d:SetPoint("TOPLEFT", PAD * 2 + LIST_W, -64)
    d:SetPoint("BOTTOMRIGHT", -PAD, PAD)
    Skin(d, C.panel, C.border)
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

    local div = Tex(body, "ARTWORK", unpack(C.border))
    div:SetPoint("TOPLEFT", self.dInfo, "BOTTOMLEFT", 0, -12)
    div:SetSize(IW, 1)

    -- Notes par critère
    local secNotes = Section(body, L["Notes"])
    secNotes:SetPoint("TOPLEFT", div, "BOTTOMLEFT", 0, -12)
    self.critRows = {}
    local anchor = secNotes
    for _, c in ipairs(R.CRITERIA) do
        local lbl = Text(body, F.n)
        lbl:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, -8)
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
    self.avoid = Pill(body, IW, 24, "|T" .. SKULL .. ":14|t  " .. L["À ÉVITER  -  alerte s'il rejoint ton groupe"], C.red)
    self.avoid:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, -14)
    self.avoid:SetScript("OnClick", function(s)
        R:SetAvoid(state.selected, not s.on)
        UI:RefreshDetail()
    end)

    -- Étiquettes : grille 4 colonnes, reconstruite quand on ajoute/supprime une étiquette perso
    local secFlags = Section(body, L["Étiquettes"])
    secFlags:SetPoint("TOPLEFT", self.avoid, "BOTTOMLEFT", 0, -14)
    self.secFlags, self.flagBody, self.flagBtns = secFlags, body, {}
    self.flagPW = (IW - 18) / 4
    self:RebuildFlagGrid()
    local flagRows = math.ceil((12 + R.MAX_CUSTOM_FLAGS) / 4)

    -- Commentaire
    local secNote = Section(body, L["Commentaire"])
    secNote:SetPoint("TOPLEFT", secFlags, "BOTTOMLEFT", 0, -14 - flagRows * 26)

    local del = Button(body, 88, 24, L["Oublier"], "danger")
    del:SetPoint("BOTTOMRIGHT")
    del:SetScript("OnClick", function()
        if state.selected then
            -- texte posé à l'affichage : la langue n'est connue qu'après ADDON_LOADED
            StaticPopupDialogs["RATEME_DELETE"].text = L["Oublier %s et sa fiche ?"]
            StaticPopup_Show("RATEME_DELETE", SplitKey(state.selected), nil, state.selected)
        end
    end)

    self.lootBtn = Button(body, 88, 24, L["Butin"])
    self.lootBtn:SetPoint("BOTTOMLEFT")
    self.lootBtn:SetScript("OnClick", function()
        if state.selected then UI:OpenLoot(state.selected) end
    end)

    -- Derniers groupes : la colonne est pleine, la liste s'affiche en info-bulle (survol ou clic)
    self.groupsBtn = Button(body, 88, 24, L["Groupes (%d)"]:format(0))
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
    self.groupsBtn:SetScript("OnEnter", ShowGroups)
    self.groupsBtn:SetScript("OnClick", ShowGroups)
    self.groupsBtn:SetScript("OnLeave", function() GameTooltip:Hide() end)

    local box = CreateFrame("Frame", nil, body)
    box:SetPoint("TOPLEFT", secNote, "BOTTOMLEFT", 0, -6)
    box:SetPoint("RIGHT", body, "RIGHT")
    box:SetPoint("BOTTOM", del, "TOP", 0, 10)
    Skin(box, C.input, C.border)

    local scroll = CreateFrame("ScrollFrame", nil, box)
    scroll:SetPoint("TOPLEFT", 8, -6)
    scroll:SetPoint("BOTTOMRIGHT", -8, 6)
    local edit = CreateFrame("EditBox", nil, scroll)
    edit:SetMultiLine(true)
    edit:SetAutoFocus(false)
    edit:SetFontObject(F.n)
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
        box:SetBorderColor(unpack(C.accent))
        UI.notePh:Hide()
    end)
    edit:SetScript("OnEditFocusLost", function(s)
        box:SetBorderColor(unpack(C.border))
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
            row.bar:SetColorTexture(r, g, b, 1)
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
                row.badgeText:SetText(string.format("%.1f", p.rating))
                row.badge:Show()
            else
                row.badge:Hide()
            end
            row.skull:ClearAllPoints()
            if row.badge:IsShown() then
                row.skull:SetPoint("RIGHT", row.badge, "LEFT", -4, 0)
            else
                row.skull:SetPoint("TOPRIGHT", row, "TOPRIGHT", -8, -4)
            end
            row.skull:SetShown(bad)
            row.bg:SetColorTexture(unpack(bad and C.rowBad or C.row))
            row.ago:SetText(R:Ago(p.last))
            row.sel:SetShown(key == state.selected)
            row:Show()
        else
            row:Hide()
        end
    end

    -- indicateur de défilement
    local trackH = self.track:GetHeight()
    if n > ROWS and trackH and trackH > 0 then
        local h = math.max(20, trackH * ROWS / n)
        local y = (trackH - h) * state.offset / (n - ROWS)
        self.thumb:ClearAllPoints()
        self.thumb:SetPoint("TOPRIGHT", self.track, "TOPRIGHT", 0, -y)
        self.thumb:SetHeight(h)
        self.thumb:Show(); self.track:Show()
    else
        self.thumb:Hide(); self.track:Hide()
    end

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
            pill = Pill(self.flagBody, pw, 22, "", C.accent)
            pill:SetScript("OnClick", function(s)
                R:SetFlag(state.selected, s.flag, not s.on)
                UI:RefreshDetail()
            end)
            self.flagBtns[i] = pill
        end
        local col, ln = (i - 1) % 4, math.floor((i - 1) / 4)
        pill:ClearAllPoints()
        pill:SetPoint("TOPLEFT", self.secFlags, "BOTTOMLEFT", col * (pw + 6), -6 - ln * 26)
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
    if since or p.achPts then
        local l = since or ""
        if since and IsNew(p) then l = hex(C.green) .. L["Nouveau"] .. "|r  " .. l end
        if p.achPts then
            l = l .. (since and (m .. "  ·  |r") or "") .. L["%d pts de hauts faits"]:format(p.achPts)
        end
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
    for _, tab in ipairs(self.tabs) do tab:SetOn(tab.id == id) end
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

-- Petite fenêtre flottante réutilisable (même style que la principale)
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
    Skin(d, C.bg, { 0, 0, 0, 1 })
    local shadow = Tex(d, "BACKGROUND", 0, 0, 0, 0.45)
    shadow:SetDrawLayer("BACKGROUND", -8)
    shadow:SetPoint("TOPLEFT", -6, 6)
    shadow:SetPoint("BOTTOMRIGHT", 6, -6)

    local header = CreateFrame("Frame", nil, d)
    header:SetPoint("TOPLEFT", 1, -1)
    header:SetPoint("TOPRIGHT", -1, -1)
    header:SetHeight(40)
    Tex(header, "BACKGROUND", unpack(C.header)):SetAllPoints()
    local line = Tex(header, "ARTWORK", unpack(C.accent))
    line:SetPoint("BOTTOMLEFT"); line:SetPoint("BOTTOMRIGHT"); line:SetHeight(2)
    header:EnableMouse(true)
    header:RegisterForDrag("LeftButton")
    header:SetScript("OnDragStart", function() d:StartMoving() end)
    header:SetScript("OnDragStop", function() d:StopMovingOrSizing() end)
    local logo = header:CreateTexture(nil, "ARTWORK")
    logo:SetTexture(LOGO)
    logo:SetSize(24, 24)
    logo:SetPoint("LEFT", 12, 0)
    local title = Text(header, F.big)
    title:SetPoint("LEFT", logo, "RIGHT", 8, 0)
    title:SetText(titleText)
    d.title = title
    local close = CreateFrame("Button", nil, header)
    close:SetSize(28, 28)
    close:SetPoint("RIGHT", -8, 0)
    local cx = Text(close, F.big)
    cx:SetPoint("CENTER")
    cx:SetText("X")
    cx:SetTextColor(unpack(C.muted))
    close:SetScript("OnEnter", function() cx:SetTextColor(unpack(C.red)) end)
    close:SetScript("OnLeave", function() cx:SetTextColor(unpack(C.muted)) end)
    close:SetScript("OnClick", function() d:Hide() end)
    return d
end
UI.Skin, UI.Tex, UI.Text, UI.Button, UI.Pill, UI.Section, UI.F, UI.C, UI.hex = Skin, Tex, Text, Button, Pill, Section, F, C, hex

---------------------------------------------------------------------------
-- Fenêtre « Ajouter un joueur »
---------------------------------------------------------------------------
function UI:CreateAdd()
    if self.addDlg then return end
    local d = self:MakeDialog("RateMeAddFrame", 380, 176, L["Ajouter un joueur"])
    d:SetScale(R.db.settings.scale or 1)
    self.addDlg = d

    local help = Text(d, F.s)
    help:SetPoint("TOPLEFT", 16, -54)
    help:SetWidth(348)
    help:SetText(L["Nom du personnage (ajoute -Royaume s'il vient d'un autre serveur)."])

    local box = CreateFrame("EditBox", nil, d)
    box:SetSize(240, 28)
    box:SetPoint("TOPLEFT", 16, -76)
    Skin(box, C.input, C.border)
    box:SetFontObject(F.n)
    box:SetTextInsets(8, 8, 0, 0)
    box:SetAutoFocus(false)
    box:SetMaxLetters(40)
    local ph = Text(box, F.s)
    ph:SetPoint("LEFT", 8, 0)
    ph:SetText(L["ex : Thrall  ou  Thrall-Royaume"])
    box:SetScript("OnTextChanged", function(s) ph:SetShown(s:GetText() == "") end)
    box:SetScript("OnEditFocusGained", function(s) s:SetBorderColor(unpack(C.accent)) end)
    box:SetScript("OnEditFocusLost", function(s) s:SetBorderColor(unpack(C.border)) end)
    box:SetScript("OnEscapePressed", function() d:Hide() end)
    d.box = box

    local ok = Button(d, 100, 28, L["Ajouter"], "accent")
    ok:SetPoint("LEFT", box, "RIGHT", 8, 0)
    d.ok = ok

    d.msg = Text(d, F.s)
    d.msg:SetPoint("TOPLEFT", box, "BOTTOMLEFT", 0, -10)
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

-- Ouvre la fenêtre d'ajout (pré-remplie avec ta cible si c'est un joueur)
function UI:OpenAdd()
    self:CreateAdd()
    local d = self.addDlg
    local key = R:UnitKey("target")
    d.box:SetText(key and (key:match("^(.-)%-" .. R:MyRealm():gsub("%p", "%%%0") .. "$") or key) or "")
    d.msg:SetText("")
    d:Show()
    d.box:SetFocus()
    d.box:HighlightText()
end

function UI:CreateShare()
    if self.share then return end
    local d = self:MakeDialog("RateMeShareFrame", 480, 440, L["Partager avec tes amis"])
    self.share = d

    -- onglets
    local tabExport = Pill(d, 120, 24, L["Exporter"], C.accent)
    tabExport:SetPoint("TOPLEFT", 16, -54)
    local tabImport = Pill(d, 120, 24, L["Importer"], C.accent)
    tabImport:SetPoint("LEFT", tabExport, "RIGHT", 6, 0)
    tabExport:SetScript("OnClick", function() UI:OpenShare("export") end)
    tabImport:SetScript("OnClick", function() UI:OpenShare("import") end)
    d.tabExport, d.tabImport = tabExport, tabImport

    d.help = Text(d, F.s)
    d.help:SetPoint("TOPLEFT", tabExport, "BOTTOMLEFT", 0, -12)
    d.help:SetWidth(448)
    d.help:SetSpacing(3)

    -- options d'export
    local optAll = Pill(d, 150, 22, L["Toutes mes notes"], C.gold)
    optAll:SetPoint("TOPLEFT", d.help, "BOTTOMLEFT", 0, -10)
    local optBad = Pill(d, 150, 22, L["Seulement les signalés"], C.red)
    optBad:SetPoint("LEFT", optAll, "RIGHT", 6, 0)
    optAll:SetScript("OnClick", function() share.onlyFlagged = false; UI:RefreshShare() end)
    optBad:SetScript("OnClick", function() share.onlyFlagged = true; UI:RefreshShare() end)
    d.optAll, d.optBad = optAll, optBad

    -- zone de texte
    local box = CreateFrame("Frame", nil, d)
    box:SetPoint("TOPLEFT", optAll, "BOTTOMLEFT", 0, -10)
    box:SetPoint("BOTTOMRIGHT", -16, 56)
    Skin(box, C.input, C.border)
    local scroll = CreateFrame("ScrollFrame", nil, box)
    scroll:SetPoint("TOPLEFT", 8, -6)
    scroll:SetPoint("BOTTOMRIGHT", -8, 6)
    local edit = CreateFrame("EditBox", nil, scroll)
    edit:SetMultiLine(true)
    edit:SetAutoFocus(false)
    edit:SetFontObject(F.s)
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
        box:SetBorderColor(unpack(C.accent))
        if share.mode == "export" then s:HighlightText() end
    end)
    edit:SetScript("OnEditFocusLost", function() box:SetBorderColor(unpack(C.border)) end)
    box:EnableMouse(true)
    box:SetScript("OnMouseDown", function() edit:SetFocus() end)
    d.box, d.edit = box, edit

    -- bas de fenêtre
    d.status = Text(d, F.s)
    d.status:SetPoint("BOTTOMLEFT", 16, 22)
    d.status:SetWidth(300)

    local action = Button(d, 140, 28, "", "accent")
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
    d.box:SetPoint("BOTTOMRIGHT", -16, 56)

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
            friends[#friends + 1] = R.ShortName(author) .. " (" .. info.count .. ")"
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
    local d = self:MakeDialog("RateMeLootFrame", 460, 70 + LOOT_ROWS * 24 + 16, L["Butin"])
    d.rows = {}
    for i = 1, LOOT_ROWS do
        local row = CreateFrame("Button", nil, d)
        row:SetSize(428, 22)
        row:SetPoint("TOPLEFT", 16, -52 - (i - 1) * 24)
        row.bg = Tex(row, "BACKGROUND", unpack(C.row))
        row.bg:SetAllPoints()
        Tex(row, "HIGHLIGHT", 1, 1, 1, 0.05):SetAllPoints()
        row.text = Text(row, F.s)
        row.text:SetPoint("LEFT", 8, 0)
        row.text:SetWidth(300)
        row.text:SetWordWrap(false)
        row.zone = Text(row, F.s)
        row.zone:SetPoint("RIGHT", -8, 0)
        row.zone:SetJustifyH("RIGHT")
        row.zone:SetWidth(110)
        row.zone:SetWordWrap(false)
        row:SetScript("OnEnter", function(r)
            if r.item then
                GameTooltip:SetOwner(r, "ANCHOR_RIGHT")
                GameTooltip:SetHyperlink(r.item)
                GameTooltip:Show()
            end
        end)
        row:SetScript("OnLeave", function() GameTooltip:Hide() end)
        -- clic = lien de l'objet dans le chat (Maj+clic comme d'habitude)
        row:SetScript("OnClick", function(r) if r.item and IsModifiedClick("CHATLINK") then ChatEdit_InsertLink(r.item) end end)
        d.rows[i] = row
    end
    d.empty = Text(d, F.s)
    d.empty:SetPoint("CENTER")
    d.empty:SetText(L["Aucun butin enregistré pour ce joueur.\n(seuls les objets verts et + en groupe sont notés)"])
    d.empty:SetJustifyH("CENTER")
    self.lootDlg = d
end

function UI:OpenLoot(key)
    self:CreateLoot()
    local d = self.lootDlg
    local p = R.db.players[key]
    local loot = p and p.loot or {}
    d.title:SetText(L["Butin de %s"]:format((SplitKey(key))))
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
    d:Show()
end

function UI:OpenShare(mode)
    self:CreateShare()
    share.mode = mode or "export"
    self.share:Show()
    self:RefreshShare()
    if share.mode == "import" then self.share.edit:SetFocus() end
end
