---
type: standard
priority: 2
read_when: A public page, its metadata, the sitemap, redirects, structured data, moving an old website, or getting found in Google and AI answers.
then: workflow.md step 5 (Check)
---

# SEO and AEO

- **SEO** gets pages found and ranked in search (Google, Bing).
- **AEO** (answer engine optimisation) gets the site's facts used in AI answers (ChatGPT, Claude, Perplexity, Google). Google says
  its AI answers need no special files or markup: good SEO is what counts there [1].

Build this with the first public page, not at the end. It does not apply to a CMS, dashboard or app behind a login: those are noindex.

The code is for the Next.js App Router. It was type-checked and run on Next.js 16.5 with `cacheComponents`, and checked with `curl`. The
facts about search engines were read in the official pages in December 2026 (Sources).

**Find it fast**

| Looking for | Section |
|---|---|
| What every site and page needs | 1, 2 |
| Fields and table for staff | 3 |
| Redirects, changed slugs, 404 and 410 | 4 |
| JSON-LD | 5 |
| The metadata function | 6 |
| Page 2, filters, sorting, search | 7 |
| Sitemap, robots, feed, manifest, icons, share pictures | 8 |
| Pictures, video, links | 9 |
| More than one language | 10 |
| Speed | 11 |
| AI answers, AI crawlers, `llms.txt` | 12 |
| Writing, trust | 13 |
| Local business, Google Business Profile | 14 |
| Replacing an old website | 15 |
| Checking with commands | 16 |
| What the owner does, Search Console | 17 |

## 1. Found and indexed

- [ ] Every page arrives as full HTML from the server. Nothing important waits for JavaScript or a click
- [ ] One address per page: one protocol (`https`), one host (with or without `www`), lowercase, no slash at the end. All others go there
      with **one** 301 or 308
- [ ] One absolute canonical per page. Never in the root layout, or every page claims to be the home page
- [ ] `sitemap.xml` is made from the live data
- [ ] `robots.txt` allows the site, blocks the API and names the sitemap
- [ ] Unknown addresses return a real 404 status
- [ ] Every page is linked from a menu, a list or another page, with a real `<a href>`
- [ ] The domain comes from one env variable (`NEXT_PUBLIC_SITE_URL`)
- [ ] A test copy on a public address has a password, or it gets indexed as a duplicate

**Index and follow**

| Wish | Do | Not |
|---|---|---|
| Out of search | `noindex` in the page, and let robots read it | Block it in `robots.txt`: the noindex is never read, and the bare address can still be listed |
| Not read at all (thousands of filter addresses) | `robots.txt` | |
| Really private | A login | Noindex, a secret address |
| A PDF or picture out of search | Header `X-Robots-Tag: noindex` | |

Always noindex: search results of the site, filtered lists, thank-you pages, cart, account, preview, print views, staging.

**Status codes, as Google treats them**

| Status | Effect |
|---|---|
| 200 with an error text or an empty list | "Soft 404": not indexed, and time wasted |
| 301, 308 | The new address takes over |
| 302, 307 | The old one usually stays in the index |
| 404, 410 | Removed after some time. Google documents no difference between them |
| 429, 500, 503 | Google slows down. After days, pages drop out |

Closed for repair: 503 with `Retry-After`, never a 200 page "back soon", never a redirect to it.

## 2. Each page

| Needs | Rule |
|---|---|
| Title | Its own. 50 to 60 characters, what the page is first, then the site's name. Two pages with the same title: one of them is wrong |
| Description | Its own. 140 to 160 characters, one or two plain sentences with a fact. It does not rank, it gets the click |
| Heading | One `h1`, close to the title. Then `h2` and `h3` in order |
| Address | Short, readable, lowercase, with hyphens. No date, no id, no file ending. It does not change when the title does |
| Pictures | Alt text that describes them. Empty alt for decoration. A readable file name |
| Share preview | Open Graph and Twitter tags with a 1200 x 630 picture and an absolute address |
| Breadcrumb | On each page below the first level: visible, as links, and in JSON-LD |
| Links | Words that say where they lead, not "click here" |

**Where the values come from**, in one function that every page uses (section 6):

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

- Empty fields show what will be used instead, in grey. Staff only write what should be different.
- The counter warns, it does not block: Google cuts by width, not by letters.
- Turning "Show in search results" off asks once: "This page disappears from Google."
- Keywords are not worth a field in a new project: Google ignores them.

One row per `(seo_type, related_id)`, so content tables get no SEO columns:

```sql
CREATE TABLE seo (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  seo_type varchar(20) NOT NULL CHECK (seo_type IN ('page', 'tour', 'post')),
  related_id uuid NOT NULL,
  title varchar(70),
  description varchar(200),
  canonical_url varchar(500),
  is_noindex boolean NOT NULL DEFAULT false,
  is_nofollow boolean NOT NULL DEFAULT false,
  redirect_type smallint CHECK (redirect_type IN (301, 302, 307, 410, 451)),
  redirect_to varchar(500),
  image_url varchar(500),
  image_alt varchar(200),
  schema_type varchar(40),
  no_auto_schema boolean NOT NULL DEFAULT false,
  custom_json_ld text CHECK (custom_json_ld IS JSON),
  created_at timestamptz(3) NOT NULL DEFAULT now(),
  updated_at timestamptz(3) NOT NULL DEFAULT now(),
  UNIQUE (seo_type, related_id),
  CHECK (CASE WHEN redirect_type IN (301, 302, 307) THEN redirect_to IS NOT NULL ELSE redirect_to IS NULL END)
);
-- Old addresses: written when a slug changes, or imported from the old website
CREATE TABLE redirects (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  from_path varchar(500) NOT NULL UNIQUE CHECK (from_path LIKE '/%' AND from_path = lower(from_path)),
  to_path varchar(500) CHECK (to_path LIKE '/%' OR to_path LIKE 'https://%'),
  target_type varchar(20), target_id uuid,      -- or a record: its address is looked up, so a chain cannot start
  type smallint NOT NULL DEFAULT 301 CHECK (type IN (301, 302, 307, 410, 451)),
  created_at timestamptz(3) NOT NULL DEFAULT now(),
  CHECK (from_path <> to_path),
  CHECK ((target_type IS NULL) = (target_id IS NULL)),
  CHECK (num_nonnulls(to_path, target_id) = CASE WHEN type IN (410, 451) THEN 0 ELSE 1 END)
);
```

