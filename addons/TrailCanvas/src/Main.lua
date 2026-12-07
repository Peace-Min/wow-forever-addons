local addonName,NS=...
_G.TrailCanvas=NS
local C,G=NS.Coordinates,NS.Geometry
NS.version="0.1.0-beta.21"
NS.model=NS.RouteModel.New();NS.segment=1;NS.guiding=false
local frame=CreateFrame("Frame")
local elapsed=0
function NS.Print(text)
    local message="|cffffcc66TrailCanvas:|r "..tostring(text)
    if DEFAULT_CHAT_FRAME then DEFAULT_CHAT_FRAME:AddMessage(message) else print(message) end
end
function NS.Error(where,err)
    NS.errors=NS.errors or {}
    local entry={at=C.Try(time),where=where,message=tostring(err)}
    if #NS.errors==0 then NS.Print("오류 기록됨: "..where.." (/tc debug)") end
    NS.errors[#NS.errors+1]=entry;if #NS.errors>40 then table.remove(NS.errors,1) end
    if NS.db then NS.db.errors=G.Copy(NS.errors) end
end
local function guarded(where,fn,...)
    local ok,err=pcall(fn,...);if not ok then NS.Error(where,err) end
end
function NS.Persist()
    if not NS.db then return end
    NS.db.route=G.Copy(NS.model.route);NS.db.guiding=NS.guiding;NS.db.segment=NS.segment;NS.db.version=NS.version
end
function NS.RouteChanged(reason,keepGuidance)
    if NS.model.route and NS.model.route.manual then NS.model.route.routeStatus=nil end
    if not NS.model.route then NS.guiding=false;NS.Navigation.Release();NS.follow=nil
    else
        local p,instance=C.Player()
        local i=p and instance==NS.model.route.instance and G.Nearest(NS.model.route.points,p)
        NS.segment=i or 1
        if not keepGuidance then NS.Navigation.Release() end
        if NS.guiding then NS.Navigation.Acquire() end
    end
    NS.follow=nil;NS.Persist()
    if reason then NS.lastAction=reason end
    if NS.WorldMap.layer then NS.WorldMap.Draw() end
end
function NS.SetDestination(point,instance,mapID)
    local player,world=C.Player()
    if not player then NS.Print("캐릭터의 현재 위치를 읽을 수 없습니다.");return false end
    if instance~=world then NS.Print("현재 버전은 같은 대륙 안의 수동 경로를 지원합니다.");return false end
    NS.QuestieBridge.pending=nil
    NS.Recommended.Cancel()
    local ok,reason=NS.model:SetDestination(player,point,instance,mapID)
    if not ok then NS.Print(reason);return false end
    NS.Navigation.Release();NS.segment=1;NS.guiding=true;NS.follow=nil;NS.Navigation.Acquire();NS.Persist()
    NS.lastAction="현재 위치에서 도착지까지 직선 생성";NS.Recommended.Queue();return true
end
function NS.Undo() NS.Recommended.Cancel();if NS.model:Undo() then
    if NS.model.route and NS.model.route.routeStatus then NS.model.route.routeStatus=nil;NS.model.route.manual=true end
    NS.RouteChanged("되돌리기") end end
function NS.Redo() NS.Recommended.Cancel();if NS.model:Redo() then NS.RouteChanged("다시 실행") end end
function NS.ClearRoute()
    NS.QuestieBridge.pending=nil
    NS.Recommended.Cancel()
    if NS.model:Clear() then NS.guiding=false;NS.TomTomArrow.Release();NS.RouteChanged("경로 지움") end
end
function NS.ToggleGuidance()
    if not NS.model.route then NS.Print("먼저 지도에서 목적지를 지정하세요.");return end
    if C.Try(InCombatLockdown) then NS.Print("전투가 끝난 뒤 안내를 변경하세요.");return end
    NS.guiding=not NS.guiding
    if NS.guiding then NS.Navigation.Release();NS.Navigation.Acquire() else NS.Navigation.Release();NS.TomTomArrow.Release() end
    NS.Persist()
end
function NS.SaveRoute(name)
    if not NS.model.route then NS.Print("저장할 경로가 없습니다.");return false end
    name=type(name)=="string" and name:match("^%s*(.-)%s*$") or ""
    if name=="" then name=C.Try(date,"%Y%m%d-%H%M%S") or tostring(C.Try(time) or 0) end
    if #name>90 then NS.Print("경로 이름이 너무 깁니다.");return false end
    local saved=NS.db.saved
    if not saved[name] then
        local count=0;for _ in pairs(saved) do count=count+1 end
        if count>=30 then NS.Print("저장 경로는 30개까지 지원합니다.");return false end
    end
    saved[name]=G.Copy(NS.model.route);NS.Print("경로 저장: "..name);return true
end
function NS.LoadRoute(name)
    local route=NS.db.saved[name]
    if not route then NS.Print("저장된 이름을 찾을 수 없습니다. /tc list");return false end
    local player,instance=C.Player()
    if not player or instance~=route.instance then NS.Print("저장한 경로와 같은 대륙에서 불러오세요.");return false end
    if NS.model:Load(route) then NS.guiding=true;NS.RouteChanged("경로 불러옴");return true end
end
function NS.Diagnostics()
    local p,instance=C.Player()
    local d={version=NS.version,at=C.Try(time),build={C.Try(GetBuildInfo)},player=p,instance=instance,
        mapID=C.Try(C_Map and C_Map.GetBestMapForUnit,"player"),route=G.Copy(NS.model.route),segment=NS.segment,
        guiding=NS.guiding,native=NS.Navigation.State(),errors=G.Copy(NS.errors or {}),
        guide={mode=NS.db.settings.guide,tomtomAvailable=NS.TomTomArrow.Available(),tomtomOwned=NS.TomTomArrow.owned,reason=NS.TomTomArrow.reason},
        openMap={present=OpenMapAPI~=nil,stitched=C.IsStitched(),viewKind=C.viewKind,projectionMissing=NS.WorldMap.projectionMissing},questie=NS.QuestieBridge.State(),
        recommended={pending=NS.Recommended.pending,queued=NS.Recommended.queued~=nil,automatic=NS.db.settings.autoRoute~=false,reason=NS.Recommended.reason,lastError=NS.Recommended.lastError,backend="embedded",engineVersion="SPF-"..NS.EmbeddedRouting.version,available=NS.EmbeddedRouting.Available()},
        routingRequest=G.Copy(NS.EmbeddedRouting.lastRequest),routingFailures=G.Copy(NS.db.routingFailures),
        follow=G.Copy(NS.follow),lastAction=NS.lastAction}
    NS.db.diagnostics=d;return d
end
function NS.Init()
    local db=type(TrailCanvasDB)=="table" and TrailCanvasDB or {}
    TrailCanvasDB=db;NS.db=db
    db.settings=type(db.settings)=="table" and db.settings or {}
    if db.settings.native==nil then db.settings.native=true end
    if db.settings.minimap==nil then db.settings.minimap=true end
    if db.settings.questie==nil then db.settings.questie=true end
    if db.settings.way==nil then db.settings.way=true end
    if db.settings.corpse==nil then db.settings.corpse=true end
    if db.settings.autoRoute==nil then db.settings.autoRoute=true end
    if db.settings.guide~="auto" and db.settings.guide~="compact" and db.settings.guide~="card" then db.settings.guide="auto" end
    db.saved=type(db.saved)=="table" and db.saved or {}
    NS.errors={};db.errors={}
    if NS.RouteModel.Valid(db.route) then NS.model.route=G.Copy(db.route);NS.guiding=db.guiding~=false end
    NS.segment=G.Finite(db.segment) and math.max(1,math.floor(db.segment)) or 1
    NS.Input.Init();NS.ready=true;NS.WorldMap.Attach();NS.Input.Refresh();NS.Guide.Init();NS.Minimap.Init()
    NS.QuestieBridge.Register()
    NS.Options.Register()
    NS.EmbeddedRouting.Initialize()
    NS.Print(NS.version.." 적용됨 · 설정 /tc settings · 업데이트 적용 /reload")
end
function NS.Reload()
    if C.Try(InCombatLockdown) then NS.Print("전투가 끝난 뒤 /reload로 업데이트를 적용하세요.");return false end
    local reload=ReloadUI or (C_UI and C_UI.Reload)
    if type(reload)~="function" then NS.Print("채팅창에 /reload를 입력하세요.");return false end
    NS.Persist();reload();return true
end
function NS.Update(delta)
    if not NS.ready then return end
    local now=GetTime()
    guarded("내장 도보 지형",NS.EmbeddedRouting.Update,now)
    guarded("퀘스티 목적지 연동",NS.QuestieBridge.Update)
    guarded("기본 도로 경로",NS.Recommended.Update)
    guarded("지도",NS.WorldMap.Update,now)
    elapsed=elapsed+delta;if elapsed<0.1 then return end;elapsed=0
    if not NS.Options.registered then guarded("애드온 설정 등록",NS.Options.Register) end
    if NS.Navigation.pendingRelease and not C.Try(InCombatLockdown) then NS.Navigation.Release() end
    local player,instance=C.Player()
    local route=NS.model.route
    local previousFollow=NS.follow
    NS.follow=nil
    if route and not route.routeStatus and NS.guiding and player and instance==route.instance and not NS.model.transaction then
        local follow=G.Follow(route.points,player,NS.segment,10,22,35,previousFollow)
        NS.follow=follow;NS.segment=follow.segment
        if follow.arrived then
            NS.guiding=false;NS.Navigation.Release();NS.Print("목적지에 도착했습니다.");NS.Persist()
        elseif NS.TomTomArrow.Wanted() then NS.Navigation.Release()
        else guarded("월드 표식",NS.Navigation.Publish,follow.point,route.instance,C.Try(C_Map.GetBestMapForUnit,"player"),now) end
    end
    guarded("미니맵",NS.Minimap.Draw,player,instance,NS.follow and NS.follow.point)
    guarded("안내창",NS.Guide.Draw,player,NS.follow)
    if NS.db then NS.db.segment=NS.segment end
end
frame:SetScript("OnEvent",function(_,event,name)
    if event=="ADDON_LOADED" and name==addonName then guarded("초기화",NS.Init)
    elseif event=="PLAYER_LOGOUT" and NS.ready then
        if NS.model.transaction then
            NS.model:FinishDrag(false)
            if NS.WorldMap.drag then NS.guiding=NS.WorldMap.drag.wasGuiding;NS.WorldMap.drag=nil end
        end
        NS.TomTomArrow.Release();NS.Navigation.Release()
        NS.Persist();NS.Diagnostics()
    elseif event=="PLAYER_REGEN_ENABLED" and NS.ready and NS.Navigation.pendingRelease then NS.Navigation.Release() end
end)
for _,event in ipairs({"ADDON_LOADED","PLAYER_LOGOUT","PLAYER_REGEN_ENABLED"}) do frame:RegisterEvent(event) end
frame:SetScript("OnUpdate",function(_,delta) guarded("주기 갱신",NS.Update,delta) end)
NS.frame=frame
SLASH_TRAILCANVAS1="/tc"
SLASH_TRAILCANVAS2="/trailcanvas"
SlashCmdList.TRAILCANVAS=function(msg)
    if not NS.ready then return end
    local cmd,arg=(msg or ""):match("^(%S*)%s*(.-)%s*$");cmd=cmd:lower()
    if cmd=="reload" then NS.Reload()
    elseif cmd=="recommend" then NS.Recommended.Request()
    elseif cmd=="routing" then
        if arg~="auto" and arg~="manual" then NS.Print("/tc routing auto 또는 /tc routing manual");return end
        NS.Options.SetAuto(arg=="auto");NS.Print(arg=="auto" and "새 목적지: 도로 우선 자동 계산" or "새 목적지: 수동 직선")
    elseif cmd=="menu" or cmd=="recalculate" then NS.ArrowControls.Recalculate()
    elseif cmd=="settings" or cmd=="keys" then NS.Input.ShowSettings()
    elseif cmd=="clear" then NS.ClearRoute()
    elseif cmd=="undo" then NS.Undo()
    elseif cmd=="redo" then NS.Redo()
    elseif cmd=="pause" then if NS.guiding then NS.ToggleGuidance() end
    elseif cmd=="resume" then if not NS.guiding then NS.ToggleGuidance() end
    elseif cmd=="save" then NS.SaveRoute(arg)
    elseif cmd=="load" then NS.LoadRoute(arg)
    elseif cmd=="list" then for name in pairs(NS.db.saved) do NS.Print(name) end
    elseif cmd=="native" then
        NS.db.settings.native=arg~="off"
        if not NS.db.settings.native then NS.Navigation.Release() end
        NS.Print(NS.db.settings.native and "월드 표식 켬" or "월드 표식 끔")
    elseif cmd=="minimap" then NS.db.settings.minimap=arg~="off"
    elseif cmd=="questie" then
        NS.db.settings.questie=arg~="off";NS.QuestieBridge.pending=nil
        NS.Print(NS.db.settings.questie and "퀘스티 좌표 연동 켬 · Questie의 TomTom 목표 설정 단축키로 클릭하세요" or "퀘스티 좌표 연동 끔")
    elseif cmd=="way" then
        NS.db.settings.way=arg~="off";NS.QuestieBridge.pending=nil
        NS.Print(NS.db.settings.way and "/way 좌표 연동 켬" or "/way 좌표 연동 끔")
    elseif cmd=="guide" then
        if arg=="auto" or arg=="compact" or arg=="card" then NS.db.settings.guide=arg;NS.TomTomArrow.Release()
        else NS.Print("/tc guide auto (TomTom 우선) | compact (간단 화살표) | card (상세 카드)") end
    elseif cmd=="status" or cmd=="debug" then
        local d=NS.Diagnostics();NS.Print(NS.version.." · 점 "..tostring(d.route and #d.route.points or 0).."개 · "..(d.guiding and "안내 중" or "정지"))
        NS.Print(d.guide.tomtomOwned and (d.guide.reason or "TomTom 안내 중") or d.native.reason or "월드 표식 대기")
        NS.Print("Questie 연결: "..(d.questie.reason or "대기"))
        if d.recommended.reason then NS.Print(d.recommended.reason) end
        if cmd=="debug" then NS.Print("진단을 저장했습니다. /reload 후 로컬 기록에서 확인할 수 있습니다.") end
    elseif cmd=="help" then
        NS.Print("지도 "..NS.Input.Hint()..": 목적지 · 선 드래그: 편집 · 중간점 우클릭: 삭제")
        NS.Print("/tc settings | undo | redo | clear | pause | resume | save 이름 | load 이름 | list | debug")
    else
        if not WorldMapFrame and C_AddOns and C_AddOns.LoadAddOn then C.Try(C_AddOns.LoadAddOn,"Blizzard_WorldMap") end
        if WorldMapFrame then
            if not WorldMapFrame:IsShown() then if ToggleWorldMap then C.Try(ToggleWorldMap) else WorldMapFrame:Show() end end
            NS.WorldMap.Attach()
        end
        NS.Print("현재 위치에서 도착지까지 직선: 지도 "..NS.Input.Hint()..". 선을 잡아 끌어 편집하세요.")
    end
end


