local _, NS = ...
local G = NS.Geometry
local Model = {}; Model.__index = Model
NS.RouteModel = Model
Model.MAX_POINTS=8192
function Model.New()
    return setmetatable({ route = nil, undo = {}, redo = {}, transaction = nil, revision = 0 }, Model)
end
function Model.Valid(route)
    if type(route) ~= "table" or route.schema ~= 1 or not G.Finite(route.instance) then return false end
    if type(route.points) ~= "table" or #route.points < 2 or #route.points > Model.MAX_POINTS then return false end
    if route.requestedGoal~=nil and (type(route.requestedGoal)~="table" or not G.Finite(route.requestedGoal.x) or not G.Finite(route.requestedGoal.y))then return false end
    for _, p in ipairs(route.points) do
        if type(p) ~= "table" or not G.Finite(p.x) or not G.Finite(p.y) or math.abs(p.x)>1000000 or math.abs(p.y)>1000000 then return false end
    end
    return true
end
function Model:Touch() self.revision = self.revision+1 end
local function manual(route)
    if route.routingMethod and route.routingMethod~="manual-edit" then
        route.sourceRoutingMethod=route.routingMethod;route.sourceRoutingCost=route.routingCost
        route.routingMethod="manual-edit"
    end
    route.routingCost=nil;route.clearanceVerified=false;route.manual=true
end
function Model:Record()
    self.undo[#self.undo+1] = { route = G.Copy(self.route) }
    if #self.undo > 40 then table.remove(self.undo, 1) end
    self.redo = {}
end
function Model:SetDestination(player, target, instance, mapID)
    local route = { schema = 1, instance = instance, mapID = mapID, manual = false, points = { G.Copy(player), G.Copy(target) } }
    if not Model.Valid(route) then return false, "잘못된 좌표입니다." end
    if G.Distance(player, target) < 1 then return false, "목적지가 현재 위치와 같습니다." end
    self:Record(); self.route = route; self.transaction = nil; self:Touch()
    return true
end
function Model:Load(route)
    if not Model.Valid(route) then return false, "지원하지 않거나 손상된 경로입니다." end
    self:Record(); self.route = G.Copy(route); self.transaction = nil; self:Touch(); return true
end
function Model:BeginDrag(index, point, segment)
    if not self.route or self.transaction then return false end
    self.transaction = G.Copy(self.route)
    if segment then
        if #self.route.points >= Model.MAX_POINTS or segment < 1 or segment >= #self.route.points then self.transaction=nil; return false end
        index = segment+1; table.insert(self.route.points, index, G.Copy(point))
    end
    if not index or index < 2 or index > #self.route.points then
        self.route = self.transaction; self.transaction = nil; return false
    end
    self.dragIndex = index; return true
end
function Model:MoveDrag(point)
    if not self.transaction or not G.Finite(point.x) or not G.Finite(point.y) then return false end
    self.route.points[self.dragIndex] = G.Copy(point)
    if self.dragIndex==#self.route.points then self.route.requestedGoal=nil end
    manual(self.route);self:Touch(); return true
end
function Model:FinishDrag(commit)
    if not self.transaction then return false end
    if commit then
        self.undo[#self.undo+1] = { route = self.transaction }; self.redo = {}; manual(self.route)
        if #self.undo>40 then table.remove(self.undo,1) end
    else self.route = self.transaction end
    self.transaction = nil; self.dragIndex = nil; self:Touch(); return true
end
function Model:Undo()
    if self.transaction then self:FinishDrag(false) end
    if #self.undo == 0 then return false end
    self.redo[#self.redo+1] = { route = G.Copy(self.route) }
    self.route = table.remove(self.undo).route; self:Touch(); return true
end
function Model:Redo()
    if #self.redo == 0 then return false end
    self.undo[#self.undo+1] = { route = G.Copy(self.route) }
    self.route = table.remove(self.redo).route; self:Touch(); return true
end
function Model:RemovePoint(index)
    if not self.route or index<=1 or index>=#self.route.points or self.transaction then return false end
    self:Record(); table.remove(self.route.points,index);manual(self.route);self:Touch(); return true
end
function Model:Clear()
    if not self.route then return false end
    self:Record(); self.route = nil; self:Touch(); return true
end