`related_id` has no foreign key, because it points to several tables: delete the row in the same transaction as the record.

## 4. Redirects

| Type | Use it when | Destination |
|---|---|---|
| 301 | Moved for good. Passes the ranking on. The default | Yes |
| 302, 307 | Moved for now (307 also keeps a POST a POST) | Yes |
| 410 | Deleted on purpose, nothing replaces it | No |
| 451 | Removed for legal reasons | No |

- They run before the page renders, so the visitor gets the exact status.
- **Refuse on save:** no destination, the page itself, a circle, the home page of the site as the source, and anything that is not a site path
  or `https://`.
- **No chains.** A changed slug points to the record, not to an address (`target_id`). For the others: when B now goes to C, the API also changes
  A -> B into A -> C. Two hops are lost time, and Google gives up after ten.
- **Changing a slug** adds a 301 from the old address by itself, whatever the person's role. When somebody takes the old slug for a new
  page, the redirect is removed in the same transaction. Changing it back removes the pair.
- A deleted record: to its successor if there is one, else 404. Not all to the home page: Google counts that as a soft 404.
- Keep them for at least a year. Better for ever: they cost nothing.

**`proxy.ts`** (it was `middleware.ts` before Next.js 16), with the list from the API in memory for a minute:

```ts
import { NextResponse, type NextRequest } from 'next/server';
import { SERVER_API_URL } from '@/lib/env';
import { checkSlug } from '@/lib/real-404'; // frontend.md, "A real 404"

interface Redirect { from: string; to: string | null; type: number }
let rules = new Map<string, Redirect>();
let readAt = 0;
let reading: Promise<void> | null = null;

/** One read at a time. When the API is down, the last good list stays. */
const refresh = () =>
  (reading ??= fetch(`${SERVER_API_URL}/api/v1/seo/public/redirects`, {
    signal: AbortSignal.timeout(3000), cache: 'no-store', headers: { 'x-internal-token': process.env.INTERNAL_API_TOKEN ?? '' },
  })
    .then(async (res) => {
      if (!res.ok) return;
      const { data } = (await res.json()) as { data: Redirect[] };
      rules = new Map(data.map((rule) => [clean(rule.from), rule]));
    })
    .catch(() => undefined)
    .finally(() => { readAt = Date.now(); reading = null; }));

const clean = (path: string) => path.toLowerCase().replace(/\/+$/, '') || '/';
const removed = (status: number) =>
  new NextResponse(
    '<!doctype html><html lang="en"><meta charset="utf-8"><meta name="robots" content="noindex"><title>Page removed</title>' +
      '<h1>This page has been removed</h1><a href="/">Home</a></html>',
    { status, headers: { 'content-type': 'text/html; charset=utf-8' } },
  );

export async function proxy(request: NextRequest) {
  const { pathname, search, host } = request.nextUrl;
  const path = clean(pathname);
  if (readAt === 0) await refresh();
  else if (Date.now() - readAt > 60_000) void refresh(); // the old list answers now

  const rule = rules.get(path);
  if (rule && !rule.to) return removed(rule.type); // 410 or 451
  if (rule?.to) {
    const target = new URL(rule.to, request.url);
    if (!target.search) target.search = search; // keeps the campaign codes of ads and newsletters
    if (target.pathname !== path || target.host !== host) return NextResponse.redirect(target, rule.type);
  }
  if (path !== pathname) return NextResponse.redirect(new URL(path + search, request.url), 308); // one spelling per page
  return checkSlug(request);
}
// Pages only: no internals, no API, no files. By file ending, because old addresses such as /about.html and /index.php must get here.
export const config = {
  matcher: [
    '/((?!_next/|api/|preview|.*opengraph-image|.*\\.(?:avif|css|gif|ico|jpe?g|js|json|map|mp4|png|svg|txt|webmanifest|webp|woff2?|xml)$).*)',
  ],
};
```

- **The 404 is part of this.** With `loading.tsx`, `<Suspense>` or a read during the request, `notFound()` runs after the status 200 is
  sent. Next.js then adds `noindex`, but the answer is a 200. `checkSlug` asks before the page starts: it is the function of
  `frontend.md`, "A real 404", moved to `lib/real-404.ts`. For an address that is not a record it returns `NextResponse.next()`.
- Redirects that never change (an old domain, a renamed section) can stand in `next.config.ts`, `redirects()`. They run before `proxy.ts`.
- `/api/`, `/_next/`, `preview` and files (by their ending) are left alone by the matcher. New routes of that kind: add them. A matcher that
  leaves out **everything** with a dot also leaves out `/about.html` and `/index.php` of the old website, and their redirects never run.
- **`skipTrailingSlashRedirect: true` in `next.config.ts`.** Else Next.js removes the slash first, and `/old/` needs two hops (tested). The
  proxy does both at once.
- In a container `HOSTNAME` is `0.0.0.0`. With `127.0.0.1` the rewrite ended in a loop and a 500.

## 5. Structured data

One JSON-LD graph per page, made from the same data as the page.

| Page | Type | Google needs |
|---|---|---|
| Home | `Organization` or its nearest kind (`TravelAgency`, `Restaurant`, `SportsClub`), and `WebSite` | Name, logo, address. Section 14 for a place people visit |
| Every page but Home | `BreadcrumbList` | At least two steps |
| Post | `BlogPosting` or `Article` | Headline, pictures, both dates with the time zone, each author apart with an address |
| Product or package | `Product` with `Offer` | Name, price and currency. Only when the price is on the page |
| Service without a price | `Service` | No rich result, still readable for machines |
| Event | `Event` | Name, start with the offset (`+05:45`), place with address. Not for trips and packages. Shown only in some countries |
| Person | `ProfilePage` with `Person` | |
| Questions | `FAQPage` | Google stopped showing it in May 2026 [3]. Others can still read it. Only for questions that stand on the page |

- **It may say only what a visitor can read on the page.** No invented ratings, prices or reviews. Stars for your own business, taken from
  your own site, are not allowed as a rich result.
