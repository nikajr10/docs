---
type: standard
priority: 1
read_when: Anything about the CMS or admin panel, content that staff edit and the website shows, uploads or an image editor.
---

# CMS: the complete guide

The pattern for every project: a NestJS API, a React + Vite CMS with shadcn/ui, and a Next.js site. It comes from CMSs that run today, with
their weak points fixed. Tables, payloads and Swagger follow `backend.md`. SEO fields follow `seo.md`.

**How to read it:** sections 1 to 13 and 15 before you build a CMS, and 14 when you build its pictures. For one change, section 1 and the section it
touches.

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
   stays out: layout pickers, colours, fonts, button styles, "open in new tab", counts, error texts. Ask before adding a setting.
2. **Both ends or neither.** No field that the site ignores, and no form whose messages nobody can read.
3. **The CMS reads like the website.** Same words, same order, top to bottom.
4. **Nobody loses work.** Not by leaving, not by a colleague, not by an expired login (section 9).
5. **Nothing technical on screen.** No key, enum, id, JSON or "metadata".

## 2. What to build

| Always, in every CMS | Offer to the owner, best first | Leave out unless asked |
|---|---|---|
| Pages, sections and SEO in tabs (7) | Version history with restore (10.1) | Page builder, free section order |
| Image editor and library (14) | Live preview while typing (10.2) | Colour and font settings |
| Menu and footer editor (8.1) | Drafts and publishing at a set time (10.3) | Several people typing at once |
| Inbox with bell and counts (8.3) | Quick search with Cmd+K (10.4) | Custom workflow engines |
| Dashboard: what needs action (8.5) | Two languages (10.5) | Permission builder |
| Popup and announcement (8.2) | Login with a second step (10.6) | Single sign-on |
| Link picker, link warnings (6.3) | AI cut-out for photos | |
| Staff accounts, roles, activity log (8.6) | | |
| Unsaved, conflict and login guards (9) | | |
| Content check (8.5) and instant update (5.4) | | |

Put the middle column in your brief, one line each with its cost, and build only what the owner picks. Two languages must be decided
**before the first table**.

**Order of work**

1. Walk through the design. Name every section and list what is content in it.
2. Registry, tables, uploads, staff login.
3. CMS frame, then Pages with its tabs, the generic section form and the image editor.
4. The site reads it: sections, menus, SEO, sitemap, redirects, instant update.
5. Lists, one at a time, end to end (section 12). Then forms with their inboxes.
6. Dashboard, popup, staff, activity log, content check.

Never finish the CMS on sample data and connect it later. A piece is done when a change in the CMS shows on the site.

## 3. The tables

| Table | One row is | Main columns |
|---|---|---|
| `pages` | A page of the website | title, slug, template, is_active, display_order |
| `page_sections` | One section of one page | page_id, key, title, subtitle, description, image (jsonb), video, cta_name, cta_link, metadata (jsonb), is_active |
| `page_section_items` | A repeated row: a card, a step, a number | section_id, role, title, subtitle, description, image, link, metadata, is_active, display_order |
| `navigation` | The menus. One row | navbar, footer, legal (jsonb trees) |
| `site_settings` | The whole site. One row | names, logos, favicon, share picture, contact, social links, tracking ids |
| `seo` | SEO of one page or record | related_id, seo_type, fields of `seo.md` |
| `redirects` | An old address | from_path, to_path, type |
| `notices` | A popup or announcement | title, slides (jsonb), place, starts_at, ends_at, is_active |
| `uploads`, `upload_usages` | A picture or file, and where it is used | Sections 14.5 and 14.6 |
| One table per list | A post, a person, a product | Real columns, not jsonb |
| One table per form | A visitor's message | fields, status, is_viewed, source, handled_by, handled_at, note |
| `staff_users`, `staff_sessions` | Who logs in | email, password_hash, role, is_active |
| `audit_logs` | One change by one person | staff_id, action, entity_type, entity_id, changed_fields, created_at |

- `(page_id, key)` is unique among rows that are not deleted. Keys are lowercase with underscores: `final_cta`.
- `metadata` holds the few extra fields one section needs. Whatever you filter or sort by gets a real column.
- One list of items can hold several kinds, told apart by `role`: `photo`, `badge`.
- Content used on several pages is a list of its own (testimonials, FAQs), and never copied into each section.
- "Exactly one row" is a constraint in the database, not a habit in the code.
- Content is soft-deleted, with a Restore screen.

