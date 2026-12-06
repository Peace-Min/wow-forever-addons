-- TrailCanvas GPL-3.0-or-later adaptation of the SPF grid contract.
-- Retain the refined walk's consecutive terrain steps, without string-pulled chords.
local _,E=...
local Grid=E.PathGrid
E.StrictWalk=true
-- A map click has no height. Recheck only the already-selected surface in its
-- exact cell; the caller must still run clearEnd's directed terrain validation.
function E.EndpointOnSurface(st,P,i,point)
    if point.z~=nil or not P.z[i] then return nil end
    if math.floor((point.x-st.x0)/st.cs)~=P.x[i] or math.floor((point.y-st.y0)/st.cs)~=P.y[i] then return nil end
    return {x=point.x,y=point.y,z=P.z[i],band=point.band}
end
-- A baked, directed same-cell descent is not a missing terrain connection.
-- Limit this exception to five yards; longer drops and nonlocal links stay refused.
local function shortDescent(P,i)
    local dz=P.z[i]-P.z[i-1]
    return P.x[i]==P.x[i-1] and P.y[i]==P.y[i-1] and dz<0 and dz>=-5
end
Grid.smooth=function(st,P,ends)
    local n=#P.x
    local links={0};local keep={1}
    local ks,ns,costs,wet={}, {}, {}, {}
    for i=2,n do
        Grid.tick()
        local valid=false
        for j=1,Grid.neighbours(st,P.k[i-1],P.n[i-1],P.x[i-1],P.y[i-1],P.x[i]-P.x[i-1],P.y[i]-P.y[i-1],true,ks,ns,costs,nil,wet) do
            if ks[j]==P.k[i] and ns[j]==P.n[i] and (costs[j]==0 or wet[j] or shortDescent(P,i)) then valid=true end
        end
        if not valid then
            return nil,{stage="terrain-link",index=i,dx=P.x[i]-P.x[i-1],dy=P.y[i]-P.y[i-1],dz=P.z[i]-P.z[i-1]}
        end
        links[i]=0
    end
    -- Only merge collinear, equal-slope consecutive edges. This is the exact same line,
    -- not a shortcut across cells that the search did not traverse.
    for i=2,n-1 do
        if P.x[i]-P.x[i-1]~=P.x[i+1]-P.x[i] or P.y[i]-P.y[i-1]~=P.y[i+1]-P.y[i]
            or P.z[i]-P.z[i-1]~=P.z[i+1]-P.z[i] then keep[#keep+1]=i end
    end
    if n>1 then keep[#keep+1]=n end
    return keep,true,true,links
end
