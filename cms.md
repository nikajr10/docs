---
type: standard
priority: 1
read_when: Anything about the CMS or admin panel, content that staff edit and the website shows, uploads or an image editor.
---

# CMS: the complete guide

The pattern for every project: a NestJS API, a React + Vite CMS with shadcn/ui, and a Next.js site. It comes from CMSs that run today, with
their weak points fixed. Tables, payloads, paging and Swagger follow `backend.md`. Tables on the screen, requests and forms follow
`frontend.md`. Access and login follow `security.md`, SEO fields `seo.md`. This file says what a CMS adds. An existing project keeps its own
shapes: take the rules from here, not the table names.

## Find it fast

| The task | Read sections |
|---|---|
| Build a CMS from nothing | 1 to 13 in full. Then 15 and 16 as you copy the code, and 14 for the pictures |
| Add a list (testimonials, team, tours) | 7.3, 8, 18, and the code 15.12 to 15.14 |
| Add a page, a section or a field | 4, 7.4, 18.2 |
| Change or rename a field that has content | 4.4 |
| A list is slow, shows wrong rows, or pages badly | 8.2 to 8.4 |
| A form loses text, saves wrong or shows no error | 10, and the code 15.4 |
| Words on the screen, toasts, errors, help | 12 |
| Look, spacing, dark mode, accessibility | 9.5 to 9.8, 15.2 |
| Pictures, uploads, library, image editor | 14 |
| Rich text, links, video, PDF | 6 |
| A save does not show on the site | 5.5, 5.6, 17 |
| Menus, popup, inbox, dashboard, staff, settings, activity | 11, and the code 15.15 to 15.21 and 16.9 to 16.14 |
| Upload of a PDF or video | 6.4, 15.9, 16.10 |
| Versions, preview, drafts, languages | 19 |
| Before you say done | 20, 21, 22 |

The file is longer than one read (about 85,000 tokens). Find the lines with `grep -n '^##' cms.md` and read that part. Sections 14 to 16 are
mostly code, and 15 alone fills more than one read: take 15.1 to 15.7, 15.8 to 15.14, then the rest.

## 1. The idea

```text
Staff    -> CMS (React)     -> API (/api/v1) -> Postgres + file storage
Visitors -> Site (Next.js)  -> API (/api/v1/…/public)
```

| Question | Decided by |
|---|---|
| Which sections a page has, their order and their look | The **site's code**, from the design |
| Which fields staff see for each section | The **registry**, one shared file |
| What the words and pictures are | **Staff**, stored in the database |
| Who may do what, and what is valid | The **API**. The CMS only makes it pleasant |

**Rules that hold everywhere**

1. **Content, never design.** The test for a field: *does a visitor read it or see it on the page, or did a visitor send it?* If neither, it
   stays out: layout pickers, colours, fonts, button styles, "open in new tab", number of columns, error texts, words of the interface
   ("Read more", "Departs"). Ask before adding a setting.
2. **Both ends or neither.** No field that the site ignores, and no form whose messages nobody can read.
3. **The CMS reads like the website.** Same words, same order, top to bottom.
4. **Nobody loses work.** Not by leaving, not by a colleague, not by an expired login (section 10).
5. **Nothing technical on screen.** No key, enum, id, JSON or "metadata".
6. **One way to do each thing.** One list screen, one form shell, one picture field. The tenth list looks and works like the first.

## 2. What to build

| Always, in every CMS | Offer to the owner, best first | Leave out unless asked |
|---|---|---|
| Pages, sections and SEO in tabs (9.4) | Version history with restore (19.1) | Page builder, free section order |
| Image editor and library (14) | Live preview while typing (19.2) | Colour and font settings |
| Menu and footer editor (11.1) | Drafts and publishing at a set time (19.3) | Several people typing at once |
| Inbox with bell and counts (11.3) | Quick search with Cmd+K (19.4) | Custom workflow engines |
| Dashboard: what needs action (11.5) | Two languages (19.5) | Permission builder |
| Popup and announcement (11.2) | Login with a second step (19.6) | Single sign-on |
| Link picker, link warnings (6.3) | AI cut-out for photos (14.11) | Comments between staff |
| Staff accounts, roles, activity log (11.6) | | |
| Unsaved, conflict and login guards (10) | | |
| Content check (11.5) and instant update (5.5) | | |

Put the middle column in your brief, one line each with its cost, and build only what the owner picks. Two languages must be decided
**before the first table**.

**What the design does not have, the CMS does not have.** A module that the site does not use is left out whole: screen, routes, table,
permission and dashboard card together. Somebody will fill in an unused screen, see nothing change, and stop trusting the rest.

**Order of work**

1. Walk through the design. Name every section and list what is content in it (section 7).
2. Registry, tables, uploads, staff login.
3. CMS frame, then Pages with its tabs, the generic section form and the image editor.
4. The site reads it: sections, menus, SEO, sitemap, redirects, instant update.
5. Lists, one at a time, end to end (section 18). Then forms with their inboxes.
6. Dashboard, popup, staff, activity log, content check.

Never finish the CMS on sample data and connect it later. A piece is done when a change in the CMS shows on the site. Commit after each piece.

## 3. The tables

### 3.1 Which ones

| Table | One row is | Main columns |
|---|---|---|
| `pages` | A page of the website | title, slug, template, is_active, display_order |
| `page_sections` | One section of one page | page_id, key, title, subtitle, description, image, video, button (jsonb), metadata (jsonb), is_active |
| `page_section_items` | A repeated row: a card, a step, a number | section_id, role, title, subtitle, description, image, link, metadata, is_active, display_order |
| `navigation` | The menus. One row | navbar, footer, legal (jsonb trees) |
| `site_settings` | The whole site. One row | names, logos, favicon, share picture, contact, social links, tracking ids |
| `seo` | SEO of one page or record | related_id, seo_type, fields of `seo.md` |
| `redirects` | An old address | from_path, to_path or target_type + target_id, type |
| `notices` | A popup or announcement | title, slides (jsonb), place, starts_at, ends_at, is_active |
| `uploads`, `upload_usages` | A picture or file, and where it is used | Sections 14.5 and 14.6 |
| `link_usages` | Which content links to which record | target_type, target_id, entity_type, entity_id |
| One table per list | A post, a person, a product | Real columns, not jsonb |
| One table per form | A visitor's message | fields, status, is_viewed, source, handled_by, handled_at, note |
| `staff_users`, `staff_sessions` | Who logs in | email, password_hash, role, is_active |
| `audit_logs` | One change by one person | staff_id, action, entity_type, entity_id, changed_fields, created_at |

The SQL is in 16.1. `site_settings`, `seo` and `notices` are normal tables with the columns named here.

- `(page_id, key)` is unique among rows that are not deleted. Keys are lowercase with underscores: `final_cta`.
- `metadata` holds the few extra fields one section needs. Whatever you filter or sort by gets a real column.
- One list of items can hold several kinds, told apart by `role`: `photo`, `badge`.
- A button is **one** value, `{ text, link }`, not a text column and a link column that can disagree. An existing project with
  `cta_name` and `cta_link` keeps them.
- Content used on several pages is a list of its own (testimonials, FAQs), and never copied into each section.
- "Exactly one row" is a constraint in the database, not a habit in the code: `id boolean PRIMARY KEY DEFAULT true CHECK (id)`.
- A template that exists once (home, contact, blog) has a partial unique index, so the site can find "the contact page" by its template
  whatever its slug.

### 3.2 Delete, restore, clean up

| Step | What happens |
|---|---|
| Delete | `deleted_at` is set. It leaves lists, site, menus and sitemap at once. Its slug is free again |
| "Deleted" view | A filter on the same list: name, who, when, Restore. Admins only |
| Restore | Comes back **hidden**. If the slug was taken meanwhile it gets `-2` (code 16.8), and the answer says so: "Restored, hidden. Its address is now /tours/everest-2". It goes to the end of the order. Its pictures are still there, because deleted records count as use |
| After 30 days | A daily job removes the row for good, with its items, SEO row, usages and the redirects to it. The number is one constant, and the delete question names it |
| Personal data in inboxes | Has its own end date, from `security.md` |

**Deleting something others need**

| Case | Answer |
|---|---|
| A category, region or author in use | 409 with the number: "12 tours are in Everest." The window offers "Move them to…" with a list, and does both in one transaction. A soft delete does not wake the foreign key: the service checks |
| A page or record that others link to | Allowed after a question that lists the places. The links then draw nothing |
| A tour with bookings | Hide only |
| A page of a single template (home, contact) | Refused by the API, and the button is not there |
| A picture in use | 409 with the places (14.6) |

### 3.3 Slugs and old addresses

- Small letters, numbers and hyphens, at most 80 characters, unique among live rows of its type. Words that are routes are refused: `new`,
  `edit`, `api`, `admin`, `preview`, `public`, and each first word of a fixed route of the site.
- It is made from the title **on create only**. Later it changes only by hand, after a question: "The old address will lead to the new one."
- A record that was once public writes its old address into `redirects` in the **same transaction** (`moveAddress`, 16.8). The redirect points to
  the **record**, not to an address, so after five renames each old address still needs one hop.
- **A real page always wins over a redirect.** Going back to a former slug deletes the redirect from it, or the page runs in a circle.
- Compare addresses without upper case, without the slash at the end and without the query. The visitor's query string is kept on the way.
- Home has no redirect, and its slug is fixed.
- Deleting something that was public offers: "Send visitors to…" (301) or "Gone" (410). Without a choice it is a 404.

## 4. The registry

One typed file describes every section. It draws the CMS form, checks the save in the CMS **and** in the API, and names the fields for the
site. It lives in one package that all three import, built so that each can load it (ESM, and CommonJS if the API needs it). Copies drift:
if a copy cannot be avoided, a test compares them.

### 4.1 What a section looks like in it

```ts
import type { Field, SectionDef } from './registry';

const TITLE: Field = { name: 'title', label: 'Title', type: 'text', maxLength: 120, required: true };
const TEXT: Field = { name: 'description', label: 'Text', type: 'textarea', maxLength: 400 };

export const HERO: SectionDef = {
  key: 'hero',
  label: 'Hero',
  fields: [
    { name: 'eyebrow', label: 'Small line above', type: 'text', maxLength: 40 },
    TITLE,
    TEXT,
    { name: 'image', label: 'Photo', type: 'image', preset: 'hero' },
    { name: 'button', label: 'Main button', type: 'button' },
    { name: 'button2', label: 'Second button', type: 'button' },
  ],
};
export const STATS: SectionDef = {
  key: 'stats',
  label: 'Numbers',
  fields: [TITLE],
  items: [
    {
      role: 'stat',
      label: 'Numbers',
      addLabel: 'Add number',
      min: 2,
      max: 4,
      fields: [
        { name: 'value', label: 'Number', type: 'text', maxLength: 12, required: true, placeholder: '4,500+' },
        { name: 'title', label: 'Label', type: 'text', maxLength: 40, required: true, placeholder: 'Flights' },
      ],
    },
    {
      role: 'photo',
      label: 'Photos',
      addLabel: 'Add photo',
      max: 3,
      fields: [{ name: 'image', label: 'Photo', type: 'image', preset: 'portrait', required: true }],
    },
  ],
};
export const FEATURED: SectionDef = {
  key: 'featured',
  label: 'Featured tours',
  fields: [TITLE, { name: 'tourIds', label: 'Tours', type: 'records', from: 'tour', max: 3 }],
  source: { label: 'Tours', path: '/tours' },
};
export const TEMPLATE_SECTIONS: Record<string, SectionDef[]> = { home: [HERO, STATS, FEATURED] };
```

The types and the checks are in 15.1. What follows from it:

- **A new field** = one line here, and draw it on the site. No migration, no new screen.
- **A new section** = one `SectionDef` and one site component. **A new page type** = a template with its list and its site page.
- Fields follow the design **per card**: three cards on the page are three boxes in the form.
- Do not ask for a field the design does not draw. An item that is only a photo asks only for a photo.
- Labels are what a visitor sees: "Small line above", not "Eyebrow".
- A list of records uses the same `Field` words (15.14), so one `FieldInput` serves every form of the CMS.

### 4.2 From the registry to the check

| Function (15.1) | Gives | Used by |
|---|---|---|
| `sectionSchema(def)`, `fieldsSchema(fields)` | A zod schema: unknown names refused, limits, `showIf`, needed texts, safe links | CMS before sending, API before storing |
| `readSection(def, stored)` | Every field there, nothing else, a value of another kind is empty | The form's start values, the site |
| `newItem(list)` | An empty row | "Add card" |

- The path of a mistake is the same on both sides, `items.stat.2.fields.title`, so an error from the API lands under its field without a
  mapping table.
- **Reading never checks limits.** When you lower a limit from 120 to 80 letters, the old 100 letters still show and can be opened. Staff are
  asked to shorten them at the next save.
- A needed field that is empty does not break the page. The site draws what is there, and leaves out a section without content.
- `required` is for what breaks the design when it is missing. The title of a hero, yes. A subtitle, no.

### 4.3 Columns and metadata

Only the API knows which name has a column (`split` and `join`, 16.2). The form and the site know `{ fields, items }` and nothing else.

```jsonc
// GET and PUT /pages/:id/sections/stats: the same shape in both directions
{ "fields": { "title": "Our numbers" },
  "items": { "stat": [ { "id": "7f1c…", "isActive": true, "fields": { "value": "4,500+", "title": "Flights" } } ], "photo": [] },
  "updatedAt": "2027-03-01T09:30:00.123Z" }
```

**The round-trip test.** One test saves a sample of every section of every template and reads it back equal. It catches a misspelled key, a
missing column and a wrong type, for all sections at once. It runs in CI, and a new section is covered without a new line.

### 4.4 Changing a field that has content

| Change | Do | Content |
|---|---|---|
| New field | A line in the registry. Not `required` in its first release, or old sections cannot be saved | Empty until filled |
| New label, hint, order, higher limit | Registry only | Untouched |
| Lower limit | Registry. Count first how many are longer | Stays, shortened at the next save |
| Remove a field | Registry and site. If it had its own column (`title`), copy it into `metadata` first. In `metadata` the words stay (`split` keeps them), so a field removed by mistake comes back with its text | Kept, not shown, not sent out |
| Rename a key | A data migration, in the same release as the registry | Moved |
| Text becomes a list, one button becomes two | New key, copy in a migration, remove the old one in a later release | Copied |
| Remove a section | Take it out of the template. The row stays in the database | Kept |
| Another template for a page | Not possible after creation. Create a new page and redirect | |

```sql
-- Rename a key in metadata. Safe to run twice. The same for page_section_items when the field is in an item.
UPDATE page_sections SET metadata = metadata - 'note' || jsonb_build_object('hint', metadata->'note')
WHERE key = 'faq' AND metadata ? 'note' AND NOT metadata ? 'hint';
```

The site and the API are not released in the same second. For that minute the site must stand both shapes: add first, remove later.

### 4.5 Starter content and test data

- One JSON file with the design's real texts, loaded through the **same check and the same save** as staff use. Safe to run twice.
- It fills only what is empty, and never writes over what staff wrote: a page only when its slug is missing, a section only when it has no row.
- Pictures go through the upload service, so they get an id, a readable name and alt text.
- Page content does not go in migrations.
- **Never invent facts** for it: no prices, reviews, numbers, addresses or awards. What is missing stays empty, and the report lists it for
  the owner.
- Only photos that the owner has the right to use. Note where each one comes from.
- **Test data is another script**, for local use only: every list with 0, 1, 7 and 200 records, long titles, a title in another script, a
  record without a picture. Pickers, menus and paging fail at 200, and the design fails at 0 and 1.

## 5. How CMS, API and site talk

### 5.1 Routes

Every list uses the standard set of `backend.md`, "Addresses". On top of it:

| Route | Does |
|---|---|
| `GET /pages/public/:slug` | **One answer for one page**: the page, its SEO, its shown sections with items, links as addresses, chosen records as cards |
| `GET /site/public` | Settings, menus and running notices in one answer. Every page needs them |
| `GET /pages/:id/sections`, `GET /pages/:id/sections/:key` | For staff: all sections with their state, or one with hidden items |
| `PUT /pages/:id/sections/:key` | Saves a section and its items in one transaction. Creates it the first time |
| `PATCH /pages/:id/sections/:key/toggle` | Shows or hides a section |
| `POST /things/bulk-show`, `bulk-hide`, `bulk-delete`, `bulk-restore` with `{ ids }` | One statement for 1 to 500 rows |
| `POST /things/reorder` with `{ ids }`, `PATCH /things/:id/move` with `{ position }` | Order (8.5) |
| `GET /things/export` + the list's filters | The filtered list as CSV |
| `GET /things/deleted`, `POST /things/:id/restore` | Section 3.2 |
| `GET /navigation`, `PUT /navigation`, `GET /site-settings`, `PATCH /site-settings` | The one row |
| `GET /seo/:type/:relatedId`, `PATCH /seo/:type/:relatedId` | SEO of one record |
| `GET /seo/public/redirects`, `GET /seo/public/sitemap` | Whole lists of small rows: from, to, type. Address, date |
| `POST /uploads/image`, `POST /uploads/file`, `GET /uploads/:id`, `GET /uploads/:id/original` | A picture (14.5), a PDF or video (16.10) |
| `GET /uploads`, `GET /uploads/:id/uses`, `POST /uploads/:id/replace` with `{ by }`, `DELETE /uploads/:id` | The library (16.11) |
| `GET /messages`, `GET /messages/:id`, `POST …/opened`, `PATCH …/status`, `PATCH …/note` | An inbox (16.13) |
| `GET /staff`, `POST /staff`, `PATCH /staff/:id`, `POST /staff/:id/invite`, `DELETE /staff/:id` | Staff (16.14) |
| `GET /links?types=page,tour&search=ever`, `GET /links?ids=…` | Finds pages and records for every picker, 20 at most, and names chosen ones |
| `GET /links/used?type=tour&id=…` | Every place that links there |
| `POST /<form>/public` | A visitor's message. Answers with a text, never with the stored row |
| `GET /dashboard/unread`, `GET /dashboard` | Counts, newest items, what needs action |

The API refuses a key the template does not have, a field the registry does not name, too many items, unsafe links, and a change of
template after creation. A rule that only the CMS keeps is not a rule.

### 5.2 One save, from click to website

```text
form -> zod check -> API client -> guard (login, role) -> DTO (kinds) -> clean text -> registry check
     -> transaction: lock the row, compare updatedAt, section, items, usages, audit log
     -> { message, data } -> "Saved", and the CMS lists refresh
     -> after the commit: the site's /api/revalidate with the changed tags -> visitors see it at once
```

Code: 16.4 the save, 16.5 the controller. What it decides:

| Question | Answer |
|---|---|
| Replace the items or compare them? | The full list is sent. Rows with a known id are updated, new ones get an id from the server, missing ones are deleted |
| Why keep ids? | "Used in", versions, `#anchor` links and the open row in the form survive. An id of another section is not accepted: the row gets a new one |
| Order | The place in the sent list, from 0, for each role. Never a number that staff type |
| How many queries? | The same for 1 item and for 60: one `INSERT … ON CONFLICT` for all items |
| Two first saves at once | The unique index lets one create the row. The other waits, and gets the 409 |
| Something fails halfway | Nothing changed. Never a section without its items |
| What is inside the transaction | Only the database. The call to the site comes after. **Every query goes through the transaction's manager.** One through the pool waits for a second connection, and with a full pool for ever |

### 5.3 What the form sends

**New project: files first, then plain JSON.** The picture or PDF is uploaded when staff press Apply, and the form sends its value.
That removes the usual multipart bugs: `"false"` that becomes `true`, wiped pictures, numbers as text. Unused uploads are cleaned up.
A project that already sends files with the form keeps doing so (`backend.md`, "Multipart, for forms that send file and text together").

| Case | Send |
|---|---|
| Picture | The `Picture` value. `null` when removed |
| Text that was emptied | `""` in a section, `null` in a record's column. Never drop it, or staff can never clear a field |
| Number that was emptied | `null`, never `0` and never `NaN` |
| Items | The full list in order. Send `[]` when staff removed them all. Leave it out only when the registry gives the section no `items` |
| Unchanged since loading | `updatedAt` of the version that was opened (section 10). `null` for a section that was never saved |
| Open tabs, previews, counters | Nothing |

Why two kinds of empty: the texts of a section lie partly in columns and partly in jsonb, so they all go in and out as `""`. A record has
real columns, where `NULL` is the one value for "nothing" that `UNIQUE` and `coalesce` understand.

Large files are written to disk while they arrive (16.10). Above 50 MB, or with S3 or R2, the browser sends them straight to the storage
with a signed address: `security.md`, "Taking a file".

### 5.4 What the site gets

**One page is one call for its content and one for the frame** (settings, menus, notices), both cached. Ten sections must not make ten calls:
each one can fail alone, and together they are as slow as the slowest.

- `publicPage` (16.6) needs 3 queries plus one for each kind of linked or chosen record, however many sections there are.
- Inside links leave the API as `{ href }`. A link to a hidden page is `null`, and the site draws no button.
- Hidden sections, hidden items and fields that `showIf` hides never leave the API. Neither do ids of staff, notes, `original_key` or drafts.
- **Targets**, measured as JSON before compression: a page 100 KB, a card 1 KB, a row of a staff list 2 KB. A card never carries the long text.
- A list page gets its first page of cards in the same answer or in one more call, never in a call per card.
- Headers: `backend.md`, "HTTP cache". Staff routes are `no-store`, public ones `public, no-cache` with the `ETag` of Express. A public
  answer that a proxy may keep for a minute brings the old text back right after a save.

### 5.5 Shown on the site at once

The API calls the site **after the commit and only when the save worked**, with a secret (code 16.9). The save waits for the first try, 5
seconds at most, so "Saved" means "on the site". Two more tries, after 2 and 10 seconds, run behind it. A failure is logged and never fails
the save. The site also refreshes by itself after a minute, as the backup.

```ts
// site: app/api/revalidate/route.ts (Next.js 16. Check the signature in node_modules/next/dist/docs)
import { createHash, timingSafeEqual } from 'node:crypto';
import { revalidateTag } from 'next/cache';

const hash = (text: string) => createHash('sha256').update(text).digest();
const TAG = /^[a-z][a-z0-9-]{0,40}(:[a-z0-9-]{1,80})?$/; // tours, page:about-us

export async function POST(request: Request) {
  const secret = process.env.REVALIDATE_SECRET;
  if (!secret || !timingSafeEqual(hash(request.headers.get('x-revalidate-secret') ?? ''), hash(secret))) {
    return new Response('Unauthorized', { status: 401 });
  }
  const { tags = [] } = ((await request.json().catch(() => null)) ?? {}) as { tags?: unknown[] };
  const known = Array.isArray(tags) ? tags.filter((tag): tag is string => typeof tag === 'string' && TAG.test(tag)).slice(0, 50) : [];
  for (const tag of known) revalidateTag(tag, { expire: 0 }); // 0: the next visitor already gets the new text
  return Response.json({ revalidated: known.length });
}
```

- `{ expire: 0 }` is the form that Next.js documents for a call from another service. The next visitor waits for the new text, and staff see their
  change on the first look. With `'max'` the old text shows once more, and staff say "it does not work".
- **The price of it:** after `{ expire: 0 }` the old page is gone. If the API goes down before the next visitor comes, that visitor gets the error
  page, not the last good one (tested, `frontend.md`, "Caching, version 16"). The window is small, because the API has just answered the save.
  Pages that were not just saved do keep their last good version in an outage.
- **What each failure looks like**, tested with a production build of Next.js:

| Case | Save | Site |
|---|---|---|
| All well | "Saved" after about 0.1 s | The next request has the new text |
| Wrong or missing secret in a call | - | 401, nothing cleared |
| The two secrets differ | "Saved", a warning in the log | The old text, and the new one within a minute |
| Site down or restarting | "Saved" | Back with the old text, and right after the next try |
| API stops in the middle of a save | "No connection", the text stays in the form, nothing is stored | The last good page, also after a minute |
| API stops right after a save, before a visitor came | "Saved" | An error page until the API is back |

- One save calls the site **once**, with all its tags. A bulk action too.
- Several copies of the site need a shared cache, or one copy shows the old text.

### 5.6 Which save clears which tag

Tags are few and plain. The API has this table as one function, so that no service forgets one.

| Saved | Clears |
|---|---|
| A section, or a page's SEO | `page:<slug>` |
| A page: title, slug, shown, created, deleted | `page:<slug>` (old and new slug), `pages` (menus, sitemap, links), `redirects` when the slug changed |
| A record of a list (tour) | `tours`: its own page, the list, every page that shows its card, the sitemap |
| A category or region | Its own tag and the tag of the list below it |
| Testimonials, FAQs, team | Their list tag |
| Menus, settings, notices | `site` |
| A redirect | `redirects` |
| Starter content, import, a restored backup | `all` |

- The site puts the tags on its reads: a page carries `page:<slug>`, `pages`, `all`, and the tag of each list whose cards it shows. Let the answer
  of `publicPage` name these lists, so that the site need not know.
- Clearing one tag too many costs one slow request. Clearing one too few is a bug that staff report as "the CMS does not work".
- A notice starts and ends without a save. The site compares its dates when it draws, or in the browser.

### 5.7 Data in the CMS

- The API client, the login window, the query client, `useList` and `useToggle` are those of `frontend.md` ("The client", "The code"). Do
  not write others. One API client, and one place that turns an error into a sentence.
- Everything from the API lives in TanStack Query. Never copy it into a store or `useState`: two copies disagree.
- **A form reads its record fresh** (`gcTime: 0`) and never refreshes it under somebody who types (`staleTime: Infinity`). An old version in
  a form is a conflict that waits.
- A save clears the lists of that resource, and what shows its numbers: bell, dashboard, content check.
- Log out clears the whole cache. The next person must not see a flash of the last one's data.
- `VITE_API_URL` is the origin only. The client adds `/api/v1`. The build stops when it is missing in production.

## 6. The fields

### 6.1 All of them

| Field | How it works | Limits |
|---|---|---|
| Short text | A counter that advises and never blocks: amber short, green good, red long | Hard limit = column |
| Long text | Plain, and line breaks are kept on the site (`white-space: pre-line`). "One per line" for simple lists | 2,000 |
| Rich text | Only where the design shows a document or an article (6.2) | 50,000 as HTML |
| Picture | The image editor (14). File name and alt text beside it | 25 MB |
| Video link | Any address of YouTube or Vimeo, stored as provider and id (`videolink`, 6.4) | |
| Own video, PDF | Upload with progress and Cancel, the file name as a link, replace, remove (6.4). Limits shown before | PDF 20 MB, video 50 MB |
| Icon | A picker with search, not a name to type. Offer the 30 to 60 icons that fit the design, not 1,500 | |
| Button | **Text** and **link** side by side. One without the other is refused | Text 2 to 25, hard 40 |
| Choice | A dropdown of what the design supports | |
| Records | "Choose 3 tours": searchable, in the chosen order. A chosen record that is hidden stays, with the badge "Hidden" | 12 unless the design says |
| Date | The browser's own field, so a known date can be typed. A moment is shown in the site's time zone and stored in UTC | |
| Price | Number and currency. The site formats it. An offer price must be lower | 2 decimals |
| Phone | Any spelling is accepted, stored with the country code (`+977…`) | |
| Slug | Fills itself from the title **on create only**. Shows the full address below | 80 |
| Order | Move up and down. No number to type (8.5) | |
| Show switch | On every page, section, item and record. Hidden content is kept | |

**Good lengths** for the counter. The hard limit is about twice the good one, and is the same in database, API and form.

| Text | Good | Text | Good |
|---|---|---|---|
| Small line above a title | 3 to 30 | SEO title | 50 to 60 |
| Title | 20 to 60 | SEO description | 140 to 160 |
| Short title on a card | 3 to 30 | Question | 15 to 120 |
| Subtitle | 20 to 120 | Name of a person | 3 to 60 |
| Text on a card | 80 to 160 | Alt text | 10 to 125 |
| Paragraph | 50 to 300 | Caption | 5 to 100 |

- Labels are short and plain. A hint only where people would get it wrong, and a real example as placeholder. A star only on what is truly needed.
- The placeholder is never the label: it goes away while typing.
- `showIf` hides a field that makes no sense yet ("Offer price" when "On offer" is off). Its value is kept and not sent to the site.
- A word that the site fills in is named in the hint: "Write {year} for the current year."
- **All text that comes in is cleaned** once in the API (16.3): Unicode NFC, no NUL (Postgres refuses it with a 500), no invisible letters,
  `\n` as line end, no spaces at the ends.

### 6.2 Rich text

**New project:** Tiptap 3 (MIT core), code in 15.10. An existing project keeps its editor.

| Place | Allows |
|---|---|
| A paragraph inside a section (`short`) | Bold, italic, link, lists. Better still a plain text field |
| Article, legal page (`article`) | Also H2 to H4, quote, line, table, picture. A caption is a normal line below it |
| Never | H1, fonts, sizes, colours, alignment, underline, HTML source, iframe |

- What is not in the list is not in the toolbar, falls off when it is pasted, is not stored by the API and not drawn by the site. **One
  allow-list, 16.3**, on save and again when the site draws. An editor that offers what the site strips makes staff doubt everything.
- **The writing area looks like the site.** Each place has a theme (`legal`, `article`, `on-dark`) with the fonts, widths and colours of its
  website section, from the same CSS variables.
- **Text from Word or Google Docs** loses its styles by itself, since the editor knows only its own kinds. Test with a real document: lists,
  tables, quotes. A picture does not come along: say so in the hint.
- **Commit on each change, never on blur**, or a quick Save loses the last words.
- When the form gets other content ("Undo changes", "Load theirs"), the editor must take it over. The code does.
- An empty editor gives `""` and not `<p></p>`, or "needed" is always satisfied.
- An editor must keep what it cannot edit. Open an old text with a table, save it unchanged, and compare: the table is still there.
- **Tables:** the first row is the header. On the site each table sits in a box that scrolls sideways, or the page does on a phone.
- **Pictures in an article** come through the "Picture" button: the same field as everywhere (upload, library, editor), and no picture
  without alt text. Width and height go into the text, so the page does not jump. Only addresses under `/uploads/` are kept, so nobody shows
  a picture from another site or a tracking pixel. They count as "used in" too.
- After adding a picture the cursor must stand **behind** it. An editor leaves it selected, and the next letter typed replaces the picture.
- **Videos** are never HTML from staff. They have their own field beside the text (6.4), not a button in it.
- **Links** inside an article are stored as addresses. A changed slug is caught by the redirect, and the content check finds dead ones.
- The site builds the table of contents from the H2s, with ids made from their text, and `-2` for a repeated one.
- The editor is 144 KB compressed. Load it only on screens that have it (`lazy`).

### 6.3 Links

- A link field searches pages and records by name and takes an address too (code 15.7). The API refuses all but these: `/page`, `#part`,
  `https://`, `http://`, `mailto:`, `tel:`. `javascript:` and `//other.example` are attacks.
- An inside link is stored as type and id, and the address is made when it is read. A new slug breaks nothing.
- **New tab** is decided by the site: outside links and PDFs open a new tab with `rel="noopener"`, inside links never do. One `CmsLink`
  component on the site does this for every link. Staff do not see a switch.
- **Hiding, moving or deleting a page first lists every place that links to it**, each with a link to fix it. `link_usages` is written with
  each save.
- The phone number and WhatsApp exist once, in the settings. Buttons can point to "our phone".
- A chosen page that is hidden shows "(hidden)" in the field, and the site leaves the link out.

### 6.4 Video and PDF

| | Rule |
|---|---|
| Video from YouTube or Vimeo | **Default**, field type `videolink`. Staff paste any address of it (watch, share, shorts, live, embed, unlisted Vimeo). `readVideo` in 15.1 keeps provider and id, and refuses all else |
| How it is drawn | A picture with a play button. The player loads on the click: no cookies before it, and much less to load. `youtube-nocookie.com`, a `title`, and `referrerpolicy="strict-origin-when-cross-origin"`: without a referrer YouTube can answer "Error 153" |
| Own file | Only a short silent loop behind a hero: MP4 (H.264), 10 seconds, 1080p, under 5 MB. `muted`, `playsInline`, `loop`, always with a still picture, and the picture alone with "reduced motion" |
| Longer own films | Not from the web server. A video service |
| Video with speech | Captions, or the text below it |
| PDF | A readable name: "price-list-2027.pdf". The server checks that the bytes start with `%PDF-`. The link says what it is: "Price list (PDF, 2 MB)" |
| Replacing a PDF | A new file with a new name. All links follow, because they point to the upload |
| A PDF that everybody must read | Make it a page. A PDF is bad on phones and in search |

## 7. What becomes what: modelling the content

### 7.1 The decision

Ask in this order and stop at the first yes.

| Question | Then it is | Example |
|---|---|---|
| Does only a developer ever change it? | **Static code** | "Read more", labels of a form, error texts |
| Does a visitor send it? | **A form with an inbox** | Contact, booking, newsletter |
| Does it have its own page, or are there more than about 8, or does it show in two places, or is it filtered? | **A list** (own table) | Tours, posts, team, testimonials, FAQs |
| Is it the same on every page? | **A setting** or a **menu** | Phone, logo, social links |
| Is it repeated inside one section of one page? | **Items of the section** | Three steps, four numbers |
| Else | **A field of the section** | Title, text, photo of a hero |

- When unsure between items and a list: does the owner say "our testimonials" as a thing? Then it is a list.
- A legal page is a page with one rich text. A landing page for a campaign is a template.
- Text that sits **on** a picture is a field, never part of the picture: search must read it, and a phone must show it larger.

### 7.2 How things relate

| Thing | Rule |
|---|---|
| **Category** (one per record) | A small list with title, slug, order. A foreign key on the record. A page of its own only if the design has one |
| **Tags** (many per record) | A join table. Chosen from a list, not typed freely, or there will be "Trek", "trek" and "Treks". Leave tags out if nobody filters by them |
| **Related records** | By default automatic: same category, newest, not itself, 3 to 6. A picker on top only if the owner wants to choose |
| **Featured** | A switch on the record when the order does not matter. A `records` field in the section when staff choose three in an order. Not both |
| **Order** | `display_order` when staff decide. The date for posts and events. Never both on one list |
| **Dates** | The publish date can be set back, never invented. "Updated" shows only when the content really changed, and is never before the publish date. A future date does not publish by itself unless 19.3 is built |
| **Prices** | One number and one currency. "From" is a switch on the record. The site formats |
| **People** (author, guide) | One team list. A post points to its author. Deleting asks for a replacement |
| **Numbers** ("4,500+ flights") | Text, not a number: staff write "+" and "24/7" |
| **Counts that the system knows** ("12 tours") | Counted, never typed |

### 7.3 Common lists

Every one also has the show switch, and who changed it and when. "SEO" says whether each record has its own page, and its structured data type.

