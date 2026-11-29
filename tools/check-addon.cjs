const fs=require('node:fs'),path=require('node:path'),lua=require('luaparse');
const folder=path.resolve(process.argv[2]),name=path.basename(folder);
const toc=fs.readFileSync(path.join(folder,name+'.toc'),'utf8');
if(!/^## Interface: 16001\s*$/m.test(toc))throw Error('Expected Forever interface 16001');
let count=0;
for(const line of toc.split(/\r?\n/).filter(l=>l.trim()&&!l.startsWith('#'))){
 const relative=line.trim().replaceAll('\\','/');if(!relative.endsWith('.lua'))throw Error('Review non-Lua TOC input '+relative);
 const file=path.resolve(folder,relative);if(!file.startsWith(folder+path.sep))throw Error('TOC escaped addon');
 lua.parse(fs.readFileSync(file,'utf8'),{luaVersion:'5.1'});count++;
}
if(!fs.existsSync(path.join(folder,'LICENSE')))throw Error('Missing addon license');
console.log(JSON.stringify({addon:name,lua51:'passed',tocFiles:count}));
