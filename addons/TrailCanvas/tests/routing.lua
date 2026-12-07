local Mock=assert(loadfile('tests/wow_mock.lua'))()
local queue={}
local now=0
C_Timer={After=function(seconds,fn) queue[#queue+1]={at=now+seconds,fn=fn} end}
C_EncodingUtil={DecodeBase64=NativeDecode,DecompressString=NativeInflate}
Enum={CompressionMethod={Zlib=1}}
debugprofilestop=NativeClock
function UnitOnTaxi() return false end
function geterrorhandler() return function(message) error(message) end end
local foreign={sentinel=true};ShortestPathForeverPathData=foreign
ShortestPathForever={sentinel=true,API={PlanRoute=function() error('External SPF must never be called') end}}
local NS={};assert(loadfile('addon/TrailCanvas/Core/Main.lua'))('TrailCanvas',NS)
local E=NS.EmbeddedRouting
local passed,failed=0,0
local function test(name,fn)
    local ok,reason=pcall(fn)
    if ok then passed=passed+1;print('PASS '..name)
    else failed=failed+1;print('FAIL '..name..': '..tostring(reason)) end
end
local slices={}
local function drain(window)
    local count,limit=0,now+(window or 1)
    while #queue>0 do
        table.sort(queue,function(a,b) return a.at<b.at end)
        if queue[1].at>limit then break end
        local item=table.remove(queue,1);now=item.at
        local started=NativeClock();item.fn();slices[#slices+1]=NativeClock()-started;count=count+1
        assert(count<20000,'scheduler did not settle')
    end
    return count
end
test('private embedded data preserves external SPF globals and contains all three navigation maps',function()
    assert(ShortestPathForeverPathData==foreign and foreign[1]==nil and ShortestPathForever.sentinel)
    assert(E.NavData[0] and E.NavData[1] and E.NavData[2991] and E.Path.HasData(1) and E.Available())
end)
-- Real world coordinates: Gadgetzan, Crossroads, Stormwind and Ironforge. Short walks keep CI bounded.
local cases={
    {name='Gadgetzan to eastern road',map=1,x=-7175,y=-3785,dx=225,dy=-965},
    {name='Crossroads',map=1,x=-450,y=-2650,dx=90,dy=-30},
    {name='Stormwind',map=0,x=-8833,y=628,dx=65,dy=15},
    {name='Stormwind trade to cathedral',map=0,x=-8833,y=628,dx=313,dy=172},
    {name='Stormwind gate to cathedral',map=0,x=-9077.7,y=425.4,dx=557.7,dy=374.6},
    {name='Ironforge',map=0,x=-4918,y=-940,dx=45,dy=40},
}
local realPoints,originalCase
for _,c in ipairs(cases) do
    test('checked-or-original real route: '..c.name,function()
        local points,cost,details
        E.FindRoute(c.map,{x=c.x,y=c.y},{x=c.x+c.dx,y=c.y+c.dy},function(p,r,m) points,cost,details=p,r,m end,false,E.profile,false)
        local frames=drain()
        assert(points and #points>=2,c.name..' failed: '..tostring(cost))
        assert(type(cost)=='number' and cost>0)
        for _,p in ipairs(points) do assert(p.map==c.map and NS.Geometry.Finite(p.x) and NS.Geometry.Finite(p.y)) end
        print(string.format('ROUTE %s points=%d cost=%.1f slices=%d',c.name,#points,cost,frames))
        realPoints=points
        if c.name=='Stormwind gate to cathedral' then originalCase={points=points,cost=cost,details=details}end
    end)
end
test('original fallback preserves raw API geometry and isolated decoder state',function()
    assert(originalCase and originalCase.details.method=='original-fallback' and not originalCase.details.clearanceVerified)
    local original=E.GetOriginalEngine()
    assert(original.NavData~=E.NavData and original.NavData[0].packed~=E.NavData[0].packed)
    assert(original.PathGrid~=E.PathGrid and original.PathGrid.smooth~=E.PathGrid.smooth)
    local raw,cost=original.Path.FindSync(0,{x=-9077.7,y=425.4},{x=-8520,y=800},false,E.profile)
    assert(raw and #raw==#originalCase.points and math.abs(cost-originalCase.cost)<.001)
    for i,p in ipairs(raw)do local actual=originalCase.points[i]
        assert(p.x==actual.x and p.y==actual.y and p.z==actual.z and p.map==actual.map and p.jump==actual.jump)
    end
    assert(ShortestPathForeverPathData==foreign and ShortestPathForever.sentinel)
end)
test('unknown endpoint height reuses only the selected surface in the exact same cell',function()
    local st={x0=0,y0=0,cs=8}
    local P={x={1},y={2},z={99}}
    local input={x=9,y=18,band={low=90,high=100}}
    local p=assert(E.EndpointOnSurface(st,P,1,input));assert(p.z==99 and input.z==nil and p.band==input.band)
    assert(not E.EndpointOnSurface(st,P,1,{x=9,y=18,z=94}))
    assert(not E.EndpointOnSurface(st,P,1,{x=9,y=18,z=0}))
    assert(not E.EndpointOnSurface(st,P,1,{x=17,y=18}))
    assert(not E.EndpointOnSurface(st,P,1,{x=9,y=26}))
end)
test('real original fallback pauses during combat and releases its cancelled coroutine',function()
    local key=E.profile.key;E.profile.key='audit:cancel-original';E.GetOriginalEngine().Path.ClearCaches()
    local called=false
    local job=E.FindRoute(0,{x=-9077.7,y=425.4},{x=-8520,y=800},function()called=true end,false,E.profile,false)
    local ok,reason=pcall(function()
        local steps=0
        while not job.original or (job.original.frames or 0)<2 do
            table.sort(queue,function(a,b)return a.at<b.at end);local item=table.remove(queue,1);assert(item,'missing original search timer')
            now=item.at;item.fn();steps=steps+1;assert(steps<20000 and not job.done,'original phase finished before cancellation fixture')
        end
        Mock.combat=true;local frames=job.original.frames;drain();assert(not called and job.original.frames==frames)
        E.CancelRoute(job);assert(job.cancelled and job.primary.cancelled and job.original.cancelled and job.original.co==nil)
    end)
    E.CancelRoute(job);Mock.combat=false;E.profile.key=key
    for _,f in ipairs(Mock.frames)do if f.PLAYER_REGEN_ENABLED and f.scripts.OnEvent then
        f.UnregisterEvent=function(self,event)self[event]=nil end;f.scripts.OnEvent(f,'PLAYER_REGEN_ENABLED')
    end end
    drain();assert(ok,reason);assert(not called)
end)

test('strict grid adapter preserves a U-shaped obstacle detour and rejects an unchecked jump',function()
    local P={x={0,0,0,1,2,2,2},y={0,1,2,2,2,1,0},z={0,0,0,0,0,0,0},k={0,0,0,0,0,0,0},n={0,1,2,3,4,5,6}}
    local host={PathGrid={tick=function() end,neighbours=function(_,_,node,gx,gy,dx,dy,_,ks,ns,costs)
        local next=node+2
        if P.x[next] and dx==P.x[next]-gx and dy==P.y[next]-gy then ks[1]=0;ns[1]=node+1;costs[1]=0;return 1 end
        return 0
    end}}
    assert(loadfile('addon/TrailCanvas/Core/TerrainPath.lua'))('TrailCanvas',host)
    local keep=assert(host.PathGrid.smooth({},P,{}));assert(#keep==4 and keep[2]==3 and keep[3]==5)
    P.n[4]=99;assert(host.PathGrid.smooth({},P,{})==nil)
end)
test('verified short same-cell descent is allowed but reverse, large and absent links fail closed',function()
    local P={x={0,0},y={0,0},z={10,6},k={0,0},n={1,2}}
    local connected=true
    local host={PathGrid={tick=function() end,neighbours=function(_,_,node,_,_,_,_,_,ks,ns,costs,_,wet)
        if not connected then return 0 end
        ks[1]=0;ns[1]=node+1;costs[1]=5;wet[1]=false;return 1
    end}}
    assert(loadfile('addon/TrailCanvas/Core/TerrainPath.lua'))('TrailCanvas',host)
    assert(host.PathGrid.smooth({},P,{}))
    P.z={6,10};assert(not host.PathGrid.smooth({},P,{}))
    P.z={20,6};assert(not host.PathGrid.smooth({},P,{}))
    P.z={10,6};P.x={0,1};assert(not host.PathGrid.smooth({},P,{}))
    P.x={0,0};connected=false;assert(not host.PathGrid.smooth({},P,{}))
end)

test('Moonglade route reaches its destination under checked-or-original policy',function()
    local points,cost
    E.FindRoute(1,{x=7885.8,y=-2307.1},{x=8031.3945,y=-2697.6709},function(p,r) points,cost=p,r end,false,E.profile,true)
    local slices=drain()
    assert(points and #points>2,'Moonglade failed: '..tostring(cost))
    local found=false
    for i=2,#points do
        local a,b=points[i-1],points[i]
        if a.x==b.x and a.y==b.y and a.z and b.z and a.z-b.z==4 then found=true end
    end
    assert(NS.Geometry.Distance(points[#points],{x=8031.3945,y=-2697.6709})<12,'destination was lost')
    assert(NS.Recommended.Convert({backend='embedded',instance=1,worldPoints=points},1))
    print(string.format('MOONGLADE points=%d cost=%.1f slices=%d',#points,cost,slices))
end)

test('long inter-zone terrain route computes without the old point limit',function()
    local points,reason
    E.FindRoute(1,{x=-7175,y=-3785},{x=-450,y=-2650},function(p,r) points,reason=p,r end,false,E.profile,true)
    local slices=drain()
    assert(points and #points>=2,'long route failed: '..tostring(reason))
    local converted=assert(NS.Recommended.Convert({backend='embedded',instance=1,worldPoints=points},1))
    assert(#converted>=2)
    print(string.format('LONG ROUTE points=%d cost=%.1f slices=%d',#points,reason,slices))
end)
test('real decoded route converts to editable world geometry without changing the points',function()
    local map=realPoints[1].map
    local converted=assert(NS.Recommended.Convert({backend='embedded',instance=map,worldPoints=realPoints},map))
    assert(#converted==#realPoints)
    for i,p in ipairs(converted) do assert(p.x==realPoints[i].x and p.y==realPoints[i].y) end
end)
test('unknown navigation map reports nodata rather than a fabricated straight line',function()
    local reason;E.Path.Find(999999,{x=0,y=0},{x=20,y=20},function(_,r) reason=r end,false,E.profile,false)
    drain();assert(reason=='nodata')
end)
test('cancelled real walking search never delivers an answer',function()
    local called=false
    local job=E.Path.Find(1,{x=-7175,y=-3785},{x=-7105,y=-3765},function() called=true end,false,E.profile,false)
    E.Path.Cancel(job);drain();assert(not called and job.cancelled)
end)
test('search yields through combat and resumes only after the registered combat-end event',function()
    local called=false;Mock.combat=true
    E.Path.Find(1,{x=-7175,y=-3785},{x=-7105,y=-3765},function(p) called=p~=nil end,false,E.profile,false)
    drain();assert(not called)
    Mock.combat=false
    for _,f in ipairs(Mock.frames) do if f.PLAYER_REGEN_ENABLED and f.scripts.OnEvent then
        f.UnregisterEvent=function(self,event) self[event]=nil end;f.scripts.OnEvent(f,'PLAYER_REGEN_ENABLED')
    end end
    drain();assert(called)
end)
test('mid-search combat and cancellation resume no stale result and release the coroutine',function()
    local budget=E.Path.budget;E.Path.budget=.001
    local called=false
    local job=E.Path.Find(1,{x=-7175,y=-3785},{x=-400,y=-2480},function()called=true end,false,E.profile,false)
    table.sort(queue,function(a,b)return a.at<b.at end)
    local first=table.remove(queue,1);first.fn();assert(not called and not job.done)
    Mock.combat=true;drain();assert(not called and not job.done)
    E.Path.Cancel(job);Mock.combat=false
    for _,f in ipairs(Mock.frames)do if f.PLAYER_REGEN_ENABLED and f.scripts.OnEvent then
        f.UnregisterEvent=function(self,event)self[event]=nil end;f.scripts.OnEvent(f,'PLAYER_REGEN_ENABLED')
    end end
    drain();assert(not called and job.cancelled and job.co==nil)
    E.Path.budget=budget
end)

test('floor sampling uses lazy terrain decoding without the client placeholder height',function()
    E.Floor.Sample(1,-7175,-3785);drain();E.Floor.Sample(1,-7175,-3785)
    local height=E.Floor.Height(1,-7175,-3785)
    assert(height==nil or height~=0)
end)
test('known single floor is observed, saved and restored with an exact positive height',function()
    ShortestPathForever=nil;NS.Init();E.Floor.Forget()
    local st=E.PathGrid.State(1);local k,cell=E.PathGrid.locate(st,-7175,-3785);local v=E.PathGrid.grid(st,k)
    local selected
    for n=0,st.C*st.C-1 do if v[n+1]~=0 and v[n+1]~=2 and not st.at[k][-(n+1)] then selected=n;break end end
    assert(selected,'single floor fixture absent')
    local x=st.x0+(math.floor(k/st.ny)*st.C+math.floor(selected/st.C)+.5)*st.cs
    local y=st.y0+((k%st.ny)*st.C+selected%st.C+.5)*st.cs
    local expected=st.z[k][selected+1];Mock.player={x=x,y=y,z=0};Mock.instance=1
    local oldInstance=IsInInstance;IsInInstance=function() return false end
    E.Floor.Sample(1,x,y);drain();E.Floor.Sample(1,x,y)
    assert(E.Floor.Height(1,x,y)==expected,'floor must resolve, not silently remain nil')
    local band=assert(E.Floor.Band(1,x,y));assert(band.lo<=expected and band.hi>=expected)
    assert(E.Floor.Height(1,x+100,y)==nil)
    for _,f in ipairs(Mock.frames) do if f~=NS.frame and f.PLAYER_LOGOUT and f.scripts.OnEvent then f.scripts.OnEvent(f,'PLAYER_LOGOUT') end end
    local record=assert(E.charDB.floor);assert(record.z==expected and record.map==1 and record.nav==E.NavVersion())
    local copy=NS.Geometry.Copy(record);E.Floor.Forget();E.charDB.floor=copy;E.Floor.EnterWorld()
    E.Floor.Sample(1,x,y);drain();E.Floor.Sample(1,x,y);assert(E.Floor.Height(1,x,y)==expected)
    IsInInstance=oldInstance;E.Floor.Forget();Mock.player={x=-7175,y=-3785,z=0}
end)

test('roads-only preference profile uses baked road data without NPC threat or transport modules',function()
    assert(E.RoadCells and E.RoadEdges and E.RoadNodeCoverage)
    assert(E.profile.roads and E.profile.roadFactor==1.5 and E.profile.Point(1,0,0)==1)
    assert(not E.profile.Charged(1,0,0,10,10) and not E.Journey and not E.API.StartJourney)
end)
local originalFrom,originalTo=NS.Coordinates.FromMap,NS.Coordinates.ToMap
local target={x=-7105,y=-3765}
NS.Coordinates.FromMap=function() return target,1 end
NS.Coordinates.ToMap=function() return .5,.5 end
Mock.player={x=-7175,y=-3785,z=0};Mock.instance=1
test('embedded recommendation runs end to end with SPF absent and remains undoable and editable',function()
    ShortestPathForever=nil;NS.Init();NS.SetDestination(target,1,1446)
    assert(#NS.model.route.points==2 and NS.Recommended.queued)
    NS.Recommended.Update();assert(NS.Recommended.pending)
    drain();assert(NS.model.route.planner=='SPF' and NS.model.route.navVersion=='SPF-1.53.2' and not NS.Recommended.pending)
    NS.Undo();assert(#NS.model.route.points==2 and NS.model.route.planner==nil)
    NS.Redo();assert(NS.model.route.planner=='SPF')
    assert(NS.model:BeginDrag(2,{x=-7120,y=-3770}));NS.model:FinishDrag(true)
end)
test('adapter does not pass the placeholder character z to the terrain engine',function()
    local cancel=assert(E.API.PlanRoute('test','player',{map=1446,x=.5,y=.5},function() end))
    local z=E.lastJob.from.z
    assert(z==nil or z~=0);cancel();drain()
end)
test('adapter cancellation stops a native terrain request before its callback',function()
    local called=false
    local cancel=assert(E.API.PlanRoute('test','player',{map=1446,x=.5,y=.5},function() called=true end))
    cancel();drain();assert(not called)
end)
test('missing game decompression support refuses recommendation and preserves the existing path',function()
    local revision=NS.model.revision;local saved=C_EncodingUtil;C_EncodingUtil=nil
    assert(not NS.Recommended.Request() and NS.model.revision==revision);C_EncodingUtil=saved
end)
test('new embedded requests are refused during combat without changing the route',function()
    Mock.combat=true;local revision=NS.model.revision
    assert(not NS.Recommended.Request() and NS.model.revision==revision)
    Mock.combat=false
end)
test('failed requests retain bounded local history with endpoint cause and cancellation suppresses stale failure',function()
    local find=E.FindRoute;local pending={}
    E.FindRoute=function(_,_,_,cb) local job={tcFailure={stage='endpoint',start=true,goal=false}};pending[#pending+1]={callback=cb,job=job};return job end
    local history=NS.db.routingFailures;NS.db.routingFailures={}
    for i=1,7 do
        assert(E.API.PlanRoute('test','player',{map=1446,x=.5,y=.5},function(p,r) assert(not p and r=='offmesh') end))
        pending[i].callback(nil,'offmesh')
    end
    assert(#NS.db.routingFailures==5 and NS.db.routingFailures[5].detail.stage=='endpoint')
    assert(E.lastRequest.state=='failed' and E.lastRequest.reason=='offmesh' and E.lastRequest.goal.worldX==target.x)
    local cancel=assert(E.API.PlanRoute('test','player',{map=1446,x=.5,y=.5},function() error('cancelled response') end))
    cancel();pending[8].callback(nil,'unreachable');assert(#NS.db.routingFailures==5 and E.lastRequest.state=='cancelled')
    E.FindRoute=find;NS.db.routingFailures=history
end)
test('malformed goal and callback input is refused without starting work',function()
    local before=E.lastJob
    for _,goal in ipairs({false,12,{}, {map=1,x=0/0,y=.5}, {map=1,x=math.huge,y=.5}, {map=1,x=1.1,y=.5}, {map=1,x=.5,y=-.1}})do
        local ok,cancel,reason=pcall(E.API.PlanRoute,'test','player',goal,function()end)
        assert(ok and cancel==nil and reason=='outside' and E.lastJob==before)
    end
    local ok,cancel,reason=pcall(E.API.PlanRoute,'test','player',nil,function()end);assert(ok and not cancel and reason=='outside')
    assert(not E.API.PlanRoute('test','player',{map=1446,x=.5,y=.5},nil))
end)
NS.Coordinates.FromMap,NS.Coordinates.ToMap=originalFrom,originalTo
assert(#NS.errors==0,'runtime errors recorded')
table.sort(slices)
print(string.format('HOST SLICES count=%d p95_ms=%.3f max_ms=%.3f; test host only, not client frame times',#slices,slices[math.max(1,math.ceil(#slices*.95))] or 0,slices[#slices] or 0))
if failed>0 then
    print(string.format('ROUTING FAILURE: %d passed; %d failed',passed,failed))
    error('routing regression failures: '..failed)
end
print(string.format('ROUTING RESULT: %d tests passed',passed))