| List | Fields (needed ones in bold) | List columns | Filters | Order | SEO |
|---|---|---|---|---|---|
| **Tours, products** | **title**, **slug**, category, **photo**, gallery ≤ 20, short text, long text, facts (label + value) ≤ 12, highlights ≤ 10, itinerary ≤ 40, included and not included, price, currency, offer price, featured, FAQs, final button | Photo, title, category, price, featured, SEO | Category, featured, hidden, without SEO | Staff | Yes: `Product` |
| **Departures, events** | **record or title**, **start**, end, seats, price, note. Booked is counted, never typed | Date, title, seats "4 of 12", state | Month, record, full | Date | `Event`, if it has a page |
| **Blog posts** | **title**, **slug**, **photo**, category, **author**, publish date, **text**, summary, FAQs ≤ 10, related ≤ 6 | Photo, title, category, author, date, SEO | Category, author, hidden | Newest first | Yes: `BlogPosting` |
| **Categories, regions** | **title**, **slug**, photo, short text | Title, number of records | none | Staff | Only with a page |
| **Team** | **name**, **role**, photo, short text, long text, email, social links ≤ 5, group | Photo, name, role, group | Group | Staff | `Person`, if it has a page |
| **Testimonials** | **name**, from (place or company), **quote** ≤ 600, stars 1 to 5, photo, record it is about, date, source link | Photo, name, about, stars | Stars, record | Staff | No. Never invented ones |
| **FAQs** | **question**, **answer** (short rich text), group | Question, group | Group | Staff, in each group | `FAQPage` where shown |
| **Gallery** | **title**, photos ≤ 60 with alt and caption, category, date | First photo, title, number of photos | Category | Staff or date | Only with a page |
| **Documents** | **title**, **file**, group, date, short text | Title, group, size, date | Group | Date | No |
| **Prices, plans** | **name**, price, per ("person", "month"), points ≤ 10, highlighted, button | Name, price | none | Staff | No |
| **Awards, partners, logos** | **name**, **logo**, link, year | Logo, name, year | none | Staff | No |
| **Jobs** | **title**, **slug**, place, kind, **text**, last day | Title, place, last day, applications | Open, closed | Date | Yes: `JobPosting` |
| **Places, branches** | **name**, address, phone, email, hours, map position, photo | Name, town, phone | none | Staff | `LocalBusiness` |

Take from a row only what the design shows. Gallery, facts and FAQs of a record are child tables with `display_order`, saved with the
record in one transaction, like items.

### 7.4 Common sections

"Head" is: small line above ≤ 40, **title** ≤ 120, text ≤ 400. Pictures name their preset (14.3).

| Section | Fields | Items (least to most) |
|---|---|---|
| **Hero** | Head, photo `hero`, main button, second button | Slides 1 to 5, only if the design has a slider: photo, title, text, button |
| **Banner** of an inner page | Title, text, photo `banner` | none |
| **Text and photo** | Head with rich text `short`, photo, button | Points 0 to 6: text |
| **Numbers** | Head | 2 to 6: **number** ≤ 12, **label** ≤ 40 |
| **Features, reasons** | Head, photo | 2 to 8: icon, **title** ≤ 60, text ≤ 200 |
| **Cards** | Head, button | 2 to 12: photo `card`, **title**, text ≤ 200, link |
| **Steps, how it works** | Head | 2 to 8: **title**, text ≤ 300, photo. The number comes from the place |
| **Records** (tours, posts) | Head, button, "Choose 3" or the newest | none. `source` links to the list |
| **Testimonials** | Head | none. From its list |
| **FAQ** | Head, button | From its list by group, or 2 to 15: **question**, **answer** |
| **Gallery** | Head | 3 to 24: photo, caption ≤ 100 |
| **Logos** | Title | 3 to 20: **name**, logo, link |
| **Call to action** | Title, text, photo, two buttons | none |
| **Rich text** | Title, updated on (date), rich text `article` | none |
| **Timeline, history** | Head | 2 to 20: **year** ≤ 20, **title**, text, photo |
| **Prices** | Head, note below | From its list, or 1 to 4 plans |
| **Comparison** | Head, names of the columns ≤ 4 | 2 to 20 rows: **label**, one value for each column |
| **Video** | Head, video address, still picture | none |
| **Contact, map** | Head, photo, map address. Phone, email and address come from the settings | none |
| **Form** | Head, text beside it, text after sending | Choices of its subject field 0 to 10 |

Ask for each section: what if the title is twice as long, if there is one item, if there are twelve, if the photo is missing? The limits in
the registry are the answers, taken from the design. Sections with several looks (a hero with photo, video or slider) get one `select` that
chooses the content kind, and `showIf` for the rest.

## 8. Lists

### 8.1 What a list screen does

```text
[ Search by title…        ] [ All regions v ] [ Reset ]                       [ Export ] [ Create tour ]
[ ] Cover   Title               Region     Price    SEO       Actions
[ ] [img]   Everest Base Camp   Everest    $1,100   Missing   edit  seo  (on)  delete
1–20 of 57    Rows per page [20 v]                              Previous  [1] 2 3  Next
```

The table, paging, search box, states and what must happen when: `frontend.md`, "Tables and lists". The whole screen for a CMS is `ListScreen`
(15.12), so **a new list is one config of about 30 lines** (15.14). A CMS adds:

- Actions sit at the right in the same order everywhere: edit, SEO, show switch, delete. Icons with a tooltip and a name that says the row:
  "Edit Everest Base Camp", not "Edit" fifty times.
- Hiding and deleting ask first and say what will happen, by name. Showing does not ask.
- Edit opens the record, and "Back to the list" returns to the same page, search and filters (`?back=`).
- "No tours yet" has the button that creates the first one.
- A useful filter in every list: "Hidden". In every list with pages: "Without SEO". At most 4 filters beside the search.
- Default order: what staff do next. An inbox shows the newest first, a list with an order shows that order.

### 8.2 Everything a row shows comes with the row

**A table with 50 rows makes one request and a fixed number of queries, not 50.** The browser never asks for a row's category name, count,
picture or SEO state, and the API never asks the database for them in a loop. The paging code (`paginate`, `applySort`), the ways to load
related rows and the test that counts queries: `backend.md`, "Lists and paging" and "No queries in a loop (N+1)". A CMS row carries:

| Shown | Comes from | How |
|---|---|---|
| Name of the category, author, who changed it | Join on the foreign key | `LEFT JOIN`, so a record without one still shows |
| Small picture | The upload's thumbnail (160 px), never the original | A lookup by the upload's primary key |
| Number of children | Counted for the ids of the page | A sub-select or one `GROUP BY`, with an index on the foreign key |
| "SEO missing", "noindex" | Join on `seo`, one row per record | `LEFT JOIN … AND s.seo_type = 'tour'` |
| Never | Long texts, galleries, whole jsonb values | Name the columns, no `SELECT *` |

The rows of the tours list in one query, and `count(*)` with the same `FROM` and `WHERE` in a second. Tested: 2 queries for 45 rows as for one.

```sql
SELECT t.id, t.title, t.slug, t.price, t.currency, t.is_active AS "isActive", t.is_featured AS "isFeatured", t.updated_at AS "updatedAt",
  r.title AS "regionTitle",
  (SELECT u.thumb_url FROM uploads u WHERE u.id = (t.image->>'uploadId')::uuid) AS thumb,
  (SELECT count(*)::int FROM departures d WHERE d.tour_id = t.id AND d.deleted_at IS NULL) AS "departureCount",
  coalesce(s.title, '') <> '' AND coalesce(s.description, '') <> '' AS "hasSeo", coalesce(s.no_index, false) AS "noIndex"
FROM tours t
LEFT JOIN regions r ON r.id = t.region_id
LEFT JOIN seo s ON s.related_id = t.id AND s.seo_type = 'tour'
WHERE t.deleted_at IS NULL AND … ORDER BY t.display_order, t.created_at DESC, t.id LIMIT $1 OFFSET $2;
```

- The filters that build `WHERE` are **one function** for rows, total and export. Written twice, one day they differ, and the pager lies.
- A join to a table with **many** rows for each record multiplies the rows and cuts the page short. Count in a sub-select.
- The choices of a filter come from their own small request (regions: id and title). Never build the label of a cell from that list: it has 100
  entries at most, and row 101 shows "–".
- Inboxes and activity that grow without end use a cursor: `meta: { limit, nextCursor }` and "Load more".

### 8.3 Search and sort

- Search waits 300 ms, sends nothing while letters are half typed (Nepali, Chinese, Japanese), and cancels the old request, so a late answer never
  replaces a newer one. `useSearchDraft` does it.
- It looks in title and slug, for people in name, email and phone. The placeholder says in what: "Search by name or email…". `%` and `_` are
  escaped, or a search for "50%" finds everything.
- Sort is `sort=title` or `sort=-createdAt`, from an allow-list in the API. Only headers that help get one: title, date, price.
- A filter by date has from and to, both included, as days in the site's time zone.

### 8.4 The show switch

- It moves at once, and moves back **with a message** when the API refuses (`useToggle` in `frontend.md`).
- The API flips it, so two clicks in the wrong order would end wrong: the switch of that row is locked while its request runs.
- It changes `updated_at`. Somebody with the form open then gets the conflict message, instead of showing the record again by accident.
- When hiding breaks something (a menu item, a button on Home) the question lists it.

### 8.5 Order

| List | How |
|---|---|
| Items in a form | Move up and down, saved with the form |
| Up to about 200 records | A screen "Change order": photo and name only, all of them, up, down, drag, and **"Move to place…"**. Save sends all ids once |
| Longer lists | The same for the rows of one page: the ids share out the places they held. "Move to place…" goes across pages |
| While a search, filter or other sort is on | Not possible, and the screen says so |
| Lists ordered by date | No order at all |

- `reorder` and `moveTo` (16.7) are one statement each, and write only rows whose place changed.
- **Everything that changes places takes the same lock first:** reorder, move, create, restore, delete and bulk. Tested on PostgreSQL with
  12 people sorting at once while others add, delete, hide and save: no double place, no gap, no deadlock. Without the lock the same test
  stood still with 138 deadlocks in the log.
- A list on the screen may be old. Ids that were deleted meanwhile are left out, and new rows keep their place.
- A new record goes to the end. Order numbers are never shown or typed.
- Dragging is an extra. The buttons must be there: WCAG 2.2 asks for a way without dragging.

### 8.6 Actions on many rows

- Tick rows, then Show, Hide or Delete. The bar says how many are selected, also from other pages, and has "Clear". A change of search or
  filter clears the ticks.
- The question names the number: "Delete 3 tours". One request and one statement, all or nothing. The answer says "3 tours deleted".
- "All 1,240 that match" is another action with its own rules (`backend.md`, "Actions on many rows"). Build it when somebody needs it.
- Useful extras: "Move to category…", "Mark done" in an inbox.

### 8.7 Export

- It gives exactly what is filtered, all pages, and the button names the number: "Export 214". The API makes it, because the browser has
  only one page. Rules and code: `backend.md`, "Exports".
- Ids become readable names, and the columns have the labels of the screen.
- Only roles that may see all of it. An export of people's data is written to the activity log.

## 9. The screens

### 9.1 The frame

**Menu.** One config array drives the menu, breadcrumbs, page titles, role checks and counts: path, title, group, icon, roles, count key.
Grouped by the job people come to do:

| Group | Holds |
|---|---|
| Main | Dashboard |
| Requests | One inbox per form, with a red count of what is new |
| Website | Pages, menus, popups |
| One group per subject | Categories directly above their things: Regions, Tours, Fixed departures |
| System | Library, site settings, redirects, staff, activity |

- The words staff say out loud: "Tours", not "packages". At most seven in a group. A child list lives inside its parent.
- The whole menu fits an 800 px high screen without scrolling. If not, there are too many entries.
- Collapses to icons, and slides in on a phone. The active item is marked, and its group is open. Folded groups are remembered.
- **Top bar:** menu button, then "Visit site", light or dark, the bell, and the account menu.
- **Every screen:** breadcrumbs with real names (never an id), title, and one main button at the top right. The browser tab says "Everest
  Base Camp · Tours".
- A screen that the role may not see is not in the menu, and its address says "Your role does not allow this", not an empty screen.

### 9.2 List

Section 8.

### 9.3 Form

- Long forms are cut into **tabs in the order of the website page**: Basics, Overview, Highlights, … , Final button. The tab is in the address.
  Tabs are hidden, not unmounted, so typed text and files survive. More than 8 fields need headings, more than 20 need tabs.
- Short fields in two or three columns, long ones across. Related fields in a bordered box with a small heading ("Listing card").
- **A failed save opens the tab with the first mistake, focuses the field**, and marks each tab with its number of mistakes.
- The first check is on Save. After that a mistake goes away while it is corrected. No red fields while somebody types for the first time.
- **Repeated rows:** numbered, closed rows that show their title. Open one to edit. Show, move up, move down and delete on the row, and "Add step"
  **below** the last one. The focus stays on the arrow that was pressed, so five presses move a row five places.
- The save bar stays in view: Save, Undo changes, "Unsaved changes" or "Saved", View on site. Save keeps you on the screen.
- Save is never grey because something is missing: it says what. It is off only while a save or an upload runs.
- A new record can be saved early: only what the site truly needs is required, and it starts hidden.
- After creating, the address becomes that of the record, with `replace`. Back leads to the list, not to an empty form that creates it twice.

### 9.4 Page: three tabs, each with its own address

| Tab | Holds |
|---|---|
| **Details** | Title, slug, template (fixed after creation), show switch, place in navbar and footer |
| **Sections** | A table in the order of the website: number, name, saved title or "Not filled in yet", updated, edit, show switch |
| **SEO** | The same form on every page and record (`seo.md`, "The SEO tab in the CMS") |

- Sections and SEO appear when the page exists. Before that there is only Details.
- There is no "Add section": the template decides, and lists also what was never saved. Opening one and saving creates it.
- Staff can add pages from the templates that are marked as free to use. Home and other single pages cannot be added or deleted.
- A new page starts **hidden and empty**. Copied sample text goes live by mistake. The site answers 404 until it is shown and one section
  has words.
- Section screen: one generic form from the registry (15.11), with links to the previous and next section.
- A section that is fed by a list says so and links there.
- The list of pages has a column "Shown in": Navbar, Footer, or nothing.
- Legal pages (privacy, terms, refunds) are one template used by many pages.

### 9.5 Numbers of the layout

| Thing | Value |
|---|---|
| Side menu | 256 px, 48 px folded, 288 px as a drawer under 768 px |
| Entry in it | 32 px high, icon 16 px, text 14 px, group name 12 px |
| Top bar | 56 px |
| Content | At most 1152 px wide, 24 px side space, 16 px on a phone |
| Form | One column up to 768 px, then two. Rich text at most 768 px wide |
| Screen title, card title, text, hint | 24 px / 600, 16 px / 600, 14 px, 12 px. Inputs 16 px on a phone, or iOS zooms in |
| Space between fields, blocks | 20 px, 24 px |
| Input, button, icon button | 36 px. In table bars 32 px. On a phone 44 px touch area |
| Table row, head | 52 px, 40 px |
| Picture in a row | 40 px, `loading="lazy"`, from the 160 px thumbnail |
| Switch | 32 × 18 px, at least 24 px to touch |
| Corners, lines, shadow | 8 px, 1 px, one small shadow for things that float |
| Toast | Bottom right, 4 seconds. Errors stay until closed |

- **A grid that holds a table needs `grid-cols-1`** (`minmax(0, 1fr)`), or it grows as wide as the table. This is the usual cause of a page
  that scrolls sideways on a phone. The table scrolls inside its own box.
- Inboxes, which people do open on the phone, become cards there.

### 9.6 Look

Clean and calm: white cards on a very light ground, thin borders, small radius, soft shadow, one accent colour of the brand. Red only
for errors, counts and delete. One icon set. No decoration that says nothing, no charts that nobody acts on, no line under each title.

| Badge | Colour | Used for |
|---|---|---|
| New | Accent | Unread message |
| Shown, done, paid | Green | |
| Waiting, planned, "SEO missing", "Few left" | Amber | |
| Failed, cancelled, full | Red | |
| Hidden, ended, draft | Grey | |

The word always stands in the badge: about one man in twelve does not see red and green as different.

Colours are the tokens of `frontend.md`, "The file, with dark mode and no flash", with the changes in 15.2. Both modes are measured there.
Measure again when you put in the brand colour. If the CMS forbids inline scripts in its security policy, the small theme script is a
**file** in the head.

### 9.7 Accessibility, piece by piece

General rules: `frontend.md`, "Accessibility: WCAG 2.2 AA". In a CMS:

| Piece | Must |
|---|---|
| Field | A visible label tied with `for`, hint and error by `aria-describedby`, `aria-invalid` when wrong |
| Error in a form | A sentence in the save bar (`role="alert"`), a text at the field, focus on the first one, the number of mistakes on each tab |
| Row actions | Each names its row |
| Switch | A name that says what: "Show Lake on the site". Not "Status" |
| Question before deleting | Focus on Cancel, the button says the verb ("Delete 3 tours"), not "OK" |
| Repeated rows | Buttons to move, the new place is spoken ("Now 2 of 5"), the focus stays on the button |
| Search with a list | `role="combobox"`, arrows, Enter, Escape, the active entry by `aria-activedescendant` |
| Picture field | A real file input under the label, so the keyboard opens it. Dropping is an extra |
| Image editor | A slider **and** a number for each value (14.10) |
| Rich text | A name, `role="textbox"`, buttons with `aria-pressed` |
| Toast | Nothing important **only** in a toast |

Check with axe on each screen, in both modes, and once with the keyboard alone. axe finds only a part of all problems.

### 9.8 Keys

| Key | Does |
|---|---|
| Cmd or Ctrl + S | Saves the form. Always |
| Cmd or Ctrl + B | Folds the menu, but not in the rich text, where it is bold |
| Cmd or Ctrl + K | Quick search, if built (19.4) |
| Escape | Closes the window on top. Never leaves a form |
| Enter in a one-line field | Saves the form. In a search inside the form it chooses. In a window over the form it must **not** save the form behind: draw windows outside it (portal) |

No single-letter keys: they fire while somebody dictates or types elsewhere.

## 10. Nobody loses work

| Danger | Protection |
|---|---|
| Leaving with changes | The router asks, and so does the browser on close. Empty and missing count as equal, or it asks for nothing. Changing a tab of the form does not ask |
| Two people on one record | The form sends the `updatedAt` it opened. `UPDATE … WHERE id = $1 AND updated_at = $2`. No row: 409, "Changed by Maya at 14:05". The typed text stays, with "Load theirs" and "Keep mine" |
| The login expires while typing | The login window opens **over** the form (`frontend.md`, "The client"). The text stays, and Save works after it. No jump to the login page |
| Typing while a save runs | Those words stay and count as unsaved |
| A failed save, no connection | Everything stays on the screen, with the reason in plain words |
| Two clicks on Save | The second does nothing while the first runs |
| Something deleted by mistake | Soft delete, and Restore |
| The browser crashes | Not covered by default. Add it when texts are long (posts): the changed values in `sessionStorage` every 5 seconds, "Restore what you typed?" on opening, cleared on Save and on log out. Never for people's data |

- **409 has two meanings.** With `errors: [{ field: 'slug', … }]` it is a mistake in a field and shows there. Without `errors` it is the
  conflict above.
- Postgres keeps microseconds and JavaScript milliseconds, so an `updated_at` that made a round trip never matches. Use `timestamptz(3)`.
- A change of only the items also raises the `updated_at` of the section, or the next person does not notice.
- The form takes over **what the server stored** (trimmed, cleaned, with new ids), not what it sent.
- The form's start values hold **every** field, also the empty ones. A field that starts as `undefined` and becomes `''` makes the form
  "unsaved" by itself.
- Test each row of this table by hand once per project (section 20). They all look fine in a quick try.

## 11. The modules

### 11.1 Menus and footer

Code: 15.17 the screen, 15.16 its shape and limits, 16.12 the API and what the site gets.

- A screen for the navbar and one for the footer: add a page, a link or a dropdown, move up and down, hide without losing the place.
- One level deep. Limits from the design: for example 8 in the bar, 4 footer columns with 8 links.
- "Show in navbar" on a page writes into the **same** record. There is one truth for menus.
- An entry takes its name from the page until staff type another one. Entries have ids that never change, so a moved entry keeps its children.
- A menu item of a hidden page gets a "Page hidden" badge, and the site leaves it out. The counter "6 of 8" counts only what is shown.
- One row, so the conflict check (section 10) covers the whole menu.

### 11.2 Popup and announcement

A normal list, and a form with rows inside. The full config is in 15.21.

- A popup has an internal name, a place (all pages or one), **start and end date**, and slides (1 to 5): small label, title, text, picture,
  button.
- Its state follows from the dates and the switch: planned, running, ended, hidden. Nobody sets it.
- Two running popups for one place: the newest wins, and the list says so.
- On the site it opens after about 3 seconds, once per visitor, and again only when it changed. Easy to close, also with Esc. Never on a form.
- An announcement bar has a text, a link and the same dates.

### 11.3 Inbox

Code: 15.19 list, message and bell, 16.13 the API.

- Opens on what is not done. Status: new, read, done. Opening marks it read. Only a person marks it done, and the row says who and when.
- Columns: name, what it is about, when ("2 hours ago", the exact time on hover), status. Filters: status, from and to, form or subject.
- The detail shows every field, an internal **note**, Previous and Next, and Call, WhatsApp and Email buttons that open ready.
- What a visitor wrote is never changed, only status and note. It is shown as text, never as HTML.
- **Bell and menu counts:** one request gives the counts and the 15 newest items, on each page change and every minute. It rests while the tab is
  hidden. Above 99 it says "99+". The bell links to each item and says "All caught up" when there is none.
- **Where the visitor came from:** the site keeps the first page, the referrer and the campaign of the visit, and **every** form sends them. The
  server makes one label of it: "google / organic", "facebook / paid", "chatgpt", "direct".
- **Emails** go to chosen staff, and a confirmation to the visitor. The message is stored first: a mail server that is down must not lose a
  request. How mails are sent and tried again: `backend.md`, "The outbox". The CMS shows "Email not delivered" with "Send again".
- Spam: the rules of `security.md`. What looks like spam goes into its own filter, not in the bin.
- Personal data follows `security.md`. Files from visitors are private and need a login.

### 11.4 Bookings, seats and other counted things

- Seats change in one conditional statement, and "no row changed" means full: 409 (`backend.md`, "Counters, seats, stock").
- The form never sends the booked number back, or it overwrites a booking made meanwhile. The number of seats cannot go below what is booked.
- The server works out the price and stores what was booked, with the title and price of that day.
- "Full" and "Few left" follow from the numbers. Nobody sets them by hand.
- Status moves only along allowed steps, each with who and when. Cancelling asks for a reason.

### 11.5 Dashboard and content check

1. **Needs attention:** open requests by age, failed emails, notices that ended. Each line links to its fix. With none: "All caught up".
2. **The latest requests**, by name, each a link.
3. **Content check:** pictures without alt text, pages without a description, empty sections that are shown, links that lead nowhere, dates that
   have passed. Each line opens the field.
4. Plain totals, small and last. A number that cannot be loaded says so, and never shows 0.

The dashboard is one request of at most about 8 queries. The content check runs as a job each night and after a click on "Check now",
because it reads everything. An editor sees only cards of what the role may open.

### 11.6 Staff, roles, activity

Code: 15.20 the staff screen, 16.14 the rules in the API. Activity is only a config: 15.21.

| Screen | Owner | Admin | Editor |
|---|---|---|---|
| Dashboard | All | All | Content part only |
| Pages, sections, lists, library | Write | Write | Write |
| Delete, Restore, bulk delete | Yes | Yes | Delete only |
| SEO | Write | Write | Title, description, picture |
| Slug change, redirects, noindex | Yes | Yes | No |
| Menus, popups | Write | Write | Read |
| Inboxes, export | Yes | Yes | No |
| Site settings, tracking ids | Write | Write | No |
| Staff | Write | Read | No |
| Activity | All | All | Own |

- The API sends the person's permissions as words (`content.write`, `inbox.read`). The CMS hides what they may not do, and the API checks
  each request. No screen compares role names.
- Only an owner makes owners. Nobody can demote, switch off or delete themselves, and the last owner stays: the API checks it in the transaction.
- **Staff screen:** name, email, role, last login, state (invited, active, switched off). Actions: invite, resend, role, switch off, sign
  out everywhere.
- **Invite:** email and role. A link that works once and ends after 72 hours, stored as a hash. The person sets name and password there.
  Until then the row says "Invited", with "Send again" and "Withdraw". Nobody ever types a password for somebody else.
- Switching off ends all sessions at once. The person's name stays on what they wrote. Delete is only for an invite that was never used.
- **Two owners who switch each other off in the same second** must not both succeed. The code locks all owners first.
- Profile, a form like the site settings: "Where I am logged in" with "Log out everywhere", and name, email and password, each with the
  current password. A wrong one answers 400, because 401 means "log in again".
- **Activity:** who changed what and when, with a link. Written in the same transaction, never edited. Names of the changed fields, not
  passwords or personal values. Filters: person, kind, date. How long it is kept: `backend.md`, "Audit log".
- The first owner comes from a seed that reads env variables. No default password.

### 11.7 Site settings

One row, so no list and no id. The full screen is in 15.21.

- Names, logos for light and dark, favicon, share picture, phones, emails, address, opening hours, social links, notification addresses.
- Tracking fields take **ids**, never scripts, are checked by pattern, and load only after consent. The id and its on/off switch are two fields.

| Id | Pattern |
|---|---|
| Google Analytics 4 | `G-[A-Z0-9]{6,12}` |
| Tag Manager | `GTM-[A-Z0-9]{4,10}` |
| Google Ads | `AW-\d{8,12}` |
| Meta Pixel | `\d{14,17}` |

- Each one is really used by the site, and its security policy allows it. A field without effect is worse than none.
- Social links: only filled ones show. Each is checked against its own site (`facebook.com`).

### 11.8 The first hour of a new person

- **First login:** the dashboard says in three lines what to do first, with links: "Check the phone number", "Change the photo on Home",
  "Write your first post". Each goes away when it is done. No tour with bubbles.
- **Help lives where the question comes up:** a hint under the field, a line at the top of a screen that works in an unusual way. No manual
  that nobody reads.
- Every section row has "See it on the site", which opens the page at that section (`#stats`).
- Hand over with one page of text and pictures: log in, change a photo, add a post, answer a request, get help. And one hour with the real
  staff, where **they** hold the mouse.
- **The task test:** somebody who never saw the CMS does ten real jobs. Count the clicks and note each wrong turn. More than 6 clicks to
  change a photo on Home is too many.

## 12. The words

General rules: `frontend.md`, "Texts of the interface". The same words in every screen of the CMS:

| Not | But |
|---|---|
| Status: active, isActive | "Show on the site" |
| Publish and Save both | "Save", and a switch. "Publish" only with drafts (19.3) |
| Add new, New, Insert | "Create tour" for a record, "Add step" for a row |
| Submit, Update, OK | "Save", or the verb: "Delete", "Hide" |
| CTA, slug, eyebrow, hero banner | "Button", "Address", "Small line above", "Top of the page" |
| Null, N/A, empty | "–", or "Not filled in yet" |

| Moment | Text |
|---|---|
| Saved, created, deleted | "Saved". "Tour created". "“Everest” deleted" |
| Shown, hidden | Nothing: the switch shows it |
| Many | "3 tours hidden" |
| Order | "Order saved" |
| Invite | "Invite sent to maya@example.com" |
| Copy | "Link copied" |

| Question | Text below | Buttons |
|---|---|---|
| Hide “Everest”? | Visitors no longer see it. Nothing is deleted. | Cancel, Hide |
| Delete “Everest”? | It leaves the website now. You can restore it for 30 days. | Cancel, Delete |
| Hide “Contact”? | 4 places link to it: Home, Footer, … Their buttons go too. | Cancel, Hide |
| Change the address? | The old address will lead to the new one. | Cancel, Change |
| Leave without saving? | Your changes on this screen are lost. | Cancel, Leave |
| Back to the original photo? | Crop and colours go back. You can still press Cancel. | Cancel, Back to original |

| Failure | Text |
|---|---|
| Needed field is empty | "Title is missing" |
| Too long | "Use 120 characters at most" |
| Button without link | "Choose where the button leads" |
| Unsafe or broken address | "Use a page, https://, mailto: or tel:" |
| Slug | "Use small letters, numbers and hyphens". "Another tour has this address" |
| Too few, too many items | "Numbers: at least 2". The add button is off at the maximum, with "4 of 4" beside the name |
| Wrong picture | "Use a JPG, PNG or WebP picture". "This picture is larger than 25 MB". "This photo is small for its place" |
| HEIC from a phone | "This is an iPhone format. Export it as JPG" |
| Conflict | "Changed by Maya at 14:05. Your text is still here and not saved." |
| Picture was deleted meanwhile | "A picture on this form was deleted. Choose it again." |
| In use | "12 tours are in Everest. Move them first." |
| No right | "Your role does not allow this. Ask an owner." |
| No connection, timeout, 500, 429 | `frontend.md`, "What each error does" |

Write what is wrong and what to do, in the words of the screen. No "Oops", no "Invalid input", no code. Times in the site's time zone.

## 13. Speed

### 13.1 Of the CMS

| Matter | Do | Target |
|---|---|---|
| Start | One lazy file per screen (`lazy` of the router). The editor, charts and export only when needed | First load under 250 KB compressed, a screen after it under 50 KB |
| Moving on | Load the file of a screen when the mouse is on its link | A screen that was open before shows at once |
| Lists | 20 rows, thumbnails of 160 px, no originals. A list of 50 original photos is 100 MB | Answer under 300 ms, row pictures under 10 KB |
| Typing | Each field listens to its own value (`useWatch` with its name), not the whole form to every letter | No lag with 60 items |
| Items | Closed rows are light. From about 50 on, draw the fields of a row when it is opened | |
| Picture editor | Works on a preview of at most 1200 px, and on the full picture only on Apply (14) | A slider follows the finger |
| Pickers | 20 results, 250 ms after the last letter, from `GET /links` | Under 200 ms |
| After a release | An open tab asks for a file that is gone. Catch it and reload once, but not over unsaved text (`frontend.md`) | |

**The web server of the CMS:** `/assets/` for a year and `immutable`, `index.html` with `no-cache`, all other paths answer `index.html`,
compression on, no framing by others (`frame-ancestors 'none'`), `noindex`.

### 13.2 Of publishing

- From Save to seen on the site: under 2 seconds. On one machine it is 0.03 to 0.16 s, so a slow result means a missing tag or a site that
  cannot be reached, not a slow computer. This check runs each night on the test copy, never on the live site:

```js
// scripts/publish-time.mjs: changes the first text of Home, waits until visitors see it, changes it back. Only on the test copy.
const { API_URL, SITE_URL, STAFF_EMAIL, STAFF_PASSWORD, PAGE_ID } = process.env;
const json = { 'Content-Type': 'application/json', Origin: process.env.CMS_URL };
const login = await fetch(`${API_URL}/api/v1/auth/login`, {
  method: 'POST',
  headers: json,
  body: JSON.stringify({ email: STAFF_EMAIL, password: STAFF_PASSWORD }),
});
if (!login.ok) throw new Error(`Login answered ${login.status}`);
const headers = {
  ...json,
  Cookie: login.headers
    .getSetCookie()
    .map((c) => c.split(';')[0])
    .join('; '),
};
const address = `${API_URL}/api/v1/pages/${PAGE_ID}/sections/hero`;

async function publish(change) {
  const { data } = await (await fetch(address, { headers })).json();
  const { fields, items, updatedAt } = data;
  const title = change(fields.title);
  const start = performance.now();
  const answer = await fetch(address, { method: 'PUT', headers, body: JSON.stringify({ fields: { ...fields, title }, items, updatedAt }) });
  if (!answer.ok) throw new Error(`Save answered ${answer.status}`);
  const saved = performance.now() - start;
  while (!(await (await fetch(SITE_URL)).text()).includes(title)) {
    if (performance.now() - start > 90_000) throw new Error('Not on the site after 90 seconds');
    await new Promise((r) => setTimeout(r, 100));
  }
  return { saved: Math.round(saved), seen: Math.round(performance.now() - start) };
}
const mark = ` ${Date.now()}`;
const time = await publish((title) => title + mark);
await publish((title) => title.replace(mark, ''));
console.log(`Saved after ${time.saved} ms, on the site after ${time.seen} ms`);
if (time.seen > 2000) process.exitCode = 1;
```

- The site is not built anew for a change of content. Only its cache is cleared (5.5).
- New slugs are drawn on the first visit.
- Bulk actions and imports clear each tag once at the end, not per row.

## 14. Pictures: editor, storage, library

Every picture field opens the same editor. Staff pick a photo, frame it, correct it and press Apply. They never need another program and
never see a pixel number. **The code below is tested. Copy it**, and give it the look of the project.

### 14.1 What staff get

| Part | What it does |
|---|---|
| **Pick** | Click, drop a file, or choose from the library |
| **Crop** | A frame in the exact shape the design needs. Drag to move, zoom 1 to 4 times, turn by 90°, mirror, reset |
| **Remove background** | One switch and a strength slider. For logos and photos on a plain wall |
| **Light** | Brightness, contrast, highlights, shadows |
| **Colour** | Saturation, warmth, tint |
| **Look** | Opacity 0 to 100 %, blur 0 to 20 |
| **Focal point** | A click on the part that must stay visible when a phone shows another shape |
| **Texts** | File name and alt text, below the picture |
| **Edit again** | Opens the **original** with every slider where it was left. "Back to original" undoes everything |

It warns when the photo is too small for its place. It never enlarges one.

### 14.2 Three rules behind it

1. **The original is kept.** An edit is a small recipe (`edit`), and the file on the site is made from original + recipe. Without this,
   each edit crops the last crop and loses quality.
2. **Pixels or data?** Crop, light, colour and cut-out go into the file, because CSS cannot do them all and a share picture has no CSS.
   Opacity, blur and focal point are data, because the site applies them and one file can serve several places.
3. **One function draws the preview and the file**, so what staff see is what visitors get.

```ts
// Stored in the content, one jsonb value per picture field. Always write every number, so that no default can differ.
type Picture = {
  uploadId: string; src: string;            // '/uploads/lake-at-dawn-3f9a1c2b.webp'
  alt: string; name: string;                // alt text, readable file name
  opacity: number; blur: number;            // 0-100, 0-20
  focusX: number; focusY: number;           // 0-100, 50 is the middle
};
```

### 14.3 Shapes: one file for CMS and site

Each picture field names its preset in the registry. The site uses the same file for its `aspect-ratio`, so both always agree.

```ts
export const IMAGE_PRESETS = {
  hero: { label: 'Wide photo', width: 2400, height: 1350 },
  banner: { label: 'Long strip', width: 2400, height: 480 },
  card: { label: 'Card photo', width: 1200, height: 900 },
  portrait: { label: 'Upright photo', width: 1080, height: 1350 },
  square: { label: 'Square photo', width: 1080, height: 1080 },
  avatar: { label: 'Round photo', width: 480, height: 480, round: true },
  social: { label: 'Share picture', width: 1200, height: 630 },
  logo: { label: 'Logo', width: 1024 },     // no height: the picture keeps its own shape
  free: { label: 'Picture', width: 2048 },
} satisfies Record<string, { label: string; width: number; height?: number; round?: boolean }>;
```

Measure the design and change the numbers: twice the size on screen, at most 2400 wide.

### 14.4 The picture field

- **Empty:** a dashed box "Click or drop a photo" with the size limit, and a **Library** button.
- **Filled:** the preview with its opacity and blur, then **Edit**, **Replace**, **Library** and **Remove**.
- Below it **file name** and **alt text**, with counters. An empty alt text is asked for before the page is shown on the site, never filled
  with the file name.
- Choosing from the library also goes through the editor, because the new place may need another shape.
- Save is disabled while an upload runs. A failed upload keeps the old picture and says why.

### 14.5 Upload and storage

`POST /api/v1/uploads/image`, `multipart/form-data`, staff who may write:

| Field | What |
|---|---|
| `file` | The finished picture from the editor |
| `original` | The untouched file. Only the first time |
| `sourceOf` | The id of the upload that is edited again, instead of `original` |
| `edit` | The recipe as JSON, validated number by number |
| `name`, `alt` | Texts |

The answer is the upload: id, src, width, height, size. The form then sends only the `Picture` value, as JSON.

| Column of `uploads` | Holds |
|---|---|
| id, url, width, height, size, name, alt | The finished file |
| original_key | The original in **private** storage. Two uploads may share it |
| edit | The recipe, jsonb |
| thumb_url | A copy 160 px wide for lists and the library, made in the same step |
| created_by, created_at, unused_since | For the library and the cleanup |

- **The original is private.** It may show what somebody cut away on purpose. `GET /uploads/:id/original` is for staff only, and the
  CMS loads it with its API client as a blob. That also avoids the "tainted canvas" error of pictures from another address.
