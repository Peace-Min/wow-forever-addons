local _,NS=...
local C,G=NS.Coordinates,NS.Geometry
local E={};NS.ETA=E
function E.Estimate(follow)
    if not follow or not G.Finite(follow.remainingDistance) then return nil,"unknown" end
    if follow.arrived then return 0 end
    -- First return is actual current speed; do not substitute run-speed capability while stopped.
    local speed=C.Try(GetUnitSpeed,"player")
    if not G.Finite(speed) or speed<0 then return nil,"unknown" end
    if speed<.1 then return nil,"stopped" end
    local distance=math.max(0,follow.remainingDistance)
    if follow.offRoute and G.Finite(follow.crossTrack) then distance=distance+math.max(0,follow.crossTrack) end
    return distance/speed
end
function E.Text(follow)
    local seconds,reason=E.Estimate(follow)
    if not seconds then return reason=="stopped" and "예상 시간: 이동 시 계산" or "예상 시간: 확인 중" end
    seconds=math.ceil(seconds)
    if seconds>=3600 then return string.format("예상 %d시간 %02d분",math.floor(seconds/3600),math.floor(seconds/60)%60) end
    if seconds>=60 then return string.format("예상 %d분 %02d초",math.floor(seconds/60),seconds%60) end
    return string.format("예상 %d초",seconds)
end