## 4. The registry

One typed file describes every section. It draws the CMS form, checks the save in the CMS **and** in the API, and names the fields for the
site. It lives in one package that all three import, built so that each can load it (ESM and CommonJS if the API needs it). Copies drift:
if a copy cannot be avoided, a test compares them.

```ts
type Field = {
  name: string; label: string;
  type: 'text' | 'textarea' | 'richtext' | 'number' | 'date' | 'select' | 'image' | 'video' | 'pdf' | 'icon' | 'link' | 'records' | 'switch';
  required?: boolean; maxLength?: number; placeholder?: string; hint?: string;
  options?: string[];                 // select: only what the design supports
  preset?: ImagePreset;               // image: its shape
  from?: string;                      // records: which list to pick from
  showIf?: { field: string; is: unknown }; // checked in the CMS and in the API
};
type SectionDef = {
  key: string;                        // 'hero'
  label: string;                      // 'Hero'
  description?: string;               // one line, only if the label is not enough
  fields: Field[];                    // in the order of the design, top to bottom
  items?: { role: string; label: string; addLabel: string; min?: number; max?: number; fields: Field[] }[];
  source?: { label: string; path: string }; // 'These cards come from Tours', with a link
};
export const TEMPLATE_SECTIONS: Record<Template, SectionDef[]> = {
  home: [HERO, STATS, SERVICES, TESTIMONIALS, FAQ, FINAL_CTA], // the order on the page
};
```

- One function stores a field: known names (`title`, `image`, `cta`…) go to their column, the rest to `metadata`.
- **A new field** = one line here, and draw it on the site. No migration, no new screen.
- **A new section** = one `SectionDef` and one site component. **A new page type** = a template with its list and its site page.
- Fields follow the design **per card**: three cards on the page are three boxes in the form.
- Do not ask for a field the design does not draw.
- One test saves and reads back every section of every template. It catches almost every registry mistake.

## 5. How CMS, API and site talk

### 5.1 Routes

Every list uses the standard set of `backend.md` section 3.2. On top of it:

| Route | Does |
|---|---|
| `GET /page-sections/public?pageSlug=home` | Active sections of an active page, with active items. Without a page it is a 400 |
| `PUT /pages/:id/sections/:key` | Saves a section and its items in one transaction. Creates it the first time |
| `PATCH /page-sections/:id/toggle` | Shows or hides a section |
| `GET /navigation/public`, `PUT /navigation` | The menus |
| `GET /seo/public/:type/:relatedId`, `PATCH /seo/:type/:relatedId` | SEO of one record |
| `GET /seo/public/redirects`, `GET /seo/public/index-flags` | For redirects and the sitemap |
| `GET /site-settings/public`, `PATCH /site-settings` | The one row |
| `POST /uploads/image`, `POST /uploads/file` | A picture or a PDF |
| `GET /links?search=` | Pages and records for the link picker |
| `GET /links/used?path=/tours` | Every place that links there |
| `POST /<form>/public` | A visitor's message. Answers with a text, never with the stored row |
| `GET /dashboard/unread`, `GET /dashboard` | Counts, newest items, what needs action |

The API refuses a key the template does not have, metadata the registry does not name, too many items, unsafe links, and a change of
template after creation. A rule that only the CMS keeps is not a rule.

### 5.2 One save, from click to website

```text
form -> zod check -> API client -> guard (login, role) -> DTO -> registry check -> transaction
        (content + usages + audit log) -> { message, data } -> "Saved" + the CMS list refreshes
     -> after the commit: the site's /api/revalidate with the changed tags -> visitors see it at once
```

### 5.3 What the form sends

**New project: files first, then plain JSON.** The picture or PDF is uploaded when staff press Apply, and the form sends its value.
That removes the usual multipart bugs: `"false"` that becomes `true`, wiped pictures, numbers as text. Unused uploads are cleaned up.
A project that already sends files with the form keeps doing so (`backend.md` section 4.3).

