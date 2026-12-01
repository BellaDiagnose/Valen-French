// The reviewed HTML is the canonical bundled interface. Never fetch a remote UI at runtime.
const fs=require('node:fs'),path=require('node:path'),root=path.join(__dirname,'..');

let html=fs.readFileSync(path.join(root,'docs/Bella_Valen_Full_App_Prototype.html'),'utf8');

html=html
  .replace('E.seedDemo(db.profiles.Bella,M);','')
  .replace('if(p.events.length>1500)p.events=p.events.slice(-1500);','')
  .replaceAll('Key 仅本次打开使用。','iOS Key 保存在设备 Keychain。')
  .replace('填写 API Key，仅本次打开使用','填写 API Key；已保存时可保留原值');

// 学习数据以 miniprogram/core 为唯一真源：整段替换原型里的内嵌快照，
// 避免 HTML 与内核出现第二份数据。commit 字段保留原型里的基线标记。
const W = require(path.join(root, 'miniprogram/core/words.js'));
const S = require(path.join(root, 'miniprogram/core/science.js'));
const dataLine = html.match(/^globalThis\.BVData=(\{.*\});$/m);
if (!dataLine) throw Error('BVData literal not found in prototype');
const baseline = (JSON.parse(dataLine[1]).commit) || '';
const inline = `globalThis.BVData=${JSON.stringify({words:W,science:S,commit:baseline})};`;
html = html.replace(dataLine[0], () => inline);

// Use the same planner implementation on both platforms.
let planner=fs.readFileSync(path.join(root,'miniprogram/core/planner.js'),'utf8');
planner=planner.replace("module.exports=(function(){const g={BVEngine:require('./engine')};",'(function(g){').replace('return g.BVPlanner;})();','})(globalThis);');
const start=html.indexOf("(function(g){\n'use strict';\nconst E=g.BVEngine,ids="),end=html.indexOf('})(globalThis);',start);
if(start<0||end<0)throw Error('Planner script not found');
html=html.slice(0,start)+planner+html.slice(end+'})(globalThis);'.length);

fs.writeFileSync(path.join(root,'ios/ValenFrench/Resources/LearningApp.html'),html);
console.log('✓ Resources/LearningApp.html ← prototype + core/{words,science,planner}');
