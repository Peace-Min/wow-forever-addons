local NS={};assert(loadfile('addon/TrailCanvas/Core/Geometry.lua'))('Test',NS)
local passed=0
local function fixture()
 local primary,raw={},{};local calls=0
 local function backend(q)
  return {Find=function(map,from,to,cb)
   local j={map=map,from=from,to=to,cb=cb};q[#q+1]=j;return j
  end,Cancel=function(j)j.cancelled=true end}
 end
 NS.EmbeddedRouting={Path=backend(primary)}
 local E=NS.EmbeddedRouting;local original={Path=backend(raw)}
 E.GetOriginalEngine=function()calls=calls+1;return original end
 assert(loadfile('addon/TrailCanvas/Core/OriginalFallback.lua'))('Test',NS)
 local answers={};local from,to={x=0,y=0},{x=50,y=50}
 local job=E.FindRoute(1,from,to,function(p,c,m)answers[#answers+1]={p=p,c=c,m=m}end,false,{roads=true},true)
 return E,primary,raw,answers,job,function()return calls end
end
local function test(name,fn)fn();passed=passed+1;print('PASS '..name)end
local points={{map=1,x=0,y=0,z=1},{map=1,x=20,y=25,z=2},{map=1,x=50,y=50,z=1}}
test('checked success never initializes original engine',function()
 local E,p,r,a,j,calls=fixture();p[1].cb(points,70)
 assert(#a==1 and a[1].p==points and a[1].m.method=='abstract-refined' and calls()==0 and #r==0 and j.done)
end)
for _,reason in ipairs({'offmesh','unreachable','searchlimit','error'})do
 test('original result survives checked '..reason,function()
  local E,p,r,a,j,calls=fixture();p[1].tcFailure={stage='terrain-link'};p[1].tcFallback={expanded=32769}
  p[1].cb(nil,reason);assert(#a==0 and #r==1 and calls()==1)
  r[1].cb(points,123.5);assert(#a==1 and a[1].p==points and a[1].c==123.5)
  assert(a[1].m.method=='original-fallback' and a[1].m.primaryReason==reason and not a[1].m.clearanceVerified)
  assert(j.tcFailure.stage=='terrain-link' and j.tcFallback.expanded==32769)
 end)
end
test('original geometry and snapped endpoints are not rewritten',function()
 local E,p,r,a=fixture();local native={{map=1,x=200,y=210,jump=1},{map=1,x=500,y=510,depth=3}}
 p[1].cb(nil,'unreachable');r[1].cb(native,12)
 assert(a[1].p==native and #native==2 and native[1].jump==1 and native[2].depth==3 and native[1].x==200)
end)
test('strict endpoint gap invokes original instead of silently extending the path',function()
 local E,p,r,a=fixture();p[1].cb({{map=1,x=0,y=0},{map=1,x=5,y=5}},10)
 assert(#r==1 and #a==0);r[1].cb(points,70);assert(a[1].m.primaryReason=='endpoint-gap')
end)
test('both engines returning no path completes once with explicit no-route status',function()
 local E,p,r,a,j=fixture();p[1].cb(nil,'searchlimit');r[1].cb(nil,'unreachable');r[1].cb(points,70)
 assert(#a==1 and not a[1].p and a[1].m.status=='no-route' and a[1].m.reason=='unreachable' and j.done)
end)
for _,reason in ipairs({'nodata','outside','cancelled'})do
 test(reason..' returns terminal status without pointless original retry',function()
  local E,p,r,a=fixture();p[1].cb(nil,reason);assert(#r==0 and #a==1 and a[1].m.reason==reason)
 end)
end
test('cancellation before fallback prevents all late callbacks',function()
 local E,p,r,a,j=fixture();E.CancelRoute(j);p[1].cb(nil,'searchlimit');p[1].cb(points,70)
 assert(p[1].cancelled and #r==0 and #a==0)
end)
test('cancellation after fallback cancels both schedulers and ignores late original result',function()
 local E,p,r,a,j=fixture();p[1].cb(nil,'offmesh');E.CancelRoute(j);r[1].cb(points,70)
 assert(p[1].cancelled and r[1].cancelled and #a==0)
end)
test('late checked success and duplicate error cannot win after original phase began',function()
 local E,p,r,a=fixture();p[1].cb(nil,'offmesh');p[1].cb(points,70);p[1].onError()
 assert(#a==0 and #r==1);r[1].cb(points,70);assert(#a==1 and a[1].m.method=='original-fallback')
end)
test('checked coroutine exception invokes original once',function()
 local E,p,r,a=fixture();p[1].onError();p[1].onError();assert(#r==1)
 r[1].cb(points,70);assert(a[1].m.primaryReason=='error')
end)
test('original coroutine exception completes once and never invents a route',function()
 local E,p,r,a=fixture();p[1].cb(nil,'offmesh');r[1].onError();r[1].cb(points,70)
 assert(#a==1 and not a[1].p and a[1].m.status=='no-route' and a[1].c=='error')
end)
test('original initialization exception is a terminal result',function()
 local E,p,r,a=fixture();E.GetOriginalEngine=function()error('fixture init')end;p[1].cb(nil,'offmesh')
 assert(#a==1 and a[1].m.status=='no-route' and a[1].c=='error')
end)
test('malformed original payload is rejected without another retry',function()
 local E,p,r,a=fixture();p[1].cb(nil,'offmesh');r[1].cb({{map=1,x=0,y=0},{map=2,x=50,y=50}},70)
 assert(#a==1 and not a[1].p and a[1].c=='invalid-result' and #r==1)
end)
test('original enqueue exception terminates the request',function()
 local E,p,r,a=fixture();E.GetOriginalEngine=function()return{Path={Find=function()error('enqueue')end}}end
 p[1].cb(nil,'offmesh');assert(#a==1 and a[1].m.status=='no-route' and a[1].c=='error')
end)
print('ORIGINAL FALLBACK RESULT: '..passed..' tests passed')
