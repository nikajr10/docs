---
type: standard
priority: 2
read_when: A public page, its metadata, the sitemap, redirects, structured data, or getting found in Google and AI answers.
then: workflow.md step 5 (Check)
---

# SEO and AEO

- **SEO** gets pages found and ranked in search (Google, Bing).
- **AEO** (answer engine optimisation) gets the site's facts used in AI answers (ChatGPT, Claude, Perplexity, Google). Google says
  its AI answers need no special files or markup: good SEO is what counts there [1].

Build this with the first public page, not at the end. It does not apply to a CMS, dashboard or app behind a login: those are noindex.

## 1. Found and indexed

- [ ] Every page arrives as full HTML from the server. Nothing important waits for JavaScript
- [ ] One address per page. With or without `www`: pick one, and send the other and all `http` there with a 301
- [ ] One absolute canonical per page. Never set it in the root layout, or every page claims to be the home page
- [ ] `sitemap.xml` is made from the live data: every page that is active, may be indexed and is not redirected. A real `lastmod` or
      none. No `priority` or `changefreq`: Google ignores both [2]
- [ ] `robots.txt` allows the site, blocks the API and names the sitemap
- [ ] Unknown addresses return a real 404 status
- [ ] Every page is linked from a menu or another page
- [ ] `hreflang` only when the site has more than one language
- [ ] The domain comes from one env variable
- [ ] A test copy on a public address has a password, or it gets indexed as a duplicate

**Index and follow.** Noindex keeps a page out of search. Do not also block it in `robots.txt`: a blocked page can still be listed,
because the noindex is never read.

## 2. Each page

| Needs | Rule |
|---|---|
| Title | Its own. 50 to 60 characters, what the page is first, then the site's name |
| Description | Its own. 140 to 160 characters, one or two plain sentences |
| Heading | One `h1`, then `h2` and `h3` in order |
| Address | Short, readable, lowercase, with hyphens |
| Pictures | Alt text that describes them. Empty alt for decoration. A readable file name |
| Share preview | Open Graph and Twitter tags with a 1200 × 630 picture and an absolute address |
| Links | Words that say where they lead, not "click here" |

**Where the values come from**, in one function that every page uses:

```text
Title, description   the SEO record -> the record's own title and intro
Share picture        the SEO record -> the record's top picture         -> the site's share picture
Canonical            the SEO record -> the page's own address
```

Only the share picture may fall back to the site's. A title or canonical taken from the home page makes pages compete with it.

## 3. The SEO tab in the CMS

One component, the same on every page and record that has an address.

| Group | Fields |
|---|---|
| Search result | SEO title, meta description, both with a counter and a live Google preview. Canonical address |
| Visibility | "Show in search results", "Follow links on this page". Both on by default |
| Redirect | "Redirect this page", type, destination. The last two appear only when needed. Admins only |
| Sharing | Picture, file name, alt text |
| Structured data | Type, "turn automatic data off", custom JSON-LD that must be valid JSON |

Stored in one `seo` table with one row per `(related_id, seo_type)`, so content tables get no SEO columns. Keywords are not worth a
field in a new project: Google ignores them.

## 4. Redirects

| Type | Use it when | Destination |
|---|---|---|
| 301 | Moved for good. Passes the ranking on | Yes |
| 302, 307 | Moved for now | Yes |
| 410 | Deleted on purpose | No |
| 451 | Removed for legal reasons | No |

- They run before the page renders, so the visitor gets the exact status.
- Refuse on save: no destination, the page itself, a circle, and anything that is not a site path or `http(s)`.
- Changing a slug adds a 301 from the old address by itself, whatever the person's role. Replacing an old website needs a list of its old addresses, each with a 301.

## 5. Structured data

One JSON-LD graph per page, made from the same data as the page. Escape `<` in it.

| Page | Type |
|---|---|
| Home | `Organization` or `LocalBusiness`, and `WebSite` |
| Service | `Service` |
| Post | `BlogPosting` or `Article`, with author, dates and picture |
| Product or package | `Product`, with the price only if it is on the page |
| Person, event | `Person`, `Event` with dates and place |
| Questions | `FAQPage`. Google no longer shows it as a rich result [3], but other engines can read it |
| Every page but Home | `BreadcrumbList` |

It may say only what a visitor can read on the page. No invented ratings, prices or reviews.

## 6. Answer engines

- `robots.txt` lets AI search crawlers in, such as OAI-SearchBot [4] and Claude-SearchBot [5]. To stay in AI search but out of
  training, block only `GPTBot` and `ClaudeBot`. That is the owner's choice.
- Put the answer in the first sentence, then the detail. Use headings that are real questions.
- Facts are text, not only pictures: dates, places, prices, names, rules.
- `/llms.txt` is optional. Google does not use it [1]. If the site has one, make it from the sitemap.

## 7. Speed

Targets: LCP under 2.5 s, CLS under 0.1, INP under 200 ms, on a phone.

- Pictures sized for the screen, in WebP or AVIF, with `sizes` set. Only the top picture loads first. The rest wait.
- Fonts hosted with the site. No layout jumps.
- Each page loads only its own pictures and scripts.

## 8. Writing for it

1. Write what only this business has: real work, photos, people, numbers.
2. Describe every photo: "The champions with their medals", not "photo 1".
3. Use the words people search for, with the place when it matters.
4. No repeated keywords, and no pages made only for search engines.

## 9. Prove it

Check the **public HTML**, not the code:

- [ ] Title, description, canonical, robots and share tags on one page of each type
- [ ] JSON-LD is valid in the Schema Markup Validator (validator.schema.org). Google's Rich Results Test knows only some types. Never invent
      a price or rating to pass it
- [ ] A hidden, noindex or redirected page is not in `sitemap.xml`
- [ ] Each redirect returns its exact status
- [ ] Lighthouse on a production build: SEO 100, and speed on a simulated phone

## 10. What only the owner can do

Put these under **Needs you** at launch:

1. Set the real domain in the production env, before the build.
2. Add the site to Google Search Console and Bing Webmaster Tools, and submit the sitemap.
3. Give the real social links, phone and email. Sample ones reach search engines too.
4. Ask partners and customers to link to the site. Code cannot do that.

After launch: look at Pages and Performance in Search Console each month. A new site usually needs weeks. Nobody can promise a
ranking or a place in an AI answer.

## Sources

Rules of search engines change. Check these before relying on a detail.

1. [Google: optimising for generative AI features](https://developers.google.com/search/docs/fundamentals/ai-optimization-guide)
2. [Google: build a sitemap](https://developers.google.com/search/docs/crawling-indexing/sitemaps/build-sitemap)
3. [Google Search documentation updates](https://developers.google.com/search/updates)
4. [OpenAI: crawlers](https://developers.openai.com/api/docs/bots)
5. [Anthropic: crawlers](https://support.claude.com/en/articles/8896518-does-anthropic-crawl-data-from-the-web-and-how-can-site-owners-block-the-crawler)
