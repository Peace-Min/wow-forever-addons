local passed=0;local function test(name,fn)fn();passed=passed+1;print('PASS '..name)end
local function fixture(kind,blocked,wet)
 local E={};assert(loadfile('addon/TrailCanvas/Vendor/SPFWalking/Routing/PathGrid.lua'))('Audit',E)
 local G=E.PathGrid;local links={}
 local mask=blocked and 1 or 0
 if kind=='table'then links.clearance={[0]=mask}
 elseif kind=='wet'then links.clearanceWet=string.char(mask,0,0,0);links.clearanceNarrow=string.char(0,0,0,0)
 elseif kind=='planes'then links.clearancePlanes={[0]=1,stride=4,masks=string.char(mask,0,0,0,0,0,0,0)}end
 local st={map=0,C=2,ny=1,x0=0,y0=0,cs=1,GX=2,GY=2,fmt=4,swim=3,val={[0]={1,1,wet and 2 or 1,1}},
 z={[0]={0,0,0,0}},at={[0]={}},used={},moves={[0]={1,0,0,0}},links={[0]=links}}
 G.State=function()return st end;G.Hold=function()end
 assert(loadfile('addon/TrailCanvas/Core/TerrainPath.lua'))('Audit',E)
 assert(loadfile('addon/TrailCanvas/Core/GridFallback.lua'))('Audit',E)
 return E,G,st
end
for _,kind in ipairs({'table','wet','planes'})do
 test('ORIGINAL-CLEARANCE-'..kind..'-dry-refusal-is-not-water-bypassed',function()
  local E,G,st=fixture(kind,true,false);local ks,ns,costs,w={},{},{},{}
  assert(G.neighbours(st,0,0,0,0,1,0,false,ks,ns,costs,nil,w)==0)
  assert(G.neighbours(st,0,0,0,0,1,0,true,ks,ns,costs,nil,w)==1)
  local p,r=E.CheckedGridPath(0,{x=.5,y=.5,z=0},{x=1.5,y=.5,z=0},false,{roads=false},{})
  assert(not p and r=='unreachable')
  local P={x={0,1},y={0,0},z={0,0},k={0,0},n={0,2}}
  assert(not G.smooth(st,P,{}))
 end)
 test('ORIGINAL-CLEARANCE-'..kind..'-unblocked-positive',function()
  local E,G,st=fixture(kind,false,false);local p,c=E.CheckedGridPath(0,{x=.5,y=.5,z=0},{x=1.5,y=.5,z=0},false,{roads=false},{})
  assert(p and c==1)
 end)
end
test('ORIGINAL-CLEARANCE-actual-water-surface-uses-swim-cost',function()
 local E,G,st=fixture('table',true,true)
 local p,c=E.CheckedGridPath(0,{x=.5,y=.5,z=0},{x=1.5,y=.5,z=0},false,{roads=false},{})
 assert(p and c==3)
end)
test('ORIGINAL-CLEARANCE-centre-only-chord-preserves-centre-detour',function()
 local E,G,st=fixture('table',false,false);st.links[0].clearance[0]=256
 local k=G.toward(st,{swim=3},0,0,.5,.25,1.5,.5,false,nil,nil,true,0,2,true);assert(k==nil)
 local p,c=E.CheckedGridPath(0,{x=.5,y=.25,z=0},{x=1.5,y=.5,z=0},false,{roads=false},{})
 assert(p and #p==4 and p[2].x==.5 and p[2].y==.5 and c==1.25)
end)
test('ORIGINAL-CLEARANCE-directed-reverse-does-not-invent-a-step',function()
 local E,G,st=fixture('table',false,false)
 local p=E.CheckedGridPath(0,{x=.5,y=.5,z=0},{x=1.5,y=.5,z=0},false,{roads=false},{})
 assert(p);local p,r=E.CheckedGridPath(0,{x=1.5,y=.5,z=0},{x=.5,y=.5,z=0},false,{roads=false},{})
 assert(not p and r=='unreachable')
end)
print(string.format('CLEARANCE RESULT: %d tests passed',passed))
