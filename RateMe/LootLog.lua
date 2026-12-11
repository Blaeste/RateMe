-- RateMe : journal du butin (qui a fait Need/Greed, qui a gagné quoi) = preuves pour les flags
local ADDON, ns = ...
local L = ns.L
local R = ns.R
local Loot = {}
ns.Loot = Loot

local MAX_ENTRIES = 25        -- par joueur
local MIN_QUALITY = 2         -- vert et plus

local function isSecret(v) return issecretvalue and issecretvalue(v) or false end

-- Transforme un format Blizzard ("%s receives loot: %s.") en motif Lua ancré
local function ToPattern(fmt)
    if type(fmt) ~= "string" then return nil end
    local p = fmt:gsub("%%%d%$s", "\001"):gsub("%%%d%$d", "\002"):gsub("%%s", "\001"):gsub("%%d", "\002")
    p = p:gsub("([%(%)%.%[%]%*%+%-%?%^%$%%])", "%%%1")
    p = p:gsub("\001", "(.-)"):gsub("\002", "(%%d+)")
    return "^" .. p .. "$"
end

-- { motif, type, index du nom, index de l'objet }
local PATTERNS = {}
local function Add(fmt, kind, iName, iItem)
    local p = ToPattern(fmt)
    if p then PATTERNS[#PATTERNS + 1] = { p, kind, iName, iItem } end
end
Add(_G.LOOT_ROLL_WON, "won", 1, 2)
Add(_G.LOOT_ROLL_NEED, "need", 1, 2)
Add(_G.LOOT_ROLL_GREED, "greed", 1, 2)
Add(_G.LOOT_ROLL_DISENCHANT, "de", 1, 2)
Add(_G.LOOT_ITEM_MULTIPLE, "loot", 1, 2)
Add(_G.LOOT_ITEM, "loot", 1, 2)

-- libellés en français (clés de traduction) : traduits à l'affichage dans EntryText
Loot.KIND_LABEL = { won = "a gagné", need = "Need sur", greed = "Greed sur", de = "Désenchanter sur", loot = "a looté" }
Loot.KIND_COLOR = { won = "|cffffd100", need = "|cffff7070", greed = "|cff70c0ff", de = "|cffc080ff", loot = "|cffcccccc" }

local QUALITY_BY_COLOR = {
    ["9d9d9d"] = 0, ["ffffff"] = 1, ["1eff00"] = 2, ["0070dd"] = 3, ["a335ee"] = 4, ["ff8000"] = 5, ["e6cc80"] = 6,
}
local function Quality(link)
    local q = GetItemInfo and select(3, GetItemInfo(link))
    if q then return q end
    local color = link:match("|c%x%x(%x%x%x%x%x%x)")
    return color and QUALITY_BY_COLOR[color:lower()] or 1
end

function Loot:Record(name, kind, link)
    name = name:gsub("|Hplayer:([^|:]+)[^|]*|h.-|h", "%1")   -- au cas où le nom est un lien joueur
    local key = R:FullName(name)
    if not key or R:IsMe(key) then return end
    -- on ne garde que les membres du groupe (pas les inconnus de la zone)
    if not R.roster[key] then return end
    if Quality(link) < MIN_QUALITY then return end
    local p = R:Ensure(key)
    p.loot = p.loot or {}
    -- un gagnant « reçoit » aussi l'objet juste après : on évite le doublon
    local last = p.loot[1]
    if kind == "loot" and last and last.kind == "won" and last.item == link and time() - last.t < 30 then return end
    table.insert(p.loot, 1, { t = time(), kind = kind, item = link, zone = GetRealZoneText() })
    while #p.loot > MAX_ENTRIES do table.remove(p.loot) end
    R:Changed()
end

function Loot:OnMessage(msg)
    if not msg or isSecret(msg) or not R.db.settings.lootlog then return end
    for _, pat in ipairs(PATTERNS) do
        local a, b = msg:match(pat[1])
        if a then
            local caps = { a, b }
            local name, link = caps[pat[3]], caps[pat[4]]
            if name and link and link:find("|Hitem:", 1, true) then
                self:Record(name, pat[2], link)
            end
            return
        end
    end
end

-- Texte court d'une entrée : "12/11 · Need sur [Épée] · Mortemines"
function Loot:EntryText(e)
    local label = self.KIND_LABEL[e.kind]
    return string.format("|cff8f94a8%s|r  %s%s|r %s", date(L["%d/%m %H:%M"], e.t),
        self.KIND_COLOR[e.kind] or "", label and L[label] or e.kind, e.item)
end

local f = CreateFrame("Frame")
f:RegisterEvent("CHAT_MSG_LOOT")
f:SetScript("OnEvent", function(_, _, msg) Loot:OnMessage(msg) end)
