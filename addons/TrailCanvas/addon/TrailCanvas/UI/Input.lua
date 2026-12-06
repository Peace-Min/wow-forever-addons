local _,NS=...
local I={};NS.Input=I
local modifiers={"CTRL","ALT","SHIFT","CTRLALT"}
local labels={CTRL="Ctrl",ALT="Alt",SHIFT="Shift",CTRLALT="Ctrl+Alt"}
local clicks={"BOTH","LEFT","RIGHT"}
local clickLabels={BOTH="좌/우클릭",LEFT="좌클릭",RIGHT="우클릭"}
BINDING_HEADER_TRAILCANVAS="TrailCanvas 경로 안내"
local actions={MAP="지도 열기",DESTINATION="지도 커서 위치를 도착지로 지정",TOGGLE="안내 시작 / 정지",UNDO="경로 되돌리기",REDO="경로 다시 실행",SAVE="현재 경로 저장",CLEAR="현재 경로 지우기",SETTINGS="설정 열기"}
for action,label in pairs(actions) do _G["BINDING_NAME_TRAILCANVAS_"..action]=label end
function I.Init()
    local s=NS.db.settings
    if not labels[s.modifier] then s.modifier="CTRL" end
    if not clickLabels[s.click] then s.click="BOTH" end
end
function I.ModifierDown()
    local s=NS.db and NS.db.settings or {};local mode=s.modifier or "CTRL"
    local ctrl=IsControlKeyDown() and true or false
    local alt=IsAltKeyDown and IsAltKeyDown() and true or false
    local shift=IsShiftKeyDown() and true or false
    if mode=="CTRLALT" then return ctrl and alt and not shift end
    return (mode=="CTRL" and ctrl and not alt and not shift) or
        (mode=="ALT" and alt and not ctrl and not shift) or
        (mode=="SHIFT" and shift and not ctrl and not alt) or false
end
function I.Matches(mouse)
    local click=NS.db.settings.click
    return I.ModifierDown() and ((mouse=="LeftButton" and click~="RIGHT") or (mouse=="RightButton" and click~="LEFT"))
end
function I.Hint()
    local s=NS.db.settings
    return (labels[s.modifier] or "Ctrl").."+"..(clickLabels[s.click] or "좌/우클릭")
end
function I.Destination()
    local p,instance,mapID=NS.Coordinates.Cursor()
    if not p then NS.Print("지도를 열고 지도 안에 커서를 놓은 뒤 목적지를 지정하세요.");return false end
    return NS.SetDestination(p,instance,mapID)
end
function I.Action(action)
    if not NS.ready then return end
    if NS.Coordinates.Try(InCombatLockdown) and action~="DESTINATION" and action~="MAP" and action~="UNDO" and action~="REDO" then NS.Print("전투가 끝난 뒤 단축키를 사용하세요.");return end
    if NS.WorldMap.drag then NS.Print("선 편집을 끝낸 뒤 단축키를 사용하세요.");return end
    if action=="DESTINATION" then I.Destination()
    elseif action=="MAP" then SlashCmdList.TRAILCANVAS("")
    elseif action=="TOGGLE" then NS.ToggleGuidance()
    elseif action=="UNDO" then NS.Undo()
    elseif action=="REDO" then NS.Redo()
    elseif action=="SAVE" then NS.SaveRoute()
    elseif action=="CLEAR" then NS.ClearRoute()
    elseif action=="SETTINGS" then I.ShowSettings() end
