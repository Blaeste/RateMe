-- RateMe : mémorise les joueurs croisés et permet de leur donner une note.
local ADDON, ns = ...
local L = ns.L
local R = {}
ns.R = R
_G.RateMe = R

local THROTTLE = 300          -- un même type d'interaction ne compte qu'une fois par 5 min
local STAR = "Interface\\TargetingFrame\\UI-RaidTargetingIcon_1"
R.STAR = STAR

-- plafond de niveau du serveur Forever (fixe : GetMaxPlayerLevel() du client moderne peut renvoyer 70/80)
R.MAX_LEVEL = 60

-- textes français (clés de ns.L) : traduits à l'affichage avec L[...]
local KIND_LABEL = { group = "groupe", whisper = "chuchot", trade = "échange", seen = "vu" }
R.KIND_LABEL = KIND_LABEL

local function isSecret(v) return issecretvalue and issecretvalue(v) or false end
local function clean(v) if v == nil or isSecret(v) then return nil end return v end

local function Print(msg) DEFAULT_CHAT_FRAME:AddMessage("|cff66ccffRateMe|r: " .. msg) end
R.Print = Print

-- Un de MES avis a changé : nameplates à rafraîchir + partage auto (Sync.lua) à prévenir
local function OwnChanged(self)
    self:Changed(true)
    if ns.Sync and ns.Sync.OnOwnChange then ns.Sync:OnOwnChange() end
end

---------------------------------------------------------------------------
-- Identité des joueurs
---------------------------------------------------------------------------
function R:MyRealm()
    local r = GetNormalizedRealmName and GetNormalizedRealmName()
    if not r or r == "" then r = (GetRealmName() or ""):gsub("[%s%-]", "") end
    return r
end

-- Renvoie la clé "Nom-Royaume"
function R:FullName(name, realm)
    name, realm = clean(name), clean(realm)
    if not name or name == "" or name == UNKNOWNOBJECT then return nil end
    if not realm or realm == "" then
        local n, r = strsplit("-", name, 2)
        name, realm = n, r
    end
    -- WoW Forever : le chat et les chuchotements donnent « Prénom Nom »,
    -- les unités (cible, groupe) donnent Prénom + Nom à part -> même clé « Prénom-Nom »
    if (not realm or realm == "") and name:find("%s") then
        name, realm = name:match("^%s*(%S+)%s*(.-)%s*$")
        realm = realm and realm:gsub("%s", "")
    end
    if not name or name == "" then return nil end
    if not realm or realm == "" then realm = self:MyRealm() end
    return name .. "-" .. realm
end

function R:UnitKey(unit)
    if not unit or isSecret(unit) then return nil end
    if not UnitExists(unit) or not UnitIsPlayer(unit) or UnitIsUnit(unit, "player") then return nil end
    local name, realm = UnitName(unit)
    return self:FullName(name, realm)
end

function R:IsMe(key)
    return key == self:FullName(UnitName("player"))
end

---------------------------------------------------------------------------
-- Faction
---------------------------------------------------------------------------
-- races (nom interne + noms affichés EN/FR) -> faction, pour les anciennes fiches et les chuchotements
local RACE_FACTION = {}
for _, r in ipairs({ "Human", "Humain", "Humaine", "Dwarf", "Nain", "Naine", "NightElf", "Night Elf",
    "Elfe de la nuit", "Gnome", "Draenei", "Draeneï", "Worgen", "VoidElf", "Void Elf", "Elfe du Vide",
    "LightforgedDraenei", "DarkIronDwarf", "KulTiran", "Kul Tiran", "Mechagnome", "Mécagnome" }) do
    RACE_FACTION[r] = "Alliance"
end
for _, r in ipairs({ "Orc", "Orque", "Scourge", "Undead", "Mort-vivant", "Morte-vivante", "Tauren",
    "Taurène", "Troll", "Trollesse", "BloodElf", "Blood Elf", "Elfe de sang", "Goblin", "Gobelin",
    "Nightborne", "Sacrenuit", "HighmountainTauren", "MagharOrc", "ZandalariTroll", "Vulpera" }) do
    RACE_FACTION[r] = "Horde"
end

function R:MyFaction()
    return (UnitFactionGroup("player"))
end

function R:FactionOf(p)
    return p.faction or (p.raceFile and RACE_FACTION[p.raceFile]) or (p.race and RACE_FACTION[p.race])
end

-- vrai si le joueur est connu pour être de l'autre faction
function R:IsEnemy(p)
    local f, me = self:FactionOf(p), self:MyFaction()
    return f ~= nil and me ~= nil and f ~= "Neutral" and f ~= me
end

function R:UnitIsEnemyFaction(unit)
    local f = clean((UnitFactionGroup(unit)))
    local me = self:MyFaction()
    return f ~= nil and me ~= nil and f ~= "Neutral" and f ~= me
end

-- Fiches de l'autre faction : on supprime celles sans note, on garde (masquées) celles notées
function R:PurgeOtherFaction()
    local removed = 0
    for key, p in pairs(self.db.players) do
        if self:IsEnemy(p) and not self:HasNote(p) then
            self.db.players[key] = nil
            removed = removed + 1
        end
    end
    return removed
end

---------------------------------------------------------------------------
-- Flags (étiquettes rapides)
---------------------------------------------------------------------------
R.FLAGS = {
    { key = "ninja",   label = "Ninja loot", bad = true },
    { key = "ks",      label = "Kill steal", bad = true },
    { key = "toxic",   label = "Toxique",    bad = true },
    { key = "griefer", label = "Griefer",    bad = true },
    { key = "scam",    label = "Arnaqueur",  bad = true },
    { key = "quit",    label = "Rage quit",  bad = true },
    { key = "afk",     label = "AFK / Leech", bad = true },
    { key = "beg",     label = "Mendiant",   bad = true },
    { key = "tank",    label = "Bon tank" },
    { key = "heal",    label = "Bon heal" },
    { key = "dps",     label = "Bon DPS" },
    { key = "nice",    label = "Sympa" },
}
local BUILTIN_FLAGS = {}
for i, f in ipairs(R.FLAGS) do BUILTIN_FLAGS[i] = f end

-- Étiquettes perso (max 4) : couleurs proposées
R.MAX_CUSTOM_FLAGS = 4
R.FLAG_COLORS = {
    { 1.00, 0.33, 0.33 }, { 1.00, 0.60, 0.20 }, { 1.00, 0.82, 0.35 }, { 0.30, 0.85, 0.54 },
    { 0.35, 0.70, 1.00 }, { 0.65, 0.50, 1.00 }, { 1.00, 0.45, 0.80 },
}

-- Libellé affiché d'un flag : traduit pour les flags intégrés, tel quel pour les étiquettes perso
-- (les labels de R.FLAGS restent en français : ce sont des clés de ns.L)
function R:FlagLabel(f)
    if f.custom then return f.label end
    return L[f.label]
end