| Case | Send |
|---|---|
| Picture | The `Picture` value. `null` when removed |
| Text that was emptied | `""` or `null`. Never drop it, or staff can never clear a field |
| Items | The full list in order. Send `[]` when staff removed them all. Leave it out only when the registry gives the section no `items` |
| Unchanged since loading | `updatedAt` of the version that was opened (section 9) |
| Open tabs, previews | Nothing |

### 5.4 Shown on the site at once

The API calls the site **after the commit**, with a secret. It waits 5 seconds at most, tries again twice, logs a failure and never fails
the save. The site also refreshes by itself after some minutes, as the backup.

```ts
// site: app/api/revalidate/route.ts (Next.js 16. Check the signature in node_modules/next/dist/docs)
import { createHash, timingSafeEqual } from 'node:crypto';
import { revalidateTag } from 'next/cache';

const hash = (text: string) => createHash('sha256').update(text).digest();
export async function POST(request: Request) {
  const secret = process.env.REVALIDATE_SECRET;
  if (!secret || !timingSafeEqual(hash(request.headers.get('x-revalidate-secret') ?? ''), hash(secret))) {
    return new Response('Unauthorized', { status: 401 });
  }
  const { tags = [] } = (await request.json().catch(() => ({}))) as { tags?: string[] };
  for (const tag of tags.slice(0, 50)) revalidateTag(tag, { expire: 0 }); // 0: the next visitor already gets the new text
  return Response.json({ revalidated: tags.length });
}
```

Tags: one per list and one per record: `pages`, `page:home`, `navigation`, `settings`. A new slug also clears the old one. Several copies of the
site need a shared cache.

### 5.5 Data in the CMS

- TanStack Query or RTK Query, one of them. Not a hand-written slice, thunk and hook per list.
- Every list has the same three parts, shared by all: list hook, table and form shell. A new list is a config and its fields.
- One API client. One helper turns any API error into a sentence. Field errors go under their fields.

## 6. The fields

### 6.1 All of them

| Field | How it works |
|---|---|
| Short text | A counter that advises and never blocks: amber short, green good, red long. Title 20 to 60, short text 80 to 160, button 2 to 25 |
| Long text | Plain, and line breaks are kept. "One per line" for simple lists |
| Rich text | Only where the design shows a document or an article (6.2) |
| Picture | The image editor (14). File name and alt text beside it |
| Video, PDF | Upload with progress, "View current file", replace, remove. Limits shown before |
| Icon | A picker with search, not a name to type |
| Button | Two fields, **text** and **link**. One without the other: no button on the site |
| Choice | A dropdown of what the design supports |
| Records | "Choose 3 tours": searchable, chips in the chosen order. A chosen record that is hidden stays visible with the badge "Hidden" |
| Date and time | Picker. Shown in the site's time zone, stored in UTC |
| Price | Number and currency. The site formats it |
| Slug | Fills itself from the title **on create only**. Shows the full address below. Changing it later adds a redirect from the old one |
| Order | Move up and down for items. A number for records |
| Show switch | On every page, section, item and record. Hidden content is kept |

Labels are short and plain. A hint only where people would get it wrong, and a real example as placeholder. A star only on what is
truly required.

### 6.2 Rich text

- **New project:** Tiptap (MIT core) or Jodit (MIT). An existing project keeps its editor.
- Paragraph, H2 to H4, bold, italic, link, lists, quote, table, picture. **No fonts, sizes or colours**, and no H1: the site strips them, so staff
  would see something that never appears.
- **The writing area looks like the site.** Each place has a theme (`legal`, `article`, `on-dark`) with the fonts, widths and colours of its
  website section, from the same CSS variables.
- Text pasted from Word is cleaned. A plain mode without toolbar serves texts that allow no formatting.
- The API cleans the HTML when it is saved, and the site when it is drawn, with **one shared allow-list** per place.
- An editor that commits on blur loses the last words on a quick Save. Listen to `input`, or blur it before saving.
- The site builds the table of contents from the H2s.

### 6.3 Links

- A link field searches pages and records by name and takes `https://`, `mailto:` and `tel:` too. The API refuses all else.
- An inside link is stored as type and id, and the address is made when it is shown. A new slug breaks nothing.
- **Hiding, moving or deleting a page first lists every place that links to it**, each with a link to fix it.
- The phone number and WhatsApp exist once, in the settings. Buttons can point to "our phone".

