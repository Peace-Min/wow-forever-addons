local _, NS = ...
local C, G = NS.Coordinates, NS.Geometry
local N = { owned=false, lastPublish=-100, writes=0 }; NS.Navigation=N
local function position(waypoint)
    if type(waypoint)~="table" or type(waypoint.position)~="table" then return nil end
    local p=waypoint.position
    -- C_Map.GetUserWaypoint returns plain x/y fields, without Vector2D methods.
    local x,y=p.x,p.y
    if (not G.Finite(x) or not G.Finite(y)) and type(p.GetXY)=="function" then x,y=C.Try(p.GetXY,p) end
    if not G.Finite(x) or not G.Finite(y) or not G.Finite(waypoint.uiMapID) then return nil end
    return {mapID=waypoint.uiMapID,x=x,y=y}
end
local function same(a,b)
    if not a or not b then return a==b end
    return a.mapID==b.mapID and math.abs(a.x-b.x)<0.00001 and math.abs(a.y-b.y)<0.00001
end
local function make(p)
    return p and UiMapPoint and UiMapPoint.CreateFromCoordinates(p.mapID,p.x,p.y)
end
function N.Available()
    return C_Map and type(C_Map.SetUserWaypoint)=="function" and type(C_Map.GetUserWaypoint)=="function" and type(C_Map.ClearUserWaypoint)=="function" and C_SuperTrack and type(C_SuperTrack.SetSuperTrackedUserWaypoint)=="function" and UiMapPoint and type(UiMapPoint.CreateFromCoordinates)=="function"
end
function N.Acquire()
    if N.owned then return end
    N.original=position(C.Try(C_Map and C_Map.GetUserWaypoint))
    N.wasSuper=C.Try(C_SuperTrack and C_SuperTrack.IsSuperTrackingUserWaypoint)
    N.originalQuest=C.Try(C_SuperTrack and C_SuperTrack.GetSuperTrackedQuestID)
    N.owned=true;N.expected=nil;N.lastPublish=-100;N.blocked=nil
end
function N.Release()
    if N.owned and C.Try(InCombatLockdown) then N.pendingRelease=true;return end
    if N.owned and N.expected and not C.Try(InCombatLockdown) then
        local current=position(C.Try(C_Map and C_Map.GetUserWaypoint))
        if same(current,N.expected) then
            if N.original then C.Try(C_Map.SetUserWaypoint,make(N.original)) else C.Try(C_Map.ClearUserWaypoint) end
            if N.wasSuper and N.original then C.Try(C_SuperTrack.SetSuperTrackedUserWaypoint,true)
            elseif G.Finite(N.originalQuest) and N.originalQuest>0 then C.Try(C_SuperTrack.SetSuperTrackedQuestID,N.originalQuest)
            else C.Try(C_SuperTrack.SetSuperTrackedUserWaypoint,false) end
        end
    end
    N.owned=false;N.expected=nil;N.original=nil;N.blocked=nil;N.pendingRelease=nil
end
function N.Publish(point,instance,mapID,now)
    if not NS.db.settings.native then N.reason="월드 표식 끔"; return false end
    if not N.Available() then N.reason="월드 표식 API 없음"; return false end
    if C.Try(InCombatLockdown) then N.reason="전투 후 월드 표식 갱신"; return false end
    if not N.owned then N.Acquire() end
    if N.blocked then N.reason="다른 목적지가 선택됨 · 안내 재시작 필요"; return false end
    if N.expected then
        local current=position(C.Try(C_Map.GetUserWaypoint))
        if not same(current,N.expected) then N.blocked=true;N.reason="다른 목적지가 선택됨 · 안내 재시작 필요"; return false end
    end
    local id=mapID or C.Try(C_Map.GetBestMapForUnit,"player")
    local x,y=C.ToMap(point,instance,id)
    if not x or x<0 or x>1 or y<0 or y>1 or C.Try(C_Map.CanSetUserWaypointOnMap,id)==false then
        id=C.Try(C_Map.GetBestMapForUnit,"player");if id then x,y=C.ToMap(point,instance,id) end
    end
    if not x or x<0 or x>1 or y<0 or y>1 or C.Try(C_Map.CanSetUserWaypointOnMap,id)==false then N.reason="이 지도에 월드 표식을 놓을 수 없음";return false end
    local target={mapID=id,x=x,y=y}
    if now-N.lastPublish<0.5 then return true end
    if same(target,N.expected) then N.reason="월드 표식 연결됨";return true end
    N.expected=target -- Some client waypoint events are synchronous.
    local result=C.Try(C_Map.SetUserWaypoint,make(target))
    local current=position(C.Try(C_Map.GetUserWaypoint))
    if result==false or not same(current,target) then N.expected=nil;N.reason="클라이언트가 월드 표식을 거부함";return false end
    C.Try(C_SuperTrack.SetSuperTrackedUserWaypoint,true)
    N.lastPublish=now;N.writes=N.writes+1
    local visible=C.Try(GetCVarBool,"showInGameNavigation")
    N.reason=visible==false and "게임 내 길 안내 표시가 꺼져 있음" or "월드 표식 연결됨"
    return true
end
function N.State()
    return {available=N.Available() and true or false,owned=N.owned,blocked=N.blocked,
        writes=N.writes,reason=N.reason,nativeFrame=C.Try(C_Navigation and C_Navigation.GetFrame)~=nil,
        nativeVisibleSetting=C.Try(GetCVarBool,"showInGameNavigation")}
end