- A cancelled event keeps its date and gets `eventStatus: https://schema.org/EventCancelled`.
- An empty value is left out, not sent as `""`. `JSON.stringify` drops `undefined` by itself.
- `<` is written as `\u003c`. A title with `</script>` in it would otherwise run as code (tested).

`lib/json-ld.tsx`:

```tsx
import { absolute, SITE_NAME, type Seo } from './seo';

type Node = Record<string, unknown>;
const ORG = absolute('/#organization');
const SITE = absolute('/#website');

interface Org { logo: string; phone?: string; email?: string; sameAs?: string[]; address?: Node; type?: string }
/** On the home page only. Other pages point to these ids. */
export const siteNodes = (org: Org): Node[] => [
  {
    '@type': org.type ?? 'Organization', '@id': ORG, name: SITE_NAME, url: absolute('/'),
    logo: absolute(org.logo), image: absolute(org.logo),
    telephone: org.phone, email: org.email, sameAs: org.sameAs, address: org.address,
  },
  { '@type': 'WebSite', '@id': SITE, url: absolute('/'), name: SITE_NAME, publisher: { '@id': ORG } },
];

/** `trail` runs from the first level below Home to this page. */
export const breadcrumbs = (trail: { name: string; path: string }[]): Node => ({
  '@type': 'BreadcrumbList',
  itemListElement: [{ name: 'Home', path: '/' }, ...trail].map((step, i) => ({
    '@type': 'ListItem', position: i + 1, name: step.name, item: absolute(step.path),
  })),
});

interface Post {
  path: string; title: string; image?: string; publishedAt: string; updatedAt: string; author: { name: string; path?: string };
}
export const article = (a: Post): Node => ({
  '@type': 'BlogPosting', '@id': absolute(`${a.path}#article`), headline: a.title, image: a.image && [absolute(a.image)],
  datePublished: a.publishedAt, dateModified: a.updatedAt, mainEntityOfPage: absolute(a.path),
  author: { '@type': 'Person', name: a.author.name, url: a.author.path && absolute(a.author.path) }, publisher: { '@id': ORG },
});

interface Priced {
  path: string; title: string; description: string; image?: string; price: string; currency: string; available: boolean;
}
/** Only with a price that stands on the page. Without one, use `Service`. */
export const product = (p: Priced): Node => ({
  '@type': 'Product', '@id': absolute(`${p.path}#product`), name: p.title, description: p.description,
  image: p.image && [absolute(p.image)],
  offers: {
    '@type': 'Offer', price: p.price, priceCurrency: p.currency, url: absolute(p.path),
    availability: `https://schema.org/${p.available ? 'InStock' : 'SoldOut'}`,
  },
});

/** Staff's own JSON-LD. Checked on save, and again here: a broken one never breaks the page. */
function custom(text?: string | null): Node[] {
  if (!text) return [];
  try {
    return [JSON.parse(text) as unknown].flat().filter((n): n is Node => typeof n === 'object' && n !== null);
  } catch {
    return [];
  }
}

/** One script per page. `<` is escaped, or a title with `</script>` in it could run code. */
export function JsonLd({ nodes, seo }: { nodes: Node[]; seo?: Seo | null }) {
  const graph = [...(seo?.noAutoSchema ? [] : nodes), ...custom(seo?.customJsonLd)];
  if (graph.length === 0) return null;
  const json = JSON.stringify({ '@context': 'https://schema.org', '@graph': graph }).replace(/</g, '\\u003c');
  return <script type="application/ld+json" dangerouslySetInnerHTML={{ __html: json }} />;
}
```

The home page has `<JsonLd nodes={siteNodes(settings)} seo={seo} />`. Other pages point to it by `@id`, and do not repeat it.

## 6. The metadata function

`lib/seo.ts`. No page writes its own tags by hand.

```ts
import type { Metadata } from 'next';
import { SITE_URL } from './env';

export interface Picture { url: string; alt: string }
/** What staff wrote on the SEO tab. Every field may be empty. */
export interface Seo {
  title?: string | null; description?: string | null; canonicalUrl?: string | null; image?: Picture | null;
  noindex?: boolean; nofollow?: boolean; schemaType?: string | null; noAutoSchema?: boolean; customJsonLd?: string | null;
}
interface PageSeo {
  path: string; title: string; description?: string | null; image?: Picture | null; seo?: Seo | null;
  noindex?: boolean; hasOwnShareImage?: boolean; article?: { publishedAt: string; updatedAt: string };
}

export const SITE_NAME = 'Example Tours';
const SITE_IMAGE: Picture = { url: '/share.jpg', alt: SITE_NAME }; // from the site settings
export const absolute = (path: string) => new URL(path, SITE_URL).href;
const cut = (text: string, max: number) => (text.length <= max ? text : `${text.slice(0, max - 1).replace(/\s+\S*$/, '')}…`);

/** Every page's tags. The SEO record wins, then the page's own content. Only the picture falls back to the site's. */
export function buildMetadata({ path, seo, article, hasOwnShareImage, ...own }: PageSeo): Metadata {
  const title = seo?.title || own.title;
  const description = seo?.description || (own.description ? cut(own.description, 160) : undefined);
  const image = seo?.image ?? own.image ?? (hasOwnShareImage ? null : SITE_IMAGE);
  const canonical = absolute(seo?.canonicalUrl || path);
  const index = !(own.noindex || seo?.noindex);
  const follow = !seo?.nofollow;
  // The key must be missing, not undefined, or the opengraph-image file beside the page is ignored.
  const images = image ? { images: [{ url: absolute(image.url), alt: image.alt }] } : {};
  return {
    title: seo?.title || path === '/' ? { absolute: title } : title, // else the layout adds " | Example Tours"
    description,
    alternates: { canonical, types: { 'application/rss+xml': absolute('/feed.xml') } },
    robots: { index, follow, googleBot: { index, follow, 'max-image-preview': 'large', 'max-snippet': -1, 'max-video-preview': -1 } },
    // Next merges shallowly: a page's openGraph or alternates replaces the layout's whole object. So all fields are set here.
    openGraph: {
      title, description, url: canonical, siteName: SITE_NAME, locale: 'en_GB', ...images,
      ...(article ? { type: 'article', publishedTime: article.publishedAt, modifiedTime: article.updatedAt } : { type: 'website' }),
    },
    twitter: { card: 'summary_large_image', title, description, ...images },
  };
}
```

`app/layout.tsx`:

```tsx
import type { Metadata, Viewport } from 'next';
import { SITE_URL } from '@/lib/env';
import { SITE_NAME } from '@/lib/seo';