## 7. The screens

### 7.1 The frame

**Menu.** One config array drives the menu, breadcrumbs, page titles, role checks and counts. Grouped by the job people come to do:

| Group | Holds |
|---|---|
| Main | Dashboard |
| Requests | One inbox per form, with a red count of what is new |
| Website | Pages, menus, popups |
| One group per subject | Categories directly above their things: Regions, Tours, Fixed departures |
| System | Library, site settings, redirects, staff, activity |

- The words staff say out loud: "Tours", not "packages". At most seven in a group. A child list lives inside its parent.
- Collapses to icons, and slides in on a phone. The active item is marked, and its group is open.
- **Top bar:** menu button, then "Visit site", light or dark, the bell, and the account menu.
- **Every screen:** breadcrumbs with real names (never an id), title, and one main button at the top right.

**Look.** Clean and calm: white cards on a very light ground, thin borders, small radius, soft shadow, one accent colour of the brand. Red only
for errors, counts and delete. One icon set. Colours are tokens in one file, with a dark set of the same tokens, applied before
the first paint. No decoration that says nothing, and no charts that nobody acts on.

### 7.2 List

```text
[ Search by title…        ] [ All regions v ] [ Reset ]                       [ + Create tour ]
 S.N.  Cover   Title               Region     Price    Flags       Order   Actions
 1     [img]   Everest Base Camp   Everest    $1,100   Featured    1       edit  seo  (on)  delete
                                                                        < 1 2 3 … 9 >
```

- Page, search and filters live in the address. Search waits 300 ms, respects half-typed letters of other scripts, and cancels the
  old request.
- Actions sit at the right in the same order everywhere: edit, SEO, show switch, delete. Icons with a tooltip and an accessible name.
- Hiding and deleting ask first and say what will happen, by name.
- **First load:** skeleton rows. **Later loads:** the old rows stay, with a thin bar on top. **Error with rows:** a banner with "Try again" above
  them. **Empty:** "No tours yet" with the create button. **No match:** "Try another search" with "Clear filters".
- Several rows can be ticked to show, hide or delete them, once a list grows past about 30.

### 7.3 Form

- Long forms are cut into **tabs in the order of the website page**: Basics, Overview, Highlights, … , Final button. The tab is in the address.
  Tabs are hidden, not unmounted, so typed text and files survive.
- Short fields in two or three columns, long ones across. Related fields in a bordered box with a small heading ("Listing card").
- **A failed save opens the tab with the first mistake, focuses the field**, and marks each tab with its number of mistakes.
- **Repeated rows:** numbered cards with show, move up, move down and delete, and "Add step" **below** the last one. If you add dragging, the
  buttons stay: WCAG 2.2 asks for them.
- The save bar stays in view: Save, Undo changes, "Saved", View on site. Save keeps you on the screen.
- A new record can be saved early: only what the site truly needs is required, and it starts hidden.

### 7.4 Page: three tabs, each with its own address

| Tab | Holds |
|---|---|
| **Details** | Title, slug, template (fixed after creation), show switch, place in navbar and footer |
| **Sections** | A table in the order of the website: number, name, saved title or "Not filled in yet", updated, edit, show switch |
| **SEO** | The same form on every page and record (`seo.md` section 3) |

- There is no "Add section": the template decides, and lists also what was never saved. Opening one and saving creates it.
- Staff can add pages from every template except Home. A new page starts **hidden and empty**. Copied sample text goes live by mistake.
- Section screen: one generic form from the registry, with links to the previous and next section.
- A section that is fed by a list says so and links there.
- Legal pages (privacy, terms, refunds) are one template used by many pages.

## 8. The modules

### 8.1 Menus and footer

- A screen for the navbar and one for the footer: add a page, a link or a dropdown, move up and down, hide without losing the place.
- One level deep. Limits from the design: for example 8 in the bar, 4 footer columns with 8 links.
- "Show in navbar" on a page writes into the **same** record. There is one truth for menus.
- A menu item of a hidden page gets a "Page hidden" badge, and the site leaves it out.

### 8.2 Popup and announcement

