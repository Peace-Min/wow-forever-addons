local Mock=assert(loadfile('tests/wow_mock.lua'))()
local NS={};for _,f in ipairs({'Geometry','Route','Coordinates'})do assert(loadfile('addon/TrailCanvas/Core/'..f..'.lua'))('TrailCanvas',NS)end
local passed=0
local function test(id,fn)fn();passed=passed+1;print('PASS '..id)end
local function close(x,y)assert(math.abs(x-y)<1e-8,tostring(x)..' != '..tostring(y))end
local function host(nextCost,nextWalk,connected)
 local e={PathGrid={tick=function()end,neighbours=function(_,_,n,_,_,_,_,_,ks,ns,costs,_,wet)
 if not connected then return 0 end;ks[1]=0;ns[1]=n+1;costs[1]=nextCost;wet[1]=nextWalk;return 1 end}}
 assert(loadfile('addon/TrailCanvas/Core/TerrainPath.lua'))('TrailCanvas',e);return e
end
for _,c in ipairs({
 {'flat-walk',0,false,0,1,true,true}, {'priced-dry-corner',5,true,0,1,true,true},
 {'unverified-connector',0,false,0,1,false,false}, {'nonlocal-costed-link',5,false,0,2,true,false},
 {'same-cell-descent-5',5,false,10,5,true,true}, {'same-cell-descent-over-5',5,false,10,4.99,true,false},
 {'same-cell-ascent',5,false,5,10,true,false}})do
 test('GRID-'..c[1],function()
  local e=host(c[2],c[3],c[6]);local vertical=c[1]:find('same%-cell')~=nil
  local p={x={0,vertical and 0 or c[5]},y={0,0},z={c[4],vertical and c[5] or c[4]},k={0,0},n={1,2}}
  local keep=e.PathGrid.smooth({},p,{});assert((keep~=nil)==c[7])
 end)
