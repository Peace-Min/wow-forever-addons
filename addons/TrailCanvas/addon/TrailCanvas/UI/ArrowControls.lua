local _,NS=...
local A={};NS.ArrowControls=A
local C,G=NS.Coordinates,NS.Geometry
local unpack=unpack or table.unpack
function A.Click(_,mouse)
    if A.dragged then A.dragged=false;return end
    if mouse=="RightButton" then A.ShowMenu()
    elseif mouse=="LeftButton" then
        if C.Try(InCombatLockdown) then NS.Print("전투가 끝난 뒤 경로를 삭제하세요.");return end
        if NS.model.transaction then return end
        if A.menu then A.menu:Hide() end
        NS.ClearRoute()
    end
end
local function screenPosition(frame)
    local x,y=frame:GetCenter()
    if not G.Finite(x) or not G.Finite(y) then return nil end
    local scale=frame:GetEffectiveScale()/UIParent:GetEffectiveScale()
    return G.Clamp(x*scale/UIParent:GetWidth(),0,1),G.Clamp(y*scale/UIParent:GetHeight(),0,1)
end
function A.Place(frame,x,y)
    local scale=UIParent:GetEffectiveScale()/frame:GetEffectiveScale()
    frame:ClearAllPoints();frame:SetPoint("CENTER",UIParent,"BOTTOMLEFT",x*UIParent:GetWidth()*scale,y*UIParent:GetHeight()*scale)
end
function A.StopDrag()
    if not A.dragging then return end
    local frame=A.frame;frame:StopMovingOrSizing();A.dragging=false
    if frame.SetUserPlaced then frame:SetUserPlaced(false) end
    local x,y=screenPosition(frame)
    if x then NS.db.settings.arrowPosition={x=x,y=y} end
end
function A.Release(restore)
    A.StopDrag()
    if A.overlay then A.overlay:Hide() end
    if restore~=false and A.frame and A.original and #A.original>0 then
        A.frame:ClearAllPoints()
        for _,point in ipairs(A.original) do A.frame:SetPoint(unpack(point)) end
    end
    A.frame=nil;A.original=nil
end
function A.MenuItems()
    return {
        {"현재 경로 삭제",function() NS.ClearRoute() end},
        {NS.guiding and "안내 일시정지" or "안내 재개",function() NS.ToggleGuidance() end},
        {"지도에서 경로 보기",function() SlashCmdList.TRAILCANVAS("") end},
        {"현재 경로 저장",function() NS.SaveRoute() end},
        {NS.db.settings.arrowLocked and "위치 잠금 해제" or "위치 잠금",function() NS.db.settings.arrowLocked=not NS.db.settings.arrowLocked end},
        {"화살표 위치 초기화",function()
            NS.db.settings.arrowPosition=nil
            if A.frame then
                if A.original and #A.original>0 then A.frame:ClearAllPoints();for _,p in ipairs(A.original) do A.frame:SetPoint(unpack(p)) end
                else A.Place(A.frame,.5,.65) end
            end
        end},
    }
end
function A.ShowMenu()
    if not NS.model.route then return end
    if not A.menu then
        local menu=CreateFrame("Frame","TrailCanvasArrowMenu",UIParent,"BackdropTemplate");A.menu=menu
        menu:SetSize(205,220);menu:SetFrameStrata("TOOLTIP");menu:EnableMouse(true);menu:SetClampedToScreen(true)
        menu:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8",edgeFile="Interface\\Buttons\\WHITE8X8",edgeSize=1})
        menu:SetBackdropColor(.07,.06,.04,.98);menu:SetBackdropBorderColor(.75,.57,.28,1)
        A.menuButtons={}
        UISpecialFrames=UISpecialFrames or {};table.insert(UISpecialFrames,"TrailCanvasArrowMenu")
    end
    local items=A.MenuItems();items[#items+1]={"닫기",function() end}
    for i,item in ipairs(items) do
        local b=A.menuButtons[i]
        if not b then b=CreateFrame("Button",nil,A.menu,"UIPanelButtonTemplate");b:SetSize(185,26);b:SetPoint("TOPLEFT",10,-10-(i-1)*29);A.menuButtons[i]=b end
        b:SetText(item[1]);local action=item[2]
        b:SetScript("OnClick",function()
            A.menu:Hide()
            if C.Try(InCombatLockdown) then NS.Print("전투가 끝난 뒤 화살표 메뉴를 사용하세요.");return end
            if NS.model.transaction then NS.Print("경로 편집을 끝낸 뒤 메뉴를 사용하세요.");return end
            action()
        end)
    end
    local x,y=GetCursorPosition();local scale=UIParent:GetEffectiveScale()
    A.menu:ClearAllPoints();A.menu:SetPoint("TOPLEFT",UIParent,"BOTTOMLEFT",x/scale,y/scale);A.menu:Show()
end
function A.Attach(frame)
    if A.frame~=frame then
        A.Release();A.frame=frame;A.original={};A.dragged=false
        if frame.GetNumPoints and frame.GetPoint then
            for i=1,frame:GetNumPoints() do A.original[#A.original+1]={frame:GetPoint(i)} end
        end
        local pos=NS.db.settings.arrowPosition
        if type(pos)=="table" and G.Finite(pos.x) and G.Finite(pos.y) then A.Place(frame,G.Clamp(pos.x,0,1),G.Clamp(pos.y,0,1)) end
    end
    if not A.overlay then
        local b=CreateFrame("Button","TrailCanvasArrowInput",frame);A.overlay=b
        b:SetSize(140,100);b:RegisterForClicks("LeftButtonUp","RightButtonUp");b:RegisterForDrag("LeftButton");b:EnableMouse(true)
        b:SetScript("OnMouseDown",function() A.dragged=false end)
        b:SetScript("OnClick",A.Click)
        b:SetScript("OnDragStart",function()
            if not A.frame or NS.db.settings.arrowLocked or C.Try(InCombatLockdown) then return end
            A.frame:SetMovable(true);A.frame:StartMoving();A.dragging=true;A.dragged=true
        end)
        b:SetScript("OnDragStop",A.StopDrag)
        b:SetScript("OnHide",A.StopDrag)
    end
    if A.overlay.SetParent then A.overlay:SetParent(frame) end
    A.overlay:ClearAllPoints();A.overlay:SetPoint("TOP",frame,"TOP",0,8);A.overlay:SetFrameLevel(frame:GetFrameLevel()+20);A.overlay:Show()
end
