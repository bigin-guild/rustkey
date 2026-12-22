#!/bin/sh
# The landing page's Telex demo (site/telex.js) gives what the engine gives for
# the page's own examples. Runs in the JavaScript engine macOS ships.
set -eu
cd "$(dirname "$0")/.."

osascript -l JavaScript - site/telex.js <<'JS'
ObjC.import('Foundation');
function run(argv) {
  var source = $.NSString.stringWithContentsOfFileEncodingError(argv[0], $.NSUTF8StringEncoding, null).js;
  var global = Function('return this')();
  global.window = {};
  (0, eval)(source);
  var Telex = global.window.Telex;
  var failures = [];
  function shows(keys, expected) {
    var got = Telex.compose(keys.split(''));
    if (got !== expected) failures.push(keys + ' shows ' + got + ', not ' + expected);
  }
  function ends(keys, expected, kind) {
    var got = Telex.finish(keys.split(''));
    if (got.text !== expected || got.kind !== kind) {
      failures.push(keys + ' ends as ' + got.text + ' (' + got.kind + '), not ' + expected + ' (' + kind + ')');
    }
  }
  shows('vieejt', 'việt');
  shows('dduowcj', 'được');
  shows('tieesng', 'tiếng');
  shows('hoaf', 'hòa');
  shows('aa', 'â');
  shows('ow', 'ơ');
  shows('uw', 'ư');
  shows('tuw', 'tư');
  shows('Vieejt', 'Việt');
  // A tone key pressed again undoes the tone, and the word takes keys as letters from then on.
  shows('pass', 'pas');
  shows('passs', 'pass');
  shows('tassaa', 'tasaa');
  shows('tassdd', 'tasdd');
  // z and a lone w are letters.
  shows('taz', 'taz');
  shows('tasz', 'táz');
  shows('w', 'w');
  shows('wa', 'wa');
  shows('tw', 'tw');
  ends('text', 'text', 'restore');
  ends('more', 'more', 'restore');
  ends('cert', 'cert', 'restore');
  ends('passs', 'pass', 'plain');
  ends('row', 'rơ', 'plain');
  ends('vn', 'Việt Nam', 'abbr');
  ends('mn', 'mọi người', 'abbr');
  if (failures.length) throw new Error('FAIL\n' + failures.join('\n'));
  return 'site demo tests: all cases pass';
}
JS
