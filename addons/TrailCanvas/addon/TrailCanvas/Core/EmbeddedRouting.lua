-- TrailCanvas adapter for the separately attributed GPL-3.0-or-later SPF walking engine.
local _,NS=...
local C,G=NS.Coordinates,NS.Geometry
local E=NS.EmbeddedRouting
E.API={version=2}
function E.Initialize()
    NS.db.terrainFloor=NS.db.terrainFloor or {};E.charDB=NS.db.terrainFloor
    if E.started then return end
    E.started=true
    for _,fn in ipairs(E.initCallbacks or {}) do fn() end
end
function E.JourneyPosition()
    local p,map=C.Player();if p then return p.x,p.y,nil,map end
end
function E.NavVersion() return "SPF-"..E.version.."/71309" end
E.profile={key="TrailCanvas:roads:1.5",roads=true,roadFactor=1.5,
    Point=function() return 1 end,Charged=function() return false end,
    Near=function() return false end,Chord=function() return 1 end}
function E.Available()
    return type(C_EncodingUtil)=="table" and type(C_EncodingUtil.DecodeBase64)=="function"
        and type(C_EncodingUtil.DecompressString)=="function" and Enum and Enum.CompressionMethod
        and type(C_Timer)=="table" and type(C_Timer.After)=="function" and E.Path~=nil
end
-- Floor tracking reads already decoded cells and queues decoding under the engine's frame budget.
-- Never pass the client's placeholder UnitPosition z=0 as an observed floor height.
function E.Update(now)
    if not E.Available() or C.Try(InCombatLockdown) or now<(E.nextSample or 0) then return end
    E.nextSample=now+.25
    local p,map=C.Player()
    if p and E.NavData[map] then E.Floor.Sample(map,p.x,p.y) else E.Floor.Forget() end
end
function E.API.PlanRoute(owner,from,goal,callback)
    local function refuse(reason)return nil,reason,{status="no-route",reason=reason}end
    if type(goal)~="table" or not G.Finite(goal.map) or not G.Finite(goal.x) or not G.Finite(goal.y) or
        goal.x<0 or goal.x>1 or goal.y<0 or goal.y>1 or type(callback)~="function" then return refuse("outside") end
    if not E.Available() then return refuse("unavailable") end
    if C.Try(InCombatLockdown) then return refuse("combat") end
    local player,instance=C.Player()
    local target,world=C.FromMap(goal.map,goal.x,goal.y)
    if from~="player" or not player or not target or instance~=world then return refuse("outside") end
    if not E.Path.HasData(instance) then return refuse("nodata") end
    local origin={x=player.x,y=player.y,z=E.Floor.Height(instance,player.x,player.y)}
    if E.Band then origin.band=E.Band.Measure(instance,player.x,player.y) end
    local cancelled=false
    local request={at=C.Try(time),instance=instance,from=G.Copy(origin),goal={map=goal.map,x=goal.x,y=goal.y,worldX=target.x,worldY=target.y},state="pending"}
    E.lastRequest=request
    local job
    local function failure(reason,detail)
        request.state="failed";request.reason=reason;request.detail=detail or (job and G.Copy(job.tcFailure))
        request.search=job and G.Copy(job.tcFallback)
        if NS.db then
            local history=type(NS.db.routingFailures)=="table" and NS.db.routingFailures or {}
            history[#history+1]=G.Copy(request);while #history>5 do table.remove(history,1) end
            NS.db.routingFailures=history
        end
        callback(nil,reason,{status="no-route",reason=reason,primaryReason=job and job.primaryReason})
    end
    job=E.FindRoute(instance,origin,{x=target.x,y=target.y},function(points,cost,details)
        if cancelled then return end
        if not points then failure(cost);return end
        -- Snapped approaches are never extended by an unchecked straight line to the click.
        if #points<2 or (details.method~="original-fallback" and (G.Distance(points[1],player)>20 or G.Distance(points[#points],target)>12)) then
            failure("선택한 위치까지 연결되는 도보 경로를 찾지 못했습니다.",{stage="endpoint-gap"});return
        end
        request.state="success";request.points=#points;request.cost=cost
        request.method=details.method;request.primaryReason=details.primaryReason
        request.search=job and G.Copy(job.tcFallback)
        callback({worldPoints=points,instance=instance,navVersion="SPF-"..E.version,cost=cost,backend="embedded",method=request.method,status="ready",fallbackReason=details.primaryReason,clearanceVerified=details.clearanceVerified,requestOrigin=G.Copy(origin)})
    end,false,E.profile,true)
    E.lastJob=job
    return function() cancelled=true;request.state="cancelled";E.CancelRoute(job) end
end
