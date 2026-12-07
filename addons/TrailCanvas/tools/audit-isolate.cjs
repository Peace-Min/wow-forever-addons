// Re-run known failed assertions in fresh VMs; do not weaken or rewrite assertions.
const fs=require('node:fs'),path=require('node:path'),crypto=require('node:crypto'),{spawnSync}=require('node:child_process');
const root=path.resolve(__dirname,'..'),repo=path.resolve(root,'../..'),out=path.resolve(process.argv[2]||path.join(repo,'.local/qa/isolated.json'));
if(!process.env.QA_PYTHON)throw Error('QA_PYTHON is required');
const hash=s=>crypto.createHash('sha256').update(s).digest('hex');
const original=fs.readFileSync(path.join(root,'tests/routing.lua'),'utf8');
const names=['real terrain route or fail-closed endpoint check: Stormwind gate to cathedral','Moonglade terrain route accepts the recorded four-yard directed descent','long inter-zone terrain route computes without the old point limit'];
const rows=[];
for(const [index,name]of names.entries()){
 const modified=original.replace('local function test(name,fn)','local function test(name,fn)\n if name~='+JSON.stringify(name)+' then return end')
  .replace("else failed=failed+1;print('FAIL '..name..': '..tostring(reason)) end", "else failed=failed+1;print('FAIL '..name..': '..tostring(reason)) end\n print('ISOLATED CASE COMPLETE');error('isolated case captured; stop before unrelated setup')");
 const file=path.join(repo,'.local/qa/isolated-'+index+'.lua');fs.writeFileSync(file,modified);
 const p=spawnSync(process.env.QA_PYTHON,[path.join(root,'tools/audit-native.py'),file],{cwd:root,encoding:'utf8',timeout:120000,maxBuffer:1024*1024});
 const lines=(p.stdout||'').split(/\r?\n/).filter(s=>/^(PASS |FAIL |ISOLATED CASE COMPLETE|ROUTING FAILURE:|HOST SLICES)/.test(s));
 rows.push({name,host:'fresh native Lua 5.1 VM',originalSourceSha:hash(original),instrumentedSourceSha:hash(modified),change:'Skip other named test functions and deliberately stop immediately after selected wrapper completes; selected assertions unchanged',runtimeSha:hash(fs.readFileSync(path.join(root,'addon/TrailCanvas/Core/Main.lua'))),exitCode:p.status,result:lines.find(s=>s.startsWith('FAIL '))&&lines.includes('ISOLATED CASE COMPLETE')?'FAIL':'UNEXPECTED',lines,termination:'Deliberate diagnostic error after selected assertion, before unrelated setup or final suite assertions'});
}
fs.writeFileSync(out,JSON.stringify({schema:1,records:rows},null,2));console.log(JSON.stringify(rows.map(({name,result,exitCode})=>({name,result,exitCode}))));
// Diagnostic collector succeeds only if each independently retained regression is reproduced.
if(rows.some(r=>r.result!=='FAIL'||r.exitCode!==1))process.exitCode=1;