end
local function cycle(values,current)
    for index,value in ipairs(values) do if value==current then return values[index%#values+1] end end
    return values[1]
end
function I.ShowSettings()
    if not I.frame then
        local f=CreateFrame("Frame","TrailCanvasSettings",UIParent,"BackdropTemplate");I.frame=f
        f:SetSize(430,360);f:SetPoint("CENTER");f:SetFrameStrata("DIALOG");f:EnableMouse(true)
        f:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8",edgeFile="Interface\\Buttons\\WHITE8X8",edgeSize=1})
        f:SetBackdropColor(.08,.07,.05,.98);f:SetBackdropBorderColor(.75,.57,.28,1)
        local title=f:CreateFontString(nil,"OVERLAY","GameFontNormalLarge");title:SetPoint("TOPLEFT",20,-20);title:SetText("TrailCanvas 단축키 설정")
        local info=f:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall");info:SetPoint("TOPLEFT",20,-52)
        info:SetText("목적지 지정 조합은 아래 버튼을 눌러 변경하세요.\n키보드 단축키는 ESC → 설정 → 단축키에서\n‘TrailCanvas 경로 안내’를 찾아 지정하세요.\n기존 게임 단축키는 자동으로 변경하지 않습니다.")
        I.modifierButton=CreateFrame("Button",nil,f,"UIPanelButtonTemplate");I.modifierButton:SetSize(180,28);I.modifierButton:SetPoint("TOPLEFT",20,-125)
        I.modifierButton:SetScript("OnClick",function() NS.db.settings.modifier=cycle(modifiers,NS.db.settings.modifier);I.Refresh() end)
        I.clickButton=CreateFrame("Button",nil,f,"UIPanelButtonTemplate");I.clickButton:SetSize(180,28);I.clickButton:SetPoint("LEFT",I.modifierButton,"RIGHT",12,0)
        I.clickButton:SetScript("OnClick",function() NS.db.settings.click=cycle(clicks,NS.db.settings.click);I.Refresh() end)
        I.guideButton=CreateFrame("Button",nil,f,"UIPanelButtonTemplate");I.guideButton:SetSize(372,28);I.guideButton:SetPoint("TOPLEFT",20,-165)
        I.guideButton:SetScript("OnClick",function() NS.db.settings.guide=cycle({"auto","compact","card"},NS.db.settings.guide);NS.TomTomArrow.Release();I.Refresh() end)
        I.questieButton=CreateFrame("Button",nil,f,"UIPanelButtonTemplate");I.questieButton:SetSize(372,28);I.questieButton:SetPoint("TOPLEFT",20,-205)
        I.questieButton:SetScript("OnClick",function() NS.db.settings.questie=not NS.db.settings.questie;NS.QuestieBridge.pending=nil;I.Refresh() end)
        I.autoRouteButton=CreateFrame("Button",nil,f,"UIPanelButtonTemplate");I.autoRouteButton:SetSize(372,28);I.autoRouteButton:SetPoint("TOPLEFT",20,-245)
        I.autoRouteButton:SetScript("OnClick",function() NS.Options.SetAuto(NS.db.settings.autoRoute==false) end)
        local reload=CreateFrame("Button",nil,f,"UIPanelButtonTemplate");reload:SetSize(170,25);reload:SetPoint("BOTTOMLEFT",20,18);reload:SetText("업데이트 적용 / 리로드");reload:SetScript("OnClick",function() NS.Reload() end)
        local close=CreateFrame("Button",nil,f,"UIPanelButtonTemplate");close:SetSize(70,25);close:SetPoint("BOTTOMRIGHT",-20,18);close:SetText("닫기");close:SetScript("OnClick",function() f:Hide() end)
        UISpecialFrames=UISpecialFrames or {};table.insert(UISpecialFrames,"TrailCanvasSettings")
    end
    I.Refresh();I.frame:Show()
end
function I.Refresh()
    if I.frame then
        I.modifierButton:SetText("보조 키: "..labels[NS.db.settings.modifier])
        I.clickButton:SetText("마우스: "..clickLabels[NS.db.settings.click])
        I.guideButton:SetText("화면 안내: "..({auto="TomTom 입체 화살표 우선",compact="간단 화살표 + 거리",card="상세 카드"})[NS.db.settings.guide])
        I.questieButton:SetText("Questie 목록 → 경로 생성: "..(NS.db.settings.questie and "켬" or "끔"))
        I.autoRouteButton:SetText("도로 우선 자동 계산: "..(NS.db.settings.autoRoute~=false and "켬" or "끔"))
    end
    if NS.WorldMap.help then NS.WorldMap.help:SetText(I.Hint()..": 도착지  ·  선 드래그: 편집  ·  점 우클릭: 삭제") end
    if NS.Options then NS.Options.Refresh() end
end
