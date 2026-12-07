// Publish sanitized, hash-bound evidence. This tool never changes verdicts or Review.md.
const fs=require('node:fs'),path=require('node:path'),crypto=require('node:crypto'),{spawnSync}=require('node:child_process');
const root=path.resolve(__dirname,'..'),repo=path.resolve(root,'../..');
const [regionsArg,suitesArg,semanticsArg]=process.argv.slice(2);
if(!semanticsArg)throw Error('Usage: audit-report.cjs REGION_DIRECTORY SUITE_DIRECTORY SEMANTICS_JSON');
const reportRoot=path.resolve(process.argv[5]||path.join(root,'wiki/qa-audit'));
const regionsDir=path.resolve(regionsArg),suiteDir=path.resolve(suitesArg),out=path.join(reportRoot,'evidence');
fs.mkdirSync(out,{recursive:true});
const read=p=>JSON.parse(fs.readFileSync(p,'utf8')),hash=p=>crypto.createHash('sha256').update(fs.readFileSync(p)).digest('hex');
const regions=read(path.join(regionsDir,'results.json')),run=read(path.join(regionsDir,'run.json')),suites=read(path.join(suiteDir,'suites.json'));
const runtime=hash(path.join(root,'addon/TrailCanvas/Core/Main.lua'));
const build=spawnSync(process.execPath,[path.join(root,'tools/build.cjs')],{encoding:'utf8'});
if(build.status!==0||hash(path.join(root,'addon/TrailCanvas/Core/Main.lua'))!==runtime)throw Error('Preferred sources do not reproduce the audited runtime; rebuild and rerun tests');
if(run.sources['addon/TrailCanvas/Core/Main.lua']!==runtime||suites.runtimeSha!==runtime||regions.records.some(r=>r.runtimeSha!==runtime))throw Error('Runtime provenance mismatch');
const inputs=Object.entries(run.sources).map(([file,sha256])=>({file,sha256,currentSha:hash(path.join(root,file))}));
if(inputs.some(x=>x.sha256!==x.currentSha))throw Error('Recorded source changed; rerun audit instead of rewriting provenance');
for(const name of ['results.json','run.json','inventory.json'])fs.copyFileSync(path.join(regionsDir,name),path.join(out,'regions-'+name));
fs.copyFileSync(path.resolve(semanticsArg),path.join(out,'semantics.json'));
fs.copyFileSync(path.join(suiteDir,'suites.json'),path.join(out,'suites.json'));
for(const name of fs.readdirSync(suiteDir).filter(n=>/\.(stdout|stderr)\.txt$/.test(n)))fs.copyFileSync(path.join(suiteDir,name),path.join(out,name));
const catalog=[];
for(const suite of suites.records){
 let index=0;
 for(const line of suite.cases){
  if(/^(PASS |FAIL )/.test(line))catalog.push({id:suite.suite+'-'+String(++index).padStart(3,'0'),layer:'unit-or-integration',suite:suite.suite,status:line.startsWith('PASS ')?'PASS':'FAIL',name:line.slice(5),source:'tests/'+suite.suite+'.lua',sourceSha:suite.sourceSha,host:suites.host,runtimeSha:runtime});
  else if(line.startsWith('BENCH\t')){const [,name,phase,points,elapsedMs,slices,p95,max,heapKiB,result]=line.split('\t');catalog.push({id:'BENCH-'+name+'-'+phase,layer:'host-performance',suite:suite.suite,status:result==='success'?'PASS':'FAIL',name,phase,points:+points,elapsedMs:+elapsedMs,slices:+slices,p95Ms:+p95,maxMs:+max,heapKiB:+heapKiB,result,source:'tests/audit-performance.lua'});}
 }
}
for(const r of regions.records)catalog.push({...r,layer:'regional-sample',source:'tests/audit-region.lua'});
catalog.push({id:'FUZZ-1201',layer:'geometry-fuzz',status:suites.records.find(s=>s.suite==='run').status,source:'tests/run.lua',seed:1201,iterations:1500,host:suites.host,note:'Lua RNG is host-dependent; 1500 iterations belong to one named unit test, not 1500 independent terrain routes.'});
catalog.push({id:'CANCEL-PERFORMANCE-20',layer:'host-cancellation',status:suites.records.find(s=>s.suite==='audit-performance').cases.some(s=>s.startsWith('RETENTION\t'))?'PASS':'UNVERIFIED',iterations:20,source:'tests/audit-performance.lua'});
fs.writeFileSync(path.join(out,'cases.json'),JSON.stringify({schema:1,notes:'PASS means the named assertion passed; safe refusal/diagnostic tests are not successful route generation. Regional differential statuses are never changed to PASS by this report.',records:catalog},null,2));
const quote=v=>'"'+String(v??'').replaceAll('"','""')+'"';
fs.writeFileSync(path.join(out,'regions.csv'),'id,zone,map,name,pattern,status,expected,points,reason,baselinePoints,baselineGeometryOK,geometryOK,orderStable,from,to\n'+regions.records.map(r=>[r.id,r.zone,r.map,r.name,r.pattern,r.status,r.expected,r.points,r.reason,r.baselinePoints,r.baselineGeometryOK,r.geometryOK,r.orderStable,JSON.stringify(r.from),JSON.stringify(r.to)].map(quote).join(',')).join('\n')+'\n');
const lines=['# 시험 사례 목록','','판정 원문은 [cases.json](evidence/cases.json), 지역별 입력·결과는 [regions.csv](evidence/regions.csv), suite 종료 코드와 sentinel은 [suites.json](evidence/suites.json)에 있다. FAIL을 숨기거나 거절을 경로 생성 성공으로 세지 않는다.','','| 시험 | 판정 | 사례 |','|---|---|---|'];
for(const c of catalog.filter(c=>c.layer==='unit-or-integration'))lines.push('| '+c.id+' | '+c.status+' | '+c.name.replaceAll('|','\\|')+' |');
lines.push('','## 지역 표본 50 × 6','','| 지역 | map | LOCAL-FWD | LOCAL-REV | UNKNOWN-Z | OFFSET | REGION-FWD | REGION-REV |','|---|---|---|---|---|---|---|---|');
for(const zone of [...new Set(regions.records.map(r=>r.zone))]){const rs=regions.records.filter(r=>r.zone===zone);lines.push('| '+rs[0].name+' ('+zone+') | '+rs[0].map+' | '+['LOCAL-FWD','LOCAL-REV','UNKNOWN-Z','OFFSET','REGION-FWD','REGION-REV'].map(p=>rs.find(r=>r.id===p+'-'+zone)?.status||'MISSING').join(' | ')+' |');}
lines.push('','Fuzz 1,500회(seed1201)와 비용 oracle50개(seed20261206)는 지역 표본300건과 별도 분모다. 모든 실제 좌표쌍, 모든 던전, 실클라이언트 충돌을 검증한 것이 아니다.');
fs.writeFileSync(path.join(reportRoot,'Cases.md'),lines.join('\n')+'\n');
const reportPrefix=path.relative(root,reportRoot).replaceAll('\\','/');
const preferred=['src/Main.lua',...['Core','UI'].flatMap(dir=>fs.readdirSync(path.join(root,'addon/TrailCanvas',dir)).filter(n=>n.endsWith('.lua')&&n!=='Main.lua').map(n=>'addon/TrailCanvas/'+dir+'/'+n))];
const extraInputs=[...new Set(['tools/audit-suites.cjs','tools/audit-report.cjs','tools/audit-corpus.cjs','tools/audit-isolate.cjs','tests/audit-oracles.lua',...preferred,'addon/TrailCanvas/Vendor/SPFWalking/MANIFEST.json',...['Report.md','Cases.md','Plan.md'].map(n=>reportPrefix+'/'+n)])].map(file=>({file,sha256:hash(path.join(root,file))}));
const artifacts=fs.readdirSync(out).filter(n=>n!=='manifest.json').sort().map(file=>({file,sha256:hash(path.join(out,file))}));
fs.writeFileSync(path.join(out,'manifest.json'),JSON.stringify({schema:1,generatedAt:new Date().toISOString(),runtimeSha:runtime,sourceState:run.policy==='checked-then-original'?'unreleased beta.21 candidate; checked-then-original policy; review pending':'unreleased beta.20 candidate; strict-only policy; product NO-GO',inputs,extraInputs,artifacts,notes:'The independent reviewer owns Review.md. This manifest cannot certify a review verdict. All region and suite runs use the same runtime bytes.'},null,2));
console.log(JSON.stringify({regional:regions.counts,suites:suites.records.map(r=>({suite:r.suite,status:r.status})),catalogCases:catalog.length,runtimeSha:runtime}));
