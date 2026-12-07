local _,NS=...
local C,G=NS.Coordinates,NS.Geometry
local P={serial=0};NS.Recommended=P
function P.Cancel()
    P.serial=P.serial+1
    if P.cancel then pcall(P.cancel) end
    P.cancel=nil;P.pending=nil;P.queued=nil
end
function P.Queue(retry)
    if not retry then P.retries=0 end
    if NS.db and (retry or NS.db.settings.autoRoute~=false) and NS.model.route then
        P.queued={route=NS.model.route,revision=NS.model.revision}
        if not NS.model.route.planner and not NS.model.route.manual then NS.model.route.routeStatus="pending" end
        P.reason="도로 우선 경로 계산 대기"
    end
end
function P.Update()
    local queued=P.queued
    if not queued then return end
    if NS.model.route~=queued.route or NS.model.revision~=queued.revision or NS.model.transaction then P.queued=nil;return end
    if C.Try(InCombatLockdown) then P.reason="전투 종료 후 도로 우선 경로 계산";return end
    P.queued=nil;P.Request()
end
function P.Fail(reason)
    P.retries=0;P.queued=nil
    if NS.model and NS.model.route and not NS.model.route.planner and not NS.model.route.manual then
        NS.model.route.routeStatus="failed";NS.model.route.failureReason=reason
    end
    local messages={searchlimit="경로 계산 한도에 도달했습니다.",combat="추천 계산은 전투가 끝난 뒤 사용할 수 있습니다. 기존 경로는 유지됩니다.",loading="내장 지형 자료 로딩 중입니다.",unavailable="내장 도보 엔진에 필요한 클라이언트 API를 사용할 수 없습니다.",unreachable="내장 엔진이 도보 경로를 찾지 못했습니다.",outside="같은 대륙의 도보 경로만 추천할 수 있습니다.",offmesh="출발지 또는 목적지의 도보 지형을 찾지 못했습니다.",error="내장 도보 경로 계산 오류입니다.",nodata="이 지역의 내장 지형 자료가 없습니다."}
    P.reason=messages[reason] or reason or "추천 경로를 받지 못했습니다."
    local now=C.Try(GetTime) or 0
    local route=NS.model and NS.model.route
    if P.lastNotice~=P.reason or P.lastNoticeRoute~=route or not P.lastNoticeAt or now-P.lastNoticeAt>=10 then
        NS.Print(P.reason);P.lastNotice=P.reason;P.lastNoticeRoute=route;P.lastNoticeAt=now
    end
    return false
end
function P.FailureLabel(reason)
    local labels={searchlimit="계산 한도 초과",offmesh="끝점 지형 확인 불가",nodata="지형 자료 없음",outside="대륙 간 도보 경로 미지원",error="경로 계산 오류",unavailable="내장 엔진 사용 불가"}
    return labels[reason] or "도보 경로 없음"
