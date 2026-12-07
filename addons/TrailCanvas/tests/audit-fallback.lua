-- Synthetic directed grids with independently enumerated expected paths/costs.
local passed=0
local function test(name,fn)fn();passed=passed+1;print('PASS '..name)end
local function fixture()
 local st={map=0,C=3,ny=1,x0=0,y0=0,cs=1,swim=3,val={[0]={}},z={[0]={}},at={[0]={}}}
 for n=0,8 do st.val[0][n+1]=1;st.z[0][n+1]=0 end
 local state={walls={},edges={},roads={},ticks=0,connector=true,raise=false}
 local function cell(n)return n>=9 and 0 or n end
 local Grid={State=function(map)return map==0 and st or nil end,
  locate=function(_,x,y)local a,b=math.floor(x),math.floor(y);if a<0 or b<0 or a>=3 or b>=3 then return nil end;return 0,a*3+b end,
  grid=function()if state.raise then error('decode fixture')end;return st.val[0]end,
  cellOf=function(_,_,n)return cell(n)end,
  standing=function(_,_,c,z)
   if z~=nil and st.z[0][10]==z then return 9,0 end
   if st.val[0][c+1]==0 then return nil,0 end
   return c,z and math.abs(z-st.z[0][c+1]) or 0
  end,
  toward=function(_,p,k,n,fx,fy,tx,ty,_,_,_,_,tk,tn)
   if not state.connector then return nil,false end
   return tk,tn,math.sqrt((tx-fx)^2+(ty-fy)^2)*(st.val[k][n+1]==2 and p.swim or 1)
  end,
  tick=function()state.ticks=state.ticks+1;if state.onTick then state.onTick()end end,
  Hold=function()end,roadNode=function(_,_,n)return state.roads[n]and 1 or 0 end,
  neighbours=function(_,k,n,gx,gy,dx,dy,_,ks,ns,costs,_,walk)
   local to;local e
   if dx==0 and dy==0 then e=state.edges[n..':floor'];if e then to=e.to end
   elseif math.abs(dx)+math.abs(dy)==1 then local x,y=gx+dx,gy+dy;if x>=0 and y>=0 and x<3 and y<3 then to=x*3+y end end
   if not to or st.val[0][to+1]==0 then return 0 end
   e=e or state.edges[n..':'..to] or {cost=0,walk=false}
   if e.block then return 0 end
   ks[1]=0;ns[1]=to;costs[1]=e.cost;walk[1]=e.walk;return 1
  end}
 local e={PathGrid=Grid,Band={Holds=function(b,z)return z>=b.lo and z<=b.hi end}}
 assert(loadfile('addon/TrailCanvas/Core/TerrainPath.lua'))('Audit',e)
 assert(loadfile('addon/TrailCanvas/Core/GridFallback.lua'))('Audit',e)
 local function path(a,b,hz,job)return e.CheckedGridPath(0,a or {x=.5,y=.5,z=0},b or {x=2.5,y=.5,z=0},false,hz or {roads=false},job or {})end
 return e,st,state,path
