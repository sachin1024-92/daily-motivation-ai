# Momentum website

The marketing site for the Momentum Android app. It's plain static HTML, CSS and a small script, with no framework and no build step. Every page is bilingual (English + Hindi): all the text for both languages is in the HTML, so the site works with JavaScript turned off. With JavaScript on, the EN / हिं / EN+हिं switch hides one language. The default comes from the browser language, and the choice is remembered in `localStorage`.

Live URL: <https://sachin1024-92.github.io/momentum/>

## What's in this folder

| File | Purpose |
|---|---|
| `index.html` | Landing page: hero, features, how streaks work, Free vs Pro, FAQ, download CTA. Holds the JSON-LD (`MobileApplication`, `WebSite`, `FAQPage`) and Open Graph tags. |
| `quotes/index.html` | Quote library hub. |
| `quotes/discipline.html`, `study-exams.html`, `fitness.html`, `good-morning.html`, `focus.html`, `never-give-up.html` | Topic pages, 14–15 quotes each, with Share / Copy / WhatsApp buttons. |
| `privacy.html` | Privacy policy. Use this URL in the Play Console. |
| `terms.html` | Terms of use. |
| `404.html` | "Not found" page (GitHub Pages serves it automatically). |
| `style.css`, `script.js` | The only stylesheet and the only script. |
| `logo.svg` | Logo and favicon. `icon-512.png`, `apple-touch-icon.png` and `og-image.png` (1200×630 social preview) are PNG versions. |
| `sitemap.xml`, `robots.txt` | For search engines. |
| `app-ads.txt` | Placeholder for AdMob (see below). |

## Preview locally

```bash
cd website
python3 -m http.server 8000
# open http://localhost:8000/
```

You can also open `index.html` straight from disk, but links that end in a folder (like `quotes/`) only work through a local server.

## How it deploys

`.github/workflows/pages.yml` publishes the `website/` folder to GitHub Pages. It runs:

- on every push to `main` that changes something in `website/**` (or the workflow file itself)
- by hand, from **Actions → Deploy website to GitHub Pages → Run workflow**

**One-time setup:** in the repository, go to **Settings → Pages → Build and deployment → Source** and choose **GitHub Actions**.

A project site is served at `https://<user>.github.io/<repository-name>/`. The site assumes the repository is called `momentum`. If it has a different name, the address changes, and you need to update the base URL as described under "Custom domain" below.

## Before launch: checklist

1. **Contact email.** Search for `TODO(owner)` and replace `support@momentum.example` in `privacy.html` and `terms.html` with your real support address. Use the same address as in your Play Console listing.
2. **"Coming soon" note.** Every Google Play button has a small "Coming soon" note next to it. Once the app is live, open `style.css`, find the `COMING-SOON NOTE` block, and change `display: inline-flex` to `display: none`. Or delete the `<span class="coming-soon">` elements; each one follows a `<!-- COMING-SOON -->` comment.
3. **app-ads.txt.** Replace the comment in `app-ads.txt` with the exact line from your AdMob account (AdMob → Apps → View all apps → app-ads.txt). It looks like `google.com, pub-XXXXXXXXXXXXXXXX, DIRECT, f08c47fec0942fa0`.
   - **Important:** AdMob only looks for `app-ads.txt` at the *root* of the domain you enter as "Website" in the Play Console (for example `https://example.com/app-ads.txt`). The project-site address `https://sachin1024-92.github.io/momentum/app-ads.txt` is **not** a domain root, so AdMob won't find it there. Either use a custom domain (below), or put the same file at the root of a user site: a repository named `sachin1024-92.github.io` serves `https://sachin1024-92.github.io/app-ads.txt`.
4. **Privacy policy.** Check every statement against the released app and your Play Console Data safety form, then resolve the `TODO(owner)` comment about hosting logs in `privacy.html`. Give the Play Console this privacy policy URL: `https://sachin1024-92.github.io/momentum/privacy.html`.
5. **Play Store link.** Every button points to `https://play.google.com/store/apps/details?id=app.momentumcoach`. Make sure that page works once the listing is published.
6. **Search Console (optional but recommended).** Add the site in Google Search Console and submit `sitemap.xml`. Like `app-ads.txt`, `robots.txt` only takes effect at the root of a domain. On the github.io project path it's harmless but ignored, so submitting the sitemap in Search Console matters more there.

## Custom domain

1. In **Settings → Pages → Custom domain**, enter the domain (for example `momentum.example.com` or `example.com`) and save. Sites deployed with GitHub Actions don't need a `CNAME` file.
2. At your DNS provider:
   - **Subdomain** (`www.example.com`, `momentum.example.com`): add a `CNAME` record pointing to `sachin1024-92.github.io`.
   - **Apex domain** (`example.com`): add `A` records for `185.199.108.153`, `185.199.109.153`, `185.199.110.153`, `185.199.111.153` (and optionally `AAAA` records for `2606:50c0:8000::153`, `2606:50c0:8001::153`, `2606:50c0:8002::153`, `2606:50c0:8003::153`).
3. Once the certificate is issued, tick **Enforce HTTPS**.
4. Update the base URL. Links between pages are relative, so navigation already works on any domain. Absolute URLs remain in a few places: canonical tags, Open Graph tags, JSON-LD, share links, `sitemap.xml`, `robots.txt` and `404.html`. Find and replace `https://sachin1024-92.github.io/momentum/` with your new address (for example `https://example.com/`) across `website/`. GitHub redirects the old github.io address to the custom domain, so old links keep working.
5. On a domain root, `robots.txt` and `app-ads.txt` start working. In the Play Console, set the developer website to that domain.

## Editing content

- **Text** lives in the HTML. English and Hindi sit side by side: `class="en"` for English and `class="hi" lang="hi"` for Hindi. When you change one, change the other too.
- **Quotes:** each quote is a `<figure class="quote">` with an `id` (used for share links) and a `data-cite` attribute (the attribution used in shared text). The Share and Copy buttons build the shared text from what's on the page. The `href` of the WhatsApp link is regenerated by `script.js` too. The pre-written link in the HTML is only used when JavaScript is off, so if you edit a quote, update that link as well (or accept that it shows the old wording to no-JS visitors).
- **Quote accuracy rule:** only name an author when the line is well documented in their own writing or speeches, and cite the work. Otherwise write an original line and attribute it to "Momentum". Hindi lines are labelled as translations unless the Hindi is the original (for example a Kabir doha).
- **New page:** copy an existing page, then update `<title>`, the meta description, the canonical URL, the `og:` / `twitter:` tags and the H1. Add the URL to `sitemap.xml` and link to it from at least one other page (the footer is a good place).

No cookies, analytics or tracking scripts are used. The only third-party request is Google Fonts (Noto Sans Devanagari for Hindi text), which the privacy policy mentions.
