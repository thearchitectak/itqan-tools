// فاحص MAXScript لمشروع ITQAN: يمنع الأخطاء التي لا يكتشفها إلا ماكس نفسه عند التحميل.
// التشغيل: node scripts/lint-maxscript.mjs [ملفات أو مجلدات]   (افتراضيًا plugins/max و plugins/max-pm)
// يُستدعى تلقائيًا من build-max-plugins.mjs، ويوقف البناء إن وُجد خطأ.
//
// القواعد (كل واحدة جاءت من خطأ حقيقي ظهر في ماكس):
//  R1  لا تُستعمل كلمة محجوزة أو ثابت اسمًا لمتغير أو مُدخل أو عدّاد (off, on, by, to, at, in, as, of, e, pi ...)
//  R2  لا يتطابق اسم محلي/مدخل/عدّاد مع اسم مُعامِل في البلجن ولو اختلفت حالة الأحرف (bw مع bW)
//  R3  لا case ... of ( 1: a; 2: b ) في سطر واحد بفواصل منقوطة — اكتب كل حالة في سطر
//  R4  ترتيب الحلقة: for ... where ... while ... وليس while قبل where
//  R5  القيم السالبة كمُدخلات تُكتب بين قوسين: fn a (-1) وليس fn a -1 (تُقرأ طرحًا)
//  R6  الأقواس والنصوص متوازنة، ولا سطر جديد داخل نص عادي
//  R7  كل دالة داخل البلجن/الرولاوت تُعرَّف قبل أول استدعاء لها
//  R9  collect (local ...) ممنوع (Bad free thunk)
//  R8  if ... then (...) ثم سطر يبدأ بـ else بعد سطر فارغ أو تعليق فقط مسموح، لكن لا else بعد ";"
import { readFileSync, readdirSync, statSync } from 'node:fs';
import { join } from 'node:path';

const RESERVED = new Set(('about and animate as at by case catch collect continue coordsys do else exit false fn for from function global if in local macroscript mapped max not of off on or parameters persistent plugin rcmenu return rollout set struct then throw to tool true try undefined undo unsupplied utility when where while with dontcollect ok e pi yes no').split(' '));
// أسماء دوال ماكس الشائعة التي لا يصح حجبها بمتغير محلي
const BUILTIN = new Set(('mod floor ceil abs sqrt sin cos tan pow random amin amax distance normalize cross dot length append copy point3 color matrix3 box sphere plane units mesh name text width height').split(' '));

function strip(src) {
  // يحذف التعليقات ومحتوى النصوص مع الإبقاء على أرقام الأسطر
  let out = '', i = 0;
  const errs = [];
  let line = 1;
  while (i < src.length) {
    const c = src[i];
    if (src.startsWith('--', i)) { while (i < src.length && src[i] !== '\n') i++; continue; }
    if (src.startsWith('/*', i)) { const j = src.indexOf('*/', i); const blk = src.slice(i, j < 0 ? src.length : j + 2); out += blk.replace(/[^\n]/g, ' '); line += (blk.match(/\n/g) || []).length; i = j < 0 ? src.length : j + 2; continue; }
    if (c === '@' && src[i + 1] === '"') { const j = src.indexOf('"', i + 2); const blk = src.slice(i, j + 1); out += '""' + blk.slice(2).replace(/[^\n]/g, ' '); line += (blk.match(/\n/g) || []).length; i = j + 1; continue; }
    if (c === '"') {
      let j = i + 1;
      while (j < src.length && src[j] !== '"') { if (src[j] === '\\') j++; if (src[j] === '\n') { errs.push([line, 'R6', 'سطر جديد داخل نص']); break; } j++; }
      out += '"' + ' '.repeat(Math.max(0, j - i - 1)) + '"'; i = j + 1; continue;
    }
    if (c === '\n') line++;
    out += c; i++;
  }
  return { code: out, errs };
}

