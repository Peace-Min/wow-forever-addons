// Real pinned terrain + original search code; only game encoding, timer and UI APIs are simulated.
const fs=require('node:fs'),zlib=require('node:zlib');
const {lua,lauxlib,lualib,to_luastring,to_jsstring}=require('fengari');
const L=lauxlib.luaL_newstate();lualib.luaL_openlibs(L);
function run(code,name){const data=Buffer.from(code);if(lauxlib.luaL_loadbuffer(L,data,data.length,to_luastring(name))!==lua.LUA_OK||lua.lua_pcall(L,0,0,0)!==lua.LUA_OK)throw Error(to_jsstring(lua.lua_tostring(L,-1)));}
function bind(name,fn){lua.lua_pushjsfunction(L,fn);lua.lua_setglobal(L,to_luastring(name));}
let decodes=0;
bind('NativeDecode',s=>{const input=Buffer.from(lauxlib.luaL_checklstring(s,1));const out=Buffer.from(input.toString('ascii'),'base64');lua.lua_pushlstring(s,out,out.length);return 1;});
bind('NativeInflate',s=>{decodes++;const out=zlib.inflateSync(Buffer.from(lauxlib.luaL_checklstring(s,1)));lua.lua_pushlstring(s,out,out.length);return 1;});
bind('NativeClock',s=>{lua.lua_pushnumber(s,performance.now());return 1;});
const testFile=process.argv[2]||'tests/routing.lua';
run(fs.readFileSync(testFile,'utf8'),'@'+testFile);
if(decodes===0)throw Error('Real terrain was never decompressed');
console.log(JSON.stringify({realTerrainDecodes:decodes,engine:'SPF 1.53.2',host:'Fengari + Node zlib; no game client'}));
