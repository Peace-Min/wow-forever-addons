-- GPL-3.0-or-later. Bounded A* over the original SPF directed Nav neighbours.
-- Used only after the abstract/refined route has failed; never joins unproved chords.
local _,E=...
local Grid=E.PathGrid
E.GridLimits={expanded=32768,discovered=131072,points=8192}
function E.CheckedGridPath(map,from,to,waterWalking,hz,job)
    local st=Grid.State(map);if not st then return nil,'nodata' end
    local sk,sc=Grid.locate(st,from.x,from.y);local tk,tc=Grid.locate(st,to.x,to.y)
    if not sk or not tk then return nil,'outside' end
    local swim=waterWalking and 1 or st.swim
    local function centre(k,n)
        local cell=Grid.cellOf(st,k,n)
        return {map=map,x=st.x0+(math.floor(k/st.ny)*st.C+math.floor(cell/st.C)+.5)*st.cs,
            y=st.y0+((k%st.ny)*st.C+cell%st.C+.5)*st.cs,z=st.z[k][n+1]}
    end
    local function candidates(k,cell,point)
        local list={};local val=Grid.grid(st,k);if not val then return list end
        local function add(n)
            if val[n+1] and val[n+1]~=0 and st.z[k][n+1]~=nil and
                (not point.band or (E.Band and E.Band.Holds(point.band,st.z[k][n+1]))) then list[#list+1]=n end
        end
        if point.z~=nil then local n,gap=Grid.standing(st,k,cell,point.z);if n and gap<=10 then add(n) end
        else
            add(cell);local at=st.at[k];local n=at[-(cell+1)]
            while n and at[n+1]==cell do add(n);n=n+1 end
        end
        return list
    end
    local starts,goals=candidates(sk,sc,from),candidates(tk,tc,to)
    if #starts==0 or #goals==0 then return nil,'offmesh' end
    local function connector(k,n,point,outbound)
        local p=centre(k,n);local a,b=outbound and point or p,outbound and p or point
        local reached,node,cost=Grid.toward(st,{swim=swim},k,n,(a.x-st.x0)/st.cs,(a.y-st.y0)/st.cs,
            (b.x-st.x0)/st.cs,(b.y-st.y0)/st.cs,st.val[k][n+1]==2,nil,nil,true,k,n,true)
        return reached==k and node==n and cost or nil
    end
    local goalsByNode={};for _,n in ipairs(goals)do local cost=connector(tk,n,to,false);if cost then goalsByNode[tk*1048576+n]=cost end end
    if not next(goalsByNode)then return nil,'offmesh' end
    local heap,seen={},{};local discovered,expanded=0,0
    local function limit()
        if job then job.tcFallback={expanded=expanded,discovered=discovered,limited=true,reason="searchlimit"}end
        return nil,"searchlimit"
    end
    local function push(entry)
        local i=#heap+1;heap[i]=entry
        while i>1 do local p=math.floor(i/2);if heap[p].f<=entry.f then break end;heap[i]=heap[p];i=p;heap[i]=entry end
    end
    local function pop()
        local first=heap[1];local last=table.remove(heap);if #heap>0 then
            local i=1;heap[1]=last
            while i*2<=#heap do local c=i*2;if c<#heap and heap[c+1].f<heap[c].f then c=c+1 end
                if heap[c].f>=last.f then break end;heap[i]=heap[c];i=c;heap[i]=last end
        end;return first
    end
    local function heuristic(p)return math.sqrt((p.x-to.x)^2+(p.y-to.y)^2)end
    for _,n in ipairs(starts)do local cost=connector(sk,n,from,true);if cost then
        if discovered>=E.GridLimits.discovered then return limit() end
        local p=centre(sk,n);local id=sk*1048576+n;local a={id=id,k=sk,n=n,p=p,g=cost,f=cost+heuristic(p)}
        seen[id]=a;discovered=discovered+1;push(a)
    end end
    local ks,ns,costs,walk={},{},{},{}
    local bestGoal,bestTotal
    local function completed(a,total)
        local reversed={};local entry=a
        while entry do
            Grid.tick();if job and job.cancelled then return nil,'cancelled' end
            reversed[#reversed+1]=entry.p;entry=entry.parent
        end
        if #reversed+2>E.GridLimits.points then return limit() end
        local first=reversed[#reversed];local points={{map=map,x=from.x,y=from.y,z=from.z or first.z}}
        for i=#reversed,1,-1 do Grid.tick();points[#points+1]=reversed[i]end
        points[#points+1]={map=map,x=to.x,y=to.y,z=to.z or a.p.z};points.checkedFallback=true
        if job then job.tcFallback={expanded=expanded,discovered=discovered,points=#points}end
        return points,total
    end
    while #heap>0 do
        Grid.tick();if job and job.cancelled then return nil,'cancelled' end
        if bestGoal and heap[1].f>=bestTotal then return completed(bestGoal,bestTotal)end
        local a=pop()
        if seen[a.id]==a and not a.closed then
            expanded=expanded+1
            if expanded>E.GridLimits.expanded then return limit() end
            local lastCost=goalsByNode[a.id]
            if lastCost and (not bestTotal or a.g+lastCost<bestTotal)then bestGoal=a;bestTotal=a.g+lastCost end
            a.closed=true;Grid.Hold(job,st,a.k)
            local gx,gy=math.floor((a.p.x-st.x0)/st.cs),math.floor((a.p.y-st.y0)/st.cs)
            for dx=-1,1 do for dy=-1,1 do
                for j=1,Grid.neighbours(st,a.k,a.n,gx,gy,dx,dy,true,ks,ns,costs,nil,walk)do
                    local k,n=ks[j],ns[j];local p=centre(k,n);local dz=p.z-a.p.z
                    local permitted,edgeCost,edgeWalk=E.DirectedSurfaceEdge(st,a.k,a.n,gx,gy,dx,dy,k,n)
                    local shortDrop=dx==0 and dy==0 and dz<0 and dz>=-5
                    if permitted and (edgeCost==0 or edgeWalk or shortDrop) then
                        local distance=math.sqrt((p.x-a.p.x)^2+(p.y-a.p.y)^2)
                        local weight=math.max(distance,edgeCost)*(st.val[k][n+1]==2 and swim or 1)
                        if hz and hz.roads then weight=weight*(1+(hz.roadFactor-1)*(1-Grid.roadNode(st,k,n)))end
                        local id=k*1048576+n;local g=a.g+weight;local old=seen[id]
                        if not old or g<old.g then
                            if not old then discovered=discovered+1 end
                            if discovered>E.GridLimits.discovered then return limit() end
                            local b={id=id,k=k,n=n,p=p,g=g,f=g+heuristic(p),parent=a};seen[id]=b;push(b)
                        end
                    end
                end
            end end
        end
    end
    if bestGoal then return completed(bestGoal,bestTotal)end
    if job then job.tcFallback={expanded=expanded,discovered=discovered,reason='unreachable'}end
    return nil,'unreachable'
end