end
local function valid(points,st)
 assert(points and points.checkedFallback and #points<=8192)
 for _,p in ipairs(points)do assert(p.map==0 and p.x==p.x and p.y==p.y)end
end
test('GRID-ASTAR-U-obstacle-detour-never-invents-a-chord',function()
 local e,st,state,path=fixture();st.val[0][4]=0;st.val[0][5]=0
 local p,c=path();valid(p,st);assert(c==6)
 local high=false;for _,v in ipairs(p)do if v.y==2.5 then high=true end end;assert(high)
end)
test('GRID-ASTAR-disconnected-is-unreachable-not-searchlimit',function()
 local e,st,state,path=fixture();for n=3,5 do st.val[0][n+1]=0 end
 local p,r=path();assert(not p and r=='unreachable')
end)
for _,axis in ipairs({'expanded','discovered','points'})do test('GRID-ASTAR-cap-'..axis,function()
 local e,st,state,path=fixture();e.GridLimits[axis]=1
 local p,r=path();assert(not p and r=='searchlimit')
end)end
test('GRID-ASTAR-exact-expansion-boundary-finishes-or-explicitly-limits',function()
 local e,st,state,path=fixture();local job={};local p=path(nil,nil,nil,job);assert(p)
 local used=job.tcFallback.expanded;e.GridLimits.expanded=used;assert(path())
 e.GridLimits.expanded=used-1;local p,r=path();assert(not p and r=='searchlimit')
end)
test('GRID-ASTAR-cancel-at-checkpoint-never-delivers-a-partial-route',function()
 local e,st,state,path=fixture();local job={};state.onTick=function()job.cancelled=true end
 local p,r=path(nil,nil,nil,job);assert(not p and r=='cancelled')
end)
test('GRID-ASTAR-known-zero-band-and-height-constraints-are-not-overridden',function()
 local e,st,state,path=fixture();assert(path())
 local p,r=path({x=.5,y=.5,z=11});assert(not p and r=='offmesh')
 p,r=path({x=.5,y=.5,z=0,band={lo=15,hi=25}});assert(not p and r=='offmesh')
 p,r=path(nil,{x=2.5,y=.5,z=0,band={lo=15,hi=25}});assert(not p and r=='offmesh')
end)
test('GRID-ASTAR-rejected-endpoint-connector-does-not-fall-back-to-centres',function()
 local e,st,state,path=fixture();state.connector=false;local p,r=path();assert(not p and r=='offmesh')
end)
test('GRID-ASTAR-decode-exception-is-not-an-unreachable-success',function()
 local e,st,state,path=fixture();state.raise=true;assert(not pcall(path))
end)
test('GRID-ASTAR-missing-map-and-outside-coordinate-refuse-honestly',function()
 local e,st,state,path=fixture();local p,r=e.CheckedGridPath(999,{x=0,y=0},{x=1,y=1},false,nil,{});assert(not p and r=='nodata')
 p,r=path({x=-1,y=0});assert(not p and r=='outside')
end)
test('GRID-ASTAR-water-directional-entry-cost-and-waterwalking',function()
 local e,st,state,path=fixture();st.val[0][4]=2
 local a,b={x=.5,y=.5,z=0},{x=1.5,y=.5,z=0}
 local p,c=e.CheckedGridPath(0,a,b,false,{roads=false},{});assert(p and c==3)
 local p,c=e.CheckedGridPath(0,b,a,false,{roads=false},{});assert(p and c==1)
 local p,c=e.CheckedGridPath(0,a,b,true,{roads=false},{});assert(p and c==1)
end)
test('GRID-ASTAR-road-preference-selects-the-cheaper-weighted-path',function()
 local e,st,state,path=fixture();for _,n in ipairs({0,1,4,7,6})do state.roads[n]=true end
 local p,c=path(nil,nil,{roads=true,roadFactor=4});assert(p and c==4)
 local p,c=path(nil,nil,{roads=true,roadFactor=1.5});assert(p and c==2.5)
 -- Independently enumerated alternatives: direct has (factor+1), road detour has 4.
end)
for _,walk in ipairs({true,false})do test('GRID-ASTAR-priced-WALK-flag-'..tostring(walk),function()
 local e,st,state,path=fixture();st.val[0][10]=1;st.z[0][10]=-12;st.at[0][-1]=9;st.at[0][10]=0
 state.edges['0:floor']={to=9,cost=12,walk=walk}
 local p,r=path(nil,{x=.5,y=.5,z=-12})
 if walk then assert(p and r==12)else assert(not p and r=='unreachable')end
end)end
test('GRID-ASTAR-short-verified-drop-boundary-is-five-yards',function()
 local e,st,state,path=fixture();st.val[0][10]=1;st.z[0][10]=-5;st.at[0][-1]=9;st.at[0][10]=0
 state.edges['0:floor']={to=9,cost=5,walk=false};local p,c=path(nil,{x=.5,y=.5,z=-5});assert(p and c==5)
 st.z[0][10]=-5.01;local p,r=path(nil,{x=.5,y=.5,z=-5.01});assert(not p and r=='unreachable')
end)
local seed=20261206
local function random(n)seed=seed*16807%2147483647;return seed%n end
for sample=1,50 do test(string.format('GRID-ASTAR-independent-Dijkstra-%02d',sample),function()
 local e,st,state,path=fixture();local factor=sample%2==0 and 1.5 or 1
 for n=0,8 do
  if n~=0 and n~=8 and random(5)==0 then st.val[0][n+1]=0
  elseif random(5)==0 then st.val[0][n+1]=2 end
  state.roads[n]=random(3)==0
 end
 st.val[0][1]=1;st.val[0][9]=1
 for n=0,8 do for _,d in ipairs({{1,0},{-1,0},{0,1},{0,-1}})do
  local x,y=math.floor(n/3)+d[1],n%3+d[2]
  if x>=0 and y>=0 and x<3 and y<3 then
   local key=n..':'..(x*3+y)
   if random(7)==0 then state.edges[key]={block=true,cost=0}
   elseif random(5)==0 then state.edges[key]={cost=2+random(3),walk=true}end
  end
 end end
 -- Independent O(V^2) Dijkstra over the authored cardinal graph: no heap, no production neighbour function.
 local distance={[0]=0};local done={}
 for _=1,9 do
  local current,best
  for n=0,8 do if not done[n] and distance[n] and(not best or distance[n]<best)then current,best=n,distance[n]end end
  if not current then break end;done[current]=true
  for _,d in ipairs({{1,0},{-1,0},{0,1},{0,-1}})do
   local x,y=math.floor(current/3)+d[1],current%3+d[2]
   if x>=0 and y>=0 and x<3 and y<3 then
    local target=x*3+y;local edge=state.edges[current..':'..target]
    if st.val[0][target+1]~=0 and not(edge and edge.block)then
     local price=edge and edge.cost or 1
     local weight=price*(st.val[0][target+1]==2 and 3 or 1)*(state.roads[target]and 1 or factor)
     local candidate=best+weight
     if not distance[target] or candidate<distance[target]then distance[target]=candidate end
    end
   end
  end
 end
 local p,c=path(nil,{x=2.5,y=2.5,z=0},{roads=true,roadFactor=factor})
 print(string.format('ORACLE\t%02d\t%s\t%s',sample,tostring(distance[8]),tostring(c)))
 if type(AuditScenario)=='function'then AuditScenario({id=string.format('GRID-ASTAR-independent-Dijkstra-%02d',sample),seed=20261206,sample=sample,values=st.val[0],edges=state.edges,roads=state.roads,factor=factor,expected=distance[8]or 'unreachable',actual=c})end
 if distance[8] then assert(p and math.abs(c-distance[8])<1e-8,'cost differs from Dijkstra: '..tostring(c)..' expected '..distance[8])
  local sum=0
  for i=2,#p do
   local a,b=p[i-1],p[i];local u=math.floor(a.x)*3+math.floor(a.y);local v=math.floor(b.x)*3+math.floor(b.y)
   if u~=v then
    assert(math.abs(a.x-b.x)+math.abs(a.y-b.y)==1 and st.val[0][v+1]~=0)
    local edge=state.edges[u..':'..v];assert(not(edge and edge.block))
    sum=sum+(edge and edge.cost or 1)*(st.val[0][v+1]==2 and 3 or 1)*(state.roads[v]and 1 or factor)
   end
  end
  assert(math.abs(sum-c)<1e-8)
 else assert(not p and c=='unreachable')end
end)end
print(string.format('FALLBACK RESULT: %d tests passed',passed))
