local Mock=assert(loadfile('tests/wow_mock.lua'))();local timers={};local now=0
C_Timer={After=function(delay,fn)timers[#timers+1]={at=now+delay,fn=fn}end}
C_EncodingUtil={DecodeBase64=NativeDecode,DecompressString=NativeInflate};Enum={CompressionMethod={Zlib=1}};debugprofilestop=NativeClock
function UnitOnTaxi()return false end
local NS={};assert(loadfile('addon/TrailCanvas/Core/Main.lua'))('Audit',NS);local E=NS.EmbeddedRouting;local all={};local failed=0
local cases={{name='Stormwind',map=0,a={x=-8833,y=628},b={x=-8768,y=643}},
{name='Moonglade',map=1,a={x=7885.8,y=-2307.1},b={x=8031.3945,y=-2697.6709}},
{name='LongKalimdor',map=1,a={x=-7175,y=-3785},b={x=-450,y=-2650}},
{name='FallbackHillsbrad',map=0,a={x=-672.6368159203994,y=-545.273631840796,z=28},b={x=-863.6815920398021,y=226.86567164179087,z=10}}}
for _,c in ipairs(cases)do
 for _,phase in ipairs({'decoder-cold','warm'})do
  if phase=='decoder-cold'then E.PathGrid.Reset();if E.originalEngine then E.originalEngine.Path.ClearCaches()end;E.profile.key='audit:bench:'..c.name end
  local done,points,reason=false;local slices={};local started=NativeClock()
  local job=E.FindRoute(c.map,c.a,c.b,function(p,r)done=true;points=p;reason=r end,false,E.profile,true)
  job.onError=function()error('benchmark engine exception')end
  while not done do
   table.sort(timers,function(a,b)return a.at<b.at end);local t=table.remove(timers,1);assert(t,'scheduler empty')
   now=t.at;local time=NativeClock();t.fn();slices[#slices+1]=NativeClock()-time
  end
  table.sort(slices)
  local elapsed=NativeClock()-started
  print(string.format('BENCH\t%s\t%s\t%d\t%.3f\t%d\t%.3f\t%.3f\t%.1f\t%s',c.name,phase,points and #points or 0,elapsed,#slices,slices[math.max(1,math.ceil(#slices*.95))],slices[#slices],collectgarbage('count'),points and 'success' or tostring(reason)))
  if not points then failed=failed+1 end
  all[#all+1]={elapsed=elapsed,count=points and #points or 0}
 end
end
local before=collectgarbage('count');local maxCancel=0
for i=1,20 do
 local called=false;local job=E.Path.Find(1,{x=-7175,y=-3785},{x=-400-i,y=-2480},function()called=true end,false,E.profile,true)
 local started=NativeClock();E.Path.Cancel(job);maxCancel=math.max(maxCancel,NativeClock()-started)
 assert(job.cancelled and job.co==nil and not called)
end
E.PathGrid.Reset();collectgarbage('collect');local after=collectgarbage('count')
print(string.format('RETENTION\t%.1f\t%.1f\t%.3f\t20',before,after,maxCancel))
if failed>0 then
 print(string.format('PERFORMANCE FAILURE: %d of 8 route runs failed; 20 cancellations passed; host-only measurements',failed))
 error('performance route failures: '..failed)
end
print('PERFORMANCE RESULT: 8 route runs and 20 cancellations passed; host-only measurements')
