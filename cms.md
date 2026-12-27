---
type: standard
priority: 1
read_when: Anything about the CMS or admin panel, or content that staff edit and the website shows.
then: workflow.md step 5 (Check)
---

# CMS: how it is built, and how it talks to the API and the website

One pattern that fits any website. The stack here is a NestJS API, a React + Vite CMS and a Next.js site, but the ideas do not
depend on it. Tables, payloads and Swagger follow `backend.md`. The SEO fields come from `seo.md`.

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

**A CMS changes content, never design.** The test for every field: *does a visitor read it or see it on the page, or did a visitor
send it?* If neither, it does not go in the CMS. Leave out layout pickers, colours, fonts, button styles, "open in new tab",
counts, filter names, error texts and screen-reader labels. Ask the owner before adding a field that is a setting.

## 2. Build it in this order

1. Go through the design page by page. Name every section and list what is content in it.
2. Write the registry: templates, sections, fields, limits.
3. API: pages, sections, items, uploads, SEO, settings, staff login.
4. CMS: login, frame and menu, then Pages with its three tabs.
5. Site: read layer, sections, SEO tags, sitemap, redirects.
6. The lists (posts, team, products…), one at a time, end to end (section 10).
7. Forms and their inboxes.
8. The dashboard, last.

Do not finish the CMS with sample data and connect it later. Each piece is done when a change in the CMS shows on the site.

## 3. The tables behind it

| Table | One row is | Main columns |
|---|---|---|
| `pages` | A page of the website | title, slug, template, is_active, display_order, menu flags |
| `page_sections` | One section of one page | page_id, key, title, subtitle, description, image, image_alt, video, cta_name, cta_link, metadata (jsonb), is_active, display_order |
| `page_section_items` | A repeated row in a section: a card, a step, a number | section_id, title, subtitle, description, image, image_alt, link, metadata, is_active, display_order |
| `seo` | The SEO of one page or record | related_id, seo_type, and the fields in `seo.md` |
| `site_settings` | The whole site. Exactly one row | logos, contact, social links, tracking ids |
| One table per list | A post, a person, a product | Real columns, not jsonb |
| One table per form | A message from a visitor | fields of the form, status, source, handled_by, handled_at |
| `staff_users` | Somebody who logs in | email, password_hash, role, is_active |

- `(page_id, key)` is unique among rows that are not deleted. Keys are lowercase with underscores: `final_cta`. The registry, the
  database and the site share them, so renaming one needs a data migration.
- `metadata` holds the few extra fields one section needs. The API checks it against the registry. Anything you filter or sort by
  gets a real column.
- Content used on several pages is a list of its own (testimonials, FAQs), not copied into each section.

## 4. The registry

One typed file describes every section. It draws the CMS form, checks the save and names the fields for the site. Keep it in a
package that the CMS, the API and the site import. In an existing project with one copy in the CMS, keep it there.

```ts
type SectionDef = {
  key: string;                    // 'hero'
  label: string;                  // 'Hero: the big photo at the top'
  description?: string;           // one line of help
  fields: ('title' | 'subtitle' | 'description' | 'image' | 'video' | 'cta')[];
  metaFields?: Field[];           // extra fields, stored in metadata
  richText?: 'description'[];     // plain text unless named here
  items?: { label: string; addLabel: string; max?: number; fields: Field[]; group?: string }[];
  layout?: string[];              // field order, same as the design from top to bottom
};
type Field = {
  name: string; label: string; hint?: string; placeholder?: string; maxLength?: number;
  type: 'text' | 'textarea' | 'richtext' | 'number' | 'select' | 'image' | 'pdf' | 'records';
  options?: string[];             // for select: only what the design supports
};

export const TEMPLATE_SECTIONS: Record<Template, SectionDef[]> = {
  home: [HERO, STATS, SERVICES, TESTIMONIALS, FAQ, FINAL_CTA], // the order on the page
};
```

