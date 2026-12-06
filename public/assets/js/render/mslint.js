// فاحص MAXScript خفيف: الأقواس والنصوص وأخطاء شائعة في البلجنز المبرمجة.
// يُستخدم في المتصفح وعلى الخادم (مصنع البلجنز) قبل تسليم الكود.
const KEYWORDS = ['about', 'and', 'animate', 'as', 'at', 'by', 'case', 'catch', 'collect', 'continue', 'coordsys', 'do', 'else', 'exit', 'fn', 'for', 'from', 'function', 'global', 'if', 'in', 'local', 'macroscript', 'mapped', 'max', 'not', 'of', 'off', 'on', 'or', 'parameters', 'persistent', 'plugin', 'rcmenu', 'return', 'rollout', 'set', 'struct', 'then', 'throw', 'to', 'tool', 'try', 'undo', 'utility', 'when', 'where', 'while', 'with'];
const RESERVED = ['e', 'pi', 'red', 'green', 'blue', 'white', 'black', 'gray', 'orange', 'yellow', 'brown', 'x_axis', 'y_axis', 'z_axis', 'ok', 'undefined', 'unsupplied', 'true', 'false', 'on', 'off', 'mesh', 'length', 'distance', 'normalize', 'dot', 'cross', 'random', 'seed', 'copy', 'delete', 'select', 'max', 'min', 'abs', 'floor', 'ceil', 'mod', 'sin', 'cos', 'tan', 'sqrt', 'exp', 'log', 'pow', 'box', 'sphere', 'plane', 'cylinder', 'point', 'line', 'text', 'name', 'material', 'pos', 'rotation', 'scale', 'transform', 'center', 'parent', 'children', 'width', 'height', 'angle', 'color', 'time', 'units', 'layer', 'objects', 'geometry', 'lights', 'cameras', 'helpers', 'shapes', 'selection'];

// تجريد التعليقات والنصوص مع الإبقاء على أرقام الأسطر
export function strip(src) {
  const s = String(src || '').replace(/^﻿/, '');
  let out = '', i = 0;
  const errors = [];
  let line = 1;
  while (i < s.length) {
    const c = s[i];
    if (c === '-' && s[i + 1] === '-') { while (i < s.length && s[i] !== '\n') i++; continue; }
    if (c === '/' && s[i + 1] === '*') {
      const j = s.indexOf('*/', i + 2);
      if (j < 0) { errors.push({ line, msg: 'تعليق /* غير مغلق' }); break; }
      const blk = s.slice(i, j + 2); out += blk.replace(/[^\n]/g, ' '); line += (blk.match(/\n/g) || []).length; i = j + 2; continue;
    }
    if (c === '@' && s[i + 1] === '"') {
      const j = s.indexOf('"', i + 2);
      if (j < 0) { errors.push({ line, msg: 'نص حرفي @"…" غير مغلق' }); break; }
      const blk = s.slice(i, j + 1); out += '""' + blk.slice(2).replace(/[^\n]/g, '').padEnd(0); line += (blk.match(/\n/g) || []).length; i = j + 1; continue;
    }
    if (c === '"') {
      let j = i + 1, bad = false;
      while (j < s.length && s[j] !== '"') { if (s[j] === '\\') j++; else if (s[j] === '\n') { bad = true; break; } j++; }
      if (bad || j >= s.length) { errors.push({ line, msg: 'نص بين علامتي تنصيص غير مغلق' }); i = j; continue; }
      out += '""'; i = j + 1; continue;
    }
    if (c === '\n') line++;
    out += c; i++;
  }
  return { code: out, errors };
}

// يقسم عند الفواصل العليا فقط (لا يقسم داخل #(…) أو […])
function splitTop(str) {
  const parts = []; let d = 0, cur = '';
  for (const ch of str) { if ('([{'.includes(ch)) d++; else if (')]}'.includes(ch)) d--; if (ch === ',' && d === 0) { parts.push(cur); cur = ''; } else cur += ch; }
  parts.push(cur); return parts;
}

