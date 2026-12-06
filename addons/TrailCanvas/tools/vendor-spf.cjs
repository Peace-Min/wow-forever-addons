// Explicit, reproducible import only. Normal builds never read another installed addon.
const fs=require('node:fs'),path=require('node:path'),crypto=require('node:crypto');
const source=process.argv[2];if(!source)throw Error('Usage: node tools/vendor-spf.cjs SPF_SOURCE');
const root=path.resolve(__dirname,'..'),dest=path.join(root,'addon/TrailCanvas/Vendor/SPFWalking');
const toc=fs.readFileSync(path.join(source,'ShortestPathForever.toc'),'utf8');
const version=toc.match(/## Version:\s*(.+)/)[1].trim();
if(version!=='1.53.2')throw Error('Review upstream changes before changing the 1.53.2 pin');
const nav=[...fs.readFileSync(path.join(source,'Nav/Nav.xml'),'utf8').matchAll(/file="([^"]+\.lua)"/g)].map(m=>'Nav/'+m[1]);
const modules=['Data/RoadCells.lua','Data/RoadEdges.lua','Data/IdleSpawns.lua','Data/SpellTargets.lua','Routing/PathCeiling.lua','Routing/PathGrid.lua','Routing/Path.lua','Routing/PathJobs.lua','Routing/Band.lua','Routing/Floor.lua'];
const files=['LICENSE','THIRD_PARTY.md','Nav/Nav.xml',...nav,...modules];
const manifest={upstream:'https://github.com/cjber/shortest-path-forever',version,license:'GPL-3.0-or-later',nav,modules,adaptation:'Original files byte-identical. Build binds a private namespace/Nav and adapts Path.lua at checked anchors for strict terrain endpoints and refined-grid tracing; see Core/TerrainPath.lua. No upstream UI, journey, transport or globals loaded.',files:[]};
for(const name of files){const data=fs.readFileSync(path.join(source,name)),target=path.join(dest,name);fs.mkdirSync(path.dirname(target),{recursive:true});fs.writeFileSync(target,data);manifest.files.push({path:name,bytes:data.length,sha256:crypto.createHash('sha256').update(data).digest('hex')});}
fs.writeFileSync(path.join(dest,'MANIFEST.json'),JSON.stringify(manifest,null,2)+'\n');
console.log(JSON.stringify({version,files:files.length,bytes:manifest.files.reduce((n,f)=>n+f.bytes,0)}));
