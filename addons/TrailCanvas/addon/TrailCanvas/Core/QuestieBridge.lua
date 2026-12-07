local _,NS=...
local C,G=NS.Coordinates,NS.Geometry
local B={accepted=0,registered=false};NS.QuestieBridge=B
local function source(uid)
    if type(uid)~="table" then return nil end
    if uid.corpse==true then return "TomTom/corpse" end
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
        ((origin=="Questie" and NS.db.settings.questie~=false) or (origin=="TomTom/way" and NS.db.settings.way~=false)
        or (origin=="TomTom/corpse" and NS.db.settings.corpse~=false and C.Try(UnitIsDeadOrGhost,"player")==true))
end
function B.Added(_,uid)
    if not eligible(uid) then return end
    -- Defer until AddWaypoint returns. Questie then holds its UID, and a profile
    -- reload's final WaypointsReloaded event can discard its replayed additions.
    B.pending={uid=uid,api=B.api,mapID=uid[1],x=uid[2],y=uid[3],title=source(uid)=="TomTom/corpse" and "내 시체" or type(uid.title)=="string" and uid.title or "퀘스트 목적지"}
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
    if origin=="TomTom/corpse" and C.Try(UnitIsGhost,"player")~=true then return false end
    if C.Try(B.api.IsValidWaypoint,B.api,event.uid)~=true then return false end
    if not G.Finite(event.mapID) or not G.Finite(event.x) or not G.Finite(event.y) or event.x<0 or event.x>1 or event.y<0 or event.y>1 then return reject("유효한 목적지 좌표가 없음") end
    if C.Try(InCombatLockdown) then return reject("전투 종료 후 다시 클릭하세요") end
    if NS.model.transaction or NS.WorldMap.drag then return reject("현재 선 편집을 끝낸 뒤 다시 클릭하세요") end
    local point,instance=C.FromMap(event.mapID,event.x,event.y)
    local player,world=C.Player()
    if not point or not player then return reject("현재 위치 또는 목적지 좌표 확인 불가") end
    if instance~=world then return reject("같은 대륙의 목적지만 지원") end
    local route=NS.model.route
    local same=route and route.origin==origin and route.goalLabel==event.title and route.instance==instance and G.Distance(route.requestedGoal or route.points[#route.points],point)<1
    if same then
        -- Repeated selection must not erase the user's hand-edited bends.
        route.mapID=event.mapID
        NS.guiding=true;NS.RouteChanged(nil);B.reason="같은 목적지 · 편집 경로 유지"
    else
        local resume=origin=="TomTom/corpse" and (not route or route.origin~="TomTom/corpse") and {route=G.Copy(route),guiding=NS.guiding} or nil
        if not NS.SetDestination(point,instance,event.mapID) then return reject("목적지를 지정할 수 없음") end
        if resume then NS.db.corpseResume=resume end
        NS.model.route.origin=origin;NS.model.route.goalLabel=origin=="TomTom/corpse" and "내 시체" or event.title
        B.reason=(origin=="TomTom/corpse" and "시체 복귀" or origin=="Questie" and "퀘스티" or "/way").." 목적지 지정"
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
function B.RestoreAfterCorpse()
    local resume=NS.db and NS.db.corpseResume
    if not resume then return end
    local dead=C.Try(UnitIsDeadOrGhost,"player")
    if NS.db.settings.corpse~=false and dead~=false then return end
    if C.Try(InCombatLockdown) or NS.model.transaction then return end
    NS.db.corpseResume=nil
    local route=NS.model.route
    -- A new user-selected goal (or explicit deletion) wins over the saved return route.
    if route and route.origin=="TomTom/corpse" then
        NS.Recommended.Cancel();NS.TomTomArrow.Release()
        if NS.RouteModel.Valid(resume.route) then NS.model:Load(resume.route) else NS.model:Clear() end
        NS.guiding=resume.guiding and NS.model.route~=nil or false
        NS.RouteChanged("시체 안내 종료 · 이전 경로 복원")
        if NS.model.route and NS.model.route.routeStatus=="pending" then
            if NS.db.settings.autoRoute~=false then NS.Recommended.Queue()
            else NS.model.route.routeStatus=nil;NS.model.route.manual=true end
        end
    end
    NS.Persist()
end
function B.Update()
    B.RestoreAfterCorpse()
    if not B.registered or B.api~=TomTom then B.Register() end
    if not B.pending then return end
    if source(B.pending.uid)=="TomTom/corpse" and eligible(B.pending.uid) then
        if C.Try(UnitIsGhost,"player")~=true or C.Try(InCombatLockdown) or NS.model.transaction or NS.WorldMap.drag then return end
        local p,world=C.Player()
        local goal,instance=C.FromMap(B.pending.mapID,B.pending.x,B.pending.y)
        if not p or not goal then B.reason="유령 위치·시체 좌표 로딩 대기";return end
        -- Ghost state can precede the graveyard position update by a frame.
        if p and goal and world==instance and G.Distance(p,goal)<1 then return end
    end
    local pending=B.pending;B.pending=nil
    B.Import(pending)
end
function B.State()
    return {enabled=NS.db.settings.questie~=false,wayEnabled=NS.db.settings.way~=false,corpseEnabled=NS.db.settings.corpse~=false,registered=B.registered,pending=B.pending~=nil,accepted=B.accepted,reason=B.reason,lastTitle=B.lastTitle}
end