- **A new field** = one line here, then draw it on the site. No migration and no new CMS screen.
- **A new section** = one `SectionDef` and one site component.
- **A new page type** = a template, its section list and its site page.
- Share definitions that repeat, such as `HERO` and `FINAL_CTA`.
- `records` picks from a list ("choose 3 tours") and stores the ids in order.

## 5. How the CMS talks to the API

### 5.1 Routes

Every list uses the standard set in `backend.md` section 3.2. On top of it:

| Route | Does |
|---|---|
| `GET /page-sections/public?pageSlug=home` | Active sections of an active page, with active items |
| `PUT /pages/:id/sections/:key` | Saves one section and its items in one transaction. The key must belong to the page's template |
| `PATCH /page-sections/:id/toggle` | Shows or hides a section |
| `GET /seo/public/:type/:relatedId`, `PATCH /seo/:type/:relatedId` | SEO of one record. The PATCH creates it the first time |
| `GET /seo/public/redirects`, `GET /seo/public/index-flags` | For the site's redirects and sitemap |
| `GET /site-settings/public`, `PATCH /site-settings` | The one row |
| `POST /uploads` | A picture inside a list or a rich text. Returns its URL |
| `POST /<form>/public` | A visitor's message. Answers with a message, never the stored row |
| `GET /dashboard/unread` | The counts on the menu |

The API refuses a section key that the template does not have, metadata the registry does not name, and any change to a page's
template after creation. A rule that only the CMS screen keeps is not a rule.

### 5.2 One request, from click to website

```text
form -> zod check -> hook -> API client -> guard (login, role) -> DTO -> service -> transaction
     -> response { message, data } -> toast + refresh the list in the CMS
     -> API calls the site's /api/revalidate with the changed tags -> visitors see it at once
```

### 5.3 What the form sends

| Case | Send |
|---|---|
| No file field | JSON |
| A file field | `multipart/form-data`. Do not set `Content-Type` by hand |
| New picture | The file, in `coverImage` |
| Picture unchanged | Nothing. An edit must never wipe a stored picture |
| Picture removed | `coverImageUrl` as an empty string |
| Text that was emptied | `""` or `null`. Do not drop it, or staff can never clear a field |
| Lists and objects | One JSON string each. The full list, in order |
| UI-only values (open tabs, previews) | Nothing |

### 5.4 Login and errors

- The session is an `HttpOnly`, `Secure`, `SameSite` cookie. No token in `localStorage`.
- One API client. On 401 it goes to the login page once and keeps what was typed where it can. A wrong current password answers 400,
  or the client would log the person out.
- One helper turns any API error into text. Field errors show under their fields, and the form scrolls to the first one.
- Menu items hide by role for comfort. The API checks the role on every request.
- The first admin comes from a seed that reads its email and password from env variables.

## 6. The CMS frame

**Menu.** One config array drives the menu, the breadcrumbs and the role checks. Group by the job people come to do:

| Group | Holds |
|---|---|
| Main | Dashboard |
| Requests | One inbox per form, with a red count of what is new |
| Content | Pages, and lists that fit nowhere else |
| One group per subject | Categories directly above the things in them: Blog categories, Blogs |
| System | Site settings, staff, profile |

- Use the words staff say out loud: "Tours", not "packages". Never show an enum, a key or the word "metadata".
- About seven items in a group. A child list lives inside its parent, not in the menu.
- "Visit site" sits at the top of the menu. The logo comes from the site settings.
- The menu slides in on a phone. Tables scroll inside themselves. Everything works at 390 px.

**Every screen** has a title, breadcrumbs with real names, and one main button at the top right.

**Look.** Same brand colours and fonts as the site, white ground, plain greys. One icon set. One colour for actions, red only for
errors and delete. Light and dark if the owner wants both. No decoration that says nothing.

## 7. The screens

### 7.1 List

- Search (waits 300 ms), filters and page number live in the address, so back and reload work.
- Columns: small picture, title, one or two facts, status, updated. Then Edit, SEO, the show switch and Delete.
- Icon **and** word on actions. Delete asks first and says what will go.
- Four states: loading rows, empty with a "Create the first one" button, error with a retry, and "nothing matches".

