const {spawnSync}=require('node:child_process');
const cli=require.resolve('fengari-node-cli/src/lua-cli.js');
const result=spawnSync(process.execPath,[cli,'tests/run.lua'],{encoding:'utf8'});
process.stdout.write(result.stdout||'');process.stderr.write(result.stderr||'');
// Fengari 0.1.0 can print a Lua exception yet return 0. Require the final success sentinel.
if(result.error||result.status!==0||!/^RESULT: \d+ tests passed; geometry fuzz cases: 1500; runtime errors: 0\s*$/m.test(result.stdout||'')||(result.stderr||'').trim())process.exit(1);
const routing=spawnSync(process.execPath,['tools/test-routing.cjs'],{encoding:'utf8'});
process.stdout.write(routing.stdout||'');process.stderr.write(routing.stderr||'');
if(routing.error||routing.status!==0||!/^ROUTING RESULT: \d+ tests passed\s*$/m.test(routing.stdout||'')||(routing.stderr||'').trim())process.exit(1);

for(const [file,sentinel,real] of [['tests/original-fallback.lua','ORIGINAL FALLBACK RESULT',false],['tests/audit-contracts.lua','CONTRACT RESULT',false],['tests/audit-fallback.lua','FALLBACK RESULT',false],['tests/audit-clearance.lua','CLEARANCE RESULT',false],['tests/audit-terrain.lua','EXTRA RESULT',true]]){
 const extra=spawnSync(process.execPath,real?['tools/test-routing.cjs',file]:[cli,file],{encoding:'utf8'});
 process.stdout.write(extra.stdout||'');process.stderr.write(extra.stderr||'');
 if(extra.error||extra.status!==0||!(extra.stdout||'').split(/\r?\n/).some(line=>line.startsWith(sentinel+': ')&&line.endsWith('tests passed'))||(extra.stderr||'').trim())process.exit(1);
}
