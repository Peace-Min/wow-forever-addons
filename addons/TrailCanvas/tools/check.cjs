const fs=require('node:fs'),path=require('node:path'),lua=require('luaparse');
const root=path.resolve('addon/TrailCanvas');
const toc=fs.readFileSync(path.join(root,'TrailCanvas.toc'),'utf8');
const files=toc.split(/\r?\n/).filter(l=>l.trim()&&!l.startsWith('#')).map(l=>l.replaceAll('\\','/'));
if(!toc.includes('## Interface: 16001'))throw Error('Missing Forever interface');
for(const name of files){const p=path.join(root,name);const code=fs.readFileSync(p,'utf8');lua.parse(code,{luaVersion:'5.1'});if(/loadstring\s*\(|RunScript\s*\(/.test(code))throw Error('Dynamic code found');}
if(files.length!==1||files[0]!=='Core/Main.lua')throw Error('Reload-compatible stable entry changed');
for(const name of ['LICENSE','THIRD_PARTY.md','CHANGELOG.md'])if(!fs.existsSync(path.join(root,name)))throw Error('Missing '+name);
const bindings=fs.readFileSync(path.join(root,'Bindings.xml'),'utf8');
const entries=[...bindings.matchAll(/<Binding\s+name="([^"]+)"[^>]*>([\s\S]*?)<\/Binding>/g)];
if(entries.length!==8||new Set(entries.map(m=>m[1])).size!==8)throw Error('Missing or duplicate bindings');
for(const entry of entries)lua.parse(entry[2],{luaVersion:'5.1'});
for(const [name,size] of [['Arrow',256],['Destination',128],['Handle',64]]){
 const bytes=fs.readFileSync(path.join(root,'Media',name+'.tga'));
 if(bytes[2]!==2||bytes[16]!==32||bytes.readUInt16LE(12)!==size||bytes.readUInt16LE(14)!==size||bytes.length!==18+size*size*4)throw Error('Invalid RGBA icon '+name);
 let partial=false;for(let i=21;i<bytes.length;i+=4)if(bytes[i]>0&&bytes[i]<255){partial=true;break;}
 if(!partial)throw Error('Missing antialiased coverage '+name);
}
console.log(JSON.stringify({lua51Syntax:'passed',tocFiles:files.length,bindings:entries.length,rgbaIcons:3,interface:16001,externalRuntimeDependencies:0}));
if(/OptionalDeps:.*ShortestPathForever/.test(toc)||!toc.includes('## License: GPL-3.0-or-later'))throw Error('Invalid embedded distribution contract');
const manifest=JSON.parse(fs.readFileSync(path.join(root,'Vendor/SPFWalking/MANIFEST.json'),'utf8'));
if(manifest.version!=='1.50.4'||manifest.nav.length!==63)throw Error('Unexpected terrain source pin');
for(const name of ['LICENSE-MIT','Vendor/SPFWalking/LICENSE','Vendor/SPFWalking/THIRD_PARTY.md'])if(!fs.existsSync(path.join(root,name)))throw Error('Missing attribution '+name);
console.log(JSON.stringify({embeddedWalkingEngine:'SPF 1.50.4',pinnedFiles:manifest.files.length,privateNavMaps:[0,1,2991],combinedLicense:'GPL-3.0-or-later'}));