### 7.2 Form

- Long forms are cut into tabs or named parts **in the order of the website page**. A tab with a mistake is marked.
- Labels say what it is on the page. Hints say what is not obvious ("Shown on the card, about 100 characters").
- The slug fills itself from the title on create only. Changing it later offers a redirect from the old address.
- Save stays on the screen, says "Saved", and is disabled while it runs. Leaving with unsaved changes asks first.
- "View on site" opens the real page.

### 7.3 Page: three tabs, each with its own address

| Tab | Holds |
|---|---|
| **Details** | Title, slug, template (fixed after creation), show switch, place in the navbar and footer |
| **Sections** | A table in the order of the website: number, name, saved title or "Not filled in yet", updated, Edit, show switch |
| **SEO** | The same form on every page and record (`seo.md` section 3) |

There is no "Add section" and no drag to reorder: the template decides. A list page, such as the blog index, links to its records.

### 7.4 Section

One generic form drawn from the registry, in the order of the design: small label, title, text, pictures, buttons, then the
repeated items with add, remove, move up, move down and show or hide.

### 7.5 Inbox

- Opens on what is not handled. Status: new, read, handled. Opening marks it read. Only a person marks it handled.
- Shows every field, where the visitor came from, and Call, WhatsApp and Email buttons.
- Search, dates, and an export of exactly what is filtered.

### 7.6 Dashboard

Who is waiting comes first: open requests, then the latest ones by name with links. Then content that is not ready. Plain totals go
last and small.

## 8. The fields

| Field | How it works |
|---|---|
| Short text | A counter that advises and never blocks. Title 20 to 60, subtitle 20 to 120, short text 80 to 160, button 2 to 25 characters |
| Long text | Plain by default, and line breaks are kept. Rich text only where the design shows a document or article |
| Rich text | Paragraph, headings, bold, italic, link, list, table, picture. No fonts, sizes or colours. It previews in the site's own style |
| Picture | Preview, replace, remove, **file name** and **alt text**. The hint gives the size the design needs. Size limit shown before upload |
| Button | Two fields: **text** and **link**. The link takes `/path`, `https://`, `mailto:` or `tel:`. The API refuses anything else |
| Choice | A dropdown of what the design supports. Never free text |
| Date and time | Picker. Shown in the site's time zone, stored in UTC |
| Price | Number and currency. The site formats it |
| Order | Move up and down for items. A number for records |
| Show switch | On every page, section, item and record. Hidden content is kept |

## 9. How the website reads it

- **One read file**, `lib/cms.ts`: builds the address, returns typed data, and gives `null` when something is missing or the API is
  down. No component calls the API for content by itself.
- **Sections are looked up by key** and drawn in the design's order. Unknown keys are ignored.
- **Empty means hidden.** A section with no content, a button without a text or link, a picture without a file: draw nothing. No
  sample text and no hard-coded phone numbers.
- **Rich text is cleaned** with an allow-list before it is rendered.
- **Fresh at once.** Reads are cached with a tag per resource. After a save the API calls the site's revalidate route with a secret.
  A failed call is logged and never fails the save. A short timer is the backup.
- **Navbar and footer** come from pages and settings, and are drawn on the server so that search engines see the links.
- **Nothing links to a hidden page.** Menus, sitemap and routes read the same list of active pages.
- **Forms** check on the server, use a captcha, limit the rate, save first and send the email after.

## 10. Adding a list, end to end

Example: Testimonials.

1. **API:** table sheet, migration, DTOs, the standard routes, Swagger, tests (`backend.md`).
2. **SEO:** a new `seo_type`, only if each record has its own page.
3. **CMS:** types, API functions, hooks, zod schema, list screen, form screen, menu item. Copy the nearest existing list.
4. **Site:** a read function with its tag, the component, the page, its metadata and its place in the sitemap.
5. **Prove it:** create one in the CMS, see it on the site, edit it, hide it, delete it, and look at the site each time.

