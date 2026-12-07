-- Observational provenance check, not a new success oracle or a product PASS.
assert(type(AuditScenario)=='function' and AuditInputs)
assert(loadfile('tests/wow_mock.lua'))()
C_EncodingUtil={DecodeBase64=NativeDecode,DecompressString=NativeInflate}
Enum={CompressionMethod={Zlib=1}};debugprofilestop=NativeClock;C_Timer={After=function()end}
local NS={};assert(loadfile('addon/TrailCanvas/Core/Main.lua'))('Audit',NS)
local E=NS.EmbeddedRouting;local G=E.PathGrid
local function nodes(st,p)
 local k,c=G.locate(st,p.x,p.y);if not k then return nil,{}end
 local v=G.grid(st,k);if not v then return nil,{}end
 local out={}
 if p.z~=nil then local n,gap=G.standing(st,k,c,p.z);if n and gap<=10 then out[1]=n end
 else
  if v[c+1]~=0 then out[#out+1]=c end
  local at=st.at[k];local n=at[-(c+1)]
  while n and at[n+1]==c do out[#out+1]=n;n=n+1 end
 end
 return k,out
end
local function inspect(map,a,b)
 if not a or not b then return {state='missing-record-input'}end
 local st=G.State(map);local sk,ss=nodes(st,a);local tk,ts=nodes(st,b)
 local dry,mixed=false,false;local surfaces={}
 if sk and tk then for _,sn in ipairs(ss)do for _,tn in ipairs(ts)do
  local av,bv=st.val[sk][sn+1],st.val[tk][tn+1]
  local function check(water)
   local k,n=G.toward(st,{swim=st.swim},sk,sn,(a.x-st.x0)/st.cs,(a.y-st.y0)/st.cs,(b.x-st.x0)/st.cs,(b.y-st.y0)/st.cs,water,nil,nil,true,tk,tn,false)
   return k==tk and n==tn
  end
  dry=dry or check(false);mixed=mixed or check(true)
  surfaces[#surfaces+1]={source=av,target=bv,sourceNode=sn,targetNode=tn}
 end end end
 return {state='observed',dryDirect=dry,permissiveDirect=mixed,surfaces=surfaces}
end
for _,c in ipairs(AuditInputs)do
 c.oldCheck=inspect(c.map,c.oldFrom,c.oldTo);c.newCheck=inspect(c.map,c.newFrom,c.newTo)
 AuditScenario(c)
end
-- Reproduce the EXACT legacy Zephras boundary selector from audit-terrain.lua.
local st=G.State(2991);local keys={};for k in pairs(E.NavData[2991].packed.grid)do keys[#keys+1]=k-1 end;table.sort(keys)
local ks,ns,costs,walk={},{},{},{};local found
local function pos(k,n)
 local cell=G.cellOf(st,k,n)
 return{x=st.x0+(math.floor(k/st.ny)*st.C+math.floor(cell/st.C)+.5)*st.cs,y=st.y0+((k%st.ny)*st.C+cell%st.C+.5)*st.cs,z=st.z[k][n+1]}
end
for _,k in ipairs(keys)do
 local v=G.grid(st,k)
 if v then for cell=0,st.C*st.C-1 do
  if v[cell+1]==1 and (cell%st.C==st.C-1 or math.floor(cell/st.C)==st.C-1)then
   local gx=math.floor(k/st.ny)*st.C+math.floor(cell/st.C);local gy=k%st.ny*st.C+cell%st.C
   for _,d in ipairs({{1,0},{0,1}})do
    for j=1,G.neighbours(st,k,cell,gx,gy,d[1],d[2],true,ks,ns,costs,nil,walk)do
     if not found and ks[j]~=k and st.val[ks[j]][ns[j]+1]==1 and costs[j]==0 then
      local a,b=pos(k,cell),pos(ks[j],ns[j]);found={id='LEGACY-ZEPHRAS-BOUNDARY',map=2991,from=a,to=b,check=inspect(2991,a,b)}
     end
    end
   end
  end
  if found then break end
 end end
 if found then break end
end
assert(found,'legacy boundary selector no longer reproducible')
AuditScenario(found)
print('ORACLE PROVENANCE RESULT: '..#AuditInputs..' old/new pairs and one legacy boundary observed; observations are not path-success assertions')
