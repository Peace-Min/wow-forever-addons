-- TrailCanvas adapter for the separately attributed GPL-3.0-or-later SPF walking engine.
local _,NS=...
local C,G=NS.Coordinates,NS.Geometry
local E=NS.EmbeddedRouting
E.API={version=2}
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
    if not E.Available() then return nil,"unavailable" end
    if C.Try(InCombatLockdown) then return nil,"combat" end
    local player,instance=C.Player()
    local target,world=C.FromMap(goal.map,goal.x,goal.y)
    if from~="player" or not player or not target or instance~=world then return nil,"outside" end
    if not E.Path.HasData(instance) then return nil,"nodata" end
    local origin={x=player.x,y=player.y,z=E.Floor.Height(instance,player.x,player.y)}
    local cancelled=false
    local job=E.Path.Find(instance,origin,{x=target.x,y=target.y},function(points,cost)
        if cancelled then return end
        if not points then callback(nil,cost);return end
        -- Snapped approaches are never extended by an unchecked straight line to the click.
        if #points<2 or G.Distance(points[1],player)>20 or G.Distance(points[#points],target)>12 then
            callback(nil,"선택한 위치까지 연결되는 도보 경로를 찾지 못했습니다.");return
        end
        callback({worldPoints=points,instance=instance,navVersion="SPF-1.50.4",cost=cost,backend="embedded"})
    end,false,E.profile,false)
    E.lastJob=job
    return function() cancelled=true;E.Path.Cancel(job) end
end
