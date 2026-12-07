local Mock=assert(loadfile('tests/wow_mock.lua'))()
local NS={}
for _,file in ipairs({'Core/Geometry','Core/Route','Core/Coordinates','Core/Navigation','UI/Input','UI/WorldMap','UI/Minimap','UI/Guide','Core/Main'}) do
    assert(loadfile('addon/TrailCanvas/'..file..'.lua'))('TrailCanvas',NS)
end
local G,M=NS.Geometry,NS.RouteModel
local passed=0
local function ok(condition,message) if not condition then error(message or 'assertion failed',2) end end
local function near(a,b,e) ok(math.abs(a-b)<(e or .00001),tostring(a)..' != '..tostring(b)) end
local function test(name,fn) fn();passed=passed+1;print('PASS '..name) end
local function point(x,y) return {x=x,y=y} end
test('destination creates exactly one straight line',function()
    local m=M.New();ok(m:SetDestination(point(10,20),point(100,200),0,1446));ok(#m.route.points==2);ok(m.route.instance==0)
end)
test('origin is immutable under direct drag',function()
    local m=M.New();m:SetDestination(point(0,0),point(100,100),1,1446)
    ok(not m:BeginDrag(1,point(3,3)));near(m.route.points[1].x,0)
    ok(m:BeginDrag(nil,point(50,50),1));ok(m:MoveDrag(point(75,30)));m:FinishDrag(true)
    ok(#m.route.points==3 and m.route.manual);near(m.route.points[2].x,75);near(m.route.points[1].x,0)
    m:Undo();ok(#m.route.points==2);m:Redo();ok(#m.route.points==3);near(m.route.points[2].y,30)
end)
test('cancelled edit restores route without history entry',function()
    local m=M.New();m:SetDestination(point(0,0),point(100,100),1)
    local count=#m.undo;m:BeginDrag(nil,point(40,40),1);m:MoveDrag(point(1,80));m:FinishDrag(false)
    ok(#m.route.points==2 and #m.undo==count)
end)
test('history includes destination and route metadata',function()
    local m=M.New();m:SetDestination(point(0,0),point(100,100),1,1446);m:SetDestination(point(5,5),point(10,10),1,1447)
    m:Undo();near(m.route.points[1].x,0);ok(m.route.mapID==1446);m:Undo();ok(m.route==nil);m:Redo();ok(m.route.mapID==1446)
end)
test('malformed saved routes are rejected',function()
    for _,r in ipairs({{}, {schema=2,instance=1,points={point(0,0),point(1,1)}},{schema=1,instance=1,points={point(0/0,0),point(1,1)}}}) do ok(not M.Valid(r)) end
    local m=M.New();ok(not m:SetDestination(point(1,1),point(1,1),1))
end)
test('history is bounded and endpoints cannot be deleted',function()
    local m=M.New();for i=1,100 do m:SetDestination(point(0,0),point(i+10,i),1) end;ok(#m.undo==40);ok(not m:RemovePoint(1));ok(not m:RemovePoint(2))
end)
test('polyline lookahead crosses bends without checkpoint arrival',function()
    local p={point(0,0),point(100,0),point(100,100),point(0,0),point(200,0)}
    local f=G.Follow(p,point(3,0),1,5,20,35);ok(f.segment==1);near(f.point.x,23)
    f=G.Follow(p,point(99,1),1,5,20,35);ok(f.segment==1);near(f.point.x,100);near(f.point.y,19)
    f=G.Follow(p,point(100,99),2,5,20,35);ok(f.segment==2)
end)
test('off-route guidance returns to the edited line',function()
    local f=G.Follow({point(0,0),point(100,0)},point(40,90),1,5,20,35)
    ok(f.offRoute);near(f.point.x,40);near(f.point.y,0)
end)
test('arrival and duplicate points are safe',function()
    local p={point(0,0),point(0,0),point(100,0)};local f=G.Follow(p,point(0,0),1,5,20,35);ok(f.segment==2)
    f=G.Follow(p,point(99,0),2,5,20,35);ok(f.arrived)
end)
test('minimap clipping stays inside its circular boundary',function()
    math.randomseed(1201)
    for _=1,1500 do
        local a=point(math.random()*600-300,math.random()*600-300);local b=point(math.random()*600-300,math.random()*600-300)
        local c,d=G.ClipCircle(a,b,100)
        if c then ok(c.x*c.x+c.y*c.y<10000.001);ok(d.x*d.x+d.y*d.y<10000.001) end
    end
end)
test('north-up and rotating minimap use the same world geometry',function()
    local p=point(0,0);local n=G.MinimapOffset(point(100,0),p,0);near(n.x,0);near(n.y,100)
    local w=G.MinimapOffset(point(0,100),p,math.pi/2);near(w.x,0);near(w.y,100)
end)
test('coordinate conversion round trips and honors OpenMap stitching',function()
    local p,instance=NS.Coordinates.FromMap(1446,.7,.4);local x,y=NS.Coordinates.ToMap(p,instance,1446);near(x,.7);near(y,.4)
    Mock.stitched=true;Mock.Cursor(.65,.57);p,instance=NS.Coordinates.Cursor();x,y=NS.Coordinates.ToMap(p,instance,1446);near(x,.65);near(y,.57)
end)
NS.frame.scripts.OnEvent(NS.frame,'ADDON_LOADED','TrailCanvas')
test('new profiles enable automatic roads by default and preserve explicit manual mode',function()
    ok(NS.db.settings.autoRoute==true)
    SlashCmdList.TRAILCANVAS('routing manual');ok(NS.db.settings.autoRoute==false)
end)
test('all addon modules initialize without runtime errors',function() ok(NS.ready);ok(#NS.errors==0);ok(NS.WorldMap.layer);ok(NS.Minimap.frame) end)
test('OpenMap Ctrl-click sets destination from current player position',function()
    Mock.ctrl=true;Mock.Cursor(.8,.7);NS.WorldMap.MouseDown('LeftButton');Mock.ctrl=false;Mock.Step(NS)
    ok(#NS.model.route.points==2);near(NS.model.route.points[1].x,Mock.player.x);near(NS.model.route.points[2].y,-800)
    ok(NS.WorldMap.layer:GetFrameLevel()>OpenMapAPI.ArtTopLevel());ok(NS.Navigation.writes>0)
end)
test('line drag updates geometry and minimap without automatic replanning',function()
    local r=NS.model.route;local a,b=r.points[1],r.points[2];local mid=G.Lerp(a,b,.5)
    Mock.Cursor(-mid.y/1000,1-mid.x/1000);NS.WorldMap.Draw();Mock.mouseDown=true;NS.WorldMap.MouseDown('LeftButton')
    ok(NS.model.transaction~=nil);Mock.Cursor(.6,.4);Mock.Step(NS);Mock.mouseDown=false;NS.WorldMap.MouseUp('LeftButton');Mock.Step(NS)
    ok(#NS.model.route.points==3);near(NS.model.route.points[2].x,600);near(NS.model.route.points[2].y,-600)
    local saved=G.Copy(NS.model.route.points[2]);Mock.Step(NS);near(NS.model.route.points[2].x,saved.x)
    ok(NS.Minimap.lines[1]~=nil);NS.Undo();ok(#NS.model.route.points==2);ok(NS.WorldMap.nodes[3].shown==false);NS.Redo();ok(#NS.model.route.points==3)
end)
test('OpenMap pan and zoom affect only projection, never saved geometry',function()
    local p=G.Copy(NS.model.route.points[2]);local canvas=WorldMapFrame:GetCanvas()
    local before=NS.Coordinates.CanvasPoint(p,1,NS.WorldMap.layer);canvas.scale=.7;canvas.left=60;canvas.top=910
    local after=NS.Coordinates.CanvasPoint(p,1,NS.WorldMap.layer);ok(math.abs(before.x-after.x)>1)
    near(NS.model.route.points[2].x,p.x);near(NS.model.route.points[2].y,p.y);canvas.scale=1;canvas.left=100;canvas.top=900
end)
test('combat map destination and drawing work while native waypoint writes are deferred',function()
    Mock.combat=true;Mock.ctrl=true;Mock.Cursor(.4,.5);NS.WorldMap.MouseDown('RightButton');Mock.ctrl=false
    ok(#NS.model.route.points==2);near(NS.model.route.points[2].x,500)
    local writes=Mock.writes;Mock.Step(NS);ok(Mock.writes==writes);ok(NS.WorldMap.lines[1].shown);Mock.combat=false
end)
test('another user waypoint is never overwritten by ongoing guidance',function()
    NS.Navigation.Release();NS.Navigation.Acquire();Mock.now=Mock.now+1
    ok(NS.Navigation.Publish(point(600,-600),1,1446,Mock.now))
    Mock.waypoint=UiMapPoint.CreateFromCoordinates(1446,.1,.1);local writes=Mock.writes
    NS.Navigation.Publish(point(550,-550),1,1446,Mock.now+1);ok(NS.Navigation.blocked);ok(Mock.writes==writes)
    NS.Navigation.Release();near(Mock.waypoint.position.x,.1)
end)
test('owned waypoint restores the prior marker, including after combat',function()
    Mock.waypoint=UiMapPoint.CreateFromCoordinates(1446,.12,.23);NS.Navigation.Acquire();Mock.now=Mock.now+2
    NS.Navigation.Publish(point(600,-600),1,1446,Mock.now);Mock.combat=true;NS.Navigation.Release();ok(NS.Navigation.pendingRelease)
    Mock.combat=false;NS.Navigation.Release();near(Mock.waypoint.position.x,.12);near(Mock.waypoint.position.y,.23)
end)
test('saved routes and active routes are independent deep copies',function()
    NS.SaveRoute('테스트');local old=NS.db.saved['테스트'].points[2].x;NS.model.route.points[2].x=old+10
    near(NS.db.saved['테스트'].points[2].x,old);ok(NS.LoadRoute('테스트'));near(NS.model.route.points[2].x,old)
end)
test('fallback works without OpenMap and cross-continent targets are refused',function()
    Mock.stitched=false;local old=OpenMapAPI;OpenMapAPI=nil;Mock.Cursor(.7,.6)
    local p,instance=NS.Coordinates.Cursor();ok(p and instance==1);ok(not NS.SetDestination(p,2,1446));OpenMapAPI=old
end)
test('unavailable APIs do not fabricate a valid position or marker',function()
    local fn=UnitPosition;UnitPosition=function() return nil end;local old=C_Map.GetPlayerMapPosition;C_Map.GetPlayerMapPosition=function() return nil end
    ok(NS.Coordinates.Player()==nil);C_Map.GetPlayerMapPosition=old;UnitPosition=fn
    local set=C_Map.SetUserWaypoint;C_Map.SetUserWaypoint=nil;ok(not NS.Navigation.Available());C_Map.SetUserWaypoint=set
end)
test('closing the map cancels an edit and restores guidance',function()
    Mock.stitched=true;Mock.ctrl=true;Mock.Cursor(.8,.7);NS.WorldMap.MouseDown('RightButton');Mock.ctrl=false;Mock.Step(NS)
    local r=NS.model.route;local mid=G.Lerp(r.points[1],r.points[2],.5)
    Mock.Cursor(-mid.y/1000,1-mid.x/1000);NS.WorldMap.Draw();Mock.mouseDown=true;NS.WorldMap.MouseDown('LeftButton')
    ok(NS.WorldMap.drag and not NS.guiding);NS.WorldMap.layer.scripts.OnHide()
    ok(NS.guiding and not NS.model.transaction and not NS.WorldMap.drag);ok(#NS.model.route.points==2);Mock.mouseDown=false
end)

test('unsupported waypoint maps refuse writes even after fallback',function()
    NS.Navigation.Release();local previous=C_Map.CanSetUserWaypointOnMap
    C_Map.CanSetUserWaypointOnMap=function() return false end;local writes=Mock.writes
    ok(not NS.Navigation.Publish(point(600,-600),1,1446,Mock.now+2));ok(Mock.writes==writes)
    C_Map.CanSetUserWaypointOnMap=previous;NS.Navigation.Release()
end)

test('clearing the route updates toolbar and undo remains available',function()
    NS.ClearRoute();ok(NS.model.route==nil);ok(NS.WorldMap.buttons[3].enabled==false);ok(NS.WorldMap.buttons[1].enabled)
    NS.Undo();ok(NS.model.route);ok(NS.WorldMap.buttons[3].enabled)
end)

test('logout records diagnostics and restores cancelled drag',function()
    local old=#NS.model.route.points;NS.model:BeginDrag(nil,point(650,-500),1)
    NS.frame.scripts.OnEvent(NS.frame,'PLAYER_LOGOUT');ok(#NS.db.route.points==old);ok(NS.db.diagnostics.version==NS.version)
    ok(#NS.errors==0,'runtime errors were collected')
end)
test('destination modifier and mouse button settings are honored and preserved',function()
    NS.db.settings.modifier='ALT';NS.db.settings.click='RIGHT';NS.Input.Init()
    ok(NS.db.settings.modifier=='ALT' and NS.db.settings.click=='RIGHT')
    Mock.ctrl=true;ok(not NS.Input.Matches('RightButton'));Mock.ctrl=false;Mock.alt=true
    ok(NS.Input.Matches('RightButton'));ok(not NS.Input.Matches('LeftButton'))
    Mock.shift=true;ok(not NS.Input.Matches('RightButton'));Mock.shift=false
    Mock.Cursor(.75,.65);NS.WorldMap.MouseDown('RightButton');ok(#NS.model.route.points==2)
    near(NS.model.route.points[2].y,-750);Mock.alt=false
    NS.db.settings.modifier='CTRLALT';Mock.ctrl=true;ok(not NS.Input.ModifierDown());Mock.alt=true;ok(NS.Input.ModifierDown())
    Mock.ctrl=false;Mock.alt=false;NS.db.settings.modifier='CTRL';NS.db.settings.click='BOTH'
end)
test('keyboard actions set the cursor destination, undo, redo and respect combat',function()
    Mock.Cursor(.8,.6);NS.Input.Action('DESTINATION');ok(#NS.model.route.points==2);near(NS.model.route.points[2].x,400)
    NS.Input.Action('CLEAR');ok(NS.model.route==nil);NS.Input.Action('UNDO');ok(NS.model.route)
    NS.Input.Action('REDO');ok(NS.model.route==nil);NS.Input.Action('UNDO')
    local before=G.Copy(NS.model.route);Mock.combat=true;NS.Input.Action('CLEAR');ok(NS.model.route);Mock.combat=false
    near(NS.model.route.points[2].x,before.points[2].x)
    local old=WorldMapFrame.ScrollContainer.mouseOver;WorldMapFrame.ScrollContainer.mouseOver=false
    ok(not NS.Input.Destination());near(NS.model.route.points[2].x,before.points[2].x);WorldMapFrame.ScrollContainer.mouseOver=old
end)
test('settings buttons cycle persistent choices without changing keyboard bindings',function()
    NS.Input.ShowSettings();ok(NS.Input.frame:IsShown());NS.Input.modifierButton.scripts.OnClick()
    ok(NS.db.settings.modifier=='ALT');NS.Input.clickButton.scripts.OnClick();ok(NS.db.settings.click=='LEFT')
    ok(NS.WorldMap.help.text:find('Alt',1,true));NS.Input.frame:Hide()
    NS.db.settings.modifier='CTRL';NS.db.settings.click='BOTH';NS.Input.Refresh()
end)
test('stable entry loads every feature without a new TOC or sidecar Lua discovery',function()
    NS.Persist();local saved=G.Copy(NS.db.route);NS.db.settings.modifier='ALT'
    local oldSlash=SlashCmdList.TRAILCANVAS
    local reloaded={};assert(loadfile('addon/TrailCanvas/Core/Main.lua'))('TrailCanvas',reloaded)
    reloaded.frame.scripts.OnEvent(reloaded.frame,'ADDON_LOADED','TrailCanvas')
    ok(reloaded.ready and reloaded.Input and reloaded.WorldMap and reloaded.Navigation)
    ok(reloaded.version==NS.version);ok(reloaded.db.settings.modifier=='ALT')
    near(reloaded.model.route.points[2].x,saved.points[2].x)
    reloaded.model.route.points[2].x=reloaded.model.route.points[2].x+1
    near(NS.model.route.points[2].x,saved.points[2].x)
    ok(#reloaded.errors==0);_G.TrailCanvas=NS;SlashCmdList.TRAILCANVAS=oldSlash;NS.db.settings.modifier='CTRL'
end)
test('reload persists the route and refuses to interrupt combat',function()
    local old=ReloadUI;local reloads=0;ReloadUI=function() reloads=reloads+1 end
    Mock.combat=true;ok(not NS.Reload());ok(reloads==0);Mock.combat=false
    SlashCmdList.TRAILCANVAS('reload');ok(reloads==1);ok(NS.db.version==NS.version)
    near(NS.db.route.points[2].x,NS.model.route.points[2].x);ReloadUI=old
end)
test('plain waypoint position without GetXY supports publish, ownership and restore',function()
    NS.Navigation.Release();Mock.waypoint={uiMapID=1446,position={x=.11,y=.22}}
    ok(C_Map.GetUserWaypoint().position.GetXY==nil);NS.Navigation.Acquire()
    ok(NS.Navigation.Publish(point(600,-600),1,1446,Mock.now+10))
    ok(NS.Navigation.Publish(point(550,-550),1,1446,Mock.now+11))
    ok(not NS.Navigation.blocked);NS.Navigation.Release()
    near(C_Map.GetUserWaypoint().position.x,.11);near(C_Map.GetUserWaypoint().position.y,.22)
    ok(#NS.errors==0)
end)
test('missing waypoint read API disables ownership instead of writing blindly',function()
    local old=C_Map.GetUserWaypoint;C_Map.GetUserWaypoint=nil;local writes=Mock.writes
    ok(not NS.Navigation.Available());ok(not NS.Navigation.Publish(point(600,-600),1,1446,Mock.now+20));ok(Mock.writes==writes)
    C_Map.GetUserWaypoint=old
end)
local originalTomTom=TomTom
local function fakeTomTom()
    local t={hijacked=false,acquires=0,releases=0,frame=CreateFrame('Frame'),waypoint={name='user target'}}
    t.normal=function() end;t.frame:SetScript('OnUpdate',t.normal)
    function t:CrazyArrowIsHijacked() return self.hijacked end
    function t:HijackCrazyArrow(cb) self.hijacked=true;self.acquires=self.acquires+1;self.frame:SetScript('OnUpdate',cb) end
    function t:ReleaseCrazyArrow() self.releases=self.releases+1;self.hijacked=false;self.frame:SetScript('OnUpdate',self.normal) end
    function t:SetCrazyArrowDirection(a) self.angle=a end
    function t:SetCrazyArrowColor(...) self.color={...} end
    function t:SetCrazyArrowTitle(...) self.text={...} end
    return t
end
test('TomTom renders the route bearing and distance without a card or extra waypoints',function()
    TomTom=fakeTomTom();NS.db.settings.guide='auto';Mock.player=point(700,-200);Mock.facing=0
    NS.SetDestination(point(700,-600),1,1446);local writes=Mock.writes;Mock.Step(NS)
    ok(NS.TomTomArrow.owned);ok(not NS.Guide.frame:IsShown());ok(Mock.writes==writes)
    TomTom.frame.scripts.OnUpdate(TomTom.frame,.016);near(TomTom.angle,math.pi*1.5)
    ok(TomTom.text[1]=='경로 안내' and TomTom.text[2]=='400 yd' and TomTom.text[3]=='예상 시간: 이동 시 계산')
    Mock.facing=math.pi*1.5;TomTom.frame.scripts.OnUpdate(TomTom.frame,.016);near(TomTom.angle,0)
    ok(TomTom.waypoint.name=='user target');Mock.facing=0
end)
test('TomTom off-route distance matches the recovery point, and pause restores its own arrow',function()
    Mock.player=point(800,-400);Mock.Step(NS);TomTom.frame.scripts.OnUpdate(TomTom.frame,.016)
    ok(TomTom.text[1]=='경로 복귀' and TomTom.text[2]=='100 yd')
    NS.ToggleGuidance();ok(not NS.TomTomArrow.owned);ok(TomTom.frame:GetScript('OnUpdate')==TomTom.normal)
    ok(TomTom.waypoint.name=='user target');ok(TomTom.releases==1)
end)
test('busy TomTom is not stolen and compact fallback has no card background',function()
    TomTom.hijacked=true;local acquires=TomTom.acquires;NS.ToggleGuidance();Mock.Step(NS)
    ok(TomTom.acquires==acquires);ok(not NS.TomTomArrow.owned);ok(NS.Guide.frame:IsShown())
    ok(NS.Guide.card==false and NS.Guide.frame.SetBackdropArgs[1]==nil);ok(not NS.Guide.title:IsShown())
    TomTom.hijacked=false;Mock.Step(NS);ok(NS.TomTomArrow.owned)
end)
test('foreign replacement of the TomTom callback is not released by TrailCanvas',function()
    TomTom.frame.scripts.OnUpdate(TomTom.frame,.016)
    local foreign=function() end;TomTom.frame:SetScript('OnUpdate',foreign);local releases=TomTom.releases
    Mock.Step(NS);ok(not NS.TomTomArrow.owned);NS.TomTomArrow.Release()
    ok(TomTom.releases==releases);ok(TomTom.frame:GetScript('OnUpdate')==foreign)
end)
test('no TomTom dependency is required, and the detailed card remains opt-in',function()
    TomTom=nil;Mock.Step(NS);ok(NS.Guide.frame:IsShown() and not NS.Guide.card)
    SlashCmdList.TRAILCANVAS('guide card');Mock.Step(NS);ok(NS.Guide.card and NS.Guide.title:IsShown())
    SlashCmdList.TRAILCANVAS('guide auto');Mock.Step(NS);ok(not NS.Guide.card)
    TomTom=originalTomTom;Mock.player=point(700,-200);NS.ClearRoute()
end)
local function eventTomTom()
    local t=fakeTomTom();t.listeners={};t.store={};t.removed={};t.registrations=0
    t.RegisterCallback=function(owner,event,callback)
        t.listeners[event]=t.listeners[event] or {};t.listeners[event][owner]=callback;t.registrations=t.registrations+1
    end
    t.UnregisterCallback=function(owner,event) if t.listeners[event] then t.listeners[event][owner]=nil end end
    function t:Emit(event,uid) for _,callback in pairs(self.listeners[event] or {}) do callback(event,uid) end end
    function t:IsValidWaypoint(uid) return self.store[uid]==true end
    function t:RemoveWaypoint(uid)
        if not self.store[uid] then return end
        self.store[uid]=nil;self.removed[#self.removed+1]=uid
        if self.target==uid then self.target=nil end
        self:Emit('WaypointRemoved',uid)
    end
    function t:AddWaypoint(map,x,y,options)
        options=options or {}
        for uid in pairs(self.store) do if uid[1]==map and uid[2]==x and uid[3]==y and uid.title==options.title then return uid end end
        local uid={map,x,y,from=options.from or options.source,title=options.title,corpse=options.corpse};self.store[uid]=true
        if options.crazy then self.target=uid end
        self:Emit('WaypointAdded',uid);return uid
    end
    return t
end
local questiePointer
local function questieClick(x,y,title,map)
    if questiePointer then TomTom:RemoveWaypoint(questiePointer) end
    questiePointer=TomTom:AddWaypoint(map or 1446,x,y,{from='Questie',crazy=true,title=title or '퀘스트 목표'})
    return questiePointer
end
test('Questie subscribes once, without changing another addon API',function()
    TomTom=eventTomTom();NS.db.settings.questie=true;NS.db.settings.guide='auto';NS.QuestieBridge.Register()
    local add=TomTom.AddWaypoint;NS.QuestieBridge.Register();NS.QuestieBridge.Update()
    ok(TomTom.registrations==3 and TomTom.AddWaypoint==add);ok(NS.QuestieBridge.State().registered)
end)
test('Questie goal becomes a two-point route after event delivery, consuming only its transport UID',function()
    NS.ClearRoute();Mock.player=point(700,-200);local foreign=TomTom:AddWaypoint(1446,.9,.9,{from='User',crazy=true,title='keep'})
    local uid=questieClick(.7,.4);ok(NS.QuestieBridge.pending and NS.model.route==nil);ok(TomTom:IsValidWaypoint(uid))
    NS.QuestieBridge.Update();ok(#NS.model.route.points==2 and NS.model.route.origin=='Questie')
    near(NS.model.route.points[1].x,700);near(NS.model.route.points[2].x,600);near(NS.model.route.points[2].y,-700)
    ok(not TomTom:IsValidWaypoint(uid));ok(TomTom:IsValidWaypoint(foreign));ok(NS.TomTomArrow.owned);ok(not NS.Guide.frame:IsShown())
end)
test('reselecting the same quest preserves hand-edited bends and resumes its route',function()
    NS.model:BeginDrag(nil,point(650,-450),1);NS.model:MoveDrag(point(680,-450));NS.model:FinishDrag(true);NS.RouteChanged(nil)
    local undo=#NS.model.undo;NS.ToggleGuidance();questieClick(.7,.4);NS.QuestieBridge.Update()
    ok(#NS.model.route.points==3 and NS.guiding);near(NS.model.route.points[2].x,680);ok(#NS.model.undo==undo)
end)
test('latest quest click wins, and changing goals is one undoable route replacement',function()
    local count=NS.QuestieBridge.accepted
    local first=questieClick(.6,.3,'first');local latest=questieClick(.5,.2,'latest');NS.QuestieBridge.Update()
    ok(NS.QuestieBridge.accepted==count+1);ok(NS.model.route.goalLabel=='latest' and #NS.model.route.points==2)
    ok(not TomTom:IsValidWaypoint(first) and not TomTom:IsValidWaypoint(latest))
    NS.Undo();ok(NS.model.route.goalLabel=='퀘스트 목표' and #NS.model.route.points==3);NS.Redo()
end)
test('TomTom saved-waypoint replay never creates a new route',function()
    local revision=NS.model.revision;local uid=TomTom:AddWaypoint(1446,.3,.3,{from='Questie',title='replayed',crazy=true})
    TomTom:Emit('WaypointsReloaded');NS.QuestieBridge.Update()
    ok(NS.model.revision==revision);ok(TomTom:IsValidWaypoint(uid))
end)
test('foreign sources, malformed coordinates and removed pending UIDs do not change a route',function()
    local revision=NS.model.revision
    TomTom:AddWaypoint(1446,.4,.4,{from='AnotherAddon',crazy=true,title='foreign'});NS.QuestieBridge.Update();ok(NS.model.revision==revision)
    local bad=questieClick(2,.4,'bad');NS.QuestieBridge.Update();ok(NS.model.revision==revision and TomTom:IsValidWaypoint(bad))
    local gone=questieClick(.4,.3,'gone');TomTom:RemoveWaypoint(gone);NS.QuestieBridge.Update();ok(NS.model.revision==revision)
end)
test('combat, active line edits and cross-continent goals leave the existing route untouched',function()
    local revision=NS.model.revision;Mock.combat=true;questieClick(.4,.3,'combat');NS.QuestieBridge.Update();Mock.combat=false;ok(NS.model.revision==revision)
    NS.model:BeginDrag(2,point(600,-500));questieClick(.4,.3,'editing');NS.QuestieBridge.Update();ok(NS.model.transaction~=nil);NS.model:FinishDrag(false)
    local old=C_Map.GetWorldPosFromMapPos
    C_Map.GetWorldPosFromMapPos=function() return 2,CreateVector2D(1,2) end
    local points=G.Copy(NS.model.route.points);questieClick(.4,.3,'other continent');NS.QuestieBridge.Update();near(NS.model.route.points[2].x,points[2].x)
    C_Map.GetWorldPosFromMapPos=old
end)
test('disabled bridge leaves Questie and TomTom behavior intact',function()
    SlashCmdList.TRAILCANVAS('questie off');local revision=NS.model.revision;local uid=questieClick(.2,.3,'disabled');NS.QuestieBridge.Update()
    ok(TomTom:IsValidWaypoint(uid) and NS.model.revision==revision);SlashCmdList.TRAILCANVAS('questie on')
end)
test('consumed quest goals cannot resume as old direct targets when guidance stops',function()
    local uid=questieClick(.25,.4,'pause test');NS.QuestieBridge.Update();NS.ToggleGuidance()
    ok(not TomTom:IsValidWaypoint(uid) and TomTom.target~=uid);ok(not NS.TomTomArrow.owned)
    ok(TomTom.frame:GetScript('OnUpdate')==TomTom.normal)
end)
test('TomTom replacement unregisters old listeners and missing APIs remain optional',function()
    local old=TomTom;TomTom=eventTomTom();NS.QuestieBridge.Update()
    ok(old.listeners.WaypointAdded[NS.QuestieBridge]==nil);ok(TomTom.registrations==3)
    local oldRemove=TomTom.RemoveWaypoint;TomTom.RemoveWaypoint=nil;NS.QuestieBridge.registered=false;ok(not NS.QuestieBridge.Register());TomTom.RemoveWaypoint=oldRemove
    TomTom=originalTomTom;NS.QuestieBridge.Update();NS.ClearRoute();ok(#NS.errors==0)
end)
test('TomTom input overlay enables right menu and left dragging without replacing native scripts',function()
    local f=CreateFrame('Button');f:SetPoint('CENTER',UIParent,'CENTER',17,24);local native=function() end;f:SetScript('OnClick',native)
    NS.ArrowControls.Attach(f);ok(f:GetScript('OnClick')==native)
    ok(NS.ArrowControls.overlay:GetScript('OnClick'));ok(NS.ArrowControls.overlay.RegisterForDragArgs[1]=='LeftButton')
    NS.db.settings.arrowLocked=false;NS.ArrowControls.overlay.scripts.OnDragStart();ok(NS.ArrowControls.dragging)
    f.centerX=960;f.centerY=540;NS.ArrowControls.overlay.scripts.OnDragStop()
    near(NS.db.settings.arrowPosition.x,.5);near(NS.db.settings.arrowPosition.y,.5);ok(not NS.ArrowControls.dragging)
    NS.ArrowControls.Release();ok(f.point[3]=='CENTER' and f.point[4]==17)
    ok(not NS.ArrowControls.overlay:IsShown())
end)
test('arrow position is restored across acquisitions and respects UI scale',function()
    local f=CreateFrame('Button');f.scale=.5;f:SetPoint('CENTER',UIParent,'CENTER',9,12)
    NS.db.settings.arrowPosition={x=.25,y=.75};NS.ArrowControls.Attach(f)
    local x,y=f:GetCenter();near(x*f.scale/UIParent:GetWidth(),.25);near(y*f.scale/UIParent:GetHeight(),.75)
    NS.ArrowControls.Release();near(f.point[4],9)
    NS.ArrowControls.Attach(f);x,y=f:GetCenter();near(x*f.scale/UIParent:GetWidth(),.25);NS.ArrowControls.Release()
end)
test('arrow position lock and combat prevent dragging',function()
    local f=CreateFrame('Button');NS.ArrowControls.Attach(f);NS.db.settings.arrowLocked=true
    NS.ArrowControls.overlay.scripts.OnDragStart();ok(not NS.ArrowControls.dragging)
    NS.db.settings.arrowLocked=false;Mock.combat=true;NS.ArrowControls.overlay.scripts.OnDragStart();ok(not NS.ArrowControls.dragging)
    Mock.combat=false;NS.ArrowControls.Release()
end)
test('arrow left click deletes only the active route and undo recovers it',function()
    NS.SetDestination(point(600,-500),1,1446);local r=G.Copy(NS.model.route)
    NS.ArrowControls.dragged=false;NS.ArrowControls.Click(nil,'LeftButton');ok(NS.model.route==nil)
    NS.Undo();near(NS.model.route.points[2].x,r.points[2].x)
end)
test('arrow click actions respect combat and do not create popup menus',function()
    Mock.combat=true;NS.ArrowControls.Click(nil,'LeftButton');ok(NS.model.route~=nil)
    NS.ArrowControls.Click(nil,'RightButton');ok(NS.model.route~=nil and not NS.ArrowControls.menu)
    Mock.combat=false
    NS.ClearRoute();ok(#NS.errors==0)
end)
local oldSPF=NS.EmbeddedRouting.API
local planRequests={}
local function planFixture()
    planRequests={};NS.EmbeddedRouting.API={version=2,PlanRoute=function(owner,from,to,callback)
        local r={owner=owner,from=from,to=to,callback=callback};planRequests[#planRequests+1]=r
        return function() r.cancelled=true end
    end}
end
local function walkingAnswer()
    return {navVersion='test-nav',legs={{mode='walk',waypoints={{map=1446,x=.2,y=.3},{map=1446,x=.5,y=.4},{map=1446,x=.8,y=.7}}}}}
end
test('recommendation only calls PlanRoute and preserves the route until a complete walking answer',function()
    planFixture();Mock.player=point(700,-200);NS.SetDestination(point(300,-800),1,1446)
    local before=G.Copy(NS.model.route);ok(NS.Recommended.Request());ok(NS.Recommended.pending)
    ok(planRequests[1].from=='player' and planRequests[1].owner=='TrailCanvas.Recommended');near(planRequests[1].to.x,.8)
    near(NS.model.route.points[2].x,before.points[2].x)
    planRequests[1].callback(walkingAnswer());ok(NS.model.route.planner=='SPF' and #NS.model.route.points==3)
    near(NS.model.route.points[2].x,600);ok(NS.model.route.navVersion=='test-nav')
    NS.Undo();ok(#NS.model.route.points==2);NS.Redo();ok(#NS.model.route.points==3)
end)
test('missing walk geometry or transport legs never replace the existing route',function()
    local before=NS.model.revision
    ok(NS.Recommended.Request());planRequests[#planRequests].callback({legs={{mode='flight'}}});ok(NS.model.revision==before)
    ok(NS.Recommended.Request());planRequests[#planRequests].callback({legs={{mode='walk'}}});ok(NS.model.revision==before)
    ok(NS.Recommended.Request());planRequests[#planRequests].callback(nil,'unreachable');ok(NS.model.revision==before)
end)
test('original fallback provenance survives route application and undo-redo',function()
    planFixture();Mock.player=point(700,-200);NS.SetDestination(point(300,-800),1,1446)
    ok(NS.Recommended.Request())
    planRequests[#planRequests].callback({backend='embedded',instance=1,worldPoints={{map=1,x=700,y=-200},{map=1,x=600,y=-500},{map=1,x=300,y=-800}},method='original-fallback',fallbackReason='searchlimit',clearanceVerified=false,navVersion='test'})
    ok(NS.model.route.routingMethod=='original-fallback' and NS.model.route.fallbackReason=='searchlimit' and NS.model.route.clearanceVerified==false)
    ok(NS.Recommended.reason=='원본 경로로 안내합니다.')
    NS.Undo();ok(not NS.model.route.planner);NS.Redo();ok(NS.model.route.routingMethod=='original-fallback')
end)
test('original snapped path stays intact and recalculation retains the requested goal',function()
    planFixture();Mock.player=point(700,-200);NS.SetDestination(point(300,-800),1,1446)
    ok(NS.Recommended.Request())
    planRequests[#planRequests].callback({backend='embedded',instance=1,worldPoints={{map=1,x=650,y=-200},{map=1,x=600,y=-500},{map=1,x=250,y=-790}},requestOrigin=point(700,-200),method='original-fallback',fallbackReason='offmesh',clearanceVerified=false})
    near(NS.model.route.points[1].x,650);near(NS.model.route.points[3].x,250);near(NS.model.route.requestedGoal.x,300)
    ok(NS.Recommended.Request());near(planRequests[#planRequests].to.x,.8);NS.Recommended.Cancel()
    ok(NS.model:BeginDrag(3,point(200,-500)));ok(NS.model:MoveDrag(point(200,-500)));NS.model:FinishDrag(true)
    ok(NS.model.route.requestedGoal==nil)
end)
test('repeated Questie and way destinations retain edited snapped routes',function()
    local savedTomTom=TomTom;TomTom=eventTomTom();NS.QuestieBridge.Register()
    local saved={route=G.Copy(NS.model.route),undo=G.Copy(NS.model.undo),redo=G.Copy(NS.model.redo),revision=NS.model.revision,guiding=NS.guiding}
    local questie,way=NS.db.settings.questie,NS.db.settings.way
    NS.db.settings.questie=true;NS.db.settings.way=true;NS.Recommended.Cancel()
    for _,origin in ipairs({'Questie','TomTom/way'})do
        local goal,instance=NS.Coordinates.FromMap(1446,.7,.4)
        ok(NS.model:Load({schema=1,instance=instance,mapID=1446,manual=true,planner='SPF',routingMethod='original-fallback',requestedGoal=goal,origin=origin,goalLabel='same raw goal',points={point(700,-200),point(680,-450),point(goal.x-20,goal.y)}}))
        local route=NS.model.route;local revision=NS.model.revision
        local uid=TomTom:AddWaypoint(1446,.7,.4,{from=origin,title='same raw goal'})
        NS.QuestieBridge.Update();ok(NS.model.route==route and NS.model.revision==revision and #route.points==3 and route.manual)
        near(route.points[3].x,goal.x-20);ok(not TomTom:IsValidWaypoint(uid))
    end
    NS.model.route=saved.route;NS.model.undo=saved.undo;NS.model.redo=saved.redo;NS.model.revision=saved.revision;NS.guiding=saved.guiding
    NS.db.settings.questie=questie;NS.db.settings.way=way;NS.RouteChanged(nil)
    TomTom=savedTomTom;NS.QuestieBridge.Register()
end)

test('embedded conversion retains height, jump and depth even at identical XY',function()
    local raw={{map=1,x=0,y=0,z=2,depth=1},{map=1,x=0,y=0,z=5,jump=1,depth=3},{map=1,x=100,y=0,z=6}}
    local points=assert(NS.Recommended.Convert({backend='embedded',instance=1,worldPoints=raw},1))
    ok(#points==3 and points[1].z==2 and points[2].z==5 and points[2].jump==1 and points[2].depth==3)
end)
test('original XY order preserves distinct sub-centimeter points and depth cuts',function()
    local raw={{map=1,x=0,y=0,z=1},{map=1,x=.005,y=0,z=1,depthCut=.2},{map=1,x=.005,y=0,z=1,depthCut=.7},{map=1,x=1,y=0,z=1}}
    local points=assert(NS.Recommended.Convert({backend='embedded',instance=1,worldPoints=raw},1))
    ok(#points==4 and points[2].x==.005 and points[2].depthCut==.2 and points[3].depthCut==.7)
end)
test('editing original jump routes invalidates current cost and preserves undo provenance',function()
    local model=M.New();local route={schema=1,instance=1,planner='SPF',routingMethod='original-fallback',routingCost=50,clearanceVerified=false,requestedGoal=point(310,0),points={point(0,0),{x=100,y=0,z=3,jump=1,depth=2},point(200,0),point(300,0)}}
    ok(model:Load(route));ok(model:BeginDrag(2,point(100,10)));ok(model:MoveDrag(point(100,10)));model:FinishDrag(true)
    ok(not model.route.points[2].jump and model.route.routingMethod=='manual-edit' and model.route.routingCost==nil and model.route.sourceRoutingCost==50)
    ok(model:Undo());ok(model.route.points[2].jump==1 and model.route.routingMethod=='original-fallback' and model.route.routingCost==50)
    ok(model:Redo());ok(model.route.manual and model.route.sourceRoutingMethod=='original-fallback')
    ok(model:Undo());ok(model:BeginDrag(nil,point(50,0),1));model:FinishDrag(true);ok(#model.route.points==5 and model.route.points[3].jump==1 and model.route.routingCost==nil)
    ok(model:RemovePoint(3));ok(#model.route.points==4 and model.route.routingMethod=='manual-edit')
    ok(model:BeginDrag(#model.route.points,point(320,0)));ok(model:MoveDrag(point(320,0)));model:FinishDrag(true);ok(model.route.requestedGoal==nil)
end)
test('native jump gaps stop lookahead and are never projected as walking segments',function()
    local points={point(0,0),{x=100,y=0,jump=1},point(200,0),point(300,0)}
    local f=G.Follow(points,point(99,0),1,10,22,35)
    near(f.point.x,100);ok(f.manualLink and f.remainingDistance==nil and not f.arrived)
    f=G.Follow(points,point(150,0),1,10,22,35)
    ok(f.crossTrack>=49 and f.point.x~=150)
    f=G.Follow(points,point(220,0),3,10,22,35)
    near(f.point.x,242);ok(not f.manualLink and f.remainingDistance~=nil)
    f=G.Follow({{x=0,y=0,jump=1},point(200,0)},point(0,0),1,10,22,35)
    ok(f.manualLink and f.point.x==0 and f.remainingDistance==nil)
end)
test('consecutive jumps and a terminal marker never create a walking chord',function()
    local points={{x=0,y=0,jump=1},{x=100,y=0,jump=1},{x=200,y=0},{x=300,y=0,jump=1}}
    local f=G.Follow(points,point(100,0),2,10,22,35);near(f.point.x,100);ok(f.manualLink and not f.arrived)
    f=G.Follow(points,point(220,0),3,10,22,35);near(f.point.x,242);ok(not f.manualLink and f.remainingDistance==80)
end)

test('failed route does not retry each frame and duplicate notices are limited to ten seconds',function()
    local auto,clock=NS.db.settings.autoRoute,Mock.now
    planFixture();NS.ClearRoute();NS.db.settings.autoRoute=true
    NS.SetDestination(point(300,-800),1,1446);NS.Recommended.Update()
    planRequests[1].callback(nil,'unreachable')
    for i=1,20 do NS.Recommended.Update() end
    ok(#planRequests==1 and not NS.Recommended.queued and not NS.Recommended.pending)
    local saved=NS.Print;local notices=0;NS.Print=function() notices=notices+1 end
    NS.Recommended.lastNoticeAt=nil
    NS.Recommended.Fail('unreachable');NS.Recommended.Fail('unreachable');ok(notices==1)
    Mock.now=Mock.now+11;NS.Recommended.Fail('unreachable');ok(notices==2)
    NS.Recommended.Fail('nodata');ok(notices==3)
    NS.Print=saved;NS.db.settings.autoRoute=auto;Mock.now=clock
end)

test('manual edits invalidate pending recommendations without reapplying their route',function()
    ok(NS.Recommended.Request());local request=planRequests[#planRequests]
    NS.model:BeginDrag(2,point(650,-400));NS.model:MoveDrag(point(650,-400));NS.model:FinishDrag(true)
    request.callback(walkingAnswer());near(NS.model.route.points[2].x,650);ok(not NS.Recommended.pending)
end)
test('new destination cancels older work and stale replies cannot replace the latest route',function()
    ok(NS.Recommended.Request());local old=planRequests[#planRequests]
    NS.SetDestination(point(350,-750),1,1446);ok(old.cancelled);ok(NS.Recommended.Request());local latest=planRequests[#planRequests]
    old.callback(walkingAnswer());near(NS.model.route.points[2].x,350);ok(NS.Recommended.pending)
    latest.callback(nil,'nodata');near(NS.model.route.points[2].x,350)
end)
test('unavailable embedded API, unknown version, loading refusal and exceptions preserve the current route',function()
    local before=NS.model.revision;NS.EmbeddedRouting.API=nil;ok(not NS.Recommended.Request())
    NS.EmbeddedRouting.API={version=999,PlanRoute=function() error('must not call') end};ok(not NS.Recommended.Request())
    NS.EmbeddedRouting.API={version=2,PlanRoute=function() return nil,'loading' end};ok(not NS.Recommended.Request())
    NS.EmbeddedRouting.API.PlanRoute=function() error('simulated API error') end;ok(not NS.Recommended.Request());ok(NS.model.revision==before)
    planFixture()
end)
test('long or discontinuous recommendations are rejected rather than shortened through terrain',function()
    local answer=walkingAnswer();local points=answer.legs[1].waypoints
    for i=1,NS.RouteModel.MAX_POINTS+1 do points[i]={map=1446,x=.2+i*.0001,y=.3} end
    ok(NS.Recommended.Convert(answer,1)==nil)
    answer=walkingAnswer();answer.legs[2]={mode='walk',waypoints={{map=1446,x=.1,y=.1},{map=1446,x=.2,y=.2}}}
    ok(NS.Recommended.Convert(answer,1)==nil)
end)
test('combat allows direct map editing while SPF requests and native waypoint writes stay deferred',function()
    Mock.combat=true;local count=#planRequests;ok(not NS.Recommended.Request());ok(#planRequests==count)
    NS.SetDestination(point(500,-400),1,1446);Mock.Cursor(.3,.4);Mock.mouseDown=true;NS.WorldMap.Draw();NS.WorldMap.MouseDown('LeftButton')
    ok(NS.model.transaction);local writes=Mock.writes;Mock.Cursor(.3,.35);Mock.Step(NS);Mock.mouseDown=false;NS.WorldMap.MouseUp('LeftButton');Mock.Step(NS)
    ok(#NS.model.route.points==3);near(NS.model.route.points[2].x,650);ok(NS.WorldMap.lines[1].shown);ok(Mock.writes==writes);Mock.combat=false
end)
test('OpenMap projection failure falls back to available native coordinates without deleting the route',function()
    Mock.stitched=true;local old=OpenMapAPI.CanvasFromWorldPos;OpenMapAPI.CanvasFromWorldPos=function() return nil end
    NS.WorldMap.Draw();ok(NS.WorldMap.lines[1].shown and not NS.WorldMap.projectionMissing);ok(NS.model.route)
    OpenMapAPI.CanvasFromWorldPos=old
end)
test('unavailable combat player coordinates refuse new origins and plain vectors are supported',function()
    local x,y=NS.Coordinates.XY({x=3,y=4});near(x,3);near(y,4)
    local unit=UnitPosition;local map=C_Map.GetPlayerMapPosition;UnitPosition=function() return nil end;C_Map.GetPlayerMapPosition=function() return nil end
    Mock.combat=true;local revision=NS.model.revision;ok(not NS.SetDestination(point(1,2),1,1446));ok(NS.model.revision==revision)
    Mock.combat=false;UnitPosition=unit;C_Map.GetPlayerMapPosition=map;NS.EmbeddedRouting.API=oldSPF;NS.ClearRoute()
end)
test('missing a corner arrival circle does not demand returning to an old segment',function()
    local p={point(0,0),point(100,0),point(100,200),point(300,200)}
    local f=G.Follow(p,point(80,90),1,10,22,35)
    ok(f.segment==2 and not f.offRoute);near(G.GuideTarget(p,f).x,100);near(G.GuideTarget(p,f).y,112)
end)
test('rejoining a later route section catches up while staying on the current crossing never skips',function()
    local p={point(0,0),point(100,0),point(100,100),point(300,100),point(300,300)}
    local f=G.Follow(p,point(240,102),1,10,22,35);ok(f.segment==3 and not f.offRoute)
    local crossing={point(0,0),point(200,0),point(100,-100),point(100,100)}
    f=G.Follow(crossing,point(100,0),1,10,22,35);ok(f.segment==1)
end)
test('ambiguous later corridors choose the earliest unfinished one',function()
    local p={point(0,0),point(100,0),point(100,200),point(110,200),point(110,0)}
    local f=G.Follow(p,point(105,100),1,10,22,35);ok(f.segment==2 and f.rejoined and not f.offRoute)
end)
test('true departures keep recovery guidance and boundary jitter does not flicker',function()
    local p={point(0,0),point(1000,0)}
    local f=G.Follow(p,point(300,40),1,10,22,35);ok(f.offRoute);near(G.GuideTarget(p,f).y,0)
    f=G.Follow(p,point(300,34),1,10,22,35,f);ok(f.offRoute)
    f=G.Follow(p,point(300,20),1,10,22,35,f);ok(not f.offRoute)
end)
test('true departures recover to the closest polyline part',function()
    local p={point(0,0),point(100,0),point(100,100)}
    local f=G.Follow(p,point(300,150),1,10,22,35);ok(f.segment==2 and f.offRoute);near(f.projection.x,100);near(f.projection.y,100)
end)
test('runtime catches up on the displayed path and stores recovery evidence in diagnostics',function()
    Mock.player=point(0,0);NS.SetDestination(point(300,200),1,1446)
    NS.model.route.points={point(0,0),point(100,0),point(100,200),point(300,200)};NS.segment=1;NS.follow=nil
    Mock.player=point(220,202);Mock.Step(NS)
    ok(NS.segment==3 and not NS.follow.offRoute and NS.follow.rejoined)
    local d=NS.Diagnostics();ok(d.follow.segment==3 and d.follow.crossTrack==2 and d.follow.previousSegment==1)
    local target=G.GuideTarget(NS.model.route.points,NS.follow);near(target.x,242);near(target.y,200)
    NS.ClearRoute();ok(#NS.errors==0)
end)
test('adding collinear edit handles does not add navigation obligations',function()
    local sparse={point(0,0),point(100,0),point(100,100)}
    local dense={point(0,0),point(20,0),point(60,0),point(100,0),point(100,40),point(100,100)}
    local a=G.Follow(sparse,point(85,5),1,10,22,35)
    local b=G.Follow(dense,point(85,5),1,10,22,35)
    near(a.point.x,b.point.x);near(a.point.y,b.point.y);near(a.remainingDistance,b.remainingDistance)
    near(a.point.x,100);near(a.point.y,7);ok(not a.offRoute and not b.offRoute)
end)
test('being on any part of the line never requires returning to a prior handle',function()
    local p={point(0,0),point(100,0),point(100,200),point(300,200)}
    local f=G.Follow(p,point(200,200),1,10,22,35);ok(not f.offRoute);near(f.point.x,222)
    f=G.Follow(p,point(50,0),3,10,22,35);ok(not f.offRoute);near(f.point.x,72);near(f.point.y,0)
end)
test('only the final destination has an arrival condition',function()
    local p={point(0,0),point(100,0),point(100,200),point(300,200)}
    local f=G.Follow(p,point(100,0),1,10,22,35);ok(not f.arrived);near(f.point.y,22)
    f=G.Follow(p,point(295,200),1,10,22,35);ok(f.arrived and f.remainingDistance==0)
end)
test('crossing ties preserve local direction without tracking visited control points',function()
    local p={point(0,0),point(200,0),point(100,-100),point(100,100)}
    local f=G.Follow(p,point(100,0),3,10,22,35);ok(f.segment==3);near(f.point.x,100);near(f.point.y,22)
end)
local addonPath=os.getenv('WOW_ADDONS_PATH')
local tomtomPath=addonPath and addonPath..'/TomTom/modules/slash.lua'
local tomtomModule=tomtomPath and loadfile(tomtomPath)
if os.getenv('WOW_REQUIRE_INTEGRATION')=='1' then assert(tomtomModule,'WOW_REQUIRE_INTEGRATION needs installed TomTom slash.lua') end
if tomtomModule then
test('real installed TomTom way parser accepts comma coordinates and feeds TrailCanvas',function()
    TomTom=eventTomTom();TomTom.L=setmetatable({},{__index=function(_,key) return key end})
    TomTom.NameToMapId={['테스트지역']=1447};TomTom.hbd={mapData={[1447]={}},GetLocalizedMap=function() return '테스트지역' end}
    function TomTom:GetCurrentPlayerPosition() return 1446,.2,.3 end
    local module=tomtomModule
    module('TomTom',TomTom);NS.QuestieBridge.Register();NS.db.settings.way=true;NS.db.settings.questie=false;Mock.player=point(700,-200)
    local previousUnpack=unpack;unpack=table.unpack
    TomTom.SlashWayCommand('46.1, 78.1');unpack=previousUnpack
    ok(NS.QuestieBridge.pending);local uid=NS.QuestieBridge.pending.uid;NS.QuestieBridge.Update()
    ok(NS.model.route.origin=='TomTom/way');near(NS.model.route.points[2].x,219);near(NS.model.route.points[2].y,-461)
    ok(not TomTom:IsValidWaypoint(uid))
end)
test('way source supports zone-qualified input through the original parser',function()
    local previousUnpack=unpack;unpack=table.unpack;TomTom.SlashWayCommand('#1447 46.1 78.1');unpack=previousUnpack
    NS.QuestieBridge.Update();ok(NS.model.route.mapID==1447 and NS.model.route.origin=='TomTom/way')
end)
test('way repeats preserve edited geometry and can be disabled independently of Questie',function()
    NS.model:BeginDrag(nil,point(500,-300),1);NS.model:FinishDrag(true)
    local previousUnpack=unpack;unpack=table.unpack;TomTom.SlashWayCommand('#1447 46.1 78.1');unpack=previousUnpack
    NS.QuestieBridge.Update();ok(#NS.model.route.points==3)
    SlashCmdList.TRAILCANVAS('way off');local revision=NS.model.revision
    local uid=TomTom:AddWaypoint(1446,.3,.6,{from='TomTom/way',title='disabled way'})
    NS.QuestieBridge.Update();ok(NS.model.revision==revision and TomTom:IsValidWaypoint(uid))
    SlashCmdList.TRAILCANVAS('way on');NS.db.settings.questie=true
end)
test('way replay and unrelated TomTom sources are not consumed',function()
    local revision=NS.model.revision
    local replay=TomTom:AddWaypoint(1446,.35,.65,{from='TomTom/way',title='replay way'})
    TomTom:Emit('WaypointsReloaded');NS.QuestieBridge.Update();ok(NS.model.revision==revision and TomTom:IsValidWaypoint(replay))
    local other=TomTom:AddWaypoint(1446,.4,.7,{from='TomTom/wayb',title='back'})
    NS.QuestieBridge.Update();ok(NS.model.revision==revision and TomTom:IsValidWaypoint(other))
    NS.ClearRoute();TomTom=originalTomTom;NS.QuestieBridge.Update();ok(#NS.errors==0)
end)
else
    print('SKIP: 5 installed-TomTom parser integration tests; set WOW_ADDONS_PATH to enable. Mock waypoint and arrow tests still run.')
end

test('combat uses OpenMap own canvas rather than the hidden, stale native canvas',function()
    local old=OpenMap;local native=WorldMapFrame:GetCanvas();local own=CreateFrame('Frame');own:SetSize(600,400);own.scale=2;own.left=-20;own.top=1000
    local module={OwnCanvas=function() if Mock.combat then return own,2,9300,'HIGH' end end}
    OpenMap={GetModule=function(_,name) ok(name=='worldmap');return module end};Mock.stitched=true;Mock.combat=true;native:SetAlpha(0)
    NS.SetDestination(point(500,-400),1,1446);local _,_,canvas=NS.Coordinates.MapFrames();ok(canvas==own)
    local p=NS.Coordinates.CanvasPoint(point(500,-400),1,NS.WorldMap.layer)
    near(p.x,(-20+.4*600)*2-NS.WorldMap.layer:GetLeft());ok(NS.Coordinates.viewKind=='OpenMapOwnCanvas')
    Mock.Step(NS);ok(NS.WorldMap.layer.parent==UIParent and NS.WorldMap.layer:GetEffectiveAlpha()==1)
    ok(NS.WorldMap.layer:GetFrameLevel()>9900 and NS.WorldMap.lines[1].shown)
    own.scale=1.5;own.left=-60;own.top=900
    local moved=NS.Coordinates.CanvasPoint(point(500,-400),1,NS.WorldMap.layer);ok(math.abs(moved.x-p.x)>1)
    Mock.combat=false;local _,_,returned=NS.Coordinates.MapFrames();ok(returned==native and NS.Coordinates.viewKind=='BlizzardCanvas')
    native:SetAlpha(1);OpenMap=old;NS.ClearRoute()
end)
test('detached route overlay hides when the world map closes and returns when it opens',function()
    NS.SetDestination(point(500,-400),1,1446);Mock.Step(NS);ok(NS.WorldMap.layer:IsShown())
    WorldMapFrame:Hide();Mock.Step(NS);ok(not NS.WorldMap.layer:IsShown())
    WorldMapFrame:Show();Mock.Step(NS);ok(NS.WorldMap.layer:IsShown());NS.ClearRoute()
end)
test('dense recommended paths show only a destination until hovering without removing route geometry',function()
    Mock.stitched=false;Mock.player=point(700,-200);NS.SetDestination(point(300,-800),1,1446)
    local points={};for i=1,200 do points[i]=G.Lerp(point(700,-200),point(300,-800),(i-1)/199) end
    NS.model.route.points=points;NS.model.route.planner='SPF'
    Mock.Cursor(.05,.05);NS.WorldMap.Draw()
    local function visible() local count=0;for _,n in pairs(NS.WorldMap.nodes) do if n.shown then count=count+1 end end;return count end
    ok(visible()==1 and NS.WorldMap.nodes[200].shown);ok(#NS.model.route.points==200 and #NS.WorldMap.projected==200)
    local p=NS.WorldMap.projected[100]
    Mock.mouseX=NS.WorldMap.layer:GetLeft()+p.x;Mock.mouseY=NS.WorldMap.layer:GetTop()-p.y
    NS.WorldMap.Draw();ok(visible()==2 and NS.WorldMap.nodes[100].shown)
    ok(NS.WorldMap.NearestNode(p,10)==100)
    Mock.Cursor(.05,.05);NS.WorldMap.Draw();ok(visible()==1 and not NS.WorldMap.nodes[100].shown)
    ok(#NS.model.route.points==200);NS.ClearRoute()
end)
test('active edit handles stay visible during dragging and disappear after deleting the route',function()
    Mock.player=point(700,-200);NS.SetDestination(point(300,-800),1,1446)
    local mid=point(500,-500);Mock.Cursor(.5,.5);NS.WorldMap.Draw();Mock.mouseDown=true
    NS.WorldMap.MouseDown('LeftButton');ok(NS.model.dragIndex==2)
    Mock.Cursor(.05,.05);NS.WorldMap.Draw();ok(NS.WorldMap.nodes[2].shown and NS.WorldMap.nodes[3].shown)
    Mock.mouseDown=false;NS.WorldMap.MouseUp('LeftButton');NS.ClearRoute();NS.WorldMap.Draw()
    for _,n in pairs(NS.WorldMap.nodes) do ok(not n.shown) end
    ok(#NS.errors==0)
end)
test('ETA uses full polyline distance and current movement speed including movement bonuses',function()
    local follow={remainingDistance=700};Mock.speed=7;near(NS.ETA.Estimate(follow),100);ok(NS.ETA.Text(follow)=='예상 1분 40초')
    Mock.speed=14;near(NS.ETA.Estimate(follow),50);ok(NS.ETA.Text(follow)=='예상 50초')
    follow.offRoute=true;follow.crossTrack=140;near(NS.ETA.Estimate(follow),60)
    Mock.speed=0;ok(NS.ETA.Estimate(follow)==nil and NS.ETA.Text(follow)=='예상 시간: 이동 시 계산')
end)
test('ETA handles unknown speed, invalid distance, hour formatting and arrival',function()
    local speed=GetUnitSpeed;GetUnitSpeed=nil;ok(NS.ETA.Text({remainingDistance=20})=='예상 시간: 확인 중');GetUnitSpeed=speed
    Mock.speed=7;ok(NS.ETA.Text({remainingDistance=25900})=='예상 1시간 01분')
    ok(NS.ETA.Estimate({remainingDistance=0/0})==nil)
    ok(NS.ETA.Text({remainingDistance=0,arrived=true})=='예상 0초');Mock.speed=0
end)
test('TomTom and compact fallback show live ETA below distance and clear it when paused',function()
    TomTom=fakeTomTom();NS.db.settings.guide='auto';Mock.player=point(700,-200);Mock.speed=7
    NS.SetDestination(point(700,-900),1,1446);Mock.Step(NS);TomTom.frame.scripts.OnUpdate(TomTom.frame,.016)
    ok(TomTom.text[2]=='700 yd' and TomTom.text[3]=='예상 1분 40초')
    Mock.speed=14;TomTom.frame.scripts.OnUpdate(TomTom.frame,.016);ok(TomTom.text[3]=='예상 50초')
    SlashCmdList.TRAILCANVAS('guide compact');Mock.Step(NS);ok(NS.Guide.eta:GetText()=='예상 50초')
    SlashCmdList.TRAILCANVAS('guide card');Mock.Step(NS);ok(NS.Guide.eta:GetText()=='예상 50초' and NS.Guide.frame:GetHeight()==94)
    NS.ToggleGuidance();Mock.Step(NS);ok(NS.Guide.eta:GetText()=='')
    NS.ClearRoute();TomTom=originalTomTom;Mock.speed=0;ok(#NS.errors==0)
end)
test('map destination ETA is anchored below the single goal and hides when guidance is paused',function()
    NS.db.settings.guide='compact';Mock.player=point(700,-200);Mock.speed=7
    NS.SetDestination(point(700,-900),1,1446);Mock.Step(NS);NS.WorldMap.Draw()
    local eta=NS.WorldMap.goalETA;ok(eta:IsShown() and eta:GetText()=='예상 1분 40초')
    local _,relative,anchor=eta:GetPoint();ok(relative==NS.WorldMap.nodes[2] and anchor=='BOTTOM')
    NS.ToggleGuidance();NS.WorldMap.Draw();ok(not eta:IsShown())
    NS.ClearRoute();Mock.speed=0;NS.db.settings.guide='auto'
end)
test('map destinations request roads once by default and manual mode remains available',function()
    planFixture();Mock.player=point(700,-200);SlashCmdList.TRAILCANVAS('routing auto')
    NS.SetDestination(point(300,-800),1,1446);ok(NS.Recommended.queued and #planRequests==0)
    Mock.Step(NS);ok(#planRequests==1 and NS.Recommended.pending);Mock.Step(NS);ok(#planRequests==1)
    planRequests[1].callback(walkingAnswer());ok(NS.model.route.planner=='SPF')
    SlashCmdList.TRAILCANVAS('routing manual');NS.SetDestination(point(400,-700),1,1446);Mock.Step(NS);ok(#planRequests==1)
    NS.ClearRoute()
end)
test('TomTom command goals queue roads with title and map metadata and repeated goals preserve edits',function()
    planFixture();SlashCmdList.TRAILCANVAS('routing auto');TomTom=eventTomTom();NS.QuestieBridge.Register()
    local uid=TomTom:AddWaypoint(2482,.493,.773,{from='TomTom/way',title='펠플릭 대화'})
    NS.QuestieBridge.Update();ok(NS.Recommended.queued and NS.model.route.goalLabel=='펠플릭 대화')
    NS.Recommended.Update();ok(#planRequests==1 and planRequests[1].to.map==2482);near(planRequests[1].to.x,.493)
    local answer=walkingAnswer();planRequests[1].callback(answer);ok(NS.model.route.origin=='TomTom/way' and NS.model.route.goalLabel=='펠플릭 대화')
    -- Repeat the user's command even when the provider snapped its returned endpoint.
    NS.model:BeginDrag(2,point(600,-400));NS.model:MoveDrag(point(610,-410));NS.model:FinishDrag(true)
    TomTom:AddWaypoint(2482,.493,.773,{from='TomTom/way',title='펠플릭 대화'});NS.QuestieBridge.Update();NS.Recommended.Update()
    ok(#planRequests==1 and NS.model.route.manual and not TomTom:IsValidWaypoint(uid))
    NS.ClearRoute();TomTom=originalTomTom;NS.QuestieBridge.Register();SlashCmdList.TRAILCANVAS('routing manual')
end)
test('combat defers auto calculation and edits or deletion invalidate queued and late results',function()
    planFixture();SlashCmdList.TRAILCANVAS('routing auto');Mock.combat=true
    NS.SetDestination(point(300,-800),1,1446);Mock.Step(NS);ok(#planRequests==0 and NS.Recommended.queued)
    Mock.combat=false;Mock.Step(NS);ok(#planRequests==1)
    NS.model:BeginDrag(2,point(400,-700));NS.model:MoveDrag(point(400,-700));NS.model:FinishDrag(true)
    planRequests[1].callback(walkingAnswer());near(NS.model.route.points[2].x,400)
    NS.SetDestination(point(300,-800),1,1446);NS.model:BeginDrag(2,point(350,-750));NS.model:FinishDrag(true)
    Mock.Step(NS);ok(#planRequests==1 and not NS.Recommended.queued)
    NS.SetDestination(point(300,-800),1,1446);NS.ClearRoute();Mock.Step(NS);ok(#planRequests==1)
    SlashCmdList.TRAILCANVAS('routing manual');NS.EmbeddedRouting.API=oldSPF
end)
test('left arrow click deletes, right click recalculates, and drag release never deletes',function()
    planFixture()
    NS.db.settings.arrowLocked=false;NS.SetDestination(point(300,-800),1,1446);local f=CreateFrame('Button');NS.ArrowControls.Attach(f)
    local b=NS.ArrowControls.overlay;b.scripts.OnMouseDown(b,'RightButton');b.scripts.OnClick(b,'RightButton')
    ok(NS.model.route and #planRequests==1 and not NS.ArrowControls.menu)
    b.scripts.OnMouseDown(b,'LeftButton');b.scripts.OnDragStart();b.scripts.OnDragStop();b.scripts.OnClick(b,'LeftButton')
    ok(NS.model.route)
    b.scripts.OnMouseDown(b,'LeftButton');b.scripts.OnClick(b,'LeftButton');ok(not NS.model.route)
    NS.Undo();ok(NS.model.route);NS.ArrowControls.Release();NS.ClearRoute();NS.EmbeddedRouting.API=oldSPF
end)
test('compact guidance follows the same left-delete right-recalculate contract',function()
    planFixture()
    NS.db.settings.guide='compact';NS.SetDestination(point(300,-800),1,1446);Mock.Step(NS)
    local f=NS.Guide.frame;f.scripts.OnMouseDown(f,'RightButton');f.scripts.OnMouseUp(f,'RightButton')
    ok(NS.model.route and #planRequests==1 and not NS.ArrowControls.menu)
    f.scripts.OnMouseDown(f,'LeftButton');f.scripts.OnMouseUp(f,'LeftButton');ok(not NS.model.route)
    NS.db.settings.guide='auto';NS.EmbeddedRouting.API=oldSPF;ok(#NS.errors==0)
end)
if tomtomModule then
test('installed tomtomway alias accepts map ID and Korean title and automatically plans roads',function()
    planFixture();TomTom=eventTomTom();TomTom.L=setmetatable({},{__index=function(_,key) return key end})
    TomTom.NameToMapId={};TomTom.hbd={mapData={[2482]={}},GetLocalizedMap=function() return '테스트지역' end}
    function TomTom:GetCurrentPlayerPosition() return 1446,.2,.3 end
    tomtomModule('TomTom',TomTom);NS.QuestieBridge.Register();SlashCmdList.TRAILCANVAS('routing auto')
    ok(SLASH_TOMTOM_WAY3=='/tomtomway')
    local saved=unpack;unpack=table.unpack;SlashCmdList.TOMTOM_WAY('#2482 49.3 77.3 펠플릭 대화');unpack=saved
    NS.QuestieBridge.Update();NS.Recommended.Update();ok(#planRequests==1 and NS.model.route.mapID==2482)
    near(planRequests[1].to.x,.493);near(planRequests[1].to.y,.773);ok(NS.model.route.goalLabel=='펠플릭 대화')
    NS.ClearRoute();TomTom=originalTomTom;NS.QuestieBridge.Register();SlashCmdList.TRAILCANVAS('routing manual');NS.EmbeddedRouting.API=oldSPF
end)
end
test('native addon settings register once and automatic routing toggles persist and cancel pending work',function()
    local old=Settings;local registered=0
    Settings={RegisterCanvasLayoutCategory=function(panel,name) ok(name=='TrailCanvas');return {ID=123,panel=panel} end,
        RegisterAddOnCategory=function() registered=registered+1 end}
    NS.Options.Register();NS.Options.Register();ok(registered==1 and #NS.Options.checks==5)
    local check=NS.Options.checks[1].button;check:SetChecked(true);check.scripts.OnClick(check)
    NS.SetDestination(point(300,-800),1,1446);ok(NS.Recommended.queued)
    check:SetChecked(false);check.scripts.OnClick(check);ok(not NS.Recommended.queued and NS.db.settings.autoRoute==false)
    ok(NS.model.route.manual and not NS.model.route.routeStatus)
    NS.Input.ShowSettings();NS.Input.autoRouteButton.scripts.OnClick();ok(check:GetChecked() and NS.db.settings.autoRoute)
    SlashCmdList.TRAILCANVAS('routing manual');ok(not check:GetChecked());NS.ClearRoute();Settings=old
end)
test('walking far along a calculated route no longer rejects the answer at twenty yards',function()
    planFixture();Mock.player=point(700,-200);NS.SetDestination(point(300,-800),1,1446);ok(NS.Recommended.Request())
    Mock.player=point(600,-500);planRequests[1].callback(walkingAnswer());ok(NS.model.route.planner=='SPF')
    NS.ClearRoute();Mock.player=point(700,-200)
end)
test('moving away restarts from the current location at most twice without overwriting edits',function()
    planFixture();NS.SetDestination(point(300,-800),1,1446);ok(NS.Recommended.Request())
    Mock.player=point(1000,-1000);planRequests[1].callback(walkingAnswer());ok(NS.Recommended.queued)
    NS.Recommended.Update();ok(#planRequests==2);planRequests[2].callback(walkingAnswer());NS.Recommended.Update()
    ok(#planRequests==3);planRequests[3].callback(walkingAnswer());ok(not NS.Recommended.queued)
    NS.ClearRoute();Mock.player=point(700,-200);NS.EmbeddedRouting.API=oldSPF
end)
test('long detailed routes preserve over 512 points and uncalculated routes never masquerade as terrain paths',function()
    local points={};for i=1,700 do points[i]={map=1,x=700-i,y=-200-i} end
    local converted=assert(NS.Recommended.Convert({backend='embedded',instance=1,worldPoints=points},1));ok(#converted==700)
    NS.Options.SetAuto(true);NS.SetDestination(point(300,-800),1,1446);NS.WorldMap.Draw()
    for _,line in ipairs(NS.WorldMap.lines) do ok(not line.shown) end
    NS.Recommended.Fail('unreachable');Mock.Step(NS);ok(not NS.follow and not NS.Guide.frame:IsShown())
    ok(NS.WorldMap.goalETA:GetText()=='도보 경로 없음')
    NS.Options.SetAuto(false);Mock.Step(NS);ok(NS.follow and NS.WorldMap.lines[1].shown)
    NS.ClearRoute();ok(#NS.errors==0)
end)
test('right click replans from current position to the same goal and cancels older work',function()
    planFixture();Mock.player=point(700,-200);NS.SetDestination(point(300,-800),1,1446)
    NS.model.route.goalLabel='동일 목적지';NS.model.route.origin='TomTom/way'
    NS.ArrowControls.dragged=false;NS.ArrowControls.Click(nil,'RightButton');local previous=planRequests[1]
    Mock.player=point(600,-400);NS.ArrowControls.Click(nil,'RightButton');ok(previous.cancelled and #planRequests==2)
    near(planRequests[2].to.x,.8);near(planRequests[2].to.y,.7);ok(planRequests[2].from=='player')
    previous.callback(walkingAnswer());ok(NS.model.route.goalLabel=='동일 목적지' and NS.Recommended.pending)
    NS.ClearRoute();Mock.player=point(700,-200);NS.EmbeddedRouting.API=oldSPF;ok(not NS.ArrowControls.menu)
end)

test('world and minimap hide passed segments without modifying the route or adding progress obligations',function()
    NS.ClearRoute();NS.db.settings.autoRoute=false;Mock.player=point(100,50)
    assert(NS.model:Load({schema=1,instance=1,mapID=1446,manual=true,points={point(0,0),point(100,0),point(100,100),point(200,100)}}))
    NS.guiding=true;NS.RouteChanged(nil);Mock.Step(NS);NS.WorldMap.Draw()
    ok(NS.WorldMap.visibleStart==2 and #NS.model.route.points==4)
    local count=0;for _,l in ipairs(NS.WorldMap.lines) do if l.shown then count=count+1 end end;ok(count==2)
    near(NS.Minimap.lines[1].start[3],0);near(NS.Minimap.lines[1].start[4],0)
    local hidden=NS.Coordinates.CanvasPoint(point(50,0),1,NS.WorldMap.layer)
    local _,distance=NS.WorldMap.Nearest(hidden);ok(distance>14)
    hidden=NS.Coordinates.CanvasPoint(point(100,0),1,NS.WorldMap.layer);ok(not NS.WorldMap.NearestNode(hidden,12))
    Mock.player=point(50,0);Mock.Step(NS);NS.WorldMap.Draw();ok(NS.WorldMap.visibleStart==1)
    near(NS.model.route.points[1].x,0);near(NS.model.route.points[2].x,100)
    Mock.player=point(100,50);Mock.Step(NS)
    ok(NS.model:BeginDrag(3,point(100,100)));NS.WorldMap.Draw();ok(NS.WorldMap.visibleStart==1)
    NS.model:FinishDrag(false);NS.RouteChanged(nil)
    Mock.player=point(200,100);Mock.Step(NS);NS.WorldMap.Draw()
    for _,l in ipairs(NS.WorldMap.lines) do ok(not l.shown) end
    for _,l in ipairs(NS.Minimap.lines) do ok(not l.shown) end
    ok(not NS.WorldMap.projectionMissing and #NS.model.route.points==4)
    NS.ClearRoute()
end)

test('corpse event waits for the ghost graveyard position, plans there and restores the previous route on resurrection',function()
    planFixture();TomTom=eventTomTom();NS.QuestieBridge.Register();NS.db.settings.corpse=true;NS.db.settings.autoRoute=true
    Mock.player=point(700,-200);Mock.dead=false;Mock.ghost=false
    NS.SetDestination(point(300,-800),1,1446);NS.Recommended.Cancel();NS.model.route.manual=true
    local old=G.Copy(NS.model.route);Mock.dead=true
    local uid=TomTom:AddWaypoint(1446,.4,.4,{corpse=true,title='My Corpse'})
    NS.QuestieBridge.Update();ok(NS.model.route.origin~='TomTom/corpse' and TomTom:IsValidWaypoint(uid))
    Mock.ghost=true;Mock.player=point(600,-400);NS.QuestieBridge.Update();ok(TomTom:IsValidWaypoint(uid))
    Mock.player=point(400,-200);NS.QuestieBridge.Update();NS.Recommended.Update()
    ok(NS.model.route.origin=='TomTom/corpse' and NS.model.route.goalLabel=='내 시체' and NS.db.corpseResume)
    near(NS.model.route.points[1].x,400);ok(#planRequests==1 and not TomTom:IsValidWaypoint(uid))
    Mock.dead=false;Mock.ghost=false;NS.QuestieBridge.Update()
    ok(planRequests[1].cancelled and NS.db.corpseResume==nil and NS.model.route.manual and NS.guiding)
    near(NS.model.route.points[2].x,old.points[2].x);near(NS.model.route.points[2].y,old.points[2].y)
    planRequests[1].callback(walkingAnswer());near(NS.model.route.points[2].x,300)
    NS.ClearRoute()
end)

test('corpse option and alive state leave TomTom markers alone, while combat defers a valid ghost marker',function()
    TomTom=eventTomTom();NS.QuestieBridge.Register();Mock.player=point(700,-200);Mock.dead=false;Mock.ghost=false
    local alive=TomTom:AddWaypoint(1446,.4,.4,{corpse=true,title='alive'});NS.QuestieBridge.Update();ok(TomTom:IsValidWaypoint(alive) and not NS.model.route)
    NS.db.settings.corpse=false;Mock.dead=true;Mock.ghost=true
    local disabled=TomTom:AddWaypoint(1446,.5,.5,{corpse=true,title='disabled'});NS.QuestieBridge.Update();ok(TomTom:IsValidWaypoint(disabled) and not NS.model.route)
    NS.db.settings.corpse=true;Mock.combat=true
    local uid=TomTom:AddWaypoint(1446,.6,.6,{corpse=true,title='deferred'});NS.QuestieBridge.Update();ok(TomTom:IsValidWaypoint(uid) and NS.QuestieBridge.pending)
    Mock.combat=false;NS.QuestieBridge.Update();ok(NS.model.route.origin=='TomTom/corpse' and not TomTom:IsValidWaypoint(uid))
    Mock.dead=false;Mock.ghost=false;NS.QuestieBridge.Update();ok(not NS.model.route and not NS.db.corpseResume)
end)

test('resurrection preserves a manually selected new goal and persisted corpse recovery restores a paused route',function()
    NS.db.settings.autoRoute=false;Mock.dead=true;Mock.ghost=true
    TomTom:AddWaypoint(1446,.3,.3,{corpse=true,title='return'});NS.QuestieBridge.Update()
    NS.SetDestination(point(250,-650),1,1446);Mock.dead=false;Mock.ghost=false;NS.QuestieBridge.Update()
    near(NS.model.route.points[2].x,250);ok(not NS.db.corpseResume)
    NS.guiding=false;NS.Persist();Mock.dead=true;Mock.ghost=true
    TomTom:AddWaypoint(1446,.45,.35,{corpse=true,title='reload'});NS.QuestieBridge.Update()
    local resume=G.Copy(NS.db.corpseResume);ok(resume and not resume.guiding)
    -- The recovery snapshot is ordinary SavedVariables data, not only an ephemeral bridge field.
    NS.db.corpseResume=G.Copy(resume);Mock.dead=false;Mock.ghost=false;NS.QuestieBridge.Update()
    near(NS.model.route.points[2].x,250);ok(not NS.guiding and not NS.db.corpseResume)
    NS.ClearRoute();NS.EmbeddedRouting.API=oldSPF;TomTom=originalTomTom;NS.QuestieBridge.Register();Mock.player=point(700,-200)
end)

test('restoring a route interrupted during calculation queues a fresh job rather than leaving it pending forever',function()
    Mock.dead=false;Mock.ghost=false;NS.db.settings.autoRoute=true
    NS.SetDestination(point(300,-800),1,1446);NS.model.route.origin='TomTom/corpse'
    NS.db.corpseResume={guiding=true,route={schema=1,instance=1,mapID=1446,routeStatus='pending',points={point(700,-200),point(250,-650)}}}
    NS.QuestieBridge.RestoreAfterCorpse();ok(NS.Recommended.queued and NS.model.route.routeStatus=='pending')
    near(NS.model.route.points[2].x,250);NS.ClearRoute();NS.db.settings.autoRoute=false
end)

local corpseModule=addonPath and loadfile(addonPath..'/TomTom/modules/corpse.lua')
if os.getenv('WOW_REQUIRE_INTEGRATION')=='1' then assert(corpseModule,'installed TomTom corpse.lua required') end
if corpseModule then
test('installed TomTom corpse module supplies its real marker and relinquishes it safely after revival',function()
    local oldInstance,oldDeath=IsInInstance,C_DeathInfo
    IsInInstance=function() return false end
    C_DeathInfo={GetCorpseMapPosition=function() return CreateVector2D(.2,.3) end}
    TomTom=eventTomTom();TomTom.L=setmetatable({},{__index=function(_,k) return k end})
    local mod;TomTom.private={AddModule=function(m) mod=m end,AddSettingsSection=function() end}
    corpseModule('TomTom',TomTom);mod:OnInitialize()
    local poll=Mock.frames[#Mock.frames]
    NS.QuestieBridge.Register();NS.db.settings.corpse=true;NS.db.settings.autoRoute=false
    Mock.player=point(700,-200);Mock.dead=true;Mock.ghost=false
    mod:PLAYER_DEAD();poll.scripts.OnUpdate(poll,.6)
    local pending=NS.QuestieBridge.pending;ok(pending and pending.uid.corpse==true)
    NS.QuestieBridge.Update();ok(not NS.model.route)
    Mock.ghost=true;Mock.player=point(400,-200);NS.QuestieBridge.Update()
    ok(NS.model.route.origin=='TomTom/corpse' and not TomTom:IsValidWaypoint(pending.uid))
    near(NS.model.route.points[1].x,400);near(NS.model.route.points[2].x,700)
    Mock.dead=false;Mock.ghost=false;mod:PLAYER_UNGHOST();NS.QuestieBridge.Update();ok(not NS.model.route)
    IsInInstance,C_DeathInfo=oldInstance,oldDeath
    TomTom=originalTomTom;NS.QuestieBridge.Register();Mock.player=point(700,-200)
end)
else print('SKIP: installed TomTom corpse module integration; set WOW_ADDONS_PATH to enable') end

test('failed map goal distinguishes endpoint refusal, missing terrain and real engine exceptions',function()
    NS.db.settings.autoRoute=true;Mock.player=point(700,-200)
    NS.SetDestination(point(300,-800),1,1446);NS.Recommended.Cancel()
    for _,c in ipairs({{'offmesh','끝점 지형 확인 불가'},{'nodata','지형 자료 없음'},{'error','경로 계산 오류'},{'unreachable','도보 경로 없음'}}) do
        NS.Recommended.Fail(c[1]);NS.WorldMap.Draw()
        ok(NS.model.route.failureReason==c[1] and NS.WorldMap.goalETA.text==c[2])
        for _,line in ipairs(NS.WorldMap.lines) do ok(not line.shown) end
    end
    local d=NS.Diagnostics();ok(d.route.failureReason=='unreachable')
    NS.ClearRoute();NS.db.settings.autoRoute=false
end)

test('corpse markers survive missing ghost position and map conversion, then import exactly once',function()
    NS.ClearRoute();TomTom=eventTomTom();NS.QuestieBridge.Register();NS.db.settings.corpse=true;NS.db.settings.autoRoute=false
    Mock.dead=true;Mock.ghost=true;Mock.player=point(400,-200)
    local uid=TomTom:AddWaypoint(1446,.2,.3,{corpse=true,title='loading corpse'})
    local player,convert=NS.Coordinates.Player,NS.Coordinates.FromMap
    NS.Coordinates.Player=function() return nil end;NS.QuestieBridge.Update();ok(NS.QuestieBridge.pending and TomTom:IsValidWaypoint(uid))
    NS.Coordinates.Player=player;NS.Coordinates.FromMap=function() return nil end
    NS.QuestieBridge.Update();ok(NS.QuestieBridge.pending and not NS.model.route)
    NS.Coordinates.FromMap=convert;local accepted=NS.QuestieBridge.accepted
    NS.QuestieBridge.Update();NS.QuestieBridge.Update();ok(NS.QuestieBridge.accepted==accepted+1 and not NS.QuestieBridge.pending)
    ok(NS.model.route.origin=='TomTom/corpse' and not TomTom:IsValidWaypoint(uid))
    Mock.dead=false;Mock.ghost=false;NS.QuestieBridge.Update();NS.ClearRoute()
end)

test('waiting corpse import is invalidated by removal, revival, settings, a new user goal and explicit deletion',function()
    local function pending(title)
        Mock.dead=true;Mock.ghost=false;NS.db.settings.corpse=true
        local uid=TomTom:AddWaypoint(1446,.2,.3,{corpse=true,title=title});NS.QuestieBridge.Update();ok(NS.QuestieBridge.pending);return uid
    end
    local uid=pending('removed');TomTom:RemoveWaypoint(uid);ok(not NS.QuestieBridge.pending)
    pending('revived');Mock.dead=false;NS.QuestieBridge.Update();ok(not NS.QuestieBridge.pending)
    pending('disabled');NS.db.settings.corpse=false;NS.QuestieBridge.Update();ok(not NS.QuestieBridge.pending)
    pending('new goal');NS.SetDestination(point(250,-650),1,1446);ok(not NS.QuestieBridge.pending)
    Mock.ghost=true;NS.QuestieBridge.Update();near(NS.model.route.points[2].x,250)
    pending('deleted');NS.ClearRoute();Mock.ghost=true;NS.QuestieBridge.Update();ok(not NS.model.route and not NS.QuestieBridge.pending)
    Mock.dead=false;Mock.ghost=false;NS.db.settings.corpse=true;TomTom=originalTomTom;NS.QuestieBridge.Register();Mock.player=point(700,-200)
end)

test('8192 point capacity accepts complete geometry and rejects 8193 without truncation',function()
    local points,world={},{}
    for i=1,8192 do points[i]=point(i,-i);world[i]={map=1,x=i,y=-i} end
    local route={schema=1,instance=1,mapID=1446,points=points,manual=true}
    ok(M.Valid(route));local converted=assert(NS.Recommended.Convert({backend='embedded',instance=1,worldPoints=world},1));ok(#converted==8192)
    world[8193]={map=1,x=8193,y=-8193};ok(not NS.Recommended.Convert({backend='embedded',instance=1,worldPoints=world},1))
    points[8193]=point(8193,-8193);ok(not M.Valid(route));points[8193]=nil
    NS.ClearRoute();assert(NS.model:Load(route));NS.guiding=false;NS.RouteChanged(nil);NS.WorldMap.Draw()
    ok(#NS.WorldMap.projected==8192 and NS.WorldMap.nodes[8192].shown)
    NS.ClearRoute();NS.WorldMap.Draw();for _,l in ipairs(NS.WorldMap.lines) do ok(not l.shown) end
end)

test('world and minimap neither draw nor select native jump gaps',function()
    NS.Recommended.Cancel();Mock.player=point(700,-200);Mock.instance=1
    ok(NS.model:Load({schema=1,instance=1,mapID=1446,manual=true,points={{x=700,y=-200,jump=1},point(700,-190),point(700,-180)}}))
    NS.guiding=false;NS.follow=nil;NS.WorldMap.Draw()
    local shown=0;for _,line in ipairs(NS.WorldMap.lines)do if line:IsShown()then shown=shown+1 end end;ok(shown==1)
    local a,b=NS.WorldMap.projected[1],NS.WorldMap.projected[2];ok(a and b)
    local segment=NS.WorldMap.Nearest(G.Lerp(a,b,.5));ok(segment==2)
    NS.db.settings.minimap=true;NS.Minimap.Draw(Mock.player,1,nil)
    shown=0;for _,line in ipairs(NS.Minimap.lines)do if line:IsShown()then shown=shown+1 end end;ok(shown==1)
    local f=G.Follow(NS.model.route.points,Mock.player,1,10,22,35);ok(NS.ETA.Text(f)=='예상 시간: 확인 중')
    NS.ClearRoute()
end)
test('saved original route retains provenance, requested goal and native point metadata',function()
    ok(NS.model:Load({schema=1,instance=1,mapID=1446,manual=false,planner='SPF',routingMethod='original-fallback',routingCost=123.5,fallbackReason='searchlimit',clearanceVerified=false,requestedGoal=point(300,-800),points={{x=700,y=-200,z=4,jump=1,depth=2},{x=650,y=-200,z=8}}}))
    NS.Persist();NS.model.route=nil;NS.Init()
    local route=NS.model.route;ok(route and route.routingMethod=='original-fallback' and route.routingCost==123.5 and route.clearanceVerified==false)
    ok(route.requestedGoal.x==300 and route.points[1].jump==1 and route.points[1].z==4 and route.points[1].depth==2)
    NS.ClearRoute()
end)
print(string.format('RESULT: %d tests passed; geometry fuzz cases: 1500; runtime errors: %d',passed,#NS.errors))