- Every edit makes a **new file with a new name**, so no cache shows the old one and Cancel changes nothing.
- An older project without originals opens the finished file as the original, once.

```ts
import { BadRequestException } from '@nestjs/common';
import sharp from 'sharp';

const LIMITS = { original: { side: 4000, quality: 90 }, file: { side: 2560, quality: 82 } };

/** Rebuilds every upload. A hidden script, a location or a wrong rotation does not survive this. */
export async function processImage(buffer: Buffer, role: keyof typeof LIMITS) {
  const jpg = buffer.subarray(0, 3).equals(Buffer.from([0xff, 0xd8, 0xff]));
  const png = buffer.subarray(0, 8).equals(Buffer.from([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a]));
  const webp = buffer.toString('latin1', 0, 4) === 'RIFF' && buffer.toString('latin1', 8, 12) === 'WEBP';
  if (!jpg && !png && !webp) throw new BadRequestException('Use a JPG, PNG or WebP picture.');
  const { side, quality } = LIMITS[role];
  try {
    return await sharp(buffer, { limitInputPixels: 50_000_000 })
      .autoOrient() // or phone photos lie on their side
      .resize({ width: side, height: side, fit: 'inside', withoutEnlargement: true })
      .webp({ quality, alphaQuality: 100 })
      .toBuffer({ resolveWithObject: true });
  } catch {
    throw new BadRequestException('This picture is damaged or has more than 50 megapixels.'); // else it would be a 500
  }
}
```

- Limits: `original` 25 MB, `file` 8 MB. The web server in front needs at least the same limit.
- File name: slug of the name + 8 random characters. Storage sits behind one service, local disk or S3/R2, chosen by env.
- Serve uploads with `nosniff` and a CSP that allows nothing, and cache them for a year.

### 14.6 Library and safe deletion

- A grid with search by name and alt text, size, date and **where it is used**, as links to those screens.
- **A picture in use cannot be deleted** (409 with the list). "Replace everywhere" swaps it in all places.
- `upload_usages(upload_id, entity_type, entity_id)` is written in the same transaction as each content save. Rich text, SEO
  pictures, drafts, versions and deleted-but-restorable records count too.
- A daily job deletes files that nothing used for 7 days, and an original when its last upload is gone. Nobody cleans up by hand.
- A save that names a picture which no longer exists is refused.
- Code: 15.18 the screens, 16.11 the API and the daily job (`dropUnused`).

### 14.7 On the website

One component draws every CMS picture:

```tsx
export function CmsImage({ picture, preset, sizes, eager }: {
  picture: Picture; preset: keyof typeof IMAGE_PRESETS; sizes: string; eager?: boolean }) {
  const { width, height } = IMAGE_PRESETS[preset] as { width: number; height?: number };
  return (
    <span style={{ position: 'relative', display: 'block', overflow: 'hidden', ...(height ? { aspectRatio: `${width} / ${height}` } : { height: '100%' }) }}>
      <Image src={picture.src} alt={picture.alt} fill sizes={sizes} loading={eager ? 'eager' : 'lazy'}
        style={{
          objectFit: height ? 'cover' : 'contain',
          objectPosition: `${picture.focusX}% ${picture.focusY}%`,
          opacity: picture.opacity / 100,
          ...(picture.blur > 0 && { filter: `blur(${picture.blur}px)`, scale: '1.06' }),
        }} />
    </span>
  );
}
```

- Blur leaves a soft edge. `scale` hides it, and `overflow: hidden` stops the page from scrolling sideways. Test at 1920 px with blur.
- Opacity shows the ground behind the picture, so the section sets that colour. That is how a hero gets darker.
- A picture without a preset height (a logo) fills its parent, so give that parent a height.
- A slideshow that fades with `opacity` puts the fade on a wrapper, or it overwrites the staff's setting.

### 14.8 Code: `lib/pixels.ts`

No library and no canvas in here, so it is easy to test.

```ts
export type Pixels = Uint8ClampedArray;
/** Every slider goes from -100 to 100. 0 changes nothing. */
export type Tone = Record<
  'brightness' | 'contrast' | 'highlights' | 'shadows' | 'saturation' | 'warmth' | 'tint', number>;
export const NEUTRAL: Tone = {
  brightness: 0, contrast: 0, highlights: 0, shadows: 0, saturation: 0, warmth: 0, tint: 0 };
const isNeutral = (tone: Tone) => Object.values(tone).every((v) => v === 0);

/** What a value from 0 to 1 becomes. It must only ever rise, or part of the picture turns into a negative. */
function curve(value: number, tone: Tone): number {
  let v = value ** (2 ** (-tone.brightness / 100)); // gamma: black and white stay
  const contrast = tone.contrast / 100;
  v = contrast >= 0 ? v + contrast * 0.9 * (v * v * (3 - 2 * v) - v) : 0.5 + (v - 0.5) * (1 + contrast * 0.7);
  v += (tone.shadows / 100) * 0.9 * v * (1 - v) ** 3;
  const highlights = tone.highlights / 100;
  return v + (highlights >= 0 ? highlights * 0.9 * (1 - v) * v ** 3 : highlights * 0.25 * v ** 3);
}

/** One table per channel, so a large photo only looks numbers up. */
export function curves(tone: Tone): Pixels[] {
  const warm = (tone.warmth / 100) * 0.25;
  const magenta = (tone.tint / 100) * 0.2;
  const gains = [1 + warm + magenta / 2, 1 - magenta, 1 - warm + magenta / 2];
  const light = 0.2126 * gains[0] + 0.7152 * gains[1] + 0.0722 * gains[2]; // grey keeps its brightness
  return gains.map((gain) => Uint8ClampedArray.from({ length: 256 }, (_, i) =>
    curve(Math.min(1, (i / 255) * (gain / light)), tone) * 255));
}

/** Corrects light and colour in place. Transparency stays. */
export function adjustPixels(px: Pixels, tone: Tone): void {
  if (isNeutral(tone)) return;
  const [red, green, blue] = curves(tone);
  const saturation = 1 + tone.saturation / 100;
  for (let i = 0; i < px.length; i += 4) {
    const r = red[px[i]], g = green[px[i + 1]], b = blue[px[i + 2]];
    const grey = 0.2126 * r + 0.7152 * g + 0.0722 * b;
    px[i] = grey + (r - grey) * saturation;
    px[i + 1] = grey + (g - grey) * saturation;
    px[i + 2] = grey + (b - grey) * saturation;
  }
}

const SOFT = 24; // how far past the limit the cut fades, so that its edge is not jagged

/** Clears a plain backdrop, spreading in from the edge. The same colour inside the subject stays. */
export function removeBackdrop(px: Pixels, width: number, height: number, strength: number): void {
  const edge: number[] = [];
  for (let x = 0; x < width; x++) edge.push(x, (height - 1) * width + x);
  for (let y = 1; y < height - 1; y++) edge.push(y * width, y * width + width - 1);
  const solid = edge.filter((at) => px[at * 4 + 3] > 127);
  if (solid.length < edge.length / 2) return; // it has no backdrop any more
  const backdrop = [0, 1, 2].map((c) => solid.map((at) => px[at * 4 + c]).sort((a, b) => a - b)[solid.length >> 1]);

  const limit = 4 + strength * 1.4;
  const seen = new Uint8Array(width * height);
  const queue = new Int32Array(width * height);
  let end = 0;
  const add = (at: number) => { if (!seen[at]) { seen[at] = 1; queue[end++] = at; } };
  edge.forEach(add);
  for (let start = 0; start < end; start++) {
    const at = queue[start], i = at * 4, x = at % width;
    const distance = Math.max(...backdrop.map((v, c) => Math.abs(px[i + c] - v)));
    if (px[i + 3] > 0 && distance > limit) {
      if (distance < limit + SOFT) px[i + 3] *= (distance - limit) / SOFT;
      continue; // the subject starts here
    }
    px[i + 3] = 0;
    if (x > 0) add(at - 1);
    if (x < width - 1) add(at + 1);
    if (at >= width) add(at - width);
    if (at < width * (height - 1)) add(at + width);
  }
}
```

### 14.9 Code: `lib/draw-edit.ts`

```ts
import { adjustPixels, NEUTRAL, removeBackdrop, type Tone } from './pixels';

/** The recipe. Stored beside the upload, so that the next edit starts where this one ended. */
export type Edit = {
  crop: { x: number; y: number; width: number; height: number }; // parts of 1, of the turned picture
  degrees: 0 | 90 | 180 | 270;
  mirrored: boolean;
  cutout: number | null; // strength 0-100, or null to keep the background
  tone: Tone;
};
export const NO_EDIT: Edit = {
  crop: { x: 0, y: 0, width: 1, height: 1 }, degrees: 0, mirrored: false, cutout: null, tone: NEUTRAL };

export async function openPicture(blob: Blob): Promise<HTMLImageElement> {
  const image = new Image();
  image.src = URL.createObjectURL(blob);
  try {
    await image.decode();
    return image;
  } catch {
    throw new Error('This picture could not be opened. Use a JPG, PNG or WebP file.');
  } finally {
    URL.revokeObjectURL(image.src);
  }
}

/** Size of the part that is cut out, in the original's own pixels. */
export function cropSize(image: { naturalWidth: number; naturalHeight: number }, edit: Edit) {
  const [w, h] = edit.degrees % 180 ? [image.naturalHeight, image.naturalWidth] : [image.naturalWidth, image.naturalHeight];
  return { width: w * edit.crop.width, height: h * edit.crop.height, turnedWidth: w, turnedHeight: h };
}

/** Draws original + recipe. The preview asks for a small width and the file for the full one. It never enlarges. */
export function drawEdit(image: HTMLImageElement, edit: Edit, maxWidth: number): HTMLCanvasElement {
  const part = cropSize(image, edit);
  const scale = Math.min(1, maxWidth / part.width);
  const canvas = document.createElement('canvas');
  canvas.width = Math.max(1, Math.round(part.width * scale));
  canvas.height = Math.max(1, Math.round(part.height * scale));
  const context = canvas.getContext('2d', { willReadFrequently: true })!;
  context.imageSmoothingQuality = 'high';
  context.scale(canvas.width / part.width, canvas.height / part.height);
  context.translate(part.turnedWidth * (0.5 - edit.crop.x), part.turnedHeight * (0.5 - edit.crop.y));
  if (edit.mirrored) context.scale(-1, 1); // mirrors what is on the screen, also after a turn
  context.rotate((edit.degrees * Math.PI) / 180);
  context.drawImage(image, -image.naturalWidth / 2, -image.naturalHeight / 2);

  const pixels = context.getImageData(0, 0, canvas.width, canvas.height);
  if (edit.cutout !== null) removeBackdrop(pixels.data, canvas.width, canvas.height, edit.cutout); // before the colours change
  adjustPixels(pixels.data, edit.tone);
  context.putImageData(pixels, 0, 0);
  return canvas;
}

/** WebP keeps transparency. A browser that cannot write it gives a PNG. Never JPEG: it paints the cut-out black. */
export const toBlob = (canvas: HTMLCanvasElement) =>
  new Promise<Blob>((resolve, reject) =>
    canvas.toBlob((blob) => (blob ? resolve(blob) : reject(new Error('This picture could not be saved.'))), 'image/webp', 0.95));
```

### 14.10 Code: `components/admin/shared/image-editor.tsx`

`react-easy-crop` (MIT, small) does the dragging, pinching, zooming and arrow keys. The rest is ours. Replace the plain buttons and
inputs with the project's own.

```tsx
import { useEffect, useMemo, useRef, useState } from 'react';
import Cropper from 'react-easy-crop';
import { cropSize, drawEdit, NO_EDIT, openPicture, toBlob, type Edit } from '@/lib/draw-edit';
import { NEUTRAL, type Tone } from '@/lib/pixels';

export type Look = { opacity: number; blur: number; focusX: number; focusY: number };
export const PLAIN_LOOK: Look = { opacity: 100, blur: 0, focusX: 50, focusY: 50 };
type Preset = { label: string; width: number; height?: number; round?: boolean };
type Props = {
  original: Blob;            // the picked file, or the stored original
  edit?: Edit; look?: Look;  // what was saved last time
  preset: Preset;
  onCancel: () => void;
  /** `file` is null when only the look changed: then nothing is uploaded. */
  onApply: (result: { file: Blob | null; edit: Edit; look: Look }) => Promise<void>;
};

/** The largest frame of the right shape, in the middle. */
function centred(image: HTMLImageElement, degrees: Edit['degrees'], preset: Preset): Edit['crop'] {
  const { turnedWidth: w, turnedHeight: h } = cropSize(image, { ...NO_EDIT, degrees });
  const aspect = preset.height ? preset.width / preset.height : w / h;
  const width = Math.min(1, (h * aspect) / w), height = Math.min(1, w / aspect / h);
  return { x: (1 - width) / 2, y: (1 - height) / 2, width, height };
}
const round4 = (percent: number) => Math.round(percent * 100) / 10_000;

const TONES: [keyof Tone, string][] = [
  ['brightness', 'Brightness'], ['contrast', 'Contrast'], ['highlights', 'Highlights'], ['shadows', 'Shadows'],
  ['saturation', 'Saturation'], ['warmth', 'Warmth'], ['tint', 'Tint']];

function Slider({ label, value, min, max, step = 1, onChange }: {
  label: string; value: number; min: number; max: number; step?: number; onChange: (value: number) => void }) {
  const set = (text: string) => onChange(Math.min(max, Math.max(min, Number(text) || 0)));
  return (
    <label className="grid grid-cols-[6rem_1fr_4rem] items-center gap-3 text-sm">
      {label}
      <input type="range" {...{ min, max, step, value }} onChange={(e) => set(e.target.value)} />
      <input type="number" aria-label={`${label}, number`} {...{ min, max, step, value }} onChange={(e) => set(e.target.value)} />
    </label>
  );
}

export function ImageEditor({ original, edit: saved, look: savedLook = PLAIN_LOOK, preset, onCancel, onApply }: Props) {
  const dialog = useRef<HTMLDialogElement>(null);
  const preview = useRef<HTMLCanvasElement>(null);
  const [image, setImage] = useState<HTMLImageElement>();
  const [error, setError] = useState('');
  const [busy, setBusy] = useState(false);
  const [tab, setTab] = useState<'crop' | 'adjust'>(saved ? 'adjust' : 'crop');
  const [edit, setEdit] = useState<Edit>(saved ?? NO_EDIT);
  const [look, setLook] = useState<Look>(savedLook);
  const [position, setPosition] = useState({ x: 0, y: 0 });
  const [zoom, setZoom] = useState(1);
  const [start, setStart] = useState(saved?.crop); // where the frame opens
  const [round, setRound] = useState(0);           // a new number starts the frame again
  /** `frame: true` also puts the frame back on the crop: needed whenever the picture inside it is drawn again. */
  const change = (part: Partial<Edit>, frame = false) => {
    setEdit((now) => ({ ...now, ...part }));
    if (frame) { setStart(part.crop ?? edit.crop); setRound((n) => n + 1); }
  };

  useEffect(() => { dialog.current?.showModal(); }, []);
  useEffect(() => {
    let current = true;
    openPicture(original).then((opened) => {
      if (!current) return;
      setImage(opened);
      if (!saved) change({ crop: centred(opened, 0, preset) }, true);
    }, (e: Error) => current && setError(e.message));
    return () => { current = false; };
  }, [original]);

  // The frame shows the picture already turned, mirrored and cut out, so its numbers fit the recipe as they are.
  const { degrees, mirrored, cutout } = edit;
  const turned = useMemo(
    () => image && drawEdit(image, { ...NO_EDIT, degrees, mirrored, cutout }, 1600).toDataURL('image/webp', 0.9),
    [image, degrees, mirrored, cutout]);

  useEffect(() => {
    if (!image || tab !== 'adjust') return;
    const frame = requestAnimationFrame(() => {
      const drawn = drawEdit(image, edit, 960);
      const canvas = preview.current!;
      canvas.width = drawn.width;
      canvas.height = drawn.height;
      canvas.getContext('2d')!.drawImage(drawn, 0, 0);
    });
    return () => cancelAnimationFrame(frame);
  }, [image, edit, tab]);

  // A turn or a reset begins with a fresh frame.
  const restart = (part: Partial<Edit>) => change({ ...part, crop: centred(image!, part.degrees ?? degrees, preset) }, true);
  const apply = async () => {
    setBusy(true);
    setError('');
    try {
      const same = saved && JSON.stringify(saved) === JSON.stringify(edit);
      await onApply({ file: same ? null : await toBlob(drawEdit(image!, edit, preset.width)), edit, look });
    } catch (e) {
      setError((e as Error).message);
      setBusy(false);
    }
  };

  const size = image && cropSize(image, edit);
  const small = size && size.width < preset.width * 0.8;
  return (
    <dialog ref={dialog} aria-label="Edit picture" className="m-auto w-[min(60rem,100vw)] rounded-lg p-4"
      onCancel={(e) => { if (e.target === dialog.current) { e.preventDefault(); if (!busy) onCancel(); } }}>
      <div role="tablist" className="mb-3 flex gap-2">
        {(['crop', 'adjust'] as const).map((name) => (
          <button key={name} type="button" role="tab" aria-selected={tab === name} onClick={() => { change({}, true); setTab(name); }}>
            {name === 'crop' ? 'Crop' : 'Adjust'}
          </button>
        ))}
        <span className="ml-auto text-sm">{preset.label}{preset.height && ` · ${preset.width} × ${preset.height}`}</span>
      </div>

      {/* The frame needs a real size, so it is drawn only on its own tab. The recipe remembers the crop. */}
      {tab === 'crop' && <div>
        <div className="relative h-[45vh] bg-neutral-900">
          {turned && size && (
            <Cropper key={`${degrees}-${round}`} image={turned} crop={position} zoom={zoom} minZoom={1} maxZoom={4}
              aspect={preset.height ? preset.width / preset.height : size.turnedWidth / size.turnedHeight}
              cropShape={preset.round ? 'round' : 'rect'} onCropChange={setPosition} onZoomChange={setZoom}
              initialCroppedAreaPercentages={start && {
                x: start.x * 100, y: start.y * 100, width: start.width * 100, height: start.height * 100 }}
              onCropAreaChange={(area) => change({
                crop: { x: round4(area.x), y: round4(area.y), width: round4(area.width), height: round4(area.height) } })} />
          )}
        </div>
        <div className="mt-3 grid gap-3">
          <Slider label="Zoom" min={1} max={4} step={0.01} value={zoom} onChange={setZoom} />
          <div className="flex flex-wrap gap-2">
            <button type="button" disabled={!image} onClick={() => restart({ degrees: ((degrees + 90) % 360) as Edit['degrees'] })}>Turn</button>
            <button type="button" disabled={!image} aria-pressed={mirrored} onClick={() => restart({ mirrored: !mirrored })}>Mirror</button>
            <button type="button" aria-pressed={cutout !== null}
              onClick={() => change({ cutout: cutout === null ? 18 : null }, true)}>Remove background</button>
          </div>
          {cutout !== null && <Slider label="Strength" min={0} max={100} value={cutout} onChange={(v) => change({ cutout: v }, true)} />}
        </div>
      </div>}

      <div hidden={tab !== 'adjust'}>
        <div className="sticky top-0 grid place-items-center bg-neutral-200 p-2">
          <div className="relative overflow-hidden" onClick={(e) => {
            const box = e.currentTarget.getBoundingClientRect();
            setLook({ ...look, focusX: Math.round(((e.clientX - box.left) / box.width) * 100),
              focusY: Math.round(((e.clientY - box.top) / box.height) * 100) });
          }}>
            <canvas ref={preview} className="block max-h-[40vh] max-w-full"
              style={{ opacity: look.opacity / 100, filter: `blur(${look.blur / 2}px)` }} />
            <span aria-hidden className="absolute size-4 -translate-1/2 rounded-full border-2 border-white shadow"
              style={{ left: `${look.focusX}%`, top: `${look.focusY}%` }} />
          </div>
        </div>
        <div className="mt-3 grid gap-2 sm:grid-cols-2">
          {TONES.map(([key, label]) => (
            <Slider key={key} label={label} min={-100} max={100} value={edit.tone[key]}
              onChange={(v) => change({ tone: { ...edit.tone, [key]: v } })} />
          ))}
          <Slider label="Opacity" min={0} max={100} value={look.opacity} onChange={(opacity) => setLook({ ...look, opacity })} />
          <Slider label="Blur" min={0} max={20} value={look.blur} onChange={(blur) => setLook({ ...look, blur })} />
          <Slider label="Focus left" min={0} max={100} value={look.focusX} onChange={(focusX) => setLook({ ...look, focusX })} />
          <Slider label="Focus top" min={0} max={100} value={look.focusY} onChange={(focusY) => setLook({ ...look, focusY })} />
        </div>
      </div>

      {small && <p role="status" className="mt-3 text-sm">This photo is small for its place ({Math.round(size.width)} of {preset.width} wide). It may look soft.</p>}
      {error && <p role="alert" className="mt-3 text-sm">{error}</p>}
      <div className="mt-4 flex gap-2">
        <button type="button" disabled={!image || busy} onClick={apply}>{busy ? 'Saving…' : 'Apply'}</button>
        <button type="button" disabled={busy} onClick={onCancel}>Cancel</button>
        <button type="button" className="ml-auto" disabled={!image || busy}
          onClick={() => { restart({ ...NO_EDIT, tone: NEUTRAL }); setLook(PLAIN_LOOK); }}>Back to original</button>
      </div>
    </dialog>
  );
}
```

If the preset of a place changed since the last edit, open it without `edit`, or the old shape stays. Mount it only while it is open: `{open
&& <ImageEditor … />}`. SVG and GIF never reach it: the CMS takes JPG, PNG and WebP.

### 14.11 Cut-outs on busy backgrounds

The switch above handles plain backdrops, at once and without a download. For people in front of a real scene, **offer** the owner an AI
cut-out: `@huggingface/transformers` with a MODNet model, both Apache-2.0, or `rembg` (MIT) on the server. It is a heavy download or one more
service, so ask first. Do not use `@imgly/background-removal` (AGPL) or the BRIA RMBG models (non-commercial). Check the licence of the
model, not only of the code.

## 15. Code of the CMS

Copy these files, in this order. They are type-checked in strict mode. 21 tests in jsdom cover search, paging, switch, bulk, conflict, login
window, leaving, tabs, items, pickers, popups, settings and activity. A run in Chromium against the real API, PostgreSQL and a production
build of the site covers pictures, library, menus, inbox, staff, files, dark mode, 390 px and axe. Use the look of the project. The
behaviour is what was tested.

Needs: `react-router`, `@tanstack/react-query`, `react-hook-form`, `@hookform/resolvers`, `zod` 4, `sonner`, `lucide-react`, Tiptap 3, and
from shadcn/ui: button, input, textarea, switch. `@/` is `src/`.

| From `frontend.md` | File |
|---|---|
| "The client" | `lib/api.ts`, `lib/query-client.ts`, `components/login-window.tsx` |
| "The code" of tables | `hooks/use-list-params.ts`, `hooks/use-list.ts`, `components/data-table.tsx`, `components/pagination.tsx` |
| "Changes that show at once" | `hooks/use-toggle.ts` |
| "Things that open" | `components/modal.tsx` |
| "Nobody loses what they typed" | `hooks/use-leave-warning.ts` |
| "Date, time, phone, file" | `lib/upload.ts` |

### 15.1 `content/registry.ts`

Shared by CMS, API and site. `content/images.ts` is 14.3.

```ts
import { z } from 'zod';
import { IMAGE_PRESETS } from './images';

export type Field = {
  name: string;
  label: string;
  type:
    | 'text'
    | 'textarea'
    | 'richtext'
    | 'slug'
    | 'number'
    | 'date'
    | 'select'
    | 'switch'
    | 'icon'
    | 'image'
    | 'videolink'
    | 'video'
    | 'pdf'
    | 'link'
    | 'button'
    | 'record'
    | 'records';
  required?: boolean;
  maxLength?: number; // texts
  pattern?: [regex: string, message: string]; // text: the whole text must match, or be empty
  min?: number;
  max?: number; // number: its range. records: how many
  options?: { value: string; label: string }[]; // select: only what the design supports
  preset?: keyof typeof IMAGE_PRESETS; // image: its shape
  from?: string; // record(s): which list. slug: which field it follows
  showIf?: { field: string; is: unknown }; // checked in the CMS and in the API
  placeholder?: string;
  hint?: string;
  wide?: boolean; // takes the full width of the form
};
export type ItemsDef = { role: string; label: string; addLabel: string; min?: number; max: number; countShown?: boolean; fields: Field[] };
export type SectionDef = {
  key: string; // 'hero'
  label: string; // 'Hero'
  description?: string;
  fields: Field[]; // in the order of the design, top to bottom
  items?: ItemsDef[];
  source?: { label: string; path: string }; // 'These cards come from Tours', with a link
};

export const LINK_TYPES = ['page', 'tour', 'post'] as const; // every list whose records have an address
export type LinkValue = { type: 'url'; href: string } | { type: (typeof LINK_TYPES)[number]; id: string };
export type ButtonValue = { text: string; link: LinkValue | null };
export type FileValue = { uploadId: string; src: string; name: string };
export type Picture = FileValue & { alt: string; opacity: number; blur: number; focusX: number; focusY: number };
export type Values = Record<string, unknown>;
export type ItemValue = { id?: string; isActive: boolean; fields: Values };
export type SectionValue = { fields: Values; items: Record<string, ItemValue[]> };

/** A video of YouTube or Vimeo, stored as what it is and not as an address or HTML. `key` belongs to an unlisted Vimeo video. */
export type VideoLink = { provider: 'youtube' | 'vimeo'; id: string; key?: string };
export function readVideo(address: string): VideoLink | null {
  const url = URL.parse(/^https?:\/\//i.test(address.trim()) ? address.trim() : `https://${address.trim()}`);
  if (!url) return null;
  const host = url.hostname.replace(/^(www|m|music)\./, '');
  const parts = url.pathname.split('/').filter(Boolean);
  if (['youtube.com', 'youtube-nocookie.com', 'youtu.be'].includes(host)) {
    const id = host === 'youtu.be' ? parts[0] : ['embed', 'shorts', 'live'].includes(parts[0]) ? parts[1] : url.searchParams.get('v');
    return /^[\w-]{11}$/.test(id ?? '') ? { provider: 'youtube', id: id! } : null; // a channel or a playlist is no video
  }
  if (['vimeo.com', 'player.vimeo.com'].includes(host)) {
    const at = parts.findIndex((part) => /^\d{6,12}$/.test(part));
    const key = url.searchParams.get('h') ?? parts[at + 1];
    return at < 0 ? null : { provider: 'vimeo', id: parts[at], ...(/^[a-f0-9]{8,12}$/.test(key ?? '') && { key }) };
  }
  return null;
}
export const videoAddress = ({ provider, id, key }: VideoLink) =>
  provider === 'youtube' ? `https://www.youtube.com/watch?v=${id}` : `https://vimeo.com/${id}${key ? `/${key}` : ''}`;

