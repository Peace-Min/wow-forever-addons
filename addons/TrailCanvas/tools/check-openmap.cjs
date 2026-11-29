const fs=require('node:fs'),path=require('node:path'),crypto=require('node:crypto'),lua=require('luaparse');
const file=process.argv[2]||'D:/World of Warcraft/_forever_/Interface/AddOns/OpenMap/API.lua';
const code=fs.readFileSync(file,'utf8'),tree=lua.parse(code,{luaVersion:'5.1'});
const needed={IsStitched:0,CursorPosition:0,MapAt:2,MapFromWorld:3,CanvasFromWorldPos:3,ArtTopLevel:0};
const found={};
for(const statement of tree.body){
  const id=statement.identifier;
  if(statement.type==='FunctionDeclaration'&&id?.type==='MemberExpression'&&id.base?.name==='API') found[id.identifier.name]=statement.parameters.length;
}
for(const [name,arity] of Object.entries(needed)) if(found[name]!==arity) throw Error(`OpenMap public API mismatch: ${name}`);
if(!/local API\s*=\s*\{\s*major\s*=\s*1,\s*version\s*=\s*5\s*\}/.test(code))throw Error('Review changed OpenMap API version');
console.log(JSON.stringify({status:'passed',source:file,sha256:crypto.createHash('sha256').update(code).digest('hex'),major:1,version:5,functions:needed,scope:'installed source signatures only; not runtime or rendering QA'},null,2));
