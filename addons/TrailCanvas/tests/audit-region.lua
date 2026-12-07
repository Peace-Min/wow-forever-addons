-- Deterministic corpus audit. API/UI are mocked; both engines read pinned real Nav.
local Mock=assert(loadfile('tests/wow_mock.lua'))()
C_EncodingUtil={DecodeBase64=NativeDecode,DecompressString=NativeInflate};Enum={CompressionMethod={Zlib=1}}
debugprofilestop=NativeClock
local timers={};local virtualTime=0
C_Timer={After=function(delay,fn)timers[#timers+1]={at=virtualTime+delay,fn=fn}end}
function UnitOnTaxi() return false end
local NS={};assert(loadfile('addon/TrailCanvas/Core/Main.lua'))('TrailCanvas',NS)
local E=NS.EmbeddedRouting;local Grid=E.PathGrid
ShortestPathForeverPathData=NS.Geometry.Copy(E.NavData)
local raw={RoadCells=E.RoadCells,RoadEdges=E.RoadEdges,RoadNodeCoverage=E.RoadNodeCoverage}
for _,file in ipairs({'PathCeiling','PathGrid','Path'}) do assert(loadfile('addon/TrailCanvas/Vendor/SPFWalking/Routing/'..file..'.lua'))('AuditBaseline',raw) end
local zone=AuditZone
local st=Grid.State(zone.map)
local ks,ns,costs,walk={},{},{},{}
local function position(k,node)
 local cell=Grid.cellOf(st,k,node)
 return {x=st.x0+(math.floor(k/st.ny)*st.C+math.floor(cell/st.C)+.5)*st.cs,y=st.y0+((k%st.ny)*st.C+cell%st.C+.5)*st.cs,z=st.z[k][node+1]}
end
local anchors={};local chosen,nextPoint
for _,p in ipairs(zone.candidates) do
 local k,cell=Grid.locate(st,p.x,p.y)
 if k then
  local v=Grid.grid(st,k)
  if v and v[cell+1] and v[cell+1]~=0 and v[cell+1]~=2 then
   local a=position(k,cell);anchors[#anchors+1]=a
   if not chosen then
    for dx=-1,1 do for dy=-1,1 do if dx~=0 or dy~=0 then
     local count=Grid.neighbours(st,k,cell,math.floor((a.x-st.x0)/st.cs),math.floor((a.y-st.y0)/st.cs),dx,dy,false,ks,ns,costs,nil,walk)
     for j=1,count do if costs[j]==0 or walk[j] then chosen=a;nextPoint=position(ks[j],ns[j]);break end end
    end end end
   end
  end
 end
end
local function validatePolyline(points)
 if not points then return true,0,0 end
 local checked,vertical=0,0
 local st=Grid.State(zone.map)
 local function candidates(p)
  local k,c=Grid.locate(st,p.x,p.y);if not k then return nil,{} end
  local v=Grid.grid(st,k);if not v then return nil,{} end
  local nodes={}
  if p.z~=nil then local n,g=Grid.standing(st,k,c,p.z);if n and g<=10 then nodes[1]=n end
  else
   if v[c+1]~=0 then nodes[#nodes+1]=c end
   local at=st.at[k];local n=at[-(c+1)]
   while n and at[n+1]==c do nodes[#nodes+1]=n;n=n+1 end
  end
  return k,nodes
 end
 for i=2,#points do
  local a,b=points[i-1],points[i]
  if NS.Geometry.Distance(a,b)<.01 then
   if a.z and b.z and a.z~=b.z then
    vertical=vertical+1
    local sk,starts=candidates(a);local tk,goals=candidates(b);local valid=false
    if sk and tk then for _,sn in ipairs(starts)do for _,tn in ipairs(goals)do
     local gx,gy=math.floor((a.x-st.x0)/st.cs),math.floor((a.y-st.y0)/st.cs)
     local permitted,cost,walk=E.DirectedSurfaceEdge(st,sk,sn,gx,gy,0,0,tk,tn)
     if permitted and (cost==0 or walk or (a.z-b.z>0 and a.z-b.z<=5))then valid=true end
    end end end
    if not valid then return false,checked,vertical,i end
   end
  else
   local sk,starts=candidates(a);local tk,goals=candidates(b);local valid=false
   if sk and tk then for _,sn in ipairs(starts)do for _,tn in ipairs(goals)do
    local water=st.val[sk][sn+1]==2 or st.val[tk][tn+1]==2
    local k,n=Grid.toward(st,{swim=st.swim},sk,sn,(a.x-st.x0)/st.cs,(a.y-st.y0)/st.cs,(b.x-st.x0)/st.cs,(b.y-st.y0)/st.cs,water,nil,nil,true,tk,tn,false)
    if k==tk and n==tn then valid=true end
   end end end
   if not valid then return false,checked,vertical,i end
   checked=checked+1
  end
 end
 return true,checked,vertical
end
local function strictFind(from,to)
 local done,points,reason=false
 local result
 local job=E.FindRoute(zone.map,from,to,function(p,r,m)done=true;points=p;reason=r;result=m end,false,E.profile,false)
 local failure
 job.onError=function()done=true;reason='error';failure=NS.errors and NS.errors[#NS.errors] and NS.errors[#NS.errors].message or 'unknown' end
 local slices={};local count=0
 while not done do
  table.sort(timers,function(a,b)return a.at<b.at end)
  local timer=table.remove(timers,1);assert(timer,'missing scheduled callback')
  virtualTime=timer.at;local started=NativeClock();timer.fn();slices[#slices+1]=NativeClock()-started
  count=count+1;assert(count<100000,'audit scheduler budget exceeded')
 end
 table.sort(slices)
 E.auditJob={failure=job.tcFailure,search=job.tcFallback,originalInit=job.originalEngine and NS.Geometry.Copy(E.originalInit),error=failure or (reason=='error' and 'engine exception') or nil,method=result and result.method,primaryReason=result and result.primaryReason,slices=count,p95=slices[math.max(1,math.ceil(#slices*.95))],max=slices[#slices]}
 return points,reason
end
local function run(id,pattern,from,to,expected)
 NativeRecord({id=id,zone=zone.id,name=zone.name,map=zone.map,pattern=pattern,status='START',from=from,to=to,expected=expected})
 local start=NativeClock()
 E.lastTerrainFailure=nil;E.auditJob=nil
 local ok,p,reason=pcall(strictFind,from,to)
 local firstJob=E.auditJob
 local rawOK,q,rawReason=pcall(raw.Path.FindSync,zone.map,from,to,false,E.profile)
 local checkRawOK,checkRaw,checkRawReason=pcall(raw.Path.FindSync,zone.map,from,to,false,E.profile)
 local checkOK,check,checkReason=pcall(strictFind,from,to)
 local orderStable=ok==checkOK and rawOK==checkRawOK and (type(p)=='table')==(type(check)=='table') and (type(q)=='table')==(type(checkRaw)=='table')
 if ok and p and checkOK and check then orderStable=orderStable and math.abs(reason-checkReason)<.001 end
 if rawOK and q and checkRawOK and checkRaw then orderStable=orderStable and math.abs(rawReason-checkRawReason)<.001 end
 if ok and not p then orderStable=orderStable and reason==checkReason end
 if rawOK and not q then orderStable=orderStable and rawReason==checkRawReason end
 orderStable=orderStable and firstJob and E.auditJob and firstJob.method==E.auditJob.method

 local geometryOK,segments,vertical,badSegment=validatePolyline(type(p)=='table' and p or nil)
 local baselineGeometryOK,baselineSegments,baselineVertical,baselineBadSegment=validatePolyline(type(q)=='table' and q or nil)
 local status='PASS'
 if not ok or not rawOK then status='ERROR'
 elseif expected=='connected' and (not p or not q) then status='FAIL'
 elseif q and not p then status='DIVERGENCE'
 elseif not p then status='OBSERVED_UNREACHABLE' end
 if E.auditJob and E.auditJob.error then status='ERROR' end
 if not orderStable then status='ORDER_MISMATCH' end
 local original=E.auditJob and E.auditJob.method=='original-fallback' and p~=nil
 local rawMatches=true
 if original then
  rawMatches=type(q)=='table' and #p==#q and math.abs(reason-rawReason)<.001
  if rawMatches then for i,v in ipairs(p)do local b=q[i]
   if v.x~=b.x or v.y~=b.y or v.z~=b.z or v.map~=b.map or v.jump~=b.jump then rawMatches=false;break end
  end end
 end
 if original and status=='PASS' then status='ORIGINAL_FALLBACK' end
 if not geometryOK and not original then status='UNVERIFIED_SEGMENT' end
 if not rawMatches then status='ORIGINAL_MISMATCH' end
 local finite=true
 if p then for _,v in ipairs(p)do if not NS.Geometry.Finite(v.x) or not NS.Geometry.Finite(v.y) or v.map~=zone.map then finite=false end end end
 if not finite then status='ERROR' end
 NativeRecord({id=id,zone=zone.id,name=zone.name,map=zone.map,pattern=pattern,status=status,from=from,to=to,expected=expected,policy='checked-then-original',originalMatchesBaseline=original and rawMatches or nil,segmentsChecked=segments,verticalTransitions=vertical,badSegment=badSegment,geometryOK=geometryOK,baselineGeometryOK=baselineGeometryOK,baselineSegmentsChecked=baselineSegments,baselineVerticalTransitions=baselineVertical,baselineBadSegment=baselineBadSegment,orderStable=orderStable,points=type(p)=="table" and #p or 0,reason=tostring(reason),baselinePoints=type(q)=="table" and #q or 0,baselineReason=tostring(rawReason),strictError=not ok and tostring(p) or nil,baselineError=not rawOK and tostring(q) or nil,terrainFailure=E.lastTerrainFailure,localVerified=type(p)=="table" and p.localVerified or nil,checkedFallback=type(p)=="table" and p.checkedFallback or nil,job=E.auditJob,elapsedMs=NativeClock()-start})
end
if not chosen then NativeRecord({id='ZONE-'..zone.id,zone=zone.id,name=zone.name,map=zone.map,status='NO_ANCHOR',pattern='coverage',candidates=#zone.candidates});return end
run('LOCAL-FWD-'..zone.id,'directed-known-local',chosen,nextPoint,'connected')
run('LOCAL-REV-'..zone.id,'reverse-direction',nextPoint,chosen,'compare')
run('UNKNOWN-Z-'..zone.id,'unknown-height-same-cell',{x=chosen.x,y=chosen.y},{x=nextPoint.x,y=nextPoint.y},'connected')
run('OFFSET-'..zone.id,'subcell-offset',{x=chosen.x+st.cs*.2,y=chosen.y+st.cs*.2,z=chosen.z},nextPoint,'compare')
local far,best=nil,math.huge
for _,p in ipairs(anchors) do local distance=NS.Geometry.Distance(chosen,p);if distance>200 and math.abs(distance-800)<best then far=p;best=math.abs(distance-800) end end
if far then
 run('REGION-FWD-'..zone.id,'regional-forward',chosen,far,'compare')
 run('REGION-REV-'..zone.id,'regional-reverse',far,chosen,'compare')
else NativeRecord({id='REGION-'..zone.id,zone=zone.id,name=zone.name,map=zone.map,status='NO_DISTANT_ANCHOR',pattern='coverage'}) end