end
-- Exercise original Band.Measure with controlled, nonsecret NPC/spell APIs.
local rangeAnswer=true
canaccessvalue=function()return true end
Enum={SpellBookSpellBank={Player=1}}
UnitExists=function(token)return token=='target'end;UnitIsUnit=function()return false end;UnitIsPlayer=function()return false end
UnitIsDeadOrGhost=function()return false end;UnitCanAttack=function()return false end
UnitGUID=function()return 'Creature-0-1-1-1-12345-1'end
C_SpellBook={GetNumSpellBookSkillLines=function()return 1 end,GetSpellBookSkillLineInfo=function()return{numSpellBookItems=1,itemIndexOffset=0}end,GetSpellBookItemInfo=function()return{spellID=99999}end}
C_Spell={GetSpellInfo=function()return{maxRange=20}end,IsSpellInRange=function()return rangeAnswer end}
local bandHost={Init=function()end,IdleSpawns={[1]={[12345]='12 0 100'}},SpellTargets={[99999]=true},HostileSpells={}}
assert(loadfile('addon/TrailCanvas/Vendor/SPFWalking/Routing/Band.lua'))('Audit',bandHost)
test('BAND-known-NPC-range-positive',function()local b=assert(bandHost.Band.Measure(1,0,0));close(b.lo,83.5);close(b.hi,116.5);assert(#b.anchors==1 and bandHost.Band.Holds(b,100) and not bandHost.Band.Holds(b,120))end)
test('BAND-out-of-range-does-not-invent-height',function()rangeAnswer=false;assert(not bandHost.Band.Measure(1,0,0));rangeAnswer=true end)
test('BAND-ambiguous-spawn-is-not-a-measurement',function()bandHost.IdleSpawns[1][12345]='12 0 100 20 0 120';assert(not bandHost.Band.Measure(1,0,0))end)
-- Route topology must remain independent of the number of editing handles.
test('GEOMETRY-8192-point-follow-has-same-result-as-straight-route',function()
 local p={};for i=1,8192 do p[i]={x=i,y=0}end
 local f=NS.Geometry.Follow(p,{x=4000,y=1},1,10,22,35)
 local q=NS.Geometry.Follow({p[1],p[8192]},{x=4000,y=1},1,10,22,35)
 close(f.point.x,q.point.x);close(f.remainingDistance,q.remainingDistance)
end)
local function localFixture()
 local st={x0=0,y0=0,cs=8,swim=3,val={[0]={[1]=1,[2]=1,[4501]=1}},z={[0]={[1]=0,[2]=0,[4501]=20}}}
 local mode='normal';local blocked=false;local wet=false
 local grid={tick=function()end,grid=function()
  if blocked then return false end
  st.val[0][1]=wet and 2 or 1;st.val[0][2]=wet and 2 or 1;st.val[0][4501]=wet and 2 or 1
  return st.val[0]
 end,locate=function(_,x,y) if x<0 or y<0 then return nil end;return 0,math.floor(x/8) end,
 standing=function(_,_,cell,z)
  if blocked then return nil,0 end
  local node=z==20 and 4500 or cell
  st.val[0][node+1]=wet and 2 or 1
  return node,z and math.abs(z-st.z[0][node+1]) or 0
 end,
 toward=function(_,_,k,n,_,_,_,_,water,_,_,_,tk,tn,sight)
  assert(water==false and sight==true,'must retain dry strict sight semantics')
  if mode=='error' then error('decode failure') end
  if mode=='bare' then return nil,true,1 end
  if mode=='wrong' then return tk,tn+1,1 end
  if mode=='blocked' or n==4500 or tn==4500 then return nil,false end
  return tk,tn,2
 end}
 local e={PathGrid=grid,Band={Holds=function(b,z)return z>=b.lo and z<=b.hi end}}
 assert(loadfile('addon/TrailCanvas/Core/TerrainPath.lua'))('Audit',e)
 return e,st,function(m,b,w)mode=m or 'normal';blocked=b;wet=w end
end
for _,c in ipairs({
 {'dry-positive', {x=2,y=2,z=0},{x=10,y=2,z=0},'normal',false,false,true},
 {'cluster-node-zero',{x=2,y=2,z=0},{x=4,y=2,z=0},'normal',false,false,true},
 {'missing-surface',{x=2,y=2},{x=4,y=2},'normal',true,false,false},
 {'wet-surface',{x=2,y=2},{x=4,y=2},'normal',false,true,false},
 {'known-height-outside-tolerance',{x=2,y=2,z=11},{x=4,y=2,z=0},'normal',false,false,false},
 {'known-zero-preserved',{x=2,y=2,z=0},{x=4,y=2,z=0},'normal',false,false,true},
 {'same-XY-disconnected-floors',{x=2,y=2,z=20},{x=2,y=2,z=0},'normal',false,false,false},
 {'start-band-conflict',{x=2,y=2,band={lo=15,hi=25}},{x=4,y=2},'normal',false,false,false},
 {'goal-band-conflict',{x=2,y=2},{x=4,y=2,band={lo=15,hi=25}},'normal',false,false,false},
 {'wrong-target-node',{x=2,y=2},{x=4,y=2},'wrong',false,false,false},
 {'bare-not-success',{x=2,y=2},{x=4,y=2},'bare',false,false,false},
 {'blocked-segment',{x=2,y=2},{x=4,y=2},'blocked',false,false,false},
 {'two-cell-span-refused',{x=2,y=2},{x=18,y=2},'normal',false,false,false},
 {'outside-map',{x=-2,y=2},{x=2,y=2},'normal',false,false,false},
})do test('LOCAL-PROOF-'..c[1],function()local e,st,mode=localFixture();mode(c[4],c[5],c[6]);local p,cost=e.CheckedLocalPath(st,1,c[2],c[3],false);assert((p~=nil)==c[7]);if p then assert(p[1].map==1 and p[1].x==c[2].x and p[2].x==c[3].x and p[1].z==0 and cost==2)end end)end
test('LOCAL-PROOF-exception-propagates-as-error-not-fallback',function()local e,st,mode=localFixture();mode('error');local ok=pcall(e.CheckedLocalPath,st,1,{x=2,y=2},{x=4,y=2},false);assert(not ok)end)
print(string.format('CONTRACT RESULT: %d tests passed',passed))
