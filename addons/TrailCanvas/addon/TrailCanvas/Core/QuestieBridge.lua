local _,NS=...
local C,G=NS.Coordinates,NS.Geometry
local B={accepted=0,registered=false};NS.QuestieBridge=B
local function source(uid)
    if type(uid)~="table" then return nil end
    local origin=uid.from or uid.source
    if origin=="Questie" or origin=="TomTom/way" then return origin end
end
function B.Available()
    return type(TomTom)=="table" and type(TomTom.RegisterCallback)=="function" and
        type(TomTom.UnregisterCallback)=="function" and type(TomTom.RemoveWaypoint)=="function" and type(TomTom.IsValidWaypoint)=="function"
end
local function eligible(uid)
    local origin=source(uid)
    return NS.ready and B.registered and B.api==TomTom and
        ((origin=="Questie" and NS.db.settings.questie~=false) or (origin=="TomTom/way" and NS.db.settings.way~=false))
end
function B.Added(_,uid)
    if not eligible(uid) then return end
    -- Defer until AddWaypoint returns. Questie then holds its UID, and a profile
    -- reload's final WaypointsReloaded event can discard its replayed additions.
    B.pending={uid=uid,api=B.api,mapID=uid[1],x=uid[2],y=uid[3],title=type(uid.title)=="string" and uid.title or "퀘스트 목적지"}
end
function B.Removed(_,uid)
    if B.pending and B.pending.uid==uid then B.pending=nil end
end
function B.Reloaded() B.pending=nil;B.reason="TomTom 저장 목적지 재생 무시" end
function B.Register()
    if B.registered and B.api==TomTom then return true end
    if B.api then
        for _,event in ipairs({"WaypointAdded","WaypointRemoved","WaypointsReloaded"}) do pcall(B.api.UnregisterCallback,B,event) end
    end
    B.pending=nil;B.registered=false;B.api=nil
    if not B.Available() then B.reason="TomTom 이벤트 API 대기";return false end
    B.api=TomTom
    local ok,err=pcall(function()
        B.api.RegisterCallback(B,"WaypointAdded",B.Added)
        B.api.RegisterCallback(B,"WaypointRemoved",B.Removed)
        B.api.RegisterCallback(B,"WaypointsReloaded",B.Reloaded)
    end)
    if not ok then
        for _,event in ipairs({"WaypointAdded","WaypointRemoved","WaypointsReloaded"}) do pcall(B.api.UnregisterCallback,B,event) end
        B.reason="TomTom 이벤트 등록 실패";NS.Error("퀘스티 연동 등록",err);return false
    end
    B.registered=true;B.reason="Questie 목적지 이벤트 대기";return true
end
local function reject(reason)
    B.reason=reason;NS.Print("좌표 연동 경로 생성 안 됨: "..reason);return false
end
function B.Import(event)
    if not eligible(event.uid) or event.api~=B.api then return false end
    local origin=source(event.uid)
    if C.Try(B.api.IsValidWaypoint,B.api,event.uid)~=true then return false end
    if not G.Finite(event.mapID) or not G.Finite(event.x) or not G.Finite(event.y) or event.x<0 or event.x>1 or event.y<0 or event.y>1 then return reject("유효한 목적지 좌표가 없음") end
    if C.Try(InCombatLockdown) then return reject("전투 종료 후 다시 클릭하세요") end
    if NS.model.transaction or NS.WorldMap.drag then return reject("현재 선 편집을 끝낸 뒤 다시 클릭하세요") end
    local point,instance=C.FromMap(event.mapID,event.x,event.y)
    local player,world=C.Player()
    if not point or not player then return reject("현재 위치 또는 목적지 좌표 확인 불가") end
    if instance~=world then return reject("같은 대륙의 목적지만 지원") end
    local route=NS.model.route
    local same=route and route.origin==origin and route.goalLabel==event.title and route.instance==instance and G.Distance(route.points[#route.points],point)<1
    if same then
        -- Repeated selection must not erase the user's hand-edited bends.
        route.mapID=event.mapID
        NS.guiding=true;NS.RouteChanged(nil);B.reason="같은 목적지 · 편집 경로 유지"
    else
        if not NS.SetDestination(point,instance,event.mapID) then return reject("목적지를 지정할 수 없음") end
        NS.model.route.origin=origin;NS.model.route.goalLabel=event.title;B.reason=(origin=="Questie" and "퀘스티" or "/way").." 목적지로 직선 생성"
    end
    NS.lastAction=B.reason;NS.Persist();B.accepted=B.accepted+1;B.lastTitle=event.title
    -- Only the just-consumed Questie or TomTom/way transport point is removed. This prevents
    -- persistent duplicate pins and direct-to-quest guidance resurfacing on pause.
    -- Never remove user/other-addon targets or change global TomTom preferences.
    NS.follow=G.Follow(NS.model.route.points,player,NS.segment,10,22,35)
    NS.Guide.Draw(player,NS.follow)
    local ok,err=pcall(B.api.RemoveWaypoint,B.api,event.uid)
    if not ok then NS.Error("퀘스티 목적지 정리",err);B.reason="경로 생성됨 · TomTom 전달 목적지 제거 실패" end
    NS.Print(B.reason..": "..event.title);return true
end
function B.Update()
    if not B.registered or B.api~=TomTom then B.Register() end
    if not B.pending then return end
    local pending=B.pending;B.pending=nil
    B.Import(pending)
end
function B.State()
    return {enabled=NS.db.settings.questie~=false,wayEnabled=NS.db.settings.way~=false,registered=B.registered,pending=B.pending~=nil,accepted=B.accepted,reason=B.reason,lastTitle=B.lastTitle}
end