- A popup has an internal name, a place (all pages or one), **start and end date**, and slides: small label, title, text, picture, button.
- On the site it opens after some seconds, once per visitor, and again only when it changed. Easy to close, also with Esc. Never on a form.
- An announcement bar has a text, a link and the same dates.

### 8.3 Inbox

- Opens on what is not done. Status: new, read, done. Opening marks it read. Only a person marks it done, and the row says who and when.
- Shows every field, an internal **note**, and Call, WhatsApp and Email buttons that open ready.
- **Bell and menu counts:** one request gives the counts and the 15 newest items, on each page change and every minute. The bell links to
  each item and says "All caught up" when there is none.
- **Where the visitor came from:** the site keeps the first page, the referrer and the campaign of the visit, and **every** form sends them. The
  server makes one label of it: "google / organic", "facebook / paid", "chatgpt", "direct".
- **Export** to CSV or Excel of exactly what is filtered. Cells are values: text that starts with `=`, `+`, `-` or `@` is made harmless.
- **Emails** go to chosen staff, and a confirmation to the visitor. They are written to a table in the same transaction, sent after it, tried
  again on failure, and show "not delivered" in the CMS.
- Personal data follows `security.md`. Files from visitors are private and need a login.

### 8.4 Bookings, seats and other counted things

- One conditional `UPDATE … SET booked = booked + $1 WHERE id = $2 AND booked + $1 <= seats` inside the transaction. No row changed means full: 409.
- The form never sends the booked number back, or it overwrites a booking made meanwhile.
- The server works out the price and stores what was booked, with the title and price of that day.
- "Full" and "Few left" follow from the numbers. Nobody sets them by hand.

### 8.5 Dashboard and content check

1. **Needs attention:** open requests by age, failed emails, notices that ended. Each line links to its fix. With none: "All caught up".
2. **The latest requests**, by name, each a link.
3. **Content check:** pictures without alt text, pages without a description, empty sections that are shown, links that lead nowhere. Each line
   opens the field.
4. Plain totals, small and last. A number that cannot be loaded says so, and never shows 0.

### 8.6 Staff, roles, activity

| Role | May |
|---|---|
| Owner | Everything, also staff |
| Admin | Content, inboxes, menus, settings, redirects |
| Editor | Content and pictures. No inbox, settings or redirects |

- The API sends the person's permissions. The CMS hides what they may not do, and the API checks each request.
- Staff screen: invite by email link, role, switch off, sign out everywhere. Nobody can demote, switch off or delete themselves.
- Profile: name, email and password, each with the current password. A wrong one answers 400, because 401 means "log in again".
- **Activity:** who changed what and when, with a link. Written in the same transaction, never edited. Names of the changed fields, not
  passwords or personal values.
- The first owner comes from a seed that reads env variables. No default password.

### 8.7 Site settings

Names, logos for light and dark, favicon, share picture, phones, emails, address, social links. Tracking fields take **ids**, never
scripts, and load only after consent. Each one is really used by the site, and its security policy allows it.

## 9. Nobody loses work

| Danger | Protection |
|---|---|
| Leaving with changes | The router asks, and so does the browser on close. Empty and missing count as equal, or it asks for nothing |
| Two people on one record | The form sends the `updatedAt` it opened. `UPDATE … WHERE id = $1 AND updated_at = $2`. No row: 409, "Changed by Maya at 14:05". The typed text stays, with "Load theirs" and "Keep mine" |
| The login expires while typing | A login window opens **over** the form, and Save goes on after it. No jump to the login page |
| Typing while a save runs | Those words stay and count as unsaved |
| A failed save | Everything stays on the screen, with the reason in plain words |
| Something deleted by mistake | Soft delete, and Restore |

Postgres keeps microseconds and JavaScript milliseconds, so an `updated_at` that made a round trip never matches. Use `timestamptz(3)`, or a
`version` number that goes up with each save.

## 10. When the owner says yes

**10.1 Version history.** `content_versions(id, entity_type, entity_id, data jsonb, schema_version, created_by, created_at)`. Each save stores the
full record with its items, the last 50 stay. The screen lists who and when, shows what changed, and "Restore" loads it as a new save.
Best value of all: it is small and gives staff courage.