// No canonical and no openGraph here: every page without its own would claim to be the home page.
export const metadata: Metadata = {
  metadataBase: new URL(SITE_URL),
  title: { default: SITE_NAME, template: `%s | ${SITE_NAME}` },
  verification: { google: process.env.GOOGLE_SITE_VERIFICATION },
  formatDetection: { telephone: false },
};
export const viewport: Viewport = { themeColor: '#0d1b3e' };

export default function RootLayout({ children }: { children: React.ReactNode }) {
  return <html lang="en"><body>{children}</body></html>;
}
```

A page with an address of its own:

```tsx
import type { Metadata } from 'next';
import { notFound } from 'next/navigation';
import { getTour, getTours } from '@/lib/cms';
import { breadcrumbs, JsonLd, product } from '@/lib/json-ld';
import { buildMetadata } from '@/lib/seo';

type Props = { params: Promise<{ slug: string }> };

export async function generateStaticParams() {
  const slugs = ((await getTours(1))?.data ?? []).map(({ slug }) => ({ slug }));
  return slugs.length ? slugs : [{ slug: 'none' }]; // with Cache Components an empty list fails the build
}

export async function generateMetadata({ params }: Props): Promise<Metadata> {
  const { slug } = await params;
  const tour = await getTour(slug);
  if (!tour) return { title: 'Page not found', robots: { index: false } };
  return buildMetadata({ path: `/tours/${slug}`, title: tour.title, description: tour.intro, image: tour.image, seo: tour.seo, hasOwnShareImage: true });
}

export default async function TourPage({ params }: Props) {
  const { slug } = await params;
  const tour = await getTour(slug);
  if (!tour) notFound();
  const path = `/tours/${slug}`;
  return (
    <main>
      <JsonLd
        seo={tour.seo}
        nodes={[
          breadcrumbs([{ name: 'Tours', path: '/tours' }, { name: tour.title, path }]),
          ...(tour.price
            ? [product({ path, title: tour.title, description: tour.intro, image: tour.image?.url, price: tour.price, currency: tour.currency, available: true })]
            : []),
        ]}
      />
      <h1>{tour.title}</h1>
      <p>{tour.intro}</p>
      {tour.price && <p>{tour.currency} {tour.price}</p>}
    </main>
  );
}
```

What goes wrong with Next.js metadata:

| Trap | Then |
|---|---|
| `openGraph` or `alternates` in the layout and in the page | The page's object replaces the whole one of the layout. Set all fields in one function |
| `images: undefined` while there is an `opengraph-image.tsx` | The file is ignored. Leave the key out |
| A page that is made during the request | The tags arrive at the end of `<body>`. Google reads them there, most other crawlers do not. `htmlLimitedBots: /.*/` in `next.config.ts` puts them into `<head>` for everybody (tested). The price: these pages start a little later |
| No `metadataBase` | Relative addresses become `localhost` |
| The same read in `generateMetadata` and in the page | One request, because the function is cached. Without `'use cache'` wrap it in React's `cache()` |
| API down while making the tags | It throws and the last good page stays. Never fall back to "Page not found": that gets cached |

## 7. Page 2, filters, sorting, search

| Address | Canonical | Index | In the sitemap |
|---|---|---|---|
| `/tours` | itself | yes | yes |
| `/tours?page=1` | `/tours` | | no |
| `/tours?page=2` | **itself**, never page 1 | yes | no |
| `/tours?page=99`, after the last page | | "not found" | no |
| `/tours?sort=price`, `?region=x`, `?q=x` | itself | **noindex, follow** | no |
| A filter people search for ("treks in Mustang") | Its own page `/tours/mustang`, with its own title and text | yes | yes |
| `?utm_source=x` | The address without it | | no |

- Page numbers are links in the HTML, one page after the other. Endless scroll needs them too: robots do not scroll.
- The title says the page: "Tours, page 2". `rel="prev"` and `rel="next"` are not used by Google any more.
- `#page=2` is not a page: robots drop everything after `#`.
- **Many filters** make millions of addresses. Block them in `robots.txt` (`Disallow: /*?*sort=`), keep one fixed order of the names, and
  answer 404 for combinations without a result. A blocked address does not show its noindex: choose one of the two.

`app/tours/page.tsx`:

```tsx
import type { Metadata } from 'next';
import Link from 'next/link';
import { notFound } from 'next/navigation';
import { Suspense } from 'react';
import { getTours } from '@/lib/cms';
import { breadcrumbs, JsonLd } from '@/lib/json-ld';
import { buildMetadata } from '@/lib/seo';

type Search = Promise<Record<string, string | string[] | undefined>>;
const FILTERS = ['region', 'sort', 'q'];

function readPage(search: Awaited<Search>) {
  const page = Number(search.page ?? 1);
  return Number.isInteger(page) && page > 0 ? page : 1; // ?page=abc is page 1, and its canonical says so
}

export async function generateMetadata({ searchParams }: { searchParams: Search }): Promise<Metadata> {
  const search = await searchParams;
  const page = readPage(search);
  return buildMetadata({
    path: page > 1 ? `/tours?page=${page}` : '/tours', // page 2 is its own page, never a copy of page 1
    title: page > 1 ? `Tours, page ${page}` : 'Tours',
    description: 'All treks and tours, with dates and prices.',
    noindex: FILTERS.some((name) => search[name]), // filtered and sorted lists stay out of search
  });
}

async function TourList({ searchParams }: { searchParams: Search }) {
  const page = readPage(await searchParams);
  const tours = await getTours(page);
  if (!tours || (page > 1 && tours.data.length === 0)) notFound();
  return (
    <>
      <ul>{tours.data.map((t) => <li key={t.slug}><Link href={`/tours/${t.slug}`}>{t.title}</Link></li>)}</ul>
      {page > 1 && <Link href={page === 2 ? '/tours' : `/tours?page=${page - 1}`}>Previous</Link>}
      {page < tours.meta.totalPages && <Link href={`/tours?page=${page + 1}`}>Next</Link>}
    </>
  );
}

export default function ToursPage({ searchParams }: { searchParams: Search }) {
  return (
    <main>
      <JsonLd nodes={[breadcrumbs([{ name: 'Tours', path: '/tours' }])]} />
      <h1>Tours</h1>
      <Suspense fallback={<p>Loading tours</p>}><TourList searchParams={searchParams} /></Suspense>
    </main>
  );
}
```