-- R.FLAGS est modifiée sur place pour que toutes les références restent valides
function R:RebuildFlags()
    for i = #self.FLAGS, 1, -1 do self.FLAGS[i] = nil end
    for _, f in ipairs(BUILTIN_FLAGS) do self.FLAGS[#self.FLAGS + 1] = f end
    for _, f in ipairs(self.db.customFlags or {}) do self.FLAGS[#self.FLAGS + 1] = f end
end

function R:AddCustomFlag(label, colorIndex, bad)
    label = (label or ""):gsub("^%s+", ""):gsub("%s+$", "")
    if label == "" then return false, L["Donne un nom à l'étiquette."] end
    if #label > 14 then return false, L["Nom trop long (14 caractères max)."] end
    self.db.customFlags = self.db.customFlags or {}
    if #self.db.customFlags >= self.MAX_CUSTOM_FLAGS then
        return false, L["Maximum %d étiquettes perso."]:format(self.MAX_CUSTOM_FLAGS)
    end
    for _, f in ipairs(self.FLAGS) do
        if f.label:lower() == label:lower() or self:FlagLabel(f):lower() == label:lower() then
            return false, L["Cette étiquette existe déjà."]
        end
    end
    local c = self.FLAG_COLORS[colorIndex] or self.FLAG_COLORS[6]
    table.insert(self.db.customFlags, {
        key = "c" .. time() .. math.random(100, 999), label = label, bad = bad and true or nil,
        color = { c[1], c[2], c[3] }, custom = true,
    })
    self:RebuildFlags()
    self:Changed()
    return true
end

function R:RemoveCustomFlag(flagKey)
    for i, f in ipairs(self.db.customFlags or {}) do
        if f.key == flagKey then table.remove(self.db.customFlags, i) break end
    end
    for _, p in pairs(self.db.players) do
        if p.flags and p.flags[flagKey] then
            p.flags[flagKey] = nil
            if not next(p.flags) then p.flags = nil end
        end
    end
    self:RebuildFlags()
    OwnChanged(self)
end

function R:FlagColor(f)
    if f.color then return f.color end
    return f.bad and { 1, 0.33, 0.33 } or { 0.3, 0.85, 0.54 }
end

function R:FlagHex(f)
    local c = self:FlagColor(f)
    local fl = math.floor
    return string.format("|cff%02x%02x%02x", fl(c[1] * 255 + 0.5), fl(c[2] * 255 + 0.5), fl(c[3] * 255 + 0.5))
end

function R:SetFlag(key, flag, on)
    local p = self:Ensure(key)
    p.flags = p.flags or {}
    p.flags[flag] = on and true or nil
    if not next(p.flags) then p.flags = nil end
    OwnChanged(self)
end

function R:HasBadFlag(p)
    if not p.flags then return false end
    for _, f in ipairs(self.FLAGS) do
        if f.bad and p.flags[f.key] then return true end
    end
    return false
end

function R:FlagsText(p)
    if not p.flags then return "" end
    local parts = {}
    for _, f in ipairs(self.FLAGS) do
        if p.flags[f.key] then
            parts[#parts + 1] = self:FlagHex(f) .. self:FlagLabel(f) .. "|r"
        end
    end
    return table.concat(parts, ", ")
end

---------------------------------------------------------------------------
-- Base de données
---------------------------------------------------------------------------
function R:Ensure(key)
    local p = self.db.players[key]
    if not p then
        local now = time()
        p = { first = now, last = now, counts = {}, lk = {}, rating = 0 }
        self.db.players[key] = p
    end
    return p
end

-- `key` facultatif (retrouvé depuis `unit`) : sert au repli « vu monter » au niveau max
function R:FillFromUnit(p, unit, key)
    local _, class = UnitClass(unit); class = clean(class)
    if class then p.class = class end
    local race, raceFile = UnitRace(unit)
    race, raceFile = clean(race), clean(raceFile)
    if race then p.race = race end
    if raceFile then p.raceFile = raceFile end
    local faction = clean((UnitFactionGroup(unit)))
    if faction and faction ~= "Neutral" then p.faction = faction end
    local lvl = clean(UnitLevel(unit))
    if lvl and lvl > 0 then
        local old = p.level
        p.level = lvl
        if lvl < self.MAX_LEVEL then p.underMax = time() end   -- dernière fois vu sous le niveau max (voir Set60)
        -- vu passer au niveau max : date approximative (un haut fait la remplacera)
        if old and old < self.MAX_LEVEL and lvl == self.MAX_LEVEL and not p.lvl60
            and self.db.settings.lvl60 ~= false then
            key = key or self:UnitKey(unit)
            if key then self:Set60(key, time(), "seen") end
        end
    end
    local guild = clean((GetGuildInfo(unit)))
    if guild then p.guild = guild end
end

function R:FillFromGUID(p, guid)
    guid = clean(guid)
    if not guid or guid == "" or not GetPlayerInfoByGUID then return end
    local ok, _, class, race, raceFile = pcall(GetPlayerInfoByGUID, guid)
    if not ok then return end
    class, race, raceFile = clean(class), clean(race), clean(raceFile)
    if class and class ~= "" then p.class = class end
    if race and race ~= "" then p.race = race end
    if raceFile and raceFile ~= "" then p.raceFile = raceFile end
end

-- Enregistre une interaction de type `kind` avec le joueur `key`
function R:Touch(key, kind, unit, guid)
    if not key or self:IsMe(key) then return end
    if unit and self:UnitIsEnemyFaction(unit) then return end   -- on ignore l'autre faction
    local p = self:Ensure(key)
    local now = time()
    p.last = now
    p.lk = p.lk or {}
    if kind == "trade" or now - (p.lk[kind] or 0) >= THROTTLE then
        p.counts[kind] = (p.counts[kind] or 0) + 1
    end
    p.lk[kind] = now
    local zone = clean(GetRealZoneText())
    if zone and zone ~= "" then p.zone = zone end
    if unit then self:FillFromUnit(p, unit, key) elseif guid then self:FillFromGUID(p, guid) end
    self:Changed()
end

---------------------------------------------------------------------------
-- Ajout manuel (par le nom, clic droit, Ctrl+clic dans le chat)
---------------------------------------------------------------------------
local NEARBY = { "target", "mouseover", "focus" }
for i = 1, 4 do NEARBY[#NEARBY + 1] = "party" .. i end
for i = 1, 40 do NEARBY[#NEARBY + 1] = "raid" .. i end

local function NearbyUnit(key)      -- le joueur est peut-être à portée : cible, groupe, raid...
    for _, u in ipairs(NEARBY) do
        if UnitExists(u) and R:UnitKey(u) == key then return u end
    end
end

-- Ajoute (ou retrouve) la fiche `key`. `unit` facultatif : sert à remplir classe / race / guilde.
-- Renvoie key, existait  ou  nil, message d'erreur
function R:AddKey(key, unit)
    if not key then return nil, L["Nom invalide."] end
    if self:IsMe(key) then return nil, L["C'est toi !"] end
    unit = unit or NearbyUnit(key)
    if unit and UnitExists(unit) and self:UnitIsEnemyFaction(unit) then
        return nil, L["Ce joueur est de l'autre faction."]
    end
    local existed = self.db.players[key] ~= nil
    local p = self:Ensure(key)
    if not existed then
        p.counts.manual = 1       -- compte comme un « contact » : corbeille (et pas suppression) si fiche vide
        p.added = time()
    end
    p.last = time()
    if unit and UnitExists(unit) then self:FillFromUnit(p, unit, key) end
    self:Changed()
    return key, existed
end

-- Majuscules / minuscules des lettres accentuées (latin) et cyrilliques, en UTF-8
local UPPER, LOWER = {}, {}
for b = 0xA0, 0xBE do       -- à..þ -> À..Þ (sauf ÷)
    if b ~= 0xB7 then UPPER["\195" .. string.char(b)] = "\195" .. string.char(b - 32) end
end
for i = 0, 15 do            -- а..п -> А..П, р..я -> Р..Я
    UPPER["\208" .. string.char(0xB0 + i)] = "\208" .. string.char(0x90 + i)
    UPPER["\209" .. string.char(0x80 + i)] = "\208" .. string.char(0xA0 + i)
end
UPPER["\209\145"] = "\208\129"   -- ё -> Ё
for lo, up in pairs(UPPER) do LOWER[up] = lo end
local UTF8_CHAR = "[%z\1-\127\194-\244][\128-\191]*"

-- Recherche : « Élise », « élise » et « elise » se valent
local FOLD = {}
for base, list in pairs({ a = "àáâãäå", c = "ç", e = "èéêë", i = "ìíîï", n = "ñ", o = "òóôõöø", u = "ùúûü", y = "ýÿŸ",
    ae = "æ", oe = "œŒ" }) do
    for c in list:gmatch(UTF8_CHAR) do FOLD[c] = base end
end
for up, lo in pairs(LOWER) do FOLD[up] = FOLD[lo] or lo end

local function Fold(s)
    s = s:lower()
    if not s:find("[\195\197\208\209]") then return s end      -- rien d'accentué : le cas courant, sans coût
    return (s:gsub("[\195\197\208\209][\128-\191]", FOLD))
end
R.Fold = Fold

-- « jAINA » -> « Jaina », « élise » -> « Élise » (comme le jeu écrit les noms)
local function Capitalize(word)
    local first, rest = word:match("^(" .. UTF8_CHAR .. ")(.*)$")
    if not first then return word end
    rest = rest:gsub(UTF8_CHAR, function(c) return LOWER[c] or c:lower() end)
    return (UPPER[first] or first:upper()) .. rest
end

local function Letters(s)   -- nombre de lettres (et non d'octets)
    return select(2, s:gsub("[^\128-\191]", ""))
end
R.Letters = Letters

local function Bare(realm) return (realm:gsub("[%s%-']", "")) end

-- Ce que l'on tape -> clé normalisée. Accepte « Thrall », « Thrall-Royaume »,
-- et sur WoW Forever « Prénom Nom » ou « Prénom-Nom » (le nom de famille tient lieu de royaume).
-- Ne crée ni ne modifie rien. Renvoie la clé  ou  nil, message d'erreur
-- `keep` (facultatif) : royaume / nom de famille à garder tel quel si le texte dit le même (« Kel'Thuzad »)
function R:ParseName(text, keep)
    text = tostring(text or "")
        :gsub("\194\160", " ")                          -- espace insécable
        :gsub("\226\128[\139-\143]", "")                -- caractères invisibles (largeur nulle...)
        :gsub("\239\187\191", "")
        :gsub("[%[%]%(%)%*]", " ")                      -- [Nom], Nom (*)
    text = text:gsub("^[%s%-]+", ""):gsub("[%s%-]+$", "")
    if text == "" then return nil, L["Tape le nom d'un joueur."] end
    local name, realm = text:match("^([^%s%-]+)[%s%-]+(.+)$")
    name = name or text
    if name:find("[%d%p]") then return nil, L["Nom invalide : des lettres uniquement (et -Royaume si besoin)."] end
    local len = Letters(name)
    if len < 2 or len > 12 then return nil, L["« %s » : un nom de personnage fait entre 2 et 12 lettres."]:format(name) end
    name = Capitalize(name)
    if realm then
        realm = Bare(realm)
        if realm == "" then realm = nil end
    end
    -- sur Forever, le « royaume » est un nom de famille : même mise en forme que le prénom,
    -- sauf s'il mêle déjà majuscules et minuscules (un vrai royaume : « ArgentDawn »)
    if realm and keep and (realm == Bare(keep) or (not self:NoRealms() and Fold(realm) == Fold(Bare(keep)))) then
        realm = keep
    elseif realm then
        if realm:find("%l") and realm:find("%u", 2) then
            local first, rest = realm:match("^(" .. UTF8_CHAR .. ")(.*)$")
            realm = (UPPER[first] or first:upper()) .. rest
        else
            realm = Capitalize(realm)
        end
    end
    return self:FullName(name, realm)
end

function R:AddByName(text)
    local key, err = self:ParseName(text)
    if not key then return nil, err end
    return self:AddKey(key)
end

function R:SetRating(key, n)
    local p = self:Ensure(key)
    p.rating = math.max(0, math.min(5, n or 0))
    OwnChanged(self)
end

-- Notes détaillées par critère ; la note globale (p.rating) = moyenne des critères notés
-- label et tip restent en français (clés de ns.L) : afficher L[c.label], L[c.tip]
R.CRITERIA = {
    { key = "skill",    label = "Skill",    tip = "Joue bien, maîtrise sa classe" },
    { key = "friendly", label = "Friendly", tip = "Sympa, poli, agréable" },
    { key = "reliable", label = "Fiable",   tip = "Ne quitte pas en plein donjon, tient parole" },
    { key = "team",     label = "Teamplay", tip = "Communique, joue pour le groupe" },
    { key = "fun",      label = "Ambiance", tip = "Drôle, bonne humeur" },
}

function R:RecalcRating(p)
    if not p.ratings then p.rating = 0 return end
    local sum, n = 0, 0
    for _, v in pairs(p.ratings) do sum, n = sum + v, n + 1 end
    p.rating = math.floor(sum / n * 10 + 0.5) / 10
end

function R:SetCriterion(key, crit, n)
    local p = self:Ensure(key)
    p.ratings = p.ratings or {}
    p.ratings[crit] = (n and n > 0) and math.min(5, n) or nil
    if not next(p.ratings) then p.ratings = nil end
    self:RecalcRating(p)
    OwnChanged(self)
end

-- Note rapide : met la même valeur sur tous les critères (0 = efface tout)
function R:QuickRate(key, n)
    local p = self:Ensure(key)
    if not n or n <= 0 then
        p.ratings = nil
    else
        p.ratings = {}
        for _, c in ipairs(self.CRITERIA) do p.ratings[c.key] = math.min(5, n) end
    end
    self:RecalcRating(p)
    OwnChanged(self)
end

function R:CriteriaText(p)
    if not p.ratings then return "" end
    local parts = {}
    for _, c in ipairs(self.CRITERIA) do
        local v = p.ratings[c.key]
        if v then parts[#parts + 1] = L[c.label] .. " |cffffd100" .. v .. "|r" end
    end
    return table.concat(parts, "  ")
end

function R:FindCriterion(word)
    word = (word or ""):lower()
    for _, c in ipairs(self.CRITERIA) do
        if c.key == word or c.label:lower() == word or L[c.label]:lower() == word then return c end
    end
end

function R:SetNote(key, text)
    local p = self:Ensure(key)
    p.note = (text and text ~= "") and text or nil
    OwnChanged(self)
end

function R:SetAvoid(key, flag)
    local p = self:Ensure(key)
    p.avoid = flag and true or nil
    OwnChanged(self)
end

---------------------------------------------------------------------------
-- 1.8 : historique des groupes, date du niveau max
---------------------------------------------------------------------------
local MAX_RUNS = 5

-- run = { t = début, d = durée (s), where = zone/instance, inst = bool } ; le plus récent en [1]
function R:AddGroupRun(key, run)
    local p = key and self.db.players[key]
    if not p or type(run) ~= "table" or type(run.t) ~= "number" then return end
    p.groups = p.groups or {}
    table.insert(p.groups, 1, {
        t = run.t, d = tonumber(run.d) or 0,
        where = type(run.where) == "string" and run.where or nil, inst = run.inst and true or nil,
    })
    for i = #p.groups, MAX_RUNS + 1, -1 do p.groups[i] = nil end
    self:Changed()
end

-- src = "ach" (haut fait, date exacte) ou "seen" (vu monter, approximatif)
-- "ach" remplace "seen" ; "seen" ne remplace jamais une date déjà connue
-- le haut fait est lié au compte : si on a vu ce joueur sous le niveau max APRÈS la date lue, elle vient
-- d'un autre de ses personnages et on l'ignore (marge d'un jour : le haut fait ne donne que le jour)
function R:Set60(key, t, src)
    if not key or type(t) ~= "number" or (src ~= "ach" and src ~= "seen") or self:IsMe(key) then return end
    local p = self:Ensure(key)
    if p.lvl60 == t and p.lvl60src == src then return end
    if src == "seen" and p.lvl60 then return end
    if src == "ach" and p.underMax and t + 86400 < p.underMax then return end
    p.lvl60, p.lvl60src = t, src
    self:Changed(true)
end

-- « Nouveau » : niveau max atteint il y a moins de settings.newDays jours (option « Date du niveau max »)
function R:IsNew(p)
    local s = self.db and self.db.settings
    if not p or not p.lvl60 or not s or s.lvl60 == false then return false end
    return time() - p.lvl60 < (s.newDays or 7) * 86400
end

-- « Niveau 60 depuis 3 j » (+ « (env.) » si vu monter), ou nil si inconnu
function R:Since60Text(p)
    local s = self.db and self.db.settings
    if not p or not p.lvl60 or not s or s.lvl60 == false then return nil end
    local d = math.max(0, time() - p.lvl60)
    local dur
    if d < 3600 then dur = L["%d min"]:format(math.max(1, math.floor(d / 60)))
    elseif d < 86400 then dur = L["%d h"]:format(math.floor(d / 3600))
    else dur = L["%d j"]:format(math.floor(d / 86400)) end
    if p.lvl60src == "seen" then
        return L["Niveau %d depuis %s (env.)"]:format(self.MAX_LEVEL, dur)
    end
    return L["Niveau %d depuis %s"]:format(self.MAX_LEVEL, dur)
end

---------------------------------------------------------------------------
-- Réunir deux fiches du même joueur (chargement, « Corriger le nom », corbeille)
---------------------------------------------------------------------------
local MAX_LOOT = 25         -- comme LootLog.lua

-- journaux (groupes, butin) : les deux, du plus récent au plus ancien, sans doublon
local function MergeLog(a, b, max)
    local function id(e) return (e.t or 0) .. "|" .. (e.kind or "") .. "|" .. (e.item or "") end
    local all, known, rank = {}, {}, {}
    for _, e in ipairs(a) do all[#all + 1] = e; known[id(e)] = true end
    for _, e in ipairs(b) do if not known[id(e)] then all[#all + 1] = e end end
    for i, e in ipairs(all) do rank[e] = i end
    table.sort(all, function(x, y)
        local tx, ty = x.t or 0, y.t or 0
        if tx ~= ty then return tx > ty end
        return rank[x] < rank[y]
    end)
    for i = #all, max + 1, -1 do all[i] = nil end
    return all
end

-- Ajoute `src` à `dst`. Ne peuvent pas coexister : deux notes (celle de dst reste) et deux avis
-- du même ami (le plus récent reste) -> R:MergeLosses les annonce avant.
local function MergePlayer(dst, src)
    local hadRating = (dst.rating or 0) > 0
    if not hadRating and (src.rating or 0) > 0 then     -- la note et ses critères vont ensemble
        dst.rating, dst.ratings = src.rating, src.ratings
    end
    if src.lvl60 and (not dst.lvl60 or (src.lvl60src == "ach" and dst.lvl60src ~= "ach")) then
        dst.lvl60, dst.lvl60src = src.lvl60, src.lvl60src
    end
    for k, v in pairs(src) do
        local d = dst[k]
        if k == "rating" or k == "ratings" or k == "lvl60" or k == "lvl60src" then  -- déjà fait
        elseif d == nil then
            dst[k] = v
        elseif k == "counts" then
            for kind, n in pairs(v) do d[kind] = (d[kind] or 0) + n end
        elseif k == "lk" then
            for kind, t in pairs(v) do d[kind] = math.max(d[kind] or 0, t) end
        elseif k == "first" or k == "added" then
            dst[k] = math.min(d, v)
        elseif k == "last" or k == "level" or k == "underMax" then
            dst[k] = math.max(d, v)
        elseif k == "note" then
            if d == "" then dst[k] = v elseif v ~= "" and v ~= d then dst[k] = d .. "\n" .. v end
        elseif k == "flags" then
            for kk, vv in pairs(v) do if d[kk] == nil then d[kk] = vv end end
        elseif k == "shared" then
            for author, s in pairs(v) do
                if d[author] == nil or (s.date or 0) > (d[author].date or 0) then d[author] = s end
            end
        elseif k == "groups" then
            dst[k] = MergeLog(d, v, MAX_RUNS)
        elseif k == "loot" then
            dst[k] = MergeLog(d, v, MAX_LOOT)
        end                     -- le reste (classe, guilde, zone...) : dst l'emporte
    end
end

-- Ce que MergePlayer ne pourra pas garder : note de src (ou nil), amis ayant un avis sur les deux fiches (ou nil)
function R:MergeLosses(dst, src)
    local rating, authors
    if (dst.rating or 0) > 0 and (src.rating or 0) > 0 then
        local a, b = dst.ratings or {}, src.ratings or {}
        local same = dst.rating == src.rating
        for k, v in pairs(b) do if a[k] ~= v then same = false end end
        if not same then rating = src.rating end
    end
    for author in pairs(src.shared or {}) do
        if dst.shared and dst.shared[author] then
            authors = authors or {}
            authors[#authors + 1] = R.ShortName(author)
        end
    end
    if authors then table.sort(authors) end
    return rating, authors
end

---------------------------------------------------------------------------
-- « Corriger le nom » d'une fiche
---------------------------------------------------------------------------
-- Regarde sans rien modifier. Renvoie "same", "free" ou "merge" (ce nom a déjà une fiche) + la nouvelle clé,
-- ou nil + message d'erreur
function R:CheckRename(key, text)
    local players = self.db.players
    if not players[key] then return nil, L["Cette fiche n'existe plus."] end
    local last = key:match("^[^%-]+%-(.+)$")
    local to, err = self:ParseName(text, last)
    if not to then return nil, err end
    if last and self:NoRealms() and to:find("%-$") then     -- Forever : sans lui, la fiche ne retrouverait plus le joueur
        return nil, L["Il manque le nom de famille."]
    end
    if to == key then return "same", to end
    if self:IsMe(to) then return nil, L["C'est toi !"] end
    local unit, there = NearbyUnit(to), players[to]
    if (unit and self:UnitIsEnemyFaction(unit)) or (there and self:IsEnemy(there)) then
        return nil, L["Ce joueur est de l'autre faction."]     -- réunie à une fiche masquée, celle-ci disparaîtrait
    end
    return there and "merge" or "free", to
end

-- Déplace la fiche `key` vers `to`. Si `to` a déjà une fiche, il faut `merge` (irréversible). Renvoie true si fait.
function R:Rename(key, to, merge)
    local players = self.db.players
    local src, dst = players[key], players[to]
    if not src or not to or to == key or (dst and not merge) then return false end
    players[key] = nil
    if dst then MergePlayer(dst, src) else players[to] = src end
    for _, m in ipairs({ ns.UI or {}, ns.Alerts or {}, ns.GroupRate or {} }) do
        if m.OnRenamed then m:OnRenamed(key, to) end
    end
    OwnChanged(self)
    return true
end

---------------------------------------------------------------------------
-- Corbeille : les fiches supprimées y restent 7 jours
---------------------------------------------------------------------------
local TRASH_DAYS, TRASH_MAX = 7, 300

function R:Trash(key, why)
    local p = self.db.players[key]
    if not p then return end
    self.db.trash = self.db.trash or {}
    local old = self.db.trash[key]
    if old and old.p then MergePlayer(p, old.p) end      -- même nom déjà jeté : ne pas l'écraser
    self.db.trash[key] = { p = p, t = time(), why = why }
    self.db.players[key] = nil
end

function R:Delete(key)
    self:Trash(key, "manuel")
    OwnChanged(self)
end

function R:Restore(key)
    local e = self.db.trash and self.db.trash[key]
    if not e then return end
    e.p.last = time()          -- sinon la suppression auto la reprendrait aussitôt
    local now = self.db.players[key]
    if now then                -- ce nom a une nouvelle fiche depuis : on réunit au lieu de l'écraser
        local lost, authors = self:MergeLosses(now, e.p)
        MergePlayer(now, e.p)
        if lost then
            Print(L["%s a déjà une fiche notée : sa note reste %s, celle de la corbeille (%s) est oubliée."]:format(
                R.ShortName(key), now.rating, lost))
        end
        if authors then Print(L["Deux avis de %s : seul le plus récent reste."]:format(table.concat(authors, ", "))) end
    else
        self.db.players[key] = e.p
    end
    self.db.trash[key] = nil
    OwnChanged(self)
end

function R:EmptyTrash()
    self.db.trash = {}
    self:Changed()
end

function R:PurgeTrash()
    local trash = self.db.trash
    if not trash then return end
    local limit = time() - TRASH_DAYS * 86400
    local keys = {}
    for key, e in pairs(trash) do
        if e.t < limit then trash[key] = nil else keys[#keys + 1] = key end
    end
    if #keys > TRASH_MAX then
        table.sort(keys, function(a, b) return trash[a].t < trash[b].t end)
        for i = 1, #keys - TRASH_MAX do trash[keys[i]] = nil end
    end
end

function R:Interacted(p)
    local c = p.counts
    return (c.group or 0) + (c.whisper or 0) + (c.trade or 0) + (c.manual or 0) > 0
end

function R:HasNote(p)
    return (p.rating or 0) > 0 or (p.note and p.note ~= "") or p.avoid or p.flags ~= nil or p.shared ~= nil
end

-- Supprime les joueurs juste « vus », sans note, plus vieux que N jours
-- Supprime les fiches vides (ni note, ni flag, ni commentaire) pas revues depuis N jours
function R:Prune(days)
    local limit = time() - days * 86400
    local removed = 0
    for key, p in pairs(self.db.players) do
        if not self:HasNote(p) and (p.last or 0) < limit then
            -- vraies rencontres (groupe, chuchot, échange) -> corbeille ; simples passants -> supprimés
            if self:Interacted(p) then
                self:Trash(key, "auto")
            else
                self.db.players[key] = nil
            end
            removed = removed + 1
        end
    end
    self:PurgeTrash()
    return removed
end

function R:BuildList(filter, search, sortMode)
    local out = {}
    search = Fold(search or "")
    for key, p in pairs(self.db.players) do
        local ok = not self:IsEnemy(p)     -- l'autre faction n'apparaît jamais
        if not ok then
        elseif filter == "group" then ok = (p.counts.group or 0) > 0
        elseif filter == "inter" then ok = self:Interacted(p)
        elseif filter == "seen" then ok = not self:Interacted(p)
        elseif filter == "rated" then ok = self:HasNote(p)
        elseif filter == "flagged" then ok = self:IsFlagged(p) end
        if ok and search ~= "" then
            local k = Fold(key)
            ok = k:find(search, 1, true)
                or (k:gsub("%-", " ")):find(search, 1, true)     -- « prénom nom » comme affiché
                or (p.note and Fold(p.note):find(search, 1, true))
                or (p.guild and Fold(p.guild):find(search, 1, true))
                or (p.zone and Fold(p.zone):find(search, 1, true))
        end
        if ok then out[#out + 1] = key end
    end
    local db = self.db.players
    if sortMode == "name" then
        table.sort(out)
    elseif sortMode == "rating" then
        table.sort(out, function(a, b)
            local ra, rb = db[a].rating or 0, db[b].rating or 0
            if ra ~= rb then return ra > rb end
            return (db[a].last or 0) > (db[b].last or 0)
        end)
    else
        table.sort(out, function(a, b)
            local la, lb = db[a].last or 0, db[b].last or 0
            if la ~= lb then return la > lb end
            return a < b
        end)
    end
    return out
end

---------------------------------------------------------------------------
-- Utilitaires d'affichage
---------------------------------------------------------------------------
function R:Stars(n, size)
    if not n or n <= 0 then return "" end
    n = math.max(1, math.floor(n + 0.5))   -- la moyenne peut être décimale
    return string.rep("|T" .. STAR .. ":" .. (size or 12) .. "|t", n)
end

function R:ClassColor(class)
    local c = class and RAID_CLASS_COLORS and RAID_CLASS_COLORS[class]
    if c then return c.r, c.g, c.b end
    return 1, 0.82, 0
end

---------------------------------------------------------------------------
-- Affichage des noms (la clé, elle, reste « Prénom-Nom » / « Nom-Royaume »)
---------------------------------------------------------------------------
-- WoW Forever n'a pas de royaume (GetRealmName() vide) : la 2e partie de la clé
-- est le nom de famille du personnage -> on affiche « Prénom Nom »
function R:NoRealms()
    return (GetRealmName and GetRealmName() or "") == ""
end

function R.ShortName(key)
    key = tostring(key or "")
    local name, rest = key:match("^([^-]+)-(.*)$")
    if not name then return key end
    if rest ~= "" and R:NoRealms() then return name .. " " .. rest end
    return name
end

-- Le même nom, en entier dans la couleur de classe (sinon couleur `hex`, sinon sans couleur)
function R:ColorName(key, hex)
    local p = self.db and self.db.players[key]
    local name = R.ShortName(key)
    if p and p.class and RAID_CLASS_COLORS and RAID_CLASS_COLORS[p.class] then
        local r, g, b = self:ClassColor(p.class)
        return string.format("|cff%02x%02x%02x%s|r", r * 255, g * 255, b * 255, name)
    end
    return hex and ("|cff" .. hex .. name .. "|r") or name
end

function R:Ago(t)
    if not t then return "" end
    local d = time() - t
    if d < 60 then return L["à l'instant"]
    elseif d < 3600 then return L["%d min"]:format(math.floor(d / 60))
    elseif d < 86400 then return L["%d h"]:format(math.floor(d / 3600))
    elseif d < 86400 * 30 then return L["%d j"]:format(math.floor(d / 86400))
    end
    return date(L["%d/%m/%y"], t)
end

function R:CountsText(p)
    local parts = {}
    for _, k in ipairs({ "group", "whisper", "trade", "seen" }) do
        local n = p.counts[k]
        if n and n > 0 then parts[#parts + 1] = L[KIND_LABEL[k]] .. "×" .. n end
    end
    return table.concat(parts, "  ")
end

-- Regroupe les rafraîchissements de l'UI (le survol de souris peut spammer).
-- visual = true : quelque chose de visible sur les nameplates a changé (note, étiquettes, avis, niveau max...).
-- Sans argument : seulement la fenêtre (compteurs, zone, dernière vue).
local pending, pendingVisual = false, false
function R:Changed(visual)
    if visual then pendingVisual = true end
    if pending then return end
    pending = true
    C_Timer.After(0.3, function()
        pending = false
        local vis = pendingVisual
        pendingVisual = false
        if ns.UI then ns.UI:Refresh() end
        if vis and ns.Plates then ns.Plates:RefreshAll() end
    end)
end

---------------------------------------------------------------------------
-- Suivi du groupe + alertes à l'arrivée d'un joueur connu
---------------------------------------------------------------------------
R.roster = {}

function R:OnJoin(key)
    local p = self.db.players[key]
    if not p or not self:HasNote(p) then return end
    local name = R.ShortName(key)
    local flags = self:FlagsText(p)
    if self:IsFlagged(p) then
        local mine = p.avoid or self:HasBadFlag(p)
        local by = self:SharedReporters(p)
        local text
        if not mine then
            text = L["ATTENTION : %s est signalé par %s !"]:format(name, table.concat(by, ", "))
        elseif p.avoid then
            text = L["ATTENTION : %s est marqué « à éviter » !"]:format(name)
        else
            text = L["ATTENTION : %s est signalé !"]:format(name)
        end
        local msg = "|cffff3333" .. text .. "|r"
        local labels = flags
        local shared = table.concat(self:SharedBadLabels(p), ", ")
        if shared ~= "" then labels = (labels ~= "" and (labels .. ", ") or "") .. "|cffff5555" .. shared .. "|r" end
        Print(msg .. (labels ~= "" and (" [" .. labels .. "]") or ""))
        if UIErrorsFrame then UIErrorsFrame:AddMessage(msg, 1, 0.2, 0.2) end
        PlaySound(SOUNDKIT and SOUNDKIT.RAID_WARNING or 8959)
    else
        local s = self:ColorName(key) .. " " .. self:Stars(p.rating)
        if flags ~= "" then s = s .. " [" .. flags .. "]" end
        if p.note then s = s .. " |cffcccccc- " .. p.note .. "|r" end
        Print(L["déjà rencontré : %s"]:format(s))
    end
end

R.announced = {}   -- joueurs déjà annoncés depuis le début du groupe

function R:ScanGroup()
    if not IsInGroup() then
        self.roster, self.announced = {}, {}
        return
    end
    local current, incomplete = {}, false
    local n = GetNumGroupMembers() or 0
    local raid = IsInRaid()
    local count = raid and n or (n - 1)
    for i = 1, count do
        local unit = (raid and "raid" or "party") .. i
        local key = self:UnitKey(unit)
        if key then
            current[key] = true
            self:Touch(key, "group", unit)
            if not self.announced[key] then
                self.announced[key] = true
                self:OnJoin(key)
            end
        elseif not UnitExists(unit) or UnitName(unit) == UNKNOWNOBJECT then
            incomplete = true   -- écran de chargement : le joueur n'est pas encore connu
        end
    end
    -- roster incomplet : on garde les anciens membres au lieu de croire qu'ils sont partis
    if incomplete then
        for key in pairs(self.roster) do current[key] = true end
    end
    self.roster = current
end

---------------------------------------------------------------------------
-- Événements
---------------------------------------------------------------------------
local f = CreateFrame("Frame")
f:RegisterEvent("ADDON_LOADED")
f:RegisterEvent("PLAYER_LOGIN")

local handlers = {}

-- Nameplates : position de l'ancre, taille, contenu, quand afficher
R.NP_DEFAULTS = {
    anchor = "TOP", x = 0, y = 0, size = 11, alpha = 1,
    bg = true, bar = true,                            -- fond « pilule » et barre de couleur
    stars = true, number = false,                     -- note en étoiles / en chiffre
    good = true, bad = true, reporters = true,        -- étiquette positive / détail des signalements / amis
    combat = true, where = "all",                     -- afficher en combat ; partout / instance / monde
    new = true,                                       -- étiquette « Nouveau » (niveau max récent)
}

-- 1.9.1 : avant, un joueur pris dans le chat (« Prénom Nom ») avait une autre fiche que
-- le même joueur pris sur son unité (« Prénom-Nom »). On réunit ces fiches au chargement.
local function SplitNameKey(key)    -- « Karra Khan- » -> « Karra-Khan », sinon nil
    local first, last = key:match("^(%S+)%s+([^%-]+)%-")
    if first then return first .. "-" .. last:gsub("%s", "") end
end

-- renomme les clés « Prénom Nom- » de t ; merge(t[nouvelle], ancienne) si la nouvelle existe déjà
local function RenameKeys(t, merge)
    local found = {}
    for key in pairs(t) do                  -- on note d'abord : pas d'ajout pendant un pairs()
        if type(key) == "string" then
            local to = SplitNameKey(key)
            if to then found[key] = to end
        end
    end
    for key, to in pairs(found) do
        local v = t[key]
        t[key] = nil
        if t[to] == nil then t[to] = v elseif merge then merge(t[to], v) end
    end
    return found
end

local function MergeSplitNames(db)
    RenameKeys(db.players, MergePlayer)
    for _, to in pairs(RenameKeys(db.trash)) do   -- en double avec une fiche : la copie de la corbeille est oubliée
        if db.players[to] then db.trash[to] = nil end
    end
    for _, p in pairs(db.players) do        -- avis reçus d'amis : auteur au même format
        if p.shared then RenameKeys(p.shared) end
    end
    if db.friends then RenameKeys(db.friends) end
end

function handlers.ADDON_LOADED(name)
    if name ~= ADDON then return end
    RateMeDB = RateMeDB or {}
    local db = RateMeDB
    db.players = db.players or {}
    db.settings = db.settings or {}
    local s = db.settings
    if s.lang == nil then s.lang = "auto" end   -- "auto" (langue du client), "fr" ou "en"
    ns.SetLanguage(s.lang)                       -- avant tout affichage
    if s.trackSeen == nil then s.trackSeen = true end
    if s.tooltip == nil then s.tooltip = true end
    if s.pruneDays == nil or (s.pruneVersion or 0) < 2 then s.pruneDays = 1 end   -- v2 : fiches vides supprimées après 1 jour
    s.pruneVersion = 2
    if s.minimap == nil then s.minimap = true end
    if s.plates == nil then s.plates = "all" end
    if s.popup == nil then s.popup = true end
    if s.chat == nil then s.chat = true end
    if s.hideAvoid == nil then s.hideAvoid = false end               -- masquer les messages des « à éviter » (opt-in)
    if s.lootlog == nil then s.lootlog = true end
    if s.alertNear == nil then s.alertNear = true end
    if s.alertWhisper == nil then s.alertWhisper = true end
    if s.alertTrade == nil then s.alertTrade = true end
    if s.scale == nil then s.scale = 1 end
    if s.theme == nil then s.theme = "violet" end
    if s.font == nil then s.font = "auto" end
    -- 1.8
    if s.popupMinInstance == nil then s.popupMinInstance = 180 end   -- s avec un joueur (session passée en instance)
    if s.popupMinWorld == nil then s.popupMinWorld = 300 end         -- idem en monde ouvert
    if s.sync == nil then s.sync = false end                         -- partage auto (opt-in)
    if s.syncGuild == nil then s.syncGuild = false end               -- ... aussi avec la guilde
    if s.lfg == nil then s.lfg = true end                            -- notes dans la recherche de groupe
    if s.lvl60 == nil then s.lvl60 = true end                        -- date du niveau max
    if s.newDays == nil then s.newDays = 7 end                       -- « Nouveau » pendant N jours
    db.trash = db.trash or {}
    db.customFlags = db.customFlags or {}
    db.stats = db.stats or {}
    if s.minimapAngle == nil then s.minimapAngle = 200 end
    -- réglages des nameplates (onglet « Nameplates »)
    s.np = s.np or {}
    for k, v in pairs(R.NP_DEFAULTS) do
        if s.np[k] == nil then s.np[k] = v end
    end
    MergeSplitNames(db)
    R.db = db
    R:RebuildFlags()
    if ns.UI and ns.UI.ApplyTheme then ns.UI:ApplyTheme(s.theme, s.font) end
    f:UnregisterEvent("ADDON_LOADED")
end

function handlers.PLAYER_LOGIN()
    local function AutoPrune()
        local days = R.db.settings.pruneDays
        if days > 0 and R:Prune(days) > 0 then R:Changed() end
    end
    AutoPrune()
    C_Timer.NewTicker(3600, AutoPrune)   -- et ensuite toutes les heures
    R:PurgeOtherFaction()
    for _, ev in ipairs({ "GROUP_ROSTER_UPDATE", "PLAYER_TARGET_CHANGED", "UPDATE_MOUSEOVER_UNIT",
        "CHAT_MSG_WHISPER", "CHAT_MSG_WHISPER_INFORM", "TRADE_SHOW" }) do
        f:RegisterEvent(ev)
    end
    R:ScanGroup()
end

function handlers.GROUP_ROSTER_UPDATE() R:ScanGroup() end

function handlers.PLAYER_TARGET_CHANGED()
    if not R.db.settings.trackSeen then return end
    local key = R:UnitKey("target")
    if key then R:Touch(key, "seen", "target") end
end

function handlers.UPDATE_MOUSEOVER_UNIT()
    if not R.db.settings.trackSeen then return end
    local key = R:UnitKey("mouseover")
    if key then R:Touch(key, "seen", "mouseover") end
end

function handlers.CHAT_MSG_WHISPER(_, sender, ...)
    local guid = select(10, ...)  -- arg12
    R:Touch(R:FullName(sender), "whisper", nil, guid)
end

function handlers.CHAT_MSG_WHISPER_INFORM(_, target, ...)
    local guid = select(10, ...)
    R:Touch(R:FullName(target), "whisper", nil, guid)
end

function handlers.TRADE_SHOW()
    local key = R:UnitKey("NPC")   -- le partenaire d'échange est l'unité "NPC"
    if key then R:Touch(key, "trade", "NPC") end
end

f:SetScript("OnEvent", function(_, event, ...)
    local h = handlers[event]
    if h then h(...) end
end)

---------------------------------------------------------------------------
-- Infobulle : affiche la note sur le tooltip des joueurs
---------------------------------------------------------------------------
local function OnTooltipUnit(tt)
    if not R.db or not R.db.settings.tooltip then return end
    local _, unit = tt:GetUnit()
    local key = unit and R:UnitKey(unit)
    local p = key and R.db.players[key]
    if not p then return end
    if p.avoid then tt:AddLine("|cffff3333" .. L["RateMe : À ÉVITER"] .. "|r") end
    if (p.rating or 0) > 0 then
        tt:AddLine(L["RateMe : %s"]:format(R:Stars(p.rating) .. " |cffffd100" .. p.rating .. "/5|r"))
    end
    local crit = R:CriteriaText(p)
    if crit ~= "" then tt:AddLine(crit, 1, 1, 1, true) end
    local flags = R:FlagsText(p)
    if flags ~= "" then tt:AddLine(flags, 1, 1, 1, true) end
    for _, line in ipairs(R:SharedLines(p)) do tt:AddLine(line, 1, 1, 1, true) end
    if p.note then tt:AddLine(p.note, 1, 1, 1, true) end
    local since = R:Since60Text(p)
    if since then
        if R:IsNew(p) then since = "|cff33ff99" .. L["Nouveau"] .. "|r  " .. since end
        tt:AddLine(since, 0.8, 0.8, 0.8)
    end
end

if TooltipDataProcessor and Enum and Enum.TooltipDataType then
    TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Unit, function(tt)
        if tt == GameTooltip then OnTooltipUnit(tt) end
    end)
else
    GameTooltip:HookScript("OnTooltipSetUnit", OnTooltipUnit)
end

---------------------------------------------------------------------------
-- Clic droit sur un joueur -> « Noter ce joueur »
---------------------------------------------------------------------------
-- (le menu du chat est « FRIEND » : clic droit sur un pseudo dans n'importe quel canal)
local function MenuLabel(key)
    local p = R.db and R.db.players[key]
    local tag = "|cff66ccffRateMe|r"
    if p and (p.rating or 0) > 0 then
        return L["%s : voir sa fiche"]:format(tag) .. " |cffffd100(" .. string.format("%.1f", p.rating) .. ")|r"
    elseif p then
        return L["%s : voir sa fiche"]:format(tag)
    end
    return L["%s : ajouter / noter ce joueur"]:format(tag)
end

local function OpenFromMenu(key, unit)
    local k, err = R:AddKey(key, unit)
    if k then ns.UI:Open(k) else Print(err) end
end

-- Client moderne : API Menu
if Menu and Menu.ModifyMenu then
    local tags = { "MENU_UNIT_PLAYER", "MENU_UNIT_PARTY", "MENU_UNIT_RAID_PLAYER", "MENU_UNIT_RAID", "MENU_UNIT_FRIEND",
        "MENU_UNIT_TARGET", "MENU_UNIT_FOCUS", "MENU_UNIT_GUILD", "MENU_UNIT_COMMUNITIES_GUILD_MEMBER",
        "MENU_UNIT_COMMUNITIES_WOW_MEMBER", "MENU_UNIT_CHAT_ROSTER" }
    for _, tag in ipairs(tags) do
        Menu.ModifyMenu(tag, function(_, root, ctx)
            if not ctx or not R.db then return end
            if ctx.unit and R:UnitIsEnemyFaction(ctx.unit) then return end
            local key = (ctx.unit and R:UnitKey(ctx.unit)) or R:FullName(ctx.name, ctx.server)
            if not key or R:IsMe(key) then return end
            root:CreateDivider()
            root:CreateButton(MenuLabel(key), function() OpenFromMenu(key, ctx.unit) end)
        end)
    end
end

-- Ancien client : menus UIDropDownMenu (UnitPopup_ShowMenu)
if type(UnitPopup_ShowMenu) == "function" and hooksecurefunc then
    local WHICH = { PLAYER = true, PARTY = true, RAID_PLAYER = true, RAID = true, FRIEND = true, TARGET = true,
        FOCUS = true, GUILD = true, CHAT_ROSTER = true, COMMUNITIES_GUILD_MEMBER = true, COMMUNITIES_WOW_MEMBER = true }
    hooksecurefunc(_G, "UnitPopup_ShowMenu", function(dropdown, which, unit, name)
        if not R.db or not WHICH[which] or (UIDROPDOWNMENU_MENU_LEVEL or 1) ~= 1 then return end
        if unit and UnitExists(unit) and R:UnitIsEnemyFaction(unit) then return end
        local key = (unit and R:UnitKey(unit))
            or R:FullName(name or (dropdown and (dropdown.chatTarget or dropdown.name)), dropdown and dropdown.server)
        if not key or R:IsMe(key) then return end
        local info = UIDropDownMenu_CreateInfo()
        info.text = MenuLabel(key)
        info.notCheckable = true
        info.func = function() OpenFromMenu(key, unit) end
        UIDropDownMenu_AddButton(info, 1)
    end)
end

-- Ctrl + clic sur un pseudo dans le chat -> sa fiche (marche sur tous les clients)
if type(SetItemRef) == "function" and hooksecurefunc then
    hooksecurefunc(_G, "SetItemRef", function(link, _, button)
        if not R.db or button ~= "LeftButton" or not (IsControlKeyDown and IsControlKeyDown()) then return end
        local name = type(link) == "string" and link:match("^player:([^:]+)")
        if not name then return end
        OpenFromMenu(R:FullName(name))
    end)
end

---------------------------------------------------------------------------
-- Commandes
---------------------------------------------------------------------------
function RateMe_OnCompartmentClick() ns.UI:Toggle() end

SLASH_RATEME1 = "/rate"
SLASH_RATEME2 = "/rateme"
SLASH_RATEME3 = "/ren"
SlashCmdList.RATEME = function(msg)
    local cmd, rest = (msg or ""):match("^(%S*)%s*(.-)$")
    cmd = (cmd or ""):lower()
    local s = R.db.settings
    if cmd == "" then
        ns.UI:Toggle()
    elseif cmd == "cible" or cmd == "note" then
        local key = R:UnitKey("target")
        if not key then return Print(L["cible un joueur d'abord."]) end
        local p = R:Ensure(key)
        R:FillFromUnit(p, "target", key)
        local n, text = rest:match("^(%d)%s*(.-)$")
        if n then
            R:SetRating(key, tonumber(n))
            if text ~= "" then R:SetNote(key, text) end
            Print(L["%s noté %s"]:format(key, R:Stars(tonumber(n))))
        else
            ns.UI:Open(key)
        end
    elseif R:FindCriterion(cmd) then
        -- /rate skill 4 : note un critère de ta cible
        local c = R:FindCriterion(cmd)
        local key = R:UnitKey("target")
        if not key then return Print(L["cible un joueur d'abord."]) end
        R:FillFromUnit(R:Ensure(key), "target", key)
        local n = tonumber(rest:match("^(%d)")) or 0
        R:SetCriterion(key, c.key, n)
        Print(L["%s - %s : %s"]:format(key, L[c.label], n > 0 and R:Stars(n) or L["effacé"]))
    elseif cmd == "ajout" or cmd == "ajouter" or cmd == "add" then
        if rest == "" then return ns.UI:OpenAdd() end
        local key, err = R:AddByName(rest)
        if not key then return Print(err) end
        ns.UI:Open(key)
    elseif cmd == "export" or cmd == "partager" then
        ns.UI:OpenShare("export")
    elseif cmd == "import" then
        ns.UI:OpenShare("import")
    elseif cmd == "oublieami" then
        if rest == "" then return Print(L["usage : /rate oublieami <nom de l'ami>"]) end
        Print(L["%d avis de %s supprimés."]:format(R:ForgetFriend(rest), rest))
    elseif cmd == "plates" or cmd == "nameplates" then
        local modes = { all = "bad", bad = "off", off = "all" }
        local want = rest:lower()
        s.plates = (want == "all" or want == "bad" or want == "off") and want or modes[s.plates] or "all"
        if ns.Plates then ns.Plates:RefreshAll() end
        local desc = { all = "tout (étoiles + flags)", bad = "seulement les joueurs signalés", off = "désactivé" }
        Print(L["résumé sur les nameplates : %s"]:format(L[desc[s.plates]]))
    elseif cmd == "popup" then
        if rest == "test" then return ns.GroupRate:ShowCurrent() end
        s.popup = not s.popup
        Print(L["popup « Noter ton groupe » : %s"]:format(s.popup and "ON" or "OFF"))
    elseif cmd == "chat" then
        s.chat = not s.chat
        Print(L["icônes dans le chat : %s"]:format(s.chat and "ON" or "OFF"))
    elseif cmd == "butin" or cmd == "loot" then
        s.lootlog = not s.lootlog
        Print(L["journal du butin : %s"]:format(s.lootlog and "ON" or "OFF"))
    elseif cmd == "minimap" then
        s.minimap = not s.minimap
        if ns.Minimap then ns.Minimap:Update() end
        Print(L["bouton minimap : %s"]:format(s.minimap and "ON" or "OFF"))
    elseif cmd == "vus" then
        s.trackSeen = not s.trackSeen
        Print(L["suivi des joueurs juste vus (survol/cible) : %s"]:format(s.trackSeen and "ON" or "OFF"))
    elseif cmd == "tooltip" then
        s.tooltip = not s.tooltip
        Print(L["note dans l'infobulle : %s"]:format(s.tooltip and "ON" or "OFF"))
    elseif cmd == "purge" then
        local days = tonumber(rest) or s.pruneDays
        Print(L["%d fiches vides de plus de %s j supprimées."]:format(R:Prune(days), days))
    elseif cmd == "auto" then
        s.pruneDays = tonumber(rest) or 0
        Print(L["suppression auto des fiches vides : %s"]:format(
            s.pruneDays > 0 and L["après %s jour(s)"]:format(s.pruneDays) or L["désactivée"]))
    elseif cmd == "sync" then
        if rest == "on" or rest == "off" then s.sync = (rest == "on") end
        Print(L["partage auto avec les amis : %s"]:format(s.sync and "ON" or "OFF")
            .. (s.sync and s.syncGuild and (" " .. L["(+ guilde)"]) or ""))
        if ns.Sync then ns.Sync:OnSettingChanged() end
    elseif cmd == "lang" or cmd == "language" or cmd == "langue" then
        local NAMES = { fr = "Français", en = "English" }
        local want = rest:lower()
        if want == "" then
            Print(L["langue : %s (réglage : %s)"]:format(NAMES[ns.lang], s.lang or "auto"))
            Print(L["choix : /rate lang auto | fr | en  (auto = langue du client)"])
        elseif want == "auto" or want == "fr" or want == "en" then
            s.lang = want              -- appliqué au prochain /reload (voir Locale.lua)
            Print(L["langue : %s (réglage : %s)"]:format(NAMES[ns.ResolveLang(want)], want))
            Print(L["tape /reload pour appliquer la nouvelle langue."])
        else
            Print(L["usage : /rate lang [auto|fr|en]"])
        end
    else
        Print(L["commandes :"])
        Print(L["  /rate - ouvrir la liste"])
        Print(L["  /rate ajout [nom] - ajouter un joueur par son nom (ou clic droit / Ctrl+clic sur son pseudo dans le chat)"])
        Print(L["  /rate note [1-5] [texte] - noter ta cible (sans chiffre : ouvre sa fiche)"])
        Print(L["  /rate skill|friendly|fiable|teamplay|ambiance [1-5] - noter un critère de ta cible"])
        Print(L["  /rate export | import - partager tes avis avec tes amis"])
        Print(L["  /rate oublieami <nom> - supprimer les avis importés d'un ami"])
        Print(L["  /rate plates [all|bad|off] - résumé sur les nameplates (tout / signalés / rien)"])
        Print(L["  /rate popup - popup « Noter ton groupe » ON/OFF  (/rate popup test pour l'essayer)"])
        Print(L["  /rate chat - icônes devant les messages ON/OFF"])
        Print(L["  /rate butin - journal du butin ON/OFF"])
        Print(L["  /rate minimap - afficher/masquer le bouton de la minimap"])
        Print(L["  /rate vus - activer/désactiver le suivi survol/cible"])
        Print(L["  /rate tooltip - afficher/masquer la note dans l'infobulle"])
        Print(L["  /rate purge [jours] - supprimer maintenant les fiches vides"])
        Print(L["  /rate auto [jours] - délai avant suppression des fiches vides (défaut 1, 0 = jamais)"])
        Print(L["  /rate lang [auto|fr|en] - langue de l'addon (auto = celle du client)"])
        Print(L["  /rate sync [on|off] - partage auto avec tes amis (sans argument : état + envoi)"])
    end
end
