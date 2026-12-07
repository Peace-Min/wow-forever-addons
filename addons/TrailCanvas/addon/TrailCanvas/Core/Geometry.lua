local _, NS = ...
local G = {}
NS.Geometry = G
function G.Finite(n)
    if type(issecretvalue) == "function" and issecretvalue(n) then return false end
    return type(n) == "number" and n == n and math.abs(n) < math.huge
end
function G.Clamp(n, a, b) return math.max(a, math.min(b, n)) end
function G.Copy(v)
    if type(v) ~= "table" then return v end
    local out = {}; for k, x in pairs(v) do out[k] = G.Copy(x) end
    return out
end
function G.Distance(a, b) return math.sqrt((a.x-b.x)^2 + (a.y-b.y)^2) end
function G.Lerp(a, b, t) return { x = a.x+(b.x-a.x)*t, y = a.y+(b.y-a.y)*t } end
function G.GuideTarget(points,follow)
    if not follow then return nil end
    return follow.point
end
function G.Project(p, a, b)
    local x, y = b.x-a.x, b.y-a.y
    local d = x*x+y*y
    local raw = d > 0 and ((p.x-a.x)*x+(p.y-a.y)*y)/d or 0
    local t = G.Clamp(raw, 0, 1)
    local q = G.Lerp(a, b, t)
    return q, t, G.Distance(p, q), raw
end
-- An upstream jump marks a non-walking gap, never an ordinary editable bend.
function G.ProjectPath(p,a,b)
    if a.jump then return G.Copy(a),0,G.Distance(p,a),0 end
    return G.Project(p,a,b)
end
function G.Nearest(points, p)
    local best, index, projection, fraction = math.huge
    for i = 1, #points-1 do
        local q, t, d = G.ProjectPath(p, points[i], points[i+1])
        if d < best then best, index, projection, fraction = d, i, q, t end
    end
    return index, projection, best, fraction
end
-- Clip a straight line to a circle without drawing beyond the minimap rim.
function G.ClipCircle(a, b, radius)
    local dx, dy = b.x-a.x, b.y-a.y
    local aa = dx*dx+dy*dy
    if aa < 1e-12 then
        if a.x*a.x+a.y*a.y <= radius*radius then return G.Copy(a), G.Copy(b) end
        return nil
    end
    local bb = 2*(a.x*dx+a.y*dy)
    local cc = a.x*a.x+a.y*a.y-radius*radius
    local disc = bb*bb-4*aa*cc
    if disc < 0 then return nil end
    local low = math.max(0, (-bb-math.sqrt(disc))/(2*aa))
    local high = math.min(1, (-bb+math.sqrt(disc))/(2*aa))
    if high < low then return nil end
    return G.Lerp(a, b, low), G.Lerp(a, b, high)
end
function G.MinimapOffset(point, player, facing)
    local right, up = -(point.y-player.y), point.x-player.x
    local c, s = math.cos(facing or 0), math.sin(facing or 0)
    return { x = right*c+up*s, y = -right*s+up*c }
end
-- Display clipping only: never remove control points or turn bends into checkpoints.
function G.DisplayStart(points,follow)
    if not follow then return 1 end
    if follow.arrived then return #points end
    local i=follow.segment
    if not G.Finite(i) or i<1 or i>=#points or not follow.projection then return 1 end
    return i,follow.projection
end
-- Control points describe a polyline, never mandatory arrival checkpoints.
-- The previous segment only breaks geometric ties at intersections.
function G.Follow(points, player, index, arrive, lookahead, offDistance, previous)
    local prior=math.max(1,math.min(index or 1,#points-1))
    local nearest,q,cross,t=G.Nearest(points,player)
    local oldQ,oldT,oldDistance=G.ProjectPath(player,points[prior],points[prior+1])
    if oldDistance<=cross+.001 and G.Distance(points[prior],points[prior+1])>.01 then
        nearest,q,cross,t=prior,oldQ,oldDistance,oldT
    end
    index=nearest
    while index<#points-1 and not points[index].jump and G.Distance(points[index],points[index+1])<.01 do index=index+1 end
    q,t,cross=G.ProjectPath(player,points[index],points[index+1])
    if G.Distance(player,points[#points])<=arrive then
        return {arrived=true,segment=index,point=G.Copy(points[#points]),projection=q,distance=0,remainingDistance=0,crossTrack=cross}
    end
    local remaining=G.Distance(q,points[index+1])
    for i=index,#points-1 do
        if points[i].jump then remaining=nil;break end
        if i>index then remaining=remaining+G.Distance(points[i],points[i+1])end
    end
    local threshold=previous and previous.offRoute and offDistance*.7 or offDistance
    local off=cross>threshold
    local target=G.Copy(q);local manualLink=false
    if not off then
        local ahead=lookahead
        for i=index,#points-1 do
            if points[i].jump then target=G.Copy(points[i]);manualLink=G.Distance(player,target)<=arrive;break end
            local a=i==index and q or points[i]
            local b=points[i+1];local length=G.Distance(a,b)
            if length>=ahead and length>.01 then target=G.Lerp(a,b,ahead/length);break end
            target=G.Copy(b);ahead=ahead-length
        end
    end
    return {segment=index,point=target,projection=q,offRoute=off,crossTrack=cross,manualLink=manualLink,
        rejoined=index~=prior,previousSegment=prior,remainingDistance=remaining,
        distance=G.Distance(player,target)}
end
