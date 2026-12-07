local _, NS = ...
local C,G=NS.Coordinates,NS.Geometry
local W={lines={},nodes={},projected={},lastDraw=-10};NS.WorldMap=W
local GOLD={1,0.79,0.36,1}
local function line(index)
    local l=W.lines[index]
    if not l then
        l=W.layer:CreateLine(nil,"OVERLAY");l:SetColorTexture(GOLD[1],GOLD[2],GOLD[3],GOLD[4]);l:SetThickness(3)
        W.lines[index]=l
    end
    return l
end
local function button(parent,text,width,action)
    local b=CreateFrame("Button",nil,parent,"UIPanelButtonTemplate");b:SetSize(width,23);b:SetText(text);b:SetScript("OnClick",action);return b
end
function W.Attach()
    if W.layer or not WorldMapFrame or not WorldMapFrame.ScrollContainer then return false end
    local scroll=WorldMapFrame.ScrollContainer
    local layer=CreateFrame("Frame","TrailCanvasMapLayer",UIParent)
    -- Fixed at construction, independent of hidden native canvases and the
    -- OpenMap combat art (levels up to 9900). No combat-time level reparenting.
    layer:SetAllPoints(scroll);layer:SetFrameStrata("HIGH");layer:SetFrameLevel(9990);layer:EnableMouse(false)
    if layer.SetClipsChildren then layer:SetClipsChildren(true) end
    W.layer=layer
    W.goalETA=layer:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall")
    W.goalETA:SetTextColor(1,.90,.64);W.goalETA:SetShadowOffset(1,-1);W.goalETA:Hide()
    layer:SetScript("OnMouseDown",function(_,b) W.MouseDown(b) end)
    layer:SetScript("OnMouseUp",function(_,b) W.MouseUp(b) end)
    layer:SetScript("OnHide",function()
        if W.drag and NS.model and NS.model.transaction then
            local wasGuiding=W.drag.wasGuiding
            NS.model:FinishDrag(false);W.drag=nil
            NS.guiding=wasGuiding;NS.RouteChanged(nil,true)
        end
    end)
    local bar=CreateFrame("Frame","TrailCanvasMapToolbar",WorldMapFrame,"BackdropTemplate")
    bar:SetSize(545,27);bar:SetPoint("TOPLEFT",scroll,"BOTTOMLEFT",0,-1)
    bar:SetFrameLevel(scroll:GetFrameLevel()+110)
    bar:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8"});bar:SetBackdropColor(0.10,0.08,0.05,0.97)
    W.bar=bar
    local specs={
        {"되돌리기",74,function() NS.Undo() end},
        {"다시 실행",74,function() NS.Redo() end},
        {"안내 정지",74,function() NS.ToggleGuidance() end},
        {"경로 저장",74,function() NS.SaveRoute() end},
        {"지우기",58,function() NS.ClearRoute() end},
        {"설정",64,function() NS.Input.ShowSettings() end},
        {"추천 경로",86,function() NS.Recommended.Request() end},
    }
    local x=4;W.buttons={}
    for _,s in ipairs(specs) do local b=button(bar,s[1],s[2],s[3]);b:SetPoint("LEFT",bar,"LEFT",x,0);x=x+s[2]+3;W.buttons[#W.buttons+1]=b end
    W.help=bar:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall")
    W.help:SetPoint("BOTTOMLEFT",bar,"TOPLEFT",8,6);W.help:SetTextColor(1,0.90,0.64)
    W.help:SetText(NS.Input.Hint()..": 도착지  ·  선 드래그: 편집  ·  점 우클릭: 삭제")
    W.help:SetShadowOffset(1,-1)
    return true
end
function W.PointNode(index,p,count)
    local b=W.nodes[index]
    if not b then
        b=CreateFrame("Button",nil,W.layer);b:SetSize(13,13);b:RegisterForClicks("AnyUp")
        b.tex=b:CreateTexture(nil,"ARTWORK");b.tex:SetAllPoints()
        b:SetScript("OnMouseDown",function(self,mouse) W.MouseDown(mouse,self.index) end)
        b:SetScript("OnMouseUp",function(self,mouse)
            if mouse=="RightButton" and not NS.Input.Matches(mouse) and not W.drag then
                if NS.model:RemovePoint(self.index) then NS.RouteChanged("점 삭제") end
            else W.MouseUp(mouse) end
        end)
        W.nodes[index]=b
    end
    b.index=index;b:SetSize(index==count and 22 or 16,index==count and 22 or 16)
    b.tex:SetTexture("Interface\\AddOns\\TrailCanvas\\Media\\"..(index==count and "Destination" or "Handle"),"CLAMP","CLAMP","LINEAR")
    b:ClearAllPoints();b:SetPoint("CENTER",W.layer,"TOPLEFT",p.x,-p.y);b:Show()
end
function W.Project()
    local route=NS.model and NS.model.route
    W.projected={};W.visibleStart=1;W.visiblePoint=nil
    if not route then return end
    for i,p in ipairs(route.points) do W.projected[i]=C.CanvasPoint(p,route.instance,W.layer) or false end
    if not NS.model.transaction and NS.follow and (NS.guiding or NS.follow.arrived) then
        local first,p=G.DisplayStart(route.points,NS.follow)
        W.visibleStart=first
        W.visiblePoint=p and C.CanvasPoint(p,route.instance,W.layer) or nil
    end
end
function W.Nearest(cursor)
    local best,index,fraction=math.huge
    for i=W.visibleStart or 1,#W.projected-1 do
        local a,b=W.projected[i],W.projected[i+1]
        if i==W.visibleStart and W.visiblePoint then a=W.visiblePoint end
        local route=NS.model and NS.model.route
        if a and b and not (route and route.points[i] and route.points[i].jump) then local _,t,d=G.Project(cursor,a,b);if d<best then best,index,fraction=d,i,t end end
    end
    return index,best,fraction
end
-- Expose only one nearby edit handle on the visible part of the stored geometry.
-- Hiding dense planner nodes must never simplify the actual walking path.
function W.NearestNode(cursor,radius)
    if not cursor then return nil end
    local index,best=nil,radius or 12
    for i=math.max(2,(W.visibleStart or 1)+1),#W.projected do
        local p=W.projected[i]
        if p then local distance=G.Distance(cursor,p);if distance<=best then index,best=i,distance end end
    end
    return index
end
function W.MouseDown(mouse,nodeIndex)
    if not NS.ready then return end
    if NS.Input.Matches(mouse) then
        if mouse~="LeftButton" and mouse~="RightButton" then return end
        local p,instance,mapID=C.Cursor()
        if p then NS.SetDestination(p,instance,mapID) else NS.Print("현재 지도에서 목적지 좌표를 읽을 수 없습니다.") end
        return
    end
    if mouse~="LeftButton" or not NS.model.route then return end
    local point,instance=C.Cursor()
    if not point or instance~=NS.model.route.instance then return end
    W.Project()
    local cursor=C.CursorPixels(W.layer)
    if not cursor then return end
    local nearest,distance=W.Nearest(cursor)
    if not nodeIndex and (not nearest or distance>14) then return end
    if not nodeIndex then nodeIndex=W.NearestNode(cursor,10) end
    local ok=NS.model:BeginDrag(nodeIndex,point,not nodeIndex and nearest or nil)
    if not ok then return end
    NS.Recommended.Cancel()
    W.drag={start=point,previous=point,moved=false,node=nodeIndex,wasGuiding=NS.guiding}
    NS.Navigation.Release();NS.guiding=false
    W.layer:EnableMouse(true)
end
function W.MouseUp(mouse)
    if not W.drag or mouse~="LeftButton" then return end
    local drag=W.drag;W.drag=nil
    local changed=drag.moved or not drag.node
    NS.model:FinishDrag(changed)
    NS.guiding=drag.wasGuiding;NS.RouteChanged(changed and "경로선 수정" or nil,true)
end
function W.Draw()
    local route=NS.model and NS.model.route
    for _,l in ipairs(W.lines) do l:Hide() end
    for _,n in pairs(W.nodes) do n:Hide() end
    if W.goalETA then W.goalETA:Hide() end
    if W.buttons then
        W.buttons[7]:SetText(NS.Recommended.pending and "계산 중" or "추천 경로")
        W.buttons[7]:SetEnabled(route~=nil)
        W.buttons[1]:SetEnabled(#NS.model.undo>0);W.buttons[2]:SetEnabled(#NS.model.redo>0)
        W.buttons[3]:SetText(NS.guiding and "안내 정지" or "안내 시작")
        W.buttons[3]:SetEnabled(route~=nil);W.buttons[4]:SetEnabled(route~=nil);W.buttons[5]:SetEnabled(route~=nil)
    end
    if not route then W.projected={};return end
    W.Project()
    local used=0
    for i=W.visibleStart or 1,#W.projected-1 do
        local a,b=W.projected[i],W.projected[i+1]
        if i==W.visibleStart and W.visiblePoint then a=W.visiblePoint end
        if a and b and not route.routeStatus and not route.points[i].jump then
            used=used+1;local l=line(used);l:SetStartPoint("TOPLEFT",W.layer,a.x,-a.y);l:SetEndPoint("TOPLEFT",W.layer,b.x,-b.y);l:Show()
        end
    end
    W.projectionMissing=used==0 and not route.routeStatus and W.visibleStart<#W.projected and not route.points[W.visibleStart].jump
    local count=#W.projected
    local cursor=C.CursorPixels(W.layer)
    if cursor and (cursor.x<0 or cursor.y<0 or cursor.x>W.layer:GetWidth() or cursor.y>W.layer:GetHeight()) then cursor=nil end
    local edit=W.drag and NS.model.dragIndex or W.NearestNode(cursor,12)
    if edit and edit<count and W.projected[edit] then W.PointNode(edit,W.projected[edit],count) end
    if W.projected[count] then W.PointNode(count,W.projected[count],count) end
    if W.projected[count] and route.routeStatus and W.goalETA then
        W.goalETA:ClearAllPoints();W.goalETA:SetPoint("TOP",W.nodes[count],"BOTTOM",0,-3)
        W.goalETA:SetText(route.routeStatus=="pending" and "도로 계산 중" or NS.Recommended.FailureLabel(route.failureReason));W.goalETA:Show()
    end
    if W.projected[count] and not route.routeStatus and NS.guiding and NS.follow and not NS.follow.arrived and W.goalETA then
        W.goalETA:ClearAllPoints();W.goalETA:SetPoint("TOP",W.nodes[count],"BOTTOM",0,-3)
        W.goalETA:SetText(NS.ETA.Text(NS.follow));W.goalETA:Show()
    end
    if W.buttons then
        W.buttons[1]:SetEnabled(#NS.model.undo>0);W.buttons[2]:SetEnabled(#NS.model.redo>0)
        W.buttons[3]:SetText(NS.guiding and "안내 정지" or "안내 시작")
    end
end
function W.Update(now)
    if not W.layer then W.Attach() end
    if not W.layer or not NS.ready then return end
    local map=C.MapFrames()
    if not map then W.layer:EnableMouse(false);W.layer:Hide();return end
    W.layer:Show()
    if W.drag then
        if not IsMouseButtonDown("LeftButton") then W.MouseUp("LeftButton")
        else
            local point,instance=C.Cursor()
            if point and instance==NS.model.route.instance and G.Distance(point,W.drag.previous)>0.01 then
                W.drag.previous=point;W.drag.moved=true;NS.model:MoveDrag(point)
            end
        end
    end
    if now-W.lastDraw<0.033 then return end
    W.lastDraw=now;W.Draw()
    if not W.drag then
        local cursor=C.CursorPixels(W.layer)
        local _,distance
        if cursor then _,distance=W.Nearest(cursor) end
        local capture=NS.Input.ModifierDown() or (distance and distance<=14)
        W.layer:EnableMouse(capture and true or false)
    end
end

