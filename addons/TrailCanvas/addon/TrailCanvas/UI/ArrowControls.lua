local _,NS=...
local A={};NS.ArrowControls=A
local C,G=NS.Coordinates,NS.Geometry
local unpack=unpack or table.unpack
function A.Click(_,mouse)
    if A.dragged then A.dragged=false;return end
    if mouse=="RightButton" then A.Recalculate()
    elseif mouse=="LeftButton" then
        if C.Try(InCombatLockdown) then NS.Print("전투가 끝난 뒤 경로를 삭제하세요.");return end
        if NS.model.transaction then return end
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
function A.Recalculate()
    if not NS.model.route then return false end
    NS.Recommended.retries=0
    return NS.Recommended.Request()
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
