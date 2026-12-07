local _,NS=...
local C,G=NS.Coordinates,NS.Geometry
local U={};NS.Guide=U
function U.Init()
    if U.frame then return end
    local f=CreateFrame("Frame","TrailCanvasGuide",UIParent,"BackdropTemplate");U.frame=f
    f:SetSize(292,75);f:SetPoint("TOP",UIParent,"TOP",0,-130);f:SetFrameStrata("HIGH")
    f:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8",edgeFile="Interface\\Buttons\\WHITE8X8",edgeSize=1})
    f:SetBackdropColor(0.10,0.08,0.05,0.91);f:SetBackdropBorderColor(0.64,0.48,0.23,1)
    f:SetMovable(true);f:SetClampedToScreen(true);f:EnableMouse(true);f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart",function() if IsShiftKeyDown() then f:StartMoving();NS.ArrowControls.dragged=true end end)
    f:SetScript("OnDragStop",function() f:StopMovingOrSizing() end)
    f:SetScript("OnMouseDown",function() NS.ArrowControls.dragged=false end)
    f:SetScript("OnMouseUp",NS.ArrowControls.Click)
    U.arrow=f:CreateTexture(nil,"ARTWORK");U.arrow:SetTexture("Interface\\AddOns\\TrailCanvas\\Media\\Arrow", "CLAMP", "CLAMP", "LINEAR");U.arrow:SetSize(43,43);U.arrow:SetPoint("LEFT",12,0)
    U.title=f:CreateFontString(nil,"OVERLAY","GameFontNormal");U.title:SetPoint("TOPLEFT",65,-12);U.title:SetTextColor(1,0.84,0.48)
    U.detail=f:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall");U.detail:SetPoint("TOPLEFT",65,-34)
    U.native=f:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall");U.native:SetPoint("TOPLEFT",65,-52);U.native:SetTextColor(0.72,0.66,0.54)
    U.eta=f:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall");U.eta:SetTextColor(1,.84,.48)
    f:Hide()
end
function U.Layout(card)
    if U.card==card then return end
    U.card=card;U.arrow:ClearAllPoints();U.detail:ClearAllPoints();U.eta:ClearAllPoints();U.native:ClearAllPoints()
    if card then
        U.frame:SetSize(292,94)
        U.frame:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8",edgeFile="Interface\\Buttons\\WHITE8X8",edgeSize=1})
        U.frame:SetBackdropColor(.10,.08,.05,.91);U.frame:SetBackdropBorderColor(.64,.48,.23,1)
        U.arrow:SetSize(43,43);U.arrow:SetPoint("LEFT",12,0);U.detail:SetPoint("TOPLEFT",65,-34);U.title:Show();U.native:Show()
        U.eta:SetPoint("TOPLEFT",65,-52);U.native:SetPoint("TOPLEFT",65,-72)
    else
        U.frame:SetBackdrop(nil);U.frame:SetSize(170,112)
        U.arrow:SetSize(60,60);U.arrow:SetPoint("TOP",0,-2);U.detail:SetPoint("TOP",U.arrow,"BOTTOM",0,-4);U.title:Hide();U.native:Hide()
        U.eta:SetPoint("TOP",U.detail,"BOTTOM",0,-3)
    end
end
function U.Draw(player,follow)
    U.Init()
    local route=NS.model and NS.model.route
    if not route then NS.TomTomArrow.Release();U.frame:Hide();return end
    if route.routeStatus then NS.TomTomArrow.Release();U.frame:Hide();return end
    if NS.TomTomArrow.Draw(player,follow) then U.frame:Hide();return end
    local card=NS.db.settings.guide=="card";U.Layout(card)
    if not card and (not player or not follow or follow.arrived) then U.frame:Hide();return end
    U.frame:Show()
    U.eta:SetText("")
    if not player then
        U.title:SetText("현재 위치를 확인하는 중");U.detail:SetText("위치가 확인되면 안내를 계속합니다.");U.native:SetText("");return
    end
    if not follow then
        U.title:SetText(NS.guiding and "같은 대륙에서 안내 가능" or "안내 일시정지")
        U.detail:SetText("지도에서 선을 편집하거나 우클릭해 안내 시작");U.native:SetText("");return
    end
    U.title:SetText(follow.arrived and "경로 끝 도착" or follow.manualLink and "수동 통과 구간" or follow.offRoute and "편집한 경로로 돌아가기" or "내가 만든 경로 따라 이동")
    local nextPoint=G.GuideTarget(route.points,follow)
    local dist=follow.offRoute and follow.crossTrack or follow.remainingDistance or G.Distance(player,nextPoint)
    U.detail:SetText(card and string.format("%s %d yd",follow.offRoute and "경로까지" or "남은 경로",math.floor(dist+.5)) or string.format("%d yd",math.floor(dist+.5)))
    U.eta:SetText(NS.ETA.Text(follow))
    local target=nextPoint;local facing=C.Try(GetPlayerFacing)
    if G.Finite(facing) then
        local dx,dy=target.x-player.x,target.y-player.y
        local angle=math.atan2 and math.atan2(dy,dx) or math.atan(dy,dx)
        U.arrow:SetRotation(angle-facing)
    end
    U.native:SetText(NS.Navigation.reason or "좌클릭: 삭제  ·  우클릭: 다시 계산")
end
