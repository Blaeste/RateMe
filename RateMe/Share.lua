-- RateMe : export / import des avis pour les partager entre amis
-- Format : "RM1:" .. base64(texte) .. ":" .. checksum
-- On n'exporte QUE ses propres avis ; les avis importés sont rangés à part (p.shared[auteur]).
local ADDON, ns = ...
local L = ns.L
local R = ns.R

---------------------------------------------------------------------------
-- Base64 + checksum (pur Lua, sans librairie)
---------------------------------------------------------------------------
local B64 = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
local B64INV = {}
for i = 1, 64 do B64INV[B64:byte(i)] = i - 1 end
local floor = math.floor

local function b64enc(data)
    local out = {}
    for i = 1, #data, 3 do
        local a, b, c = data:byte(i, i + 2)
        local n = a * 65536 + (b or 0) * 256 + (c or 0)
        local c1, c2, c3, c4 = floor(n / 262144) % 64, floor(n / 4096) % 64, floor(n / 64) % 64, n % 64
        out[#out + 1] = B64:sub(c1 + 1, c1 + 1) .. B64:sub(c2 + 1, c2 + 1)
            .. (b and B64:sub(c3 + 1, c3 + 1) or "=") .. (c and B64:sub(c4 + 1, c4 + 1) or "=")
    end
    return table.concat(out)
end

local function b64dec(s)
    local out = {}
    for i = 1, #s, 4 do
        local c1, c2, c3, c4 = s:byte(i, i + 3)
        local v1, v2 = B64INV[c1], B64INV[c2]
        if not v1 or not v2 then return nil end
        local v3, v4 = c3 and B64INV[c3], c4 and B64INV[c4]
        local n = v1 * 262144 + v2 * 4096 + (v3 or 0) * 64 + (v4 or 0)
        out[#out + 1] = string.char(floor(n / 65536) % 256)
        if v3 then out[#out + 1] = string.char(floor(n / 256) % 256) end
        if v4 then out[#out + 1] = string.char(n % 256) end
    end
    return table.concat(out)
end

local function checksum(s)
    local h = 0
    for i = 1, #s do h = (h * 31 + s:byte(i)) % 16777216 end
    return h
end

local function esc(s) return ((s or ""):gsub("\t", " "):gsub("\n", "\\n")) end
local function unesc(s) return ((s or ""):gsub("\\n", "\n")) end
local function split(line, sep)
    local t = {}
    for field in (line .. sep):gmatch("(.-)" .. sep) do t[#t + 1] = field end
    return t
end
local function short(author) return R.ShortName(author) end
local function first(author) return (author:match("^[^-]+") or author):lower() end

---------------------------------------------------------------------------
-- Avis des amis : helpers utilisés partout (liste, alertes, nameplates...)
---------------------------------------------------------------------------
-- Avis d'un ami considéré comme « mauvais » ? (R.FLAGS peut changer : étiquettes perso)
local function ShareIsBad(s)
    if s.avoid then return true end
    if s.flags then
        for _, f in ipairs(R.FLAGS) do
            if f.bad and s.flags[f.key] then return true end
        end
    end
    return false
end

-- Liste des amis qui ont signalé ce joueur
function R:SharedReporters(p)
    local list = {}
    if p.shared then
        for author, s in pairs(p.shared) do
            if ShareIsBad(s) then list[#list + 1] = short(author) end
        end
        table.sort(list)
    end
    return list
end

-- Signalé par moi OU par un ami
function R:IsFlagged(p)
    return p.avoid or self:HasBadFlag(p) or #self:SharedReporters(p) > 0
end

-- Libellés des mauvais flags venant des amis (sans doublon avec les miens), déjà traduits pour l'affichage
-- (seules les clés de flags voyagent dans les codes d'import ; les libellés viennent de R.FLAGS)
function R:SharedBadLabels(p)
    local seen, labels = {}, {}
    if p.flags then for k in pairs(p.flags) do seen[k] = true end end
    if p.shared then
        for _, s in pairs(p.shared) do
            if s.avoid and not seen.avoid and not p.avoid then
                seen.avoid = true
                labels[#labels + 1] = L["À éviter"]
            end
            for _, f in ipairs(R.FLAGS) do
                if f.bad and s.flags and s.flags[f.key] and not seen[f.key] then
                    seen[f.key] = true
                    labels[#labels + 1] = R:FlagLabel(f)
                end
            end
        end
    end
    return labels
end

-- Résumé d'une ligne par ami : "Paul : 4.0 · Ninja loot · « texte »" (texte affiché, traduit)
function R:SharedLines(p)
    local lines = {}
    if not p.shared then return lines end
    local authors = {}
    for a in pairs(p.shared) do authors[#authors + 1] = a end
    table.sort(authors)
    for _, a in ipairs(authors) do
        local s = p.shared[a]
        local parts = {}
        if (s.rating or 0) > 0 then parts[#parts + 1] = "|cffffd100" .. s.rating .. "|r" end
        if s.avoid then parts[#parts + 1] = "|cffff5555" .. L["À éviter"] .. "|r" end
        for _, f in ipairs(R.FLAGS) do
            if s.flags and s.flags[f.key] then
                parts[#parts + 1] = R:FlagHex(f) .. R:FlagLabel(f) .. "|r"
            end
        end
        if s.note then parts[#parts + 1] = "|cffcccccc" .. L["« %s »"]:format((s.note:gsub("\n", " "))) .. "|r" end
        lines[#lines + 1] = L["%s : %s"]:format(R:ColorName(a, "e8d8b8"), table.concat(parts, " · "))
    end
    return lines
end

---------------------------------------------------------------------------
-- Une ligne = une fiche (même format pour les codes d'import et le partage auto, Sync.lua)
-- key \t class \t race \t raceFile \t faction \t level \t guild \t ratings(k=v,..) \t flags(k,..) \t avoid \t note \t rating
---------------------------------------------------------------------------
local MAX_LINE = 4000       -- au-delà : ligne ignorée (code trafiqué)

local function HasOwnOpinion(p)
    return (p.rating or 0) > 0 or p.ratings or (p.note and p.note ~= "") or p.avoid or p.flags
end
R.HasOwnOpinion = function(_, p) return HasOwnOpinion(p) and true or false end

-- Ligne de partage de MA fiche `key` (seulement mes avis, jamais p.shared)
function R:BuildShareLine(key, p)
    local r, fl = {}, {}
    if p.ratings then for k, v in pairs(p.ratings) do r[#r + 1] = k .. "=" .. v end end
    if p.flags then for k in pairs(p.flags) do fl[#fl + 1] = k end end
    return table.concat({
        key, p.class or "", p.race or "", p.raceFile or "", p.faction or "", p.level or "",
        esc(p.guild), table.concat(r, ","), table.concat(fl, ","), p.avoid and "1" or "",
        esc(p.note), (not p.ratings and (p.rating or 0) > 0) and p.rating or "",
    }, "\t")
end

-- Supprime tous les avis rangés sous `author` (avant de les remplacer)
function R:ClearSharedFrom(author)
    for _, p in pairs(self.db.players) do
        if p.shared and p.shared[author] then
            p.shared[author] = nil
            if not next(p.shared) then p.shared = nil end
        end
    end
end

-- Applique une ligne reçue de `author` (auteur réel : celui du code ou l'expéditeur du message).
-- Renvoie key, nouvelle_fiche  ou  nil si la ligne est invalide (jamais d'erreur). N'appelle pas Changed.
function R:ApplyShareLine(author, stamp, line)
    if type(line) ~= "string" or line == "" or #line > MAX_LINE or type(author) ~= "string" then return nil end
    local t = split(line, "\t")
    local key = t[1]
    if not key or #key > 64 or not key:find("^[^%s%-]+%-[^%s]+$") or self:IsMe(key) then return nil end
    for i = 2, 12 do t[i] = t[i] or "" end

    local isNew = not self.db.players[key]
    local p = self:Ensure(key)
    -- infos de base si on ne les a pas déjà
    if not p.class and t[2] ~= "" and #t[2] <= 32 then p.class = t[2] end
    if not p.race and t[3] ~= "" and #t[3] <= 32 then p.race = t[3] end
    if not p.raceFile and t[4] ~= "" and #t[4] <= 32 then p.raceFile = t[4] end
    if not p.faction and (t[5] == "Alliance" or t[5] == "Horde") then p.faction = t[5] end
    local lvl = tonumber(t[6])
    if not p.level and lvl and lvl >= 1 and lvl <= 200 then p.level = floor(lvl) end
    if not p.guild and t[7] ~= "" and #t[7] <= 64 then p.guild = unesc(t[7]) end

    local s = { date = tonumber(stamp) or time() }
    if t[8] ~= "" then
        local ratings, sumR, nR = {}, 0, 0
        for k, v in t[8]:gmatch("(%w+)=(%d)") do
            v = tonumber(v)
            if v >= 1 and v <= 5 and nR < 10 and not ratings[k] then
                ratings[k] = v
                sumR, nR = sumR + v, nR + 1
            end
        end
        if nR > 0 then s.ratings, s.rating = ratings, floor(sumR / nR * 10 + 0.5) / 10 end
    else
        local r = tonumber(t[12])
        if r and r > 0 and r <= 5 then s.rating = r end
    end
    if t[9] ~= "" then
        local flags, n = {}, 0
        for k in t[9]:gmatch("[^,]+") do
            if n < 20 and k:find("^%w+$") then flags[k] = true n = n + 1 end
        end
        if n > 0 then s.flags = flags end
    end
    if t[10] == "1" then s.avoid = true end
    if t[11] ~= "" then s.note = unesc(t[11]) end

    p.shared = p.shared or {}
    p.shared[author] = s
    return key, isNew
end

---------------------------------------------------------------------------
-- Export
---------------------------------------------------------------------------
function R:Export(onlyFlagged)
    local me = self:FullName(UnitName("player"))
    local lines = { table.concat({ "RATEME", "1", me, time() }, "\t") }
    local n = 0
    for key, p in pairs(self.db.players) do
        if HasOwnOpinion(p) and (not onlyFlagged or p.avoid or self:HasBadFlag(p)) then
            lines[#lines + 1] = self:BuildShareLine(key, p)
            n = n + 1
        end
    end
    if n == 0 then return nil, 0 end
    local body = table.concat(lines, "\n")
    return "RM1:" .. b64enc(body) .. ":" .. checksum(body), n
end

---------------------------------------------------------------------------
-- Import
---------------------------------------------------------------------------
function R:Import(str)
    str = (str or ""):gsub("%s", "")
    local payload, sum = str:match("^RM1:([%w%+/=]+):(%d+)$")
    if not payload then return nil, L["Code invalide : il doit commencer par RM1: et être copié en entier."] end
    local body = b64dec(payload)
    if not body or tostring(checksum(body)) ~= sum then
        return nil, L["Code incomplet ou abîmé : recopie-le en entier."]
    end

    local records = split(body, "\n")
    local head = split(records[1] or "", "\t")
    if head[1] ~= "RATEME" or head[2] ~= "1" then return nil, L["Version de code inconnue."] end
    local author, stamp = head[3], tonumber(head[4]) or time()
    if not author or author == "" then return nil, L["Code sans auteur."] end
    if self:IsMe(author) then return nil, L["C'est ton propre code, rien à importer."] end

    -- on remplace les anciens avis de cet auteur
    self:ClearSharedFrom(author)

    local count, new = 0, 0
    for i = 2, #records do
        local key, isNew = self:ApplyShareLine(author, stamp, records[i])
        if key then
            count = count + 1
            if isNew then new = new + 1 end
        end
    end

    self.db.friends = self.db.friends or {}
    self.db.friends[author] = { date = stamp, imported = time(), count = count }
    self:Changed(true)
    return count, new, short(author)
end

-- Supprime tous les avis importés d'un ami
function R:ForgetFriend(name)
    name = (name or ""):lower()
    local removed = 0
    for _, p in pairs(self.db.players) do
        if p.shared then
            for author in pairs(p.shared) do
                if short(author):lower() == name or first(author) == name or author:lower() == name then
                    p.shared[author] = nil
                    removed = removed + 1
                end
            end
            if not next(p.shared) then p.shared = nil end
        end
    end
    if self.db.friends then
        for author in pairs(self.db.friends) do
            if short(author):lower() == name or first(author) == name or author:lower() == name then self.db.friends[author] = nil end
        end
    end
    self:Changed(true)
    return removed
end

-- exposé pour les tests
R._b64enc, R._b64dec, R._checksum = b64enc, b64dec, checksum