export function lintMaxScript(src) {
  const { code, errors } = strip(src);
  const warnings = [];
  // الأقواس
  const stack = []; let line = 1;
  for (const ch of code) {
    if (ch === '\n') { line++; continue; }
    if (ch === '(' || ch === '[') stack.push([ch, line]);
    else if (ch === ')' || ch === ']') {
      const o = stack.pop();
      if (!o) { errors.push({ line, msg: `قوس ${ch} زائد` }); break; }
      if ((o[0] === '(') !== (ch === ')')) { errors.push({ line, msg: `قوس ${o[0]} في السطر ${o[1]} أُغلق بـ ${ch}` }); break; }
    }
  }
  for (const [ch, l] of stack.slice(-3)) errors.push({ line: l, msg: `قوس ${ch} لم يُغلق` });

  const lines = code.split('\n');
  const lc = code.toLowerCase();
  // return داخل try: يلتقطه catch في MAXScript فلا يعمل كما يُتوقع
  lines.forEach((t, k) => { if (/\btry\s*\([^]*?\breturn\b/i.test(t) && /\bcatch\b/i.test(t)) warnings.push({ line: k + 1, msg: 'استخدام return داخل try يلتقطه catch، والأفضل استخدام متغير نتيجة.' }); });
  // أسماء متغيرات محجوزة أو تطابق دوال (MAXScript لا يفرّق بين الأحرف)
  const fnNames = new Set([...lc.matchAll(/\bfn\s+([a-z_]\w*)/g)].map(m => m[1]));
  lines.forEach((t, k) => {
    for (const m of t.matchAll(/\blocal\s+([^\n]+)/gi)) {
      for (const part of splitTop(m[1])) {
        const v = (part.match(/^\s*([a-z_]\w*)\s*(?:=|$)/i) || [])[1];
        if (!v) continue;
        const l = v.toLowerCase();
        if (KEYWORDS.includes(l)) errors.push({ line: k + 1, msg: `اسم المتغير «${v}» كلمة محجوزة في MAXScript (لا يفرّق بين الأحرف الكبيرة والصغيرة)؛ غيّره.` });
        else if (RESERVED.includes(l)) warnings.push({ line: k + 1, msg: `اسم المتغير «${v}» محجوز أو اسم دالة مدمجة؛ غيّره.` });
        else if (fnNames.has(l)) errors.push({ line: k + 1, msg: `اسم المتغير «${v}» يطابق اسم دالة في الملف (MAXScript لا يفرّق بين الأحرف الكبيرة والصغيرة).` });
      }
    }
  });
  // قواعد ثابتة من أخطاء ظهرت فعلًا عند التحميل في 3ds Max
  const params = new Map([...code.matchAll(/^\s*(\w+)\s+type\s*:\s*#/gim)].map(m => [m[1].toLowerCase(), m[1]]));
  const badName = (v, k, what) => {
    const l = v.toLowerCase();
    if (KEYWORDS.includes(l) || l === 'e' || l === 'pi') errors.push({ line: k + 1, msg: `«${v}» كلمة محجوزة ولا تصلح ${what}.` });
    else if (params.has(l)) errors.push({ line: k + 1, msg: `«${v}» يطابق معامل البلجن «${params.get(l)}» (MAXScript لا يفرّق بين الأحرف)؛ غيّر الاسم.` });
  };
  lines.forEach((t, k) => {
    for (const m of t.matchAll(/\blocal\s+([^\n]+)/gi)) for (const part of splitTop(m[1])) { const v = (part.match(/^\s*([a-z_]\w*)\s*(?:=|$)/i) || [])[1]; if (v && params.has(v.toLowerCase())) badName(v, k, 'اسمًا لمتغير'); }
    const fm = t.match(/^\s*(?:mapped\s+)?(?:fn|function)\s+\w+\s*([^=]*)=/i);
    if (fm) for (const a of fm[1].matchAll(/(\w+)(?::\S+)?/g)) badName(a[1], k, 'اسمًا لمُدخل دالة');
    for (const m of t.matchAll(/\bfor\s+(\w+)\s*(?:=|in\b)/gi)) badName(m[1], k, 'عدّادًا لحلقة');
    if (/\bcase\b.*\bof\s*\(.*\d\s*:.*;/i.test(t)) errors.push({ line: k + 1, msg: 'case ... of (1: a; 2: b) في سطر واحد يسبب Syntax error؛ اكتب كل حالة في سطر مستقل.' });
    if (/\bfor\b.*\bwhile\b.*\bwhere\b/i.test(t)) errors.push({ line: k + 1, msg: 'ترتيب الحلقة: for … where … while (where قبل while).' });
    if (/;\s*else\b/i.test(t)) errors.push({ line: k + 1, msg: '«; else» يكسر جملة if؛ ضع if … then (…) else (…) دون فاصلة منقوطة قبل else.' });
    if (/\bcollect\s*\(\s*local\b/i.test(t)) errors.push({ line: k + 1, msg: 'لا تعرّف local داخل collect: يسبب «Bad free thunk» في البلجن. استعمل دالة مساعدة بحلقة عادية.' });
    if (/[\w\)\]]\s+-[\d.(a-z_]/i.test(t) && !/(?:then|else|do|return|of|to|by|collect|and|or|not|=|,|\(|\[|:|[+\-*\/<>])\s+-[\d.(a-z_]/i.test(t)) warnings.push({ line: k + 1, msg: 'قيمة سالبة تُمرَّر مُدخلًا بلا أقواس قد تُقرأ طرحًا؛ اكتبها (-1).' });
  });
  // دالة داخلية تُستدعى قبل تعريفها
  const defs = new Map();
  lines.forEach((t, k) => { const m = t.match(/^\s+(?:mapped\s+)?fn\s+(\w+)/i); if (m && !defs.has(m[1].toLowerCase())) defs.set(m[1].toLowerCase(), k + 1); });
  const globs = new Set([...code.matchAll(/^\s*global\s+(\w+)/gim)].map(m => m[1].toLowerCase()));
  for (const [n, d] of defs) {
    if (globs.has(n)) continue;
    const re = new RegExp('\\b' + n + '\\b', 'i');
    for (let k = 0; k < d - 1; k++) { const t = lines[k].replace(/\bfn\s+\w+/i, ''); if (re.test(t) && !/^\s*(?:button|checkbox|spinner|dropdownlist|pickbutton|label)\b/i.test(lines[k])) { errors.push({ line: k + 1, msg: `الدالة «${n}» تُستدعى قبل تعريفها (السطر ${d})؛ انقل تعريفها إلى أعلى.` }); break; } }
  }
  // البلجن: الترويسة والمعرّف وربط عناصر الواجهة
  const plug = code.match(/\bplugin\s+(\w+)\s+(\w+)/i);
  if (plug) {
    if (!/classID\s*:\s*#\(\s*0x[0-9a-f]+\s*,\s*0x[0-9a-f]+\s*\)/i.test(code)) errors.push({ line: 1, msg: 'البلجن يحتاج classID:#(0x…, 0x…).' });
    const uiRefs = [...code.matchAll(/\bui\s*:\s*(\w+)/gi)].map(m => m[1].toLowerCase());
    const ctrls = new Set([...code.matchAll(/^\s*(?:spinner|checkbox|checkbutton|dropdownlist|listbox|radiobuttons|colorpicker|slider|edittext|pickbutton|mapbutton|materialbutton|combobox|angle)\s+(\w+)/gim)].map(m => m[1].toLowerCase()));
    for (const u of new Set(uiRefs)) if (!ctrls.has(u)) errors.push({ line: 1, msg: `المعامل مربوط بعنصر واجهة غير موجود: ui:${u}` });
    const kind = plug[1].toLowerCase();
    if (kind === 'simplemeshmod' && !/on\s+modifymesh\s+do/i.test(code)) errors.push({ line: 1, msg: 'المعدِّل simpleMeshMod يحتاج on modifyMesh do.' });
    if (kind === 'simpleobject' && !/on\s+buildmesh\s+do/i.test(code)) errors.push({ line: 1, msg: 'الكائن simpleObject يحتاج on buildMesh do.' });
    if (kind === 'simplemod' && !/on\s+map\s+\w+\s+\w+\s+do/i.test(code)) errors.push({ line: 1, msg: 'المعدِّل simpleMod يحتاج on map i p do.' });
    if (kind === 'simpleobject' && !/\btool\s+create\b/i.test(code)) warnings.push({ line: 1, msg: 'لا توجد أداة إنشاء (tool create)، فلن يمكن رسم الكائن بالماوس.' });
  }
  // أسماء عناصر واجهة مكررة داخل الملف
  const seen = {};
  lines.forEach((t, k) => { const m = t.match(/^\s*(?:spinner|checkbox|checkbutton|dropdownlist|button|label|colorpicker|edittext|radiobuttons|slider|pickbutton|group\b)\s+(\w+)/i); if (m && !/^group$/i.test(m[1])) { const n = m[1].toLowerCase(); if (seen[n]) warnings.push({ line: k + 1, msg: `اسم عنصر الواجهة «${m[1]}» مكرر (السطر ${seen[n]}).` }); else seen[n] = k + 1; } });
  return { ok: errors.length === 0, errors, warnings };
}