function lintFile(path) {
  const raw = readFileSync(path, 'utf8').replace(/^﻿/, '').replace(/\r\n/g, '\n');
  const { code, errs } = strip(raw);
  const lines = code.split('\n');
  const add = (ln, r, m) => errs.push([ln, r, m]);

  // R6 brackets
  const stack = [];
  lines.forEach((l, k) => { for (const ch of l) { if (ch === '(' || ch === '[') stack.push([ch, k + 1]); else if (ch === ')' || ch === ']') { const o = stack.pop(); if (!o) add(k + 1, 'R6', `قوس زائد ${ch}`); else if ((o[0] === '(') !== (ch === ')')) add(k + 1, 'R6', `قوس ${o[0]} من السطر ${o[1]} أُغلق بـ ${ch}`); } } });
  for (const o of stack.slice(-3)) add(o[1], 'R6', `قوس ${o[0]} غير مغلق`);

  const params = new Map(); // lower -> exact
  for (const m of code.matchAll(/^\s*(\w+)\s+type:#/gm)) params.set(m[1].toLowerCase(), m[1]);

  const checkName = (n, ln, what) => {
    const lo = n.toLowerCase();
    if (RESERVED.has(lo)) add(ln, 'R1', `"${n}" كلمة محجوزة ولا تصلح اسم ${what}`);
    else if (params.has(lo)) add(ln, 'R2', `"${n}" يتطابق مع مُعامِل البلجن "${params.get(lo)}" (ماكس لا يفرق بين الحروف)`);
    else if (BUILTIN.has(lo) && what !== 'عدّاد') add(ln, 'R1', `"${n}" يحجب دالة ماكس المدمجة ${lo}`);
  };

  lines.forEach((l, k) => {
    const ln = k + 1;
    // R1/R2 locals
    for (const m of l.matchAll(/\b(?:local|global)\s+(.+)/g)) {
      let depth = 0, cur = '', parts = [];
      for (const ch of m[1]) { if ('([{'.includes(ch)) depth++; if (')]}'.includes(ch)) depth--; if (ch === ',' && depth === 0) { parts.push(cur); cur = ''; } else cur += ch; }
      parts.push(cur);
      for (const p of parts) { const n = p.match(/^\s*(\w+)/); if (n && !/^\s*\w+\s*\(/.test(p) && /^\s*\w+\s*(=|$)/.test(p)) checkName(n[1], ln, 'متغير'); }
    }
    // fn arguments
    const fm = l.match(/^\s*(?:mapped\s+)?(?:fn|function)\s+(\w+)\s*([^=]*)=/);
    if (fm) for (const a of fm[2].matchAll(/(\w+)(?::[^\s]+)?/g)) checkName(a[1], ln, 'مُدخل');
    // loop counters
    for (const m of l.matchAll(/\bfor\s+(\w+)\s*(=|in\b)/g)) checkName(m[1], ln, 'عدّاد');
    // plain assignment to reserved word
    for (const m of l.matchAll(/(?:^|[;(]\s*)(\w+)\s*(?:\+=|-=|\*=|\/=|=(?!=))/g)) if (RESERVED.has(m[1].toLowerCase()) && !/type:#|default:/.test(l)) add(ln, 'R1', `إسناد إلى الكلمة المحجوزة "${m[1]}"`);
    // R3
    if (/\bcase\b.*\bof\s*\(.*\d\s*:.*;/.test(l)) add(ln, 'R3', 'case في سطر واحد بفواصل منقوطة؛ اكتب كل حالة في سطر');
    // R4
    if (/\bfor\b[^\n]*\bwhile\b[^\n]*\bwhere\b/.test(l)) add(ln, 'R4', 'ترتيب خاطئ: where يجب أن تأتي قبل while');
    // R5 negative literal argument after a name / closing bracket: "fn x -1"
    for (const m of l.matchAll(/([\w\)\]])\s+-(?=[\d.]|[a-zA-Z_(])(?!\s)/g)) {
      const before = l.slice(0, m.index + 1);
      if (/\b(?:then|else|do|return|of|to|by|collect|and|or|not|=|,|\(|\[|:)\s*$/.test(before.trimEnd().slice(-8)) ) continue;
      if (/^\s*\w+$/.test(before.trim()) === false && /[+\-*\/=<>]\s*$/.test(before)) continue;
      add(ln, 'R5', 'قيمة سالبة بعد اسم/قوس بلا مسافة: ضعها بين قوسين (-x) أو ضع مسافة بعد "-" إن كانت طرحًا');
    }
    // R8 else after ;
    if (/;\s*else\b/.test(l)) add(ln, 'R8', '"; else" لا يصح؛ أغلق جملة if داخل أقواس');
    // R9 Bad free thunk: a local declared inside a collect expression
    if (/\bcollect\s*\(\s*local\b/.test(l)) add(ln, 'R9', 'لا تعرّف local داخل collect (يسبب Bad free thunk في البلجن)؛ استعمل دالة مساعدة بحلقة عادية');
  });

  // R7 local functions used before definition (inside plugin/rollout/struct bodies only: indented fn)
  const defs = new Map();
  lines.forEach((l, k) => { const m = l.match(/^\s+(?:mapped\s+)?fn\s+(\w+)/); if (m && !defs.has(m[1].toLowerCase())) defs.set(m[1].toLowerCase(), k + 1); });
  const globals = new Set([...code.matchAll(/^\s*global\s+(\w+)/gm)].map(m => m[1].toLowerCase()));
  for (const [name, defLn] of defs) {
    if (globals.has(name)) continue;
    const re = new RegExp('(?<![.\\w])' + name + '\\b', 'i'); // obj.fn() is a call on another object (a rollout), not this one
    const defRe = new RegExp('\\bfn\\s+' + name + '\\b', 'i');
    for (let k = 0; k < defLn - 1; k++) {
      const l = lines[k].replace(/\bfn\s+\w+/i, ''); // the name being defined on this line is not a call
      if (re.test(l) && !defRe.test(lines[k]) && !/^\s*(?:button|checkbox|spinner|dropdownlist|pickbutton|label)\b/i.test(lines[k]) && !/\w+:\s*\w+/.test(l.match(re) ? l.slice(Math.max(0, l.search(re) - 8), l.search(re)) + name : '')) {
        add(k + 1, 'R7', `الدالة "${name}" تُستدعى قبل تعريفها في السطر ${defLn}`); break;
      }
    }
  }
  return errs.sort((a, b) => a[0] - b[0]).map(([ln, r, m]) => `${path}:${ln}  [${r}] ${m}`);
}

function files(args) {
  const out = [];
  const walk = (p) => { if (statSync(p).isDirectory()) { for (const f of readdirSync(p)) walk(join(p, f)); } else if (p.endsWith('.ms') || p.endsWith('.mcr')) out.push(p); };
  for (const a of args) walk(a);
  return out;
}

export function lintMaxScript(paths = ['plugins/max', 'plugins/max-pm']) {
  return files(paths).flatMap(lintFile);
}

if (import.meta.url === `file://${process.argv[1]}`) {
  const res = lintMaxScript(process.argv.length > 2 ? process.argv.slice(2) : undefined);
  if (res.length) { console.error(res.join('\n')); console.error(`\n${res.length} مشكلة في MAXScript`); process.exit(1); }
  console.log('MAXScript: لا مشكلات');
}
