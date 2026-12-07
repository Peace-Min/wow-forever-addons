// Keep this on-disk entry point stable so cached older TOCs can load new code on /reload.
const fs=require('node:fs'),path=require('node:path');
const root=path.resolve(__dirname,'..');
const modules=['Core/Geometry','Core/Route','Core/Coordinates','Core/Navigation','Core/ETA','UI/Input','UI/Options','UI/WorldMap','UI/Minimap','UI/ArrowControls','UI/TomTomArrow','UI/Guide','Core/QuestieBridge','Core/Recommended'];
const vendor=path.join(root,'addon/TrailCanvas/Vendor/SPFWalking');
const manifest=JSON.parse(fs.readFileSync(path.join(vendor,'MANIFEST.json'),'utf8'));
const crypto=require('node:crypto');
for(const f of manifest.files){if(crypto.createHash('sha256').update(fs.readFileSync(path.join(vendor,f.path))).digest('hex')!==f.sha256)throw Error('Changed upstream pin: '+f.path);}
const engine=[`-- SPF ${manifest.version} walking subset; GPL-3.0-or-later. See Vendor/SPFWalking/LICENSE and MANIFEST.json.`,
`local _, host=...\nlocal engine={NavData={},initCallbacks={},version="${manifest.version}"}\nhost.EmbeddedRouting=engine\nengine.Init=function(fn) engine.initCallbacks[#engine.initCallbacks+1]=fn end\nengine.core={RecordError=function(where,err) if host.Error then host.Error(where,err) end end}\nlocal ShortestPathForeverPathData=engine.NavData`];
for(const name of [...manifest.nav,...manifest.modules]){
 let source=fs.readFileSync(path.join(vendor,name),'utf8');
 if(name==='Routing/Path.lua'){
  engine.push(`do\nlocal function adapter(...)\n${['TerrainPath','GridFallback'].map(n=>fs.readFileSync(path.join(root,'addon/TrailCanvas/Core/'+n+'.lua'),'utf8')).join('\n')}\nend\nadapter("TrailCanvas",engine)\nend`);
  const before='local keep, startDetour, goalDetour, links = smooth(st, P, {';
  const after='-- The pull chose whether each end';
  const endpoint='local snappedGoal = false';
  const startJob='local function start(job)';
  const localStart='sc, gc = snap(st, sk, sc, from.x, from.y, from.z), snap(st, gk, gc, to.x, to.y, to.z)';
  for(const anchor of [before,after,endpoint,localStart,startJob])if(source.split(anchor).length!==2)throw Error('Review changed strict-walk adaptation anchors');
  const recheck=`if ns.StrictWalk then
        if not startOK then
            local candidate=ns.EndpointOnSurface(st,P,1,from)
            if candidate then
                local valid,cost=clearEnd(st,P,1,candidate,true,P.w[1]>0,limitOver(P,1,1),nil,true)
                if valid then from=candidate;startOK=true;startTime=cost end
            end
        end
        if not goalOK then
            local candidate=ns.EndpointOnSurface(st,P,n,to)
            if candidate then
                local valid,cost=clearEnd(st,P,n,candidate,false,P.w[n]-(P.w[n-1] or 0)>0,limitOver(P,n,n),nil,true)
                if valid then to=candidate;goalOK=true;goalTime=cost end
            end
        end
    end
    `;
  source=source.replace(startJob,`local abstractRun=run
run=function(map,from,to,waterWalking,costOnly,hz,job)
    local points,reason=abstractRun(map,from,to,waterWalking,costOnly,hz,job)
    if points or costOnly or not ns.StrictWalk or hz~=ns.profile or (reason~="unreachable" and reason~="offmesh") then return points,reason end
    return ns.CheckedGridPath(map,from,to,waterWalking,hz,job)
end
`+startJob).replace(localStart,'if ns.StrictWalk and not costOnly and hz==ns.profile then local checked,time=ns.CheckedLocalPath(st,map,from,to,waterWalking);if checked then return checked,time end end\n\t'+localStart).replace(endpoint,recheck+endpoint)
   .replace(before,'if ns.StrictWalk and (not startOK or (not goalOK and not snappedGoal)) then job.tcFailure={stage="endpoint",start=startOK,goal=goalOK,snappedGoal=snappedGoal};return nil, "offmesh" end\n\t'+before)
   .replace(after,'if not keep then job.tcFailure=startDetour;return nil, "unreachable" end\n\t'+after);
 }
 engine.push(`do\nlocal function upstream(...)\n${source}\nend\nupstream("TrailCanvas.SP walking",engine)\nend`);
}
// A lazy, independent copy of original data/decoders/scheduler. No patched functions
// or shared mutable decoded caches may leak into the user's original-result fallback.
engine.push(`engine.GetOriginalEngine=function()
 if engine.originalEngine then return engine.originalEngine end
 local started=host.Coordinates.Try(debugprofilestop)
 local heapBefore=host.Coordinates.Try(collectgarbage,"count")
 local original={NavData=host.Geometry.Copy(engine.NavData),core=engine.core,Band=engine.Band,
  RoadCells=engine.RoadCells,RoadEdges=engine.RoadEdges,RoadNodeCoverage=engine.RoadNodeCoverage}
 local ShortestPathForeverPathData=original.NavData
 ${['PathCeiling','PathGrid','Path','PathJobs'].map(name=>`do local function upstream(...)\n${fs.readFileSync(path.join(vendor,'Routing/'+name+'.lua'),'utf8')}\nend upstream("TrailCanvas.Original",original) end`).join('\n')}
 engine.originalInit={elapsedMs=started and ((host.Coordinates.Try(debugprofilestop) or started)-started) or nil,
  heapBeforeKiB=heapBefore,heapAfterKiB=host.Coordinates.Try(collectgarbage,"count")}
 engine.originalEngine=original;return original
end`);
const blocks=modules.map(name=>({name,source:fs.readFileSync(path.join(root,'addon/TrailCanvas',name+'.lua'),'utf8')}));
blocks.splice(blocks.length-1,0,{name:'Private SPF walking engine (unmodified pinned sources)',source:engine.join('\n')},{name:'Core/OriginalFallback',source:fs.readFileSync(path.join(root,'addon/TrailCanvas/Core/OriginalFallback.lua'),'utf8')},{name:'Core/EmbeddedRouting',source:fs.readFileSync(path.join(root,'addon/TrailCanvas/Core/EmbeddedRouting.lua'),'utf8')});
blocks.push({name:'Core/Main (source: src/Main.lua)',source:fs.readFileSync(path.join(root,'src/Main.lua'),'utf8')});
const code='-- Generated by tools/build.cjs. Edit modules or src/Main.lua, not this file.\n'+blocks.map(b=>`-- ${b.name}\ndo\nlocal function module(...)\n${b.source}\nend\nmodule(...)\nend\n`).join('\n');
fs.writeFileSync(path.join(root,'addon/TrailCanvas/Core/Main.lua'),code);
console.log('Built stable Core/Main.lua entry: '+blocks.length+' modules');