Page 99 shows "not found" with noindex, and the status 200, because the list is read during the request. That is good enough for a list. For
a record the status must be right (section 4).

## 8. Files for machines

### 8.1 Sitemap

In it: every page that is active, may be indexed, is not redirected, and whose canonical is itself. The API decides that in one place
(`GET /seo/public/sitemap`: rows of `path`, `updatedAt`, `images`), the site only prints it. `app/sitemap.ts`:

```ts
import type { MetadataRoute } from 'next';
import { getSitemap } from '@/lib/cms';
import { absolute } from '@/lib/seo';

/** The API decides: active, not noindex, not redirected, and its canonical is itself. A failed read throws, so the last good one stays. */
export default async function sitemap(): Promise<MetadataRoute.Sitemap> {
  return (await getSitemap()).map((page) => ({ url: absolute(page.path), lastModified: page.updatedAt, images: page.images?.map(absolute) }));
}
```

- `lastmod` is the time of the last real change of the content, with time zone, or it is left out. A date that is always "today" is ignored
  after a while. No `priority` or `changefreq`: Google ignores both [2].
- Limits: 50,000 addresses or 50 MB in one file.
- A hidden, noindex or redirected page in the sitemap is a contradiction that Search Console reports.

**Over 10,000 addresses:** several files. Next.js makes the parts, but no index of them. `app/big/sitemap.ts`:

```ts
import type { MetadataRoute } from 'next';
import { getSitemap } from '@/lib/cms';
import { absolute } from '@/lib/seo';

export const PER_FILE = 10_000; // Google's limit is 50,000 addresses or 50 MB per file. 10,000 is easier to read in reports

export async function generateSitemaps() {
  const total = (await getSitemap()).length; // in a real project: a count from the API
  return Array.from({ length: Math.max(1, Math.ceil(total / PER_FILE)) }, (_, id) => ({ id }));
}

export default async function sitemap({ id }: { id: Promise<string> }): Promise<MetadataRoute.Sitemap> {
  const from = Number(await id) * PER_FILE;
  return (await getSitemap()).slice(from, from + PER_FILE).map((page) => ({ url: absolute(page.path), lastModified: page.updatedAt }));
}
```

`app/sitemap-index.xml/route.ts`:

```ts
import { absolute } from '@/lib/seo';
import { generateSitemaps } from '../big/sitemap';

/** Next makes the parts, but no index file for them. */
export async function GET() {
  const parts = (await generateSitemaps()).map(({ id }) => `<sitemap><loc>${absolute(`/big/sitemap/${id}.xml`)}</loc></sitemap>`);
  return new Response(
    `<?xml version="1.0" encoding="UTF-8"?><sitemapindex xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">${parts.join('')}</sitemapindex>`,
    { headers: { 'content-type': 'application/xml' } },
  );
}
```

`id` is a promise since Next.js 16. Name the index in `robots.txt`. An index inside an index is not allowed.

### 8.2 `robots.txt`

```ts
import type { MetadataRoute } from 'next';
import { SITE_URL } from '@/lib/env';

export default function robots(): MetadataRoute.Robots {
  if (process.env.NOINDEX_SITE === '1') return { rules: { userAgent: '*', disallow: '/' } }; // staging, besides its password
  return {
    rules: { userAgent: '*', allow: '/', disallow: ['/api/', '/preview'] },
    sitemap: `${SITE_URL}/sitemap.xml`,
  };
}
```

- **A robot obeys only the one group that fits it best.** A group for `GPTBot` replaces the rules under `*`, so it must repeat
  `disallow: ['/api/', '/preview']`.
- Do not block CSS, scripts or pictures: Google draws the page.
- It must answer 200 or 404. With a 500 Google stops reading the whole site.
- It is a request to polite robots, not a lock. Do not list secret addresses in it.

### 8.3 Share picture

The top picture of the record is best. Without one, make a picture from the title. `app/tours/[slug]/opengraph-image.tsx`:

```tsx
import { ImageResponse } from 'next/og';
import { getTour } from '@/lib/cms';
import { SITE_NAME } from '@/lib/seo';

export const alt = 'Tour';
export const size = { width: 1200, height: 630 };
export const contentType = 'image/png';

export default async function Image({ params }: { params: Promise<{ slug: string }> }) {
  const tour = await getTour((await params).slug);
  return new ImageResponse(
    <div style={{ width: '100%', height: '100%', display: 'flex', flexDirection: 'column', justifyContent: 'space-between', padding: 72, background: '#0d1b3e', color: '#fff' }}>
      <div style={{ display: 'flex', fontSize: 72, lineHeight: 1.1 }}>{(tour?.title ?? SITE_NAME).slice(0, 80)}</div>
      <div style={{ display: 'flex', fontSize: 32 }}>{SITE_NAME}</div>
    </div>,
    size,
  );
}
```

- 1200 x 630, under 1 MB, the text large and away from the edges: apps cut it.
- For `नेपाली` and other scripts give `ImageResponse` a font file that has the letters, or they are empty boxes.
- WhatsApp, Facebook and LinkedIn keep the old picture for days. Their own debuggers ("Sharing Debugger", "Post Inspector") fetch it again.

### 8.4 Icons and manifest

| File in `app/` | What |
|---|---|
| `favicon.ico` | 32 x 32, at a fixed address |
| `icon.png` | Square, 96 x 96 or larger. Google shows it in the results, days to weeks later |
| `apple-icon.png` | 180 x 180, no transparency |
| `manifest.ts` | Name, colours, icons of 192 and 512 px |

```ts
import type { MetadataRoute } from 'next';
import { SITE_NAME } from '@/lib/seo';

