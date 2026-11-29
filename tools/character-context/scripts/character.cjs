const fs = require('node:fs');
const path = require('node:path');
const zlib = require('node:zlib');
const root = path.resolve(__dirname, '..');
const {config} = require('../../local-config.cjs');
const fallback = path.join(root, 'data', 'latest-fdj.json');

// Parse only a quoted Lua string, never evaluate Lua or user input.
function luaString(literal) {
  const chunks = [];
  for (let i = 1; i < literal.length - 1; i++) {
    if (literal[i] !== '\\') {
      const ch=String.fromCodePoint(literal.codePointAt(i));chunks.push(Buffer.from(ch));i+=ch.length-1;continue;
    }
    const c = literal[++i];
    const named = {n:10,r:13,t:9,a:7,b:8,f:12,v:11,'\\':92,'"':34,"'":39};
    if (c in named) { chunks.push(Buffer.from([named[c]])); continue; }
    if (/\d/.test(c)) {
      let digits = c;
      while (digits.length < 3 && /\d/.test(literal[i+1] || '')) digits += literal[++i];
      const byte = Number(digits); if (byte > 255) throw Error('Invalid Lua byte');
      chunks.push(Buffer.from([byte])); continue;
    }
    if (c === '\n') { chunks.push(Buffer.from([10])); continue; }
    if (c === '\r') { if (literal[i+1] === '\n') i++; chunks.push(Buffer.from([10])); continue; }
    throw Error(`Unsupported Lua escape: ${c}`);
  }
  return Buffer.concat(chunks).toString('utf8');
}
function stringField(text, key) {
  const m = text.match(new RegExp('\\["'+key+'"\\]\\s*=\\s*("(?:\\\\[\\s\\S]|[^"\\\\])*")'));
  return m ? luaString(m[1]) : null;
}
function decodeFDJ(raw) {
  const m = raw.match(/FDJ3\.([A-Za-z0-9_-]+)\.([a-z0-9]+)/i);
  if (!m) throw Error('Complete FDJ3 code not found');
  const buf = zlib.inflateRawSync(Buffer.from(m[1], 'base64url'), {maxOutputLength:16*1024*1024});
  let a=1,b=0;for(const x of buf){a=(a+x)%65521;b=(b+a)%65521;}
  if (((b*65536+a)>>>0).toString(36) !== m[2]) throw Error('FDJ3 checksum mismatch');
  return JSON.parse(buf.toString('utf8'));
}
function readSources() {
  const sources=[], warnings=[];
  const file=path.join(config.characterSavedVariables,'ForeverCharacterContext.lua');
  if(fs.existsSync(file)) {
    try {
      const text=fs.readFileSync(file,'utf8');
      const json=stringField(text,'snapshotJson');
      if(!json)throw Error('No snapshotJson saved yet');
      const data=JSON.parse(json);
      if(data.character?.name!==config.character)throw Error('Unexpected character name');
      const bank=stringField(text,'bankSnapshotJson');
      if(!data.bank && bank)data.bank=JSON.parse(bank);
      const lastError=stringField(text,'lastError');
      if(lastError)warnings.push({source:file,lastCaptureError:lastError});
      sources.push({type:'character-addon',file,at:data.capturedAt,data});
    } catch(e){warnings.push({source:file,error:e.message});}
  }
  if(fs.existsSync(fallback)) {
    try { const data=JSON.parse(fs.readFileSync(fallback,'utf8'));
      if(data.name!==config.character)throw Error('Unexpected FDJ character name');
      sources.push({type:'fdj-export',file:fallback,at:data.exportedAt,data});
    }catch(e){warnings.push({source:fallback,error:e.message});}
  }
  sources.sort((a,b)=>b.at-a.at);
  return {sources,warnings};
}
function describe(s) {
  return {type:s.type,file:s.file,capturedAt:s.at,
    capturedAtKST:new Date(s.at*1000).toLocaleString('sv-SE',{timeZone:'Asia/Seoul'}),
    ageMinutes:Math.max(0,Math.round((Date.now()/1000-s.at)/60)),
    stale:Date.now()/1000-s.at>config.staleAfterMinutes*60};
}
function result(mode,arg) {
  const {sources,warnings}=readSources();
  const addon=sources.find(s=>s.type==='character-addon'), fdj=sources.find(s=>s.type==='fdj-export');
  const latest=sources[0];
  const base={sources:sources.map(describe),warnings,live:false,
    refresh:'Game /reload, logout or normal exit writes SavedVariables; /fcc alone does not flush to disk.'};
  if(!latest)return {...base,available:false,reason:'No snapshot saved. Enable ForeverCharacterContext, log in and /reload.'};
  const a=addon?.data, f=fdj?.data;
  if(mode==='full')return {...base,addon:a,fdj:f};
  if(mode==='quest') {
    const id=Number(arg), active=a?.quests?.find(q=>q.questID===id);
    const fdjRow=f?.dungeons?.flatMap(d=>d.quests||[]).find(q=>q.id===id);
    return {...base,questID:id,characterRecord:a?{
      active:active||null,inLog:Array.isArray(a.quests)?Boolean(active):null,
      completed:Array.isArray(a.completedQuests)?a.completedQuests.includes(id):null,
      errors:a.errors,capturedAt:addon.at}:null,
      fdjRecord:f?{row:fdjRow||null,inLog:f.inLog?.includes(id)||false,
        completed:f.completed?.includes(id)||false,coverage:'Dungeon-related quests only; absence is inconclusive.',capturedAt:fdj.at}:null};
  }
  if(mode==='item') {
    const id=Number(arg), matches=[];
    for(const b of a?.bags||[])for(const i of b.items||[])if(i.itemID===id)matches.push({bagID:b.bagID,...i});
    const bank=[];for(const b of a?.bank?.bags||[])for(const i of b.items||[])if(i.itemID===id)bank.push({bagID:b.bagID,...i});
    return {...base,itemID:id,inventoryAvailable:Array.isArray(a?.bags),bags:matches,
      bagCount:matches.reduce((n,i)=>n+(i.count||0),0),equipment:a?.equipment?.filter(i=>i.itemID===id)||[],
      bank:{capturedAt:a?.bank?.capturedAt||null,items:bank},errors:a?.errors||null};
  }
  if(mode==='dungeon')return {...base,record:f?.dungeons?.find(d=>[d.name,d.label,d.slug].some(n=>n?.toLowerCase()===arg.toLowerCase()))||null,
    runs:f?.runs?.filter(r=>r.dungeon?.toLowerCase()===arg.toLowerCase())||[],
    encounters:a?.encounters?.filter(e=>e.instance?.toLowerCase()===arg.toLowerCase())||[],
    characterQuestSource:a?describe(addon):null,note:'Dungeon summaries are from the FDJ export. Compare quest IDs with the newer character record when present. Standalone encounter history starts after recorder activation.'};
  const current=latest.type==='character-addon'?a.character:{name:f.name,level:f.level,classToken:f.classToken,raceToken:f.raceToken,realm:f.realm,faction:f.faction};
  return {...base,available:true,character:current,location:latest.type==='character-addon'?a.location:null,
    characterAddonInstalled:fs.existsSync(path.join(config.gameRoot,'Interface/AddOns/ForeverCharacterContext/ForeverCharacterContext.toc')),
    characterAddonSaved:Boolean(a),coverage:a?{equipment:Array.isArray(a.equipment),bags:Array.isArray(a.bags),
      activeQuests:Array.isArray(a.quests),completedQuests:Array.isArray(a.completedQuests),talents:Boolean(a.talents),
      bankCapturedAt:a.bank?.capturedAt||null,errors:a.errors,details:a.coverage}:null,
    activeQuests:latest.type==='character-addon'?a.quests?.map(q=>({id:q.questID,title:q.title,complete:q.complete})):f.inLog,
    note:a?'Local saved snapshot; not live.':'Using old FDJ export fallback: inventory, location and general prerequisite completion are unknown.'};
}
if(require.main===module) {
  try {
    const [mode='status',...rest]=process.argv.slice(2);
    if(mode==='import') {
      const data=decodeFDJ(fs.readFileSync(rest.join(' '),'utf8'));
      if(data.name!==config.character)throw Error(`Character mismatch: ${data.name}`);
      if(fs.existsSync(fallback)&&JSON.parse(fs.readFileSync(fallback,'utf8')).exportedAt>data.exportedAt)throw Error('Refusing to replace a newer export');
      fs.mkdirSync(path.dirname(fallback),{recursive:true});fs.writeFileSync(fallback,JSON.stringify(data,null,2));
      console.log(JSON.stringify({imported:true,name:data.name,level:data.level,exportedAt:data.exportedAt}));
    } else {
      if(!['status','full','quest','item','dungeon'].includes(mode))throw Error('Use status, full, quest ID, item ID, dungeon NAME or import FILE');
      if(['quest','item'].includes(mode)&&!/^\d+$/.test(rest[0]||''))throw Error('Numeric ID required');
      console.log(JSON.stringify(result(mode,rest.join(' ')),null,2));
    }
  }catch(e){console.error(e.message);process.exitCode=1;}
}
module.exports={luaString,stringField,decodeFDJ,result};
