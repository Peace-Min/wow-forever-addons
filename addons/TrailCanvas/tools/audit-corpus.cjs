const fs=require('node:fs'),path=require('node:path'),{spawnSync}=require('node:child_process');
const root=path.resolve(__dirname,'..'),repo=path.resolve(root,'../..');
const [oldArg,newArg,outArg]=process.argv.slice(2);if(!outArg||!process.env.QA_PYTHON)throw Error('Usage: QA_PYTHON=<python> audit-corpus.cjs OLD_RESULTS NEW_RESULTS OUTPUT_JSONL');
const old=JSON.parse(fs.readFileSync(path.resolve(oldArg),'utf8')),current=JSON.parse(fs.readFileSync(path.resolve(newArg),'utf8'));
const cases=current.records.map(r=>{const prior=old.records.find(x=>x.id===r.id);return{id:r.id,map:r.map,zone:r.zone,oldExpected:prior?.expected,oldStatus:prior?.status,oldFrom:prior?.from,oldTo:prior?.to,newExpected:r.expected,newStatus:r.status,newFrom:r.from,newTo:r.to};});
function lua(v){if(v==null)return'nil';if(typeof v==='string')return JSON.stringify(v);if(typeof v==='number'||typeof v==='boolean')return String(v);if(Array.isArray(v))return'{'+v.map(lua).join(',')+'}';return'{'+Object.entries(v).map(([k,x])=>'['+JSON.stringify(k)+']='+lua(x)).join(',')+'}';}
const scratch=path.join(repo,'.local/qa/oracle-provenance.lua'),out=path.resolve(outArg);fs.writeFileSync(out,'');
fs.writeFileSync(scratch,'AuditInputs='+lua(cases)+'\n'+fs.readFileSync(path.join(root,'tests/audit-oracles.lua'),'utf8'));
const p=spawnSync(process.env.QA_PYTHON,[path.join(root,'tools/audit-native.py'),scratch],{cwd:root,encoding:'utf8',env:{...process.env,AUDIT_SCENARIO_OUTPUT:out},timeout:120000,maxBuffer:1024*1024});
process.stdout.write(p.stdout||'');process.stderr.write(p.stderr||'');if(p.status!==0||p.error||!p.stdout?.includes('ORACLE PROVENANCE RESULT: 300 old/new pairs'))process.exitCode=1;
