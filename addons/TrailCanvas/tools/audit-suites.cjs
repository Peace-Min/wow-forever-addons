// Run every suite even after a failure. Red outcomes remain red in evidence and exit status.
const fs=require('node:fs'),path=require('node:path'),crypto=require('node:crypto'),{spawnSync}=require('node:child_process');
const root=path.resolve(__dirname,'..'),repo=path.resolve(root,'../..');
const out=path.resolve(process.argv[2]||path.join(repo,'.local/qa/audit-suites'));
fs.mkdirSync(out,{recursive:true});
const hash=f=>crypto.createHash('sha256').update(fs.readFileSync(f)).digest('hex');
const runtime=path.join(root,'addon/TrailCanvas/Core/Main.lua'),runtimeSha=hash(runtime);
const suites=[['run','RESULT'],['routing','ROUTING RESULT'],['original-fallback','ORIGINAL FALLBACK RESULT'],['audit-contracts','CONTRACT RESULT'],['audit-fallback','FALLBACK RESULT'],['audit-clearance','CLEARANCE RESULT'],['audit-terrain','EXTRA RESULT'],['audit-performance','PERFORMANCE RESULT']];
const native=process.env.QA_PYTHON,records=[];
const sanitize=s=>s.replaceAll(repo.replaceAll('\\','/'),'<workspace>').replaceAll(repo,'<workspace>').replace(/C:\\Program Files\\WindowsApps\\[^\r\n"]+/g,'<runtime>').replace(/C:\\Users\\[^\r\n"]+/g,'<local-path>');
for(const [name,sentinel]of suites){
 const file='tests/'+name+'.lua',start=Date.now();
 const args=native?[path.join(root,'tools/audit-native.py'),file]:name==='routing'||name==='audit-terrain'||name==='audit-performance'?['tools/test-routing.cjs',file]:[require.resolve('fengari-node-cli/src/lua-cli.js'),file];
 const before=hash(runtime),p=spawnSync(native||process.execPath,args,{cwd:root,encoding:'utf8',maxBuffer:16*1024*1024,timeout:600000});
 const stdout=sanitize(p.stdout||''),stderr=sanitize(p.stderr||'');
 fs.writeFileSync(path.join(out,name+'.stdout.txt'),stdout);fs.writeFileSync(path.join(out,name+'.stderr.txt'),stderr);
 const success=stdout.split(/\r?\n/).some(l=>l.startsWith(sentinel+': '));
 const status=p.status===0&&!p.error&&!stderr.trim()&&success&&before===hash(runtime)?'PASS':'FAIL';
 const cases=stdout.split(/\r?\n/).filter(l=>/^(PASS |FAIL |ORACLE\t|BENCH\t|RETENTION\t)/.test(l));
 const row={suite:name,status,exitCode:p.status,error:p.error?.code||null,elapsedMs:Date.now()-start,sourceSha:hash(path.join(root,file)),runtimeSha:before,runtimeUnchanged:before===hash(runtime),sentinel:success,cases,stdoutSha:hash(path.join(out,name+'.stdout.txt')),stderrSha:hash(path.join(out,name+'.stderr.txt'))};
 records.push(row);console.log(JSON.stringify({suite:name,status,elapsedMs:row.elapsedMs,exitCode:p.status}));
}
fs.writeFileSync(path.join(out,'suites.json'),JSON.stringify({schema:1,completedAt:new Date().toISOString(),host:native?'native Lua 5.1 / lupa 2.6':'Fengari + Node zlib',runtimeSha,records},null,2));
if(records.some(r=>r.status!=='PASS'))process.exitCode=1;
