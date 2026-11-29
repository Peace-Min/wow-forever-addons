const fs=require('node:fs'),path=require('node:path');
const root=path.resolve(__dirname,'..');
const file=process.env.WOW_FOREVER_CONFIG?path.resolve(process.env.WOW_FOREVER_CONFIG):path.join(root,'config/local.json');
const configured=fs.existsSync(file);
const config=JSON.parse(fs.readFileSync(configured?file:path.join(root,'config/local.example.json'),'utf8'));
module.exports={root,file,configured,config};
