(function () {
  'use strict';
  var root = document.documentElement;

  // ---------- Language ----------
  var TITLES = {
    vi: 'Rustkey: bộ gõ tiếng Việt cho macOS, không gạch chân',
    en: 'Rustkey: Vietnamese typing for macOS, with no underline'
  };
  var DESCRIPTIONS = {
    vi: 'Rustkey là bộ gõ Telex và VNI cho macOS. Mỗi từ hiện ra đã hoàn chỉnh trong Chrome, Word, Terminal và mọi ứng dụng: không gạch chân, không sót phím. Miễn phí, mã nguồn mở.',
    en: 'Rustkey is a Telex and VNI input method for macOS. Every word lands finished in Chrome, Word, Terminal and every other app: no underline, no stray keys. Free and open source.'
  };
  function setLang(lang, save) {
    root.lang = lang;
    root.dataset.lang = lang;
    document.title = TITLES[lang];
    var d = document.querySelector('meta[name="description"]');
    if (d) d.setAttribute('content', DESCRIPTIONS[lang]);
    document.querySelectorAll('[data-set-lang]').forEach(function (b) {
      b.setAttribute('aria-pressed', String(b.dataset.setLang === lang));
    });
    if (save) { try { localStorage.setItem('rustkey-lang', lang); } catch (e) {} }
    var field = document.getElementById('field');
    if (field) field.setAttribute('aria-label', lang === 'vi' ? 'Khung gõ thử Telex' : 'Telex demo field');
    if (demo) demo.relabel();
  }
  document.querySelectorAll('[data-set-lang]').forEach(function (b) {
    b.addEventListener('click', function () { setLang(b.dataset.setLang, true); });
  });

  // ---------- Copy ----------
  document.querySelectorAll('[data-copy]').forEach(function (btn) {
    var timer;
    btn.addEventListener('click', function () {
      var text = btn.dataset.copy;
      var done = function () {
        btn.classList.add('is-done');
        btn.querySelectorAll('.cmd__label').forEach(function (l) {
          l.dataset.orig = l.dataset.orig || l.textContent;
          l.textContent = l.lang === 'vi' ? 'Đã chép' : 'Copied';
        });
        clearTimeout(timer);
        timer = setTimeout(function () {
          btn.classList.remove('is-done');
          btn.querySelectorAll('.cmd__label').forEach(function (l) { l.textContent = l.dataset.orig; });
        }, 1800);
      };
      if (navigator.clipboard && window.isSecureContext) {
        navigator.clipboard.writeText(text).then(done, function () { fallbackCopy(text); done(); });
      } else { fallbackCopy(text); done(); }
    });
  });
  function fallbackCopy(text) {
    var t = document.createElement('textarea');
    t.value = text; t.setAttribute('readonly', ''); t.style.position = 'fixed'; t.style.opacity = '0';
    document.body.appendChild(t); t.select();
    try { document.execCommand('copy'); } catch (e) {}
    document.body.removeChild(t);
  }

  // ---------- Fade a command that doesn't fit ----------
  var cmds = document.querySelectorAll('.cmd__text');
  function markClipped() {
    cmds.forEach(function (el) {
      var more = el.scrollWidth - el.clientWidth - el.scrollLeft > 2;
      el.classList.toggle('is-clipped', more);
    });
  }
  cmds.forEach(function (el) { el.addEventListener('scroll', markClipped, { passive: true }); });
  window.addEventListener('resize', markClipped);
  if (document.fonts && document.fonts.ready) document.fonts.ready.then(markClipped);
  markClipped();

  // ---------- Nav border on scroll ----------
  var nav = document.querySelector('.nav');
  var onScroll = function () { nav.classList.toggle('is-scrolled', window.scrollY > 8); };
  window.addEventListener('scroll', onScroll, { passive: true });
  onScroll();

  // ---------- Demo ----------
  var demo = (function () {
    var field = document.getElementById('field');
    if (!field || !window.Telex) return null;
    var doneEl = document.getElementById('field-done');
    var wordEl = document.getElementById('field-word');
    var keysEl = document.getElementById('keys');
    var noteEl = document.getElementById('stage-note');
    var reduce = window.matchMedia('(prefers-reduced-motion: reduce)').matches;
    var touch = window.matchMedia('(hover: none)').matches;

    var SCRIPTS = [
      { keys: 'Tooi gox tieengs Vieejt, khoong gajch chaan.',
        note: { vi: 'Telex: mỗi từ hiện ra đã có dấu, không gạch chân.', en: 'Telex: every word lands with its marks, no underline.' } },
      { keys: 'Guwir file text cho seeps nhes.',
        note: { vi: 'Gõ lẫn tiếng Anh: <b>text</b> trở lại đúng như gõ khi hết từ.', en: 'Mixed English: <b>text</b> comes back as typed when the word ends.' } },
      { keys: 'vn ddepj lawms!',
        note: { vi: 'Gõ tắt: <b>vn</b> thành Việt Nam.', en: 'Abbreviation: <b>vn</b> becomes Việt Nam.' } }
    ];
    var LIVE_NOTE = { vi: 'Bạn đang gõ. Escape trả lại phím vừa gõ.', en: 'You are typing. Escape gives back the keys you typed.' };

    var segs = [];   // committed words: { text, cls }
    var raw = [];    // keys of the word being typed
    var noteKey = null;
    var mode = 'auto';
    var timer = null, scriptIdx = 0, keyIdx = 0, visible = true;

    function lang() { return root.dataset.lang === 'en' ? 'en' : 'vi'; }

    function render() {
      doneEl.textContent = '';
      segs.forEach(function (s) {
        if (s.cls) {
          var sp = document.createElement('span');
          sp.className = s.cls; sp.textContent = s.text;
          doneEl.appendChild(sp);
        } else doneEl.appendChild(document.createTextNode(s.text));
      });
      wordEl.textContent = Telex.compose(raw);
    }

    function setNote(n) {
      noteKey = n;
      noteEl.innerHTML = n ? n[lang()] : '';
    }

    function addKey(k) {
      var el = document.createElement('span');
      el.className = 'key is-hot' + (k === ' ' ? ' key--wide' : '');
      el.textContent = k === ' ' ? 'space' : k;
      keysEl.appendChild(el);
      setTimeout(function () { el.classList.remove('is-hot'); }, 140);
      while (keysEl.children.length > 16) keysEl.removeChild(keysEl.firstChild);
      if (k === ' ' || /[.,!?]/.test(k)) {
        Array.prototype.forEach.call(keysEl.children, function (c) { if (c !== el) c.classList.add('is-old'); });
      }
    }

    function commit(sep) {
      if (raw.length) {
        var f = Telex.finish(raw);
        segs.push({ text: f.text, cls: f.kind === 'restore' || f.kind === 'abbr' ? 'field__word is-restored' : '' });
        raw = [];
      }
      if (sep) segs.push({ text: sep, cls: '' });
      // Keep the live field to one comfortable line.
      var total = segs.reduce(function (n, s) { return n + s.text.length; }, 0);
      while (total > 64 && segs.length > 1) { total -= segs.shift().text.length; }
    }

    function press(k) {
      if (/^[a-zA-Z]$/.test(k)) raw.push(k);
      else commit(k);
      addKey(k);
      render();
    }

    function clear() { segs = []; raw = []; keysEl.textContent = ''; render(); }

    // Autoplay
    function step() {
      timer = null;
      if (mode !== 'auto' || !visible || document.hidden) return;
      var s = SCRIPTS[scriptIdx];
      if (keyIdx === 0) { clear(); setNote(s.note); field.classList.add('is-typing'); }
      if (keyIdx < s.keys.length) {
        var k = s.keys[keyIdx++];
        press(k);
        var delay = k === ' ' ? 240 : /[.,!?]/.test(k) ? 300 : 95 + Math.random() * 70;
        timer = setTimeout(step, delay);
      } else {
        field.classList.remove('is-typing');
        keyIdx = 0;
        scriptIdx = (scriptIdx + 1) % SCRIPTS.length;
        timer = setTimeout(step, 2600);
      }
    }
    function startAuto() {
      mode = 'auto';
      if (reduce) { showStatic(); return; }
      if (!timer) timer = setTimeout(step, 500);
    }
    function stopAuto() { clearTimeout(timer); timer = null; field.classList.remove('is-typing'); }

    function showStatic() {
      clear();
      var s = SCRIPTS[0];
      for (var i = 0; i < s.keys.length; i++) {
        var k = s.keys[i];
        if (/^[a-zA-Z]$/.test(k)) raw.push(k); else commit(k);
      }
      render();
      'Vieejt'.split('').forEach(function (k) {
        var el = document.createElement('span'); el.className = 'key'; el.textContent = k; keysEl.appendChild(el);
      });
      setNote(s.note);
    }

    // Live typing
    if (!touch) {
      field.addEventListener('focus', function () {
        if (mode === 'live') return;
        stopAuto(); mode = 'live'; keyIdx = 0;
        clear(); setNote(LIVE_NOTE);
      });
      field.addEventListener('blur', function () {
        commit('');
        render();
        setTimeout(function () {
          if (document.activeElement !== field && mode === 'live') { scriptIdx = 0; startAuto(); }
        }, 8000);
      });
      field.addEventListener('keydown', function (e) {
        if (mode !== 'live' || e.metaKey || e.ctrlKey || e.altKey || e.isComposing) return;
        var k = e.key;
        if (k === 'Backspace') {
          if (raw.length) raw.pop();
          else if (segs.length) {
            var last = segs[segs.length - 1];
            last.text = Array.from(last.text).slice(0, -1).join('');
            if (!last.text) segs.pop();
          }
          render(); e.preventDefault(); return;
        }
        if (k === 'Escape') {
          if (raw.length) { segs.push({ text: raw.join(''), cls: '' }); raw = []; render(); }
          else field.blur();
          e.preventDefault(); return;
        }
        if (k === 'Enter') { commit(' '); render(); e.preventDefault(); return; }
        if (k.length === 1) { press(k); e.preventDefault(); }
      });
    } else {
      field.removeAttribute('tabindex');
      field.removeAttribute('role');
      field.setAttribute('aria-hidden', 'true');
    }

    if ('IntersectionObserver' in window) {
      new IntersectionObserver(function (es) {
        visible = es[0].isIntersecting;
        if (visible && mode === 'auto' && !timer) startAuto();
      }, { threshold: 0.2 }).observe(field);
    }
    document.addEventListener('visibilitychange', function () {
      if (!document.hidden && mode === 'auto' && !timer) startAuto();
    });

    startAuto();
    return { relabel: function () { if (noteKey) setNote(noteKey); } };
  })();

  setLang(root.dataset.lang === 'en' ? 'en' : 'vi', false);
})();
