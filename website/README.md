# KaamKit website

Free tools and plain-English basics for working India: salary and tax calculators, money planners, career tools, LinkedIn creator tools and hands-on learning pages. Each tool has its own page and its own shareable link, and the site is built to earn through Google AdSense.

- **No framework, no dependencies.** `node build.mjs` turns `content/` into a static site in `dist/` in under a second.
- **Deep links.** Every tool reads its inputs from the URL, so `/tools/ctc-to-in-hand-salary-calculator/?ctc=1800000` opens already filled in. When a visitor edits a value, the address updates, and "Copy link" shares exactly what they see.
- **Short links for LinkedIn.** Each tool gets `/s/<code>`, which forwards to the tool and tags the visit with `utm_source=linkedin&utm_campaign=<code>`. Extra query values pass through, e.g. `/s/ctc?ctc=1200000`.
- **Share kit.** Every build writes `share-kit/SHARE_KIT.md`: each tool's link, short link, a deep link with example numbers, a ready LinkedIn post, a reply for threads, and the LinkedIn threads where people asked for it.

## Commands

```bash
cd website
node build.mjs                    # full build into dist/
node build.mjs --ad-preview       # show where ad slots sit (grey boxes) before AdSense is set up
node scripts/serve.mjs dist 8080  # preview at http://localhost:8080
node scripts/og.mjs               # regenerate LinkedIn preview images (needs Playwright)
node scripts/check-page.mjs http://localhost:8080/tools/<slug>/ /tmp/shot   # errors, overflow, screenshots
```

## Turning on Google AdSense

1. Put the site on a domain you own (for example `kaamkit.in`). AdSense does not accept a `*.netlify.app` address because you cannot verify ownership of `netlify.app`. In Netlify: Domain management > Add a domain.
2. Set `url` in `site.config.json` to that domain and rebuild, so canonical links, the sitemap and share links use it.
3. Apply at <https://adsense.google.com> with the domain. Approval needs original, useful pages (the tools and articles), plus the About, Contact and Privacy policy pages, which are already here.
4. Copy your publisher ID (`ca-pub-…`) into `adsense.client` in `site.config.json` and rebuild. This adds the AdSense script to every page and writes `ads.txt`.
5. In AdSense, turn on **Auto ads**, or create display ad units and paste their slot IDs into `adsense.slots` (`afterTool`, `inArticle`, `endOfArticle`, `sidebar`). Manual slots sit below the tool result, before the third section of the article, after the FAQs, and in the desktop sidebar.
6. In AdSense > Privacy & messaging, publish the European regulations message (a Google-certified consent banner for EEA, UK and Swiss visitors). No code change is needed.

**Keep the account safe:** never ask people to click ads, never place ads inside a tool or next to its buttons, and never click your own ads. AdSense bans accounts for invalid clicks, and that money is withheld. Earnings grow with visitors and with topics advertisers pay more for (tax, loans, insurance, investing, software), which is why those tools come first.

Optional: set `ga4` in `site.config.json` to a Google Analytics 4 measurement ID to see which LinkedIn posts bring visitors (the short links add `utm_campaign`).

## Adding a tool

Read `AUTHORING.md`. In short: copy `content/tools/_template/` to `content/tools/<slug>/`, edit `meta.json`, `tool.html`, `tool.js` and `article.html`, then build. The page, its short link, the sitemap entry, the home-page card and the share-kit entry are generated.

## Deploying

`netlify.toml` builds with `node build.mjs` and publishes `dist/`. Connect the repository in Netlify with **base directory `website`**, or deploy a local build with the Netlify CLI: `netlify deploy --dir dist --prod`.