/** No javascript:, no //other.site, no /\other.site. */
export const SAFE_HREF = /^(https?:\/\/[^\s\\]+|mailto:[^\s\\@]+@[^\s\\@]+|tel:\+?[\d ()-]{3,30}|\/(?![/\\])[^\s\\]*|#[\w-]+)$/i;
const MOST = { text: 200, textarea: 2000, richtext: 50_000, slug: 80, icon: 60, select: 100 };

const link = z.discriminatedUnion('type', [
  z.strictObject({ type: z.literal('url'), href: z.string().trim().max(500).regex(SAFE_HREF, 'Use a page, https://, mailto: or tel:') }),
  ...LINK_TYPES.map((type) => z.strictObject({ type: z.literal(type), id: z.uuid() })),
]);
const file = {
  uploadId: z.uuid(),
  src: z
    .string()
    .max(500)
    .regex(/^\/uploads\/[\w./-]+$/),
  name: z.string().trim().max(120),
};
const videoLink = z.union([
  z.strictObject({ provider: z.literal('youtube'), id: z.string().regex(/^[\w-]{11}$/) }),
  z.strictObject({
    provider: z.literal('vimeo'),
    id: z.string().regex(/^\d{6,12}$/),
    key: z
      .string()
      .regex(/^[a-f0-9]{8,12}$/)
      .optional(),
  }),
]);
const percent = z.number().min(0).max(100);
const picture = z.strictObject({
  ...file,
  alt: z.string().trim().max(200),
  opacity: percent,
  blur: z.number().min(0).max(20),
  focusX: percent,
  focusY: percent,
});

export function emptyValue({ type }: Field): unknown {
  if (type === 'switch') return false;
  if (type === 'records') return [];
  if (type === 'button') return { text: '', link: null };
  return ['number', 'image', 'videolink', 'video', 'pdf', 'link', 'record'].includes(type) ? null : '';
}
export const isEmpty = (value: unknown) =>
  value === null ||
  value === undefined ||
  (Array.isArray(value) && value.length === 0) ||
  (typeof value === 'string' && value.replace(/<(?!img)[^>]*>|&nbsp;/g, '').trim() === '') ||
  (typeof value === 'object' && 'link' in value && !value.link && !(value as ButtonValue).text);
export const isShown = (field: Field, values: Values) => !field.showIf || values[field.showIf.field] === field.showIf.is;

function valueSchema(field: Field, required: boolean): z.ZodType {
  const most = field.maxLength ?? MOST[field.type as keyof typeof MOST];
  const text = z.string().trim().max(most, `Use ${most} characters at most`);
  const [pattern, says] = field.pattern ?? [];
  const base = {
    text: pattern ? text.regex(new RegExp(`^(${pattern})?$`), says) : text,
    textarea: text,
    richtext: text,
    icon: text,
    slug: text.regex(/^([a-z0-9]+(-[a-z0-9]+)*)?$/, 'Use small letters, numbers and hyphens'),
    select: text.refine((v) => v === '' || field.options?.some((o) => o.value === v), 'Choose one of the list'),
    date: z.union([z.literal(''), z.iso.date()], 'Enter a date'),
    number: z
      .number('Enter a number')
      .min(field.min ?? -1e9, `At least ${field.min}`)
      .max(field.max ?? 1e9, `At most ${field.max}`)
      .nullable(),
    switch: z.boolean(),
    image: picture.nullable(),
    videolink: videoLink.nullable(),
    video: z.strictObject(file).nullable(),
    pdf: z.strictObject(file).nullable(),
    link: link.nullable(),
    record: z.uuid().nullable(),
    records: z.array(z.uuid()).max(field.max ?? 12, `Choose ${field.max ?? 12} at most`),
    button: z
      .strictObject({ text: z.string().trim().max(40, 'Use 40 characters at most'), link: link.nullable() })
      .superRefine((b, ctx) => {
        if (b.text && !b.link) ctx.addIssue({ code: 'custom', path: ['link'], message: 'Choose where the button leads' });
        if (b.link && !b.text) ctx.addIssue({ code: 'custom', path: ['text'], message: 'Write what the button says' });
      }),
  }[field.type] as z.ZodType;
  return required ? base.refine((v) => !isEmpty(v), `${field.label} is missing`) : base;
}

/** The rows of one list inside a form: steps, slides, prices. */
const listSchema = (list: ItemsDef): z.ZodType =>
  z
    .array(z.strictObject({ id: z.uuid().optional(), isActive: z.boolean(), fields: fieldsSchema(list.fields) }))
    .min(list.min ?? 0, `${list.label}: at least ${list.min}`)
    .max(list.max, `${list.label}: ${list.max} at most`);
const listSchemas = (lists: ItemsDef[]) => Object.fromEntries(lists.map((list) => [list.role, listSchema(list)]));

/** The check of one form: a record with its lists of rows, or the fields of a section. */
export function fieldsSchema(fields: Field[], lists: ItemsDef[] = []) {
  return z
    .strictObject({ ...Object.fromEntries(fields.map((f) => [f.name, valueSchema(f, !!f.required && !f.showIf)])), ...listSchemas(lists) })
    .superRefine((values: Values, ctx) => {
      for (const f of fields) {
        if (f.required && f.showIf && isShown(f, values) && isEmpty(values[f.name])) {
          ctx.addIssue({ code: 'custom', path: [f.name], message: `${f.label} is missing` });
        }
      }
    });
}
export function sectionSchema(def: SectionDef) {
  return z.strictObject({ fields: fieldsSchema(def.fields), items: z.strictObject(listSchemas(def.items ?? [])) });
}

/** Only the kind of value, not its limits: a limit lowered later must never make old words vanish. */
function hasKind({ type }: Field, value: unknown): boolean {
  if (value === null || value === undefined) return false;
  if (type === 'number' || type === 'switch') return typeof value === (type === 'number' ? 'number' : 'boolean');
  if (type === 'records') return Array.isArray(value);
  if (['image', 'video', 'pdf'].includes(type)) return typeof value === 'object' && 'src' in value;
  if (type === 'videolink') return videoLink.safeParse(value).success;
  if (type === 'link') return link.safeParse(value).success;
  if (type === 'button') return typeof value === 'object' && 'text' in value;
  return typeof value === 'string';
}
/** Stored content as the form and the site want it: every field there, nothing else, and a value of another kind is empty. */
export const readFields = (fields: Field[], stored: Values): Values =>
  Object.fromEntries(fields.map((f) => [f.name, hasKind(f, stored[f.name]) ? stored[f.name] : emptyValue(f)]));
export const newItem = (list: ItemsDef): ItemValue => ({ isActive: true, fields: readFields(list.fields, {}) });
export const readLists = (lists: ItemsDef[], stored: Record<string, unknown> = {}): Record<string, ItemValue[]> =>
  Object.fromEntries(
    lists.map((list) => [
      list.role,
      ((stored[list.role] ?? []) as ItemValue[]).map((item) => ({ ...item, fields: readFields(list.fields, item.fields) })),
    ]),
  );
export const readSection = (def: SectionDef, stored?: Partial<SectionValue>): SectionValue => ({
  fields: readFields(def.fields, stored?.fields ?? {}),
  items: readLists(def.items ?? [], stored?.items),
});
```

### 15.2 Small parts, and the colours of the CMS

```ts
// lib/files.ts
import { ApiError, toError } from './api';

const ORIGIN = import.meta.env.VITE_API_URL || '';
/** Our own files come from the API's address, everything else as it is. */
export const mediaUrl = (src: string) => (src.startsWith('/uploads/') ? ORIGIN + src : src);

/** For what is no JSON: a form with files, or a file as the answer. */
async function send(path: string, init: RequestInit): Promise<Response> {
  const url = `${ORIGIN}/api/v1${path}`;
  const answer = await fetch(url, { credentials: 'include', signal: AbortSignal.timeout(120_000), ...init }).catch(() => {
    throw new ApiError(0, 'No connection. Check your internet and try again.');
  });
  if (!answer.ok) throw toError(path, answer.status, await answer.json().catch(() => null));
  return answer;
}
export const postForm = <T>(path: string, body: FormData) => send(path, { method: 'POST', body }).then((r) => r.json() as Promise<T>);
/** A private file, such as the untouched photo behind a picture. */
export const getFile = (path: string) => send(path, {}).then((r) => r.blob());
```

```ts
// lib/slugify.ts
/** 'Café & Bar: Ghōrepani' -> 'cafe-bar-ghorepani'. A title without Latin letters gives '', and staff type the slug. */
export const slugify = (text: string) =>
  text
    .normalize('NFKD')
    .replace(/\p{M}/gu, '')
    .toLowerCase()
    .replace(/['’]/g, '')
    .replace(/[^a-z0-9]+/g, '-')
    .replace(/^-+|-+$/g, '')
    .slice(0, 80)
    .replace(/-+$/, '');
```

```css
/* What a CMS changes or adds. Same file, below the tokens of frontend.md. All pairs are measured in both modes. */
:root {
  --background: light-dark(#f6f7f9, #101418); /* the ground, a shade under the white cards */
  --card: light-dark(#ffffff, #181d23);
  --popover: var(--card);
  --muted: light-dark(#eef0f3, #232a32); /* bars, skeletons, badges */
  --accent: light-dark(#e6eef4, #26303a); /* hover, active menu entry */
}
@theme inline {
  --color-card-foreground: var(--foreground);
  --color-popover: var(--popover);
  --color-popover-foreground: var(--foreground);
  --color-muted: var(--muted);
  --color-accent: var(--accent);
  --color-accent-foreground: var(--foreground);
  --color-secondary: var(--muted);
  --color-secondary-foreground: var(--foreground);
}
@custom-variant dark (&:where([data-theme='dark'], [data-theme='dark'] *)); /* for the parts of shadcn/ui that say dark: */
@layer base {
  *, ::before, ::after { border-color: var(--border); } /* Tailwind 4 takes the text colour, and every line is black */
  input:not([type='checkbox']), select, textarea { background-color: var(--card); }
}
@layer components {
  .admin-table { border: 1px solid var(--border); border-radius: var(--radius); background: var(--card); overflow: hidden; font-size: 0.875rem; }
  .admin-table :is(th, td) { padding: 0.375rem 0.75rem; }
  .admin-table.no-ticks :is(th, td):first-child { display: none; } /* a list without actions for many rows */
  .admin-table thead tr { height: 2.5rem; background: var(--muted); }
  .admin-table tbody tr { height: 3.25rem; border-top: 1px solid var(--border); }
  .admin-table tbody tr:is(:hover, [data-selected]) { background: var(--accent); }
}
```

### 15.3 `components/admin/confirm.tsx`

```tsx
import { createContext, use, useRef, useState, type ReactNode } from 'react';
import { Modal } from '@/components/modal';
import { Button } from '@/components/ui/button';

type Question = { title: string; text?: ReactNode; action: string; danger?: boolean };
const Confirm = createContext<(question: Question) => Promise<boolean>>(async () => false);
/** `if (await confirm({ title: 'Delete “Lake”?', action: 'Delete', danger: true })) …` */
export const useConfirm = () => use(Confirm);

/** One window for the whole CMS, not one per row. */
export function ConfirmProvider({ children }: { children: ReactNode }) {
  const [question, setQuestion] = useState<Question>();
  const answer = useRef<(yes: boolean) => void>(undefined);
  const close = (yes: boolean) => {
    answer.current?.(yes);
    setQuestion(undefined);
  };
  const ask = (next: Question) =>
    new Promise<boolean>((resolve) => {
      answer.current = resolve;
      setQuestion(next);
    });
  return (
    <Confirm value={ask}>
      {children}
      {question && (
        <Modal title={question.title} onClose={() => close(false)}>
          <div className="py-4 text-sm">{question.text}</div>
          <div className="flex justify-end gap-2">
            <Button variant="outline" data-autofocus onClick={() => close(false)}>
              Cancel
            </Button>
            <Button variant={question.danger ? 'destructive' : 'default'} onClick={() => close(true)}>
              {question.action}
            </Button>
          </div>
        </Modal>
      )}
    </Confirm>
  );
}
```

### 15.4 `components/admin/form-shell.tsx`

Unsaved changes, leaving, conflict, mistakes on tabs, save states and Cmd+S, for every form. The form's fields go inside as children.

```tsx
import { createContext, use, useEffect, useRef, useState, type ReactNode } from 'react';
import { zodResolver } from '@hookform/resolvers/zod';
import { flushSync } from 'react-dom';
import { FormProvider, useForm, type FieldValues, type Path } from 'react-hook-form';
import { Link, useSearchParams } from 'react-router';
import type { z } from 'zod';
import { Button } from '@/components/ui/button';
import { ApiError } from '@/lib/api';
import { useLeaveWarning } from '@/hooks/use-leave-warning';
import { useConfirm } from './confirm';

export type Kept<V> = { values: V; version: string | null }; // version = updatedAt
type Props<V extends FieldValues> = {
  schema: z.ZodType;
  start: Kept<V>; // every field has a value here, or "unsaved" is wrong
  tabs?: { id: string; label: string }[];
  /** Saves and answers with what the server kept. A new record moves on with `leaveTo`. */
  save: (values: V, version: string | null, leaveTo: (go: () => void) => void) => Promise<Kept<V> | void>;
  reload?: () => Promise<Kept<V>>; // the record as it is now, for a conflict
  aside?: ReactNode; // View on site
  children: ReactNode;
};

/** Uploads call this with +1 and -1, and Save waits for them. */
const Busy = createContext<(by: 1 | -1) => void>(() => {});
export const useBusy = () => use(Busy);

export function FormShell<V extends FieldValues>({ schema, start, tabs = [], save, reload, aside, children }: Props<V>) {
  const form = useForm<V>({ resolver: zodResolver(schema as never) as never, defaultValues: start.values as never });
  const { isDirty, isSubmitting, errors, submitCount } = form.formState;
  const confirm = useConfirm();
  const element = useRef<HTMLFormElement>(null);
  const version = useRef(start.version);
  const [left, setLeft] = useState(false); // a new record was created: going to its own screen loses nothing
  const [params] = useSearchParams();
  const tab = tabs.find((t) => t.id === params.get('tab'))?.id ?? tabs[0]?.id;
  const goTo = useSearchParams()[1];
  const [problem, setProblem] = useState('');
  const [conflict, setConflict] = useState('');
  const [saved, setSaved] = useState(false);
  const [uploads, setUploads] = useState(0);
  const [mistakes, setMistakes] = useState<Record<string, number>>({});
  const busy = isSubmitting || uploads > 0;

  // Leaving with changes: the router asks, and so does the browser on close or reload. A tab is the same path: no question.
  const blocker = useLeaveWarning(isDirty && !left);
  useEffect(() => {
    if (blocker.state !== 'blocked') return;
    void confirm({ title: 'Leave without saving?', text: 'Your changes on this screen are lost.', action: 'Leave', danger: true }).then(
      (yes) => (yes ? blocker.proceed() : blocker.reset()),
    );
  }, [blocker.state]);

  // Every tab stays mounted, so the page itself knows where the mistakes are: a wrong field carries `data-wrong`.
  const seek = useRef(false); // go to the first mistake as soon as it is drawn
  useEffect(() => {
    setMistakes(Object.fromEntries(tabs.map((t) => [t.id, element.current!.querySelectorAll(`[data-tab="${t.id}"] [data-wrong]`).length])));
    const field = seek.current && element.current!.querySelector<HTMLElement>('[data-wrong]');
    if (!field) return;
    seek.current = false;
    const holder = field.closest<HTMLElement>('[data-tab]')?.dataset.tab;
    if (holder && holder !== tab)
      goTo(
        (now) => {
          now.set('tab', holder);
          return now;
        },
        { replace: true },
      );
    for (let row = field.closest('details'); row; row = row.parentElement!.closest('details')) row.open = true;
    setTimeout(() => (field.querySelector<HTMLElement>('[aria-invalid="true"]') ?? field).focus(), 50); // after the tab is on the screen
  }, [errors, submitCount]);

  const send = async (values: V) => {
    seek.current = false;
    setProblem('');
    setSaved(false);
    const sent = JSON.stringify(form.getValues());
    try {
      const kept = await save(values, version.current, (go) => {
        flushSync(() => setLeft(true)); // the question must be off before the address changes
        go();
      });
      setConflict('');
      if (!kept) return;
      version.current = kept.version;
      // Words typed while the request ran stay, and count as unsaved.
      const typedMore = JSON.stringify(form.getValues()) !== sent;
      form.reset(kept.values, { keepValues: typedMore });
      setSaved(true);
    } catch (e) {
      const fields = e instanceof ApiError ? e.fields : [];
      if (e instanceof ApiError && e.status === 409 && fields.length === 0 && reload) return setConflict(e.message);
      seek.current = fields.length > 0;
      fields.forEach((f) => form.setError(f.field as Path<V>, { type: 'server', message: f.message }));
      setProblem(fields.map((f) => f.message).join(' ') || (e as Error).message);
    }
  };
  const submit = () => {
    seek.current = true;
    void form.handleSubmit(send as never, () => setProblem('Something is missing or not right. See the red fields.'))();
  };

  const loadTheirs = async () => {
    const now = await reload!();
    version.current = now.version;
    form.reset(now.values);
    setConflict('');
  };
  const keepMine = async () => {
    version.current = (await reload!()).version;
    submit();
  };

  return (
    <Busy value={(by) => setUploads((n) => n + by)}>
      <FormProvider {...form}>
        <form
          ref={element}
          noValidate
          className="grid grid-cols-1 gap-6"
          onSubmit={(e) => {
            e.preventDefault();
            e.stopPropagation();
            if (!busy) submit();
          }}
          onKeyDown={(e) => {
            if ((e.metaKey || e.ctrlKey) && e.key === 's') {
              e.preventDefault();
              if (!busy) submit();
            }
          }}
        >
          {tabs.length > 1 && (
            <nav aria-label="Parts of this form" className="flex gap-1 overflow-x-auto border-b">
              {tabs.map((t) => (
                <Link
                  key={t.id}
                  to={`?${new URLSearchParams({ ...Object.fromEntries(params), tab: t.id })}`}
                  replace
                  aria-current={t.id === tab ? 'page' : undefined}
                  className="shrink-0 border-b-2 border-transparent px-3 py-2 text-sm aria-[current]:border-primary aria-[current]:font-medium"
                >
                  {t.label}
                  {mistakes[t.id] > 0 && (
                    <span className="ml-1.5 rounded-full bg-destructive px-1.5 text-xs text-white">
                      {mistakes[t.id]}
                      <span className="sr-only"> to correct</span>
                    </span>
                  )}
                </Link>
              ))}
            </nav>
          )}
          <Tab value={tab}>{children}</Tab>
          <div className="sticky bottom-0 z-20 grid gap-2 border-t bg-background py-3">
            {conflict && (
              <div role="alert" className="flex flex-wrap items-center gap-2 rounded-md border border-amber-500 p-3 text-sm">
                <p className="grow">{conflict} Your text is still here and not saved.</p>
                <Button type="button" size="sm" variant="outline" onClick={() => void loadTheirs()}>
                  Load theirs
                </Button>
                <Button type="button" size="sm" variant="outline" onClick={() => void keepMine()}>
                  Keep mine
                </Button>
              </div>
            )}
            {problem && (
              <p role="alert" className="text-sm text-destructive">
                {problem}
              </p>
            )}
            <div className="flex flex-wrap items-center gap-3">
              <Button type="submit" disabled={busy}>
                {isSubmitting ? 'Saving…' : 'Save'}
              </Button>
              {isDirty && (
                <Button
                  type="button"
                  variant="ghost"
                  disabled={busy}
                  onClick={() => {
                    form.reset();
                    setProblem('');
                  }}
                >
                  Undo changes
                </Button>
              )}
              <p role="status" className="text-sm text-muted-foreground">
                {uploads > 0 ? 'Uploading…' : isDirty ? 'Unsaved changes' : saved ? 'Saved' : ''}
              </p>
              <span className="ml-auto">{aside}</span>
            </div>
          </div>
        </form>
      </FormProvider>
    </Busy>
  );
}

const CurrentTab = createContext<string | undefined>(undefined);
const Tab = ({ value, children }: { value?: string; children: ReactNode }) => <CurrentTab value={value}>{children}</CurrentTab>;
/** Hidden, never unmounted: typed words, open rows and mistakes survive a change of tab. */
export const TabPanel = ({ id, children }: { id: string; children: ReactNode }) => (
  <div data-tab={id} hidden={use(CurrentTab) !== id} className="grid grid-cols-1 gap-6">
    {children}
  </div>
);
```

### 15.5 `components/admin/field-input.tsx`

```tsx
import { lazy, Suspense, useEffect, useId, type ReactNode } from 'react';
import { get, useFormContext, useWatch } from 'react-hook-form';
import { Input } from '@/components/ui/input';
import { Switch } from '@/components/ui/switch';
import { Textarea } from '@/components/ui/textarea';
import {
  emptyValue,
  isShown,
  type ButtonValue,
  type Field,
  type FileValue,
  type Picture,
  type Values,
  type VideoLink,
} from '@/content/registry';
import { IMAGE_PRESETS } from '@/content/images';
import { slugify } from '@/lib/slugify';
import { FileField } from './file-field';
import { LinkField, RecordsField } from './link-field';
import { PictureField } from './picture-field';
import { VideoField } from './video-field';

const RichText = lazy(() => import('./rich-text')); // large, and most screens have none

/** What a good length is. It advises and never blocks; `maxLength` is the hard limit. */
const GOOD: [end: string, from: number, to: number][] = [
  ['eyebrow', 3, 30],
  ['shortdescription', 80, 160],
  ['description', 50, 300],
  ['subtitle', 20, 120],
  ['title', 20, 60],
  ['alt', 10, 125],
  ['question', 15, 120],
  ['name', 3, 60],
];
function Count({ name, value, limit }: { name: string; value: string; limit?: number }) {
  const good = GOOD.find(([end]) => name.toLowerCase().endsWith(end));
  if (!good || !value || (limit && limit < good[2])) return null; // a label of 30 letters is no sentence
  const [, from, to] = good,
    length = value.length;
  const word = length < from ? `a little short, aim for ${from} to ${to}` : length > to ? `long, aim for ${from} to ${to}` : 'good';
  return (
    <span
      className={
        length > to ? 'text-destructive' : length < from ? 'text-amber-700 dark:text-amber-400' : 'text-emerald-700 dark:text-emerald-400'
      }
    >
      {length}, {word}
    </span>
  );
}

/** One field of the registry, or of a record. `at` is its place in the form: 'fields.title', 'items.stat.0.fields.value'. */
export function FieldInput({ field, at, isNew }: { field: Field; at: string; isNew?: boolean }) {
  const {
    control,
    setValue,
    formState: { errors, touchedFields, submitCount },
  } = useFormContext();
  const id = useId();
  const value = useWatch({ control, name: at });
  const parent = at.slice(0, at.lastIndexOf('.') + 1);
  const deciding = useWatch({ control, name: parent + (field.showIf?.field ?? field.name) });
  const problem = get(errors, at) as { message?: string; link?: { message?: string }; text?: { message?: string } } | undefined;
  const message = problem?.message ?? problem?.text?.message ?? problem?.link?.message;
  // The first check is on Save. From then on a mistake goes away while it is corrected.
  const set = (next: unknown) => setValue(at, next, { shouldDirty: true, shouldTouch: true, shouldValidate: submitCount > 0 });
  // A new record: the slug follows the title until somebody types one. Later it changes only by hand.
  const source = useWatch({ control, name: parent + (field.type === 'slug' ? (field.from ?? 'title') : field.name) });
  const follows = field.type === 'slug' && isNew && !get(touchedFields, at);
  useEffect(() => {
    if (follows) setValue(at, slugify(String(source ?? '')), { shouldDirty: true });
  }, [follows, source]);

  if (!isShown(field, field.showIf ? { [field.showIf.field]: deciding } : {})) return null;
  const text = String(value ?? '');
  const mark = { id, 'aria-invalid': !!message, 'aria-describedby': `${id}-help`, 'aria-required': field.required };
  const plain = { ...mark, value: text, placeholder: field.placeholder };
  const input: ReactNode = {
    text: <Input {...plain} onChange={(e) => set(e.target.value)} />,
    icon: <Input {...plain} onChange={(e) => set(e.target.value)} />, // swap in the icon picker of the project
    slug: <Input {...plain} spellCheck={false} onChange={(e) => set(e.target.value)} />,
    textarea: <Textarea {...plain} rows={4} onChange={(e) => set(e.target.value)} />,
    number: (
      <Input
        {...plain}
        type="number"
        min={field.min}
        max={field.max}
        onChange={(e) => set(e.target.value === '' ? null : Number(e.target.value))}
      />
    ),
    date: <Input {...plain} type="date" onChange={(e) => set(e.target.value)} />,
    select: (
      <select {...mark} value={text} onChange={(e) => set(e.target.value)} className="h-9 rounded-md border bg-background px-3 text-sm">
        <option value="">Choose…</option>
        {field.options?.map((o) => (
          <option key={o.value} value={o.value}>
            {o.label}
          </option>
        ))}
      </select>
    ),
    switch: <Switch {...mark} checked={value === true} onCheckedChange={set} />,
    richtext: (
      <Suspense fallback={<div className="h-48 animate-pulse rounded-md bg-muted" />}>
        <RichText {...mark} label={field.label} value={text} onChange={set} />
      </Suspense>
    ),
    image: (
      <PictureField
        {...mark}
        label={field.label}
        preset={IMAGE_PRESETS[field.preset ?? 'free']}
        value={value as Picture | null}
        onChange={set}
      />
    ),
    videolink: <VideoField {...mark} value={value as VideoLink | null} onChange={set} />,
    video: <FileField {...mark} kind="video" value={value as FileValue | null} onChange={set} />,
    pdf: <FileField {...mark} kind="pdf" value={value as FileValue | null} onChange={set} />,
    link: <LinkField {...mark} value={value} onChange={set} />,
    button: (
      <div className="grid gap-2 sm:grid-cols-2">
        <Input
          {...mark}
          aria-invalid={!!problem?.text}
          placeholder="Text on the button"
          value={(value as ButtonValue)?.text ?? ''}
          onChange={(e) => set({ ...(value as ButtonValue), text: e.target.value })}
        />
        <LinkField
          id={`${id}-link`}
          aria-label={`${field.label}: where it leads`}
          aria-invalid={!!problem?.link}
          value={(value as ButtonValue)?.link ?? null}
          onChange={(link) => set({ ...((value ?? emptyValue(field)) as ButtonValue), link })}
        />
      </div>
    ),
    record: (
      <RecordsField {...mark} from={field.from!} max={1} value={value ? [value as string] : []} onChange={(ids) => set(ids[0] ?? null)} />
    ),
    records: <RecordsField {...mark} from={field.from!} max={field.max ?? 12} value={(value as string[]) ?? []} onChange={set} />,
  }[field.type];
  const full = field.wide ?? ['textarea', 'richtext', 'image', 'records', 'button'].includes(field.type);
  return (
    <div
      data-wrong={message ? '' : undefined}
      tabIndex={message ? -1 : undefined}
      className={`grid content-start gap-1.5 ${full ? 'md:col-span-2' : ''}`}
    >
      <label htmlFor={id} className="text-sm font-medium">
        {field.label}
        {field.required && (
          <span className="text-destructive" aria-hidden>
            {' '}
            *
          </span>
        )}
      </label>
      {input}
      <p id={`${id}-help`} className="text-xs text-muted-foreground">
        {message ? <span className="text-destructive">{message}</span> : field.hint}{' '}
        {!message && typeof value === 'string' && field.type !== 'richtext' && (
          <Count name={field.name} value={text} limit={field.maxLength} />
        )}
      </p>
    </div>
  );
}
export const Fields = ({ fields, at = '', isNew }: { fields: Field[]; at?: string; isNew?: boolean; values?: Values }) => (
  <div className="grid grid-cols-1 gap-5 md:grid-cols-2">
    {fields.map((f) => (
      <FieldInput key={f.name} field={f} at={at + f.name} isNew={isNew} />
    ))}
  </div>
);
```

### 15.6 `components/admin/items-editor.tsx`

```tsx
import { useRef, useState, type ReactNode } from 'react';
import { ArrowDown, ArrowUp, Trash2 } from 'lucide-react';
import { get, useFieldArray, useFormContext, useWatch } from 'react-hook-form';
import { Button } from '@/components/ui/button';
import { Switch } from '@/components/ui/switch';
import { newItem, type ItemsDef, type ItemValue } from '@/content/registry';
import { Fields } from './field-input';

/** The words that name a closed row: the first filled text. */
const nameOf = (item: ItemValue | undefined, list: ItemsDef) =>
  String(
    list.fields
      .filter((f) => ['text', 'textarea'].includes(f.type))
      .map((f) => item?.fields[f.name])
      .find(Boolean) ?? '',
  ).slice(0, 60);

type Props = {
  list: ItemsDef;
  at?: string; // where the rows are in the form
  title?: (item: ItemValue) => string; // names a row, when its first text is not enough
  badge?: (item: ItemValue) => string | undefined; // 'Page hidden'
  create?: () => ItemValue;
  inside?: (at: string) => ReactNode; // more below the fields of a row, such as the entries of a dropdown
};

export function ItemsEditor({ list, at = `items.${list.role}`, title, badge, create, inside }: Props) {
  const {
    control,
    setValue,
    formState: { errors },
  } = useFormContext();
  const { fields: rows, append, remove, move } = useFieldArray({ control, name: at, keyName: 'key' }); // not 'id': that is our own
  const items = (useWatch({ control, name: at }) ?? []) as ItemValue[];
  const used = list.countShown ? items.filter((item) => item.isActive).length : rows.length;
  const [added, setAdded] = useState(0); // rows from this visit open by themselves
  const [said, setSaid] = useState('');
  const wrong = get(errors, at) as { message?: string; root?: { message?: string } } | undefined;
  const problem = wrong?.root?.message ?? wrong?.message; // too few, too many
  const box = useRef<HTMLFieldSetElement>(null);
  const go = (from: number, by: 1 | -1) => {
    const to = from + by;
    if (to < 0 || to >= rows.length) return;
    move(from, to);
    setSaid(`Now ${to + 1} of ${rows.length}`);
    // The row moved in the page, which drops the focus. Give it back, so that the key can be pressed again.
    setTimeout(() => box.current?.querySelector<HTMLElement>(`[data-row="${at}.${to}"] [data-move="${at}${by}"]`)?.focus());
  };
  return (
    <fieldset ref={box} className="grid gap-3">
      <legend className="mb-2 text-sm font-semibold">
        {list.label}{' '}
        <span className="font-normal text-muted-foreground">
          {used} of {list.max}
        </span>
      </legend>
      {rows.map((row, i) => {
        const name = (items[i] && title?.(items[i])) || nameOf(items[i], list) || `${list.label} ${i + 1}`;
        const mark = items[i] && badge?.(items[i]);
        return (
          <div key={row.key} data-row={`${at}.${i}`} className="relative rounded-lg border">
            <details open={i >= rows.length - added || undefined}>
              <summary className="min-h-12 cursor-pointer truncate py-3 pr-48 pl-4 text-sm font-medium">
                {i + 1}. {name}
                {items[i]?.isActive === false && ' (hidden)'}
                {mark && <span className="ml-2 rounded bg-muted px-1.5 text-xs">{mark}</span>}
              </summary>
              <div className="border-t p-4">
                <Fields fields={list.fields} at={`${at}.${i}.fields.`} />
                {inside && <div className="mt-5">{inside(`${at}.${i}`)}</div>}
              </div>
            </details>
            <div className="absolute top-1.5 right-2 flex items-center gap-1">
              <Switch
                checked={items[i]?.isActive !== false}
                aria-label={`Show ${name}`}
                onCheckedChange={(on) => setValue(`${at}.${i}.isActive`, on, { shouldDirty: true })}
              />
              <Button
                type="button"
                variant="ghost"
                size="icon"
                className="aria-disabled:opacity-40"
                aria-disabled={i === 0}
                data-move={`${at}-1`}
                aria-label={`Move ${name} up`}
                onClick={() => go(i, -1)}
              >
                <ArrowUp />
              </Button>
              <Button
                type="button"
                variant="ghost"
                size="icon"
                className="aria-disabled:opacity-40"
                aria-disabled={i === rows.length - 1}
                data-move={`${at}1`}
                aria-label={`Move ${name} down`}
                onClick={() => go(i, 1)}
              >
                <ArrowDown />
              </Button>
              <Button type="button" variant="ghost" size="icon" aria-label={`Remove ${name}`} onClick={() => remove(i)}>
                <Trash2 />
              </Button>
            </div>
          </div>
        );
      })}
      <p role="status" className="sr-only">
        {said}
      </p>
      {problem && (
        <p role="alert" data-wrong tabIndex={-1} className="text-sm text-destructive">
          {problem}
        </p>
      )}
      <Button
        type="button"
        variant="outline"
        className="justify-self-start"
        disabled={used >= list.max}
        onClick={() => {
          append(create?.() ?? newItem(list));
          setAdded((n) => n + 1);
        }}
      >
        {list.addLabel}
      </Button>
    </fieldset>
  );
}
```

### 15.7 `components/admin/link-field.tsx`

The link field, and the picker for "Choose 3 tours".

```tsx
import { useEffect, useId, useState } from 'react';
import { keepPreviousData, useQuery } from '@tanstack/react-query';
import { ArrowDown, ArrowUp, X } from 'lucide-react';
import { Button } from '@/components/ui/button';
import { Input } from '@/components/ui/input';
import { LINK_TYPES, SAFE_HREF, type LinkValue } from '@/content/registry';
import { api } from '@/lib/api';

type Option = { type: string; id: string; title: string; path: string | null; isActive: boolean };
type Mark = { id: string; 'aria-invalid'?: boolean; 'aria-describedby'?: string; 'aria-label'?: string; 'aria-required'?: boolean };

/** GET /links?types=tour&search=ever  and  GET /links?ids=…  One route names everything that can be linked or chosen. */
export const useOptions = (query: { types?: string; search?: string; ids?: string }, enabled: boolean) =>
  useQuery({
    queryKey: ['links', query],
    enabled,
    placeholderData: keepPreviousData,
    staleTime: 30_000,
    queryFn: ({ signal }) => api<{ data: Option[] }>('/links', { query, signal }).then((r) => r.data),
  });

/** A search box with a list under it: arrows, Enter, Escape (WAI-ARIA combobox). */
function Search({
  types,
  typed,
  onTyped,
  onChoose,
  skip = [],
  onLeave,
  ...mark
}: Mark & {
  types: string;
  typed: string;
  onTyped: (text: string) => void;
  onChoose: (option: Option) => void;
  skip?: string[];
  onLeave?: () => void;
}) {
  const listId = useId();
  const [open, setOpen] = useState(false);
  const [at, setAt] = useState(-1);
  const [asked, setAsked] = useState(typed);
  useEffect(() => {
    const timer = setTimeout(() => setAsked(typed), 250);
    return () => clearTimeout(timer);
  }, [typed]);
  const { data = [], isError } = useOptions({ types, search: asked }, open);
  const options = data.filter((o) => !skip.includes(o.id));
  const choose = (option: Option) => {
    onChoose(option);
    setOpen(false);
    setAt(-1);
  };
  return (
    <div className="relative">
      <Input
        {...mark}
        role="combobox"
        aria-expanded={open}
        aria-controls={listId}
        aria-autocomplete="list"
        autoComplete="off"
        aria-activedescendant={open && options[at] ? `${listId}-${at}` : undefined}
        value={typed}
        placeholder="Search a page or record"
        onFocus={() => setOpen(true)}
        onBlur={() => {
          setOpen(false);
          onLeave?.();
        }}
        onChange={(e) => {
          onTyped(e.target.value);
          setOpen(true);
          setAt(-1);
        }}
        onKeyDown={(e) => {
          if (e.key === 'ArrowDown' || e.key === 'ArrowUp') {
            e.preventDefault();
            setOpen(true);
            setAt((n) => Math.max(0, Math.min(options.length - 1, n + (e.key === 'ArrowDown' ? 1 : -1))));
          } else if (e.key === 'Enter' && open) {
            e.preventDefault();
            if (options[at]) choose(options[at]);
          } else if (e.key === 'Escape' && open) {
            e.stopPropagation();
            setOpen(false);
          }
        }}
      />
      <ul
        id={listId}
        role="listbox"
        hidden={!open}
        className="absolute inset-x-0 top-full z-30 mt-1 max-h-64 overflow-y-auto rounded-md border bg-popover p-1 text-sm shadow-md"
      >
        {options.map((o, i) => (
          <li
            key={o.id}
            id={`${listId}-${i}`}
            role="option"
            aria-selected={i === at}
            onMouseDown={(e) => {
              e.preventDefault();
              choose(o);
            }}
            className="flex cursor-pointer justify-between gap-3 rounded px-2 py-1.5 hover:bg-accent aria-selected:bg-accent"
          >
            <span className="truncate">
              {o.title}
              {!o.isActive && ' (hidden)'}
            </span>
            <span className="shrink-0 text-muted-foreground">{o.path}</span>
          </li>
        ))}
        {options.length === 0 && (
          <li role="presentation" className="px-2 py-1.5 text-muted-foreground">
            {isError ? 'Could not load the list' : 'Nothing found'}
          </li>
        )}
      </ul>
    </div>
  );
}

export function LinkField({ value, onChange, ...mark }: Mark & { value: LinkValue | null; onChange: (link: LinkValue | null) => void }) {
  const inside = value && value.type !== 'url' ? value : null;
  const { data: [chosen] = [] } = useOptions({ ids: inside?.id }, !!inside);
  const [typed, setTyped] = useState<string>(); // undefined: show what is saved
  const shown = typed ?? (value?.type === 'url' ? value.href : '');
  if (inside) {
    return (
      <div className="flex h-9 items-center gap-2 rounded-md border px-3 text-sm">
        <span className="grow truncate">{chosen ? `${chosen.title}${chosen.isActive ? '' : ' (hidden)'}` : '…'}</span>
        <button
          type="button"
          id={mark.id}
          aria-label={`Remove the link to ${chosen?.title ?? 'this page'}`}
          onClick={() => {
            onChange(null);
            setTyped(undefined);
          }}
        >
          <X className="size-4" />
        </button>
      </div>
    );
  }
  return (
    <Search
      {...mark}
      types={LINK_TYPES.join(',')}
      typed={shown}
      onTyped={(text) => {
        setTyped(text);
        // An address is taken as it is typed. Anything else is a search, and the API refuses what is not safe.
        onChange(text.trim() && SAFE_HREF.test(text.trim()) ? { type: 'url', href: text.trim() } : null);
      }}
      onChoose={(o) => {
        setTyped(undefined);
        onChange({ type: o.type as (typeof LINK_TYPES)[number], id: o.id });
      }}
      onLeave={() => {
        if (typed !== undefined && !SAFE_HREF.test(typed.trim())) setTyped(undefined);
      }}
    />
  );
}

/** "Choose 3 tours": the chosen ones in their order, then a search. */
export function RecordsField({
  from,
  max,
  value,
  onChange,
  ...mark
}: Mark & {
  from: string;
  max: number;
  value: string[];
  onChange: (ids: string[]) => void;
}) {
  const [typed, setTyped] = useState('');
  const { data = [] } = useOptions({ ids: value.join(',') }, value.length > 0); // one request for all names
  const named = new Map(data.map((o) => [o.id, o]));
  const swap = (a: number, b: number) => {
    const next = [...value];
    [next[a], next[b]] = [next[b], next[a]];
    onChange(next);
  };
  return (
    <div className="grid gap-2">
      {value.length > 0 && (
        <ol className="grid gap-1">
          {value.map((id, i) => {
            const title = named.get(id)?.title ?? '…';
            return (
              <li key={id} className="flex h-9 items-center gap-1 rounded-md border pr-1 pl-3 text-sm">
                <span className="grow truncate">
                  {title}
                  {named.get(id)?.isActive === false && <span className="ml-2 rounded bg-muted px-1.5 text-xs">Hidden</span>}
                </span>
                {max > 1 && (
                  <>
                    <Button
                      type="button"
                      variant="ghost"
                      size="icon-sm"
                      disabled={i === 0}
                      aria-label={`Move ${title} up`}
                      onClick={() => swap(i, i - 1)}
                    >
                      <ArrowUp />
                    </Button>
                    <Button
                      type="button"
                      variant="ghost"
                      size="icon-sm"
                      disabled={i === value.length - 1}
                      aria-label={`Move ${title} down`}
                      onClick={() => swap(i, i + 1)}
                    >
                      <ArrowDown />
                    </Button>
                  </>
                )}
                <Button
                  type="button"
                  variant="ghost"
                  size="icon-sm"
                  aria-label={`Remove ${title}`}
                  onClick={() => onChange(value.filter((v) => v !== id))}
                >
                  <X />
                </Button>
              </li>
            );
          })}
        </ol>
      )}
      {value.length < max && (
        <Search
          {...mark}
          types={from}
          typed={typed}
          onTyped={setTyped}
          skip={value}
          onChoose={(o) => {
            onChange([...value, o.id]);
            setTyped('');
          }}
        />
      )}
    </div>
  );
}
```

### 15.8 `components/admin/picture-field.tsx`

`GET /uploads/:id` gives the recipe `edit`. The editor is 14.10. The Library button opens 15.18.

```tsx
import { useState } from 'react';
import { createPortal } from 'react-dom';
import { Button } from '@/components/ui/button';
import { Input } from '@/components/ui/input';
import type { Picture } from '@/content/registry';
import { api } from '@/lib/api';
import { getFile, mediaUrl, postForm } from '@/lib/files';
import type { Edit } from '@/lib/draw-edit';
import { ImageEditor, PLAIN_LOOK, type Look } from './image-editor';
import { LibraryWindow, type LibraryFile } from './library';

type Upload = { id: string; src: string; edit: Edit | null };
type Opened = { original: Blob; edit?: Edit; look?: Look; sourceOf?: string };
type Texts = { name: string; alt: string };
type Props = {
  id: string;
  label: string;
  preset: { label: string; width: number; height?: number; round?: boolean };
  value: Picture | null;
  onChange: (picture: Picture | null) => void;
  'aria-invalid'?: boolean;
  'aria-describedby'?: string;
};
const readable = (file: string) =>
  file
    .replace(/\.[^.]+$/, '')
    .replace(/[-_]+/g, ' ')
    .trim()
    .slice(0, 120);

export function PictureField({ id, label, preset, value, onChange, ...mark }: Props) {
  const [opened, setOpened] = useState<Opened>();
  const [texts, setTexts] = useState<Texts>(); // of the new picture. Without them the old ones stay
  const [library, setLibrary] = useState(false);
  const [error, setError] = useState('');

  const pick = (file?: File) => {
    setError('');
    if (!file) return;
    if (!['image/jpeg', 'image/png', 'image/webp'].includes(file.type)) return setError('Use a JPG, PNG or WebP picture.');
    if (file.size > 25 * 1024 * 1024) return setError('This picture is larger than 25 MB.');
    setTexts(value ? undefined : { name: readable(file.name), alt: '' });
    setOpened({ original: file });
  };
  const editAgain = async () => {
    try {
      const { data } = await api<{ data: Upload }>(`/uploads/${value!.uploadId}`);
      setOpened({
        original: await getFile(`/uploads/${value!.uploadId}/original`),
        edit: data.edit ?? undefined,
        look: value!,
        sourceOf: value!.uploadId,
      });
    } catch (e) {
      setError((e as Error).message);
    }
  };
  /** Through the editor too: this place may need another shape than the place it was made for. The original is not sent again. */
  const fromLibrary = async (file: LibraryFile) => {
    setLibrary(false);
    setError('');
    try {
      setTexts({ name: file.name, alt: file.alt });
      setOpened({ original: await getFile(`/uploads/${file.id}/original`), sourceOf: file.id });
    } catch (e) {
      setError((e as Error).message);
    }
  };
  const apply = async ({ file, edit, look }: { file: Blob | null; edit: Edit; look: Look }) => {
    const words = texts ?? { name: value?.name || label, alt: value?.alt ?? '' };
    if (!file && value)
      onChange({ ...value, ...pickLook(look) }); // only opacity, blur or focus: nothing to upload
    else {
      const form = new FormData();
      form.set('file', file!, 'picture.webp');
      if (opened!.sourceOf) form.set('sourceOf', opened!.sourceOf);
      else form.set('original', opened!.original);
      form.set('edit', JSON.stringify(edit));
      form.set('name', words.name);
      form.set('alt', words.alt);
      const { data } = await postForm<{ data: Upload }>('/uploads/image', form);
      onChange({ uploadId: data.id, src: data.src, ...words, ...pickLook(look) });
    }
    setOpened(undefined);
    setTexts(undefined);
  };

  return (
    <div
      className="grid gap-3 rounded-lg border p-3"
      onDragOver={(e) => e.preventDefault()}
      onDrop={(e) => {
        e.preventDefault();
        pick(e.dataTransfer.files[0]);
      }}
    >
      {value && (
        <img
          src={mediaUrl(value.src)}
          alt=""
          loading="lazy"
          className="max-h-56 rounded object-cover"
          style={{ opacity: value.opacity / 100, filter: `blur(${value.blur / 2}px)`, objectPosition: `${value.focusX}% ${value.focusY}%` }}
        />
      )}
      <div className="flex flex-wrap items-center gap-2">
        <label className="inline-flex h-9 cursor-pointer items-center rounded-md border px-3 text-sm focus-within:ring-2">
          {value ? 'Replace' : 'Choose or drop a photo'}
          <input
            {...mark}
            id={id}
            type="file"
            accept="image/jpeg,image/png,image/webp"
            className="sr-only"
            onChange={(e) => {
              pick(e.target.files?.[0]);
              e.target.value = ''; /* the same file can be picked again */
            }}
          />
        </label>
        {value && (
          <Button type="button" variant="outline" onClick={() => void editAgain()}>
            Edit
          </Button>
        )}
        <Button type="button" variant="outline" onClick={() => setLibrary(true)}>
          Library
        </Button>
        {value && (
          <Button type="button" variant="ghost" onClick={() => onChange(null)}>
            Remove
          </Button>
        )}
        {!value && <span className="text-xs text-muted-foreground">JPG, PNG or WebP, up to 25 MB</span>}
      </div>
      {value && (
        <div className="grid gap-3 sm:grid-cols-2">
          <label className="grid gap-1 text-sm">
            File name
            <Input value={value.name} maxLength={120} onChange={(e) => onChange({ ...value, name: e.target.value })} />
          </label>
          <label className="grid gap-1 text-sm">
            Alt text
            <Input
              value={value.alt}
              maxLength={200}
              placeholder="What the photo shows"
              onChange={(e) => onChange({ ...value, alt: e.target.value })}
            />
          </label>
        </div>
      )}
      {error && (
        <p role="alert" className="text-sm text-destructive">
          {error}
        </p>
      )}
      {library && <LibraryWindow onClose={() => setLibrary(false)} onChoose={(file) => void fromLibrary(file)} />}
      {/* Outside the form, or Enter in a number box of the editor would save the form behind it. */}
      {opened &&
        createPortal(<ImageEditor {...opened} preset={preset} onCancel={() => setOpened(undefined)} onApply={apply} />, document.body)}
    </div>
  );
}
const pickLook = ({ opacity, blur, focusX, focusY }: Look = PLAIN_LOOK) => ({ opacity, blur, focusX, focusY });
```

### 15.9 `components/admin/file-field.tsx`

```tsx
import { useRef, useState } from 'react';
import { Button } from '@/components/ui/button';
import type { FileValue } from '@/content/registry';
import { mediaUrl } from '@/lib/files';
import { upload } from '@/lib/upload';
import { useBusy } from './form-shell';

const KINDS = {
  pdf: { accept: 'application/pdf', most: 20, words: 'PDF, up to 20 MB' },
  video: { accept: 'video/mp4,video/webm', most: 50, words: 'MP4 or WebM, up to 50 MB' },
};
type Props = {
  id: string;
  kind: keyof typeof KINDS;
  value: FileValue | null;
  onChange: (file: FileValue | null) => void;
  'aria-invalid'?: boolean;
  'aria-describedby'?: string;
};

export function FileField({ id, kind, value, onChange, ...mark }: Props) {
  const { accept, most, words } = KINDS[kind];
  const [percent, setPercent] = useState<number>();
  const [error, setError] = useState('');
  const stop = useRef<AbortController>(undefined);
  const busy = useBusy();
  const pick = async (file?: File) => {
    setError('');
    if (!file) return;
    if (!accept.split(',').includes(file.type)) return setError(`Use ${words}.`);
    if (file.size > most * 1024 * 1024) return setError(`This file is larger than ${most} MB.`);
    stop.current = new AbortController();
    setPercent(0);
    busy(1);
    try {
      const { data } = await upload<{ data: { id: string; src: string; name: string } }>(
        '/uploads/file',
        file,
        setPercent,
        stop.current.signal,
      );
      onChange({ uploadId: data.id, src: data.src, name: data.name });
    } catch (e) {
      if (!stop.current.signal.aborted) setError((e as Error).message);
    } finally {
      setPercent(undefined);
      busy(-1);
    }
  };
  return (
    <div className="grid gap-2 rounded-lg border p-3 text-sm">
      {value && (
        <a href={mediaUrl(value.src)} target="_blank" rel="noopener noreferrer" className="truncate underline">
          {value.name}
        </a>
      )}
      {percent === undefined ? (
        <div className="flex flex-wrap items-center gap-2">
          <label className="inline-flex h-9 cursor-pointer items-center rounded-md border px-3 focus-within:ring-2">
            {value ? 'Replace' : 'Choose a file'}
            <input
              {...mark}
              id={id}
              type="file"
              accept={accept}
              className="sr-only"
              onChange={(e) => {
                void pick(e.target.files?.[0]);
                e.target.value = '';
              }}
            />
          </label>
          {value && (
            <Button type="button" variant="ghost" onClick={() => onChange(null)}>
              Remove
            </Button>
          )}
          <span className="text-xs text-muted-foreground">{words}</span>
        </div>
      ) : (
        <div className="flex items-center gap-3">
          <progress max={100} value={percent} aria-label="Upload" className="grow" /> {percent}%
          <Button type="button" size="sm" variant="ghost" onClick={() => stop.current?.abort()}>
            Cancel
          </Button>
        </div>
      )}
      {error && (
        <p role="alert" className="text-destructive">
          {error}
        </p>
      )}
    </div>
  );
}
```

### 15.10 `components/admin/rich-text.tsx`

The question for the address uses the browser's own window, which is plain and works. Swap in the link field of 15.7 when articles have many
inside links.

Needs `@tiptap/extension-image` for the "Picture" button (15.15).

```tsx
import { useEffect, useState } from 'react';
import { Image } from '@tiptap/extension-image';
import { TableKit } from '@tiptap/extension-table';
import { Selection } from '@tiptap/pm/state';
import { EditorContent, useEditor, useEditorState } from '@tiptap/react';
import StarterKit from '@tiptap/starter-kit';
import { SAFE_HREF } from '@/content/registry';
import { mediaUrl } from '@/lib/files';
import { PictureWindow, type TextPicture } from './picture-window';

type Props = {
  id: string;
  label: string;
  value: string;
  onChange: (html: string) => void;
  theme?: 'article' | 'legal';
  'aria-invalid'?: boolean;
  'aria-describedby'?: string;
};

/** Only our own files. The text keeps `/uploads/…`, and the editor shows it from the address of the API. */
const Photo = Image.extend({
  parseHTML: () => [{ tag: 'img[src^="/uploads/"]' }],
  addNodeView: () => {
    return ({ node }) => {
      const dom = document.createElement('img');
      dom.src = mediaUrl(node.attrs.src);
      dom.alt = node.attrs.alt ?? '';
      return { dom };
    };
  },
});

/** What the toolbar offers is exactly what the site draws. Everything else, also from Word, falls off when pasted. */
export default function RichText({ id, label, value, onChange, theme = 'article', ...mark }: Props) {
  const editor = useEditor({
    extensions: [
      StarterKit.configure({
        heading: { levels: [2, 3, 4] },
        underline: false,
        strike: false,
        code: false,
        codeBlock: false,
        link: {
          openOnClick: false,
          autolink: true,
          defaultProtocol: 'https',
          isAllowedUri: (url) => SAFE_HREF.test(url),
          HTMLAttributes: { target: null, rel: null },
        },
      }), // the site decides about new tabs
      TableKit.configure({ table: { resizable: false } }),
      Photo,
    ],
    content: value,
    onUpdate: ({ editor: now }) => onChange(now.isEmpty ? '' : now.getHTML()), // on each change, never only on blur
  });
  // Undo changes, Load theirs: the form has other words than the editor.
  useEffect(() => {
    if (editor && value !== (editor.isEmpty ? '' : editor.getHTML())) editor.commands.setContent(value, { emitUpdate: false });
  }, [value]);
  useEffect(() => {
    editor?.setOptions({
      editorProps: {
        attributes: {
          id,
          role: 'textbox',
          'aria-multiline': 'true',
          'aria-label': label,
          'aria-invalid': String(!!mark['aria-invalid']),
          'aria-describedby': mark['aria-describedby'] ?? '',
          class: `site-text site-text-${theme} min-h-48 p-4 outline-none`,
        },
      },
    });
  }, [editor, mark['aria-invalid']]);
  const on = useEditorState({
    editor,
    selector: ({ editor: e }) => ({
      bold: e?.isActive('bold'),
      italic: e?.isActive('italic'),
      link: e?.isActive('link'),
      h2: e?.isActive('heading', { level: 2 }),
      h3: e?.isActive('heading', { level: 3 }),
      h4: e?.isActive('heading', { level: 4 }),
      bulletList: e?.isActive('bulletList'),
      orderedList: e?.isActive('orderedList'),
      blockquote: e?.isActive('blockquote'),
      table: e?.isActive('table'),
      image: e?.isActive('image'),
    }),
  });
  const [picture, setPicture] = useState<{ now?: TextPicture }>(); // the window is open. `now`: the one that is selected
  if (!editor) return null;

  const run = () => editor.chain().focus();
  const setLink = () => {
    const href = window.prompt('Link to (/page, https://, mailto: or tel:). Empty removes it.', editor.getAttributes('link').href ?? '');
    if (href === null) return;
    if (href.trim() === '') run().extendMarkRange('link').unsetLink().run();
    else if (SAFE_HREF.test(href.trim())) run().extendMarkRange('link').setLink({ href: href.trim() }).run();
    else window.alert('Use a page like /contact, https://, mailto: or tel:');
  };
  const tools: [string, boolean | undefined, () => void][] = [
    ['Heading', on?.h2, () => run().toggleHeading({ level: 2 }).run()],
    ['Small heading', on?.h3, () => run().toggleHeading({ level: 3 }).run()],
    ['Bold', on?.bold, () => run().toggleBold().run()],
    ['Italic', on?.italic, () => run().toggleItalic().run()],
    ['Link', on?.link, setLink],
    ['List', on?.bulletList, () => run().toggleBulletList().run()],
    ['Numbers', on?.orderedList, () => run().toggleOrderedList().run()],
    ['Quote', on?.blockquote, () => run().toggleBlockquote().run()],
    ['Picture', on?.image, () => setPicture({ now: on?.image ? (editor.getAttributes('image') as TextPicture) : undefined })],
    ['Table', on?.table, () => run().insertTable({ rows: 3, cols: 3, withHeaderRow: true }).run()],
    ...(on?.table
      ? ([
          ['Add row', undefined, () => run().addRowAfter().run()],
          ['Add column', undefined, () => run().addColumnAfter().run()],
          ['Delete row', undefined, () => run().deleteRow().run()],
          ['Delete column', undefined, () => run().deleteColumn().run()],
          ['Delete table', undefined, () => run().deleteTable().run()],
        ] as [string, undefined, () => void][])
      : []),
    ['Undo', undefined, () => run().undo().run()],
    ['Redo', undefined, () => run().redo().run()],
  ];
  return (
    <div className="rounded-md border aria-invalid:border-destructive">
      <div role="toolbar" aria-label={`${label}: format`} className="flex flex-wrap gap-1 border-b p-1">
        {tools.map(([name, active, act]) => (
          <button
            key={name}
            type="button"
            aria-pressed={active}
            onMouseDown={(e) => e.preventDefault()}
            onClick={act}
            className="h-8 rounded px-2 text-sm hover:bg-accent aria-pressed:bg-accent aria-pressed:font-medium"
          >
            {name}
          </button>
        ))}
      </div>
      <EditorContent editor={editor} />
      {picture && (
        <PictureWindow
          now={picture.now}
          onClose={() => setPicture(undefined)}
          onSave={(next) => {
            setPicture(undefined);
            if (picture.now) run().updateAttributes('image', next).run();
            else run().setImage(next).run();
            // The cursor goes behind the picture. It stays selected otherwise, and the next letter would replace it.
            editor.commands.command(({ tr }) => !!tr.setSelection(Selection.near(tr.doc.resolve(tr.selection.to), 1)));
            setTimeout(() => editor.commands.focus()); // after the window has closed, because it gives the focus to the button
          }}
        />
      )}
    </div>
  );
}
```

### 15.11 `components/admin/section-form.tsx`

```tsx
import { readSection, sectionSchema, type SectionDef, type SectionValue } from '@/content/registry';
import { api } from '@/lib/api';
import { Fields } from './field-input';
import { FormShell } from './form-shell';
import { ItemsEditor } from './items-editor';

type Saved = SectionValue & { updatedAt: string | null };

/** The form of any section of any page, drawn from the registry. `saved` is null when nobody filled it in yet. */
export function SectionForm({
  pageId,
  def,
  saved,
  onSaved,
}: {
  pageId: string;
  def: SectionDef;
  saved: Saved | null;
  onSaved?: () => void;
}) {
  const address = `/pages/${pageId}/sections/${def.key}`;
  const kept = (row: Saved | null) => ({ values: readSection(def, row ?? undefined), version: row?.updatedAt ?? null });
  return (
    <FormShell<SectionValue>
      key={address}
      schema={sectionSchema(def)}
      start={kept(saved)}
      reload={() => api<{ data: Saved | null }>(address).then((r) => kept(r.data))}
      save={async (values, updatedAt) => {
        const { data } = await api<{ data: Saved }>(address, { method: 'PUT', body: { ...values, updatedAt } });
        onSaved?.();
        return kept(data);
      }}
    >
      {def.source && (
        <p className="rounded-md bg-muted p-3 text-sm">
          These come from{' '}
          <a className="underline" href={def.source.path}>
            {def.source.label}
          </a>
          . Change them there.
        </p>
      )}
      <Fields fields={def.fields} at="fields." />
      {def.items?.map((list) => (
        <ItemsEditor key={list.role} list={list} />
      ))}
    </FormShell>
  );
}
```

### 15.12 `components/admin/list-screen.tsx`

```tsx
import { useState, type ReactNode } from 'react';
import { useMutation, useQueryClient } from '@tanstack/react-query';
import { FileSearch, Pencil, Trash2 } from 'lucide-react';
import { Link, useLocation } from 'react-router';
import { toast } from 'sonner';
import { DataTable, type Column } from '@/components/data-table';
import { Pagination } from '@/components/pagination';
import { Button } from '@/components/ui/button';
import { Input } from '@/components/ui/input';
import { Switch } from '@/components/ui/switch';
import { useList } from '@/hooks/use-list';
import { useListParams, useSearchDraft } from '@/hooks/use-list-params';
import { useToggle } from '@/hooks/use-toggle';
import { api } from '@/lib/api';
import { useConfirm } from './confirm';

export type Row = { id: string; isActive?: boolean };
export type ListConfig<R extends Row> = {
  resource: string; // 'testimonials': the API address and the CMS address
  title: string;
  one: string; // 'Testimonials', 'testimonial'
  nameOf: (row: R) => string;
  columns: Column<R>[];
  searchBy?: string; // 'name or country'
  filters?: { key: string; all: string; options?: { value: string; label: string }[] }[]; // without options: a date
  seo?: boolean; // its records have their own page
  mayWrite?: boolean; // from the person's permissions
  extra?: ReactNode; // Export, Change order
  /** For lists that are no content (inbox, staff): their own actions instead of edit, switch, delete, ticks and Create. */
  own?: { actions?: (row: R) => ReactNode; create?: ReactNode };
};
const icon = 'inline-grid size-9 place-items-center rounded-md hover:bg-accent';

/** Search, filters, table, pages, show switch, delete and bulk of any list. A new list is one `ListConfig`. */
export function ListScreen<R extends Row>({ config }: { config: ListConfig<R> }) {
  const { resource, title, one, nameOf, columns, searchBy = 'title', filters = [], seo, mayWrite = true, extra, own } = config;
  const base = `/${resource}`;
  const list = useListParams(filters.map((f) => f.key));
  const { page, limit, sort, search } = list;
  const box = useSearchDraft(search, (value) => list.set({ search: value }, { replace: true }));
  const query = useList<R>(resource, { page, limit, sort, search, ...list.filters }, (to) =>
    list.set({ page: String(to) }, { replace: true }),
  );
  const client = useQueryClient();
  const toggle = useToggle(resource);
  const confirm = useConfirm();
  const back = encodeURIComponent(useLocation().search);

  const view = JSON.stringify([search, list.filters]);
  const [picked, setPicked] = useState({ view, ids: new Set() as ReadonlySet<string> });
  const selected = picked.view === view ? picked.ids : new Set<string>(); // kept across pages, dropped when the filters change

  const action = useMutation({
    mutationFn: ({ to, method = 'POST', body }: { to: string; method?: string; body?: unknown }) =>
      api<{ message?: string } | undefined>(`${base}${to}`, { method, body }),
    onSuccess: (answer) => {
      setPicked({ view, ids: new Set() });
      toast.success(answer?.message ?? 'Deleted');
    },
    onError: (e) => toast.error(e.message),
    onSettled: () => client.invalidateQueries({ queryKey: [resource] }),
  });
  const show = async (row: R) => {
    const hide = { title: `Hide “${nameOf(row)}”?`, text: 'Visitors no longer see it. Nothing is deleted.', action: 'Hide' };
    if (!row.isActive || (await confirm(hide))) toggle.mutate(row.id, { onError: (e) => toast.error(`Not changed. ${e.message}`) });
  };
  const remove = async (row: R) => {
    const text = 'It leaves the website now. You can restore it for 30 days.';
    if (await confirm({ title: `Delete “${nameOf(row)}”?`, text, action: 'Delete', danger: true }))
      action.mutate({ to: `/${row.id}`, method: 'DELETE' });
  };
  const bulk = async (what: 'show' | 'hide' | 'delete', label: string) => {
    const count = `${selected.size} ${selected.size === 1 ? one : title.toLowerCase()}`;
    if (await confirm({ title: `${label} ${count}?`, action: `${label} ${count}`, danger: what === 'delete' }))
      action.mutate({ to: `/bulk-${what}`, body: { ids: [...selected] } });
  };

  const content: Column<R> = {
    key: 'actions',
    header: 'Actions',
    width: seo ? '11.5rem' : '9rem',
    cell: (row) => (
      <div className="flex items-center gap-1">
        <Link to={`${base}/${row.id}?back=${back}`} className={icon} title="Edit" aria-label={`Edit ${nameOf(row)}`}>
          <Pencil className="size-4" />
        </Link>
        {seo && (
          <Link to={`${base}/${row.id}/seo?back=${back}`} className={icon} title="SEO" aria-label={`SEO of ${nameOf(row)}`}>
            <FileSearch className="size-4" />
          </Link>
        )}
        <Switch
          checked={row.isActive === true}
          disabled={toggle.isPending && toggle.variables === row.id} // the API flips it, so one click at a time
          aria-label={`Show ${nameOf(row)} on the site`}
          onCheckedChange={() => void show(row)}
        />
        <button
          type="button"
          className={`${icon} text-destructive`}
          title="Delete"
          aria-label={`Delete ${nameOf(row)}`}
          onClick={() => void remove(row)}
        >
          <Trash2 className="size-4" />
        </button>
      </div>
    ),
  };

  const actions = own ? own.actions && { key: 'actions', header: 'Actions', cell: own.actions } : content;

  return (
    <div className="grid grid-cols-1 gap-4">
      <header className="flex flex-wrap items-center justify-between gap-3">
        <h1 className="text-2xl font-semibold">{title}</h1>
        <div className="flex gap-2">
          {extra}
          {own?.create}
          {mayWrite && !own && (
            <Button asChild>
              <Link to={`${base}/new?back=${back}`}>Create {one}</Link>
            </Button>
          )}
        </div>
      </header>
      <div role="search" className="flex flex-wrap gap-2">
        <Input
          type="search"
          placeholder={`Search by ${searchBy}…`}
          aria-label={`Search ${title.toLowerCase()}`}
          className="w-full sm:w-80"
          {...box}
        />
        {filters.map(({ key, all, options }) => {
          const field = {
            value: list.filters[key] ?? '',
            onChange: (e: { target: { value: string } }) => list.set({ [key]: e.target.value }),
            className: 'h-9 rounded-md border border-input bg-card px-3 text-sm',
          };
          if (!options)
            return (
              <label key={key} className="flex items-center gap-2 text-sm">
                {all} <input type="date" {...field} />
              </label>
            );
          return (
            <select key={key} aria-label={all} {...field}>
              <option value="">{all}</option>
              {options.map((o) => (
                <option key={o.value} value={o.value}>
                  {o.label}
                </option>
              ))}
            </select>
          );
        })}
        {list.isFiltered && (
          <Button variant="ghost" onClick={list.clear}>
            Reset
          </Button>
        )}
      </div>
      {selected.size > 0 && (
        <div role="status" className="flex flex-wrap items-center gap-2 rounded-md border bg-muted p-2 text-sm">
          {selected.size} selected
          <Button size="sm" variant="outline" onClick={() => void bulk('show', 'Show')}>
            Show
          </Button>
          <Button size="sm" variant="outline" onClick={() => void bulk('hide', 'Hide')}>
            Hide
          </Button>
          <Button size="sm" variant="destructive" onClick={() => void bulk('delete', 'Delete')}>
            Delete
          </Button>
          <Button size="sm" variant="ghost" onClick={() => setPicked({ view, ids: new Set() })}>
            Clear
          </Button>
        </div>
      )}
      <div className={own || !mayWrite ? 'admin-table no-ticks' : 'admin-table'}>
        <DataTable
          caption={title}
          columns={mayWrite && actions ? [...columns, actions] : columns}
          rows={query.data?.data}
          rowName={nameOf}
          sort={sort}
          onSort={(value) => list.set({ sort: value })}
          selected={selected}
          onSelect={(ids) => setPicked({ view, ids })}
          isFirstLoad={query.isFirstLoad}
          isUpdating={query.isUpdating}
          error={query.error}
          onRetry={() => void query.refetch()}
          isFiltered={list.isFiltered}
          onClear={list.clear}
          empty={
            <p>
              No {title.toLowerCase()} yet.{' '}
              {mayWrite && !own && (
                <Link className="underline" to={`${base}/new`}>
                  Create the first one
                </Link>
              )}
            </p>
          }
        />
      </div>
      {query.data && (
        <Pagination
          meta={query.data.meta}
          onPage={(to) => list.set({ page: String(to) })}
          onLimit={(size) => list.set({ limit: String(size) })}
        />
      )}
    </div>
  );
}
```

### 15.13 `components/admin/record-screen.tsx`

```tsx
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { Link, useNavigate, useParams, useSearchParams } from 'react-router';
import { toast } from 'sonner';
import { fieldsSchema, readFields, readLists, type Field, type ItemsDef, type Values } from '@/content/registry';
import { api } from '@/lib/api';
import { Fields } from './field-input';
import { FormShell, TabPanel } from './form-shell';
import { ItemsEditor } from './items-editor';

export type FormTab = { id: string; label: string; fields: Field[]; lists?: ItemsDef[] }; // lists: rows inside the record, such as slides
type Stored = { id: string; updatedAt: string };
const SHOW: Field = { name: 'isActive', label: 'Show on the site', type: 'switch' };

/** Create (`…/new`) and edit (`…/:id`) of a list whose record is a set of fields. */
export function RecordScreen<F extends Stored>({
  resource,
  one,
  nameOf,
  tabs,
}: {
  resource: string;
  one: string;
  nameOf: (record: F) => string;
  tabs: FormTab[];
}) {
  const { id: param } = useParams();
  const id = param === 'new' ? undefined : param;
  const [search] = useSearchParams();
  const navigate = useNavigate();
  const client = useQueryClient();
  const read = (signal?: AbortSignal) => api<{ data: F }>(`/${resource}/${id}`, { signal }).then((r) => r.data);
  const { data, error } = useQuery({
    queryKey: [resource, 'detail', id],
    queryFn: ({ signal }) => read(signal),
    enabled: id !== undefined,
    gcTime: 0, // never from the cache: a form must not open on an old version
    staleTime: Infinity, // and never change under somebody who types
  });
  const saving = useMutation({
    mutationFn: (body: unknown) =>
      api<{ data: F; message?: string }>(id ? `/${resource}/${id}` : `/${resource}`, { method: id ? 'PATCH' : 'POST', body }),
    onSuccess: () => client.invalidateQueries({ queryKey: [resource, 'list'] }),
  });
  const fields = [...tabs.flatMap((t) => t.fields), SHOW];
  const lists = tabs.flatMap((t) => t.lists ?? []);
  const valuesOf = (record: Values): Values => ({ ...readFields(fields, record), ...readLists(lists, record) });
  const kept = (record: F) => ({ values: valuesOf(record as unknown as Values), version: record.updatedAt });

  if (id && error && !data) return <p role="alert">{error.message}</p>;
  if (id && !data) return <div aria-busy className="h-96 animate-pulse rounded-lg bg-muted" />;
  return (
    <div className="grid grid-cols-1 gap-4">
      <Link to={`/${resource}${search.get('back') ?? ''}`} className="text-sm underline">
        Back to the list
      </Link>
      <h1 className="text-2xl font-semibold">{data ? nameOf(data) : `Create ${one}`}</h1>
      <FormShell<Values>
        key={id ?? 'new'}
        schema={fieldsSchema(fields, lists)}
        tabs={tabs}
        start={data ? kept(data) : { values: valuesOf({}), version: null }}
        reload={id ? () => read().then(kept) : undefined}
        save={async (values, updatedAt, leaveTo) => {
          // An emptied text is null in a column. A missing name would mean "leave it as it is".
          const body = Object.fromEntries(Object.entries(values).map(([name, value]) => [name, value === '' ? null : value]));
          const answer = await saving.mutateAsync(id ? { ...body, updatedAt } : body);
          toast.success(answer.message ?? 'Saved');
          if (id) return kept(answer.data);
          leaveTo(() => void navigate(`/${resource}/${answer.data.id}?${search}`, { replace: true })); // Back is the list, not an empty form
        }}
      >
        {tabs.map((t, i) => (
          <TabPanel key={t.id} id={t.id}>
            <Fields fields={i === 0 ? [...t.fields, SHOW] : t.fields} isNew={!id} />
            {t.lists?.map((list) => (
              <ItemsEditor key={list.role} list={list} at={list.role} />
            ))}
          </TabPanel>
        ))}
      </FormShell>
    </div>
  );
}
```

### 15.14 A new list, complete

```tsx
import { ListScreen } from '@/components/admin/list-screen';
import { RecordScreen, type FormTab } from '@/components/admin/record-screen';
import { mediaUrl } from '@/lib/files';

type Row = { id: string; isActive: boolean; name: string; place: string; rating: number; tourTitle: string | null; thumb: string | null };
type Testimonial = Row & { quote: string; updatedAt: string };

const tabs: FormTab[] = [
  {
    id: 'details',
    label: 'Details',
    fields: [
      { name: 'name', label: 'Name', type: 'text', required: true, maxLength: 80 },
      { name: 'place', label: 'From', type: 'text', maxLength: 80, placeholder: 'London, UK' },
      { name: 'quote', label: 'What they said', type: 'textarea', required: true, maxLength: 600 },
      { name: 'rating', label: 'Stars', type: 'number', min: 1, max: 5 },
      { name: 'tourId', label: 'Tour', type: 'record', from: 'tour' },
      { name: 'image', label: 'Photo', type: 'image', preset: 'avatar' },
    ],
  },
];

export const TestimonialList = () => (
  <ListScreen<Row>
    config={{
      resource: 'testimonials',
      title: 'Testimonials',
      one: 'testimonial',
      nameOf: (r) => r.name,
      searchBy: 'name',
      filters: [{ key: 'rating', all: 'All ratings', options: ['5', '4', '3'].map((v) => ({ value: v, label: `${v} stars` })) }],
      columns: [
        {
          key: 'photo',
          header: 'Photo',
          width: '4.5rem',
          cell: (r) =>
            r.thumb && (
              <img src={mediaUrl(r.thumb)} alt="" width={40} height={40} loading="lazy" className="size-10 rounded-full object-cover" />
            ),
        },
        { key: 'name', header: 'Name', sort: 'name', cell: (r) => <span className="font-medium">{r.name}</span> },
        { key: 'tour', header: 'Tour', cell: (r) => r.tourTitle }, // came with the row
        { key: 'rating', header: 'Stars', sort: 'rating', numeric: true, width: '6rem', cell: (r) => r.rating },
      ],
    }}
  />
);
export const TestimonialForm = () => (
  <RecordScreen<Testimonial> resource="testimonials" one="testimonial" nameOf={(r) => r.name} tabs={tabs} />
);
```

Two routes, `/testimonials` and `/testimonials/:id` (`new` creates), and one entry in the menu config. A record with rows inside names them
in `lists` of a tab, as the popup in 15.21 does. SEO is a screen of its own, `/tours/:id/seo`, with its own `FormShell`: it is another
table, and is saved alone.

### 15.15 The video link and the picture window

`components/admin/video-field.tsx`: one box for the address, and the answer below it names what was understood.

```tsx
import { useState } from 'react';
import { Input } from '@/components/ui/input';
import { readVideo, videoAddress, type VideoLink } from '@/content/registry';

type Props = {
  id: string;
  value: VideoLink | null;
  onChange: (video: VideoLink | null) => void;
  'aria-invalid'?: boolean;
  'aria-describedby'?: string;
};

/** Staff paste any address of the video. Only the provider and the id are stored. */
export function VideoField({ value, onChange, ...mark }: Props) {
  const [typed, setTyped] = useState<string>(); // undefined: show what is saved
  const wrong = typed !== undefined && typed.trim() !== '' && !value;
  return (
    <div className="grid gap-2">
      <Input
        {...mark}
        inputMode="url"
        value={typed ?? (value ? videoAddress(value) : '')}
        placeholder="https://www.youtube.com/watch?v=…"
        onChange={(e) => {
          setTyped(e.target.value);
          onChange(readVideo(e.target.value));
        }}
        onBlur={() => {
          if (value || !typed?.trim()) setTyped(undefined);
        }}
      />
      {wrong && (
        <p role="alert" className="text-sm text-destructive">
          This is not the address of a YouTube or Vimeo video.
        </p>
      )}
      {value?.provider === 'youtube' && (
        <img
          src={`https://i.ytimg.com/vi/${value.id}/mqdefault.jpg`}
          alt="Title picture of the video"
          width={320}
          height={180}
          className="rounded"
        />
      )}
    </div>
  );
}
```

`components/admin/picture-window.tsx`: the picture field in a window, for the "Picture" button of the rich text. No picture without alt text.

```tsx
import { useState } from 'react';
import { createPortal } from 'react-dom';
import { Modal } from '@/components/modal';
import { Button } from '@/components/ui/button';
import { Input } from '@/components/ui/input';
import { IMAGE_PRESETS } from '@/content/images';
import type { Picture } from '@/content/registry';
import { mediaUrl } from '@/lib/files';
import { PictureField } from './picture-field';

export type TextPicture = { src: string; alt: string; width?: number; height?: number };
type Props = { now?: TextPicture; onSave: (picture: TextPicture) => void; onClose: () => void };

/** A picture inside a text: upload or library, the same editor, and never without alt text. */
export function PictureWindow({ now, onSave, onClose }: Props) {
  const [picture, setPicture] = useState<Picture | null>(null);
  const [alt, setAlt] = useState(now?.alt ?? '');
  const [error, setError] = useState('');

  const change = (next: Picture | null) => {
    setPicture(next);
    setError('');
  };
  const save = async () => {
    const words = (picture?.alt ?? alt).trim();
    if (!picture && !now) return setError('Choose a picture first.');
    if (!words) return setError('Alt text is missing. Say what the photo shows, for people who cannot see it.');
    if (!picture) return onSave({ ...now!, alt: words });
    const image = new Image(); // its size goes into the text, so that the page does not jump while it loads
    image.src = mediaUrl(picture.src);
    await image.decode().catch(() => {});
    onSave({ src: picture.src, alt: words, width: image.naturalWidth || undefined, height: image.naturalHeight || undefined });
  };
  return createPortal(
    <Modal title={now ? 'Change picture' : 'Add a picture'} onClose={onClose}>
      <div className="grid gap-4 py-4">
        {now && !picture && (
          <>
            <img src={mediaUrl(now.src)} alt="" className="max-h-56 rounded object-contain" />
            <label className="grid gap-1 text-sm">
              Alt text
              <Input value={alt} maxLength={200} placeholder="What the photo shows" onChange={(e) => setAlt(e.target.value)} />
            </label>
          </>
        )}
        <PictureField id="text-picture" label="Picture" preset={IMAGE_PRESETS.free} value={picture} onChange={change} />
        {error && (
          <p role="alert" className="text-sm text-destructive">
            {error}
          </p>
        )}
      </div>
      <div className="flex justify-end gap-2">
        <Button type="button" variant="outline" onClick={onClose}>
          Cancel
        </Button>
        <Button type="button" onClick={() => void save()}>
          {now ? 'Change' : 'Add to the text'}
        </Button>
      </div>
    </Modal>,
    document.body, // outside the form, or Enter would save the form behind it
  );
}
```

### 15.16 `content/menu.ts`

The limits of the menus and their check, shared by CMS and API. Change the four numbers to the design.

```ts
import { z } from 'zod';
import { fieldsSchema, type ItemsDef, type LinkValue } from './registry';

/** The menus as the design has them. Change the numbers, not the shape. */
const FIELDS: ItemsDef['fields'] = [
  { name: 'label', label: 'Name', type: 'text', maxLength: 30, hint: 'Leave it empty to use the title of the page.' },
  { name: 'link', label: 'Leads to', type: 'link' },
];
export const BAR: ItemsDef = { role: 'navbar', label: 'Navbar', addLabel: 'Add to navbar', max: 8, countShown: true, fields: FIELDS };
export const DROPDOWN: ItemsDef = { role: 'children', label: 'Dropdown', addLabel: 'Add to dropdown', max: 10, fields: FIELDS };
export const FOOTER: ItemsDef = {
  role: 'footer',
  label: 'Footer columns',
  addLabel: 'Add column',
  max: 4,
  countShown: true,
  fields: FIELDS,
};
export const COLUMN: ItemsDef = { role: 'children', label: 'Links', addLabel: 'Add link', max: 8, fields: FIELDS };

export type Entry = { id: string; isActive: boolean; fields: { label: string; link: LinkValue | null } };
export type Menu = Record<'navbar' | 'footer', (Entry & { children: Entry[] })[]>;

const row = { id: z.uuid(), isActive: z.boolean() };
const words = (value: { fields: { label?: unknown; link?: unknown } }) => !!value.fields.label || !!value.fields.link;
const tree = (list: ItemsDef, inside: ItemsDef) => {
  const child = z
    .strictObject({ ...row, fields: fieldsSchema(inside.fields) })
    .refine((e) => !!e.fields.link, { path: ['fields', 'link'], message: 'Choose where it leads' });
  return z
    .array(
      z
        .strictObject({
          ...row,
          fields: fieldsSchema(list.fields),
          children: z.array(child).max(inside.max, `${inside.label}: ${inside.max} at most`),
        })
        .refine(words, { path: ['fields', 'label'], message: 'Write a name or choose a page' })
        .refine((e) => !!e.fields.link || e.children.length > 0, {
          path: ['fields', 'link'],
          message: 'Choose where it leads, or add entries below',
        }),
    )
    .refine((entries) => entries.filter((e) => e.isActive).length <= list.max, `${list.label}: ${list.max} shown at most`);
};
/** One level deep. The CMS and the API check with this. */
export const menuSchema = z.strictObject({ navbar: tree(BAR, DROPDOWN), footer: tree(FOOTER, COLUMN) }) as unknown as z.ZodType<Menu>;
```

### 15.17 `components/admin/menu-screen.tsx`

Navbar and footer, saved together. It uses the form shell, the items editor and the link field, so there is nothing new to learn.

```tsx
import { useQuery, useQueryClient } from '@tanstack/react-query';
import { useWatch } from 'react-hook-form';
import { BAR, COLUMN, DROPDOWN, FOOTER, menuSchema, type Entry, type Menu } from '@/content/menu';
import { newItem, type ItemsDef, type ItemValue } from '@/content/registry';
import { api } from '@/lib/api';
import { FormShell, TabPanel } from './form-shell';
import { ItemsEditor } from './items-editor';
import { useOptions } from './link-field';

type Saved = Menu & { updatedAt: string };
const read = (signal?: AbortSignal) => api<{ data: Saved }>('/navigation', { signal }).then((r) => r.data);
const kept = ({ updatedAt, ...values }: Saved) => ({ values, version: updatedAt });

/** The screen `/menus`: one row in the database, so one Save and one conflict check for all of it. */
export function MenuScreen() {
  const client = useQueryClient();
  const { data, error } = useQuery({ queryKey: ['navigation'], queryFn: ({ signal }) => read(signal), gcTime: 0, staleTime: Infinity });
  if (error && !data) return <p role="alert">{error.message}</p>;
  if (!data) return <div aria-busy className="h-96 animate-pulse rounded-lg bg-muted" />;
  return (
    <div className="grid grid-cols-1 gap-4">
      <h1 className="text-2xl font-semibold">Menus</h1>
      <FormShell<Menu>
        schema={menuSchema}
        start={kept(data)}
        tabs={[
          { id: 'navbar', label: 'Navbar' },
          { id: 'footer', label: 'Footer' },
        ]}
        reload={() => read().then(kept)}
        save={async (values, updatedAt) => {
          const answer = await api<{ data: Saved }>('/navigation', { method: 'PUT', body: { ...values, updatedAt } });
          void client.invalidateQueries({ queryKey: ['links'] });
          return kept(answer.data);
        }}
      >
        <TabPanel id="navbar">
          <Entries list={BAR} below={DROPDOWN} />
        </TabPanel>
        <TabPanel id="footer">
          <Entries list={FOOTER} below={COLUMN} />
        </TabPanel>
      </FormShell>
    </div>
  );
}

function Entries({ list, below }: { list: ItemsDef; below: ItemsDef }) {
  const entries = (useWatch({ name: list.role }) ?? []) as Menu['navbar'];
  const all = [...entries, ...entries.flatMap((e) => e.children)];
  const ids = [...new Set(all.flatMap(({ fields: { link } }) => (link && link.type !== 'url' ? [link.id] : [])))].sort();
  const { data: pages, isPlaceholderData } = useOptions({ ids: ids.join(',') }, ids.length > 0); // one request names them all
  const pageOf = (item: ItemValue) => {
    const { link } = (item as unknown as Entry).fields;
    return link && link.type !== 'url' ? { asked: link.id, found: pages?.find((p) => p.id === link.id) } : undefined;
  };
  const names = {
    title: (item: ItemValue) => String(item.fields.label || pageOf(item)?.found?.title || ''),
    badge: (item: ItemValue) => {
      const page = pageOf(item);
      if (!page || !pages || (isPlaceholderData && !page.found)) return undefined; // not asked yet
      return !page.found ? 'Page deleted' : page.found.isActive ? undefined : 'Page hidden';
    },
  };
  const create = (def: ItemsDef) => ({ id: crypto.randomUUID(), ...newItem(def) }); // the id never changes, wherever the entry goes
  return (
    <ItemsEditor
      list={list}
      at={list.role}
      {...names}
      create={() => ({ ...create(list), children: [] }) as ItemValue}
      inside={(at) => <ItemsEditor list={below} at={`${at}.children`} {...names} create={() => create(below)} />}
    />
  );
}
```

### 15.18 `components/admin/library.tsx`: the library

`LibraryWindow` is behind each "Library" button, `LibraryScreen` is the menu entry. Both draw the same tiles.

```tsx
import { useState } from 'react';
import { keepPreviousData, useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { createPortal } from 'react-dom';
import { Link } from 'react-router';
import { toast } from 'sonner';
import { Modal } from '@/components/modal';
import { Pagination } from '@/components/pagination';
import { Button } from '@/components/ui/button';
import { Input } from '@/components/ui/input';
import { useListParams, useSearchDraft } from '@/hooks/use-list-params';
import { api, type List } from '@/lib/api';
import { mediaUrl } from '@/lib/files';
import { useConfirm } from './confirm';

export type LibraryFile = {
  id: string;
  kind: 'image' | 'pdf' | 'video';
  src: string;
  thumb: string | null;
  width: number | null;
  height: number | null;
  size: number;
  name: string;
  alt: string;
  createdAt: string;
  uses: number;
};
type View = { page: number; limit: number; search: string; kind?: string; unused?: string };
const sizeOf = (bytes: number) => (bytes < 1e6 ? `${Math.ceil(bytes / 1000)} KB` : `${(bytes / 1e6).toFixed(1)} MB`);
const usesOf = (n: number) => (n === 0 ? 'Not used' : `Used in ${n} ${n === 1 ? 'place' : 'places'}`);

/** Pictures as tiles. The library screen and every "Library" button draw this one. */
function Tiles({ view, onView, onOpen }: { view: View; onView: (change: Partial<View>) => void; onOpen: (file: LibraryFile) => void }) {
  const box = useSearchDraft(view.search, (search) => onView({ search, page: 1 }));
  const { data, error } = useQuery({
    queryKey: ['uploads', 'list', view],
    placeholderData: keepPreviousData,
    queryFn: ({ signal }) => api<List<LibraryFile>>('/uploads', { query: view, signal }),
  });
  return (
    <div className="grid grid-cols-1 gap-4">
      <div role="search" className="flex flex-wrap items-center gap-3">
        <Input
          type="search"
          aria-label="Search the library"
          placeholder="Search by name or alt text…"
          className="w-full sm:w-80"
          {...box}
        />
        <label className="flex items-center gap-2 text-sm">
          <input
            type="checkbox"
            checked={view.unused === 'true'}
            onChange={(e) => onView({ unused: e.target.checked ? 'true' : undefined, page: 1 })}
          />
          Not used
        </label>
      </div>
      {error && <p role="alert">{error.message}</p>}
      {!data && !error && <div aria-busy className="h-64 animate-pulse rounded-lg bg-muted" />}
      {data?.data.length === 0 && (
        <p className="p-12 text-center">
          {view.search || view.unused ? 'Nothing matches.' : 'No pictures yet. They come here when you add one to a page.'}
        </p>
      )}
      <ul className="grid grid-cols-2 gap-3 sm:grid-cols-3 lg:grid-cols-5">
        {data?.data.map((file) => (
          <li key={file.id}>
            <button
              type="button"
              onClick={() => onOpen(file)}
              className="grid w-full gap-1 rounded-lg border bg-card p-2 text-left text-sm hover:bg-accent"
            >
              <span className="grid aspect-square place-items-center overflow-hidden rounded bg-muted">
                {file.thumb ? (
                  <img src={mediaUrl(file.thumb)} alt="" loading="lazy" className="size-full object-contain" />
                ) : (
                  <span className="uppercase">{file.kind}</span>
                )}
              </span>
              <span className="truncate font-medium">{file.name}</span>
              <span className="text-xs text-muted-foreground">{usesOf(file.uses)}</span>
            </button>
          </li>
        ))}
      </ul>
      {data && <Pagination meta={data.meta} onPage={(page) => onView({ page })} onLimit={(limit) => onView({ limit, page: 1 })} />}
    </div>
  );
}

/** Choosing a picture for a field. It keeps its own page and search: the address belongs to the form behind it. */
export function LibraryWindow({
  kind = 'image',
  onChoose,
  onClose,
}: {
  kind?: LibraryFile['kind'];
  onChoose: (file: LibraryFile) => void;
  onClose: () => void;
}) {
  const [view, setView] = useState<View>({ page: 1, limit: 20, search: '', kind });
  return createPortal(
    <Modal title="Library" onClose={onClose}>
      <div className="py-4">
        <Tiles view={view} onView={(change) => setView((now) => ({ ...now, ...change }))} onOpen={onChoose} />
      </div>
    </Modal>,
    document.body,
  );
}

/** The screen `/library`. */
export function LibraryScreen() {
  const { page, limit, search, filters, set } = useListParams(['kind', 'unused']);
  const [open, setOpen] = useState<LibraryFile>();
  return (
    <div className="grid grid-cols-1 gap-4">
      <h1 className="text-2xl font-semibold">Library</h1>
      <Tiles
        view={{ page, limit, search, ...filters }}
        onView={(change) =>
          set(Object.fromEntries(Object.entries(change).map(([key, value]) => [key, value === undefined ? undefined : String(value)])))
        }
        onOpen={setOpen}
      />
      {open && <FileWindow file={open} onClose={() => setOpen(undefined)} />}
    </div>
  );
}

function FileWindow({ file, onClose }: { file: LibraryFile; onClose: () => void }) {
  const client = useQueryClient();
  const confirm = useConfirm();
  const [choosing, setChoosing] = useState(false);
  const { data: places, error } = useQuery({
    queryKey: ['uploads', 'uses', file.id],
    staleTime: 0,
    queryFn: ({ signal }) => api<{ data: { title: string; path: string }[] }>(`/uploads/${file.id}/uses`, { signal }).then((r) => r.data),
  });
  const act = useMutation({
    mutationFn: (by?: string) =>
      by
        ? api<{ message: string }>(`/uploads/${file.id}/replace`, { method: 'POST', body: { by } })
        : api<undefined>(`/uploads/${file.id}`, { method: 'DELETE' }),
    onSuccess: (answer) => {
      toast.success(answer?.message ?? `“${file.name}” deleted`);
      onClose();
    },
    onError: (e) => toast.error(e.message),
    onSettled: () => client.invalidateQueries(), // a picture shows in many lists
  });
  const remove = async () => {
    if (await confirm({ title: `Delete “${file.name}”?`, text: 'This cannot be undone.', action: 'Delete', danger: true }))
      act.mutate(undefined);
  };
  const replace = async (by: LibraryFile) => {
    setChoosing(false);
    const text = `“${by.name}” takes its place in: ${places?.map((p) => p.title).join('; ')}.`;
    if (await confirm({ title: 'Replace it everywhere?', text, action: 'Replace' })) act.mutate(by.id);
  };
  return (
    <Modal title={file.name} onClose={onClose}>
      <div className="grid gap-4 py-4 text-sm">
        {file.kind === 'image' ? (
          <img src={mediaUrl(file.src)} alt={file.alt} className="max-h-72 rounded object-contain" />
        ) : (
          <a className="underline" href={mediaUrl(file.src)} target="_blank" rel="noopener noreferrer">
            Open the file
          </a>
        )}
        <p>
          {file.width && `${file.width} × ${file.height} px, `}
          {sizeOf(file.size)}, {new Date(file.createdAt).toLocaleDateString('en-GB', { dateStyle: 'medium' })}
          {file.kind === 'image' && !file.alt && '. No alt text yet'}
        </p>
        <section>
          <h3 className="font-semibold">Used in</h3>
          {error && <p role="alert">{error.message}</p>}
          {places?.length === 0 && <p>Nowhere. It is deleted by itself after 7 days.</p>}
          <ul className="list-disc pl-5">
            {places?.map((p) => (
              <li key={p.path}>
                <Link className="underline" to={p.path}>
                  {p.title}
                </Link>
              </li>
            ))}
          </ul>
        </section>
      </div>
      <div className="flex justify-end gap-2">
        <Button variant="outline" disabled={!places?.length || act.isPending} onClick={() => setChoosing(true)}>
          Replace everywhere
        </Button>
        <Button variant="destructive" disabled={!places || places.length > 0 || act.isPending} onClick={() => void remove()}>
          Delete
        </Button>
      </div>
      {choosing && <LibraryWindow kind={file.kind} onClose={() => setChoosing(false)} onChoose={(by) => void replace(by)} />}
    </Modal>
  );
}
```

### 15.19 The inbox and the bell

One file for each kind of message: change the columns and the buttons. The bell sits in the frame.

```tsx
import { useEffect, useId } from 'react';
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { Bell as BellIcon } from 'lucide-react';
import { Link, useLocation, useParams, useSearchParams } from 'react-router';
import { toast } from 'sonner';
import { Fields } from '@/components/admin/field-input';
import { FormShell } from '@/components/admin/form-shell';
import { ListScreen } from '@/components/admin/list-screen';
import { Button } from '@/components/ui/button';
import { fieldsSchema, type Field } from '@/content/registry';
import { api } from '@/lib/api';

type Status = 'new' | 'read' | 'done';
type Row = {
  id: string;
  name: string;
  subject: string | null;
  source: string;
  status: Status;
  createdAt: string;
  handledBy: string | null;
  handledAt: string | null;
};
type Message = Row & {
  email: string | null;
  phone: string | null;
  message: string;
  note: string;
  newer: string | null;
  older: string | null;
};

const ZONE = 'Europe/London'; // of the site
const exact = (iso: string) => new Date(iso).toLocaleString('en-GB', { timeZone: ZONE, dateStyle: 'medium', timeStyle: 'short' });
/** "2 hours ago", and the exact time on hover. Older than a week it is a date. */
function Ago({ iso }: { iso: string }) {
  const minutes = Math.max(0, (Date.now() - Date.parse(iso)) / 60_000);
  const words = new Intl.RelativeTimeFormat('en-GB', { numeric: 'auto' });
  const text =
    minutes < 60
      ? words.format(-Math.floor(minutes), 'minute')
      : minutes < 1440
        ? words.format(-Math.floor(minutes / 60), 'hour')
        : words.format(-Math.floor(minutes / 1440), 'day');
  return (
    <time dateTime={iso} title={exact(iso)}>
      {minutes < 7 * 1440 ? text : exact(iso)}
    </time>
  );
}

export const Inbox = () => {
  const back = encodeURIComponent(useLocation().search);
  return (
    <ListScreen<Row>
      config={{
        resource: 'messages',
        title: 'Messages',
        one: 'message',
        nameOf: (r) => r.name,
        searchBy: 'name, email or subject',
        filters: [
          {
            key: 'status',
            all: 'All messages',
            options: [
              { value: 'open', label: 'Not done' },
              { value: 'new', label: 'New' },
              { value: 'done', label: 'Done' },
            ],
          },
          { key: 'from', all: 'From' },
          { key: 'to', all: 'To' },
        ],
        columns: [
          {
            key: 'name',
            header: 'Name',
            cell: (r) => (
              <Link className={r.status === 'new' ? 'font-semibold underline' : 'underline'} to={`/messages/${r.id}?back=${back}`}>
                {r.name}
              </Link>
            ),
          },
          { key: 'subject', header: 'About', cell: (r) => r.subject },
          { key: 'source', header: 'Came from', cell: (r) => r.source },
          { key: 'when', header: 'When', cell: (r) => <Ago iso={r.createdAt} /> },
          {
            key: 'status',
            header: 'Status',
            cell: (r) => (r.status === 'done' ? `Done, ${r.handledBy ?? ''}` : r.status === 'new' ? 'New' : 'Read'),
          },
        ],
        own: {}, // nothing to create, hide or delete here
      }}
    />
  );
};

const NOTE: Field[] = [{ name: 'note', label: 'Note, only for staff', type: 'textarea', maxLength: 2000 }];

export function MessageScreen() {
  const { id } = useParams();
  const back = useSearchParams()[0].get('back') ?? '';
  const filters = Object.fromEntries(
    ['status', 'search', 'from', 'to'].map((key) => [key, new URLSearchParams(back).get(key) ?? undefined]),
  );
  const client = useQueryClient();
  const address = `/messages/${id}`;
  const { data: message, error } = useQuery({
    queryKey: ['messages', 'detail', id, filters],
    queryFn: ({ signal }) => api<{ data: Message }>(address, { query: filters, signal }).then((r) => r.data),
  });
  const refresh = () => {
    void client.invalidateQueries({ queryKey: ['messages'] });
    void client.invalidateQueries({ queryKey: ['unread'] });
  };
  const isNew = message?.id === id && message?.status === 'new';
  useEffect(() => {
    if (isNew) void api(`${address}/opened`, { method: 'POST' }).then(refresh, () => {}); // not worth an error on the screen
  }, [isNew, address]);
  const setStatus = useMutation({
    mutationFn: (status: Status) => api(`${address}/status`, { method: 'PATCH', body: { status } }),
    onSuccess: (_answer, status) => toast.success(status === 'done' ? 'Marked as done' : 'Open again'),
    onError: (e) => toast.error(e.message),
    onSettled: refresh,
  });
  if (error && !message) return <p role="alert">{error.message}</p>;
  if (!message) return <div aria-busy className="h-96 animate-pulse rounded-lg bg-muted" />;

  const { name, email, phone, subject } = message;
  const step = (to: string | null, label: string) =>
    to ? (
      <Button asChild variant="outline" size="sm">
        <Link to={`/messages/${to}?back=${encodeURIComponent(back)}`}>{label}</Link>
      </Button>
    ) : (
      <Button variant="outline" size="sm" disabled>
        {label}
      </Button>
    );
  return (
    <div className="grid grid-cols-1 gap-6">
      <div className="flex flex-wrap items-center justify-between gap-2">
        <Link to={`/messages${back}`} className="text-sm underline">
          Back to the list
        </Link>
        <div className="flex gap-2">
          {step(message.newer, 'Previous')}
          {step(message.older, 'Next')}
        </div>
      </div>
      <header>
        <h1 className="text-2xl font-semibold">{name}</h1>
        <p className="text-sm text-muted-foreground">
          {subject ?? 'No subject'}, {exact(message.createdAt)}, came from {message.source}
          {message.status === 'done' && `. Done by ${message.handledBy ?? 'somebody'}, ${exact(message.handledAt!)}`}
        </p>
      </header>
      <p className="rounded-lg border bg-card p-4 wrap-anywhere whitespace-pre-line">{message.message}</p>
      <div className="flex flex-wrap gap-2">
        {email && (
          <Button asChild variant="outline">
            <a href={`mailto:${encodeURIComponent(email)}?subject=${encodeURIComponent(`Re: ${subject ?? 'your message'}`)}`}>
              Email {email}
            </a>
          </Button>
        )}
        {phone && (
          <Button asChild variant="outline">
            <a href={`tel:${phone.replace(/[^\d+]/g, '')}`}>Call {phone}</a>
          </Button>
        )}
        {phone?.startsWith('+') && (
          <Button asChild variant="outline">
            <a href={`https://wa.me/${phone.replace(/\D/g, '')}`} target="_blank" rel="noopener noreferrer">
              WhatsApp
            </a>
          </Button>
        )}
        <Button disabled={setStatus.isPending} onClick={() => setStatus.mutate(message.status === 'done' ? 'read' : 'done')}>
          {message.status === 'done' ? 'Open again' : 'Mark as done'}
        </Button>
      </div>
      <FormShell<{ note: string }>
        key={id}
        schema={fieldsSchema(NOTE)}
        start={{ values: { note: message.note }, version: message.note }} // the note itself is the version: a new status is no conflict
        reload={() => api<{ data: Message }>(address).then(({ data }) => ({ values: { note: data.note }, version: data.note }))}
        save={async ({ note }, was) => {
          await api(`${address}/note`, { method: 'PATCH', body: { note, was } });
          void client.invalidateQueries({ queryKey: ['messages', 'detail', id] });
          return { values: { note }, version: note };
        }}
      >
        <Fields fields={NOTE} />
      </FormShell>
    </div>
  );
}

type Unread = { counts: Record<string, number>; items: { id: string; name: string; subject: string | null; createdAt: string }[] };
/** One request for the bell and all counts of the menu: `useUnread().data?.counts.messages`. It rests while the tab is hidden. */
export function useUnread() {
  const client = useQueryClient();
  const { pathname } = useLocation();
  useEffect(() => {
    void client.invalidateQueries({ queryKey: ['unread'] });
  }, [pathname]);
  return useQuery({
    queryKey: ['unread'],
    refetchInterval: 60_000,
    queryFn: ({ signal }) => api<{ data: Unread }>('/dashboard/unread', { signal }).then((r) => r.data),
  });
}
export const shortCount = (n: number) => (n > 99 ? '99+' : String(n));

export function Bell() {
  const { data } = useUnread();
  const box = useId();
  const total = Object.values(data?.counts ?? {}).reduce((sum, n) => sum + n, 0);
  return (
    <>
      <button
        type="button"
        popoverTarget={box}
        aria-label={total ? `${total} new messages` : 'No new messages'}
        className="relative inline-grid size-9 place-items-center rounded-md hover:bg-accent"
      >
        <BellIcon className="size-5" />
        {total > 0 && (
          <span className="absolute -top-1 -right-1 rounded-full bg-destructive px-1.5 text-xs text-background">{shortCount(total)}</span>
        )}
      </button>
      <div
        id={box}
        popover="auto"
        className="fixed inset-auto top-14 right-4 m-0 w-80 rounded-lg border bg-popover p-2 text-sm text-popover-foreground shadow-md"
      >
        {data?.items.length === 0 && <p className="p-4 text-center">All caught up</p>}
        <ul>
          {data?.items.map((item) => (
            <li key={item.id}>
              <Link
                to={`/messages/${item.id}`}
                onClick={(e) => e.currentTarget.closest<HTMLElement>('[popover]')?.hidePopover()}
                className="grid rounded px-2 py-1.5 hover:bg-accent"
              >
                <span className="truncate font-medium">{item.name}</span>
                <span className="truncate text-muted-foreground">
                  {item.subject ?? 'No subject'}, <Ago iso={item.createdAt} />
                </span>
              </Link>
            </li>
          ))}
        </ul>
      </div>
    </>
  );
}
```

### 15.20 The staff screen

The list screen with its own actions, and the window for an invite.

```tsx
import { useState, type FormEvent } from 'react';
import { useMutation, useQueryClient } from '@tanstack/react-query';
import { toast } from 'sonner';
import { useConfirm } from '@/components/admin/confirm';
import { ListScreen } from '@/components/admin/list-screen';
import { Field } from '@/components/field';
import { Modal } from '@/components/modal';
import { Button } from '@/components/ui/button';
import { Input } from '@/components/ui/input';
import { api, ApiError } from '@/lib/api';

const ROLES = { owner: 'Owner', admin: 'Admin', editor: 'Editor' };
type Role = keyof typeof ROLES;
type Person = { id: string; name: string; email: string; role: Role; state: 'active' | 'invited' | 'off'; lastLoginAt: string | null };
const STATES = { active: 'Active', invited: 'Invited', off: 'Switched off' };
const nameOf = (p: Person) => p.name || p.email;
const select = 'h-9 w-full rounded-md border border-input bg-card px-3 text-sm';

/** One place for all that is done to a person. The answer refreshes the list. */
function useStaff() {
  const client = useQueryClient();
  return useMutation({
    mutationFn: ({ to = '', method, body }: { to?: string; method: string; body?: unknown; done: string }) =>
      api(`/staff${to}`, { method, body }),
    onSuccess: (_answer, { done }) => toast.success(done),
    onSettled: () => client.invalidateQueries({ queryKey: ['staff'] }),
  });
}

/** The screen `/staff`. `me` is the person who is logged in. Only owners get the actions. */
export function StaffList({ me }: { me: { id: string; role: Role } }) {
  const [inviting, setInviting] = useState(false);
  const confirm = useConfirm();
  const staff = useStaff();
  const ask = async (question: Parameters<typeof confirm>[0], act: Parameters<typeof staff.mutate>[0]) => {
    if (await confirm(question)) staff.mutate(act, { onError: (e) => toast.error(e.message) });
  };
  const change = (p: Person, body: { role?: Role; isActive?: boolean }, title: string, text: string, action: string, done: string) =>
    ask({ title, text, action, danger: body.isActive === false }, { to: `/${p.id}`, method: 'PATCH', body, done });

  const actions = (p: Person) => {
    if (p.id === me.id) return 'You';
    const who = nameOf(p);
    return (
      <div className="flex flex-wrap gap-2">
        <select
          aria-label={`Role of ${who}`}
          className="h-8 rounded-md border border-input bg-card px-2 text-sm"
          value={p.role}
          onChange={(e) => {
            const role = e.target.value as Role;
            void change(
              p,
              { role },
              `Make ${who} ${ROLES[role].toLowerCase()}?`,
              'It counts at once. They log in again.',
              'Change',
              'Role changed',
            );
          }}
        >
          {Object.entries(ROLES).map(([value, label]) => (
            <option key={value} value={value}>
              {label}
            </option>
          ))}
        </select>
        {p.state === 'invited' && (
          <>
            <Button
              size="sm"
              variant="outline"
              onClick={() => staff.mutate({ to: `/${p.id}/invite`, method: 'POST', done: `Invite sent to ${p.email}` })}
            >
              Send again
            </Button>
            <Button
              size="sm"
              variant="ghost"
              onClick={() =>
                void ask(
                  { title: `Withdraw the invite of ${who}?`, action: 'Withdraw', danger: true },
                  { to: `/${p.id}`, method: 'DELETE', done: 'Invite withdrawn' },
                )
              }
            >
              Withdraw
            </Button>
          </>
        )}
        {p.state === 'active' && (
          <Button
            size="sm"
            variant="ghost"
            onClick={() =>
              void change(
                p,
                { isActive: false },
                `Switch off ${who}?`,
                'They are logged out now and cannot come back. Their name stays on what they wrote.',
                'Switch off',
                `${who} is switched off`,
              )
            }
          >
            Switch off
          </Button>
        )}
        {p.state === 'off' && (
          <Button
            size="sm"
            variant="outline"
            onClick={() =>
              void change(p, { isActive: true }, `Let ${who} in again?`, 'The old password works.', 'Switch on', `${who} can log in again`)
            }
          >
            Switch on
          </Button>
        )}
      </div>
    );
  };
  return (
    <>
      <ListScreen<Person>
        config={{
          resource: 'staff',
          title: 'Staff',
          one: 'person',
          nameOf,
          searchBy: 'name or email',
          columns: [
            { key: 'name', header: 'Name', cell: (p) => <span className="font-medium">{p.name || '–'}</span> },
            { key: 'email', header: 'Email', cell: (p) => p.email },
            { key: 'state', header: 'State', cell: (p) => STATES[p.state] },
            {
              key: 'login',
              header: 'Last login',
              cell: (p) => p.lastLoginAt && new Date(p.lastLoginAt).toLocaleDateString('en-GB', { dateStyle: 'medium' }),
            },
            ...(me.role === 'owner' ? [] : [{ key: 'role', header: 'Role', cell: (p: Person) => ROLES[p.role] }]),
          ],
          own: me.role === 'owner' ? { actions, create: <Button onClick={() => setInviting(true)}>Invite</Button> } : {},
        }}
      />
      {inviting && <InviteWindow onClose={() => setInviting(false)} />}
    </>
  );
}

function InviteWindow({ onClose }: { onClose: () => void }) {
  const [email, setEmail] = useState('');
  const [role, setRole] = useState<Role>('editor'); // the least, never the most
  const [error, setError] = useState('');
  const staff = useStaff();
  const send = (e: FormEvent) => {
    e.preventDefault();
    if (staff.isPending) return;
    if (!/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email.trim())) return setError('Enter an email address, such as maya@example.com');
    staff.mutate(
      { method: 'POST', body: { email: email.trim(), role }, done: `Invite sent to ${email.trim()}` },
      { onSuccess: onClose, onError: (x) => setError((x instanceof ApiError && x.fields[0]?.message) || x.message) },
    );
  };
  return (
    <Modal title="Invite somebody" onClose={onClose}>
      <form noValidate onSubmit={send} className="grid gap-4 pt-4">
        <Field label="Email" hint="They get a link that works for 3 days, and choose their own password." error={error}>
          <Input type="email" autoComplete="off" data-autofocus value={email} onChange={(e) => setEmail(e.target.value)} />
        </Field>
        <Field label="Role" hint="Editors change content. Admins also settings and messages. Owners also people.">
          <select className={select} value={role} onChange={(e) => setRole(e.target.value as Role)}>
            {Object.entries(ROLES).map(([value, label]) => (
              <option key={value} value={value}>
                {label}
              </option>
            ))}
          </select>
        </Field>
        <div className="flex justify-end gap-2">
          <Button type="button" variant="outline" onClick={onClose}>
            Cancel
          </Button>
          <Button type="submit" disabled={staff.isPending}>
            {staff.isPending ? 'Sending…' : 'Send invite'}
          </Button>
        </div>
      </form>
    </Modal>
  );
}
```

### 15.21 Popups, settings and activity: only configs

These three need no new component. The profile, notices and redirects are made the same way.

```tsx
import { useQuery } from '@tanstack/react-query';
import { Link } from 'react-router';
import { Fields } from '@/components/admin/field-input';
import { FormShell, TabPanel } from '@/components/admin/form-shell';
import { ListScreen } from '@/components/admin/list-screen';
import { RecordScreen, type FormTab } from '@/components/admin/record-screen';
import { fieldsSchema, readFields, type Values } from '@/content/registry';
import { api } from '@/lib/api';

// Activity: a list that nobody can change.
type Change = { id: string; who: string; what: string; path: string | null; action: string; changedFields: string[]; createdAt: string };
const DID: Record<string, string> = {
  create: 'Created',
  update: 'Changed',
  delete: 'Deleted',
  restore: 'Restored',
  invite: 'Invited',
  login: 'Logged in',
};
export const ActivityList = () => (
  <ListScreen<Change>
    config={{
      resource: 'activity',
      title: 'Activity',
      one: 'change',
      nameOf: (r) => `${r.who}, ${r.what}`,
      searchBy: 'person',
      filters: [
        { key: 'action', all: 'All actions', options: Object.entries(DID).map(([value, label]) => ({ value, label })) },
        { key: 'from', all: 'From' },
        { key: 'to', all: 'To' },
      ],
      columns: [
        {
          key: 'when',
          header: 'When',
          cell: (r) => new Date(r.createdAt).toLocaleString('en-GB', { dateStyle: 'medium', timeStyle: 'short' }),
        },
        { key: 'who', header: 'Who', cell: (r) => r.who },
        { key: 'did', header: 'Did', cell: (r) => DID[r.action] ?? r.action },
        { key: 'what', header: 'What', cell: (r) => (r.path ? <Link className="underline" to={r.path}>{r.what}</Link> : r.what) },
        { key: 'fields', header: 'Fields', cell: (r) => r.changedFields.join(', ') },
      ],
      own: {},
    }}
  />
);

// Popups: a normal list, and a form with rows inside.
type Popup = {
  id: string;
  isActive: boolean;
  name: string;
  place: string;
  startsOn: string | null;
  endsOn: string | null;
  state: string;
  updatedAt: string;
};
const popupTabs: FormTab[] = [
  {
    id: 'details',
    label: 'Details',
    fields: [
      { name: 'name', label: 'Name for staff', type: 'text', required: true, maxLength: 80 },
      { name: 'pageId', label: 'Only on this page', type: 'record', from: 'page', hint: 'Empty: on every page.' },
      { name: 'startsOn', label: 'From', type: 'date' },
      { name: 'endsOn', label: 'Until, this day included', type: 'date' },
    ],
    lists: [
      {
        role: 'slides',
        label: 'Slides',
        addLabel: 'Add slide',
        min: 1,
        max: 5,
        fields: [
          { name: 'title', label: 'Title', type: 'text', required: true, maxLength: 80 },
          { name: 'description', label: 'Text', type: 'textarea', maxLength: 300 },
          { name: 'image', label: 'Photo', type: 'image', preset: 'card' },
          { name: 'button', label: 'Button', type: 'button' },
        ],
      },
    ],
  },
];
export const PopupList = () => (
  <ListScreen<Popup>
    config={{
      resource: 'popups',
      title: 'Popups',
      one: 'popup',
      nameOf: (r) => r.name,
      searchBy: 'name',
      columns: [
        { key: 'name', header: 'Name', cell: (r) => <span className="font-medium">{r.name}</span> },
        { key: 'place', header: 'Shown on', cell: (r) => r.place },
        { key: 'dates', header: 'Dates', cell: (r) => [r.startsOn, r.endsOn].map((d) => d ?? '…').join(' to ') },
        { key: 'state', header: 'State', cell: (r) => r.state }, // planned, running, ended: the API works it out from the dates
      ],
    }}
  />
);
export const PopupForm = () => <RecordScreen<Popup> resource="popups" one="popup" nameOf={(r) => r.name} tabs={popupTabs} />;

// Site settings: one row, so no list and no id.
const settingsTabs: FormTab[] = [
  {
    id: 'business',
    label: 'Business',
    fields: [
      { name: 'siteName', label: 'Name of the business', type: 'text', required: true, maxLength: 80 },
      { name: 'phone', label: 'Phone', type: 'text', maxLength: 30, placeholder: '+44 20 7946 0000' },
      { name: 'email', label: 'Email', type: 'text', maxLength: 120 },
      { name: 'address', label: 'Address', type: 'textarea', maxLength: 300 },
      { name: 'logo', label: 'Logo', type: 'image', preset: 'logo' },
      { name: 'logoDark', label: 'Logo on dark ground', type: 'image', preset: 'logo' },
    ],
  },
  {
    id: 'visitors',
    label: 'Counting visitors',
    fields: [
      {
        name: 'analyticsId',
        label: 'Google Analytics',
        type: 'text',
        maxLength: 20,
        pattern: ['G-[A-Z0-9]{6,12}', 'Such as G-AB12CD34EF'],
      },
    ],
  },
];
const settingsFields = settingsTabs.flatMap((t) => t.fields);
type Settings = Values & { updatedAt: string };
const readSettings = (signal?: AbortSignal) => api<{ data: Settings }>('/site-settings', { signal }).then((r) => keptSettings(r.data));
const keptSettings = (row: Settings) => ({ values: readFields(settingsFields, row), version: row.updatedAt });

export function SettingsScreen() {
  const { data, error } = useQuery({
    queryKey: ['site-settings'],
    queryFn: ({ signal }) => readSettings(signal),
    gcTime: 0,
    staleTime: Infinity,
  });
  if (error && !data) return <p role="alert">{error.message}</p>;
  if (!data) return <div aria-busy className="h-96 animate-pulse rounded-lg bg-muted" />;
  return (
    <div className="grid grid-cols-1 gap-4">
      <h1 className="text-2xl font-semibold">Site settings</h1>
      <FormShell<Values>
        schema={fieldsSchema(settingsFields)}
        start={data}
        tabs={settingsTabs}
        reload={() => readSettings()}
        save={async (values, updatedAt) => {
          const body = Object.fromEntries(Object.entries(values).map(([name, value]) => [name, value === '' ? null : value]));
          return keptSettings((await api<{ data: Settings }>('/site-settings', { method: 'PATCH', body: { ...body, updatedAt } })).data);
        }}
      >
        {settingsTabs.map((t) => (
          <TabPanel key={t.id} id={t.id}>
            <Fields fields={t.fields} />
          </TabPanel>
        ))}
      </FormShell>
    </div>
  );
}
```

## 16. Code of the API

Run through TypeORM on PostgreSQL 18: order with many people at once, library, menus, inbox, staff, files. Round trip of every section,
conflict, rollback, foreign ids, number of queries and addresses ran on PGlite, the same engine in one process.

### 16.1 Tables

```sql
CREATE TABLE pages (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  title varchar(120) NOT NULL, slug varchar(80) NOT NULL, template varchar(40) NOT NULL,
  is_active boolean NOT NULL DEFAULT false, display_order integer NOT NULL DEFAULT 0,
  created_at timestamptz(3) NOT NULL DEFAULT now(), updated_at timestamptz(3) NOT NULL DEFAULT now(), deleted_at timestamptz(3)
);
CREATE UNIQUE INDEX uq_pages_slug_live ON pages (slug) WHERE deleted_at IS NULL;
-- Templates that exist once: the code finds "the contact page" by its template, whatever its slug.
CREATE UNIQUE INDEX uq_pages_single_template ON pages (template) WHERE deleted_at IS NULL AND template IN ('home', 'contact', 'blog');

CREATE TABLE page_sections (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  page_id uuid NOT NULL REFERENCES pages ON DELETE CASCADE,
  key varchar(60) NOT NULL CHECK (key ~ '^[a-z][a-z0-9_]*$'),
  title varchar(200), subtitle varchar(300), description text, image jsonb, video jsonb, button jsonb,
  metadata jsonb NOT NULL DEFAULT '{}',
  is_active boolean NOT NULL DEFAULT true,
  created_at timestamptz(3) NOT NULL DEFAULT now(), updated_at timestamptz(3) NOT NULL DEFAULT now(), deleted_at timestamptz(3)
);
CREATE UNIQUE INDEX uq_page_sections_key_live ON page_sections (page_id, key) WHERE deleted_at IS NULL;

CREATE TABLE page_section_items (
  id uuid PRIMARY KEY,
  section_id uuid NOT NULL REFERENCES page_sections ON DELETE CASCADE,
  role varchar(40) NOT NULL,
  title varchar(200), subtitle varchar(300), description text, image jsonb, link jsonb,
  metadata jsonb NOT NULL DEFAULT '{}',
  is_active boolean NOT NULL DEFAULT true, display_order integer NOT NULL,
  created_at timestamptz(3) NOT NULL DEFAULT now(), updated_at timestamptz(3) NOT NULL DEFAULT now()
);
CREATE INDEX ix_page_section_items_order ON page_section_items (section_id, role, display_order);

CREATE TABLE redirects (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  from_path varchar(500) NOT NULL UNIQUE,                       -- '/tours/old-name', lowercase, no slash at the end
  to_path varchar(500), target_type varchar(20), target_id uuid, -- an address, or a record whose address is looked up
  type smallint NOT NULL DEFAULT 301 CHECK (type IN (301, 302, 307, 410, 451)),
  created_at timestamptz(3) NOT NULL DEFAULT now(),
  CHECK (type IN (410, 451) OR (to_path IS NULL) <> (target_id IS NULL))
);

CREATE TABLE uploads (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  kind varchar(10) NOT NULL CHECK (kind IN ('image', 'pdf', 'video')),
  url varchar(300) NOT NULL UNIQUE, thumb_url varchar(300), original_key varchar(300), edit jsonb,
  width integer, height integer, size integer NOT NULL,
  name varchar(120) NOT NULL, alt varchar(200) NOT NULL DEFAULT '',
  created_by uuid, created_at timestamptz(3) NOT NULL DEFAULT now(), unused_since timestamptz(3)
);
CREATE INDEX ix_uploads_new ON uploads (kind, created_at DESC, id);
CREATE TABLE upload_usages (
  upload_id uuid NOT NULL REFERENCES uploads ON DELETE RESTRICT, -- the database refuses to lose a picture that is in use
  entity_type varchar(40) NOT NULL, entity_id uuid NOT NULL,
  PRIMARY KEY (upload_id, entity_type, entity_id)
);
CREATE INDEX ix_upload_usages_entity ON upload_usages (entity_type, entity_id);
CREATE TABLE link_usages (
  target_type varchar(20) NOT NULL, target_id uuid NOT NULL, entity_type varchar(40) NOT NULL, entity_id uuid NOT NULL,
  PRIMARY KEY (target_type, target_id, entity_type, entity_id)
);
CREATE INDEX ix_link_usages_entity ON link_usages (entity_type, entity_id);

CREATE TABLE navigation (
  id boolean PRIMARY KEY DEFAULT true CHECK (id), -- one row, never two
  navbar jsonb NOT NULL DEFAULT '[]', footer jsonb NOT NULL DEFAULT '[]', updated_at timestamptz(3) NOT NULL DEFAULT now()
);
INSERT INTO navigation DEFAULT VALUES;

CREATE TABLE staff_users (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(), name varchar(120) NOT NULL DEFAULT '', email varchar(254) NOT NULL UNIQUE,
  role varchar(20) NOT NULL CHECK (role IN ('owner', 'admin', 'editor')), is_active boolean NOT NULL DEFAULT true,
  password_hash text, -- NULL: invited, has not chosen one yet
  last_login_at timestamptz(3), created_at timestamptz(3) NOT NULL DEFAULT now()
);
CREATE TABLE audit_logs (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(), staff_id uuid, action varchar(40) NOT NULL, entity_type varchar(40) NOT NULL, entity_id uuid,
  changed_fields text[], created_at timestamptz(3) NOT NULL DEFAULT now()
);
CREATE INDEX ix_audit_logs_entity ON audit_logs (entity_id, created_at DESC);

CREATE TABLE messages ( -- one table for each form of the site. The columns of the form differ, the rest is the same
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  name varchar(120) NOT NULL, email varchar(254), phone varchar(30), subject varchar(200), message text NOT NULL,
  source varchar(80) NOT NULL DEFAULT 'direct',
  status varchar(10) NOT NULL DEFAULT 'new' CHECK (status IN ('new', 'read', 'done')),
  note text NOT NULL DEFAULT '', handled_by uuid REFERENCES staff_users, handled_at timestamptz(3),
  created_at timestamptz(3) NOT NULL DEFAULT now(), updated_at timestamptz(3) NOT NULL DEFAULT now()
);
CREATE INDEX ix_messages_new ON messages (created_at DESC, id DESC);
CREATE INDEX ix_messages_open ON messages (created_at DESC) WHERE status = 'new'; -- the bell asks for these each minute
```

### 16.2 `store-fields.ts`

```ts
import type { Field, Values } from './content/registry';

/** Names that have a column of their own. Every other name lives in `metadata`. Only the API knows this split. */
export const SECTION_COLUMNS = ['title', 'subtitle', 'description', 'image', 'video', 'button'] as const;
export const ITEM_COLUMNS = ['title', 'subtitle', 'description', 'image', 'link'] as const;
type Stored = Record<string, unknown> & { metadata?: Values };

/** `old` keeps words of fields that the registry lost, so a field taken out by mistake comes back with its text. */
export function split(columns: readonly string[], fields: Field[], values: Values, old: Values = {}) {
  const row: Record<string, unknown> = Object.fromEntries(columns.map((c) => [c, null]));
  const metadata: Values = { ...old };
  for (const { name } of fields) {
    if (columns.includes(name)) row[name] = values[name] === '' ? null : values[name];
    else metadata[name] = values[name];
  }
  return { ...row, metadata } as Stored & { metadata: Values };
}
export const join = (columns: readonly string[], row: Stored): Values => ({
  ...row.metadata,
  ...Object.fromEntries(columns.map((c) => [c, row[c]])),
});
```

### 16.3 `clean-html.ts`

```ts
import sanitizeHtml from 'sanitize-html';
import { SAFE_HREF } from './content/registry';

const TEXT = ['p', 'br', 'strong', 'em', 'a', 'ul', 'ol', 'li'];
const ALLOWED = {
  short: TEXT, // a paragraph inside a section
  article: [...TEXT, 'h2', 'h3', 'h4', 'blockquote', 'hr', 'img', 'table', 'thead', 'tbody', 'tr', 'th', 'td'], // a post, a legal page
};
/** The API runs this on every save, and the site once more when it draws. One file for both. */
export const cleanHtml = (html: string, place: keyof typeof ALLOWED = 'article') =>
  sanitizeHtml(html, {
    allowedTags: ALLOWED[place],
    allowedAttributes: {
      a: ['href'],
      img: ['src', 'alt', 'width', 'height'],
      th: ['colspan', 'rowspan', 'scope'],
      td: ['colspan', 'rowspan'],
      ol: ['start'],
    },
    allowedSchemes: ['http', 'https', 'mailto', 'tel'],
    transformTags: { b: 'strong', i: 'em', h1: 'h2' },
    exclusiveFilter: ({ tag, attribs }) => tag === 'img' && !/^\/uploads\/[\w./-]+$/.test(attribs.src ?? ''), // only our own pictures
    allowProtocolRelative: false,
    nonTextTags: ['script', 'style', 'textarea', 'option', 'noscript', 'title'],
  }).replace(/<a href="([^"]*)">/g, (tag, href: string) => (SAFE_HREF.test(href.replaceAll('&amp;', '&')) ? tag : '<a>'));

/** Every text that comes in: one way to write é, no invisible letters, Unix line ends. Postgres cannot store NUL. */
export const cleanText = (text: string) =>
  text
    .normalize('NFC')
    .replace(/\r\n?/g, '\n')
    .replace(/[\0\u200B\u2060\uFEFF]/g, '');
```

### 16.4 `save-section.ts`

```ts
import { randomUUID } from 'node:crypto';
import { ConflictException, NotFoundException } from '@nestjs/common';
import type { DataSource, EntityManager } from 'typeorm';
import { cleanHtml, cleanText } from './clean-html';
import { emptyValue, isShown, type Field, type SectionDef, type SectionValue, type Values } from './content/registry';
import { ITEM_COLUMNS, join, SECTION_COLUMNS, split } from './store-fields';

/** Before the check: `sectionSchema(def).safeParse(cleanSection(def, body))`. */
export const cleanFields = (fields: Field[], values: Values): Values =>
  Object.fromEntries(
    Object.entries(values).map(([name, value]) => {
      if (typeof value !== 'string') return [name, value];
      const rich = fields.some((f) => f.name === name && f.type === 'richtext');
      return [name, rich ? cleanHtml(cleanText(value)) : cleanText(value)];
    }),
  );

type Uses = { uploads: Set<string>; urls: Set<string>; links: Map<string, { type: string; id: string }> };
/** Every picture, file, page and record a value names, however deep: this is what "used in" is made of. */
function collect(value: unknown, uses: Uses) {
  if (typeof value === 'string') for (const [, url] of value.matchAll(/<img[^>]* src="([^"]+)"/g)) uses.urls.add(url); // pictures inside a text
  if (Array.isArray(value)) return value.forEach((v) => collect(v, uses));
  if (!value || typeof value !== 'object') return;
  const v = value as Record<string, unknown>;
  if (typeof v.uploadId === 'string') uses.uploads.add(v.uploadId);
  if (typeof v.type === 'string' && typeof v.id === 'string' && v.type !== 'url') uses.links.set(v.type + v.id, { type: v.type, id: v.id });
  Object.values(v).forEach((part) => collect(part, uses));
}
const collectRecords = (fields: Field[], values: Values, uses: Uses) =>
  fields
    .filter((f) => f.type === 'record' || f.type === 'records')
    .forEach((f) => [values[f.name] ?? []].flat().forEach((id) => uses.links.set(f.from! + id, { type: f.from!, id: id as string })));

export async function writeUses(db: EntityManager, entityType: string, entityId: string, { uploads, urls, links }: Uses) {
  const targets = [...links.values()];
  // lock them, so that the cleanup job cannot delete one in this moment
  const found = await db.query('SELECT id, url FROM uploads WHERE id = ANY($1) OR url = ANY($2) ORDER BY id FOR SHARE', [
    [...uploads],
    [...urls],
  ]);
  const ids = found.map((f: { id: string }) => f.id) as string[];
  if ([...uploads].some((id) => !ids.includes(id)) || [...urls].some((url) => !found.some((f: { url: string }) => f.url === url))) {
    throw new ConflictException('A picture on this form was deleted. Choose it again.');
  }
  await db.query('DELETE FROM upload_usages WHERE entity_type = $1 AND entity_id = $2', [entityType, entityId]);
  await db.query('INSERT INTO upload_usages (upload_id, entity_type, entity_id) SELECT unnest($3::uuid[]), $1, $2', [
    entityType,
    entityId,
    ids,
  ]);
  await db.query('DELETE FROM link_usages WHERE entity_type = $1 AND entity_id = $2', [entityType, entityId]);
  await db.query(
    'INSERT INTO link_usages (target_type, target_id, entity_type, entity_id) SELECT *, $1, $2 FROM unnest($3::text[], $4::uuid[])',
    [entityType, entityId, targets.map((t) => t.type), targets.map((t) => t.id)],
  );
}

/** One section with all its items, in one transaction. `updatedAt` is the version that the form was opened with, or null. */
export function saveSection(
  source: DataSource,
  pageId: string,
  def: SectionDef,
  value: SectionValue,
  updatedAt: string | null,
  staffId: string,
) {
  return source.transaction(async (db) => {
    // The first save makes the row. Two first saves at once: one makes it, the other waits here and then gets the 409.
    const [made] = await db.query(
      `INSERT INTO page_sections (page_id, key) SELECT id, $2 FROM pages WHERE id = $1 AND deleted_at IS NULL
      ON CONFLICT (page_id, key) WHERE deleted_at IS NULL DO NOTHING RETURNING id`,
      [pageId, def.key],
    );
    const [row] = await db.query(
      `SELECT s.id, s.metadata, s.updated_at, (SELECT u.name FROM audit_logs a JOIN staff_users u ON u.id = a.staff_id
        WHERE a.entity_id = s.id ORDER BY a.created_at DESC LIMIT 1) AS changed_by
      FROM page_sections s WHERE s.page_id = $1 AND s.key = $2 AND s.deleted_at IS NULL FOR UPDATE OF s`,
      [pageId, def.key],
    );
    if (!row) throw new NotFoundException('This page does not exist any more.');
    if (!made && row.updated_at.toISOString() !== updatedAt) {
      throw new ConflictException(`Changed by ${row.changed_by ?? 'somebody else'} at ${row.updated_at.toISOString().slice(11, 16)} UTC.`);
    }

    const s = split(SECTION_COLUMNS, def.fields, value.fields, row.metadata);
    const [[saved]] = await db.query(
      `UPDATE page_sections SET title = $2, subtitle = $3, description = $4, image = $5, video = $6, button = $7,
        metadata = $8, updated_at = greatest(now(), updated_at + interval '1 ms') WHERE id = $1 RETURNING updated_at`,
      [row.id, s.title, s.subtitle, s.description, s.image, s.video, s.button, s.metadata],
    );

    // Items keep their id: focus, "used in" and links to #item survive. An id that is not of this section gets a new one.
    const old = new Map<string, { metadata: Values }>(
      (await db.query('SELECT id, metadata FROM page_section_items WHERE section_id = $1', [row.id])).map(
        (item: { id: string; metadata: Values }) => [item.id, item],
      ),
    );
    const items = (def.items ?? []).flatMap((list) =>
      value.items[list.role].map((item, order) => {
        const id = item.id && old.has(item.id) ? item.id : randomUUID();
        return {
          id,
          role: list.role,
          is_active: item.isActive,
          display_order: order,
          ...split(ITEM_COLUMNS, list.fields, item.fields, old.get(id)?.metadata),
        };
      }),
    );
    await db.query('DELETE FROM page_section_items WHERE section_id = $1 AND NOT (id = ANY($2))', [row.id, items.map((i) => i.id)]);
    await db.query(
      `INSERT INTO page_section_items (id, section_id, role, title, subtitle, description, image, link, metadata, is_active, display_order)
      SELECT id, $1, role, title, subtitle, description, image, link, metadata, is_active, display_order
      FROM jsonb_to_recordset($2::jsonb) AS i(id uuid, role text, title text, subtitle text, description text, image jsonb, link jsonb,
        metadata jsonb, is_active boolean, display_order integer)
      ON CONFLICT (id) DO UPDATE SET title = excluded.title, subtitle = excluded.subtitle, description = excluded.description, image = excluded.image,
        link = excluded.link, metadata = excluded.metadata, is_active = excluded.is_active, display_order = excluded.display_order, updated_at = now()`,
      [row.id, JSON.stringify(items)],
    ); // one statement for 1 item or 60

    const uses: Uses = { uploads: new Set(), urls: new Set(), links: new Map() };
    collect(value, uses);
    collectRecords(def.fields, value.fields, uses);
    def.items?.forEach((list) => value.items[list.role].forEach((item) => collectRecords(list.fields, item.fields, uses)));
    await writeUses(db, 'section', row.id, uses);
    await db.query(`INSERT INTO audit_logs (staff_id, action, entity_type, entity_id) VALUES ($1, 'update', 'section', $2)`, [
      staffId,
      row.id,
    ]);
    return { id: row.id as string, updatedAt: saved.updated_at.toISOString() as string };
  });
  // After this, not inside: revalidate the tag of the page.
}

/** All sections of one page in two queries, whatever their number. `publicOnly` leaves out what is hidden, and fields that
 * their `showIf` hides. */
export async function readSections(db: EntityManager, pageId: string, defs: SectionDef[], publicOnly: boolean) {
  const rows = await db.query(`SELECT * FROM page_sections WHERE page_id = $1 AND deleted_at IS NULL AND (is_active OR NOT $2)`, [
    pageId,
    publicOnly,
  ]);
  const items = await db.query(
    `SELECT * FROM page_section_items WHERE section_id = ANY($1) AND (is_active OR NOT $2) ORDER BY role, display_order`,
    [rows.map((r: { id: string }) => r.id), publicOnly],
  );
  return defs.flatMap((def) => {
    const row = rows.find((r: { key: string }) => r.key === def.key);
    if (!row) return [];
    const pick = (fields: Field[], stored: Values) =>
      Object.fromEntries(fields.filter((f) => !publicOnly || isShown(f, stored)).map((f) => [f.name, stored[f.name] ?? emptyValue(f)]));
    return [
      {
        key: def.key,
        isActive: row.is_active as boolean,
        updatedAt: row.updated_at.toISOString() as string,
        fields: pick(def.fields, join(SECTION_COLUMNS, row)),
        items: Object.fromEntries(
          (def.items ?? []).map((list) => [
            list.role,
            items
              .filter((i: { section_id: string; role: string }) => i.section_id === row.id && i.role === list.role)
              .map((i: { id: string; is_active: boolean }) => ({
                id: i.id,
                isActive: i.is_active,
                fields: pick(list.fields, join(ITEM_COLUMNS, i)),
              })),
          ]),
        ),
      },
    ];
  });
}
```

A record of a list (a tour) is saved the same way: its columns, then its child rows by id, then `writeUses`, then the audit log, in one
transaction.

### 16.5 `sections.controller.ts`

```ts
import { BadRequestException, Body, Controller, NotFoundException, Param, ParseUUIDPipe, Put } from '@nestjs/common';
import { IsISO8601, IsObject, ValidateIf } from 'class-validator';
import { DataSource } from 'typeorm';
import type { z } from 'zod';
import { CurrentUser, Roles, type SessionUser } from './access'; // security.md, "The guard"
import { sectionSchema, type SectionDef, type SectionValue, type Values } from './content/registry';
import { TEMPLATE_SECTIONS } from './content/sections';
import { cleanFields, readSections, saveSection } from './save-section';
import { Site } from './site';

export class SaveSectionDto {
  @IsObject() fields!: Values; // the registry checks what is inside
  @IsObject() items!: Record<string, unknown>;
  @ValidateIf((dto: SaveSectionDto) => dto.updatedAt !== null) @IsISO8601() updatedAt!: string | null;
}
/** The path of a zod mistake is the name of the field in the form: 'items.stat.2.fields.title'. */
export const fieldErrors = (error: z.ZodError) => error.issues.map((i) => ({ field: i.path.join('.'), message: i.message }));

export function checkSection(def: SectionDef, body: Pick<SaveSectionDto, 'fields' | 'items'>): SectionValue {
  const items = Object.fromEntries(
    Object.entries(body.items).map(([role, rows]) => {
      const fields = def.items?.find((list) => list.role === role)?.fields ?? [];
      return [role, Array.isArray(rows) ? rows.map((row) => ({ ...row, fields: cleanFields(fields, row?.fields ?? {}) })) : rows];
    }),
  );
  const checked = sectionSchema(def).safeParse({ fields: cleanFields(def.fields, body.fields), items });
  if (!checked.success) throw new BadRequestException({ message: 'Some fields are not right', errors: fieldErrors(checked.error) });
  return checked.data as SectionValue;
}

@Roles('owner', 'admin', 'editor')
@Controller('pages/:id/sections')
export class SectionsController {
  constructor(
    private readonly source: DataSource,
    private readonly site: Site,
  ) {}

  @Put(':key')
  async save(
    @Param('id', ParseUUIDPipe) id: string,
    @Param('key') key: string,
    @Body() body: SaveSectionDto,
    @CurrentUser() user: SessionUser,
  ) {
    const [page] = await this.source.query('SELECT template, slug FROM pages WHERE id = $1 AND deleted_at IS NULL', [id]);
    const def = TEMPLATE_SECTIONS[page?.template]?.find((d) => d.key === key);
    if (!def) throw new NotFoundException('This page has no such section.');
    await saveSection(this.source, id, def, checkSection(def, body), body.updatedAt, user.id);
    await this.site.revalidate([`page:${page.slug}`]); // here, after the commit, and never when the save failed
    const [data] = await readSections(this.source.manager, id, [def], false); // as it is stored, new items with their ids
    return { message: `${def.label} saved`, data };
  }
}
```

### 16.6 `public-page.ts`

```ts
import { NotFoundException } from '@nestjs/common';
import type { EntityManager } from 'typeorm';
import type { Field, SectionDef } from './content/registry';
import { readSections } from './save-section';

/** Where each kind of record lives on the site. The link picker and the sitemap use the same map. */
export const PLACES: Record<string, { table: string; path: (slug: string) => string }> = {
  page: { table: 'pages', path: (slug) => (slug === 'home' ? '/' : `/${slug}`) },
  tour: { table: 'tours', path: (slug) => `/tours/${slug}` },
};
/** What a card of each list shows. Never the whole record. */
const CARDS: Record<string, string> = {
  tour: `SELECT id, title, slug, price, currency, image FROM tours WHERE id = ANY($1) AND is_active AND deleted_at IS NULL`,
};
type Ref = { type: string; id: string };
const isRef = (v: unknown): v is Ref => !!v && typeof v === 'object' && 'type' in v && 'id' in v && Object.hasOwn(PLACES, String(v.type));

function refs(value: unknown, found = new Map<string, Set<string>>()) {
  if (isRef(value)) found.set(value.type, (found.get(value.type) ?? new Set()).add(value.id));
  else if (value && typeof value === 'object') Object.values(value).forEach((v) => refs(v, found));
  return found;
}
/** Every inside link in `value` becomes { href }, or null when its page is hidden or gone. One query per kind of record. */
export async function resolveLinks<T>(db: EntityManager, value: T): Promise<T> {
  const hrefs = new Map<string, string>();
  for (const [type, ids] of refs(value)) {
    // a fixed list of kinds, not of rows
    const { table, path } = PLACES[type];
    const rows = await db.query(`SELECT id, slug FROM ${table} WHERE id = ANY($1) AND is_active AND deleted_at IS NULL`, [[...ids]]);
    rows.forEach((r: { id: string; slug: string }) => hrefs.set(type + r.id, path(r.slug)));
  }
  const walk = (v: unknown): unknown => {
    if (isRef(v)) return hrefs.has(v.type + v.id) ? { href: hrefs.get(v.type + v.id) } : null;
    if (Array.isArray(v)) return v.map(walk);
    if (v && typeof v === 'object' && !(v instanceof Date))
      return Object.fromEntries(Object.entries(v).map(([k, part]) => [k, walk(part)]));
    return v;
  };
  return walk(value) as T;
}

/** GET /pages/public/:slug: all that one page needs, in one answer and a fixed number of queries. */
export async function publicPage(db: EntityManager, slug: string, templates: Record<string, SectionDef[]>) {
  const [page] = await db.query(
    `SELECT p.id, p.title, p.slug, p.template, p.updated_at AS "updatedAt",
      json_build_object('title', s.title, 'description', s.description, 'noIndex', coalesce(s.no_index, false)) AS seo
    FROM pages p LEFT JOIN seo s ON s.related_id = p.id AND s.seo_type = 'page' WHERE p.slug = $1 AND p.is_active AND p.deleted_at IS NULL`,
    [slug],
  );
  if (!page) throw new NotFoundException('Page not found');
  const defs = templates[page.template] ?? [];
  const sections = await readSections(db, page.id, defs, true);

  // Chosen records come as cards, in the order staff gave them. A hidden one is left out.
  const chosen = defs
    .flatMap((def) =>
      def.fields
        .filter((f): f is Field & { from: string } => (f.type === 'records' || f.type === 'record') && !!f.from)
        .map((field) => ({ field, fields: sections.find((s) => s.key === def.key)?.fields })),
    )
    .filter((c) => c.fields);
  for (const list of new Set(chosen.map((c) => c.field.from))) {
    const mine = chosen.filter((c) => c.field.from === list);
    const ids = mine.flatMap((c) => [c.fields![c.field.name] ?? []].flat());
    const cards = new Map((await db.query(CARDS[list], [ids])).map((row: { id: string }) => [row.id, row]));
    for (const { field, fields } of mine) {
      const found = [fields![field.name] ?? []].flat().flatMap((id) => cards.get(id) ?? []);
      fields![field.name] = field.type === 'record' ? (found[0] ?? null) : found;
    }
  }
  return resolveLinks(db, { ...page, sections: sections.map(({ updatedAt, isActive, ...s }) => s) });
}
```

### 16.7 `order-and-bulk.ts`

All of it runs inside a transaction: the lock ends with it. Creating a record calls `nextPlace` in the same transaction as the `INSERT`.

```ts
import { BadRequestException } from '@nestjs/common';
import type { EntityManager } from 'typeorm';

/** Lists that staff put in order. The table name goes into SQL, so it comes from here and never from a request. */
export type OrderedTable = 'tours' | 'regions' | 'pages';
const RANKED = (table: OrderedTable) => `SELECT id, (row_number() OVER (ORDER BY display_order, created_at DESC, id) - 1)::int AS place
  FROM ${table} WHERE deleted_at IS NULL`;

/** Everything that changes places, or many rows, takes this first. It holds until the transaction ends, so call all of these inside one. */
const lockOrder = (db: EntityManager, table: OrderedTable) => db.query('SELECT pg_advisory_xact_lock(hashtext($1))', [`order:${table}`]);

/** For create and restore: the place after the last one. Two people creating at once get two numbers. */
export async function nextPlace(db: EntityManager, table: OrderedTable) {
  await lockOrder(db, table);
  const [{ next }] = await db.query(`SELECT coalesce(max(display_order) + 1, 0)::int AS next FROM ${table} WHERE deleted_at IS NULL`);
  return next as number;
}

/** POST /tours/reorder { ids }: the ids of one screen in their new order. They share out the places they held, so page 2 of a long list works too. */
export async function reorder(db: EntityManager, table: OrderedTable, ids: string[]) {
  await lockOrder(db, table); // two people sort at once: one after the other
  const [, changed] = await db.query(
    `
    WITH ranked AS (${RANKED(table)}),
      held AS (SELECT place, row_number() OVER (ORDER BY place) AS n FROM ranked WHERE id = ANY($1)),
      -- counted again among the live rows: the screen may still show one that somebody deleted a second ago
      wanted AS (SELECT id, row_number() OVER (ORDER BY min(n)) AS n FROM unnest($1::uuid[]) WITH ORDINALITY AS w(id, n) JOIN ranked USING (id) GROUP BY id),
      final AS (SELECT r.id, coalesce(h.place, r.place) AS place FROM ranked r LEFT JOIN wanted w USING (id) LEFT JOIN held h ON h.n = w.n)
    UPDATE ${table} t SET display_order = f.place FROM final f WHERE f.id = t.id AND t.display_order <> f.place`,
    [ids],
  );
  return changed as number;
}
/** PATCH /tours/:id/move { position }: to any place of the whole list, counted from 1. */
export async function moveTo(db: EntityManager, table: OrderedTable, id: string, position: number) {
  await lockOrder(db, table);
  await db.query(
    `
    WITH others AS (SELECT id, (row_number() OVER (ORDER BY place) - 1)::int AS place FROM (${RANKED(table)}) r WHERE id <> $1),
      final AS (SELECT id, CASE WHEN place >= $2 THEN place + 1 ELSE place END AS place FROM others
        UNION ALL SELECT $1, least($2, (SELECT count(*)::int FROM others)))
    UPDATE ${table} t SET display_order = f.place FROM final f WHERE f.id = t.id AND t.display_order <> f.place`,
    [id, Math.max(0, position - 1)],
  );
}

const ACTIONS = { show: 'is_active = true', hide: 'is_active = false', delete: 'deleted_at = now()' };
/** POST /tours/bulk-show, bulk-hide, bulk-delete { ids }: one statement, all or nothing. DELETE /tours/:id is bulk-delete with one id. */
export async function bulk(db: EntityManager, table: OrderedTable, ids: string[], action: keyof typeof ACTIONS) {
  if (ids.length > 500 || !Object.hasOwn(ACTIONS, action)) throw new BadRequestException('Choose 500 at most.');
  await lockOrder(db, table); // or a reorder at the same moment locks the same rows the other way round: a deadlock
  const [rows] = await db.query(
    `UPDATE ${table} SET ${ACTIONS[action]}, updated_at = now() WHERE id = ANY($1) AND deleted_at IS NULL RETURNING id`,
    [ids],
  );
  if (action === 'delete')
    await db.query(
      `UPDATE ${table} t SET display_order = r.place FROM (${RANKED(table)}) r WHERE r.id = t.id AND t.display_order <> r.place`,
    );
  return rows.length as number; // "3 tours hidden". Fewer than chosen: somebody else deleted one meanwhile
}
```

### 16.8 `address.ts`

```ts
import type { EntityManager } from 'typeorm';
import { nextPlace } from './order-and-bulk';

/** '/Tours/Old-Name/?a=1' and '/tours/old-name' are one address. */
export const cleanPath = (path: string) => decodeURI(path).split(/[?#]/)[0].toLowerCase().replace(/\/+$/, '') || '/';

/** Call it in the transaction that changes a slug, and only when the record was already on the site. */
export async function moveAddress(db: EntityManager, type: string, id: string, from: string, to: string) {
  const [old, now] = [cleanPath(from), cleanPath(to)];
  if (old === now) return;
  await db.query('DELETE FROM redirects WHERE from_path = $1', [now]); // back to a former slug: the page wins, and no circle
  // To the record, not to an address: after five renames each old address still needs one hop.
  await db.query(
    `INSERT INTO redirects (from_path, target_type, target_id) VALUES ($1, $2, $3)
    ON CONFLICT (from_path) DO UPDATE SET target_type = $2, target_id = $3, to_path = NULL, type = 301`,
    [old, type, id],
  );
}

/** Restore from "Deleted": always hidden, at the end, and with another slug when somebody took it meanwhile.
 * The answer says so: `Restored, hidden. Its address is now /tours/everest-2`. */
export async function restore(db: EntityManager, table: 'tours' | 'pages', id: string) {
  const place = await nextPlace(db, table); // its old number belongs to another record by now
  const [[row]] = await db.query(
    `
    UPDATE ${table} t SET deleted_at = NULL, is_active = false, updated_at = now(), display_order = $2,
      slug = CASE WHEN NOT EXISTS (SELECT 1 FROM ${table} x WHERE x.slug = t.slug AND x.deleted_at IS NULL) THEN t.slug
        ELSE (SELECT left(t.slug, 75) || '-' || n FROM generate_series(2, 999) n
          WHERE NOT EXISTS (SELECT 1 FROM ${table} x WHERE x.slug = left(t.slug, 75) || '-' || n AND x.deleted_at IS NULL) ORDER BY n LIMIT 1) END
    WHERE id = $1 AND deleted_at IS NOT NULL RETURNING id, slug`,
    [id, place],
  );
  return row as { id: string; slug: string } | undefined; // undefined: 404
}
```

### 16.9 `site.ts`: telling the website

Called after the commit, as in 16.5. `SITE_INTERNAL_URL` is the address inside the server, `REVALIDATE_SECRET` is the same in both apps.

```ts
import { setTimeout as pause } from 'node:timers/promises';
import { Injectable, Logger } from '@nestjs/common';

@Injectable()
export class Site {
  private readonly log = new Logger(Site.name);

  /** Call it after the commit. Waits for the first try, so "Saved" means "on the site". Never fails the save: the other tries run behind. */
  async revalidate(tags: string[]): Promise<void> {
    const unique = [...new Set(tags)];
    const send = unique.length > 50 ? ['all'] : unique;
    if (!(await this.call(send))) void this.again(send);
  }

  private async again(tags: string[]) {
    for (const wait of [2_000, 10_000]) {
      await pause(wait, undefined, { ref: false }); // does not hold up a restart
      if (await this.call(tags)) return;
    }
    this.log.error(`The site was not told about ${tags.join(', ')}. It asks by itself within a minute.`);
  }

  private async call(tags: string[]): Promise<boolean> {
    try {
      const answer = await fetch(`${process.env.SITE_INTERNAL_URL}/api/revalidate`, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json', 'x-revalidate-secret': process.env.REVALIDATE_SECRET! },
        body: JSON.stringify({ tags }),
        signal: AbortSignal.timeout(5_000),
      });
      if (!answer.ok) this.log.warn(`The site answered ${answer.status} to a refresh`); // 401: the two secrets differ
      return answer.ok;
    } catch (error) {
      this.log.warn(`The site cannot be reached: ${(error as Error).message}`);
      return false;
    }
  }
}
```

### 16.10 PDF and video

The file goes to the disk while it arrives, never into memory. The rules, and the direct upload to S3 or R2 for larger files: `security.md`,
"Taking a file". `tmp` and `public` are on the same disk. A job deletes what is older than a day in `tmp`.

```ts
// files.controller.ts
import { randomBytes } from 'node:crypto';
import { BadRequestException, Controller, Post, UploadedFile, UseInterceptors } from '@nestjs/common';
import { FileInterceptor } from '@nestjs/platform-express';
import { diskStorage } from 'multer';
import { DataSource } from 'typeorm';
import { CurrentUser, Roles, type SessionUser } from './access';
import { keepFile } from './files';

const FOLDER = process.env.UPLOADS!; // tmp and public inside it, on one disk
const toDisk = {
  storage: diskStorage({ destination: `${FOLDER}/tmp`, filename: (_req, _file, done) => done(null, randomBytes(12).toString('hex')) }),
  limits: { fileSize: 50 * 1024 * 1024, files: 1 }, // stops while it still arrives, and answers 413
  defParamCharset: 'utf8', // or "Übersicht.pdf" comes in as "Ãœbersicht"
};

@Roles('owner', 'admin', 'editor') // the guard runs before the first byte is read
@Controller('uploads')
export class FilesController {
  constructor(private readonly source: DataSource) {}

  @Post('file')
  @UseInterceptors(FileInterceptor('file', toDisk))
  async file(@UploadedFile() file: Express.Multer.File | undefined, @CurrentUser() user: SessionUser) {
    if (!file) throw new BadRequestException('Choose a file.');
    return { data: await keepFile(this.source.manager, file.path, file.originalname, `${FOLDER}/public`, user.id) };
  }
}
```

```ts
// files.ts
import { randomBytes } from 'node:crypto';
import { open, rename, rm, stat } from 'node:fs/promises';
import { BadRequestException } from '@nestjs/common';
import type { EntityManager } from 'typeorm';
import { cleanText } from './clean-html';
import { slugify } from './slugify';

const MB = 1024 * 1024;
/** What a file is, is read from its first bytes. Its name and the browser's type are only claims. */
const KINDS = [
  { kind: 'pdf', ending: 'pdf', most: 20, is: (b: Buffer) => b.toString('latin1', 0, 5) === '%PDF-' },
  {
    kind: 'video',
    ending: 'mp4',
    most: 50,
    is: (b: Buffer) => b.toString('latin1', 4, 8) === 'ftyp' && !b.toString('latin1', 8, 12).startsWith('qt'),
  },
  { kind: 'video', ending: 'webm', most: 50, is: (b: Buffer) => b.readUInt32BE(0) === 0x1a45dfa3 },
];

/** Takes over a file that the upload wrote to a temporary place. Whatever goes wrong, no file without a row is left behind. */
export async function keepFile(db: EntityManager, temporary: string, sentName: string, folder: string, staffId: string | null) {
  let kept = '';
  try {
    const file = await open(temporary);
    const start = Buffer.alloc(16);
    await file.read(start, 0, 16, 0).finally(() => file.close());
    const { size } = await stat(temporary);
    const kind = KINDS.find((k) => k.is(start));
    if (!kind) throw new BadRequestException('Use a PDF, or an MP4 or WebM video.');
    if (size > kind.most * MB) throw new BadRequestException(`This file is larger than ${kind.most} MB.`);

    const name =
      cleanText(sentName)
        .replace(/\.[^.]+$/, '')
        .trim()
        .slice(0, 120) || 'File';
    const stored = `${slugify(name) || 'file'}-${randomBytes(4).toString('hex')}.${kind.ending}`; // our ending, never theirs
    await rename(temporary, `${folder}/${stored}`); // the same disk, or it is a copy
    kept = `${folder}/${stored}`;
    const [row] = await db.query(
      `INSERT INTO uploads (kind, url, size, name, created_by, unused_since) VALUES ($1, $2, $3, $4, $5, now()) RETURNING id, url AS src, name, size`,
      [kind.kind, `/uploads/${stored}`, size, name, staffId],
    );
    return row as { id: string; src: string; name: string; size: number };
  } catch (error) {
    await rm(kept || temporary, { force: true });
    throw error;
  }
}
```

### 16.11 `library.ts`

A new table with a picture adds its line to `PLACES` and `HOLDERS`. Without it, a used picture is counted but has no name, and "Replace
everywhere" misses it.

```ts
import { ConflictException, NotFoundException } from '@nestjs/common';
import type { DataSource, EntityManager } from 'typeorm';

/** Names the places of a use. One line for each `entity_type` that `writeUses` is called with. `path` is the address in the CMS. */
const PLACES = `
  SELECT 'section' AS type, s.id, p.title || ', ' || s.key AS title, '/pages/' || p.id || '/sections/' || s.key AS path
    FROM page_sections s JOIN pages p ON p.id = s.page_id
  UNION ALL SELECT 'tour', id, title, '/tours/' || id FROM tours`;
/** Every column that can hold a picture or a file. "Replace everywhere" goes through these. */
const HOLDERS: [table: string, column: string, kind: 'jsonb' | 'text'][] = [
  ['page_sections', 'image', 'jsonb'],
  ['page_sections', 'video', 'jsonb'],
  ['page_sections', 'metadata', 'jsonb'],
  ['page_sections', 'description', 'text'],
  ['page_section_items', 'image', 'jsonb'],
  ['page_section_items', 'metadata', 'jsonb'],
  ['page_section_items', 'description', 'text'],
  ['tours', 'image', 'jsonb'],
];

export type LibraryQuery = { page: number; limit: number; search?: string; kind?: 'image' | 'pdf' | 'video'; unused?: boolean };
/** GET /uploads: newest first, with the number of places. One query for the rows and one for the total. */
export async function listUploads(db: EntityManager, { page, limit, search, kind, unused }: LibraryQuery) {
  const where = `WHERE ($1::text IS NULL OR u.name ILIKE $1 OR u.alt ILIKE $1) AND ($2::text IS NULL OR u.kind = $2)
    AND (NOT $3 OR NOT EXISTS (SELECT 1 FROM upload_usages x WHERE x.upload_id = u.id))`;
  const values = [search ? `%${search.replace(/[\\%_]/g, '\\$&')}%` : null, kind ?? null, unused ?? false];
  const data = await db.query(
    `SELECT u.id, u.kind, u.url AS src, u.thumb_url AS thumb, u.width, u.height, u.size, u.name, u.alt, u.created_at AS "createdAt",
      (SELECT count(*)::int FROM upload_usages x WHERE x.upload_id = u.id) AS uses
    FROM uploads u ${where} ORDER BY u.created_at DESC, u.id LIMIT $4 OFFSET $5`,
    [...values, limit, (page - 1) * limit],
  );
  const [{ total }] = await db.query(`SELECT count(*)::int AS total FROM uploads u ${where}`, values);
  return { data, meta: { page, limit, total, totalPages: Math.ceil(total / limit) } };
}

/** GET /uploads/:id/uses */
export const placesOf = (db: EntityManager, id: string): Promise<{ title: string; path: string }[]> =>
  db.query(
    `SELECT p.title, p.path FROM upload_usages x JOIN (${PLACES}) p ON p.type = x.entity_type AND p.id = x.entity_id
    WHERE x.upload_id = $1 ORDER BY p.title`,
    [id],
  );

/** DELETE /uploads/:id. Answers with the row: the caller deletes the files after the commit, and the original when nobody else shares it. */
export async function deleteUpload(db: EntityManager, id: string) {
  const [upload] = await db.query('SELECT id FROM uploads WHERE id = $1 FOR UPDATE', [id]); // a save that uses it waits, or came first
  if (!upload) throw new NotFoundException('This picture does not exist any more.');
  const [{ uses }] = await db.query('SELECT count(*)::int AS uses FROM upload_usages WHERE upload_id = $1', [id]);
  if (uses > 0)
    throw new ConflictException(`Used in ${uses} ${uses === 1 ? 'place' : 'places'}. Take it out there first, or replace it everywhere.`);
  const [[gone]] = await db.query(
    `DELETE FROM uploads u WHERE id = $1 RETURNING url, thumb_url,
      CASE WHEN NOT EXISTS (SELECT 1 FROM uploads o WHERE o.original_key = u.original_key AND o.id <> u.id) THEN original_key END AS original_key`,
    [id],
  );
  return gone as { url: string; thumb_url: string | null; original_key: string | null };
}

/** POST /uploads/:id/replace { by }: swaps it in all places at once. The texts and the look of each place stay. Clear the tag `all` after it. */
export function replaceEverywhere(source: DataSource, id: string, by: string) {
  return source.transaction(async (db) => {
    const found = await db.query('SELECT id, url, kind FROM uploads WHERE id = ANY($1) ORDER BY id FOR UPDATE', [[id, by]]);
    const [old, next] = [id, by].map((x) => found.find((f: { id: string }) => f.id === x));
    if (!old || !next) throw new NotFoundException('One of the two files does not exist any more.');
    if (old.kind !== next.kind || id === by) throw new ConflictException('Choose another file of the same kind.');
    for (const [table, column, kind] of HOLDERS) {
      // The id and the address are random and unique, so they can be swapped as text, however deep they sit.
      await db.query(
        `UPDATE ${table} SET ${column} = replace(replace(${column}::text, $1, $2), $3, $4)::${kind}, updated_at = greatest(now(), updated_at + interval '1 ms')
        WHERE ${column}::text LIKE '%' || $1 || '%' OR ${column}::text LIKE '%' || $3 || '%'`,
        [id, by, old.url, next.url],
      );
    }
    // Somebody may have a section open whose items changed: its version must change too, or their save brings the old picture back.
    await db.query(
      `UPDATE page_sections s SET updated_at = greatest(now(), updated_at + interval '1 ms') FROM upload_usages x
      WHERE x.upload_id = $1 AND x.entity_type = 'section' AND x.entity_id = s.id`,
      [id],
    );
    await db.query(
      `INSERT INTO upload_usages SELECT $2, entity_type, entity_id FROM upload_usages WHERE upload_id = $1 ON CONFLICT DO NOTHING`,
      [id, by],
    );
    const [, places] = await db.query('DELETE FROM upload_usages WHERE upload_id = $1', [id]);
    return places as number; // "Replaced in 4 places"
  });
}

/** The daily job. A picture rests for 7 days after its last use, so a form that is still open, or an undo, does not lose it.
 * Answers with the files that may go. Delete them after the commit. */
export async function dropUnused(db: EntityManager): Promise<{ urls: string[]; originals: string[] }> {
  const used = 'EXISTS (SELECT 1 FROM upload_usages x WHERE x.upload_id = u.id)';
  await db.query(`UPDATE uploads u SET unused_since = NULL WHERE unused_since IS NOT NULL AND ${used}`);
  await db.query(`UPDATE uploads u SET unused_since = now() WHERE unused_since IS NULL AND NOT ${used}`);
  const [gone] = await db.query(
    `DELETE FROM uploads u WHERE id IN (SELECT id FROM uploads WHERE unused_since < now() - interval '7 days' ORDER BY id LIMIT 500 FOR UPDATE SKIP LOCKED)
      AND NOT ${used} RETURNING url, thumb_url, original_key`,
  );
  const keys = [...new Set(gone.map((g: { original_key: string | null }) => g.original_key).filter(Boolean))] as string[];
  const kept = await db.query('SELECT DISTINCT original_key AS key FROM uploads WHERE original_key = ANY($1)', [keys]); // shared with a later edit
  return {
    urls: gone.flatMap((g: { url: string; thumb_url: string | null }) => [g.url, g.thumb_url].filter(Boolean)),
    originals: keys.filter((key) => !kept.some((k: { key: string }) => k.key === key)),
  };
}
```

### 16.12 `navigation.ts`

The site gets finished names and addresses, without hidden pages.

```ts
import { BadRequestException, ConflictException } from '@nestjs/common';
import type { DataSource, EntityManager } from 'typeorm';
import { menuSchema, type Menu } from './content/menu';
import { resolveLinks } from './public-page';
import { fieldErrors } from './sections.controller';

/** GET /navigation, for staff. `updatedAt` protects the whole menu, because it is one row. */
export async function readMenu(db: EntityManager) {
  const [row] = await db.query('SELECT navbar, footer, updated_at FROM navigation');
  return { navbar: row.navbar, footer: row.footer, updatedAt: row.updated_at.toISOString() } as Menu & { updatedAt: string };
}

/** PUT /navigation { navbar, footer, updatedAt }. Clear the tag `site` after it. */
export async function saveMenu(source: DataSource, { updatedAt, ...body }: { updatedAt: string; navbar: unknown; footer: unknown }) {
  const checked = menuSchema.safeParse(body);
  if (!checked.success) throw new BadRequestException({ message: 'Some entries are not right', errors: fieldErrors(checked.error) });
  const [rows] = await source.query(
    `UPDATE navigation SET navbar = $1, footer = $2, updated_at = greatest(now(), updated_at + interval '1 ms') WHERE updated_at = $3 RETURNING id`,
    [JSON.stringify(checked.data.navbar), JSON.stringify(checked.data.footer), updatedAt],
  );
  if (rows.length === 0) throw new ConflictException('Somebody else changed the menu.');
  return readMenu(source.manager);
}

type Shown = { id: string; label: string; href: string | null; children: Shown[] };
/** The menus in GET /site/public. An entry goes when it is hidden, or when its page is. Without a label it takes the title of its page. */
export async function publicMenu(db: EntityManager) {
  const { navbar, footer } = await readMenu(db);
  const all = [...navbar, ...footer];
  const ids = [...all, ...all.flatMap((e) => e.children)].flatMap(({ fields: { link } }) => (link && link.type !== 'url' ? [link.id] : []));
  const titles = new Map((await db.query(TITLES, [ids])).map((r: { id: string; title: string }) => [r.id, r.title]));
  const entries = async (list: Menu['navbar']): Promise<Shown[]> =>
    (await resolveLinks(db, list)).flatMap((entry, i) => {
      const { label, link } = list[i].fields;
      const href = (entry.fields.link as { href?: string } | null)?.href ?? null;
      const children = entry.children.flatMap((child, n): Shown[] => {
        const own = list[i].children[n].fields;
        const to = (child.fields.link as { href?: string } | null)?.href;
        return child.isActive && to ? [{ id: child.id, label: own.label || titleOf(own.link), href: to, children: [] }] : [];
      });
      if (!entry.isActive || (!href && children.length === 0)) return []; // a dropdown without any entry goes too
      return [{ id: entry.id, label: label || titleOf(link), href, children }];
    });
  const titleOf = (link: Menu['navbar'][number]['fields']['link']) =>
    link && link.type !== 'url' ? String(titles.get(link.id) ?? '') : '';
  return { navbar: await entries(navbar), footer: await entries(footer) };
}
const TITLES = `SELECT id, title FROM pages WHERE id = ANY($1) UNION ALL SELECT id, title FROM tours WHERE id = ANY($1)`;
```

### 16.13 `inbox.ts`

Set `ZONE` to the time zone of the business, or "today" ends at the wrong hour.

```ts
import { ConflictException, NotFoundException } from '@nestjs/common';
import type { EntityManager } from 'typeorm';
import { cleanText } from './clean-html';

const ZONE = 'Europe/London'; // of the site. "From 3 March" means midnight there, not in UTC

export type InboxQuery = {
  limit: number;
  page: number;
  search?: string;
  status?: 'open' | 'new' | 'read' | 'done';
  from?: string;
  to?: string;
};
const WHERE = `WHERE ($1::text IS NULL OR m.name ILIKE $1 OR m.email ILIKE $1 OR m.subject ILIKE $1)
  AND ($2::text IS NULL OR m.status = $2 OR ($2 = 'open' AND m.status <> 'done'))
  AND ($3::date IS NULL OR m.created_at >= $3::date::timestamp AT TIME ZONE '${ZONE}') AND ($4::date IS NULL OR m.created_at < ($4::date + 1)::timestamp AT TIME ZONE '${ZONE}')`; // the last day counts
const values = (q: Omit<InboxQuery, 'page' | 'limit'>) => [
  q.search ? `%${q.search.replace(/[\\%_]/g, '\\$&')}%` : null,
  q.status ?? null,
  q.from ?? null,
  q.to ?? null,
];

/** GET /messages */
export async function listMessages(db: EntityManager, query: InboxQuery) {
  const data = await db.query(
    `SELECT m.id, m.name, m.subject, m.source, m.status, m.created_at AS "createdAt", s.name AS "handledBy", m.handled_at AS "handledAt"
    FROM messages m LEFT JOIN staff_users s ON s.id = m.handled_by ${WHERE} ORDER BY m.created_at DESC, m.id DESC LIMIT $5 OFFSET $6`,
    [...values(query), query.limit, (query.page - 1) * query.limit],
  );
  const [{ total }] = await db.query(`SELECT count(*)::int AS total FROM messages m ${WHERE}`, values(query));
  return { data, meta: { page: query.page, limit: query.limit, total, totalPages: Math.ceil(total / query.limit) } };
}

/** GET /messages/:id + the filters of the list, so that Previous and Next stay inside what was filtered. */
export async function readMessage(db: EntityManager, id: string, query: Omit<InboxQuery, 'page' | 'limit'> = {}) {
  const [row] = await db.query(
    `SELECT m.*, s.name AS handled_name,
      (SELECT m2.id FROM messages m2 ${WHERE.replaceAll('m.', 'm2.')} AND (m2.created_at, m2.id) > (m.created_at, m.id) ORDER BY m2.created_at, m2.id LIMIT 1) AS newer,
      (SELECT m2.id FROM messages m2 ${WHERE.replaceAll('m.', 'm2.')} AND (m2.created_at, m2.id) < (m.created_at, m.id) ORDER BY m2.created_at DESC, m2.id DESC LIMIT 1) AS older
    FROM messages m LEFT JOIN staff_users s ON s.id = m.handled_by WHERE m.id = $5`,
    [...values(query), id],
  );
  if (!row) throw new NotFoundException('This message does not exist any more.');
  const { handled_name, handled_at, handled_by, created_at, updated_at, ...rest } = row;
  return { ...rest, handledBy: handled_name, handledAt: handled_at, createdAt: created_at, updatedAt: updated_at };
}

/** POST /messages/:id/opened. Only a new one changes: looking at it again never takes back a "done". */
export const opened = (db: EntityManager, id: string) =>
  db.query(`UPDATE messages SET status = 'read', updated_at = now() WHERE id = $1 AND status = 'new'`, [id]);

/** PATCH /messages/:id/status { status }: what a person decides. The row says who and when. */
export async function setStatus(db: EntityManager, id: string, status: 'read' | 'done', staffId: string) {
  await db.query(
    `UPDATE messages SET status = $2::text, updated_at = now(),
      handled_by = CASE WHEN $2 = 'done' THEN $3::uuid END, handled_at = CASE WHEN $2 = 'done' THEN now() END
    WHERE id = $1 AND status <> $2`,
    [id, status, staffId],
  );
}

/** PATCH /messages/:id/note { note, was }: `was` is the note that the form opened with. Somebody else's words are never overwritten unseen. */
export async function saveNote(db: EntityManager, id: string, note: string, was: string) {
  const [rows] = await db.query('UPDATE messages SET note = $2, updated_at = now() WHERE id = $1 AND note = $3 RETURNING id', [
    id,
    cleanText(note),
    was,
  ]);
  if (rows.length === 0) throw new ConflictException('Somebody else changed the note.');
}

/** GET /dashboard/unread, asked each minute by every open tab. Uses only the small index of the new ones. */
export async function unread(db: EntityManager) {
  const items = await db.query(
    `SELECT id, name, subject, created_at AS "createdAt" FROM messages WHERE status = 'new' ORDER BY created_at DESC LIMIT 15`,
  );
  const [{ count }] = await db.query(`SELECT count(*)::int AS count FROM messages WHERE status = 'new'`);
  return { counts: { messages: count as number }, items };
}
```

### 16.14 `staff.ts`

`owner` is the highest role: the guard of `security.md`, "The guard", lets it in wherever an admin may enter. Sessions and links by email are there too.

```ts
import { ConflictException, ForbiddenException, NotFoundException } from '@nestjs/common';
import type { DataSource, EntityManager } from 'typeorm';
import type { Role } from './access'; // the one list of roles, ROLE_VALUES, is there

type Me = { id: string; role: Role };

const log = (db: EntityManager, me: Me, action: string, id: string, fields: string[] = []) =>
  db.query(`INSERT INTO audit_logs (staff_id, action, entity_type, entity_id, changed_fields) VALUES ($1, $2, 'staff', $3, $4)`, [
    me.id,
    action,
    id,
    fields,
  ]);
/** Everybody who changes an owner waits here. Without it, the last two owners could switch each other off in the same second. */
const lockOwners = (db: EntityManager) => db.query(`SELECT id FROM staff_users WHERE role = 'owner' ORDER BY id FOR UPDATE`);

/** PATCH /staff/:id { role } or { isActive }. The guard has checked "is an owner". What is left are the rules between people. */
export async function changeStaff(source: DataSource, me: Me, id: string, change: { role?: Role; isActive?: boolean }) {
  if (id === me.id) throw new ForbiddenException('You cannot change your own role or switch yourself off. Ask another owner.');
  return source.transaction(async (db) => {
    await lockOwners(db);
    const [self] = await db.query(`SELECT 1 FROM staff_users WHERE id = $1 AND role = 'owner' AND is_active`, [me.id]); // still an owner, after the wait
    if (!self) throw new ForbiddenException('Your role does not allow this. Ask an owner.');
    const [rows] = await db.query(
      `UPDATE staff_users SET role = coalesce($2, role), is_active = coalesce($3, is_active) WHERE id = $1 RETURNING id, name, email, role, is_active AS "isActive"`,
      [id, change.role ?? null, change.isActive ?? null],
    );
    if (rows.length === 0) throw new NotFoundException('This person does not exist any more.');
    const [{ owners }] = await db.query(
      `SELECT count(*)::int AS owners FROM staff_users WHERE role = 'owner' AND is_active AND password_hash IS NOT NULL`,
    );
    if (owners === 0) throw new ConflictException('There must be one owner at least.'); // rolls all of it back
    await db.query('DELETE FROM staff_sessions WHERE user_id = $1', [id]); // the new role counts from the next click
    if (change.isActive === false) await db.query('DELETE FROM email_tokens WHERE user_id = $1', [id]); // an open link must not let them in again
    await log(db, me, 'update', id, Object.keys(change));
    return rows[0];
  });
}

/** POST /staff { email, role }. The caller makes the link after it: `EmailTokens.create(id, 'invite')` of security.md, and the mail. */
export async function invite(db: EntityManager, me: Me, email: string, role: Role) {
  const [row] = await db.query(
    `INSERT INTO staff_users (email, role) VALUES ($1, $2) ON CONFLICT (email) DO NOTHING RETURNING id, email, role`,
    [email.trim().toLowerCase(), role],
  );
  if (!row)
    throw new ConflictException({
      message: 'Somebody with this email is already here.',
      errors: [{ field: 'email', message: 'Somebody with this email is already here.' }],
    });
  await log(db, me, 'invite', row.id);
  return row as { id: string; email: string; role: Role };
}

/** DELETE /staff/:id: withdraws an invite. Somebody who has worked here is switched off, and keeps the name on what they wrote. */
export async function withdraw(db: EntityManager, me: Me, id: string) {
  const [rows] = await db.query('DELETE FROM staff_users WHERE id = $1 AND password_hash IS NULL RETURNING id', [id]);
  if (rows.length === 0) throw new ConflictException('This person has used the invite. Switch the account off instead.');
  await log(db, me, 'withdraw', id);
}

/** GET /staff. Few rows, but the same answer as every list, so that the same screen draws it. */
export async function listStaff(db: EntityManager, { page, limit, search }: { page: number; limit: number; search?: string }) {
  const where = `WHERE ($1::text IS NULL OR name ILIKE $1 OR email ILIKE $1)`;
  const like = search ? `%${search.replace(/[\\%_]/g, '\\$&')}%` : null;
  const data = await db.query(
    `SELECT id, name, email, role, last_login_at AS "lastLoginAt",
      CASE WHEN NOT is_active THEN 'off' WHEN password_hash IS NULL THEN 'invited' ELSE 'active' END AS state
    FROM staff_users ${where} ORDER BY lower(name), email LIMIT $2 OFFSET $3`,
    [like, limit, (page - 1) * limit],
  );
  const [{ total }] = await db.query(`SELECT count(*)::int AS total FROM staff_users ${where}`, [like]);
  return { data, meta: { page, limit, total, totalPages: Math.ceil(total / limit) } };
}
```

## 17. How the website reads it

The read file with its cache, a page with its metadata, and errors: `frontend.md`, "Next.js App Router". For CMS content:

- **One read file**, `lib/cms.ts`, with a typed function per public route and its cache tags. No component calls the API by itself.
- **One mapper per page** turns CMS rows into the props of the design. Components never see a raw row.
- **Missing and broken are different.** A 404 gives "not found". A timeout or a 500 must **throw**, so that an outage is never cached as an
  empty page or a 404, and a page that is refreshed by time keeps its last good version. Right after a save there is no last version (5.5).
- **A hidden or unknown page must really answer 404.** `notFound()` inside a streamed page answers 200 with `noindex`. The slug check in
  `proxy.ts` gives the true status: `frontend.md`, "A real 404". The same place sends the redirects of 3.3.
- **Redirects:** the site reads the whole list with the tag `redirects`, looks up the clean path, and answers before the page is drawn. When
  the API is down it uses the last list it had. A page that exists is never redirected.
- **Sections are found by key** and drawn in the design's order. Unknown keys are ignored.
- **Empty means not drawn:** a section without content, a button without text or link, a picture without file. No sample text and no phone
  numbers in the code.
- **Slugs can change:** find a fixed page by its template, build links from the data.
- **Navbar and footer** are drawn on the server, so search engines see the links. A long menu name is cut with "…" and does not break the bar.
- **Sitemap, menus and routes** read the same list of active pages. It includes every list with its own pages, and leaves out hidden,
  noindex and redirected ones.
- **Rich text** goes through `cleanHtml` (16.3) once more, then `dangerouslySetInnerHTML`. Plain text never does.
- **A video** is a picture with a play button. The player loads after the click, so there are no cookies and no slow page before it. Allow
  `https://www.youtube-nocookie.com` and `https://player.vimeo.com` in `frame-src`:

```tsx
// components/video.tsx
'use client';
import { useState } from 'react';

type VideoLink = { provider: 'youtube' | 'vimeo'; id: string; key?: string }; // import it from content/registry
const player = ({ provider, id, key }: VideoLink) =>
  provider === 'youtube'
    ? `https://www.youtube-nocookie.com/embed/${id}?autoplay=1&rel=0`
    : `https://player.vimeo.com/video/${id}?autoplay=1&dnt=1${key ? `&h=${key}` : ''}`;

/** A picture and a play button. Nothing is asked from YouTube or Vimeo before the click: no cookies, and no slow page. */
export function Video({ video, title, picture }: { video: VideoLink; title: string; picture?: string }) {
  const [playing, setPlaying] = useState(false);
  return (
    <div className="relative aspect-video overflow-hidden rounded-lg bg-neutral-900">
      {playing ? (
        <iframe
          src={player(video)}
          title={title}
          allow="autoplay; encrypted-media; fullscreen; picture-in-picture"
          referrerPolicy="strict-origin-when-cross-origin"
          className="absolute inset-0 size-full border-0"
        />
      ) : (
        <button type="button" onClick={() => setPlaying(true)} aria-label={`Play video: ${title}`} className="absolute inset-0 size-full">
          {picture && <img src={picture} alt="" loading="lazy" className="size-full object-cover" />}
          <span aria-hidden className="absolute inset-0 grid place-items-center text-5xl text-white">
            ▶
          </span>
        </button>
      )}
    </div>
  );
}
```

- The server of the site sends an internal token, so that the rate limit does not treat all visitors as one.

## 18. Adding something, end to end

### 18.1 A list

Example: Testimonials.

1. **Fields** from 7.3, cut down to what the design shows.
2. **API:** table sheet, migration, DTOs, the standard routes, bulk and order if needed, the row of 8.2, Swagger, tests (`backend.md`).
3. **Links:** its type in `LINK_TYPES` and `PLACES`, if records have a page. Its card in `CARDS`, if sections can choose them.
4. **SEO:** a new `seo_type`, only if each record has its own page.
5. **CMS:** the config of 15.14, two routes, a menu entry, the permission.
6. **Site:** read function with its tag, mapper, component, page, metadata, sitemap. The tag in the table of 5.6.
7. **Prove it:** create one, see it on the site, edit it, hide it, delete it, restore it, and look at the site each time. Then with 0 and
   200 records.

### 18.2 A section or a field

1. The line or the `SectionDef` in the registry (4.1), with the limits of the design.
2. The site draws it, and leaves it out when it is empty.
3. The round-trip test runs by itself. A picture with a new shape gets its preset (14.3).
4. Fill it in the CMS, look at the site at 390 and 1440 px, empty it again, look again.

## 19. When the owner says yes

### 19.1 Version history

`content_versions(id, entity_type, entity_id, data jsonb, schema_version, created_by, created_at)`. Each save stores the
full record with its items, the last 50 stay. The screen lists who and when, shows what changed, and "Restore" loads it as a new save.
Best value of all: it is small and gives staff courage.

### 19.2 Live preview

An iframe beside the form shows the site's own `/preview` page, and the form sends its draft with `postMessage` after 400 ms.
- The site draws it with the **same mapper and components** as the real page, so the two cannot differ.
- Both sides check `event.origin` and the source window, and send to an exact origin.
- Only `/preview` allows the CMS in `frame-ancestors`. All other pages forbid framing. It is `noindex`, and links and forms do nothing in it.
- Desktop, tablet and phone widths, scaled to fit. If the site does not answer in 8 seconds it says so, and saving still works.
- To show a hidden page to somebody else: Next.js Draft Mode behind a signed link that expires.

### 19.3 Drafts and publishing later

`draft jsonb`, `published_at`, `publish_at`, `unpublish_at` on the record.
- Typing saves the draft after about a second. "Publish" checks everything, copies the draft to the live columns and clears it, in one
  transaction. Mistakes stop a publish, not a draft.
- A job each minute publishes what is due with `FOR UPDATE SKIP LOCKED`, and then updates the site.
- The public queries never select `draft`.

### 19.4 Quick search

Cmd+K finds pages, records, settings and screens by name. Postgres `pg_trgm` is enough.

### 19.5 Two languages

A table per type: `page_translations(page_id, locale, slug, title, …, is_active)`, unique per `(page_id, locale)` and
`(locale, slug)`. Language tabs in the form, a "Missing" badge, and `hreflang` only for what is published. No silent fallback to the other
language.

### 19.6 Second login step

An authenticator app (TOTP) for owners and admins, with recovery codes that work once. Or passkeys. An owner can change everybody and
everything, so advise it for them from the first day. How: `security.md`, "The second step (2FA)".

## 20. Test by hand in the browser

An agent does these itself, with a real browser against the local API and site, before it says done. Tests in code do not replace them. Note
for each: seen, or what went wrong.

| # | Do | Must happen |
|---|---|---|
| 1 | Change the title and photo of Home, look at the site | There at once, right crop, sharp |
| 2 | Hide a section, an item, a page | Gone from the page, menu and sitemap. The address of the page answers 404 (`curl -I`) |
| 3 | Empty an optional text and save. Reload | Still empty, and the site draws no gap |
| 4 | Press Save with an empty title in another tab of the form | That tab opens, the field has the focus, the tab shows 1 |
| 5 | Type, then press Back, a menu entry, reload | It asks. Cancel keeps the text. After Save it does not ask |
| 6 | Type, change the text back | "Unsaved changes" goes away |
| 7 | Open one record in two windows, save both | The second sees who and when. "Load theirs" and "Keep mine" both work |
| 8 | Delete the session cookie, press Save | The login opens over the form, the text stays, Save works after it |
| 9 | Stop the API, press Save. Start it, press Save | A plain message, nothing lost, then saved |
| 10 | Slow network: type while it saves, click Save twice | One request, the new words stay |
| 11 | Move an item with the keyboard from place 5 to 1, save, reload | The order holds, the focus stayed on the arrow |
| 12 | List: go to page 3, filter, search, sort, open a record, go back | Page 1 after the filter. The same list after going back |
| 13 | List: delete the only row of the last page | The page before it, not an empty table |
| 14 | List with 100 rows: open the network tab | One request for the rows. No request per row, no picture above 20 KB |
| 15 | Search for `50%`, for `'`, for नेपाल | Right rows, no error |
| 16 | Refuse a switch (as a role that may not) | It goes back and says why |
| 17 | Change a slug, open the old address with `?a=1` | The new address, 301, with `?a=1`. Change it back: no circle |
| 18 | Delete and restore a record whose slug was used again | Comes back hidden, at the end, with `-2`, and the message names the new address |
| 19 | Paste a page from Word into the rich text, save, reload | Headings, lists and table are there, no colours or fonts |
| 20 | Give a button `javascript:alert(1)` in the form, and by `curl` | Refused by both |
| 21 | Upload a phone photo, a logo without ground, an SVG, a 30 MB file, a PDF renamed to `.jpg` | Upright. Still without ground. The other three refused with a reason |
| 22 | Edit a saved picture three times, then "Back to original" | Sharp each time, and the first photo again |
| 23 | Send each form of the site | In the inbox, the bell counts, source right, email in the local mail catcher |
| 24 | Log in as each role, try the address of a forbidden screen and its route by `curl` | "Your role does not allow this", and 403 |
| 25 | Log out, log in as another person | No data of the first one, not even for a moment |
| 26 | Every screen: 390 px, dark, keyboard only, console open | No sideways scroll of the page, visible focus, no errors |
| 27 | Every list with 0, 1 and 200 records, and long names | Nothing breaks on CMS or site |
| 28 | Rich text: add a picture without alt text, then with it, then type on | Refused, then added, and the words stand behind the picture |
| 29 | Library: delete a used picture, then "Replace everywhere" | Refused with the places. Then the new one is on the site in all of them |
| 30 | Upload a PDF renamed from `.exe`, a 60 MB video, and press Cancel in a third | Reason, reason, and nothing is left in `tmp` |
| 31 | Two windows sort the same list, a third adds a row | No row twice, none lost |
| 32 | Stop the site, save, start the site | "Saved", and the new text within a minute |
| 33 | Change a shared component | Every screen that uses it was opened again |

## 21. Mistakes that have happened

| Mistake | Instead |
|---|---|
| A setting, SEO field or tracking id that the site never reads | Rule 2: both ends. Test each field once from CMS to page |
| An outage cached as "page not found" | Throw on failure (section 17) |
| `hero-banner` in one place and `hero_banner` in another | One shared key |
| Saving a section wipes its items or picture | Missing means unchanged, and the test of 4.3 |
| The section is saved, its items fail, and the page is half new | One transaction (16.4) |
| Save jumps back to the list | Stay on the screen |
| "Show" switch, count or badge that says 0 because the request failed | Say that it could not load |
| The site has a default (40 % opacity), and the CMS shows 100 % | Store every value |
| Phone photos on their side, a cut-out logo on black | `autoOrient()`, and never JPEG (14) |
| A table of 80 px pictures that loads 50 originals | Thumbnails |
| A form of 1,500 lines, and one copy of the list screen per module | Shared list, form shell and fields |
| The page number copied into state once, so paging does nothing | The address is the only source |
| Region names looked up from a list of the first 100 | The name comes with the row |
| Dozens of fields for words of the interface ("Label: departs") | Static code (7.1) |
| Limits only in the form, so the API stores anything | One registry, checked in both |
| A lower limit makes old texts vanish from the form | Reading checks the kind, not the limit |
| `useFieldArray` writes its own `id` over the stored one, and every save makes new rows | `keyName: 'key'` |
| Enter in the zoom box of the picture editor saves the form behind it | A portal outside the form |
| A query through the pool inside a transaction hangs for ever | Pass the transaction's manager |
| The page scrolls sideways on a phone because of one table | `grid-cols-1` on the grids around it |
| Renamed slug, then back again: a circle of redirects | The page wins, its redirect is deleted |
| Old public answers kept by a proxy right after a save | `no-cache` for public routes |
| Env address contains `/api/v1`, and the code adds it again | Origin only |
| Captcha switched on in the API before the site sends a token | Both in one release |
| Upload limit of the web server smaller than the app's | Set both |
| Tests kept out of git, so nobody has them | Commit them |
| Sorting takes a lock, but creating and deleting do not: gaps and double places | One lock for all that changes places (16.7) |
| A list that was open for an hour still names a deleted row, and two rows get one place | Count again among the rows that exist |
| The API sends `null` for an empty text and refuses `null` on save | One kind of empty in and out (5.4) |
| A picture inside a text is not counted, so the library deletes it | Texts are read for `/uploads/` too |
| The picture stays selected after it was added, and the next letter deletes it | The cursor goes behind it |
| Two owners switch each other off at once, and nobody is left | Lock all owners, then count |
| "Übersicht.pdf" arrives as "Ãœbersicht" | `defParamCharset: 'utf8'` in multer |
| The tests ran on a small copy of the database, and locks were never tried | Order, bookings and roles are tested on real PostgreSQL, many at once |

## 22. Done means

- [ ] Somebody who has never seen this CMS changes the home photo, a button and a page title without help
- [ ] The Sections tab reads like the page itself, top to bottom
- [ ] Every text, picture and button of the design can be edited, nothing else can, and **each one was seen changing on the site**
- [ ] A save shows on the site at once. Hiding something removes it from the page, the menus and the sitemap
- [ ] The round-trip test covers every section of every template and is green
- [ ] Every list makes one request for its rows and a fixed number of queries, tested with 1 and 50 rows
- [ ] Page, search, sort and filters are in the address, and Back works
- [ ] Open a saved picture again: crop and sliders are where they were. "Back to original" works after three edits
- [ ] A phone photo stands upright, a logo keeps its transparency, and preview, file and website look the same
- [ ] An SVG with a script, a renamed `.exe` and a 100-megapixel photo are refused. A used picture cannot be deleted
- [ ] Tried in two windows: the second save gets "Changed by …", and nothing typed is lost
- [ ] Tried with an expired login: log in over the form, press Save, and it is saved
- [ ] A mistake in a hidden tab opens that tab
- [ ] Every form ends in an inbox with the right count and the source of the visitor
- [ ] An editor cannot use an admin route. One test tries every route as nobody, as each role and as a disabled account
- [ ] API stopped: pages that were not just saved keep their last version, and the CMS says what is wrong
- [ ] Every screen has loading, empty, no-match and error states, works at 390 px, with the keyboard, in light and dark
- [ ] All rows of section 20 were done, and what was not tried is named in the report
