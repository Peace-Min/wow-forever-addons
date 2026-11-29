-- Local only: no network, addon messages, automation or changes to other addons.
local VERSION = "0.1.1"
local frame = CreateFrame("Frame")
local ready, pending, bankOpen = false, false, false
local bankCache, completedCache, errors = nil, nil, {}
local function call(fn, ...)
    if type(fn) ~= "function" then return nil end
    local ok, a, b, c, d = pcall(fn, ...)
    if ok then return a, b, c, d end
    return nil
end
local function plain(v, depth)
    if type(issecretvalue) == "function" and issecretvalue(v) then return nil end
    local t = type(v)
    if t == "string" or t == "boolean" then return v end
    if t == "number" and v == v and math.abs(v) < math.huge then return v end
    if t ~= "table" or (depth or 0) > 10 then return nil end
    local out = {}
    for k, x in pairs(v) do
        if type(k) == "number" or type(k) == "string" then out[k] = plain(x, (depth or 0) + 1) end
    end
    return out
end
local function quote(v)
    return '"' .. v:gsub('[%z\1-\31\\"]', function(c)
        return string.format('\\u%04x', string.byte(c))
    end) .. '"'
end
local function json(v)
    local t = type(v)
    if t == "nil" then return "null" end
    if t == "string" then return quote(v) end
    if t == "number" or t == "boolean" then return tostring(v) end
    local n, count, array = #v, 0, true
    for k in pairs(v) do count = count + 1; if type(k) ~= "number" or k < 1 or k > n or k % 1 ~= 0 then array = false end end
    local out = {}
    if array and n == count then
        for i = 1, n do out[i] = json(v[i]) end
        return '[' .. table.concat(out, ',') .. ']'
    end
    for k, x in pairs(v) do out[#out + 1] = quote(tostring(k)) .. ':' .. json(x) end
    table.sort(out)
    return '{' .. table.concat(out, ',') .. '}'
end
local function section(name, fn)
    local ok, result = pcall(fn)
    if ok then errors[name] = nil; return plain(result) end
    errors[name] = tostring(result)
    return nil
end
local function character()
    local className, classToken = UnitClass("player")
    local raceName, raceToken = UnitRace("player")
    local health = call(UnitHealth, "player")
    local powerType, powerToken = call(UnitPowerType, "player")
    return { name = UnitName("player"), realm = GetRealmName(), guid = call(UnitGUID, "player"),
        level = UnitLevel("player"), class = className, classToken = classToken, race = raceName,
        raceToken = raceToken, faction = call(UnitFactionGroup, "player"), sex = call(UnitSex, "player"),
        moneyCopper = call(GetMoney), xp = call(UnitXP, "player"), xpMax = call(UnitXPMax, "player"),
        restedXP = call(GetXPExhaustion), health = health, healthMax = call(UnitHealthMax, "player"),
        power = call(UnitPower, "player"), powerMax = call(UnitPowerMax, "player"), powerType = powerType,
        powerToken = powerToken, dead = call(UnitIsDeadOrGhost, "player"), inCombat = call(UnitAffectingCombat, "player") }
end
local function location()
    local C = C_Map or {}
    local id = call(C.GetBestMapForUnit, "player")
    local pos = id and call(C.GetPlayerMapPosition, id, "player")
    local x, y
    if pos then x, y = pos:GetXY() end
    local inside, instanceType = call(IsInInstance)
    return { mapID = id, x = x, y = y, zone = call(GetZoneText), subzone = call(GetSubZoneText),
        indoors = call(IsIndoors), inInstance = inside, instanceType = instanceType,
        instanceName = call(GetInstanceInfo), facing = call(GetPlayerFacing), mapInfo = id and call(C.GetMapInfo, id) }
end
local function item(id, link)
    if not id then return {} end
    local info = C_Item or {}
    local name, itemLink, quality, level = call(info.GetItemInfo or GetItemInfo, link or id)
    local stats = call(info.GetItemStats or GetItemStats, link or itemLink or "")
    return { itemID = id, name = name, link = link or itemLink, quality = quality, itemLevel = level, stats = stats }
end
local function equipment()
    local out = {}
    for slot = 0, 23 do
        local id = call(GetInventoryItemID, "player", slot)
        local row = item(id, call(GetInventoryItemLink, "player", slot))
        row.slot = slot
        row.durability, row.durabilityMax = call(GetInventoryItemDurability, slot)
        out[#out + 1] = row
    end
    return out
end
local function bags(ids)
    local C = C_Container or {}
    if type(C.GetContainerNumSlots) ~= "function" or type(C.GetContainerItemInfo) ~= "function" then return nil end
    local out = {}
    for _, bag in ipairs(ids) do
        local slots = call(C.GetContainerNumSlots, bag)
        if type(slots) == "number" and slots > 0 then
            local free, family = call(C.GetContainerNumFreeSlots, bag)
            local row = { bagID = bag, name = call(C.GetBagName, bag), totalSlots = slots, freeSlots = free, family = family, items = {} }
            for slot = 1, slots do
                local info = call(C.GetContainerItemInfo, bag, slot)
                if type(info) == "table" and info.itemID then
                    local entry = item(info.itemID, info.hyperlink)
                    entry.slot, entry.count, entry.bound, entry.quality = slot, info.stackCount, info.isBound, info.quality
                    entry.questInfo = call(C.GetContainerItemQuestInfo, bag, slot)
                    row.items[#row.items + 1] = entry
                end
            end
            out[#out + 1] = row
        end
    end
    return out
end
local function quests()
    local C = C_QuestLog or {}
    if type(C.GetNumQuestLogEntries) ~= "function" or type(C.GetInfo) ~= "function" then return nil end
    local out, header = {}, nil
    for i = 1, C.GetNumQuestLogEntries() do
        local info = C.GetInfo(i)
        if info and info.isHeader then header = info.title end
        if info and not info.isHeader and info.questID and info.questID > 0 then
            out[#out + 1] = { questID = info.questID, title = info.title, level = info.level, header = header,
                complete = call(C.IsComplete, info.questID), objectives = call(C.GetQuestObjectives, info.questID),
                timeLeft = call(C.GetTimeLeft, info.questID), frequency = info.frequency, isTask = info.isTask }
        end
    end
    return out
end
local function talents()
    local C = C_Traits or {}
    local id = call(C_ClassTalents and C_ClassTalents.GetActiveConfigID)
    if not id then
        local S = C_SpecializationInfo or {}
        local group = call(S.GetActiveSpecGroup)
        id = group and call(S.GetCombatConfigIDForSpecGroup, group)
    end
    local config = id and call(C.GetConfigInfo, id)
    if not config then return nil end
    local trees = {}
    for _, treeID in ipairs(config.treeIDs or {}) do
        local tree = { treeID = treeID, groups = call(C.GetGroupDisplayInfoByTreeID, treeID), nodes = {} }
        for _, nodeID in ipairs(call(C.GetTreeNodes, treeID) or {}) do
            local n = call(C.GetNodeInfo, id, nodeID)
            if n and ((n.ranksPurchased or 0) > 0 or (n.activeRank or 0) > 0) then
                local eID = n.activeEntry and n.activeEntry.entryID
                local entry = eID and call(C.GetEntryInfo, id, eID)
                local def = entry and call(C.GetDefinitionInfo, entry.definitionID)
                tree.nodes[#tree.nodes + 1] = { nodeID = nodeID, info = n, definition = def }
            end
        end
        trees[#trees + 1] = tree
    end
    return { configID = id, trees = trees }
end
local function reputations()
    local C = C_Reputation or {}
    local n = call(C.GetNumFactions or GetNumFactions)
    if not n then return nil end
    local out = {}
    for i = 1, n do
        local info = call(C.GetFactionDataByIndex, i)
        if info then out[#out + 1] = info end
    end
    return { visibleEntriesOnly = true, entries = out }
end
local function pet()
    if not call(UnitExists, "pet") then return { present = false } end
    local family = call(UnitCreatureFamily, "pet")
    return { present = true, name = call(UnitName, "pet"), level = call(UnitLevel, "pet"), family = family,
        health = call(UnitHealth, "pet"), healthMax = call(UnitHealthMax, "pet"),
        happiness = call(GetPetHappiness), xp = call(GetPetExperience), spells = call(GetNumPetSpells) }
end
local function spellbook()
    local C = C_SpellBook or {}
    local count = call(C.GetNumSpellBookSkillLines)
    if type(count) ~= "number" or type(C.GetSpellBookItemInfo) ~= "function" then return nil end
    local bank = Enum and Enum.SpellBookSpellBank and Enum.SpellBookSpellBank.Player
    if not bank then return nil end
    local out = {}
    for i = 1, count do
        local line = call(C.GetSpellBookSkillLineInfo, i)
        if line then
            local row = { line = line, spells = {} }
            for j = 1, (line.numSpellBookItems or 0) do
                local info = call(C.GetSpellBookItemInfo, (line.itemIndexOffset or 0) + j, bank)
                if info then row.spells[#row.spells + 1] = info end
            end
            out[#out + 1] = row
        end
    end
    return out
end
local function skills()
    local n = call(GetNumSkillLines)
    if type(n) ~= "number" then return nil end
    local out = {}
    for i = 1, n do
        local name, header, expanded, rank, temp, modifier, maxRank = GetSkillLineInfo(i)
        out[#out + 1] = { name = name, isHeader = header, expanded = expanded, rank = rank, maxRank = maxRank,
            temporaryBonus = temp, modifier = modifier }
    end
    return out
end
local function uiLayout()
    local out = { uiScale = call(GetCVar, "uiScale"), useUiScale = call(GetCVar, "useUiScale"),
        physicalWidth = call(GetPhysicalScreenSize), frames = {} }
    for _, name in ipairs({ "UIParent", "WorldFrame", "MainActionBar", "MainMenuBar", "MainMenuBarArtFrame",
        "ActionButton1", "ActionButton12", "MultiBarBottomLeft", "MultiBarBottomRight", "MicroMenuContainer", "BagsBar" }) do
        local f = _G[name]
        if f and type(f.GetBottom) == "function" then
            local row = { bottom = call(f.GetBottom, f), top = call(f.GetTop, f), left = call(f.GetLeft, f),
                width = call(f.GetWidth, f), height = call(f.GetHeight, f), scale = call(f.GetScale, f),
                effectiveScale = call(f.GetEffectiveScale, f), shown = call(f.IsShown, f), anchors = {} }
            local parent = call(f.GetParent, f)
            row.parent = parent and call(parent.GetName, parent)
            for i = 1, (call(f.GetNumPoints, f) or 0) do
                local ok, point, relative, relativePoint, x, y = pcall(f.GetPoint, f, i)
                if ok then row.anchors[#row.anchors + 1] = { point = point,
                    relative = relative and call(relative.GetName, relative), relativePoint = relativePoint, x = x, y = y } end
            end
            out.frames[name] = row
        end
    end
    return out
end
local function build()
    local db = ForeverCharacterContextDB
    if not ready or type(db) ~= "table" then return end
    if not completedCache then completedCache = section("completedQuests", function()
        return call(C_QuestLog and C_QuestLog.GetAllCompletedQuestIDs)
    end) end
    if bankOpen then
        local ids, indexes = {}, Enum and Enum.BagIndex or {}
        if indexes.CharacterBankTab_1 then
            for i = 1, 20 do
                local id = indexes["CharacterBankTab_" .. i]
                if type(id) == "number" then ids[#ids + 1] = id end
            end
        else
            ids = { -1 }
            for i = 5, 11 do if i ~= indexes.ReagentBag then ids[#ids + 1] = i end end
        end
        local result = section("bank", function() return bags(ids) end)
        if result then
            bankCache = { capturedAt = time(), bags = result, scope = "personal-bank-accessible-containers" }
            db.bankSnapshotJson = json(plain(bankCache))
        end
    end
    local inventoryIDs = { 0, 1, 2, 3, 4, -2 }
    local reagentBag = Enum and Enum.BagIndex and Enum.BagIndex.ReagentBag
    if type(reagentBag) == "number" then inventoryIDs[#inventoryIDs + 1] = reagentBag end
    local snapshot = { schema = 1, addonVersion = VERSION, capturedAt = time(),
        character = section("character", character), location = section("location", location),
        equipment = section("equipment", equipment), bags = section("bags", function() return bags(inventoryIDs) end),
        ui = section("ui", uiLayout),
        quests = section("quests", quests), completedQuests = completedCache,
        talents = section("talents", talents), reputations = section("reputations", reputations),
        pet = section("pet", pet), bank = bankCache, encounters = db.encounters or {},
        spellbook = section("spellbook", spellbook), skills = section("skills", skills),
        stats = section("stats", function()
            local s = { armor = call(UnitArmor, "player"), attackPower = call(UnitAttackPower, "player"),
                rangedAttackPower = call(UnitRangedAttackPower, "player"), crit = call(GetCritChance), rangedCrit = call(GetRangedCritChance), attributes = {} }
            for i = 1, 5 do local base, effective = call(UnitStat, "player", i); s.attributes[i] = { base = base, effective = effective } end
            return s
        end), errors = errors }
    snapshot.coverage = { completedQuests = type(completedCache) == "table", activeQuests = type(snapshot.quests) == "table",
        bags = type(snapshot.bags) == "table", equipment = type(snapshot.equipment) == "table",
        talents = type(snapshot.talents) == "table", spellbook = type(snapshot.spellbook) == "table",
        skills = type(snapshot.skills) == "table", bankRequiresOpen = true,
        missing = { "mail", "auction-market", "other-characters", "unvisited-bank", "server-internal-data" } }
    local text = json(plain(snapshot))
    db.snapshotJson, db.updatedAt, db.version, db.lastError = text, snapshot.capturedAt, VERSION, nil
end
local function capture()
    local ok, err = pcall(build)
    if not ok and type(ForeverCharacterContextDB) == "table" then ForeverCharacterContextDB.lastError = tostring(err) end
end
local function soon()
    if pending then return end
    pending = true
    C_Timer.After(1, function() pending = false; capture() end)
end
frame:SetScript("OnEvent", function(_, event, ...)
    local name = ...
    if event == "ADDON_LOADED" then
        if name ~= "ForeverCharacterContext" then return end
        ForeverCharacterContextDB = ForeverCharacterContextDB or {}
        return
    end
    if event == "PLAYER_LOGIN" then
        ready = true
        -- Bank persists as JSON in its own field; no need for a JSON parser in game.
        soon()
    elseif event == "PLAYER_LOGOUT" then capture()
    elseif event == "ENCOUNTER_END" then
        local id, label, difficulty, size, success = ...
        local db = ForeverCharacterContextDB
        if ready and db then
            db.encounters = db.encounters or {}
            db.encounters[#db.encounters + 1] = { encounterID = id, name = label, difficulty = difficulty,
                groupSize = size, success = success, at = time(), instance = call(GetInstanceInfo) }
            if #db.encounters > 200 then table.remove(db.encounters, 1) end
        end
        soon()
    elseif event == "QUEST_TURNED_IN" then completedCache = nil; soon()
    elseif event == "BANKFRAME_OPENED" then bankOpen = true; soon()
    elseif event == "BANKFRAME_CLOSED" then capture(); bankOpen = false
    else soon() end
end)
for _, event in ipairs({ "ADDON_LOADED", "PLAYER_LOGIN", "PLAYER_LOGOUT", "PLAYER_LEVEL_UP", "PLAYER_EQUIPMENT_CHANGED",
    "QUEST_LOG_UPDATE", "QUEST_TURNED_IN", "BAG_UPDATE_DELAYED", "ZONE_CHANGED_NEW_AREA", "ZONE_CHANGED",
    "PLAYER_MONEY", "PLAYER_TALENT_UPDATE", "TRAIT_CONFIG_UPDATED", "UNIT_PET", "BANKFRAME_OPENED", "BANKFRAME_CLOSED",
    "ENCOUNTER_END", "SPELLS_CHANGED", "SKILL_LINES_CHANGED" }) do
    pcall(frame.RegisterEvent, frame, event)
end
if C_Timer and C_Timer.NewTicker then C_Timer.NewTicker(30, function() if ready then capture() end end) end
SLASH_FOREVERCHARACTERCONTEXT1 = "/fcc"
SlashCmdList.FOREVERCHARACTERCONTEXT = function()
    capture()
    print("|cff66ccff캐릭터 기록:|r 메모리 갱신 완료. /reload 또는 로그아웃 후 Codex에서 파일을 읽을 수 있습니다.")
end
