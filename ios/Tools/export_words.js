#!/usr/bin/env node
/**
 * 把小程序学习内核的数据模块导出为 iOS 用的 Words.json / Science.json
 *
 *   node ios/Tools/export_words.js
 *
 * 唯一数据源：miniprogram/core/{words,science}.js
 * 输出：      ios/ValenFrench/Resources/{Words,Science}.json
 *
 * core/words.js 与 core/science.js 的对象结构已与两份 JSON 完全一致，
 * 本脚本只做序列化与统计，不再从页面目录拼装数据。
 * iOS 端 WordBank / ScienceBank 直接解码，端上无需改代码。
 */
const fs = require('fs');
const path = require('path');

const root = path.resolve(__dirname, '../..');
const core = path.join(root, 'miniprogram/core');

const W = require(path.join(core, 'words.js'));
const S = require(path.join(core, 'science.js'));

const emit = (rel, data) => {
  const target = path.join(root, rel);
  fs.writeFileSync(target, JSON.stringify(data));
  return { target, kb: (fs.statSync(target).size / 1024).toFixed(0) };
};

const words = emit('ios/ValenFrench/Resources/Words.json', W);
console.log(`✓ ${words.target} (${words.kb}KB)`);
console.log(
  `  词条：En Avant ${W.sources.enavant.words.length} / 简明法语 ${W.sources.simple.words.length}`
);
console.log(
  `  动词 ${W.verbs.length}（五时态）· 词卡变位 ${Object.keys(W.conjugations).length} · ` +
    `语法 ${W.grammarSimple.length} 课 · 知识点 ${W.grammarEnavant.points.length} 条 / ` +
    `${W.grammarEnavant.units.length} 单元`
);

const science = emit('ios/ValenFrench/Resources/Science.json', S);
console.log(`✓ ${science.target} (${science.kb}KB)`);
console.log(
  `  科学：生物 ${S.bio.points.length} / 化学 ${S.chem.points.length} / ` +
    `公式 ${S.formulas.formulas.length} 条`
);
