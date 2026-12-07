local _,NS=...
local C,G=NS.Coordinates,NS.Geometry
local M={lines={}};NS.Minimap=M
function M.Init()
    if M.frame or not Minimap then return end
    local f=CreateFrame("Frame","TrailCanvasMinimapLayer",Minimap);f:SetAllPoints(Minimap);f:SetFrameLevel(Minimap:GetFrameLevel()+9);f:EnableMouse(false)
    M.frame=f
    M.target=f:CreateTexture(nil,"OVERLAY");M.target:SetSize(12,12);M.target:SetTexture("Interface\\AddOns\\TrailCanvas\\Media\\Destination","CLAMP","CLAMP","LINEAR");M.target:Hide()
end
function M.Draw(player,instance,target)
    M.Init();if not M.frame then return end
    for _,l in ipairs(M.lines) do l:Hide() end
    M.target:Hide()
    local route=NS.model and NS.model.route
    if not route or route.routeStatus or not player or instance~=route.instance or not NS.db.settings.minimap then return end
    local radius,facing=C.MinimapView();if not radius then return end
    local size=math.min(M.frame:GetWidth(),M.frame:GetHeight())/2-3
    if size<=0 then return end
    local scale=size/radius;local used=0
    local follow=not NS.model.transaction and NS.follow and (NS.guiding or NS.follow.arrived) and NS.follow or nil
    local first,projection=G.DisplayStart(route.points,follow)
    for i=first,#route.points-1 do
        local a,b=G.MinimapOffset(i==first and projection or route.points[i],player,facing),G.MinimapOffset(route.points[i+1],player,facing)
        a,b=G.ClipCircle(a,b,radius)
        if a and not route.points[i].jump then
            used=used+1;local l=M.lines[used]
            if not l then l=M.frame:CreateLine(nil,"OVERLAY");l:SetThickness(2.5);l:SetColorTexture(1,0.81,0.40,0.95);M.lines[used]=l end
            l:SetStartPoint("CENTER",M.frame,a.x*scale,a.y*scale);l:SetEndPoint("CENTER",M.frame,b.x*scale,b.y*scale);l:Show()
        end
    end
    if target then
        local p=G.MinimapOffset(target,player,facing)
        if p.x*p.x+p.y*p.y<=radius*radius then
            M.target:ClearAllPoints();M.target:SetPoint("CENTER",M.frame,p.x*scale,p.y*scale);M.target:Show()
        end
    end
end
