---
type: runbook
title: Website on Cloudflare Pages (rustkey.bigin.vn)
description: How the site builds and deploys, the one-time Cloudflare and DNS setup, and the AI-crawler setting to keep off
---

# Website on Cloudflare Pages

The site's source is `site/` (one bilingual page). Cloudflare Pages builds it on every push with `python3 scripts/build_site.py`, which copies `site/` to `build/site/` and derives the English page at `en/index.html`. Production is the `main` branch at `https://rustkey.bigin.vn/`; every other branch gets a preview at `<branch>.<project>.pages.dev`. GitHub Pages only forwards the old address `bigin-guild.github.io/rustkey/` there (`pages-redirect/`, `.github/workflows/pages.yml`).

Check a change locally: `python3 scripts/build_site.py`, then open `build/site/index.html` and `build/site/en/index.html`. The build fails if the page's `<title>` or description and `main.js`'s `TITLES`/`DESCRIPTIONS` differ (the in-page VI/EN switch sets them), or if a JSON-LD block doesn't parse. English `<head>` text lives in `EN` in the script.

## One-time setup

1. Cloudflare dashboard → Workers & Pages → Create → Pages → Connect to Git → `bigin-guild/rustkey`. Production branch `main`; framework preset None; build command `python3 scripts/build_site.py`; build output directory `build/site`; root directory empty.
2. In the project → Custom domains → Set up a domain → `rustkey.bigin.vn`. Cloudflare shows a CNAME target `<project>.pages.dev`.
3. bigin.vn's DNS is in Microsoft 365: admin.microsoft.com → Settings → Domains → `bigin.vn` → DNS records → Add record: type CNAME, host `rustkey`, points to `<project>.pages.dev`, TTL 1 hour. Cloudflare verifies the domain and issues the certificate on its own (minutes to an hour).
4. In the project → Metrics → enable Web Analytics (cookieless). Referrers show visits from AI assistants (chatgpt.com, perplexity.ai, gemini.google.com).
5. Search: add `https://rustkey.bigin.vn/` to Google Search Console and Bing Webmaster Tools (ChatGPT searches through Bing) and submit `https://rustkey.bigin.vn/sitemap.xml`.

## Gotchas

- **AI crawlers must stay allowed.** Cloudflare blocks AI bots by default on zones it hosts, and can prepend a "managed" robots.txt that disallows them. bigin.vn's zone is not on Cloudflare, so neither applies today. If the zone ever moves to Cloudflare, turn both off under AI Crawl Control, or the site disappears from AI answers. `site/robots.txt` allows them by name.
- **robots.txt, llms.txt and sitemap.xml only count at the host root.** That is why the site moved off `bigin-guild.github.io/rustkey/`, where `/rustkey/robots.txt` is never read.
- **`site/_headers` sets caching** (fonts a year, assets a day). Files under `fonts/` must change name when their content changes.
