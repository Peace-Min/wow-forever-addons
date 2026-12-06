local Mock={now=1,player={x=700,y=-200,z=10},instance=1,mouseX=580,mouseY=620,ctrl=false,combat=false,mouseDown=false,messages={},waypoint=nil,writes=0,stitched=false,frames={}}
local methods={}
local function object(kind,parent)
    return setmetatable({kind=kind,parent=parent,shown=true,scripts={},width=100,height=100,scale=1,level=5,left=100,top=900}, {__index=methods})
end
function methods:SetAllPoints(target) self.all=target or self.parent end
function methods:GetWidth() return self.all and self.all:GetWidth() or self.width end
function methods:GetHeight() return self.all and self.all:GetHeight() or self.height end
function methods:GetLeft() return self.all and self.all:GetLeft() or self.left end
function methods:GetTop() return self.all and self.all:GetTop() or self.top end
function methods:GetEffectiveScale() return self.all and self.all:GetEffectiveScale() or self.scale end
function methods:GetFrameLevel() return self.level end
function methods:SetAlpha(v) self.alpha=v end
function methods:GetAlpha() return self.alpha or 1 end
function methods:GetEffectiveAlpha() return self:GetAlpha()*(self.parent and self.parent:GetEffectiveAlpha() or 1) end
function methods:SetFrameLevel(v) self.level=v end
function methods:SetSize(w,h) self.width=w;self.height=h end
function methods:SetPoint(...) self.point={...} end
function methods:GetNumPoints() return self.point and 1 or 0 end
function methods:GetPoint() if self.point then return table.unpack(self.point) end end
function methods:GetCenter()
    if self.centerX then return self.centerX,self.centerY end
    if self.point and self.point[1]=='CENTER' and self.point[3]=='BOTTOMLEFT' then return self.point[4],self.point[5] end
    return self:GetLeft()+self:GetWidth()/2,self:GetTop()-self:GetHeight()/2
end
function methods:SetParent(parent) self.parent=parent end
function methods:ClearAllPoints() self.point=nil end
function methods:CreateTexture() return object('Texture',self) end
function methods:CreateFontString() return object('FontString',self) end
function methods:CreateLine() return object('Line',self) end
function methods:SetStartPoint(...) self.start={...} end
function methods:SetEndPoint(...) self.finish={...} end
function methods:SetScript(event,fn) self.scripts[event]=fn end
function methods:GetScript(event) return self.scripts[event] end
function methods:RegisterEvent(event) self[event]=true end
function methods:EnableMouse(v) self.mouse=v end
function methods:SetEnabled(v) self.enabled=v end
function methods:SetText(t) self.text=t end
function methods:GetText() return self.text end
function methods:SetChecked(v) self.checked=v and true or false end
function methods:GetChecked() return self.checked end
function methods:Show() self.shown=true end
function methods:Hide() self.shown=false end
function methods:IsShown() return self.shown and (not self.parent or self.parent:IsShown()) end
methods.IsVisible=methods.IsShown
function methods:IsMouseOver() return self.mouseOver~=false end
function methods:GetMapID() return self.mapID or 1446 end
function methods:GetCanvas() return self.ScrollContainer.Child end
for _,name in ipairs({'SetColorTexture','SetThickness','SetTexture','SetRotation','SetTextColor','SetShadowOffset','SetClipsChildren','SetFrameStrata','RegisterForClicks','RegisterForDrag','SetMovable','SetClampedToScreen','SetBackdrop','SetBackdropColor','SetBackdropBorderColor','StartMoving','StopMovingOrSizing'}) do
    methods[name]=function(self,...) self[name..'Args']={...} end
