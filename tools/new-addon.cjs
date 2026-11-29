const fs=require('node:fs'),path=require('node:path');
const root=path.resolve(__dirname,'..');const name=process.argv[2];
if(!/^[A-Za-z][A-Za-z0-9]{2,49}$/.test(name||''))throw Error('Use an ASCII addon name, 3-50 letters/digits, starting with a letter');
const target=path.join(root,'addons',name);if(fs.existsSync(target))throw Error('Addon already exists');
const files={
 'README.md':`# ${name}\n\nWoW Forever custom addon.\n\nPlan: wiki/Design.md; QA: wiki/QA.md.\n\nLicense: MIT.\n`,
 'AGENTS.md':'Follow ../../AGENTS.md. Keep pure logic separate from game APIs. Update design, tests, QA and changelog together.\n',
 'wiki/Design.md':'# 기획\n\n## 문제와 사용자 동작\n\n작성 필요.\n\n## 수용 기준\n\n작성 필요.\n\n## 제외 범위\n\n작성 필요.\n',
 'wiki/QA.md':'# QA\n\n상태: 구현 전. TOC/Lua 정적 검사와 실제 기능 시험을 구분합니다. 실클라이언트 검증은 미수행입니다.\n',
 'package.json':JSON.stringify({name:name.toLowerCase()+'-dev',version:'0.1.0',private:true,scripts:{check:`node ../../tools/check-addon.cjs addon/${name}`}},null,2)+'\n',
 [`addon/${name}/${name}.toc`]:`## Interface: 16001\n## Title: ${name}\n## Author: Peace-Min\n## Version: 0.1.0\n## License: MIT\n\nMain.lua\n`,
 [`addon/${name}/Main.lua`]:'-- Add event handlers and pure modules only after acceptance criteria are written.\nlocal addonName, NS = ...\n',
 [`addon/${name}/LICENSE`]:fs.readFileSync(path.join(root,'LICENSE'),'utf8'),
 [`addon/${name}/CHANGELOG.md`]:'# 0.1.0\n\n- Scaffold only; no gameplay feature implemented.\n',
};
for(const [relative,content] of Object.entries(files)){const file=path.join(target,relative);fs.mkdirSync(path.dirname(file),{recursive:true});fs.writeFileSync(file,content);}
console.log('Created addons/'+name+'. Write the plan, then npm install --package-lock-only and npm run verify. Static-only scaffold has no functional QA yet.');
