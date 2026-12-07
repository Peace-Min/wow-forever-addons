-- TrailCanvas GPL-3.0-or-later adaptation of the SPF grid contract.
-- Retain the refined walk's consecutive terrain steps, without string-pulled chords.
local _,E=...
local Grid=E.PathGrid
E.StrictWalk=true
-- Water permission is chosen from the actual endpoint surfaces, never used to
-- bypass dry clearance on a dry-to-dry step. Keep this separate from WALK flags.
function E.DirectedSurfaceEdge(st,k,node,gx,gy,dx,dy,tk,tn)
    local source=Grid.grid(st,k);local target=Grid.grid(st,tk)
    if not source or not target then return false end
    local water=source[node+1]==2 or target[tn+1]==2
    local ks,ns,costs,walk={},{},{},{}
    for j=1,Grid.neighbours(st,k,node,gx,gy,dx,dy,water,ks,ns,costs,nil,walk)do
        if ks[j]==tk and ns[j]==tn then return true,costs[j],walk[j]end
    end
    return false
end
-- Adjacent cells need no abstract entrance rescue. Authorize the exact chord
-- only through the original directed surface walker, rejecting costed links,
-- missing cells, floor changes without a connection, and conflicting known z.
function E.CheckedLocalPath(st,map,from,to,waterWalking)
    if st.map and st.map~=map then return nil end
    local fx,fy=(from.x-st.x0)/st.cs,(from.y-st.y0)/st.cs
    local tx,ty=(to.x-st.x0)/st.cs,(to.y-st.y0)/st.cs
    if math.abs(math.floor(fx)-math.floor(tx))>1 or math.abs(math.floor(fy)-math.floor(ty))>1 then return nil end
    local sk,sc=Grid.locate(st,from.x,from.y);local tk,tc=Grid.locate(st,to.x,to.y)
    if not sk or not tk then return nil end
    local function candidates(k,cell,point)
        local out={};local values
        if Grid.grid then values=Grid.grid(st,k) else values=st.val[k] end
        if not values then return out end
        local function add(node)
            if values[node+1] and st.z[k][node+1]~=nil and values[node+1]~=0 and values[node+1]~=2 and (not point.band or
                (E.Band and E.Band.Holds(point.band,st.z[k][node+1]))) then out[#out+1]=node end
        end
        if point.z~=nil then
            local node,gap=Grid.standing(st,k,cell,point.z)
            if node and gap<=10 then add(node) end
        else
            add(cell)
            local at=st.at and st.at[k]
            local node=at and at[-(cell+1)]
            while node and at[node+1]==cell do add(node);node=node+1 end
        end
        return out
    end
    local starts,goals=candidates(sk,sc,from),candidates(tk,tc,to)
    local best,bestCost
    for _,sn in ipairs(starts) do for _,tn in ipairs(goals) do
        Grid.tick()
        local p={swim=waterWalking and 1 or st.swim}
        local k,n,cost=Grid.toward(st,p,sk,sn,fx,fy,tx,ty,false,nil,nil,true,tk,tn,true)
        if k==tk and n==tn and type(cost)=="number" and cost>=0 and cost<math.huge and (not bestCost or cost<bestCost) then
            best={{map=map,x=from.x,y=from.y,z=from.z or st.z[sk][sn+1]},
                {map=map,x=to.x,y=to.y,z=to.z or st.z[tk][tn+1]},localVerified=true}
            bestCost=cost
        end
    end end
    if best or not Grid.neighbours or not st.C then return best,bestCost end
    -- A centre-only ramp may need a same-cell layer transition before the next
    -- step. Search a bounded local grid instead of relaxing chord clearance.
    local minX,maxX=math.min(math.floor(fx),math.floor(tx))-1,math.max(math.floor(fx),math.floor(tx))+1
    local minY,maxY=math.min(math.floor(fy),math.floor(ty))-1,math.max(math.floor(fy),math.floor(ty))+1
    local queue,seen={},{}
    local function centre(k,node)
        local cell=Grid.cellOf(st,k,node)
        return {map=map,x=st.x0+(math.floor(k/st.ny)*st.C+math.floor(cell/st.C)+.5)*st.cs,
            y=st.y0+((k%st.ny)*st.C+cell%st.C+.5)*st.cs,z=st.z[k][node+1]}
    end
    local goalsByNode={};for _,n in ipairs(goals) do goalsByNode[tk*1048576+n]=true end
    for _,n in ipairs(starts) do
        local c=centre(sk,n);local p={swim=1}
        local k,reached,cost=Grid.toward(st,p,sk,n,fx,fy,(c.x-st.x0)/st.cs,(c.y-st.y0)/st.cs,false,nil,nil,true,sk,n,true)
        if k==sk and reached==n then
            local entry={k=sk,n=n,p=c,cost=cost,first={map=map,x=from.x,y=from.y,z=from.z or c.z}}
            queue[#queue+1]=entry;seen[sk*1048576+n]=entry
        end
    end
    local head=1;local ks,ns,costs,walk={},{},{},{}
    while queue[head] and head<=256 do
        Grid.tick()
        local a=queue[head];head=head+1
        if goalsByNode[a.k*1048576+a.n] then
            local p={swim=1};local k,reached,cost=Grid.toward(st,p,a.k,a.n,(a.p.x-st.x0)/st.cs,(a.p.y-st.y0)/st.cs,tx,ty,false,nil,nil,true,tk,a.n,true)
            if k==tk and reached==a.n then
                local reversed={};local entry=a
                while entry do reversed[#reversed+1]=entry.p;entry=entry.parent end
                local points={a.first}
                for i=#reversed,1,-1 do points[#points+1]=reversed[i] end
                points[#points+1]={map=map,x=to.x,y=to.y,z=to.z or a.p.z};points.localVerified=true
                return points,a.cost+cost
            end
        end
        local gx,gy=math.floor((a.p.x-st.x0)/st.cs),math.floor((a.p.y-st.y0)/st.cs)
        for dx=-1,1 do for dy=-1,1 do
            if gx+dx>=minX and gx+dx<=maxX and gy+dy>=minY and gy+dy<=maxY then
                for j=1,Grid.neighbours(st,a.k,a.n,gx,gy,dx,dy,false,ks,ns,costs,nil,walk) do
                    local id=ks[j]*1048576+ns[j]
                    if #queue<256 and not seen[id] and (costs[j]==0 or walk[j]) and st.val[ks[j]][ns[j]+1]~=2 then
                        local c=centre(ks[j],ns[j]);local distance=math.sqrt((c.x-a.p.x)^2+(c.y-a.p.y)^2)
                        local entry={k=ks[j],n=ns[j],p=c,parent=a,first=a.first,cost=a.cost+(costs[j]>0 and costs[j] or distance)}
                        seen[id]=entry;queue[#queue+1]=entry
                    end
                end
            end
        end end
    end
    return nil
end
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
        local valid=false;local rejected
        local a=Grid.grid and Grid.grid(st,P.k[i-1]);local b=Grid.grid and Grid.grid(st,P.k[i])
        local water=a and b and (a[P.n[i-1]+1]==2 or b[P.n[i]+1]==2) or false
        for j=1,Grid.neighbours(st,P.k[i-1],P.n[i-1],P.x[i-1],P.y[i-1],P.x[i]-P.x[i-1],P.y[i]-P.y[i-1],water,ks,ns,costs,nil,wet) do
            if ks[j]==P.k[i] and ns[j]==P.n[i] then
                if costs[j]==0 or wet[j] or shortDescent(P,i) then valid=true
                else rejected={cost=costs[j],walk=wet[j]} end
            end
        end
        if not valid then
            E.lastTerrainFailure={stage="terrain-link",index=i,dx=P.x[i]-P.x[i-1],dy=P.y[i]-P.y[i-1],dz=P.z[i]-P.z[i-1],cost=rejected and rejected.cost,policy=rejected and "nonwalking-link" or "missing-directed-edge"}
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