end
function P.Convert(result,instance)
    if type(result)=="table" and result.backend=="embedded" then
        if result.instance~=instance or type(result.worldPoints)~="table" or #result.worldPoints<2 then return nil,"내장 경로의 대륙 또는 좌표가 잘못되었습니다." end
        local points={}
        for _,p in ipairs(result.worldPoints) do
            if type(p)~="table" or not G.Finite(p.x) or not G.Finite(p.y) or p.map~=instance then return nil,"내장 경로 좌표를 확인할 수 없습니다." end
            local last=points[#points]
            if not last or last.x~=p.x or last.y~=p.y or last.z~=p.z or last.jump~=p.jump or last.depth~=p.depth or last.depthCut~=p.depthCut then
                points[#points+1]={x=p.x,y=p.y,z=p.z,jump=p.jump,depth=p.depth,depthCut=p.depthCut}
            end
            if #points>NS.RouteModel.MAX_POINTS then return nil,"추천 경로가 8192점을 초과해 적용하지 않았습니다." end
        end
        if #points<2 then return nil,"유효한 도보 경로가 없습니다." end
        return points
    end
    if type(result)~="table" or type(result.legs)~="table" or #result.legs==0 then return nil,"추천 경로의 구간 좌표가 없습니다." end
    local points={}
    for _,leg in ipairs(result.legs) do
        if type(leg)~="table" or leg.mode~="walk" then return nil,"비행·배·포탈 등이 포함되어 현재 도보 경로에 적용하지 않았습니다." end
        if type(leg.waypoints)~="table" or #leg.waypoints<2 then return nil,"일부 도보 구간의 상세 좌표가 없습니다." end
        for index,place in ipairs(leg.waypoints) do
            if type(place)~="table" or not G.Finite(place.x) or not G.Finite(place.y) or place.x<0 or place.x>1 or place.y<0 or place.y>1 then return nil,"SPF 응답 좌표 형식이 잘못되었습니다." end
            local p,world=C.FromMap(place.map,place.x,place.y)
            if not p or world~=instance then return nil,"SPF 응답 좌표를 현재 대륙에 표시할 수 없습니다." end
            if index==1 and #points>0 and G.Distance(points[#points],p)>1 then return nil,"SPF 도보 구간의 좌표가 이어지지 않습니다." end
            if #points==0 or G.Distance(points[#points],p)>.01 then points[#points+1]=p end
            if #points>NS.RouteModel.MAX_POINTS then return nil,"추천 경로의 점이 너무 많습니다. 경로를 축약하거나 잘라 적용하지 않았습니다." end
        end
    end
    if #points<2 then return nil,"유효한 도보 경로가 없습니다." end
    return points
end
function P.Request()
    if not NS.model.route then return P.Fail("먼저 지도에서 도착지를 지정하세요.") end
    if NS.model.transaction or NS.WorldMap.drag then return P.Fail("선 편집을 끝낸 뒤 추천 경로를 계산하세요.") end
    local api=NS.EmbeddedRouting and NS.EmbeddedRouting.API
    if not api or (api.version~=1 and api.version~=2) or type(api.PlanRoute)~="function" then return P.Fail("unavailable") end
    if C.Try(InCombatLockdown) then return P.Fail("combat") end
    local player,instance=C.Player();local route=NS.model.route
    if not player or instance~=route.instance then return P.Fail("현재 위치를 확인할 수 없습니다.") end
    local mapID=route.mapID or C.Try(C_Map.GetBestMapForUnit,"player")
    local x,y=C.ToMap(route.requestedGoal or route.points[#route.points],instance,mapID)
    if not x or x<0 or x>1 or y<0 or y>1 then return P.Fail("목적지의 지도 좌표를 읽을 수 없습니다.") end
    P.Cancel();local serial=P.serial;local revision=NS.model.revision
    P.pending=true;P.reason="내장 도보 경로 계산 중 · 기존 경로 유지"
    local ok,cancel,reason=pcall(api.PlanRoute,"TrailCanvas.Recommended","player",{map=mapID,x=x,y=y},function(result,failure)
        if serial~=P.serial then return end
        P.pending=nil;P.cancel=nil
        if NS.model.revision~=revision or NS.model.transaction then P.reason="경로가 편집되어 늦게 도착한 추천 결과를 적용하지 않았습니다.";return end
        if not result then P.Fail(failure or "error");return end
        local points,invalid=P.Convert(result,instance)
        if not points then P.Fail(invalid);return end
        local current,world=C.Player()
        if not current or world~=instance then P.Fail("현재 대륙이 바뀌어 계산 결과를 적용하지 않았습니다.");return end
        local _,_,gap=G.Nearest(points,current)
        -- Movement along the computed corridor is valid, however far the old origin is.
        -- Away from it, request a new terrain search instead of inventing a connector.
        local originalAtOrigin=result.method=="original-fallback" and type(result.requestOrigin)=="table"
            and G.Finite(result.requestOrigin.x) and G.Finite(result.requestOrigin.y) and G.Distance(current,result.requestOrigin)<=12
        if gap>12 and not originalAtOrigin then
            if (P.retries or 0)<2 then
                P.retries=(P.retries or 0)+1;P.Queue(true);P.reason="이동한 위치에서 도보 경로 다시 계산";return
            end
            P.Fail("계산 중 경로에서 벗어났습니다. 잠시 멈춘 뒤 다시 계산하세요.");return
        end
        P.retries=0
        local replacement={schema=1,instance=instance,mapID=mapID,points=points,requestedGoal=G.Copy(route.requestedGoal or route.points[#route.points]),manual=false,planner="SPF",routingMethod=result.method,routingCost=result.cost,fallbackReason=result.fallbackReason,clearanceVerified=result.clearanceVerified,navVersion=result.navVersion,origin=route.origin,goalLabel=route.goalLabel}
        if not NS.model:Load(replacement) then P.Fail("추천 경로를 저장할 수 없습니다.");return end
        NS.guiding=true;NS.RouteChanged("SPF 추천 경로 적용")
        P.reason=result.method=="original-fallback" and "원본 경로로 안내합니다." or "내장 추천 경로 적용됨 · 도로 우선";NS.Print(P.reason)
    end)
    if not ok then P.pending=nil;P.lastError=tostring(cancel);return P.Fail("error") end
    if type(cancel)~="function" then P.pending=nil;return P.Fail(reason or "error") end
    if P.pending and serial==P.serial then P.cancel=cancel end
    return true
end