export default function manifest(): MetadataRoute.Manifest {
  return {
    name: SITE_NAME, short_name: 'Tours', start_url: '/', display: 'browser', background_color: '#ffffff', theme_color: '#0d1b3e',
    icons: [{ src: '/icon-192.png', sizes: '192x192', type: 'image/png' }, { src: '/icon-512.png', sizes: '512x512', type: 'image/png' }],
  };
}
```

### 8.5 Feed

For news and posts. `app/feed.xml/route.ts`, linked by `alternates.types` in the metadata function:

```ts
import { getTours } from '@/lib/cms';
import { absolute, SITE_NAME } from '@/lib/seo';

const xml = (text: string) => text.replace(/[<>&'"]/g, (c) => `&#${c.charCodeAt(0)};`);

export async function GET() {
  const items = (await getTours(1))?.data ?? [];
  const body = `<?xml version="1.0" encoding="UTF-8"?>
<rss version="2.0" xmlns:atom="http://www.w3.org/2005/Atom"><channel>
<title>${xml(SITE_NAME)}</title><link>${absolute('/')}</link><description>News</description>
<atom:link href="${absolute('/feed.xml')}" rel="self" type="application/rss+xml"/>
${items.map((i) => `<item><title>${xml(i.title)}</title><link>${absolute(`/tours/${i.slug}`)}</link>
<guid>${absolute(`/tours/${i.slug}`)}</guid><pubDate>${new Date(i.updatedAt).toUTCString()}</pubDate>
<description>${xml(i.intro)}</description></item>`).join('\n')}
</channel></rss>`;
  return new Response(body, { headers: { 'content-type': 'application/rss+xml; charset=utf-8' } });
}
```

## 9. Pictures, video, links

**Pictures**
- In the HTML as `<img>` (`next/image` does that), not as a CSS background, when they carry meaning.
- Alt text: what is seen, in one sentence: "Climbers on the ridge below Lobuche East". Not a list of keywords.
- The file name is readable (`lobuche-east-ridge-3f9a.webp`), and the address stays the same.
- The pictures that matter are in the sitemap (`images`). Text near the picture says what it is about.
- Remote pictures: allow one exact host and folder in `next.config.ts`. Sizes and loading: `frontend.md`, "Pictures".

**Video**
- A page where the video is the main thing, with `VideoObject`: name, picture, upload date, and the file or player address.
- Title, a summary and a transcript as text. A video in the third tab is not found.

**Links inside the site**
- Every page is at most three clicks from Home.
- **Orphans:** in the sitemap, but linked from nowhere. Find them with the command in section 16. Each gets a link or goes.
- From text to text: the post about a region links to its tours, and back. Three to five good links per page.
- `rel="sponsored"` on paid links, `rel="ugc"` on links from visitors. Own links never have `nofollow`.
- No link to a redirect or a 404. After a slug changes, links made from data are right by themselves (`cms.md`, "Links").

## 10. More than one language

Only when the owner wants two, and the texts are really translated.

- Each language has its own address: `/tours/a` and `/ne/tours/a`. Not a cookie, not a redirect by country: Google reads mostly from the US.
- `hreflang` on every version names **all** versions, itself included, plus `x-default`. If one side is missing, it is ignored.
- Codes: language `en`, `ne`, with a region only when the content differs (`en-GB`, not `en-UK`).
- Each version has its own canonical, title and description. Never a canonical to the other language.
- A page that is not translated has no address in that language. A page in English under `/ne/` is a duplicate.

```ts
import { absolute } from './seo';

/** The languages this page really exists in, with each one's own address: { en: '/tours/a', ne: '/ne/tours/a' }. */
export function languages(paths: { en: string } & Record<string, string>): Record<string, string> | undefined {
  const found = Object.entries(paths);
  if (found.length < 2) return undefined;
  return { ...Object.fromEntries(found.map(([lang, path]): [string, string] => [lang, absolute(path)])), 'x-default': absolute(paths.en) };
}
```

Its result goes into `alternates.languages` of the metadata function, and `<html lang>` follows the page.

## 11. Speed

Google measures real visits: LCP up to 2.5 s, INP up to 200 ms, CLS up to 0.1, for 75 of 100 visits, phones and desktops apart. The
budgets, and how to reach and measure them, are in `frontend.md`, "Speed". Content that fits the question beats a faster page: fix red
values, do not chase the last points.

## 12. Answer engines

### 12.1 Being quoted

- Put the answer in the first sentence under the heading, then the detail.
- Headings that are real questions: "When is the best time for the Annapurna trek?"
- Facts are text, not only pictures: dates, places, prices, names, distances, rules, opening hours.
- Tables for things that are compared. Numbers with their unit, and the date they were true.
- The same name, address, phone and facts everywhere: site, Google Business Profile, social pages.
- For Google nothing more is needed: the page is indexed and may show a snippet [1]. No special files, no markup, no cutting into pieces.

### 12.2 AI crawlers

Default: let them all in. The owner decides about training. Each works by its name in `robots.txt`:

| Robot | For | Blocking it means |
|---|---|---|
| `OAI-SearchBot` | ChatGPT search [4] | Not shown there |
| `Claude-SearchBot` | Claude's search [5] | Found less there |
| `PerplexityBot` | Perplexity's search [6] | Not shown there |
| `ChatGPT-User`, `Claude-User`, `Perplexity-User` | A person asked for this page | They cannot read it. Those of OpenAI and Perplexity may ignore `robots.txt` |
| `GPTBot`, `ClaudeBot` | Training | Not used for training. Search is not touched |
| `Google-Extended` | Training and answers of Gemini. Not a robot of its own, only a name in the file | No effect on Google Search or its AI answers |
| `Googlebot` | Search **and** its AI answers | Gone from Google |

In search, but not in training:

```text
User-Agent: *
Allow: /
Disallow: /api/
Disallow: /preview

User-Agent: GPTBot
User-Agent: ClaudeBot
User-Agent: Google-Extended
Disallow: /
```

To stay in Google Search but out of its AI answers, there is a control in Search Console [7]. Whether it exists in every country was not
confirmed: **Needs Verification**.

Look at the CDN too: some block AI robots by default, and then `robots.txt` means nothing.

### 12.3 `/llms.txt`

Optional. Google does not use it [1], and no large provider promises to. If the owner wants one, make it from the same data as the sitemap,
so it is never old:

```ts
import { getSitemap, getTours } from '@/lib/cms';
import { absolute, SITE_NAME } from '@/lib/seo';

export async function GET() {
  const [pages, tours] = await Promise.all([getSitemap(), getTours(1)]);
  const listed = new Set(pages.map((p) => p.path));
  const lines = (tours?.data ?? [])
    .filter((t) => listed.has(`/tours/${t.slug}`))
    .map((t) => `- [${t.title}](${absolute(`/tours/${t.slug}`)}): ${t.intro.slice(0, 120)}`);
  const text = `# ${SITE_NAME}\n\n> Small group treks in Nepal.\n\n## Tours\n\n${lines.join('\n')}\n`;
  return new Response(text, { headers: { 'content-type': 'text/plain; charset=utf-8' } });
}
```

## 13. Writing

1. Write what only this business has: real work, photos, people, numbers, prices, mistakes learned.
2. One page answers one question. Two pages for the same search words compete: join them, with a 301.
3. Use the words people search for, with the place when it matters. Search Console shows them.
4. Describe every photo.
5. No repeated keywords, no hidden text, no pages made only for search engines, no hundred pages that differ by a town's name. Google calls
   that "scaled content abuse", and it does not matter if a person or a machine wrote it.
6. An AI draft is checked by somebody who knows the subject, and gets facts from the business. Invented facts are worse than no page.
7. Old pages: update, join or remove once a year. Change the date only when the content changed.

**Trust (experience, expertise, authority).** There is no score for it. What people and raters look for is visible:

- [ ] About page with real people, photos and history
- [ ] Address, phone and email as text, the same everywhere. Registration number, licences, memberships
- [ ] An author with a short biography and a page on posts that give advice
- [ ] Date of publishing and of the last change
- [ ] Sources for numbers. Real reviews with a link to where they were written
- [ ] Privacy, terms, cancellation and refund in plain words
- [ ] More care for health, money, safety and law: a person with the qualification signs it

## 14. Local business

**Structured data:** the most exact type (`TravelAgency`, `Dentist`, `Restaurant`). Needed: `name`, `address`. Good to have: `telephone`
with the country code, `url`, `geo` with 5 decimals, `openingHoursSpecification`, `priceRange`, `sameAs` with the real profiles.

**Google Business Profile**, done by the owner:

- The real name, without extra words. "Best Trek Nepal Cheap Tours" gets the profile suspended.
- One profile for each place where people come or from which staff go out. No post box, no virtual office.
- Customers do not come to you? Hide the address and set the area, up to about two hours' drive.
- The main category as exact as possible, few others.
- The phone and page of this place. Opening hours, also for holidays. Real photos, new ones each month.
- Ask every happy customer for a review, give nothing for it, and answer all, the bad ones calmly.
- Name, address and phone are written the same on the site and in every directory.

**Several places:** one page for each, with its own address, team, photos and directions.

## 15. Replacing an old website

1. **Collect all old addresses:** old sitemap, a crawl, Search Console (Pages and Links), analytics, the server log. Also PDFs and pictures
   that others link to.
2. **Keep an address when you can.** Each one that stays is a risk less.
3. **Map:** one line `old,new` for each. The nearest page with the same purpose. Nothing fits: 404 or 410, not Home.
4. Load it into the `redirects` table. Addresses such as `/about.html`, `/index.php` and old PDFs work there too. Old addresses with `?id=5`, and old
   pictures that others link to, need a rule of their own in `proxy.ts` or in `redirects()` of `next.config.ts`.
5. **Take over** titles, descriptions, texts and alt texts of the pages that bring visitors. A new design with thinner text loses them.
6. Write down the state before: visitors, top 50 pages and words, indexed pages.
7. **Test the list on staging**, then on the day itself:

```bash
#!/usr/bin/env bash
# ./check-moves.sh https://example.com moves.csv      Each line: /old-path,/new-path
set -u
site=$1 bad=0
while IFS=, read -r old new; do
  read -r hops last end < <(curl -s -o /dev/null -L --max-redirs 5 -w '%{num_redirects} %{http_code} %{url_effective}\n' "$site$old")
  first=$(curl -s -o /dev/null -w '%{http_code}' "$site$old")
  if [[ ! $first =~ ^30[18]$ || $hops != 1 || $last != 200 || $end != "$site$new" ]]; then
    echo "WRONG $old: $first, $hops hops, ends at $end with $last"; bad=1
  fi
done < <(tr -d '\r' < "$2")
exit $bad
```

8. On the day: remove noindex and the password, submit the new sitemap, look at 404s in the log every day for two weeks.
9. **A new domain:** 301 from every old address to the same page on the new one, both verified in Search Console, then "Change of address"
   there. Not needed for `http` to `https`, for `www` or for new paths. Keep the old domain and its redirects for years.
10. Do not change domain, design and texts on the same day when there is a choice. Expect some weeks of ups and downs.

## 16. Prove it

Check the **public HTML** of a production build, not the code. `S=https://example.com`:

```bash
curl -s -o /dev/null -w '%{http_code} %{redirect_url}\n' "$S/tours/no-such-page"      # 404
curl -s -o /dev/null -w '%{http_code} %{redirect_url}\n' "$S/Tours/"                  # 301 or 308, one hop
curl -s -o /dev/null -w '%{http_code} %{redirect_url}\n' "http://www.example.com/a"   # to https and the right host
curl -s "$S/tours/x" | grep -oE '<(title|link rel="(canonical|alternate)|meta (name|property)="(description|robots|og:|twitter:))[^>]*>([^<]*</title>)?'
curl -s "$S/tours/x" | grep -o '<h1[^>]*>' | wc -l                                    # 1
curl -s "$S/tours/x" | grep -o '<script type="application/ld+json">[^<]*' | sed 's/^[^>]*>//' | jq .
curl -s "$S/robots.txt"

# Every address in the sitemap answers 200. No line should come out
curl -s "$S/sitemap.xml" | grep -oE '<loc>[^<]+' | cut -c6- | xargs -n1 -P4 curl -s -o /dev/null -w '%{http_code} %{url_effective}\n' | grep -v '^200'

# The same title twice
curl -s "$S/sitemap.xml" | grep -oE '<loc>[^<]+' | cut -c6- | while read -r u; do curl -s "$u" | grep -oE '<title>[^<]*' | head -1; done | sort | uniq -d

# Orphans and dead links: every link of the site, compared with the sitemap
npx linkinator "$S" --recurse --format CSV > links.csv
```

- [ ] Title, description, canonical, robots and share tags on one page of each type, inside `<head>`, with the real domain
- [ ] With JavaScript off, text, links and pictures are there
- [ ] JSON-LD is valid in the Schema Markup Validator (validator.schema.org). Google's Rich Results Test knows only some types. Never invent
      a price or rating to pass it
- [ ] A hidden, noindex or redirected page is not in `sitemap.xml`
- [ ] Each redirect returns its exact status, in one hop
- [ ] Page 2, a filter, a page after the last, and an address with `utm_source` behave as in section 7
- [ ] A link sent in WhatsApp shows picture, title and text
- [ ] Lighthouse on a production build: SEO 100

## 17. What only the owner can do

Put these under **Needs you** at launch:

1. Set the real domain in the production env, **before** the build.
2. Google Search Console: add the **domain** property (a DNS record), so it covers `http`, `https` and all subdomains. Submit the sitemap. Let
   the client own it. Bing Webmaster Tools can take it over from there.
3. Give the real social links, phone and email. Sample ones reach search engines too.
4. Google Business Profile, when there is a place or a service area.
5. Ask partners, associations and customers to link to the site. Code cannot do that. Never buy links.

**After launch**

| When | In Search Console |
|---|---|
| Day 2 | Sitemap "Success". "URL inspection" of Home and one page of each type: indexed, right canonical |
| Weekly, first month | Pages: why are some not indexed? |
| Monthly | Performance: words with many views and few clicks need a better title. Pages that fall. Core Web Vitals |
| At once | Mails about manual actions, security, or sudden 5xx |

| Status there | Usually |
|---|---|
| Discovered, currently not indexed | New site, or too many weak pages. Add links and wait |
| Crawled, currently not indexed | The content is thin or a copy |
| Duplicate, Google chose another canonical | Two addresses with the same text, or a wrong canonical |
| Alternate page with proper canonical | Fine |
| Soft 404 | An empty list or an error text with a 200 |
| Excluded by noindex, blocked by robots.txt | Fine when it was meant |

A new site usually needs weeks. Nobody can promise a ranking or a place in an AI answer.

## 18. Add it when

| Add | When |
|---|---|
| Several sitemaps with an index | Over 10,000 addresses |
| A second language | Real translations, and somebody who keeps them current |
| Landing pages for places or filters | Search Console shows people search for them, and there is something to say on each |
| IndexNow (tells Bing at once) | News, or prices that change daily |
| A product feed (Merchant Center) | A shop with stock and prices |
| Paid SEO tools | Somebody looks at them every week |

## 19. Mistakes that have happened

| Mistake | Instead |
|---|---|
| All 46 detail pages had the same title | The title comes from the record, and the command of section 16 finds doubles |
| Canonical in the root layout: each page pointed to Home | Only in the metadata function |
| A page that did not exist answered 200 | Check the slug in `proxy.ts` |
| Made-up addresses filled the disk, because Next.js kept a page for each | 404 in `proxy.ts`, before anything is kept |
| A sample phone number and `#` as social links went into the structured data | Empty values are left out. The launch check looks for them |
| The sitemap was empty after a deploy, because the API was down | A failed read throws. The last good one stays |
| Tags at the end of `<body>`, and shared links without a picture | `htmlLimitedBots: /.*/` |
| The staging site was in Google | A password. Noindex alone needs only one mistake |
| Noindex from staging went live | It hangs on an env value, and the launch check reads the live page |
| A page was blocked in `robots.txt` **and** had noindex, and stayed listed | One of them |
| Redirect to a page that redirects | The API shortens chains on save |
| The home page's description on every page without its own | The record's intro, or none |

## 20. Done means

- [ ] Sections 1 and 2 are ticked for each new page
- [ ] The page uses `buildMetadata` and `JsonLd`, with nothing by hand
- [ ] Staff can change title, description, picture, visibility and redirect, and see it on the site
- [ ] The page is in the sitemap when it should be, and gone from it when hidden
- [ ] It is linked from at least one other page
- [ ] A changed slug redirects, in one hop
- [ ] The commands of section 16 were run on a production build, and their output is right
- [ ] What the owner must do is in the report

## Sources

Rules of search engines change. Check these before relying on a detail.

1. [Google: optimising for generative AI features](https://developers.google.com/search/docs/fundamentals/ai-optimization-guide)
2. [Google: build a sitemap](https://developers.google.com/search/docs/crawling-indexing/sitemaps/build-sitemap)
3. [Google Search documentation updates](https://developers.google.com/search/updates)
4. [OpenAI: crawlers](https://developers.openai.com/api/docs/bots)
5. [Anthropic: crawlers](https://support.claude.com/en/articles/8896518-does-anthropic-crawl-data-from-the-web-and-how-can-site-owners-block-the-crawler)
6. [Perplexity: crawlers](https://docs.perplexity.ai/docs/resources/perplexity-crawlers)
7. [Google: controls for generative AI in Search](https://developers.google.com/search/docs/fundamentals/gen-ai-controls)
8. Google: [robots.txt](https://developers.google.com/search/docs/crawling-indexing/robots/robots_txt),
   [status codes](https://developers.google.com/search/docs/crawling-indexing/http-network-errors),
   [pagination](https://developers.google.com/search/docs/specialty/ecommerce/pagination-and-incremental-page-loading),
   [filter addresses](https://developers.google.com/search/docs/crawling-indexing/crawling-managing-faceted-navigation),
   [languages](https://developers.google.com/search/docs/specialty/international/localized-versions),
   [moving a site](https://developers.google.com/search/docs/crawling-indexing/site-move-with-url-changes),
   [favicon](https://developers.google.com/search/docs/appearance/favicon-in-search),
   [local business](https://developers.google.com/search/docs/appearance/structured-data/local-business)
9. [Google Business Profile: guidelines](https://support.google.com/business/answer/3038177)
10. Next.js: [generateMetadata](https://nextjs.org/docs/app/api-reference/functions/generate-metadata),
    [proxy](https://nextjs.org/docs/app/api-reference/file-conventions/proxy),
    [sitemap](https://nextjs.org/docs/app/api-reference/file-conventions/metadata/sitemap)