**10.2 Live preview.** An iframe beside the form shows the site's own `/preview` page, and the form sends its draft with `postMessage` after 400 ms.
- The site draws it with the **same mapper and components** as the real page, so the two cannot differ.
- Both sides check `event.origin` and the source window, and send to an exact origin.
- Only `/preview` allows the CMS in `frame-ancestors`. All other pages forbid framing. It is `noindex`, and links and forms do nothing in it.
- Desktop, tablet and phone widths, scaled to fit. If the site does not answer in 8 seconds it says so, and saving still works.
- To show a hidden page to somebody else: Next.js Draft Mode behind a signed link that expires.

**10.3 Drafts and publishing later.** `draft jsonb`, `published_at`, `publish_at`, `unpublish_at` on the record.
- Typing saves the draft after about a second. "Publish" checks everything, copies the draft to the live columns and clears it, in one
  transaction. Mistakes stop a publish, not a draft.
- A job each minute publishes what is due with `FOR UPDATE SKIP LOCKED`, and then updates the site.
- The public queries never select `draft`.

**10.4 Quick search.** Cmd+K finds pages, records, settings and screens by name. Postgres `pg_trgm` is enough.

**10.5 Two languages.** A table per type: `page_translations(page_id, locale, slug, title, …, is_active)`, unique per `(page_id, locale)` and
`(locale, slug)`. Language tabs in the form, a "Missing" badge, and `hreflang` only for what is published. No silent fallback to the other
language.

**10.6 Second login step.** An authenticator app (TOTP) for owners and admins, with recovery codes that work once. Or passkeys.

## 11. How the website reads it

- **One read file**, `lib/cms.ts`, with a typed function per public route and its cache tag. No component calls the API by itself.
- **One mapper per page** turns CMS rows into the props of the design. Components never see a raw row.
- **Missing and broken are different.** A 404 gives "not found". A timeout or a 500 must **throw**, so that the last good page stays and
  an outage is never cached as an empty page or a 404.
- **Sections are found by key** and drawn in the design's order. Unknown keys are ignored.
- **Empty means not drawn:** a section without content, a button without text or link, a picture without file. No sample text and no phone
  numbers in the code.
- **Slugs can change:** find a fixed page by its template, build links from the data, and redirect old addresses.
- **Navbar and footer** are drawn on the server, so search engines see the links.
- **Sitemap, menus and routes** read the same list of active pages. It includes every list with its own pages, and leaves out hidden,
  noindex and redirected ones.
- The server of the site sends an internal token, so that the rate limit does not treat all visitors as one.

## 12. Adding a list, end to end

Example: Testimonials.

1. **API:** table sheet, migration, DTOs, the standard routes, Swagger, tests (`backend.md`).
2. **SEO:** a new `seo_type`, only if each record has its own page.
3. **CMS:** types, zod schema, list columns, form fields, menu item. On the shared list and form.
4. **Site:** read function with its tag, mapper, component, page, metadata, sitemap.
5. **Prove it:** create one, see it on the site, edit it, hide it, delete it, and look at the site each time.

**Starter content:** one JSON file with the design's real texts, loaded through the same rules as a normal save, safe to run twice, and never
over what staff wrote. Page content does not go in migrations.

## 13. Mistakes that have happened

| Mistake | Instead |
|---|---|
| A setting, SEO field or tracking id that the site never reads | Rule 2: both ends. Test each field once from CMS to page |
| An outage cached as "page not found" | Throw on failure (section 11) |
| `hero-banner` in one place and `hero_banner` in another | One shared key |
| Saving a section wipes its items or picture | Missing means unchanged |
| "Show" switch, count or badge that says 0 because the request failed | Say that it could not load |
| The site has a default (40 % opacity), and the CMS shows 100 % | Store every value |
| Phone photos on their side, a cut-out logo on black | `autoOrient()`, and never JPEG (14) |
| A form of 1,500 lines, and one copy of the list screen per module | Shared list, form shell and fields |
| The page number copied into state once, so paging does nothing | The address is the only source |
| Env address contains `/api/v1`, and the code adds it again | Origin only |
| Captcha switched on in the API before the site sends a token | Both in one release |
| Upload limit of the web server smaller than the app's | Set both |
| Tests kept out of git, so nobody has them | Commit them |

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
| created_by, created_at, unused_since | For the library and the cleanup |

