const fs=require('node:fs'),path=require('node:path');
const root=path.resolve(__dirname,'..');const failures=[];
const ignore=new Set(['.git','node_modules','backups','dist','.local','data']);
const sensitive=[/C:[\\/]Users[\\/][^\s"'`]+/i,/WTF[\\/]Account[\\/]\d{5,}/i,/Player-\d+-[A-F0-9]{8}/i,/(?:ghp|gho)_[A-Za-z0-9]{30,}/];
function walk(dir){for(const entry of fs.readdirSync(dir,{withFileTypes:true})){
 if(ignore.has(entry.name))continue;const file=path.join(dir,entry.name),rel=path.relative(root,file).replaceAll('\\','/');
 if(rel==='config/local.json'||rel==='addons/TrailCanvas/addon/TrailCanvas/Core/Main.lua')continue;
 if(entry.isDirectory()){if(['WTF','SavedVariables'].includes(entry.name))failures.push(rel);else walk(file);continue;}
 if(/\.(?:lua|cjs|md|json|txt|yml|ps1|toc)$/.test(file)){
  const text=fs.readFileSync(file,'utf8');if(sensitive.some(pattern=>pattern.test(text)))failures.push(rel);
 }
}}
walk(root);if(failures.length)throw Error('Review public-source content: '+[...new Set(failures)].join(', '));
console.log('Public-source audit passed: no detected machine-user paths, numeric account paths, player GUIDs or GitHub tokens. Heuristic audit, not a complete secret detector.');
