// A small Telex composer for the landing page demo. It follows the Rust
// engine's main rules (marks, tones in the old style, English restore for a
// handful of words, abbreviations); the app itself does far more.
(function (global) {
  'use strict';

  var TONE_KEYS = { s: 1, f: 2, r: 3, x: 4, j: 5 };
  var TONED = {
    a: 'aáàảãạ', 'ă': 'ăắằẳẵặ', 'â': 'âấầẩẫậ', e: 'eéèẻẽẹ', 'ê': 'êếềểễệ',
    i: 'iíìỉĩị', o: 'oóòỏõọ', 'ô': 'ôốồổỗộ', 'ơ': 'ơớờởỡợ', u: 'uúùủũụ',
    'ư': 'ưứừửữự', y: 'yýỳỷỹỵ'
  };
  var VOWELS = 'aăâeêioôơuưy';
  var MARKED = 'ăâêôơư';
  var CIRC = { a: 'â', e: 'ê', o: 'ô' };
  var ENGLISH = ['text', 'more', 'cert', 'window', 'expect', 'build', 'script',
    'file', 'work', 'code', 'review', 'merge', 'deploy', 'test', 'meeting', 'deadline', 'slide'];
  var ABBREVIATIONS = { vn: 'Việt Nam', ny: 'người yêu', mn: 'mọi người' };

  function isVowel(c) { return VOWELS.indexOf(c) !== -1; }

  // Indices of the word's vowel group: the last run of vowels, with the u of
  // "qu" and the i of "gi" (before another vowel) counted as consonants.
  function vowelGroup(L) {
    var end = -1;
    for (var i = L.length - 1; i >= 0; i--) { if (isVowel(L[i].c)) { end = i; break; } }
    if (end < 0) return [];
    var start = end;
    while (start > 0 && isVowel(L[start - 1].c)) start--;
    var g = [];
    for (var k = start; k <= end; k++) g.push(k);
    if (g.length > 1 && start > 0) {
      var prev = L[start - 1].c, first = L[start].c;
      if ((prev === 'q' && first === 'u') || (prev === 'g' && first === 'i')) g.shift();
    }
    return g;
  }

  function compose(keys) {
    var L = [];
    var tone = 0;
    // Once a tone key has undone its tone, the rest of the word is letters.
    var literal = false;
    for (var n = 0; n < keys.length; n++) {
      var k = keys[n];
      var lo = k.toLowerCase();
      var up = k !== lo;
      var g = vowelGroup(L);

      if (literal) { L.push({ c: lo, up: up }); continue; }
      if (TONE_KEYS[lo] && g.length) {
        if (tone === TONE_KEYS[lo]) { tone = 0; literal = true; L.push({ c: lo, up: up }); }
        else tone = TONE_KEYS[lo];
        continue;
      }
      if (lo === 'd' && L.length) {
        var last = L[L.length - 1];
        if (last.c === 'd') { last.c = 'đ'; continue; }
        if (last.c === 'đ') { last.c = 'd'; L.push({ c: 'd', up: up }); continue; }
      }
      if (CIRC[lo] && g.length) {
        var done = false;
        for (var a = g.length - 1; a >= 0; a--) {
          var ch = L[g[a]].c;
          if (ch === lo) { L[g[a]].c = CIRC[lo]; done = true; break; }
          if (ch === CIRC[lo]) { L[g[a]].c = lo; L.push({ c: lo, up: up }); done = true; break; }
        }
        if (done) continue;
      }
      if (lo === 'w' && applyHorn(L, g)) continue;
      L.push({ c: lo, up: up });
    }
    if (tone) placeTone(L, tone);
    var out = '';
    for (var m = 0; m < L.length; m++) out += L[m].up ? L[m].c.toUpperCase() : L[m].c;
    return out;
  }

  function applyHorn(L, g) {
    if (!g.length) return false;
    var cs = g.map(function (i) { return L[i].c; });
    for (var i = 0; i < cs.length; i++) {
      if (cs[i] === 'ư' || cs[i] === 'ơ' || cs[i] === 'ă') {
        g.forEach(function (j) {
          var c = L[j].c;
          L[j].c = c === 'ư' ? 'u' : c === 'ơ' ? 'o' : c === 'ă' ? 'a' : c;
        });
        L.push({ c: 'w', up: false });
        return true;
      }
    }
    var uo = cs.join('').indexOf('uo');
    if (uo !== -1) { L[g[uo]].c = 'ư'; L[g[uo + 1]].c = 'ơ'; return true; }
    var oa = cs.join('').indexOf('oa');
    if (oa !== -1) { L[g[oa + 1]].c = 'ă'; return true; }
    var order = ['u', 'o', 'a'];
    for (var o = 0; o < order.length; o++) {
      var at = cs.indexOf(order[o]);
      if (at !== -1) { L[g[at]].c = order[o] === 'u' ? 'ư' : order[o] === 'o' ? 'ơ' : 'ă'; return true; }
    }
    return false;
  }

  function placeTone(L, tone) {
    var g = vowelGroup(L);
    if (!g.length) return;
    var marked = g.filter(function (i) { return MARKED.indexOf(L[i].c) !== -1; });
    var pos;
    if (marked.length) pos = marked[marked.length - 1];
    else if (g.length === 1) pos = g[0];
    else if (g.length === 3) pos = g[1];
    else pos = g[g.length - 1] < L.length - 1 ? g[g.length - 1] : g[0];
    var row = TONED[L[pos].c];
    if (row) L[pos].c = row.charAt(tone);
  }

  // What the word becomes when it ends: an abbreviation, an English word
  // restored to its keys, or the composed Vietnamese.
  function finish(keys) {
    var typed = keys.join('');
    if (ABBREVIATIONS[typed]) return { text: ABBREVIATIONS[typed], kind: 'abbr' };
    if (ENGLISH.indexOf(typed.toLowerCase()) !== -1) {
      var shown = compose(keys);
      return { text: typed, kind: shown !== typed ? 'restore' : 'plain' };
    }
    return { text: compose(keys), kind: 'plain' };
  }

  global.Telex = { compose: compose, finish: finish };
})(window);