- **The original is private.** It may show what somebody cut away on purpose. `GET /uploads/:id/original` is for staff only, and the
  CMS loads it with its API client as a blob. That also avoids the "tainted canvas" error of pictures from another address.
- Every edit makes a **new file with a new name**, so no cache shows the old one and Cancel changes nothing.
- An older project without originals opens the finished file as the original, once.

```ts
import sharp from 'sharp';

const LIMITS = { original: { side: 4000, quality: 90 }, file: { side: 2560, quality: 82 } };

/** Rebuilds every upload. A hidden script, a location or a wrong rotation does not survive this. */
export async function processImage(buffer: Buffer, role: keyof typeof LIMITS) {
  const jpg = buffer.subarray(0, 3).equals(Buffer.from([0xff, 0xd8, 0xff]));
  const png = buffer.subarray(0, 8).equals(Buffer.from([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a]));
  const webp = buffer.toString('latin1', 0, 4) === 'RIFF' && buffer.toString('latin1', 8, 12) === 'WEBP';
  if (!jpg && !png && !webp) throw new Error('Use a JPG, PNG or WebP picture.'); // BadRequestException in the app
  const { side, quality } = LIMITS[role];
  return sharp(buffer, { limitInputPixels: 50_000_000 })
    .autoOrient() // or phone photos lie on their side
    .resize({ width: side, height: side, fit: 'inside', withoutEnlargement: true })
    .webp({ quality, alphaQuality: 100 })
    .toBuffer({ resolveWithObject: true });
}
```

- Limits: `original` 25 MB, `file` 8 MB. The web server in front needs at least the same limit.
- File name: slug of the name + 8 random characters. Storage sits behind one service, local disk or S3/R2, chosen by env.
- Serve uploads with `nosniff` and a CSP that allows nothing, and cache them for a year.

### 14.6 Library and safe deletion

- A grid with search by name and alt text, size, date and **where it is used**, as links to those screens.
- **A picture in use cannot be deleted** (409 with the list). "Replace everywhere" swaps it in all places.
- `upload_usages(upload_id, entity_type, entity_id, field)` is written in the same transaction as each content save. Rich text, SEO
  pictures, drafts, versions and deleted-but-restorable records count too.
- A daily job deletes files that nothing used for 7 days, and an original when its last upload is gone. Nobody cleans up by hand.
- A save that names a picture which no longer exists is refused.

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

If the preset of a place changed since the last edit, open it without `edit`, or the old shape stays. Mount it only while it is open: `{open && <ImageEditor … />}`. SVG and GIF never reach it: the CMS takes JPG, PNG and WebP.

### 14.11 Cut-outs on busy backgrounds

The switch above handles plain backdrops, at once and without a download. For people in front of a real scene, **offer** the owner an AI
cut-out: `@huggingface/transformers` with a MODNet model, both Apache-2.0, or `rembg` (MIT) on the server. It is a heavy download or one more
service, so ask first. Do not use `@imgly/background-removal` (AGPL) or the BRIA RMBG models (non-commercial). Check the licence of the
model, not only of the code.

## 15. Done means

- [ ] Somebody who has never seen this CMS changes the home photo, a button and a page title without help
- [ ] The Sections tab reads like the page itself, top to bottom
- [ ] Every text, picture and button of the design can be edited, nothing else can, and **each one was seen changing on the site**
- [ ] A save shows on the site at once. Hiding something removes it from the page, the menus and the sitemap
- [ ] Open a saved picture again: crop and sliders are where they were. "Back to original" works after three edits
- [ ] A phone photo stands upright, a logo keeps its transparency, and preview, file and website look the same
- [ ] An SVG with a script, a renamed `.exe` and a 100-megapixel photo are refused. A used picture cannot be deleted
- [ ] Tried in two windows: the second save gets "Changed by …", and nothing typed is lost
- [ ] Tried with an expired login: log in over the form, and Save goes on
- [ ] A mistake in a hidden tab opens that tab
- [ ] Every form ends in an inbox with the right count and the source of the visitor
- [ ] An editor cannot use an admin route. One test tries every route as nobody, as each role and as a disabled account
- [ ] API stopped: the site keeps its last pages, and the CMS says what is wrong
- [ ] Every screen has loading, empty, no-match and error states, works at 390 px, with the keyboard, in light and dark
