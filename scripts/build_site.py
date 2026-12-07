#!/usr/bin/env python3
"""Build the site for Cloudflare Pages: copy site/ to build/site/ and derive
en/index.html from the bilingual site/index.html (English default, English
<head>, relative links one folder up). Standard library only."""

import html
import json
import pathlib
import re
import shutil
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
SRC = ROOT / "site"
OUT = ROOT / "build" / "site"
BASE = "https://rustkey.bigin.vn/"

# The English <head> text. main.js holds the same titles and descriptions for
# the in-page VI/EN switch; check() fails the build if the two drift.
EN = {
    "title": "Rustkey – Vietnamese input for Mac (Telex, VNI), free",
    "description": "A free, open-source Telex and VNI input method for macOS. Types cleanly in Chrome, Word, Teams, Terminal and every other app, with no underline, jumping letters or dropped marks.",
    "og_title": "Rustkey – Vietnamese input for Mac, with no underline",
    "og_description": "Telex and VNI for macOS, free and open source. Types cleanly in Chrome, Word, Teams and every other app, without jumping letters or dropped marks.",
    "og_image_alt": "Rustkey: Type Vietnamese on your Mac, calm and effortless. Typing v i e e j t gives việt, with no underline.",
    "app_description": "A Telex and VNI Vietnamese input method for macOS with no underline, free and open source.",
}


def fail(msg):
    sys.exit(f"build_site: {msg}")


def sub_once(pattern, repl, text, what):
    new, n = re.subn(pattern, repl, text, count=1, flags=re.S)
    if n != 1:
        fail(f"could not find {what} in site/index.html")
    return new


def span_text(fragment, lang):
    m = re.search(rf'<span lang="{lang}">(.*?)</span>(?:<span lang="(?:vi|en)">|$)', fragment, re.S)
    if not m:
        fail(f"no {lang} text in FAQ fragment {fragment[:60]!r}")
    return html.unescape(re.sub(r"<[^>]+>", "", m.group(1))).replace(" ", " ").strip()


def faq_jsonld(page, lang):
    faq = re.search(r'<dl class="faq">(.*?)</dl>', page, re.S)
    if not faq:
        fail('no <dl class="faq"> found')
    items = re.findall(r"<dt>(.*?)</dt>\s*<dd>(.*?)</dd>", faq.group(1), re.S)
    if not items:
        fail("no FAQ items found")
    data = {
        "@context": "https://schema.org",
        "@type": "FAQPage",
        "inLanguage": lang,
        "mainEntity": [
            {"@type": "Question", "name": span_text(q, lang),
             "acceptedAnswer": {"@type": "Answer", "text": span_text(a, lang)}}
            for q, a in items
        ],
    }
    return json.dumps(data, ensure_ascii=False, indent=2)


def english(page):
    p = page
    p = sub_once(r'<html lang="vi" data-lang="vi">', '<html lang="en" data-lang="en">', p, "<html>")
    p = sub_once(r"<title>.*?</title>", f"<title>{html.escape(EN['title'])}</title>", p, "<title>")
    p = sub_once(r'<meta name="description" content="[^"]*">',
                 f'<meta name="description" content="{html.escape(EN["description"])}">', p, "description")
    p = sub_once(r'<link rel="canonical" href="[^"]*">', f'<link rel="canonical" href="{BASE}en/">', p, "canonical")
    p = sub_once(r'<meta property="og:title" content="[^"]*">',
                 f'<meta property="og:title" content="{html.escape(EN["og_title"])}">', p, "og:title")
    p = sub_once(r'<meta property="og:description" content="[^"]*">',
                 f'<meta property="og:description" content="{html.escape(EN["og_description"])}">', p, "og:description")
    p = sub_once(r'<meta property="og:url" content="[^"]*">', f'<meta property="og:url" content="{BASE}en/">', p, "og:url")
    p = sub_once(r'<meta property="og:locale" content="vi_VN">\s*<meta property="og:locale:alternate" content="en_US">',
                 '<meta property="og:locale" content="en_US">\n<meta property="og:locale:alternate" content="vi_VN">', p, "og:locale")
    p = sub_once(r'(<meta property="og:image" content="[^"]*/assets/og)(\.png)', r'\1-en\2', p, "og:image")
    p = sub_once(r'<meta property="og:image:alt" content="[^"]*">',
                 f'<meta property="og:image:alt" content="{html.escape(EN["og_image_alt"])}">', p, "og:image:alt")
    p = sub_once(r'("@type": "SoftwareApplication",\s*"name": "Rustkey",\s*"description": )"[^"]*"',
                 lambda m: m.group(1) + json.dumps(EN["app_description"], ensure_ascii=False), p, "app description")
    p = sub_once(r'(<script type="application/ld\+json">\s*)\{\s*"@context": "https://schema.org",\s*"@type": "FAQPage".*?(\s*</script>)',
                 lambda m: m.group(1) + faq_jsonld(page, "en") + m.group(2), p, "FAQPage block")
    # Relative links gain "../": the page now lives one folder down.
    p = re.sub(r'\b(href|src)="(?!https?:|#|/|mailto:|data:|\.\./)([^"]+)"', r'\1="../\2"', p)
    return p


def check(page):
    js = (SRC / "main.js").read_text(encoding="utf-8")
    vi_title = re.search(r"<title>(.*?)</title>", page, re.S).group(1)
    vi_desc = re.search(r'<meta name="description" content="([^"]*)">', page).group(1)
    for label, s in (("VI title", html.unescape(vi_title)), ("VI description", html.unescape(vi_desc)),
                     ("EN title", EN["title"]), ("EN description", EN["description"])):
        if f"'{s}'" not in js:
            fail(f"{label} is not in main.js; the in-page switch must use the same text: {s!r}")
    for block in re.findall(r'<script type="application/ld\+json">(.*?)</script>', page, re.S):
        json.loads(block)
    # Share caches key on the image URL: its ?v= changes with each release, and
    # so does the card's version tag (scripts/render_og.sh).
    version = re.search(r'"softwareVersion": "([^"]*)"', page).group(1)
    image = re.search(r'<meta property="og:image" content="([^"]*)">', page).group(1)
    if not image.endswith(f"/assets/og.png?v={version}"):
        fail(f"og:image {image!r} must end in /assets/og.png?v={version} (softwareVersion)")
    for name in ("og.png", "og-en.png"):
        if not (SRC / "assets" / name).exists():
            fail(f"site/assets/{name} is missing; run scripts/render_og.sh")


def main():
    page = (SRC / "index.html").read_text(encoding="utf-8")
    check(page)
    if OUT.exists():
        shutil.rmtree(OUT)
    shutil.copytree(SRC, OUT)
    en = english(page)
    for block in re.findall(r'<script type="application/ld\+json">(.*?)</script>', en, re.S):
        json.loads(block)
    (OUT / "en").mkdir()
    (OUT / "en" / "index.html").write_text(en, encoding="utf-8")
    print(f"build_site: wrote {OUT.relative_to(ROOT)} (index.html, en/index.html)")


if __name__ == "__main__":
    main()
