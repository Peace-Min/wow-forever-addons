local _,NS=...
local C,G=NS.Coordinates,NS.Geometry
local T={owned=false};NS.TomTomArrow=T
local required={"HijackCrazyArrow","ReleaseCrazyArrow","CrazyArrowIsHijacked","SetCrazyArrowDirection","SetCrazyArrowColor","SetCrazyArrowTitle"}
function T.Available()
    if type(TomTom)~="table" then return false end
    for _,name in ipairs(required) do if type(TomTom[name])~="function" then return false end end
    return true
end
function T.Wanted()
    return NS.db and NS.db.settings.guide=="auto" and T.Available()
end
local function owns()
    return T.owned and T.api==TomTom and C.Try(T.api.CrazyArrowIsHijacked,T.api)==true
        and (not T.callbackFrame or not T.callbackFrame.GetScript or T.callbackFrame:GetScript("OnUpdate")==T.Callback)
end
function T.Release()
    local owned=owns();NS.ArrowControls.Release(owned)
    if owned then C.Try(T.api.ReleaseCrazyArrow,T.api) end
    T.owned=false;T.callbackFrame=nil;T.api=nil
end
function T.Callback(frame)
    T.callbackFrame=frame
    if not owns() then return end
    NS.ArrowControls.Attach(frame)
    local player,instance=C.Player();local route=NS.model.route;local follow=NS.follow
    if not player or not route or instance~=route.instance or not follow or follow.arrived or not NS.guiding then T.Release();return end
    local target=G.GuideTarget(route.points,follow)
    local facing=C.Try(GetPlayerFacing)
    if not target or not G.Finite(facing) then return end
    local dx,dy=target.x-player.x,target.y-player.y
    local angle=math.atan2 and math.atan2(dy,dx) or math.atan(dy,dx)
    local title=follow.manualLink and "수동 통과 구간" or follow.offRoute and "경로 복귀" or "경로 안내"
    C.Try(T.api.SetCrazyArrowDirection,T.api,(angle-facing)%(math.pi*2))
    C.Try(T.api.SetCrazyArrowColor,T.api,1,.83,.36,1)
    local distance=follow.offRoute and follow.crossTrack or follow.remainingDistance
    C.Try(T.api.SetCrazyArrowTitle,T.api,title,string.format("%d yd",math.floor((distance or G.Distance(player,target))+.5)),NS.ETA.Text(follow))
end
function T.Draw(player,follow)
    if not T.Wanted() or not player or not follow or follow.arrived or not NS.guiding then T.Release();return false end
    if T.owned and not owns() then
        NS.ArrowControls.Release(false)
        T.owned=false;T.api=nil;T.callbackFrame=nil;T.reason="다른 애드온이 TomTom 화살표를 제어 중";return false
    end
    if not T.owned then
        if C.Try(TomTom.CrazyArrowIsHijacked,TomTom) then T.reason="다른 애드온이 TomTom 화살표를 제어 중";return false end
        T.api=TomTom;T.owned=true
        local ok=pcall(T.api.HijackCrazyArrow,T.api,T.Callback)
        if not ok or not owns() then T.Release();T.reason="TomTom 연동 실패";return false end
    end
    T.reason="TomTom 입체 화살표 연결됨"
    -- TomTom calls this every frame; draw once now to avoid stale text on acquisition.
    if T.callbackFrame then T.Callback(T.callbackFrame) end
    return owns()
end