## 11. What makes it excellent

**Build these in every CMS.** They are proven, and small when planned from the start:

| Feature | How |
|---|---|
| **Bell and menu counts** | One request returns the unread count per inbox and the newest items. Refreshed each minute and after each page change. The bell links to each item |
| **Source of each request** | The site records the first page, referrer and campaign once per visit and sends it with the form. Staff see "google / organic" |
| **Counters that advise** | Amber when short, green when good, red when long. The range follows from the field's name |
| **Site identity** | Site name, logos for light and dark, favicon and share picture come from the settings, for the site and the CMS |
| **Legal pages** | One template used by many pages: privacy, terms, refunds. The editor previews the page's own style |
| **Popup notice** | Optional slides with picture, text, button, and start and end date. Shown once per visitor, and easy to close |
| **Activity log** | Who changed what and when: `audit_logs` with staff id, action, record type, record id, changed field names, time. Never passwords or personal values |
| **Permission test** | One test walks through every route with no login, each role and a disabled account |
| **Starter content** | A script that loads the design's real texts through the API, safe to run twice. The CMS is never empty on day one |

**Offer these to the owner**, one line each in your brief, and build them only after a yes. Best value first:

| Feature | How | Good when |
|---|---|---|
| **Preview before publishing** | "Preview" opens the real page with the unsaved or hidden content, through a signed link that expires | Staff publish often |
| **Version history** | Each save keeps the old content in `content_versions` (record, jsonb, staff, time), the last 20. "Restore" makes a new save | Several people edit |
| **Content check** | A dashboard list of what is missing: alt text, SEO description, empty sections, links that lead nowhere. Each line opens the field | Every public website |
| **Link picker** | Button links are chosen from the site's pages and records, and follow when an address changes | Many buttons and menus |
| **Media library** | All pictures with search, alt text and **where each is used**. Deleting a picture in use is refused | Pictures are reused |
| **Crop to fit** | Each picture field knows its shape. Staff crop or set the point that must stay visible | Design with fixed picture shapes |
| **Publish later** | `publish_at` and `unpublish_at`, checked in the public query | News, offers, events |
| **Quick search** | Cmd+K finds any page, record or setting | More than about ten lists |
| **Duplicate** | Copies a record as hidden, with a new address | Similar products or packages |
| **Email alerts** | An email to chosen staff for each new request, sent from a queue | Requests need a fast answer |
| **Two languages** | A translations table per content type, and `hreflang` | Decide **before** the first table. It is costly later |

## 12. Mistakes that have happened before

| Mistake | Instead |
|---|---|
| `"false"` from a form saved as `true` | Turn booleans from text explicitly |
| Env address contains `/api/v1`, and the code adds it again | Origin only |
| `:id` route declared before `public/:slug` | Order in `backend.md` 3.2 |
| Saving a section wipes its items or picture | Missing means unchanged |
| `hero-banner` in one place and `hero_banner` in another | One shared key |
| Form files of 1,500 lines, and one copy of the list screen per module | Shared list, form, picture and SEO components |
| The page number copied into state once, so paging does nothing | The address is the only source |
| A menu item with no API, or a form whose messages nobody can read | Both ends, or neither |
| Page content inserted by a migration | Staff write it in the CMS. Seeds are for the first admin |
| Upload limit of the web server smaller than the app's | Set both |

## 13. Done means

- [ ] Somebody who has never seen this CMS changes the home photo, a button and a page title without help
- [ ] The Sections tab reads like the page itself, top to bottom
- [ ] Every text, picture and button of the design can be edited, and nothing else can
- [ ] A save shows on the site at once, and hiding something removes it from the page, the menus and the sitemap
- [ ] Every page and record with an address has the SEO tab
- [ ] An editor cannot use an admin route, checked by calling the API directly
- [ ] An edit without a new picture keeps the old one. An emptied field is empty on the site
- [ ] Every form ends in an inbox, and its count is right
- [ ] Every screen has loading, empty and error states, and works at 390 px
