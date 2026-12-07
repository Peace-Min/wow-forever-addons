-- GPL-3.0-or-later. User-authorized original-result fallback, not terrain certification.
local _,NS=...
local E,G=NS.EmbeddedRouting,NS.Geometry
function E.CancelRoute(request)
    if not request or request.done then return end
    request.cancelled=true;request.state="cancelled"
    if request.primary then E.Path.Cancel(request.primary) end
    if request.original then request.originalEngine.Path.Cancel(request.original) end
end
function E.FindRoute(map,from,to,callback,waterWalking,profile,snapGoal)
    local request={map=map,from=G.Copy(from),to=G.Copy(to),state="pending",phase="checked"}
    local function complete(points,cost,method)
        if request.cancelled or request.done then return end
        if points then
            local valid=type(points)=="table" and #points>=2 and G.Finite(cost) and cost>=0
            if valid then for _,p in ipairs(points)do
                if type(p)~="table" or p.map~=map or not G.Finite(p.x) or not G.Finite(p.y) then valid=false;break end
            end end
            if not valid then points=nil;cost="invalid-result" end
        end
        request.done=true;request.state=points and "ready" or "no-route"
        request.result={status=request.state,method=method,primaryReason=request.primaryReason,
            primaryDetail=request.tcFailure,search=request.tcFallback,reason=not points and cost or nil,
            clearanceVerified=points and method~="original-fallback" or false}
        callback(points,cost,request.result)
    end
    local function original(reason)
        if request.cancelled or request.done or request.phase=="original" then return end
        request.primaryReason=reason;request.phase="original"
        request.tcFailure=request.primary and G.Copy(request.primary.tcFailure)
        request.tcFallback=request.primary and G.Copy(request.primary.tcFallback)
        -- Initialization cannot yield; guard this separately from coroutine-sliced searches.
        local ok,backend=pcall(E.GetOriginalEngine)
        if not ok then complete(nil,"error","original-fallback");return end
        request.originalEngine=backend
        local queued,job=pcall(backend.Path.Find,map,G.Copy(from),G.Copy(to),function(points,cost)
            complete(points,cost,"original-fallback")
        end,waterWalking,profile,snapGoal)
        if not queued or type(job)~="table" then complete(nil,"error","original-fallback");return end
        request.original=job;job.onError=function()complete(nil,"error","original-fallback")end
    end
    -- Find only enqueues work; the yielding search runs later, outside this pcall.
    local queued,job=pcall(E.Path.Find,map,G.Copy(from),G.Copy(to),function(points,cost)
        if request.cancelled or request.done or request.phase~="checked" then return end
        if points then
            if #points<2 or G.Distance(points[1],from)>20 or G.Distance(points[#points],to)>12 then original("endpoint-gap");return end
            complete(points,cost,points.checkedFallback and "grid-fallback" or points.localVerified and "local-grid" or "abstract-refined")
        elseif cost=="cancelled" then
            complete(nil,cost,"checked")
        elseif cost=="nodata" or cost=="outside" then
            complete(nil,cost,"checked")
        else original(cost) end
    end,waterWalking,profile,snapGoal)
    if queued and type(job)=="table" then request.primary=job;job.onError=function()original("error")end
    else original("error")end
    return request
end
