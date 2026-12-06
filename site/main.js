(function () {
  'use strict';
  var root = document.documentElement;

  // ---------- Language ----------
  // Same text as each page's <head>; scripts/build_site.py checks they match.
  var TITLES = {
    vi: 'Rustkey – Bộ gõ tiếng Việt cho Mac (Telex, VNI), miễn phí',
    en: 'Rustkey – Vietnamese input for Mac (Telex, VNI), free'
  };
  var DESCRIPTIONS = {
    vi: 'Bộ gõ tiếng Việt Telex và VNI cho macOS. Gõ mượt trong Chrome, Word, Teams, Terminal và mọi ứng dụng, không gạch chân, không nhảy chữ hay mất dấu. Miễn phí, mã nguồn mở.',
    en: 'A free, open-source Telex and VNI input method for macOS. Types cleanly in Chrome, Word, Teams, Terminal and every other app, with no underline, jumping letters or dropped marks.'
  };
  // Vietnamese lives at the site root, English at en/. The page served is the
  // one whose <html lang> it was built with; switching keeps the URL in step.
  var servedEn = /\/en\/(index\.html)?$/.test(location.pathname);
  function urlFor(lang) {
    var path = location.pathname.replace(/(en\/)?(index\.html)?$/, '');
    return path + (lang === 'en' ? 'en/' : '') + location.hash;
  }
  function setLang(lang, save) {
    root.lang = lang;
    root.dataset.lang = lang;
    if ((lang === 'en') !== servedEn || location.search) {
      try { history.replaceState(null, '', urlFor(lang)); servedEn = lang === 'en'; } catch (e) {}
    }
    document.title = TITLES[lang];
    var d = document.querySelector('meta[name="description"]');
    if (d) d.setAttribute('content', DESCRIPTIONS[lang]);
    document.querySelectorAll('[data-set-lang]').forEach(function (b) {
      b.setAttribute('aria-pressed', String(b.dataset.setLang === lang));
    });
    if (save) {
      try { localStorage.setItem('rustkey-lang', lang); } catch (e) {}
      var main = document.getElementById('main');
      if (main) {
        main.classList.remove('is-switching');
        void main.offsetWidth;
        main.classList.add('is-switching');
        main.addEventListener('animationend', function clean() {
          main.classList.remove('is-switching');
          main.removeEventListener('animationend', clean);
        });
      }
    }
    var field = document.getElementById('field-input') || document.getElementById('field');
    if (field) field.setAttribute('aria-label', lang === 'vi' ? 'Khung gõ thử Telex' : 'Telex demo field');
    document.querySelectorAll('[data-copy]').forEach(function (btn) {
      if (!btn.classList.contains('is-done')) {
        var idle = lang === 'vi' ? 'Sao chép lệnh' : 'Copy command';
        btn.setAttribute('aria-label', idle);
        btn.setAttribute('title', idle);
      }
    });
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
        var isEn = root.dataset.lang === 'en';
        var doneLabel = isEn ? 'Copied' : 'Đã chép';
        btn.classList.add('is-done');
        btn.setAttribute('aria-label', doneLabel);
        btn.setAttribute('title', doneLabel);
        clearTimeout(timer);
        timer = setTimeout(function () {
          var idleLabel = root.dataset.lang === 'en' ? 'Copy command' : 'Sao chép lệnh';
          btn.classList.remove('is-done');
          btn.setAttribute('aria-label', idleLabel);
          btn.setAttribute('title', idleLabel);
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
    var inputEl = document.getElementById('field-input');
    var doneEl = document.getElementById('field-done');
    var wordEl = document.getElementById('field-word');
    var keysEl = document.getElementById('keys');
    var noteEl = document.getElementById('stage-note');
    var reduce = window.matchMedia('(prefers-reduced-motion: reduce)').matches;
    var touch = window.matchMedia('(hover: none)').matches;

    var SCRIPTS = [
      { keys: 'Tooi gox tieengs Vieejt, khoong gajch chaan.',
        note: { vi: 'Telex: dấu hiện ngay, không gạch chân.', en: 'Telex: instant marks, no underline.' } },
      { keys: 'Guwir file text cho seeps nhes.',
        note: { vi: 'Gõ lẫn tiếng Anh: <b>text</b> tự giữ nguyên sau Space.', en: 'Mixed English: <b>text</b> stays English after Space.' } },
      { keys: 'vn ddepj lawms!',
        note: { vi: 'Gõ tắt: <b>vn</b> → Việt Nam.', en: 'Abbreviation: <b>vn</b> → Việt Nam.' } }
    ];
    var LIVE_NOTE = { vi: 'Đang gõ thử. Nhấn Esc để giữ phím gốc.', en: 'Live typing. Press Esc to keep raw keys.' };

    var segs = [];   // committed words: { text, cls }
    var raw = [];    // keys of the word being typed
    var composing = false;
    var compText = '';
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
      wordEl.textContent = composing ? compText : Telex.compose(raw);
      if (inputEl && mode === 'live' && !composing) {
        var full = doneEl.textContent + wordEl.textContent;
        if (inputEl.value !== full) inputEl.value = full;
        if (document.activeElement === inputEl) {
          try { inputEl.setSelectionRange(full.length, full.length); } catch (e) {}
        }
      }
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

    function trimSegs() {
      // Keep the live field to one comfortable line.
      var total = segs.reduce(function (n, s) { return n + s.text.length; }, 0);
      while (total > 64 && segs.length > 1) { total -= segs.shift().text.length; }
    }

    function commit(sep) {
      if (raw.length) {
        var f = Telex.finish(raw);
        segs.push({ text: f.text, cls: f.kind === 'restore' || f.kind === 'abbr' ? 'field__word is-restored' : '' });
        raw = [];
      }
      if (sep) segs.push({ text: sep, cls: '' });
      trimSegs();
    }

    function deleteChars(n) {
      if (n <= 0) return;
      if (raw.length) {
        var visLen = Array.from(Telex.compose(raw)).length;
        if (n >= visLen) {
          raw = [];
          n -= visLen;
          for (var p = 0; p < visLen; p++) {
            if (keysEl.lastChild) keysEl.removeChild(keysEl.lastChild);
          }
        } else {
          while (n > 0 && raw.length) {
            raw.pop();
            if (keysEl.lastChild) keysEl.removeChild(keysEl.lastChild);
            n--;
          }
        }
      }
      while (n > 0 && segs.length) {
        var last = segs[segs.length - 1];
        var chars = Array.from(last.text);
        if (chars.length <= n) {
          n -= chars.length;
          segs.pop();
          for (var j = 0; j < chars.length; j++) {
            if (keysEl.lastChild) keysEl.removeChild(keysEl.lastChild);
          }
        } else {
          last.text = chars.slice(0, -n).join('');
          for (var k = 0; k < n; k++) {
            if (keysEl.lastChild) keysEl.removeChild(keysEl.lastChild);
          }
          n = 0;
        }
      }
      if (!raw.length && !segs.length) keysEl.textContent = '';
    }

    function insertExternal(text, selLen) {
      if (selLen > 0) deleteChars(selLen);
      if (raw.length) {
        segs.push({ text: Telex.compose(raw), cls: '' });
        raw = [];
      }
      if (text) {
        segs.push({ text: text, cls: '' });
        trimSegs();
        Array.from(text).forEach(function (ch) { addKey(ch); });
      }
      render();
    }

    function press(k) {
      if (/^[a-zA-Z]$/.test(k)) raw.push(k);
      else commit(k);
      addKey(k);
      render();
    }

    function clear() {
      segs = []; raw = []; composing = false; compText = '';
      keysEl.textContent = '';
      if (inputEl) inputEl.value = '';
      render();
    }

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
      if (!timer) timer = setTimeout(step, 620);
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
    if (!touch && inputEl) {
      inputEl.addEventListener('focus', function () {
        if (mode === 'live') return;
        stopAuto(); mode = 'live'; keyIdx = 0;
        clear(); setNote(LIVE_NOTE);
      });
      inputEl.addEventListener('blur', function () {
        composing = false; compText = '';
        commit('');
        render();
        setTimeout(function () {
          if (document.activeElement !== inputEl && mode === 'live') { scriptIdx = 0; startAuto(); }
        }, 8000);
      });
      inputEl.addEventListener('keydown', function (e) {
        if (mode !== 'live' || e.metaKey || e.ctrlKey || e.altKey || e.isComposing || composing) return;
        var k = e.key;
        if (k === 'Backspace') {
          var selLen = Math.max(0, (inputEl.selectionEnd || 0) - (inputEl.selectionStart || 0));
          deleteChars(selLen || 1);
          render(); e.preventDefault(); return;
        }
        if (k === 'Escape') {
          if (raw.length) { segs.push({ text: raw.join(''), cls: '' }); raw = []; render(); }
          else inputEl.blur();
          e.preventDefault(); return;
        }
        if (k === 'Enter') { commit(' '); render(); e.preventDefault(); return; }
      });
      inputEl.addEventListener('beforeinput', function (e) {
        if (mode !== 'live' || composing || e.isComposing) return;
        if (e.inputType === 'deleteContentBackward') {
          var delLen = Math.max(0, (inputEl.selectionEnd || 0) - (inputEl.selectionStart || 0));
          e.preventDefault();
          deleteChars(delLen || 1);
          render();
          return;
        }
        if (e.inputType === 'insertText' && e.data) {
          var selLen = Math.max(0, (inputEl.selectionEnd || 0) - (inputEl.selectionStart || 0));
          e.preventDefault();
          if (selLen === 0 && e.data.length === 1 && /^[\x20-\x7E]$/.test(e.data)) {
            press(e.data);
          } else {
            insertExternal(e.data, selLen);
          }
        }
      });
      window.addEventListener('blur', function () {
        if (document.activeElement === inputEl) inputEl.blur();
      });
      inputEl.addEventListener('compositionstart', function () {
        if (mode !== 'live') return;
        if (raw.length) {
          segs.push({ text: Telex.compose(raw), cls: '' });
          raw = [];
        }
        composing = true;
        compText = '';
      });
      inputEl.addEventListener('compositionupdate', function (e) {
        if (mode !== 'live') return;
        compText = e.data || '';
        render();
      });
      inputEl.addEventListener('compositionend', function (e) {
        if (mode !== 'live') return;
        composing = false;
        compText = '';
        if (e.data) insertExternal(e.data, 0);
        else render();
      });
      inputEl.addEventListener('input', function () {
        if (mode !== 'live' || composing) return;
        var expected = doneEl.textContent + wordEl.textContent;
        if (inputEl.value !== expected) {
          segs = inputEl.value ? [{ text: inputEl.value, cls: '' }] : [];
          raw = [];
          render();
        }
      });
    } else if (inputEl) {
      inputEl.disabled = true;
      inputEl.tabIndex = -1;
      inputEl.setAttribute('aria-hidden', 'true');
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

  // ---------- Scroll flow reveals ----------
  (function () {
    var reduce = window.matchMedia('(prefers-reduced-motion: reduce)').matches;
    if (reduce || !('IntersectionObserver' in window)) return;
    var nodes = Array.prototype.slice.call(document.querySelectorAll('[data-reveal]'));
    if (!nodes.length) return;
    var thresholdY = window.innerHeight * 0.94;
    var remaining = 0;
    nodes.forEach(function (el) {
      if (el.getBoundingClientRect().top < thresholdY) el.classList.add('is-in');
      else remaining++;
    });
    root.classList.add('has-motion');
    if (!remaining) return;

    function mark(el) {
      if (el.classList.contains('is-in')) return;
      el.classList.add('is-in');
      io.unobserve(el);
      remaining--;
      if (remaining <= 0) window.removeEventListener('scroll', onScroll);
    }

    var io = new IntersectionObserver(function (entries) {
      entries.forEach(function (entry) {
        if (entry.isIntersecting || entry.boundingClientRect.top < 0) mark(entry.target);
      });
    }, { rootMargin: '0px 0px -6% 0px', threshold: 0.06 });

    nodes.forEach(function (el) {
      if (!el.classList.contains('is-in')) io.observe(el);
    });

    var raf = 0;
    function sweep() {
      raf = 0;
      var cutoff = window.innerHeight * 0.96;
      for (var i = 0; i < nodes.length; i++) {
        if (!nodes[i].classList.contains('is-in') && nodes[i].getBoundingClientRect().top < cutoff) {
          mark(nodes[i]);
        }
      }
    }
    function onScroll() {
      if (!raf) raf = window.requestAnimationFrame(sweep);
    }
    window.addEventListener('scroll', onScroll, { passive: true });
  })();
})();