end
function CreateFrame(kind,name,parent) local f=object(kind,parent);if name then _G[name]=f end;Mock.frames[#Mock.frames+1]=f;return f end
UIParent=CreateFrame('Frame','UIParent');UIParent:SetSize(1920,1080)
WorldMapFrame=CreateFrame('Frame','WorldMapFrame',UIParent)
WorldMapFrame.ScrollContainer=CreateFrame('Frame',nil,WorldMapFrame);WorldMapFrame.ScrollContainer:SetSize(600,400)
WorldMapFrame.ScrollContainer.Child=CreateFrame('Frame',nil,WorldMapFrame.ScrollContainer);WorldMapFrame.ScrollContainer.Child:SetSize(600,400)
Minimap=CreateFrame('Frame','Minimap',UIParent);Minimap:SetSize(140,140)
DEFAULT_CHAT_FRAME={AddMessage=function(_,message) Mock.messages[#Mock.messages+1]=message end}
SlashCmdList={}
function GetTime() return Mock.now end
function UnitIsGhost() return Mock.ghost==true end
function UnitIsDeadOrGhost() return Mock.dead==true or Mock.ghost==true end
function time() return 1795917600 end
function date() return '20261129-110000' end
function UnitPosition() return Mock.player.x,Mock.player.y,Mock.player.z,Mock.instance end
function GetCursorPosition() return Mock.mouseX,Mock.mouseY end
function IsControlKeyDown() return Mock.ctrl end
function IsShiftKeyDown() return Mock.shift or false end
function IsAltKeyDown() return Mock.alt or false end
function IsMouseButtonDown() return Mock.mouseDown end
function InCombatLockdown() return Mock.combat end
function GetPlayerFacing() return Mock.facing or 0 end
function GetUnitSpeed() return Mock.speed or 0,7 end
function UnitExists() return false end
function GetCVar(name) return name=='rotateMinimap' and (Mock.rotated and '1' or '0') or '1' end
function GetCVarBool() return true end
function GetBuildInfo() return '1.60.1','test','2026-11-29',16001 end
function CreateVector2D(x,y) return {x=x,y=y,GetXY=function(self) return self.x,self.y end} end
UiMapPoint={CreateFromCoordinates=function(id,x,y) return {uiMapID=id,position=CreateVector2D(x,y)} end}
C_Map={
    GetBestMapForUnit=function() return 1446 end,
    GetPlayerMapPosition=function() return CreateVector2D(-Mock.player.y/1000,1-Mock.player.x/1000) end,
    GetWorldPosFromMapPos=function(id,v) if not id then return nil end;return Mock.instance,CreateVector2D((1-v.y)*1000,-v.x*1000) end,
    GetMapPosFromWorldPos=function(instance,v,id) if instance~=Mock.instance then return nil end;return id,CreateVector2D(-v.y/1000,1-v.x/1000) end,
    CanSetUserWaypointOnMap=function() return true end,
    GetUserWaypoint=function()
        if not Mock.waypoint then return nil end
        -- The real client returns a plain data structure, not a Vector2D mixin.
        return {uiMapID=Mock.waypoint.uiMapID,position={x=Mock.waypoint.position.x,y=Mock.waypoint.position.y}}
    end,
    SetUserWaypoint=function(v) Mock.waypoint=v;Mock.writes=Mock.writes+1;return true end,
    ClearUserWaypoint=function() Mock.waypoint=nil end,
}
C_SuperTrack={IsSuperTrackingUserWaypoint=function() return Mock.super==true end,GetSuperTrackedQuestID=function() return Mock.quest or 0 end,
    SetSuperTrackedUserWaypoint=function(v) Mock.super=v end,SetSuperTrackedQuestID=function(id) Mock.quest=id end}
C_Minimap={GetViewRadius=function() return 150 end}
C_Navigation={GetFrame=function() return {} end}
OpenMapAPI={major=1,version=5,IsStitched=function() return Mock.stitched end,ArtTopLevel=function() return 200 end,
    CursorPosition=function() return (Mock.mouseX-100)/600,(900-Mock.mouseY)/400 end,
    MapAt=function() return 1446 end,MapFromWorld=function(_,u,v) return u,v end,
    CanvasFromWorldPos=function(_,x,y) return -y/1000,1-x/1000 end}
function Mock.Cursor(u,v) Mock.mouseX=100+600*u;Mock.mouseY=900-400*v end
function Mock.Step(ns,delta) Mock.now=Mock.now+(delta or .2);ns.frame.scripts.OnUpdate(ns.frame,delta or .2) end
function MoveForwardStart() error('Player movement automation is forbidden in this test') end
return Mock

