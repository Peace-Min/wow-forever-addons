const fs=require('node:fs');const {config,configured}=require('./local-config.cjs');
const fields=['gameRoot','addonsPath','characterSavedVariables','questieToc'];
console.log(JSON.stringify({node:process.versions.node,localConfig:configured,gameRequiredForOfflineQA:false,
 paths:Object.fromEntries(fields.map(k=>[k,{configured:configured&&Boolean(config[k]),exists:configured&&fs.existsSync(config[k]||'')}]))},null,2));
if(Number(process.versions.node.split('.')[0])<22)process.exitCode=1;
