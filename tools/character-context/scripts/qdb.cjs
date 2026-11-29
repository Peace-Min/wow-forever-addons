const fs = require('fs');
const zlib = require('zlib');
const path = require('node:path');
const {config} = require('../../local-config.cjs');
const toc = fs.readFileSync(config.questieToc, 'utf8');
const metadata = new Map([...toc.matchAll(/^## ([^:]+): (.*)$/gm)].map(m => [m[1], m[2].trim()]));
function stored(key) {
  const s = metadata.get(key);
  if (!s) return null;
  if (s.startsWith('~')) return Array.from({length: Number(s.match(/\d+/)[0])}, (_, i) => metadata.get(`${key}-${i+1}`)).join('');
  return s;
}
function cbor(b) {
  let p = 0;
  function r() {
    const h = b[p++], m = h >> 5, a = h & 31;
    if (m === 7) {
      if (a === 20) return false;
      if (a === 21) return true;
      if (a === 22 || a === 23) return null;
      if (a === 25) {
        const bits=b.readUInt16BE(p);p+=2;
        const sign=(bits&0x8000)?-1:1, exponent=(bits>>10)&31, fraction=bits&1023;
        return sign*(exponent===0?2**-14*(fraction/1024):exponent===31?(fraction?NaN:Infinity):2**(exponent-15)*(1+fraction/1024));
      }
      if (a === 26) { const x=b.readFloatBE(p);p+=4;return x; }
      if (a === 27) { const x=b.readDoubleBE(p);p+=8;return x; }
      throw Error(`Unsupported CBOR simple value ${a}`);
    }
    let n = a;
    if (a === 24) n = b[p++];
    else if (a === 25) { n = b.readUInt16BE(p); p += 2; }
    else if (a === 26) { n = b.readUInt32BE(p); p += 4; }
    else if (a === 27) {
      if (m === 7) { const x = b.readDoubleBE(p); p += 8; return x; }
      n = Number(b.readBigUInt64BE(p)); p += 8;
    }
    if (m === 0) return n;
    if (m === 1) return -1-n;
    if (m === 2 || m === 3) { const x = b.subarray(p,p+n).toString('utf8'); p += n; return x; }
    if (m === 4) return Array.from({length:n}, r);
    if (m === 5) { const o = {}; for (let i=0;i<n;i++) { const k=r(); o[k]=r(); } return o; }
    if (m === 7) return a === 22 ? null : a === 21;
    throw Error(`Unsupported CBOR ${h} at ${p}`);
  }
  return r();
}
function value(key, compressed=false) {
  const s=stored(key); if (!s) return null;
  let b=Buffer.from(s,'base64'); if(compressed)b=zlib.inflateSync(b); return cbor(b);
}
const at=(o,i)=>Array.isArray(o)?o[i-1]:o?.[i];
const locales={};
function name(type,id) {
  if(!locales[type]) {
    const ids=value(`X-${type}-IDS`,true);
    const block=value(`X-l10n-koKR-${type}`,true);
    locales[type]={ids,names:at(block,1)};
  }
  const l=locales[type], idx=l.ids.indexOf(id);
  return (idx>=0?at(l.names,idx+1):null)||value(`X-${type}-${id}-S`)?.[1];
}
function entity(type,id) {
  const fields={...value(`X-${type}-${id}-S`)};
  for(let f=2;f<=36;f++){const v=value(`X-${type}-${id}-${f}`);if(v!==null)fields[f]=v;}
  return {id,name:name(type,id),fields};
}
const [mode='quest',...args]=process.argv.slice(2);
const types={quest:'Quest',npc:'Npc',item:'Item',object:'Object'};
if(mode==='search') {
  const type=types[args[0]]; if(!type)throw Error('Use search quest|npc|item|object NAME');
  const needle=args.slice(1).join(' ').toLowerCase(); if(!needle)throw Error('Search text required');
  const ids=value(`X-${type}-IDS`,true);let found=0;
  for(const id of ids) {
    const ko=name(type,id)||'',en=value(`X-${type}-${id}-S`)?.[1]||'';
    if(`${ko} ${en}`.toLowerCase().includes(needle)) {
      console.log(JSON.stringify({id,name:ko,english:en}));if(++found>=50)break;
    }
  }
} else for(const arg of args) {
  const type=types[mode];const id=Number(arg);
  if(!type||!Number.isSafeInteger(id)||id<=0)throw Error('Use quest|npc|item|object ID or search TYPE NAME');
  const q=entity(type,id);
  if(type!=='Quest') {console.log(JSON.stringify(q));continue;}
  const starts=q.fields[2];
  q.starters=[];
  for(const [i,type] of [[1,'Npc'],[2,'Object'],[3,'Item']]) for(const sid of at(starts,i)||[]) {
    const e=entity(type,sid); q.starters.push({type,id:sid,name:e.name,spawns:e.fields[type==='Object'?4:7]});
  }
  console.log(JSON.stringify(q));
}
