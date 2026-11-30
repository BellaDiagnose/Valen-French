// The reviewed HTML is the canonical bundled interface. Never fetch a remote UI at runtime.
const fs=require('node:fs'),path=require('node:path'),root=path.join(__dirname,'..');
let html=fs.readFileSync(path.join(root,'docs/Bella_Valen_Full_App_Prototype.html'),'utf8');
html=html.replace('E.seedDemo(db.profiles.Bella,M);','').replace('if(p.events.length>1500)p.events=p.events.slice(-1500);','').replaceAll('Key 仅本次打开使用。','iOS Key 保存在设备 Keychain。').replace('填写 API Key，仅本次打开使用','填写 API Key；已保存时可保留原值');
// Use the same planner implementation on both platforms.
let planner=fs.readFileSync(path.join(root,'miniprogram/learning/planner.js'),'utf8');
planner=planner.replace("module.exports=(function(){const g={BVEngine:require('./engine')};",'(function(g){').replace('return g.BVPlanner;})();','})(globalThis);');
const start=html.indexOf("(function(g){\n'use strict';\nconst E=g.BVEngine,ids="),end=html.indexOf('})(globalThis);',start);
if(start<0||end<0)throw Error('Planner script not found');
html=html.slice(0,start)+planner+html.slice(end+'})(globalThis);'.length);
fs.writeFileSync(path.join(root,'ios/ValenFrench/Resources/LearningApp.html'),html);
