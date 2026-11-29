local _, NS = ...
local G = NS.Geometry
local C = {}; NS.Coordinates = C
function C.Try(fn, ...)
    if type(fn) ~= "function" then return nil end
    local ok, a, b, c, d = pcall(fn, ...)
    if ok then return a, b, c, d end
    return nil
end
local function vector(x, y) return CreateVector2D(x, y) end
function C.XY(value)
    if type(issecretvalue)=="function" and issecretvalue(value) then return nil end
    if type(value)~="table" and type(value)~="userdata" then return nil end
    local ok,x,y=pcall(function()
        if type(value.GetXY)=="function" then return value:GetXY() end
        return value.x,value.y
    end)
    if ok and G.Finite(x) and G.Finite(y) then return x,y end
end
function C.Player()
    local x, y, z, instance = C.Try(UnitPosition, "player")
    if G.Finite(x) and G.Finite(y) and G.Finite(instance) then return { x=x, y=y, z=G.Finite(z) and z or nil }, instance end
    local id = C.Try(C_Map and C_Map.GetBestMapForUnit, "player")
    local p = id and C.Try(C_Map.GetPlayerMapPosition, id, "player")
    if p then
        local continent, world = C.Try(C_Map.GetWorldPosFromMapPos, id, p)
        if world and G.Finite(continent) then
            x, y = C.XY(world); if x then return { x=x, y=y }, continent end
        end
    end
    return nil
end
function C.FromMap(mapID, x, y)
    if not (G.Finite(mapID) and G.Finite(x) and G.Finite(y)) then return nil end
    local instance, v = C.Try(C_Map and C_Map.GetWorldPosFromMapPos, mapID, vector(x,y))
    if not v or not G.Finite(instance) then return nil end
    local wx, wy = C.XY(v)
    if G.Finite(wx) and G.Finite(wy) then return { x=wx, y=wy }, instance end
end
function C.ToMap(point, instance, mapID)
    if not point or not G.Finite(mapID) then return nil end
    local result, v = C.Try(C_Map and C_Map.GetMapPosFromWorldPos, instance, vector(point.x, point.y), mapID)
    if G.Finite(result) and result == mapID and v then
        local x, y = C.XY(v); if x then return x, y end
    end
end
function C.IsStitched()
    return OpenMapAPI and C.Try(OpenMapAPI.IsStitched) == true
end
function C.MapFrames()
    local map = WorldMapFrame
    if not (map and map:IsShown() and map.ScrollContainer) then return nil end
    local canvas = map.GetCanvas and map:GetCanvas() or map.ScrollContainer.Child
    C.viewKind="BlizzardCanvas"
    -- OpenMap 0.8.x renders combat on a different, independently transformed
    -- canvas. Its public world-coordinate API still returns host-map fractions.
    -- Read this narrow compatibility surface; never alter OpenMap's frames.
    local module=OpenMap and C.Try(OpenMap.GetModule,OpenMap,"worldmap")
    local own=module and C.Try(module.OwnCanvas)
    if own and type(own.GetEffectiveScale)=="function" and type(own.GetWidth)=="function" then
        canvas=own;C.viewKind="OpenMapOwnCanvas"
    end
    if not canvas then return nil end
    return map, map.ScrollContainer, canvas
end
function C.Cursor()
    local map, scroll, canvas = C.MapFrames()
    if not map or not scroll:IsMouseOver() then return nil end
    if C.IsStitched() then
        local u, v = C.Try(OpenMapAPI.CursorPosition)
        local id = u and C.Try(OpenMapAPI.MapAt, u, v)
        local x, y
        if id then x, y = C.Try(OpenMapAPI.MapFromWorld, id, u, v) end
        if x and y then local p, instance = C.FromMap(id, x, y); return p, instance, id end
        return nil
    end
    local scale = canvas:GetEffectiveScale()
    local x, y = GetCursorPosition()
    local left, top, w, h = canvas:GetLeft(), canvas:GetTop(), canvas:GetWidth(), canvas:GetHeight()
    if not (left and top and w>0 and h>0 and scale>0) then return nil end
    local nx, ny = (x/scale-left)/w, (top-y/scale)/h
    if nx<0 or nx>1 or ny<0 or ny>1 then return nil end
    local id = map:GetMapID()
    local p, instance = C.FromMap(id, nx, ny)
    return p, instance, id
end
function C.CanvasPoint(point, instance, layer)
    local map, _, canvas = C.MapFrames()
    if not map then return nil end
    local x, y
    if C.IsStitched() and OpenMapAPI.CanvasFromWorldPos then x, y = C.Try(OpenMapAPI.CanvasFromWorldPos, instance, point.x, point.y)
    else x, y = C.ToMap(point, instance, map:GetMapID()) end
    if not G.Finite(x) or not G.Finite(y) then x,y=C.ToMap(point,instance,map:GetMapID()) end
    if not G.Finite(x) or not G.Finite(y) then return nil end
    local cs, ls = canvas:GetEffectiveScale(), layer:GetEffectiveScale()
    local cl, ct, ll, lt = canvas:GetLeft(), canvas:GetTop(), layer:GetLeft(), layer:GetTop()
    if not (cl and ct and ll and lt and cs>0 and ls>0) then return nil end
    return { x=(cl+x*canvas:GetWidth())*cs/ls-ll, y=lt-(ct-y*canvas:GetHeight())*cs/ls }
end
function C.CursorPixels(layer)
    local x,y=GetCursorPosition();local scale=layer:GetEffectiveScale()
    local left,top=layer:GetLeft(),layer:GetTop()
    if not (left and top and scale>0) then return nil end
    return {x=x/scale-left,y=top-y/scale}
end
function C.MinimapView()
    local radius=C.Try(C_Minimap and C_Minimap.GetViewRadius)
    local facing=0
    if C.Try(GetCVar,"rotateMinimap")=="1" then facing=C.Try(GetPlayerFacing) end
    if not G.Finite(radius) or radius<=0 or not G.Finite(facing) then return nil end
    return radius,facing
end
