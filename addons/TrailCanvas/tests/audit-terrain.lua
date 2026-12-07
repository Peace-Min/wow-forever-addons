local Mock=assert(loadfile('tests/wow_mock.lua'))()
C_EncodingUtil={DecodeBase64=NativeDecode,DecompressString=NativeInflate};Enum={CompressionMethod={Zlib=1}}
debugprofilestop=NativeClock;local timers={};C_Timer={After=function(delay,fn)timers[#timers+1]={delay=delay,fn=fn}end};function UnitOnTaxi()return false end
local NS={};assert(loadfile('addon/TrailCanvas/Core/Main.lua'))('TC',NS);local E=NS.EmbeddedRouting;local Grid=E.PathGrid
local passed,failed=0,0
local function test(id,fn)
 local ok,reason=pcall(fn)
 if ok then passed=passed+1;print('PASS '..id)
 else failed=failed+1;print('FAIL '..id..': '..tostring(reason))end
end
local unsupported={-1,2,13,30,33,34,36,43,47,48,70,90,109,129,189,209,229,230,249,269,289,309,329,349,369,389,409,429,469,509,531,533,999999}
for _,map in ipairs(unsupported)do test('NO-DATA-map-'..map,function()local p,r=E.Path.FindSync(map,{x=0,y=0},{x=20,y=20},false,E.profile);assert(not p and r=='nodata')end)end
for _,map in ipairs({0,1,2991})do
 test('OUTSIDE-map-'..map,function()local p,r=E.Path.FindSync(map,{x=1e8,y=1e8},{x=1e8+20,y=1e8},false,E.profile);assert(not p and r=='outside')end)
 local st=Grid.State(map);local keys={};for key in pairs(E.NavData[map].packed.grid)do keys[#keys+1]=key-1 end;table.sort(keys)
 local wetA,wetB,edgeA,edgeB
 local ks,ns,costs,walk={},{},{},{}
 local function point(k,node)
  local cell=Grid.cellOf(st,k,node)
  return {x=st.x0+(math.floor(k/st.ny)*st.C+math.floor(cell/st.C)+.5)*st.cs,y=st.y0+((k%st.ny)*st.C+cell%st.C+.5)*st.cs,z=st.z[k][node+1]}
 end
 for _,k in ipairs(keys)do
  local v=Grid.grid(st,k)
  if v then for cell=0,st.C*st.C-1 do
   if (not wetA and v[cell+1]==2) or (not edgeA and v[cell+1]==1 and (cell%st.C==st.C-1 or math.floor(cell/st.C)==st.C-1)) then
    local gx=math.floor(k/st.ny)*st.C+math.floor(cell/st.C);local gy=k%st.ny*st.C+cell%st.C
    for _,d in ipairs({{1,0},{0,1}})do
     for j=1,Grid.neighbours(st,k,cell,gx,gy,d[1],d[2],true,ks,ns,costs,nil,walk)do
      if costs[j]==0 and not wetA and v[cell+1]==2 and st.val[ks[j]][ns[j]+1]==2 then wetA=point(k,cell);wetB=point(ks[j],ns[j]) end
      if not edgeA and ks[j]~=k and v[cell+1]==1 and st.val[ks[j]][ns[j]+1]==1 and costs[j]==0 then edgeA=point(k,cell);edgeB=point(ks[j],ns[j]) end
     end
    end
   end
   if wetA and edgeA then break end
  end end
  if wetA and edgeA then break end
 end
 test('WATER-map-'..map,function()
  assert(wetA and wetB,'missing water fixture')
  local a,ca=E.Path.FindSync(map,wetA,wetB,false,E.profile);local b,cb=E.Path.FindSync(map,wetA,wetB,true,E.profile)
  assert(a and b,'wet route must not be silently treated as dry')
  assert(ca>=cb and ca>0 and cb>0)
  print(string.format('WATER map=%d swim_cost=%.3f waterwalk_cost=%.3f',map,ca,cb))
 end)
 test('TILE-BOUNDARY-map-'..map,function()
  assert(edgeA and edgeB,'missing boundary fixture');local done,p,r=false
  E.FindRoute(map,edgeA,edgeB,function(points,reason)done=true;p,r=points,reason end,false,E.profile,false)
  while not done do table.sort(timers,function(a,b)return a.delay<b.delay end);local t=table.remove(timers,1);assert(t,'missing callback');t.fn()end
  assert(p,'boundary rejected: '..tostring(r))
 end)
end
if failed>0 then
 print(string.format('EXTRA FAILURE: %d passed; %d failed',passed,failed))
 error('terrain audit failures: '..failed)
end
print(string.format('EXTRA RESULT: %d tests passed',passed))
