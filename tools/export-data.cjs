#!/usr/bin/env node
// 把 miniprogram/core/{words,science}.js 的题库导出为 iOS 端读取的 Data.json。
// 数据只有这一份源：小程序 require 同一批模块，iOS 读这里生成的 JSON。
// 运行：node tools/export-data.cjs [--check]
const fs = require('node:fs');
const path = require('node:path');

const root = path.resolve(__dirname, '..');
const W = require(path.join(root, 'miniprogram/core/words.js'));
const S = require(path.join(root, 'miniprogram/core/science.js'));

const pick = (obj, keys) => {
  const out = {};
  for (const key of keys) if (obj[key] !== undefined) out[key] = obj[key];
  return out;
};

const word = (w, kind) => pick(w, ['id', 'fr', 'cn', 'pos', 'cat', 'unit', 'lesson', 'theme', 'example', 'exampleCn']);

const payload = {
  version: String(W.version || S.version || ''),
  checked: String(S.checked || ''),
  french: {
    sources: {
      enavant: { label: W.sources.enavant.label, words: W.sources.enavant.words.map((w) => word(w)) },
      simple: { label: W.sources.simple.label, words: W.sources.simple.words.map((w) => word(w)) },
    },
    verbs: W.verbs.map((v) => pick(v, ['id', 'name', 'cn', 'group', 'tenses'])),
    tenseNames: W.tenseNames,
    persons: W.persons,
    grammar: {
      enavant: {
        units: W.grammarEnavant.units.map((u) => pick(u, ['unit', 'theme', 'wordCount'])),
        points: W.grammarEnavant.points.map((p) => pick(p, ['title', 'cn', 'unit', 'theme'])),
        examples: W.grammarEnavant.examples.map((e) => pick(e, ['fr', 'cn', 'unit', 'theme'])),
      },
      simple: W.grammarSimple.map((l) => pick(l, ['lesson', 'level', 'stage', 'theme', 'topic', 'points'])),
    },
  },
  science: {
    bio: {
      units: S.bio.units.map((u) => pick(u, ['key', 'label', 'book'])),
      points: S.bio.points.map((p) => pick(p, ['id', 'unit', 'book', 'chapter', 'cn', 'en', 'defCn', 'defEn', 'keywords', 'lcTip'])),
    },
    chem: {
      units: S.chem.units.map((u) => pick(u, ['key', 'label', 'book'])),
      points: S.chem.points.map((p) => pick(p, ['id', 'unit', 'book', 'chapter', 'cn', 'en', 'defCn', 'defEn', 'keywords', 'lcTip'])),
    },
    formulaUnits: S.formulas.units.map((u) => pick(u, ['key', 'label', 'subject'])),
    formulas: S.formulas.formulas.map((f) => pick(f, ['id', 'unit', 'type', 'cn', 'en', 'expr', 'exprEn', 'formula', 'cond', 'condEn', 'noteCn', 'noteEn', 'keywords'])),
  },
};

const target = path.join(root, 'ios/ValenFrench/Resources/Data.json');
const json = JSON.stringify(payload);

if (process.argv.includes('--check')) {
  const current = fs.existsSync(target) ? fs.readFileSync(target, 'utf8') : '';
  if (current !== json) {
    console.error('Data.json 与 core 源不一致，请重新运行 node tools/export-data.cjs');
    process.exit(1);
  }
  console.log(`Data.json 与 core 源一致（${(json.length / 1024).toFixed(0)} KB）`);
  process.exit(0);
}

fs.mkdirSync(path.dirname(target), { recursive: true });
fs.writeFileSync(target, json);
const counts = {
  enavant: payload.french.sources.enavant.words.length,
  simple: payload.french.sources.simple.words.length,
  bio: payload.science.bio.points.length,
  chem: payload.science.chem.points.length,
  formulas: payload.science.formulas.length,
  verbs: payload.french.verbs.length,
};
console.log(`写入 ${path.relative(root, target)} · ${(json.length / 1024).toFixed(0)} KB`);
console.log(counts);
