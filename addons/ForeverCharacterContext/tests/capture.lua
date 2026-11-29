-- Behavioral smoke test against simulated WoW APIs; no interaction with the game.
local handler
function CreateFrame() return { RegisterEvent = function() end, SetScript = function(_, _, fn) handler = fn end } end
C_Timer = { After = function(_, fn) fn() end, NewTicker = function() end }
SlashCmdList = {}
Enum = { BagIndex = { ReagentBag = 5, CharacterBankTab_1 = 12 } }
function time() return 1795809000 end
function UnitName() return "ExampleCharacter" end
function GetRealmName() return "ExampleRealm" end
function UnitClass() return "사냥꾼", "HUNTER" end
function UnitRace() return "나이트 엘프", "NightElf" end
function UnitLevel() return 46 end
function GetMoney() return 123456 end
function GetZoneText() return "타나리스" end
function GetSubZoneText() return "가젯잔" end
function GetInventoryItemID(_, slot) if slot == 16 then return 123 end end
function GetInventoryItemLink(_, slot) if slot == 16 then return "item:123" end end
function GetItemInfo(id) return '테스트 "장비"', "item:123", 3, 45 end
C_Map = {
    GetBestMapForUnit = function() return 1446 end,
    GetPlayerMapPosition = function() return { GetXY = function() return 0.51, 0.29 end } end,
    GetMapInfo = function() return { name = "타나리스" } end,
}
C_Container = {
    GetContainerNumSlots = function(b) if b == 0 then return 16 elseif b == 1 then return 12 elseif b == 5 then return 14 elseif b == 12 then return 24 else return 0 end end,
    GetContainerNumFreeSlots = function(b) if b == 0 then return 15, 0 else return 8, 1 end end,
    GetContainerItemInfo = function(b, s)
        if b == 0 and s == 1 then return { itemID = 7442, stackCount = 1, isBound = true } end
        if b == 1 and s <= 4 then return { itemID = 2516, stackCount = s == 4 and 154 or 200 } end
        if b == 5 and s == 1 then return { itemID = 8170, stackCount = 2 } end
    end,
}
C_QuestLog = {
    GetNumQuestLogEntries = function() return 2 end,
    GetInfo = function(i) if i == 1 then return { title = "어둠의 해안", isHeader = true }
        else return { questID = 17, title = "울다만에서 재료 찾기", level = 42 } end end,
    GetQuestObjectives = function() return { { text = "버섯 3/12", numFulfilled = 3, numRequired = 12, finished = false } } end,
    IsComplete = function() return false end,
    GetAllCompletedQuestIDs = function() return { 2078, 1139 } end,
}
assert(loadfile("addon/ForeverCharacterContext/Context.lua"))()
handler(nil, "ADDON_LOADED", "ForeverCharacterContext")
handler(nil, "PLAYER_LOGIN")
handler(nil, "BANKFRAME_OPENED")
handler(nil, "BANKFRAME_CLOSED")
handler(nil, "ENCOUNTER_END", 1, "테스트 보스", 1, 5, 1)
handler(nil, "PLAYER_LOGOUT")
assert(ForeverCharacterContextDB.snapshotJson:find('ExampleCharacter', 1, true))
assert(ForeverCharacterContextDB.snapshotJson:find('"numFulfilled":3', 1, true))
assert(ForeverCharacterContextDB.snapshotJson:find('"totalSlots":12', 1, true))
assert(ForeverCharacterContextDB.snapshotJson:find('"success":1', 1, true))
assert(ForeverCharacterContextDB.bankSnapshotJson)
assert(ForeverCharacterContextDB.snapshotJson:find('"bagID":5', 1, true))
assert(not ForeverCharacterContextDB.bankSnapshotJson:find('"bagID":5', 1, true))
assert(ForeverCharacterContextDB.bankSnapshotJson:find('"bagID":12', 1, true))
print("SNAPSHOT:" .. ForeverCharacterContextDB.snapshotJson)
-- An unavailable API must not be represented as an empty completion list.
C_QuestLog.GetAllCompletedQuestIDs = nil
handler(nil, "QUEST_TURNED_IN", 17)
assert(not ForeverCharacterContextDB.snapshotJson:find('"completedQuests":%['))
-- A bad section must be reported and must not kill the entire capture.
C_QuestLog.GetInfo = function() error("simulated quest API failure") end
handler(nil, "QUEST_LOG_UPDATE")
assert(ForeverCharacterContextDB.snapshotJson:find('simulated quest API failure', 1, true))
assert(ForeverCharacterContextDB.snapshotJson:find('"character"', 1, true))
print("PASS: inventory slots, quest progress, equipment, bank cache, encounters, unavailable API, failure isolation")
