---
type: standard
priority: 1
read_when: Any visible UI. A website, page, section, component, table, form, dashboard or app screen.
then: workflow.md step 5 (Check)
---

# Frontend: design, components, data

How to build an interface that looks designed and not generated, stays fast with real data, and works for everybody. `laws-of-ux.md` has
the reasons behind the UX rules. `language.md` has the folder structure for React and Next.js. A CMS also follows `cms.md`, and a public
page follows `seo.md`.

Checked in December 2026 with Next.js 16.5, React 19.3, TanStack Query 5.108, React Router 8.5, React Hook Form 7.94, zod 4.6, Tailwind
CSS 4.3 and TypeScript 7.1. The code was type-checked and run in Chromium and WebKit. **In another version, read the docs of the installed
one first** (Next.js ships them in `node_modules/next/dist/docs`).

## Find it fast

| Subject | Section |
|---|---|
| No design given, inspiration, 21st.dev, the brief | 1 |
| Tokens, type, spacing, colours, dark mode, icons, pictures, motion | 2 |
| Button words, error texts, dates, money, time zones | 3 |
| What looks generated, what looks finished | 4 |
| Each component and what it must do. Modal code | 5 |
| **Tables, pagination, sort, filter, search, selection, export, infinite scroll, long lists** | 6 |
| **Requests: no request per row, waterfalls, cache, retries, errors, optimistic changes, polling** | 7 |
| Next.js: server and client, `'use cache'`, Suspense, 404, hydration | 8 |
| Forms, validation, double submit, unsaved changes, steps, files | 9 |
| React: effects, keys, state, memo, leaks, error boundaries | 10 |
| Speed: budgets, pictures, fonts, scripts, bundles, measuring | 11 |
| Accessibility, WCAG 2.2 AA | 12 |
| Phones, widths, long words, Devanagari, print | 13 |
| Back button, scroll, 404 and 500 pages, links, phone, WhatsApp | 14 |
| Browser storage, consent, analytics, languages, security | 15 |
| Code rules: file size, types, no copies | 16 |
| Tests, and proving a screen in a real browser | 17 |
| What to leave out until it is needed | 18 |
| Mistakes that have happened, Done means | 19, 20 |

## 1. Where the design comes from

Take the first that exists:

1. **The owner's design** (Figma, screenshot, link). Build exactly that. Do not improve it on your own. Read only the page the owner
   names. "Like project X" means: run it, photograph its screens, list its features and match them. What has no place here goes in the
   report, by name.
2. **The product's existing screens.** A new screen looks like it was always there. Reuse its components, spacing and words. "More
   premium" means type, colour, spacing and finish. The sections and their order stay.
3. **No design:** design it yourself from the sources below.

| Source | Use it for |
|---|---|
| **https://21st.dev/** (main) | Heroes, pricing, features, testimonials, footers, page patterns |
| https://uiarc.dev/ | More blocks and layouts |
| https://ui.watermelon.sh/ | Polished components and sections |
| https://reactbits.dev/ | Motion, text effects, backgrounds. Use lightly |
| https://coss.com/ | Clean product-style UI |
| https://getdesign.md/ | One design system as the base for type, colour and spacing |

- Open the sources and look, before writing UI. Pick one or two references per section, and say in your brief which ones and what you take
  from each: layout, spacing, card style, movement.
- Take the idea, not a copy. Never copy a logo, a brand name, pictures or text. Code only under an open licence, with its address and
  licence in a comment. "Licence not stated" means idea only.
- One design system as the base. Mixing several looks like a template shop.
- A copied component brings its own colours, sizes, icons and packages. Change them to the tokens of the project, and remove what is not
  used.

### 1.1 The brief, before a new site or a major new UI

| Line | Example |
|---|---|
| Who it is for, where, in which languages | Trekkers planning from abroad, mostly on phones, English |
| What the business wants from the site | Booking requests, not newsletter sign-ups |
| Brand that exists | Logo, two colours, no font chosen |
| Pages, their sections, **the one action** of each | Tour page: hero, facts, route, price, questions. Action: ask for this tour |
| Style in one line, and light, dark or both | "Calm and editorial, large photos, light" |
| Movement | None, subtle (default) or expressive |
| References | Address -> what we take -> licence |
| Assumed, for the owner to confirm | Main colour, list of pages |

Ask only for what blocks the work. Everything else gets a sensible assumption that is written down.

### 1.2 The order of building

Tokens -> base components -> sections -> pages. Real or realistic text from the start, no lorem ipsum: the layout depends on its length.
Large sites go page by page, each checked in the browser before the next (section 17).

### 1.3 Structure of a public page

- The first screen says what the business does, for whom and where, in words a stranger understands in 5 seconds, with the main action.
- The order follows the questions of a visitor: what is it, is it for me, what does it cost, can I trust them, what do I do now.
- Real proof (reviews with names and source, licences, photos of real work) stands near the action, not on a page of its own.
- Contact, place, policies and prices are found in one click from any page.

## 2. Design tokens first

All values live in one place (CSS variables and the Tailwind theme). Components use tokens only, never a random colour or size.

### 2.1 The values

| Token | Rule |
|---|---|
| Families | At most two, one for headings and one for text. Few weights: 400 text, 500 or 600 interface, 700 headings |
| Type scale | 12, 14, 16, 18, 20, 24, 30, 36, 48, 60 px, written in `rem` so that the browser's text size works. Body 16 px or more. 12 px only for small labels |
| Large headings | Grow with the screen: `clamp(2rem, 1.4rem + 2.6vw, 3.5rem)`. Always with a `rem` part, or zoom does nothing |
| Line height | Text 1.5 to 1.7, headings 1.1 to 1.3. Devanagari needs more (section 13) |
| Line length | 60 to 75 characters: `max-width: 65ch` on reading text |
| Spacing | 4, 8, 12, 16, 24, 32, 48, 64, 96, 128 px. Sections 64 to 128 px apart on desktop, 48 to 80 px on a phone |
| Groups | The space inside a group is smaller than the space around it. This does more than lines and boxes |
| Layout | Content 1200 to 1280 px wide, the same side padding everywhere: 16 to 20 px on a phone, 24 to 40 px above. 12 columns on desktop, 1 or 2 on a phone |
| Radius | One base value. An inner corner = outer radius minus padding |
| Shadow | Two or three levels: card, menu, dialog. In dark mode use a lighter surface, because a shadow does not show |
| Layers | Named: base, sticky header, menu, toast. Modals and popovers use the browser's top layer. No `z-index: 9999` |

### 2.2 Colour roles

Name a colour by its job, not by its look. With shadcn/ui keep its names, so that its components work without changes.

| Role | For |
|---|---|
| `background`, `card` | Page and raised surface |
| `foreground`, `muted-foreground` | Text, quieter text. Both readable: 4.5:1 |
| `border`, `input` | Decorating line (free), and the edge of a field (3:1, people must find it) |
| `primary`, `primary-foreground` | The one main button, links, what is active |
| `ring` | Focus, 3:1 against everything around it |
| `success`, `warning`, `destructive` | Meaning only, never decoration. Always with a word or an icon |

- One main colour, one accent, neutrals. Around 90 % of a screen is neutral.
- A brand colour that fails 4.5:1 on white stays for large areas. Take a darker step of it for text and buttons.
- Text on a photo needs a ground: a dark gradient or a solid panel. Test it with the **lightest** photo staff could choose.
- Charts: at most 6 colours, that also differ in lightness, with labels at the lines.

### 2.3 The file, with dark mode and no flash

`light-dark()` follows the device without any script. Only a visitor's own choice needs one line of script, which runs before the first
paint. Works from Chrome 123, Firefox 120, Safari 17.5. For older ones write the dark values in `@media (prefers-color-scheme: dark)`.

```css
/* index.css or app/globals.css. All pairs here pass their contrast in both modes. Replace the values, keep the names. */
@import 'tailwindcss';

:root {
  color-scheme: light dark; /* follows the device */
  --background: light-dark(#ffffff, #101418);
  --foreground: light-dark(#14181d, #eef1f4);
  --card: light-dark(#f6f7f9, #181d23);
  --muted-foreground: light-dark(#5a6472, #a4afbd);
  --border: light-dark(#d9dee5, #2b333d); /* lines that only decorate */
  --input: light-dark(#7a8594, #76828f); /* the edge of a field: 3:1 against its ground */
  --primary: light-dark(#0b5c8a, #7cc4ec);
  --primary-foreground: light-dark(#ffffff, #0a1a24);
  --ring: var(--primary);
  --success: light-dark(#1d6b3a, #7fd49b);
  --warning: light-dark(#855300, #f2bd62);
  --destructive: light-dark(#b3261e, #ff8a80);
  --radius: 0.5rem;
}
[data-theme='light'] { color-scheme: light; } /* the choice of a user wins over the device */
[data-theme='dark'] { color-scheme: dark; }

@theme inline {
  --color-background: var(--background);
  --color-foreground: var(--foreground);
  --color-card: var(--card);
  --color-muted-foreground: var(--muted-foreground);
  --color-border: var(--border);
  --color-input: var(--input);
  --color-primary: var(--primary);
  --color-primary-foreground: var(--primary-foreground);
  --color-ring: var(--ring);
  --color-success: var(--success);
  --color-warning: var(--warning);
  --color-destructive: var(--destructive);
}

@layer base {
  html { background: var(--background); color: var(--foreground); scrollbar-gutter: stable; }
  html:has(dialog:modal) { overflow: hidden; } /* the page behind a modal stands still, and does not jump */
  h1, h2, h3 { text-wrap: balance; overflow-wrap: anywhere; }
  :focus-visible { outline: 2px solid var(--ring); outline-offset: 2px; }
  input, select, textarea { font-size: max(1rem, 16px); } /* below 16 px an iPhone zooms in on focus */
  @media (prefers-reduced-motion: reduce) {
    *, ::before, ::after {
      animation-duration: 0.01ms !important; animation-iteration-count: 1 !important;
      transition-duration: 0.01ms !important; scroll-behavior: auto !important;
    }
  }
}

@layer components {
  .modal {
    margin: auto; width: min(36rem, 100% - 2rem); max-height: calc(100dvh - 2rem); padding: 1.5rem;
    overflow-y: auto; overscroll-behavior: contain; background: var(--background); color: var(--foreground); border-radius: var(--radius);
  }
  .modal::backdrop { background: rgb(0 0 0 / 0.5); }
}
```

```html
<!-- In <head>, before any stylesheet. Without a stored choice the device decides. -->
<script>try{var t=localStorage.getItem('theme');if(t==='light'||t==='dark')document.documentElement.dataset.theme=t}catch(e){}</script>
```

- **Next.js:** the same text in `<script dangerouslySetInnerHTML={{ __html: theme }} />` in the `<head>` of the root layout, with
  `suppressHydrationWarning` on `<html>`, because the script changes it before React starts. A strict Content-Security-Policy needs its
  hash.
- **CMS with Vite:** the policy of `security.md` blocks inline scripts. Put the line into `public/theme.js` and write
  `<script src="/theme.js"></script>` in the `<head>`, without `defer`.
- Never read the theme in `useEffect` or from a cookie in the root layout. The first flashes, the second makes every page dynamic.
- The switch has three values: device, light, dark. "Device" removes the stored value.
- Offer dark mode only when somebody designs and tests it: photos, logos, maps, charts, emails, embedded forms. One good theme beats two
  half ones. Light only: `color-scheme: light` and no `light-dark()`.
- Tailwind's `dark:` follows the device alone. If you use it beside the switch, define `@custom-variant dark` for `data-theme` too. With
  roles as tokens you rarely need it.
- `<meta name="theme-color">` once per mode colours the browser bar.

### 2.4 Icons

- One set per project (Phosphor or Lucide), one weight, sizes 16, 20 and 24 px. The owner has called Lucide generic: ask or offer
  Phosphor.
- Import single icons, not the whole set. Never an icon font, never emojis as icons.
- An icon stands beside a word. Alone only for what everybody knows (search, close, menu), then with an accessible name and a tooltip.
- Decorating icons get `aria-hidden="true"`. Brand logos (WhatsApp, Instagram) come from the brand and keep their shape.

### 2.5 Pictures

- Real photos of the business before stock. No invented people, places or awards. A generated picture is never shown as a real place,
  person or trip.
- Fixed shapes, a few per site: 16:9, 4:3, 1:1, 3:4. Always `aspect-ratio` with `object-fit: cover`, and the focus point that staff chose
  (`cms.md`, "Pictures: editor, storage, library").
- Missing picture: a quiet block in the card colour with the name or logo. Never a broken icon, never a different height.
- The licence of every photo, icon, font, package and generated picture allows this use, also commercial. Note source and licence in one
  list: claims come after the launch.
- No text inside pictures: it cannot be read aloud, translated or zoomed. Loading and formats: section 11.3.

### 2.6 Motion

| Kind | Time | Curve |
|---|---|---|
| Hover, press, small switch | 100 to 150 ms | `ease-out` |
| Menu, modal, tab, accordion | 150 to 300 ms | `ease-out` in, a bit faster out |
| Section appearing on scroll | up to 600 ms, once | `ease-out` |

- Motion explains: where something came from, what changed. If you cannot say what it explains, leave it out.
- Animate `transform` and `opacity` only. `width`, `height`, `top` and `margin` make the browser lay out the page for every frame.
- Content is visible without the animation. Hidden text that waits for a scroll event stays hidden when the script fails, in print and for
  a crawler. Never fade in the first screen: it delays LCP.
- `prefers-reduced-motion` removes movement and keeps the change (the CSS above). Scripts ask `matchMedia` themselves.
- Anything that moves by itself for more than 5 seconds has a pause button. Nothing flashes more than 3 times a second.
- No scroll-jacking. Smooth-scroll libraries break anchors, keyboard, focus and Back, and cost INP: only when the owner's design asks for
  it.
- CSS first. A library such as Motion or GSAP only for a sequence CSS cannot do, loaded only on that page.

## 3. Words, numbers, dates

### 3.1 Texts of the interface

| Place | Rule | Not | But |
|---|---|---|---|
| Button | Verb and thing. Says what happens. The same word on the button, the title and the success message | Submit, OK, Yes | Send request, Delete tour |
| Link | Says where it goes, also out of context | Click here, Read more | See the 14-day route |
| Heading | What this is, in the reader's words | Unforgettable experiences | Everest Base Camp in 14 days |
| Error | What is wrong and how to fix it. No blame, no codes | Invalid input | Enter an email like name@example.com |
| Failure of ours | What it means for them, what to do | Error 500 | We could not save this. Your text is still here. Try again |
| Unsure result | Do not promise either way | Not sent | The connection failed, so we cannot be sure your request arrived |
| Empty list | What belongs here, and the button for the first one | No data | No tours yet. Create the first one |
| No match | That a filter is on, and the way out | No data | Nothing matches "evrest". Clear filters |
| Confirmation | Names the thing and the result. Buttons are verbs | Are you sure? Yes / No | Delete "Everest 2027"? Its 3 dates go too. Keep it / Delete tour |
| Success | What happened and what comes next, with a reference | Success! | Request BK-1024 sent. We answer within one working day |
| Waiting | What is happening | Loading… | Uploading passport.pdf, 60 % |

- Sentence case everywhere ("Create booking"). Capitals come from CSS, if at all: screen readers may spell typed capitals.
- One word per thing in the whole product. If the CMS says "inquiry", no screen says "booking".
- Placeholders are examples, never labels or needed information: they vanish while typing.
- Only text that tells something. No line under a title that repeats the title, no cheerful sentence in an empty state.
- Count correctly: "1 booking", "2 bookings", "No bookings". Use `Intl.PluralRules` in several languages.
- Text for visitors comes from the CMS or one file per language, not from inside components.

### 3.2 Numbers, money, dates

One file formats everything. `toLocaleString()` without a locale and a time zone shows something else on the server, on the visitor's
phone and on your machine.

```ts
// lib/format.ts
/** The business's own zone and language. Every date and amount on every screen goes through this file. */
export const ZONE = 'Asia/Kathmandu';
const LOCALE = 'en-GB';

const day = new Intl.DateTimeFormat(LOCALE, { day: 'numeric', month: 'short', year: 'numeric', timeZone: ZONE });
const dayTime = new Intl.DateTimeFormat(LOCALE, {
  day: 'numeric', month: 'short', year: 'numeric', hour: '2-digit', minute: '2-digit', timeZone: ZONE,
});
const plain = new Intl.DateTimeFormat(LOCALE, { day: 'numeric', month: 'short', year: 'numeric', timeZone: 'UTC' });
const parts = new Intl.DateTimeFormat('en-US', {
  year: 'numeric', month: '2-digit', day: '2-digit',
  hour: '2-digit', minute: '2-digit', second: '2-digit', hourCycle: 'h23', timeZone: ZONE,
});

/** A moment, `2027-03-01T20:30:00Z`: shown in the business's zone. */
export const formatDate = (iso: string) => day.format(new Date(iso));
export const formatDateTime = (iso: string) => dayTime.format(new Date(iso));
/** A plain day, `2027-03-01`: has no zone, so nothing may shift it. */
export const formatDay = (date: string) => plain.format(new Date(`${date}T00:00:00Z`));

/** `amount` as the API sends it: a decimal string. */
export const formatMoney = (amount: string, currency: string) =>
  new Intl.NumberFormat(currency === 'NPR' || currency === 'INR' ? 'en-IN' : 'en-US', {
    style: 'currency', currency, trailingZeroDisplay: 'stripIfInteger',
  }).format(amount as Intl.StringNumericLiteral);

const wall = (ms: number) => {
  const p = Object.fromEntries(parts.formatToParts(ms).map((x) => [x.type, x.value]));
  return Date.UTC(+p.year!, +p.month! - 1, +p.day!, +p.hour!, +p.minute!, +p.second!);
};
/** `<input type="datetime-local">` holds a time without a zone. These two read and write it in the business's zone. */
export const toInputTime = (iso: string) => new Date(wall(Date.parse(iso))).toISOString().slice(0, 16);
export const fromInputTime = (local: string) => {
  const wanted = Date.parse(`${local}Z`);
  const guess = wanted - (wall(wanted) - wanted);
  return new Date(wanted - (wall(guess) - guess)).toISOString(); // second pass: right on the days the clock changes
};
export const today = () => toInputTime(new Date().toISOString()).slice(0, 10);
```

- **A moment and a day are two things.** `new Date('2027-03-01')` is midnight UTC and turns into 28 February west of London. A plain day
  is never converted (`formatDay`).
- "Today", "this month" and opening hours are those of the business: `today()`, never the clock of the server or the visitor.
- Test with `TZ=America/Los_Angeles`, with Asia/Kathmandu (+5:45) and over a change of summer time.
- Times of the business (departure, opening) are shown in the business's zone, and say so: "09:00, Nepal time". A visitor's own zone only
  for live events, and then drawn in the browser (section 8.6).
- Write the month as a word: 03/04/2027 is two different days.
- "3 hours ago" only for the last day or so, with the full date in `title` and `<time dateTime>`.
- Money: the API sends a decimal string with its currency. **Never calculate a total in the browser that people pay**, show the one from
  the server. Say what a price means: per person, from, taxes in or out.
- A percentage, distance or rating also goes through `Intl.NumberFormat`. Unknown is "–" or "Price on request", never 0, `NaN`, `null` or
  "Invalid Date".
- Numbers in columns: right aligned with `tabular-nums`. Phone numbers, ids and years are text: no separators.

## 4. Generated or finished

### 4.1 What makes a UI look generated

Leave these out unless the owner's design has them:

- Purple gradients, glowing blobs, glass cards, and an icon in a tinted square on every card.
- Three equal cards in every section, and every section centred.
- Cards inside cards. Four big numbers nobody acts on.
- Slogans that would fit any company. Write what this business does.
- Emojis as icons. Mixed icon sets.
- An effect on every section. One strong moment per page is enough.
- A small label in capitals above every heading, a coloured line at the left of every card, a badge on everything.
- Ornaments without meaning: wings, circles, patterns, glows. Before you show a screen, look at it and remove one thing.
- Invented facts: reviews, prices, client logos, numbers. Use a marked placeholder and list it for the owner.

### 4.2 What makes it feel finished

- Skeletons in the shape of the content, not a spinner in the middle of the page.
- The next step is always there: a related tour, the contact, the way back.
- Filters show how many results they give, and can be cleared with one click.
- The 404 page looks like the site, and offers search and the main pages.
- Forms say what happens next and when: "We answer within one working day". Input survives an error.
- Phone numbers and emails can be tapped. WhatsApp opens with a ready message.
- Real content in every state you test: the longest name, one item, none, a missing picture.
- One memorable moment per page, made from the subject itself: a route drawn on a map, a real photo at full width.
- Edges line up. Optical details are right: icon and text on one line, equal space above and below, no single word on the last line of a
  heading.
- Favicon, share picture, title of each tab, selection colour, print view. Small, and people notice when they are missing.

### 4.3 Every screen

- [ ] One goal and **one** main button. Other actions look quieter
- [ ] The heading says what this is, in the reader's words
- [ ] Loading, empty, no-match, error, partly failed, no-permission and long-content states, each designed
- [ ] Every action answers within 100 ms: hover, pressed, busy, done, failed
- [ ] Colour is never the only sign of a meaning
- [ ] Nothing jumps while it loads

## 5. Components

### 5.1 Rules for all

Look for an existing component before making one. A feature never builds its own raw `<button>`, `<input>`, modal, table or loader when a
shared one exists.

- They live in `components/ui` or `components/common`. A component used by one feature stays in that feature. It moves when a **second**
  feature needs it. Do not build shared components nobody uses yet.
- Differences are props (`variant`, `size`, `loading`), not copies such as `BlueButton` or `NewModal`. More than about 10 props: split it,
  or take `children`.
- They hold no API calls, no business rules and no texts of one feature. Labels, focus, keyboard and ARIA are built in once.
- With shadcn/ui or another library, wrap it. Do not rebuild it. Its files are yours after copying: change the tokens, delete the parts
  not used.
- **Native first:** `<button>`, `<a>`, `<dialog>`, `popover`, `<details>`, `<select>`, `<input type="date">`. They bring keyboard, focus
  and phone behaviour. Take Radix or Base UI (through shadcn/ui) for combobox, menu, tabs and tooltip. Never write those from zero.
- They pass on `ref`, `className`, `disabled`, `aria-*` and `data-*`. `ref` is a normal prop since React 19, without `forwardRef`.
- Before changing one, check every place that uses it: search for the import, then look at each screen.
- States of every one that can be used: normal, hover, focus-visible, pressed, disabled, busy, error, selected.

### 5.2 Actions and text fields

| Component | It must |
|---|---|
| **Button** | Be a `<button>` with `type="button"` unless it sends a form (the default is `submit`). 44 px high on touch. Busy: keep its width, show the verb ("Sending…"), take no second click, and use `aria-disabled` so that the focus is not lost. Disabled only when the reason can be seen, otherwise let people press and explain. Delete is red only in the last step |
| **Icon button** | `aria-label` with verb and thing: "Delete Everest Base Camp". Tooltip. 44 px of tappable area, even around a 20 px icon |
| **Link** | Be a real `<a href>` (`Link` of the router), so that middle click, copy and "open in new tab" work. Never `onClick` on a `<div>`. Underlined inside text: colour alone does not count. Goes somewhere = link, does something = button |
| **Card that is a link** | One link around the title, stretched over the card with `::after { position: absolute; inset: 0 }`. Other buttons in the card lie above it. Not a link around everything: it is read aloud as one long name |
| **Input** | Label above, always visible. 16 px text. Width hints at the length. Error below, joined by `aria-describedby`. Never block pasting |
| **Password** | "Show" button, `autocomplete="current-password"` or `new-password`, pasting allowed (password managers, WCAG 3.3.8) |
| **Textarea** | 3 to 6 rows, grows (`field-sizing: content`, with `max-height`), counter only when there is a limit people reach |
| **Search field** | `type="search"` with an accessible name, a clear button that keeps the focus, 300 ms wait (section 6.4) |
| **Select** | Up to about 15 choices: native `<select>`. First choice "Choose a region" with an empty value, never a silent preselection |
| **Combobox** | Above that, or when choices come from the server: type to search, arrows, Enter, Esc, "No match", loading. **Searches on the server.** The chosen record is shown even when it is not in the first page of results. A dropdown that loads "the first 100" hides number 101 |
| **Several choices** | Checkboxes up to about 8, then a combobox with chips that can be removed one by one with the keyboard |
| **Checkbox, radio, switch** | Checkbox: several or none. Radio in a `<fieldset>` with `<legend>`: exactly one, 2 to 6 choices. Switch: works **at once** without a Save button, otherwise use a checkbox. The label can be clicked |
| **Slider** | Always with a number field beside it, for precise values and for people who cannot drag |

### 5.3 Date, time, phone, file

| Component | It must |
|---|---|
| **Date** | `<input type="date">` by default: the phone's own picker, any language, and it can be typed. Value is always `YYYY-MM-DD`. `min` and `max` are hints, so check again on submit and on the server. A date of birth: three fields or typing, never a calendar that starts today |
| **Calendar with prices or free days** | A library (React DayPicker). Weeks start as in the region. Days that are full are marked with text, not only grey |
| **Range** | Two fields. The end cannot be before the start: when the start moves behind the end, move the end and say so. Show the number of nights |
| **Date and time** | `datetime-local` has **no zone**. Convert with `fromInputTime` (section 3.2) and write the zone beside the field |
| **Phone** | `type="tel"`, `autocomplete="tel"`. Take spaces, brackets, `+` and `00`. A country code beside it, with the most likely one chosen. A number typed with `+` wins over the code. Stored as E.164 (`+9779812345678`), checked with `libphonenumber-js` on the server, never with your own pattern |
| **File** | A visible button and a drop area (never only dropping). Allowed types and size **before** choosing. Check them in the browser for comfort, on the server for safety. Name, size, preview, progress, cancel, retry, remove. `capture` only if a new photo is the only sensible answer |
| **Picture upload** | The editor and rules in `cms.md` |

Phone photos are 3 to 12 MB, and iPhones may send HEIC. Say what is allowed, or convert on the server.

```ts
// lib/upload.ts
import { ApiError, toError } from './api';

/** fetch cannot report how much of an upload is done. XMLHttpRequest can. */
export function upload<T>(
  path: string, file: File, onProgress: (percent: number) => void, signal?: AbortSignal,
): Promise<T> {
  return new Promise((resolve, reject) => {
    const request = new XMLHttpRequest();
    request.open('POST', `${import.meta.env.VITE_API_URL || ''}/api/v1${path}`);
    request.withCredentials = true;
    request.responseType = 'json';
    request.timeout = 120_000;
    request.upload.onprogress = ({ lengthComputable, loaded, total }) => {
      if (lengthComputable) onProgress(Math.round((loaded / total) * 100));
    };
    request.onload = () => {
      if (request.status < 300) resolve(request.response);
      else reject(toError(path, request.status, request.response));
    };
    request.onerror = request.ontimeout = () => reject(new ApiError(0, 'The connection was lost. Try again.'));
    request.onabort = () => reject(new DOMException('Cancelled', 'AbortError'));
    signal?.addEventListener('abort', () => request.abort(), { once: true });
    const body = new FormData();
    body.append('file', file);
    request.send(body);
  });
}
```

Release previews: `URL.createObjectURL(file)` needs `URL.revokeObjectURL` in the cleanup, or each photo stays in memory.

### 5.4 Things that open

| Component | It must |
|---|---|
| **Modal** | Be a native `<dialog>` opened with `showModal()`, or the one of shadcn/ui. For a short task or a question that cannot wait. A long form is a page. Never a modal over a modal: change its content (only the login window may). Code below |
| **Confirm dialog** | Only where something is lost. Names the thing. The focus starts on the safe button. For very costly steps: type the name. If it can be undone, do it and offer "Undo" for about 10 seconds |
| **Drawer, sheet** | A modal at the edge: filters, menu, details. On a phone from below, with a visible close button (swiping is extra) |
| **Popover, menu** | `popover` attribute or Radix. Closes with Esc, a click outside and after a choice. Focus goes back to its button. Stays inside the screen. A menu holds actions, not form fields |
| **Tooltip** | Extra words only, never needed ones: touch has no hover. Opens on hover **and** focus, closes with Esc, stays while the pointer is on it. For an explanation use a "?" button with a popover |
| **Toast** | Confirms what succeeded, for about 5 seconds, longer for long text, stops on hover and focus. In a container with `role="status"` that is there from the start. **Never the only place of an error**, and no button that is needed. One toast per action, not one per row |
| **Accordion** | `<details>` with `<summary>` (`name` lets only one be open). Closed content is still found by search engines and mostly by Ctrl+F. For questions, not for prices and important rules |
| **Tabs** | Same level, short names, all fit or scroll visibly. `role="tablist"`, arrows move, the open tab is in the address (`?tab=route`). Fields in hidden tabs stay mounted, and a tab with an error is marked. Tabs that change the page are links in a `<nav>` |

```tsx
// components/modal.tsx. Styles: .modal in section 2.3
import { useId, useLayoutEffect, useRef, type ReactNode } from 'react';

/** Mount it to open it, unmount it to close it: {editing && <Modal …/>}. The browser traps and returns the focus. */
export function Modal({ title, onClose, children }: { title: string; onClose: () => void; children: ReactNode }) {
  const ref = useRef<HTMLDialogElement>(null);
  const titleId = useId();
  useLayoutEffect(() => {
    const dialog = ref.current;
    dialog?.showModal();
    dialog?.querySelector<HTMLElement>('[data-autofocus]')?.focus(); // React's autoFocus runs too early, before the dialog is open
    return () => dialog?.close();
  }, []);
  return (
    <dialog
      ref={ref}
      aria-labelledby={titleId}
      className="modal"
      onCancel={(event) => {
        if (event.target !== event.currentTarget) return; // a file input inside also fires "cancel", and it bubbles
        event.preventDefault(); // Esc and Android's back gesture: the parent decides, for example "Leave without saving?"
        onClose();
      }}
      onClose={() => {
        if (!ref.current?.open) onClose(); // the browser closed it by itself (Esc twice)
      }}
    >
      <header className="flex items-center justify-between gap-4">
        <h2 id={titleId}>{title}</h2>
        <button type="button" aria-label="Close" onClick={onClose}>×</button>
      </header>
      {children}
    </dialog>
  );
}
```

What the browser does for you: focus goes in, the rest of the page cannot be reached, Esc closes, focus returns to the button. What it
does not do:

- **Scroll lock:** the `html:has(dialog:modal)` rule in section 2.3. `scrollbar-gutter: stable` prevents the jump when the bar vanishes.
- **First focus** lands on the first button, here Close. Put `data-autofocus` on the first field of a form, or on the safe button of a
  question.
- **Click beside it:** `closedby="any"` for things that only show something. Never for a form: a slip loses the text.
- **Toasts lie under a modal and cannot be clicked**, because the page behind is inert. Show errors of a modal inside it.
- **Back button:** Android's Back closes a `<dialog>` through `onCancel`, an iPhone's swipe leaves the page. When something large opens
  (filters, gallery, detail of a row), put it in the address (`?booking=BK-1024`) with a push. Then Back closes it, and the link can be
  sent.
- **A modal lives only while it is open:** mount it when it opens, so it starts empty each time.
- **After deleting**, the button that opened the dialog may be gone. Put the focus on the heading of the list.

### 5.5 Showing things

| Component | It must |
|---|---|
| **Skeleton** | Have the same size as the content, so nothing jumps. Appear only on the first load. Hidden from screen readers, with `aria-busy` on the region. Under about 300 ms show nothing: a flash looks slower |
| **Spinner** | Only inside a button or a small area. Longer than 10 seconds: progress or steps |
| **Empty, error, no match** | One shared component each, with an action. Never the same text for "nothing there", "nothing found" and "could not load" |
| **Badge** | Word plus colour. The words come from one map `status -> label, colour`, with a fallback for a status the frontend does not know yet |
| **Avatar** | Initials when the picture is missing or fails. Initials by `Intl.Segmenter`, or a Devanagari letter is cut |
| **Breadcrumb** | `<nav aria-label="Breadcrumb">` with `<ol>`, real names, last one `aria-current="page"` and not a link. From the third level on. Short on a phone: only the parent |
| **Pagination** | Section 6 |
| **Carousel** | First ask whether a grid is better: few people go past the first slide. CSS `scroll-snap` in a normal scroll area, so swipe and keyboard work. Buttons 44 px, "2 of 5", part of the next card visible. **No autoplay.** If the owner wants it: a pause button, and it stops on hover, focus and reduced motion. Only the first picture loads at once |
| **Gallery, lightbox** | A modal with arrows, Esc, a counter and alt texts. Loads the neighbours only. Back closes it |
| **Map** | Heavy (often 500 KB or more) and it sets cookies. Show a picture with "Open the map", load on click or near the screen, after consent if needed. Address as text, and a link that opens the phone's map app. No scroll trap: zoom needs two fingers or Ctrl. Fixed height. The same places as a list |
| **Video** | `width` and `height`, `poster`, `preload="none"`, captions. YouTube: a picture with a play button, and the `youtube-nocookie.com` iframe after the click. A background video: `muted playsInline loop`, under about 3 MB, no meaning in it, pause button, a still picture for phones and reduced motion |
| **Chart** | A title that says the finding, units, and the numbers as a table or text. Loaded only on that screen |
| **Rich text from the CMS** | Cleaned HTML in one component with its own styles. Tables scroll inside, pictures have sizes, headings start below the page's own |
| **Announcement bar, popup** | Reserve the height on the server, or the page jumps. Closed = stored. Never over the content of a phone right after opening |
| **Copy button** | Says "Copied" in a live region. The clipboard needs https |

## 6. Tables and lists

### 6.1 Rules

1. **The server pages, sorts, filters and searches.** The browser never loads all rows to filter them. Exception: a list that can never
   pass about 100 short rows, such as roles.
2. **Page, size, sort, search and filters live in the address**, and only there. Reload, Back, a sent link and a second tab all work. A
   copy in `useState` is the classic reason that paging "does nothing".
3. **Rows come complete.** The tour name of a booking is part of the row. **No request per row, no `useQuery` inside a row component**: 50
   rows would send 51 requests. If the API lacks the field, add it to the list answer (`backend.md`, "No queries in a loop (N+1)"). Not
   possible: one batch request `?ids=a,b,c` (at most 100) and a `Map` for the lookup, never `.find()` inside `.map()`.
4. **The request is the same everywhere** (`backend.md`, "Lists and paging"): `page`, `limit`, `search`, named filters
   (`status=new,confirmed`), and `sort=createdAt` or `sort=-createdAt` for descending, only by columns the API lists. The answer has
   `meta: { page, limit, total, totalPages }`. The server adds the id to each sort, or rows repeat and vanish between pages. Default:
   newest first.
5. The key of a row is its `id`. Never the index: after a sort or a delete, ticks and typed text would sit in the wrong row.

### 6.2 What must happen when

| When | Then |
|---|---|
| A filter, the search, the sort or the size changes | Back to page 1 |
| The page number changes | A new step in the history (push). The top of the list comes into view |
| Letters are typed | The address is replaced after 300 ms, no history step per letter |
| Last row of the last page is deleted | Go to the new last page, not to an empty one. Same for an old link to page 9 of 3 |
| `?page=abc`, `?limit=9999` | The default. The API answers 400 to these, to a page above 10,000 and to a search above 100 characters, so never pass them on |
| `total` is 0 | `totalPages` is 0 too: no pager, only the empty text |
| A new page loads | The old rows stay, with a thin bar and `aria-busy`. The next click still works |
| First load | Skeleton rows in the height of real rows |
| No rows at all | "No bookings yet", with the button for the first one |
| No rows with a filter | "Nothing matches", with "Clear filters" |
| Loading fails, rows are there | Keep them, with a banner and "Try again" above |
| Loading fails, nothing there | The error in place of the table, with "Try again" |
| A slow old answer arrives late | It is ignored. The query key belongs to the request, and `signal` cancels it |
| A row was changed or created | The lists are refreshed. New rows that the current filter hides: say "Saved" and link to it |
| Someone else added a row meanwhile | A row may show twice across pages. Acceptable. For a feed use a cursor, and show "3 new" instead of pushing them in |

### 6.3 Pages, "load more" or endless scroll

| Choose | For | Because |
|---|---|---|
| **Pages** (default) | Tables, search results, anything people come back to | Position, total, jump, link, Back |
| **Load more** | Messages, logs, activity, cards on a phone | With a **cursor**: `?cursor=…&limit=20`, answer `meta: { limit, nextCursor }`, `null` at the end. No total, no page 7. The footer stays reachable |
| **Endless scroll** | A feed without an end | With a cursor, and a "Load more" button for the keyboard. Never when there is a footer |

- Public lists need real links (`<a href="?page=2">`), or search engines do not find page 2 (`seo.md`).
- Page size 20, choices 20, 50, 100. Remember a person's choice in the address, and in the profile if the owner asks.
- Show "21–40 of 312". From about 10 pages on add a field "Go to page", or better a filter.
- Above about 100,000 rows the count and high page numbers get slow. Then a cursor, or a total with a ceiling, shown as "10,000+".
- Tabs with numbers ("New 12, Confirmed 40") come from one summary request, not from one list request per tab.

### 6.4 The code

Five shared parts. A new list is its columns and its filters.

```ts
// hooks/use-list-params.ts (React Router. In Next.js: useSearchParams, usePathname and router.push or replace with { scroll: false })
import { useEffect, useEffectEvent, useState } from 'react';
import { useSearchParams } from 'react-router';

const whole = (raw: string | null, fallback: number) => (raw && /^[1-9]\d{0,4}$/.test(raw) ? Number(raw) : fallback);
const MAX_PAGE = 10_000; // the API answers 400 above it
export const SIZES = [20, 50, 100];

/** The address is the only place that holds page, size, sort, search and filters. Nothing here is copied into state. */
export function useListParams<F extends string>(filterKeys: readonly F[]) {
  const [params, setParams] = useSearchParams();
  const limit = whole(params.get('limit'), 20);

  /** Any change goes back to page 1, unless it names a page. */
  const set = (changes: Record<string, string | undefined>, { replace = false } = {}) =>
    setParams((old) => {
      const next = new URLSearchParams(old);
      next.delete('page');
      for (const [key, value] of Object.entries(changes)) {
        if (value) next.set(key, value);
        else next.delete(key);
      }
      if (next.get('page') === '1') next.delete('page');
      return next;
    }, { replace, preventScrollReset: true });

  return {
    page: Math.min(whole(params.get('page'), 1), MAX_PAGE),
    limit: SIZES.includes(limit) ? limit : 20,
    search: (params.get('search') ?? '').slice(0, 100), // the API's limit
    sort: params.get('sort') ?? undefined,
    filters: Object.fromEntries(filterKeys.map((key) => [key, params.get(key) ?? undefined])) as Record<F, string | undefined>,
    isFiltered: ['search', ...filterKeys].some((key) => params.get(key)),
    set,
    clear: () => set(Object.fromEntries(['search', ...filterKeys].map((key) => [key, undefined]))),
  };
}

/** The search box: keeps what is typed, and hands it over 300 ms after the last letter. */
export function useSearchDraft(search: string, commit: (value: string) => void) {
  const [draft, setDraft] = useState(search);
  const [seen, setSeen] = useState(search);
  const [composing, setComposing] = useState(false);
  if (seen !== search) {
    setSeen(search); // Back, or "Clear filters": the box follows the address
    if (draft.trim() !== search) setDraft(search);
  }
  const send = useEffectEvent(() => commit(draft.trim()));
  useEffect(() => {
    if (composing || draft.trim() === search) return;
    const timer = setTimeout(send, 300);
    return () => clearTimeout(timer);
  }, [draft, search, composing]);
  return {
    value: draft,
    maxLength: 100,
    onChange: (event: { target: { value: string } }) => setDraft(event.target.value),
    onCompositionStart: () => setComposing(true), // half-typed नेपाली, 日本語: do not search yet
    onCompositionEnd: () => setComposing(false),
  };
}
```

```ts
// hooks/use-list.ts
import { keepPreviousData, queryOptions, useQuery, useQueryClient } from '@tanstack/react-query';
import { useEffect } from 'react';
import { api, type List, type Query } from '../lib/api';

/** Keys go from wide to narrow, so ['bookings'] refreshes every list and record of bookings. */
export const listQuery = <T>(resource: string, query: Query) =>
  queryOptions({
    queryKey: [resource, 'list', query],
    queryFn: ({ signal }) => api<List<T>>(`/${resource}`, { query, signal }), // signal: an outdated request is cancelled
    placeholderData: keepPreviousData, // the old rows stay while the next page loads
  });

export function useList<T>(resource: string, query: Query & { page: number }, goTo: (page: number) => void) {
  const client = useQueryClient();
  const list = useQuery(listQuery<T>(resource, query));
  const { data, isPlaceholderData } = list;
  const last = data?.meta.totalPages ?? 0;
  const pastEnd = !isPlaceholderData && last > 0 && query.page > last; // the last row of the last page was deleted, or an old link

  useEffect(() => {
    if (pastEnd) goTo(last);
  }, [pastEnd, last]); // eslint-disable-line react-hooks/exhaustive-deps -- goTo is new on every render

  useEffect(() => {
    if (!isPlaceholderData && query.page < last) void client.prefetchQuery(listQuery<T>(resource, { ...query, page: query.page + 1 }));
  }, [isPlaceholderData, last, JSON.stringify(query)]); // eslint-disable-line react-hooks/exhaustive-deps -- compared by content

  return { ...list, isFirstLoad: list.isPending || pastEnd, isUpdating: list.isFetching && !list.isPending };
}
```

```ts
// hooks/use-more.ts: "Load more". The button shows while hasNextPage is true, and does nothing while isFetchingNextPage
import { useInfiniteQuery } from '@tanstack/react-query';
import { api, type CursorList, type Query } from '../lib/api';

/** "Load more" with a cursor. New filters are a new key, so they start again without a cursor. */
export function useMore<T extends { id: string }>(resource: string, query: Query) {
  const list = useInfiniteQuery({
    queryKey: [resource, 'more', query],
    queryFn: ({ pageParam, signal }) => api<CursorList<T>>(`/${resource}`, { query: { ...query, cursor: pageParam }, signal }),
    initialPageParam: undefined as string | undefined,
    getNextPageParam: (last) => last.meta.nextCursor ?? undefined, // null: the end
  });
  return { ...list, rows: list.data?.pages.flatMap((page) => page.data) };
}
```

```tsx
// components/pagination.tsx
import type { Meta } from '../lib/api';
import { SIZES } from '../hooks/use-list-params';

/** 1 … 4 5 6 … 20. `null` is a gap. */
export function pageNumbers(page: number, last: number): (number | null)[] {
  const shown = [...new Set([1, page - 1, page, page + 1, last])].filter((p) => p >= 1 && p <= last).sort((a, b) => a - b);
  return shown.flatMap((p, i) => {
    const gap = p - (shown[i - 1] ?? 0);
    return gap === 2 ? [p - 1, p] : gap > 2 ? [null, p] : [p];
  });
}

export function Pagination({ meta, onPage, onLimit }: { meta: Meta; onPage: (page: number) => void; onLimit: (limit: number) => void }) {
  const { page, limit, total, totalPages } = meta;
  if (total === 0) return null;
  return (
    <div className="flex flex-wrap items-center justify-between gap-4">
      <p>{(page - 1) * limit + 1}–{Math.min(page * limit, total)} of {total.toLocaleString('en-GB')}</p>
      <label>
        Rows per page{' '}
        <select value={limit} onChange={(event) => onLimit(Number(event.target.value))}>
          {SIZES.map((size) => <option key={size}>{size}</option>)}
        </select>
      </label>
      {totalPages > 1 && (
        <nav aria-label="Pages" className="flex flex-wrap gap-1">
          <button type="button" disabled={page <= 1} onClick={() => onPage(page - 1)}>Previous</button>
          {pageNumbers(page, totalPages).map((p, i) =>
            p === null ? <span key={`gap-${i}`} aria-hidden="true">…</span> : (
              <button
                key={p} type="button" aria-label={`Page ${p}`}
                aria-current={p === page ? 'page' : undefined} onClick={() => onPage(p)}
              >
                {p}
              </button>
            ))}
          <button type="button" disabled={page >= totalPages} onClick={() => onPage(page + 1)}>Next</button>
        </nav>
      )}
    </div>
  );
}
```

```tsx
// components/data-table.tsx. Use the project's own Button, Checkbox and Skeleton. The behaviour is what matters here
import type { ReactNode } from 'react';

export interface Column<T> {
  key: string;
  header: string;
  cell: (row: T) => ReactNode;
  sort?: string; // the name the API sorts by
  numeric?: boolean;
  width?: string;
}

interface Props<T> {
  caption: string;
  columns: Column<T>[];
  rows: T[] | undefined;
  rowName: (row: T) => string; // "BK-1024, Maya Rai": names the row for screen readers and questions
  sort?: string; // "startDate" or "-startDate"
  onSort: (sort: string) => void;
  selected: ReadonlySet<string>;
  onSelect: (ids: ReadonlySet<string>) => void;
  isFirstLoad: boolean;
  isUpdating: boolean;
  error: Error | null;
  onRetry: () => void;
  isFiltered: boolean;
  onClear: () => void;
  empty: ReactNode; // "No bookings yet" and the button that makes the first one
}

export function DataTable<T extends { id: string }>(props: Props<T>) {
  const { caption, columns, rows, rowName, sort, onSort, selected, onSelect } = props;
  const { isFirstLoad, isUpdating, error, onRetry, isFiltered, onClear, empty } = props;
  const failed = error && (
    <div role="alert" className="flex items-center gap-4 border p-4">
      <p>{rows ? 'These rows may be out of date. ' : ''}{error.message}</p>
      <button type="button" onClick={onRetry}>Try again</button>
    </div>
  );
  if (!rows && failed) return failed;
  if (!isFirstLoad && rows?.length === 0)
    return isFiltered ? (
      <div className="p-12 text-center">
        <p>Nothing matches these filters.</p>
        <button type="button" onClick={onClear}>Clear filters</button>
      </div>
    ) : <div className="p-12 text-center">{empty}</div>;

  const onPage = rows?.map((row) => row.id) ?? [];
  const picked = onPage.filter((id) => selected.has(id)).length;
  const toggle = (ids: string[], on: boolean) => {
    const next = new Set(selected);
    for (const id of ids) if (on) next.add(id); else next.delete(id);
    onSelect(next);
  };

  return (
    <>
      {failed}
      {/* tabIndex: a keyboard can scroll it sideways. relative: positioned children stay inside the scroll box. */}
      <div className="relative overflow-x-auto" role="region" aria-label={caption} tabIndex={0} aria-busy={isFirstLoad || isUpdating}>
        {isUpdating && <div className="absolute inset-x-0 top-0 h-0.5 animate-pulse bg-current motion-reduce:animate-none" />}
        <table className="w-full min-w-3xl text-left">
          <caption className="sr-only">{caption}</caption>
          <thead>
            <tr>
              <th scope="col" className="w-12">
                <input
                  type="checkbox"
                  aria-label="Select all rows on this page"
                  checked={picked > 0 && picked === onPage.length}
                  ref={(box) => { if (box) box.indeterminate = picked > 0 && picked < onPage.length; }}
                  onChange={(event) => toggle(onPage, event.target.checked)}
                />
              </th>
              {columns.map((column) => {
                const direction = sort === column.sort ? 'ascending' : sort === `-${column.sort}` ? 'descending' : undefined;
                return (
                  <th
                    key={column.key} scope="col" aria-sort={direction}
                    style={{ width: column.width }} className={column.numeric ? 'text-right' : undefined}
                  >
                    {column.sort ? (
                      <button type="button" onClick={() => onSort(direction === 'ascending' ? `-${column.sort}` : column.sort!)}>
                        {column.header}{' '}
                        <span aria-hidden="true">{direction ? { ascending: '↑', descending: '↓' }[direction] : '↕'}</span>
                      </button>
                    ) : column.header}
                  </th>
                );
              })}
            </tr>
          </thead>
          <tbody>
            {isFirstLoad
              ? Array.from({ length: 8 }, (_, i) => (
                  <tr key={i} aria-hidden="true">
                    <td colSpan={columns.length + 1}>
                      <div className="my-3 h-5 animate-pulse rounded bg-current/10 motion-reduce:animate-none" />
                    </td>
                  </tr>
                ))
              : rows?.map((row) => (
                  <tr key={row.id} data-selected={selected.has(row.id) || undefined}>
                    <td>
                      <input
                        type="checkbox" aria-label={`Select ${rowName(row)}`} checked={selected.has(row.id)}
                        onChange={(event) => toggle([row.id], event.target.checked)}
                      />
                    </td>
                    {columns.map((column) => (
                      <td key={column.key} className={column.numeric ? 'text-right whitespace-nowrap tabular-nums' : 'wrap-anywhere'}>
                        {column.cell(row) ?? '–'}
                      </td>
                    ))}
                  </tr>
                ))}
          </tbody>
        </table>
      </div>
    </>
  );
}
```

```tsx
// A whole list screen
import { useMutation, useQueryClient } from '@tanstack/react-query';
import { useState } from 'react';
import { DataTable, type Column } from './components/data-table';
import { Modal } from './components/modal';
import { Pagination } from './components/pagination';
import { useList } from './hooks/use-list';
import { useListParams, useSearchDraft } from './hooks/use-list-params';
import { useToggle } from './hooks/use-toggle';
import { api } from './lib/api';
import { formatDay, formatMoney } from './lib/format';

interface Booking {
  id: string; reference: string; guest: string; startDate: string; total: string; currency: string; isActive: boolean;
  tour: { id: string; title: string }; // comes with the row: no request per row
}

const COLUMNS: Column<Booking>[] = [
  { key: 'reference', header: 'Reference', width: '8rem', cell: (b) => b.reference },
  { key: 'guest', header: 'Guest', sort: 'guest', cell: (b) => b.guest },
  { key: 'tour', header: 'Tour', cell: (b) => b.tour.title },
  { key: 'startDate', header: 'Starts', sort: 'startDate', cell: (b) => formatDay(b.startDate) },
  { key: 'total', header: 'Total', sort: 'total', numeric: true, cell: (b) => formatMoney(b.total, b.currency) },
];

export function BookingsPage() {
  const list = useListParams(['status']);
  const { page, limit, sort, search, filters } = list;
  const box = useSearchDraft(search, (value) => list.set({ search: value }, { replace: true })); // replace: no Back step per word
  const query = useList<Booking>('bookings', { page, limit, sort, search, ...filters }, (to) =>
    list.set({ page: String(to) }, { replace: true }));

  const view = JSON.stringify([search, filters]);
  const [picked, setPicked] = useState({ view, ids: new Set() as ReadonlySet<string> });
  const selected = picked.view === view ? picked.ids : new Set<string>(); // kept across pages, dropped when the filters change

  const client = useQueryClient();
  const toggle = useToggle('bookings');
  const remove = useMutation({
    mutationFn: (ids: string[]) => api('/bookings/bulk-delete', { method: 'POST', body: { ids } }), // one request, not one per row
    onSuccess: () => {
      setPicked({ view, ids: new Set() });
      return client.invalidateQueries({ queryKey: ['bookings'] });
    },
  });
  const [asking, setAsking] = useState(false);
  const count = selected.size === 1 ? '1 booking' : `${selected.size} bookings`;

  return (
    <>
      <h1>Bookings</h1>
      <input type="search" aria-label="Search bookings" {...box} />
      <label>
        Status{' '}
        <select value={filters.status ?? ''} onChange={(event) => list.set({ status: event.target.value })}>
          <option value="">All</option>
          <option value="new">New</option>
        </select>
      </label>
      <p role="status">{query.data && !query.isUpdating ? `${query.data.meta.total} bookings` : ''}</p>
      {selected.size > 0 && (
        <p>
          {selected.size} selected <button type="button" onClick={() => setAsking(true)}>Delete…</button>
        </p>
      )}
      {toggle.error && <p role="alert">Not changed. {toggle.error.message}</p>}
      <DataTable
        caption="Bookings"
        columns={[...COLUMNS, {
          key: 'show', header: 'Shown', cell: (b) => (
            <input
              type="checkbox" role="switch" aria-label={`Show ${b.reference}`}
              checked={b.isActive} onChange={() => toggle.mutate(b.id)}
            />
          ),
        }]}
        rows={query.data?.data}
        rowName={(b) => `${b.reference}, ${b.guest}`}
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
        empty={<p>No bookings yet</p>}
      />
      {query.data && (
        <Pagination
          meta={query.data.meta}
          onPage={(to) => list.set({ page: String(to) })}
          onLimit={(size) => list.set({ limit: String(size) })}
        />
      )}
      {asking && (
        <Modal title={`Delete ${count}?`} onClose={() => setAsking(false)}>
          <p>You can restore them for 30 days.</p>
          {remove.error && <p role="alert">{remove.error.message}</p>}
          <button type="button" data-autofocus onClick={() => setAsking(false)}>Keep them</button>
          <button
            type="button" disabled={remove.isPending}
            onClick={() => remove.mutate([...selected], { onSuccess: () => setAsking(false) })}
          >
            Delete {count}
          </button>
        </Modal>
      )}
    </>
  );
}
```

Call `set` once with all changes. Two calls in the same moment overwrite each other, because both start from the same address. TanStack
Table is worth it when people resize, reorder, pin or hide columns. For the rest it adds words, not function.

### 6.5 How it looks

| Matter | Rule |
|---|---|
| Columns | Only what people compare or search by, 5 to 7. The rest is in the detail. The most important one first, it links to the record |
| Widths | Fixed for dates, status, numbers and actions, the text column takes the rest. Widths do not change between pages |
| Alignment | Text left, numbers right with `tabular-nums` and the same number of decimals. The header aligns like its column |
| Long text | Names wrap. Notes: `line-clamp-2`, and the full text in the detail. A tooltip is not enough on touch |
| Empty cell | "–", never `null` or 0 |
| Row height | 44 to 52 px, a compact choice only for daily heavy use. Lines between rows, no stripes and lines together |
| Header | Sticky when a table is longer than the screen. `position: sticky` works against the nearest scroll box: give that box a `max-height`, or it does not stick |
| Sort | Arrow and `aria-sort`. Click: up, then down. Only columns that the API sorts, by an allow-list with an index |
| Actions | At the right, same order everywhere, at most 3 visible, the rest in a menu. Each names its row for screen readers |
| Click on a row | A comfort on top of the link in the first cell. It must not break text selection, ticks or buttons |
| Totals | From the server, for **all** matching rows. A sum of the visible page is wrong, or is labelled "this page" |
| Active filters | Visible as chips that can be removed, with the count |

**On a phone:** a table that people compare scrolls sideways inside its own box, with the first column sticky. A list where each row
stands alone (bookings, messages) becomes cards with the 3 or 4 facts that matter. Never both in the HTML at once: ids and screen readers
see everything twice.

### 6.6 Selecting and bulk actions

- Ticks stay when the page changes and vanish when the filters change. The bar shows "7 selected" and "Clear".
- The tick in the header takes this page. Then offer "Select all 312 that match". That sends the **filters**, not 312 ids: `{ filter: {…},
  except: [ids unticked], expected: 312 }`. A 409 means that the list has changed: show it again and ask again.
- One request for the whole action: `POST /bookings/bulk-delete` with `{ ids }`, 1 to 500, in one transaction. Above about 1,000 rows it
  is a job with progress.
- All or nothing is the default. If single rows may fail, the answer is `{ data: { done, failed: [{ id, message }] } }`. Then say "9
  deleted, 2 kept because they have bookings", with the names. The failed ones stay ticked.
- The question before it says the number and the result. After it: empty selection, refresh, focus on the list.

### 6.7 Order by hand

Dragging also has "Move up", "Move down" and "Move to position" (WCAG 2.5.7). Send the new order once, not one request per row. Off while
a search or another sort is active, with the reason. A list that is longer than one page still needs a way: "Move to position 140".

### 6.8 Export

- The **server** makes the file, with the filters of the screen and the same permission check. A browser that fetches all pages in
  parallel hits the rate limit, and misses rows that change meanwhile.
- The button says how many rows come: "Export 312 bookings". It is a link to the file, or a button that is busy until the file is there.
- Above about 50,000 rows or 10 seconds: a background job and a link that ends after 24 hours.
- How the file is made (UTF-8 for Excel, formulas in cells, audit log): `backend.md`, "Exports".

### 6.9 Long lists

| Visible rows | Do |
|---|---|
| Up to about 200 | Nothing. Measure before you optimise |
| Some hundred, simple | `content-visibility: auto; contain-intrinsic-size: auto 48px` on each block. One line of CSS, and Ctrl+F still works |
| Thousands in one view | TanStack Virtual. Needs `aria-rowcount` and `aria-rowindex`, breaks Ctrl+F and print, and loses focus when the row leaves the screen. Paging is usually better |

A filter over many cards in the browser: `useDeferredValue` keeps typing smooth.

## 7. Data and requests

Component -> custom hook -> API function -> API client. No `fetch` or `axios` inside a component. Filters and pages live in the address,
server data in the query cache, form text in the form, the rest in `useState`. Never copy server data into `useState` or a store.

### 7.1 Where to fetch

| Data | Fetch it |
|---|---|
| Public content of a Next.js site | Server Component with `'use cache'` (section 8) |
| Personal data on a Next.js page | Server Component inside `<Suspense>`, without a shared cache |
| CMS, dashboard, anything behind a login in a SPA | TanStack Query in a custom hook |
| Reacts to typing or polls | TanStack Query, in the browser |
| Needed only after a click | On the click. Prefetch on hover or focus if it feels slow |

An existing project keeps its library (RTK Query, SWR). The rules are the same. Do not write a store, thunk and hook by hand per list.

### 7.2 No waterfalls, no requests in loops

| Pattern | Why it is slow | Instead |
|---|---|---|
| `for (const id of ids) await get(id)` | 20 requests of 100 ms = 2 s | One request for all ids. If there is none: `Promise.all`, at most about 6 at once |
| `await a(); await b();` that do not need each other | Times add up | `const [x, y] = await Promise.all([a(), b()])` |
| Parent fetches, draws the child, the child fetches | Each level waits for the one above | Fetch both in the parent or the route loader, or one endpoint that returns the page |
| `useQuery` in each row or card | One request per row | The list brings it (section 6.1) |
| Three lists for one dashboard number | Loads rows to count them | One summary endpoint with counts |
| The same read in five components | | The same query key: one request. On the server: `'use cache'`, or `cache()` from React |
| Lazy component that fetches after its code arrives | Code, then data | Start the data in the event that opens it |

`Promise.all` fails as a whole. Where one part may be missing, use `Promise.allSettled` and draw that part's own error. **Check it:** open
the network tab, reload, and count. A screen needs about 1 to 6 API requests, and that number does not grow with the rows.

### 7.3 The client

One file knows the address, the cookie, the timeout and the error shape. Everything else calls it. The env variable holds the origin only.

```ts
// lib/api.ts
export class ApiError extends Error {
  constructor(
    readonly status: number, // 0: no answer (offline, timeout)
    message: string,
    readonly fields: { field: string; message: string }[] = [],
    readonly retryAfter?: number, // seconds, on a 429
    readonly code?: string, // such as 'sold_out': act on this, never on the message
  ) {
    super(message);
  }
}

export interface Meta { page: number; limit: number; total: number; totalPages: number }
export interface List<T> { data: T[]; meta: Meta }
export interface CursorList<T> { data: T[]; meta: { limit: number; nextCursor: string | null } }
export type Query = Record<string, string | number | boolean | undefined>;

interface Options {
  method?: string; body?: unknown; query?: Query; headers?: Record<string, string>; signal?: AbortSignal; timeout?: number;
}
const BASE = `${import.meta.env.VITE_API_URL || ''}/api/v1`;

let sessionEnded = () => {};
/** What happens on a 401: the login window opens. Returns the cleanup for an effect. */
export function onSessionEnd(handler: () => void) {
  sessionEnded = handler;
  return () => { sessionEnded = () => {}; };
}

interface ErrorBody { message?: string; code?: string; errors?: { field: string; message: string }[]; correlationId?: string }

/** A refused answer as one error. Under /auth/ a 401 means a wrong password, everywhere else the session is over. */
export function toError(path: string, status: number, body: ErrorBody | null, retryAfter?: number): ApiError {
  if (status === 401 && !path.startsWith('/auth/')) {
    sessionEnded();
    return new ApiError(401, 'Your session has ended. Log in, then try again.');
  }
  const reference = body?.correlationId ? ` (reference ${body.correlationId})` : '';
  const message = status < 500 && body?.message ? body.message : `Something went wrong on our side. Try again.${reference}`;
  return new ApiError(status, message, body?.errors, retryAfter, body?.code);
}

/** The only place that calls fetch. `path` starts after /api/v1. */
export async function api<T>(path: string, options: Options = {}): Promise<T> {
  const { method = 'GET', body, query = {}, headers, signal, timeout = 30_000 } = options; // longer than the proxy's 25 s
  const search = new URLSearchParams();
  for (const [key, value] of Object.entries(query)) {
    if (value !== undefined && value !== '') search.set(key, String(value));
  }
  const limit = AbortSignal.timeout(timeout);
  let response: Response;
  try {
    response = await fetch(`${BASE}${path}${search.size ? `?${search}` : ''}`, {
      method,
      credentials: 'include',
      headers: { ...(body === undefined ? {} : { 'Content-Type': 'application/json' }), ...headers },
      body: body === undefined ? undefined : JSON.stringify(body),
      signal: signal ? AbortSignal.any([signal, limit]) : limit,
    });
  } catch (error) {
    if (signal?.aborted) throw error; // cancelled on purpose: not a failure to show
    throw new ApiError(0, limit.aborted ? 'The server is not answering. Try again.' : 'No connection. Check your internet and try again.');
  }
  if (response.status === 204) return undefined as T;
  const json = await response.json().catch(() => null); // a proxy may answer with an HTML page
  if (!response.ok) throw toError(path, response.status, json, Number(response.headers.get('Retry-After')) || undefined);
  if (json === null) throw new ApiError(response.status, 'The server sent an answer we could not read.');
  return json as T;
}
```

```ts
// lib/query-client.ts
import { QueryClient } from '@tanstack/react-query';
import { ApiError } from './api';

/** Only failures that may heal by themselves: no answer, 5xx, 429. Never 400, 401, 403, 404, 409. */
export const mayRetry = (count: number, error: Error) =>
  count < 2 && error instanceof ApiError && (error.status === 0 || error.status === 429 || error.status >= 500);

export function createQueryClient() {
  return new QueryClient({
    defaultOptions: {
      queries: {
        staleTime: 30_000, // the library's default is 0: a refetch on every mount and window focus
        networkMode: 'always', // the default waits silently while offline: a skeleton that never ends
        retry: mayRetry,
        retryDelay: (attempt, error) =>
          error instanceof ApiError && error.retryAfter ? error.retryAfter * 1000 : Math.min(1000 * 2 ** attempt, 30_000),
      },
      mutations: { networkMode: 'always', retry: false }, // by default it waits offline and sends by surprise later
    },
  });
}
```

- **Types come from the API**, not from memory: generate them from Swagger (`openapi-typescript`), or share a package. Same field names as
  the response classes (`backend.md`, "Payloads"). Check with zod where a wrong shape would break a public page or money.
- **Expect missing data:** `list[0]` of an empty list is `undefined`. Switch on `noUncheckedIndexedAccess` and the compiler tells you.
- **Session over in the middle of work:** the login window below opens over the screen. The form behind it stays as it is, and the person
  presses Save again after the login. Nothing is sent by itself: another person may have logged in. If the user id in the answer is another
  one, call `queryClient.clear()` and go to the start page.
- A wrong **current** password on the profile is a 400, not a 401 (`security.md`), or the login window would open.
- `code` in an error is for acting on it: `sold_out` offers other dates. Never compare the text of `message`.
- CSRF: the browser sends `Origin` by itself, and the API checks it (`security.md`). Nothing to do here.

```tsx
// components/login-window.tsx
import { useMutation, useQueryClient } from '@tanstack/react-query';
import { useEffect, useState } from 'react';
import { api, onSessionEnd } from '../lib/api';
import { Field } from './field';
import { Modal } from './modal';

/** Once, beside the router. It opens over whatever is on the screen, so an open form keeps its text. */
export function LoginWindow() {
  const [open, setOpen] = useState(false);
  const client = useQueryClient();
  useEffect(() => onSessionEnd(() => setOpen(true)), []);
  const login = useMutation({
    mutationFn: (form: FormData) =>
      api('/auth/login', { method: 'POST', body: { email: form.get('email'), password: form.get('password') } }),
    onSuccess: () => {
      setOpen(false);
      return client.invalidateQueries(); // the reads that failed meanwhile. A failed save is sent by the person, with Save
    },
  });
  if (!open) return null;
  return (
    <Modal title="Log in to go on" onClose={() => setOpen(false)}>
      <p>Your session has ended. What you typed is still here.</p>
      <form
        className="grid gap-4"
        onSubmit={(event) => {
          event.preventDefault();
          if (!login.isPending) login.mutate(new FormData(event.currentTarget));
        }}
      >
        <Field label="Email"><input name="email" type="email" autoComplete="username" required data-autofocus /></Field>
        <Field label="Password"><input name="password" type="password" autoComplete="current-password" required /></Field>
        {login.error && <p role="alert">{login.error.message}</p>}
        <button type="submit" aria-disabled={login.isPending}>{login.isPending ? 'Logging in…' : 'Log in'}</button>
      </form>
    </Modal>
  );
}
```

**Only with access and refresh tokens.** The default is a plain server session (`security.md`): no refresh route, and this file does
not exist. With two tokens, `api.ts` calls `fetchWithRefresh` where it calls `fetch`, and the rest stays. Uploads do not go through
`fetch`: read
`/bookings?limit=1` or another small address first, so the token is fresh.

```ts
// lib/refresh.ts
let refreshing: Promise<boolean> | undefined;

/** One refresh for all requests that get a 401 at the same time, and one tab after the other: a refresh token works once. */
const refresh = (base: string) =>
  (refreshing ??= (async () => {
    const ask = () => fetch(`${base}/auth/refresh`, { method: 'POST', credentials: 'include', signal: AbortSignal.timeout(10_000) });
    const answer = await (navigator.locks ? navigator.locks.request('refresh', ask) : ask()).catch(() => null);
    return answer?.ok ?? false;
  })().finally(() => { refreshing = undefined; }));

/** Like fetch. After a 401 it renews the access token and asks once more. */
export async function fetchWithRefresh(url: string, init: RequestInit): Promise<Response> {
  const response = await fetch(url, init);
  if (response.status !== 401 || url.includes('/auth/')) return response;
  return (await refresh(url.slice(0, url.indexOf('/api/v1') + 7))) ? fetch(url, init) : response;
}
```

### 7.4 What each error does

| Status | On the screen | Retry by itself |
|---|---|---|
| No answer, timeout | "No connection" or "not answering", with "Try again". Typed text stays | Reads yes, writes no |
| 400 | The message under each field, the rest above the button | No |
| 401 | Session over: a login window **over** the screen, then go on. On the login page itself it means a wrong password | No |
| 403 | "Your role does not allow this", and who can. Better: do not show the action | No |
| 404 | Record: a not-found screen with the way back. In a list after a delete: refresh | No |
| 409 | What conflicts: "This address is taken", "Changed by Maya at 14:05", with a choice | No |
| 413, 415 | Allowed size and types | No |
| 422 | The `Idempotency-Key` was used for other content: say it was not sent, make a new key, let the person press again | No |
| 429 | "Too many tries. Wait 30 seconds", from `Retry-After` | Reads, after that time |
| 500 and above | "The fault is ours", with the reference (`correlationId`), so that support can find it | Reads, twice, with growing waits |

Never show the text of a 500 or a stack trace. Never swallow an error: an empty `catch` turns a failure into "0 bookings". A count that
failed is "–".

### 7.5 TanStack Query

| Matter | Rule |
|---|---|
| Defaults of the library | `staleTime` 0, `gcTime` 5 minutes, 3 retries, refetch on mount, focus and reconnect. Set your own as above |
| `staleTime` | 30 s for lists, 5 minutes for lookups (regions, roles), 0 for seats and money, `Infinity` for what never changes in a session |
| Keys | `[resource, 'list', params]`, `[resource, 'detail', id]`. Everything the request depends on is in the key. One factory per resource, no keys typed by hand |
| First load or update | `isPending` = no data yet: skeleton. `isFetching` with data: thin bar. Never a skeleton over data that is there |
| Data and error together | After a failed refresh `data` is still there. Check `data` before `error`, or a full screen turns into an error |
| `enabled` | For what depends on another value: `enabled: id !== undefined`. With `enabled: false` it stays `isPending` for ever: use `isLoading` for the skeleton |
| After a change | `invalidateQueries({ queryKey: ['bookings'] })` refreshes lists and details. Also the things it touches: counts, dashboard, the tour's free seats. Return the promise, so the button stays busy until the list is fresh |
| Detail from a list | `placeholderData` from the list row shows title and picture at once, while the full record loads |
| Prefetch | The next page, and the detail on hover. Not a whole menu |
| Selecting | `select` for a part of the data, so that a component redraws only when that part changes |
| Polling | `refetchInterval: 60_000` for inbox and counts, 5 s for a running job, and stop when it is done. It pauses in a hidden tab. Seconds matter for many people: server-sent events |
| **Logout** | `queryClient.clear()`, and leave the page. Otherwise the next person on this computer sees the old data |
| Development | StrictMode mounts twice, so a cancelled first request is normal there. Judge request counts on a production build |

### 7.6 Changes that show at once

Only for small, likely and reversible changes: show switch, favourite, order, read mark. **Never** for payments, bookings, sending or
deleting for ever.

```ts
// hooks/use-toggle.ts
import { useMutation, useQueryClient } from '@tanstack/react-query';
import { api, type List } from '../lib/api';

/** The show switch moves at once, and moves back with a message if the API refuses. */
export function useToggle(resource: string) {
  const client = useQueryClient();
  const lists = [resource, 'list'];
  return useMutation({
    mutationFn: (id: string) => api(`/${resource}/${id}/toggle`, { method: 'PATCH' }),
    onMutate: async (id) => {
      await client.cancelQueries({ queryKey: lists }); // a running read must not overwrite the new state
      const before = client.getQueriesData<List<{ id: string; isActive: boolean }>>({ queryKey: lists });
      client.setQueriesData<List<{ id: string; isActive: boolean }>>({ queryKey: lists }, (old) =>
        old && { ...old, data: old.data.map((row) => (row.id === id ? { ...row, isActive: !row.isActive } : row)) });
      return { before };
    },
    onError: (_error, _id, saved) => saved?.before.forEach(([key, data]) => client.setQueryData(key, data)),
    onSettled: () => client.invalidateQueries({ queryKey: [resource] }),
  });
}
```

A failed one moves back **and says so**. Quick double clicks on one switch: send the wanted value (`isActive: true`), or lock that switch
while it runs, because two toggles in the wrong order end wrong.

### 7.7 Offline

- A visible line "No connection. Your text is kept" on forms people fill for minutes. `navigator.onLine === true` does not prove a
  connection: the failed request does.
- Nothing is queued to be sent later unless the owner asks for it. A booking that goes out an hour later is a surprise.

## 8. Next.js App Router

### 8.1 Server and client

- **Server Components by default.** `'use client'` goes on the smallest part that needs state, events or browser functions: the button,
  not the page.
- Everything that a client file imports is sent to the browser. A server part goes into a client part as `children`.
- **Props to a client component travel in the HTML**, twice for text that is also drawn. Pass the 5 fields the card draws, not the whole
  record of the CMS. This is also how private fields leak.
- Props must be serialisable: no functions (except Server Actions), no class instances.
- `import 'server-only'` at the top of each file with secrets, tokens or server reads. Then a wrong import fails the build.
- Server Components read the API directly, never through your own route handler: that is one more trip.
- **`proxy.ts` is not a lock.** Checks there have been skipped with one header (CVE-2025-29927). Permission is checked where the data is
  read.
- Security releases of Next.js and React go in the same day: a hole in Server Components let strangers run code (CVE-2025-55182).
- Server Actions and route handlers are **public endpoints**: check login, permission and input inside each one, every time.
- `params` and `searchParams` are promises. `middleware.ts` is called `proxy.ts` since version 16.

### 8.2 Caching, version 16

```ts
// next.config.ts
import type { NextConfig } from 'next';
const config: NextConfig = { cacheComponents: true, partialPrefetching: true, reactCompiler: true };
// With the redirects of seo.md in proxy.ts, add skipTrailingSlashRedirect: true. Otherwise an old address needs two hops.
export default config;
```

`cacheComponents` is the current model: everything is fresh on each request unless it says `'use cache'`. `reactCompiler` needs the
package `babel-plugin-react-compiler`. The old switches (`dynamic`, `revalidate`, `fetchCache`) belong to the old model. Do not mix them.

```ts
// lib/cms.ts: the only file that reads the CMS
import 'server-only';
import { cacheLife, cacheTag } from 'next/cache';

const API = `${process.env.API_INTERNAL_URL || 'http://localhost:8000'}/api/v1`; // ||: an empty value means "not set"

/** Refreshed each minute, in case a call from the API gets lost. Kept for 30 days, so an outage shows the last good page. */
const LIFE = { stale: 300, revalidate: 60, expire: 2_592_000 };

/** null: it does not exist. Throws: the API is down, so the last good page stays. */
async function read<T>(path: string): Promise<T | null> {
  const response = await fetch(`${API}${path}`, {
    cache: 'no-store', // 'use cache' is the only cache
    headers: { 'x-internal-token': process.env.INTERNAL_API_TOKEN ?? '' }, // all visitors read from one address: no rate limit for us
    signal: AbortSignal.timeout(5000),
  });
  if (response.status === 404) return null;
  if (!response.ok) throw new Error(`${path} answered ${response.status}`);
  const { data } = (await response.json()) as { data?: T };
  if (data === undefined) throw new Error(`${path} answered without data`);
  return data;
}

export interface TourCard { id: string; slug: string; title: string }
export interface Tour extends TourCard { departsAt: string }

export async function getTours() {
  'use cache';
  cacheTag('tours'); // the API expires this tag after each save
  cacheLife(LIFE);
  return (await read<TourCard[]>('/tours/public?limit=100')) ?? []; // the API's maximum. More than 100: read page after page
}

export async function getTour(slug: string) {
  'use cache';
  cacheTag('tours', `tour:${slug}`);
  cacheLife(LIFE);
  return read<Tour>(`/tours/public/${encodeURIComponent(slug)}`);
}
```

| Piece | Know |
|---|---|
| Key | Function, arguments and used outer values. Pass `slug`, not the whole `params` promise |
| Not inside `'use cache'` | `cookies()`, `headers()`, `searchParams`. Read them outside, pass the value in. **Never cache personal data under a shared key** |
| `cacheLife` | Always write it. Presets: `minutes` (refresh 1 min, gone after 1 h), `hours` (1 h, 1 day), `days` (1 day, 1 week), `max` (30 days, 1 year). `stale` is the browser's part, 5 minutes in all of these |
| `seconds`, or `expire` under 5 minutes | Is not prerendered: a hole that needs `<Suspense>`. `stale` under 5 minutes leaves the prefetched shell |
| Errors | A custom error class does not survive the cache: `instanceof` fails outside. Return `null` or `{ ok: false }` for what is expected, throw for what is broken |
| `fetch` inside | `cache: 'no-store'`, or there are two caches and a save clears only one |
| `revalidateTag(tag, { expire: 0 })` | In a route handler, called by the API after a save. The next visitor waits for the new text |
| `revalidateTag(tag, 'max')` | The next visitor still gets the old text, the refresh runs behind. One argument alone is deprecated |
| `updateTag(tag)` | Only in Server Actions: the person sees the own change at once |
| `refresh()` | Only in Server Actions: draws the uncached parts of this page again |
| Several copies of the site | Each has its own cache. They need a shared cache handler |

**What an outage does (tested):** with refresh by time, a failed read keeps the last good page until `expire`, which is why the code sets
30 days. After `{ expire: 0 }` the old page is gone: if the API fails right then, visitors get the error page. So the API calls it only
after a successful save. Where a wrong minute is better than an error page, use `'max'`.

### 8.3 Suspense and streaming

- What is static or cached is drawn at once. What depends on the request (cookies, `searchParams`, unknown `params`, `useSearchParams` in
  the browser) goes in a small component inside `<Suspense>`. Pass the promise down, and `await` it inside the boundary.
- One boundary per part that may arrive on its own, not one around the page. The fallback has the size of the content.
- Heading and main picture stay outside, so that LCP does not wait for a slow list.
- `loading.tsx` is a boundary around the whole page. Use it only where the whole page waits.
- The proxy server must not buffer: Nginx needs `X-Accel-Buffering: no` or `proxy_buffering off` for streaming.

```tsx
// app/tours/[slug]/page.tsx
import type { Metadata } from 'next';
import { notFound } from 'next/navigation';
import { Suspense } from 'react';
import { LocalTime } from '@/components/local-time';
import { getTour, getTours } from '@/lib/cms';

export async function generateStaticParams() {
  const tours = await getTours();
  return tours.length > 0 ? tours.map(({ slug }) => ({ slug })) : [{ slug: '__none__' }]; // an empty list fails the build
}

export async function generateMetadata({ params }: PageProps<'/tours/[slug]'>): Promise<Metadata> {
  const tour = await getTour((await params).slug);
  return { title: tour?.title ?? 'Tour not found' };
}

export default function Page({ params }: PageProps<'/tours/[slug]'>) {
  return (
    <Suspense fallback={<p>Loading…</p>}>
      <TourPage params={params} />
    </Suspense>
  );
}

async function TourPage({ params }: Pick<PageProps<'/tours/[slug]'>, 'params'>) {
  const [tour, others] = await Promise.all([params.then(({ slug }) => getTour(slug)), getTours()]); // together, not one after the other
  if (!tour) notFound();
  return <main><h1>{tour.title}</h1><LocalTime iso={tour.departsAt} fallback="2 Mar 2027" /><p>{others.length} tours</p></main>;
}
```

- `generateStaticParams` builds the known pages. With Cache Components an empty list fails the build, so return a placeholder. New slugs
  are made on the first visit.
- Forms, dialogs and menus of the last 3 pages **stay alive, hidden**, when people move on (React Activity). Close menus and dialogs on
  navigation, use `useId` for ids, and pause videos in the cleanup of a layout effect.

### 8.4 A real 404

A streamed page has sent its status 200 before `notFound()` runs. Next.js adds `noindex`, but monitoring and some crawlers see a page that
"works". Where the exact status matters, check before:

```ts
// proxy.ts. Keep it to one fast question. It is no place for permission checks
import { NextResponse, type NextRequest } from 'next/server';

/** A page that does not exist must answer 404, but a streamed page has sent its 200 already. So the slug is checked here. */
export async function proxy(request: NextRequest) {
  const slug = request.nextUrl.pathname.split('/')[2];
  const url = `${process.env.API_INTERNAL_URL || 'http://localhost:8000'}/api/v1/tours/public/${slug}`;
  const headers = { 'x-internal-token': process.env.INTERNAL_API_TOKEN ?? '' };
  const response = await fetch(url, { headers, signal: AbortSignal.timeout(2000) }).catch(() => null);
  if (response?.status !== 404) return NextResponse.next(); // found, or the API is down: let the page decide
  return NextResponse.rewrite(new URL('/not-here', request.url)); // an address without a page: not-found.tsx, status 404
}
export const config = { matcher: '/tours/:slug' };
```

In standalone mode (Docker) the site starts with `HOSTNAME=0.0.0.0`. With `127.0.0.1` the rewrite called itself in a loop and the page
answered 500 (tested).

This asks the API on every visit of these pages. Until about 50 visits a second that is nothing. Later keep a list of slugs in memory for
a minute.

### 8.5 Errors

```tsx
// app/error.tsx. In Next.js 16 the prop is `retry`, which also reads the data again
'use client';
import { useEffect } from 'react';

export default function ErrorPage({ error, retry }: { error: unknown; retry: () => void }) {
  useEffect(() => console.error(error), [error]);
  return (
    <main>
      <h1>This page did not load</h1>
      <p>The fault is on our side. Try again, or call us.</p>
      <button type="button" onClick={() => retry()}>Try again</button>
    </main>
  );
}
```

- `error.tsx` does not catch the layout beside it: `app/global-error.tsx` does. It brings its own `<html>`, styles and texts, and must
  work when everything else is broken: the phone number is plain text in the file.
- In production the browser gets a general message and `error.digest`. The digest is in the server log.
- A part that may fail alone (reviews, weather) gets its own boundary, and the page stays.

### 8.6 Hydration

The first drawing in the browser must equal the HTML of the server. A mismatch throws away the HTML and draws again: a flash, and slower.

| Cause | Instead |
|---|---|
| `new Date()`, `Date.now()`, `Math.random()` while drawing | Make it on the server and pass it down, `useId` for ids |
| `toLocaleString()` without locale and zone | `lib/format.ts` |
| `typeof window`, `localStorage`, `matchMedia` while drawing | CSS where possible. Otherwise the component below, or `useSyncExternalStore` with a server value |
| `<div>` or `<ul>` inside `<p>`, `<a>` inside `<a>`, `<button>` inside `<button>` | Correct nesting. Often rich text inside a `<p>` |
| "Happening now", "open today", "3 seats left" in a cached page | Drawn in the browser, or it is wrong after midnight |
| `min={today}` of a date field | Set it in the browser. Midnight is between server and visitor |

`suppressHydrationWarning` hides the message for one element only. It is right for `<html>` with the theme script, and rarely elsewhere.

```tsx
// components/local-time.tsx (React 19.3). Built, but not yet watched in a browser: check it once
'use client';
import { Suspense, use } from 'react';
import { browser } from 'react-dom';

function InBrowser({ iso }: { iso: string }) {
  use(browser()); // waits for the browser, so server and browser never disagree
  const text = new Intl.DateTimeFormat(undefined, { dateStyle: 'medium', timeStyle: 'short' }).format(new Date(iso));
  return <time dateTime={iso}>{text}</time>;
}

/** A moment in the visitor's own zone. `fallback` is the business's zone, made on the server. */
export function LocalTime({ iso, fallback }: { iso: string; fallback: string }) {
  return <Suspense fallback={<time dateTime={iso}>{fallback}</time>}><InBrowser iso={iso} /></Suspense>;
}
```

### 8.7 Links and route handlers

- `Link` prefetches what is on the screen, in production only. Lists with hundreds of links: `prefetch={false}`. Logout is a form with
  POST, never a link.
- Route handlers are for webhooks, revalidation and files. Not a second API beside NestJS.
- `redirect()` and `notFound()` work by throwing. Inside `try` they are caught by your own `catch`: call them after it.

## 9. Forms

### 9.1 Before writing one

- Ask only for what somebody will use. Each field costs answers. "Phone and email" for a call-back: one of them is enough.
- One column. Two short fields that belong together may share a line (first and last name, date from and to).
- Easy and important first, personal and optional last. Groups with a heading from about 6 fields on.
- Say what happens after sending, and why a sensitive question is asked.
- Mark the rarer kind: if most are required, write "(optional)". An asterisk alone needs an explanation.

### 9.2 Fields

| Field | `type` | `inputmode` | `autocomplete` | Beware |
|---|---|---|---|---|
| Full name | text | | `name` | One field. Any letters, from 1 character, no pattern |
| Email | `email` | | `email` | Trim. Do not check more than `x@y.z`. Say it when "gmial.com" is typed, do not refuse |
| Phone | `tel` | | `tel` | Section 5.3 |
| Company | text | | `organization` | |
| Street, city, postcode, country | text | | `street-address`, `address-level2`, `postal-code`, `country` | Postcode is text, and missing in some countries |
| Number of people | text | `numeric` | `off` | Not `type="number"`: the mouse wheel changes it, letters give an empty value |
| Price, weight | text | `decimal` | `off` | Take comma and point. Send a string |
| Code by SMS or email | text | `numeric` | `one-time-code` | One field, not six boxes. Pasting works, spaces are removed |
| Password | `password` | | `current-password`, `new-password` | At least 15 characters, 8 with a second step (`security.md`, "Passwords"), no composition rules, a strength hint |
| Birthday | text or three fields | `numeric` | `bday-day`, `bday-month`, `bday-year` | |
| Card | the provider's own field | | | Card numbers never touch our code |
| Website | text | `url` | `url` | Add `https://` yourself |

Also `enterkeyhint="next"`, `"send"` or `"search"` for the key on a phone, `autocapitalize="none"` and `spellCheck={false}` for user names
and codes. `autocomplete` is also a WCAG rule (1.3.5) for data about the person.

### 9.3 Checking

| When | What |
|---|---|
| While typing the first time | Nothing. An error after two letters is rude |
| Leaving a field | Check it. For long or formal forms `mode: 'onSubmit'` is calmer: first check on sending |
| Typing in a field with an error | Check on each letter, so the error goes as soon as it is right |
| Sending | Check all, focus the first wrong field, keep everything typed |
| The server answers | Its errors go under the same fields. **The server decides**, the browser only helps |

- One zod schema per form. Limits equal the API's. Values from an input are strings: `z.input` and `z.output` are two types.
- Clean instead of refusing: trim, remove spaces in numbers, take `+977` and `00977`.
- An empty optional field is sent as missing or `null`, not as `""` (`backend.md`, "Payloads").
- Uniqueness ("this address is taken") is answered by the server on save. A check while typing is an extra.
- A field error may name a nested field (`guests.0.email`). It goes to exactly that one. An error without a field on the screen goes above
  the button.
- The same limit stands in the database, the API and `maxLength`.
- From about 8 fields on, list the errors above the button too, as links to the fields.

### 9.4 The code

```tsx
// components/field.tsx
import { useId, type ReactElement, cloneElement } from 'react';

interface Props { label: string; hint?: string; error?: string; optional?: boolean; children: ReactElement<Record<string, unknown>> }

/** Joins a label, a hint and an error to one input, for the eye and for screen readers. */
export function Field({ label, hint, error, optional, children }: Props) {
  const id = useId();
  return (
    <div className="grid gap-1.5">
      <label htmlFor={id}>{label}{optional && ' (optional)'}</label>
      {hint && <p id={`${id}-hint`} className="text-sm">{hint}</p>}
      {cloneElement(children, {
        id,
        'aria-invalid': error ? true : undefined,
        'aria-describedby': [hint && `${id}-hint`, error && `${id}-error`].filter(Boolean).join(' ') || undefined,
      })}
      {error && <p id={`${id}-error`} className="text-sm text-destructive">{error}</p>}
    </div>
  );
}
```

```tsx
// A whole form
import { zodResolver } from '@hookform/resolvers/zod';
import { useMutation, useQueryClient } from '@tanstack/react-query';
import { useEffect, useRef, useState } from 'react';
import { useForm } from 'react-hook-form';
import { z } from 'zod';
import { Field } from './components/field';
import { api, ApiError } from './lib/api';
import { today } from './lib/format';

const schema = z.object({
  fullName: z.string().trim().min(1, 'Enter your name').max(120, 'Use 120 characters or fewer'),
  email: z.string().trim().pipe(z.email('Enter an email like name@example.com')),
  seats: z.string().regex(/^\d+$/, 'Enter a whole number').transform(Number)
    .pipe(z.number().min(1, 'At least 1').max(12, 'We take up to 12 people')),
  startDate: z.string().min(1, 'Choose a date').refine((day) => day >= today(), 'Choose today or a later day'),
  message: z.string().trim().max(2000, 'Use 2,000 characters or fewer'),
  website: z.string(), // the trap: people never see it, simple bots fill it in
});
type Input = z.input<typeof schema>;
type Output = z.output<typeof schema>;
const FIELDS = Object.keys(schema.shape) as (keyof Input)[];

export function BookingForm() {
  const client = useQueryClient();
  const requestId = useRef(crypto.randomUUID()); // the same id for each retry, so a lost answer never books twice
  const busy = useRef(false); // a ref: two clicks can arrive before React draws again
  const [formError, setFormError] = useState('');
  const done = useRef<HTMLHeadingElement>(null);
  const { register, handleSubmit, setError, formState: { errors } } = useForm<Input, unknown, Output>({
    resolver: zodResolver(schema),
    mode: 'onTouched', // first check when a field is left, then on each letter until it is right
    defaultValues: { fullName: '', email: '', seats: '2', startDate: '', message: '', website: '' },
  });
  const book = useMutation({
    mutationFn: (values: Output) =>
      api<{ data: { reference: string } }>('/bookings/public', {
        method: 'POST', body: values, headers: { 'Idempotency-Key': requestId.current },
      }),
    onSuccess: () => client.invalidateQueries({ queryKey: ['bookings'] }),
    onError: (error) => {
      const refused = error instanceof ApiError ? error : null;
      const clearNo = refused && refused.status >= 400 && refused.status < 500;
      if (clearNo) requestId.current = crypto.randomUUID(); // nothing was saved: the next try is a new request
      let focused = false;
      const rest: string[] = [];
      for (const { field, message } of refused?.fields ?? []) {
        const name = FIELDS.find((f) => f === field);
        if (!name) { rest.push(message); continue; }
        setError(name, { type: 'server', message }, { shouldFocus: !focused });
        focused = true;
      }
      setFormError(focused && rest.length === 0 ? '' : [rest.length ? '' : error.message, ...rest].filter(Boolean).join(' '));
    },
  });
  useEffect(() => { if (book.isSuccess) done.current?.focus(); }, [book.isSuccess]);

  if (book.isSuccess)
    return (
      <section>
        <h2 ref={done} tabIndex={-1}>Your request is with us</h2>
        <p>Your reference is {book.data.data.reference}. We answer within one working day.</p>
      </section>
    );

  return (
    <form
      noValidate // our own messages, in our own words
      className="grid max-w-xl gap-5"
      onSubmit={(event) => {
        event.preventDefault();
        if (busy.current) return;
        busy.current = true;
        setFormError('');
        void handleSubmit((values) => book.mutateAsync(values).catch(() => undefined))(event) // onError has shown it
          .finally(() => { busy.current = false; });
      }}
    >
      <Field label="Full name" error={errors.fullName?.message}>
        <input autoComplete="name" {...register('fullName')} />
      </Field>
      <Field label="Email" hint="We send the confirmation here" error={errors.email?.message}>
        <input type="email" autoComplete="email" {...register('email')} />
      </Field>
      <Field label="Seats" error={errors.seats?.message}>
        <input inputMode="numeric" autoComplete="off" {...register('seats')} />
      </Field>
      <Field label="Start date" error={errors.startDate?.message}>
        <input type="date" min={today()} {...register('startDate')} />
      </Field>
      <Field label="Message" optional error={errors.message?.message}>
        <textarea rows={4} {...register('message')} />
      </Field>
      <div className="absolute -left-[9999px]" aria-hidden="true">
        <label>Leave this empty <input tabIndex={-1} autoComplete="off" {...register('website')} /></label>
      </div>
      {formError && <p role="alert" className="text-destructive">{formError}</p>}
      <button type="submit" aria-disabled={book.isPending}>{book.isPending ? 'Sending…' : 'Send booking request'}</button>
    </form>
  );
}
```

- **Two clicks, one booking.** The ref stops the second click, the `Idempotency-Key` stops a second record when the answer got lost
  (`backend.md`, "The same request twice"). `crypto.randomUUID` is missing on plain http, such as a phone that tests `http://192.168.x.x`:
  test through
  https.
- **The trap field is in the DTO** (`@IsOptional() @IsString() @MaxLength(200) website?: string`). Without it the API refuses unknown fields
  and answers 400 to every visitor.
- The button is not disabled for "not complete yet". Let people press, then show what is missing.
- If the page changes after success, stay busy until the next page is there (`useTransition` with `router.push`).
- The success screen **replaces** the form, takes the focus, and shows reference, next step and time. A toast is not enough. Send the same
  by email.
- `defaultValues` come from loaded data: draw the form only when they are there, with `key={record.id}`. A background refresh must not
  overwrite typed text.
- Server Actions: `useActionState` for result and pending. React empties uncontrolled fields after an action, so return the values and use
  them as `defaultValue` when it failed.

### 9.5 Nobody loses what they typed

```ts
// hooks/use-leave-warning.ts. When blocker.state is 'blocked', show the Modal: blocker.proceed() or blocker.reset()
import { useEffect } from 'react';
import { useBlocker } from 'react-router';

/** Asks before unsaved words are lost: inside the app through the returned blocker, on close and reload through the browser. */
export function useLeaveWarning(isDirty: boolean) {
  useEffect(() => {
    if (!isDirty) return; // only while something is unsaved
    const ask = (event: BeforeUnloadEvent) => event.preventDefault();
    window.addEventListener('beforeunload', ask);
    return () => window.removeEventListener('beforeunload', ask);
  }, [isDirty]);
  return useBlocker(({ currentLocation, nextLocation }) => isDirty && currentLocation.pathname !== nextLocation.pathname);
}
```

- Compare values, not "touched": changed and changed back is clean. `''`, `null` and missing count as equal.
- Reset the form **before** you navigate after a save, or it asks about saved text. Never warn on a search or filter form.
- `beforeunload` does not run reliably on phones. A form of more than about 3 minutes keeps a draft in `sessionStorage`, without
  passwords, id numbers, health data or files, and removes it after sending.
- In a CMS also: two people on one record, and a login that ends while typing (`cms.md`, "Nobody loses work").

### 9.6 Several steps

- From about 10 fields, or when an answer decides the next questions. Names of the steps, "Step 2 of 4", and a summary with "Change"
  before sending.
- **Each step is in the address** (`?step=2`), so Back goes one step back and not off the page. Step 3 opened directly without the answers
  of step 1 goes to 1.
- Check each step before the next, and all of it on the server at the end. The same question is never asked twice (WCAG 3.3.7).
- Focus goes to the heading of the new step. All answers survive Back and forward.

### 9.7 Fields that depend on each other

- Show a dependent field below its parent. When the parent changes, clear the child if its value is no longer valid, and say so. A hidden
  field sends nothing.
- Its choices load with a query that has the parent in its key and `enabled`. While loading: disabled with "Loading dates…", not empty.
- The price comes from the server for the chosen values, waits 300 ms, and cancels older requests. While it loads, the old price is
  dimmed: it must not look final.

### 9.8 Files in a form

Section 5.3 for the field. Upload first, then send ids with the JSON (`cms.md`, "Upload and storage"). A failed file does not lose the
others or the text. Sending waits for running uploads and says so. A file field cannot be filled again after a reload: tell people.

### 9.9 Spam

In this order, and stop when it is enough: a hidden trap field and a minimum time (under 3 seconds is a bot) checked **on the server**, a
rate limit per address, then Cloudflare Turnstile. Switch the captcha on in the site and the API in one release. A bot gets the normal
success answer. Never puzzles. The trap field must not have a name that browsers fill in by themselves (`email`, `url`, `company`).

## 10. React

### 10.1 Effects you do not need

An effect connects React to something outside: a timer, a listener, a map, a player. For anything else:

| Wanted | Instead of an effect |
|---|---|
| A value from props or state (filtered list, full name, total) | Calculate it while drawing |
| Do something after a click | In the event handler |
| Clear a form when another record opens | `key={record.id}` |
| Selected row from a list | Keep the id, find the row while drawing. A copy gets old |
| Load data | TanStack Query or a Server Component |
| Tell the parent | Call `onChange` in the same handler, or move the state up |
| Read `matchMedia`, `localStorage`, online state | `useSyncExternalStore` |
| Effects that set state for other effects | One handler that calculates everything |

### 10.2 Effects you do need

- **Each one cleans up:** listener, timer, observer, subscription, `AbortController`, object URL, player, map. Test: go to the page and
  away 10 times, memory and requests do not grow.
- StrictMode runs effects twice in development. If that breaks something, the cleanup is missing. Never remove StrictMode.
- The list of dependencies is complete. Do not switch the lint rule off. Need the newest value without running again: `useEffectEvent`.
  The rare exception has its reason in the comment.
- An object or function made while drawing is new each time, so an effect that depends on it runs each time: an endless loop with a
  request inside is the classic outage. Depend on `id`, not on `{ id }`.
- A fetch in an effect without a cancel lets the slow old answer win.
- `setInterval` with a countdown: calculate from the end time, do not count down. Background tabs slow timers.

### 10.3 State, keys, drawing

- State is as small and as low as possible. What can be calculated is not state. What a link should keep is in the address.
- Never change state in place: `[...list, item]`, `toSorted()`, not `push` and `sort`.
- `setCount((n) => n + 1)` when the new value needs the old one.
- **Keys:** the id of the record. Index only for lists that never change order or length (skeletons). New rows in a form get
  `crypto.randomUUID()` when they are **added**, not while drawing: a random key while drawing loses the focus on each letter.
- `{count && <Badge />}` draws a "0". Write `{count > 0 && …}`.
- Never define a component inside another one: it is a new type each time, and its fields lose focus and text.
- Context is for things that change rarely (user, theme, language). Every reader draws again on each change: split it, or use a small
  store (Zustand) with selectors. Props through 2 or 3 levels are fine, beyond that pass `children`.
- Refs are for elements and for values that are not drawn. Do not read or write them while drawing.

### 10.4 Memo

- **React Compiler 1.0 is stable** and does this work. New Next.js project: `reactCompiler: true`. With Vite it runs through Babel
  (`reactCompilerPreset` of `@vitejs/plugin-react`), the Rust version is still experimental there. Switch it on together with the lint
  rules of `eslint-plugin-react-hooks`.
- With it, do not write `memo`, `useMemo` and `useCallback`, except for a value that an effect depends on. Existing ones stay.
- Without it, only after the React Profiler showed a slow component. First move state down, pass `children`, page the list.

### 10.5 Failures

- An error boundary around the app, around each route and around risky parts (map, editor, chart, embedded code). Its screen has "Try
  again" and the way home, and it reports the error.
- Boundaries do not catch errors in event handlers, timers and promises: those need their own handling, or `showBoundary` of
  `react-error-boundary`.
- Leaving a route resets its boundary (`key={location.pathname}`), or the error stays on the next page.
- After a deploy an open tab asks for files that are gone:

```ts
// lib/new-version.ts (Vite). Next.js: set deploymentId in next.config.ts
/** After a deploy an open tab asks for script files that are gone. Load the new version, once. */
window.addEventListener('vite:preloadError', (event) => {
  const last = Number(sessionStorage.getItem('reloaded-at'));
  if (Date.now() - last < 60_000) return; // still broken after a reload: let the error screen show
  sessionStorage.setItem('reloaded-at', String(Date.now()));
  event.preventDefault();
  window.location.reload();
});
```

The server sends `index.html` with `Cache-Control: no-cache`, and files with a hash in the name with `max-age=31536000, immutable`. Keep
the files of the last release for some days.

## 11. Speed

### 11.1 Budgets

Measured at the 75th percentile of real visits, on phones.

| Number | Good | Poor | What drives it |
|---|---|---|---|
| LCP, main content visible | 2.5 s | over 4 s | Server time, main picture, fonts, scripts before it |
| INP, answer to a tap | 200 ms | over 500 ms | Long scripts, drawing too much at once |
| CLS, jumping | 0.1 | over 0.25 | Pictures without size, late banners, fonts |
| TTFB, first byte | 0.8 s | over 1.8 s | Cache, slow API reads in a row |

Our own limits for one page, compressed:

| What | Public page | CMS or app |
|---|---|---|
| JavaScript at first load | 200 KB (an empty Next.js 16 page already has about 140 KB) | 300 KB, and each screen loads its own part |
| CSS | 50 KB | 80 KB |
| Fonts | 2 files, 100 KB | The same |
| Main picture on a phone | 150 KB | |
| All of the first screen on a phone | 1 MB | |
| HTML | 100 KB. More means that too many props are sent | |

### 11.2 LCP

- The main picture is in the HTML, not in CSS and not made by a script. It is **not** lazy. In Next.js 16 `priority` is deprecated:
  `loading="eager"` with `fetchPriority="high"`, on that one picture only.
- It is not the second slide of a carousel, not hidden by a fade and not behind a consent window.
- TTFB: cached pages, and reads together (section 7.2).
- One connection fewer: fonts and pictures from the own domain.

### 11.3 Pictures

- `next/image`, or `srcset` with 3 to 5 widths. AVIF or WebP. Quality 75. Every other quality must be listed in `images.qualities`.
- **`sizes` says how wide the picture is drawn**: `sizes="(min-width: 1024px) 33vw, 100vw"`. Without it a card of 380 px loads the version
  for the whole screen.
- `width` and `height`, or a box with `aspect-ratio`. No exceptions, also for logos, embeds and ads.
- Below the first screen `loading="lazy"`. Above it never.
- Thumbnails in the CMS are small copies too. Twelve originals in a list were 4 MB.
- SVG for logos and icons. A photo is never a PNG. Moving pictures are video, not GIF.
- `remotePatterns` names exact hosts. An open one lets strangers use your server to resize pictures.

### 11.4 Fonts

- `next/font`, or files on the own server as `woff2`. Never a link to Google Fonts: one more connection, and a privacy question in the EU.
- One variable font, or at most 2 weights per family. Only the needed `subsets`: `latin`, and `devanagari` where it is shown.
- `font-display: swap` with a fallback of the same width (`next/font` does it), so that nothing jumps.

### 11.5 JavaScript

- **Check that a package is real** before installing: page on npm, repository, downloads, last release. Models invent names, and attackers
  register them.
- Look before adding a package: can the platform do it (`Intl`, `structuredClone`, `<dialog>`, `URLSearchParams`)? Is it already there in
  another package? How large is it? A date library for one format costs more than the page's own code.
- Routes are split by Next.js. With Vite use `lazy` for each route.
- Load on use: editor, map, chart, PDF, spreadsheet, date calendar, lightbox. `const Editor = lazy(() => import('./editor'))`, or
  `next/dynamic`. `ssr: false` works only in client files.
- Import from the module, not from a barrel file that pulls in everything, if the bundle shows it.
- **Look at the bundle:** `next analyze`, or `rollup-plugin-visualizer` with Vite. After each new package, and before a release. CI fails
  when a public route passes its budget.

**Third-party scripts** (analytics, chat, pixel, captcha) are usually the slowest thing on the page. Each has an owner and a reason. After
consent, with `strategy="lazyOnload"` or on first use: the chat loads when its button is pressed, the captcha when the form gets the
focus. Measure with and without, and ask every three months which can go.

### 11.6 INP and drawing

- Show the reaction first (pressed, spinner), then do the heavy work. Work over 50 ms is split: `await new Promise((r) => setTimeout(r))`
  between parts, or a worker.
- `useDeferredValue` or `useTransition` when typing redraws a large list.
- Do not read a size (`offsetHeight`, `getBoundingClientRect`) after writing a style in the same loop: read all, then write all.
- Scroll effects: `IntersectionObserver` or CSS. A scroll listener is `passive` and does at most one thing per frame.
- Fewer than about 1,500 elements on a page. Closed menus and tabs do not need to be drawn, except on public pages where search engines
  must see them.
- Loops: a `Map` or `Set` before the loop, not `find`, `filter` or `includes` inside it. 1,000 rows with a `find` in 1,000 others are a
  million steps.

### 11.7 Measure

1. **Production build**, private window, no extensions. Development is slower and loads more.
2. Lighthouse with the phone profile, 3 runs, the middle one. Targets: speed 90, the other three 95 to 100.
3. DevTools: CPU 4 times slower and "Slow 4G", record the opening and one tap.
4. Network tab: sort by size, look for doubles, for pictures larger than drawn, and for requests in steps.
5. Real visits: Search Console, or `useReportWebVitals` / the `web-vitals` package. Lighthouse cannot measure INP, only TBT.
6. Write down before and after. An optimisation without a number is a guess, and stays out.

## 12. Accessibility: WCAG 2.2 AA

### 12.1 On every page

| Rule | How to test |
|---|---|
| Everything works with the keyboard, in the order it is seen, without a trap | Put the mouse away. Tab, Shift+Tab, Enter, Space, arrows, Esc |
| The focus is always visible: 2 px, 3:1, and **not hidden** under a sticky header or cookie bar (2.4.11) | Tab through the whole page. `scroll-padding-top` in the height of the header |
| "Skip to content" is the first stop, and moves the focus to `<main tabindex="-1">` | First Tab, Enter |
| One `<main>`, `<header>`, `<footer>`, `<nav aria-label>` for each menu | `document.querySelectorAll('main').length` is 1 |
| One `h1`, no skipped levels. The level follows the structure, the size comes from CSS | List of headings, for example in a screen reader |
| `<html lang="en">`, and `lang="ne"` on parts in another language | Look at the HTML |
| Contrast: text 4.5:1, large text (24 px, or 18.7 px bold) 3:1, edges of fields, icons with a meaning and focus 3:1. Also placeholder, hover and text on photos | axe, and by hand over pictures |
| Targets at least 24 by 24 px (2.5.8), ours 44 on touch, with 8 px between | Measure the smallest |
| Text at 200 % and the page at 400 % (= 320 px wide): nothing lost, no sideways scroll except tables and maps | Browser zoom at a 1280 px window |
| Reduced motion is respected. Moving content can be paused | Emulate it in DevTools |
| Nothing works only with colour, only with hover or only with dragging (2.5.7) | Look in grey. Use a phone |
| Each page has its own `<title>`. In a SPA the title changes and the focus goes to the `h1` after navigation | Tab name. Screen reader |
| Help (phone, chat, contact) stands in the same place on each page (3.2.6) | Compare pages |
| Login works with pasting and password managers, without puzzles (3.3.8) | Try it |

### 12.2 By part

| Part | Needs |
|---|---|
| Picture | `alt` says what it shows here. Decorating: `alt=""`. A picture that is a link: where it goes. Never "image of", never the file name |
| Field | A `<label>`. A placeholder is none. Groups in `<fieldset>` with `<legend>`. Error with `aria-invalid` and `aria-describedby` |
| Errors of a form | Focus on the first wrong field. A general error in `role="alert"` |
| Changes without a new page | "12 results", "Saved" in a `role="status"` element that is **in the page before** the text comes. Not on every letter |
| Menu button | `aria-expanded`, `aria-controls`. Opened site menus are lists of links: no `role="menu"` |
| Current page | `aria-current="page"` |
| Table | `<th scope>`, `<caption>`, `aria-sort`. No tables for layout |
| Modal, tabs, combobox, tooltip | Section 5.4, or the library. Never change the keys people know |
| Icon | `aria-hidden` beside a word, `aria-label` on the button when alone |
| Video | Captions. No sound by itself |
| Hidden for eyes only | Class `sr-only`. Never `display: none` for text that should be read, never `aria-hidden` on something that can take the focus |

**No ARIA is better than wrong ARIA.** A `<button>` needs none. axe finds about a third to a half of the problems. The keyboard round and
one reading with VoiceOver (Cmd+F5) or NVDA find the rest. In Safari, Tab stops at links only with Option, or after a setting.

## 13. Phones and other screens

- Build from the phone up. Test at **320, 360, 390, 768, 1024, 1440 and 1920 px**, a phone on its side (844 x 390), and 2560 for large
  monitors.
- Breakpoints follow the content, not the devices. A component that stands in wide and narrow places uses container queries
  (`@container`), not the screen width.
- No sideways scroll of the page. Find the cause (`min-width: 0` on flex and grid children, `overflow-wrap: anywhere`, a fixed width, a
  `100vw` that includes the scrollbar). Do not hide it with `overflow-x: hidden` on `body`: that also breaks `position: sticky`.
- Heights: `100dvh` or `100svh`, never `100vh`, which is taller than what a phone shows.
- `<meta name="viewport" content="width=device-width, initial-scale=1, viewport-fit=cover">`, then `padding: max(1rem,
  env(safe-area-inset-left))` and the same at the bottom for fixed bars. Never `user-scalable=no`.
- Hover effects only in `@media (hover: hover)` (Tailwind 4 does this). Nothing may exist only on hover.
- The keyboard of a phone covers half the screen: the field, its error and the send button can be reached, also inside a modal. Fixed bars
  do not cover them.
- Before launch: one real iPhone in Safari and one mid-range Android. Emulators miss what both do.
- One fixed bar at a time on a phone: action, cookie or chat. Not three.
- The main action within reach of the thumb, and full width on small screens.
- **Long and strange content:** a name of 60 letters without a space, a title of 160, a menu with 9 entries, a price with 9 digits, an
  empty field, one item, 1,000 items.
- Cutting text: `line-clamp`, never `slice(0, 100)`: it cuts words, emojis and Devanagari letters in the middle.
- Do not count on order: `order` and `row-reverse` change what is seen, not the order of Tab and reading.

**Devanagari and other scripts**
- A font that has the letters (Noto Sans Devanagari, Mukta), at about the same visual size. Load only where it is used.
- Line height 1.6 to 1.8 for text and at least 1.35 for headings, or the marks above and below are cut. No letter spacing: it breaks the
  joined line. No fake italic. Capitals do not exist.
- Nepali text is often longer: buttons grow, they have no fixed width. `lang="ne"` picks the right shapes and reading voice.
- Digits: choose one kind per site. `ne-NP-u-nu-latn` gives Nepali words with 0 to 9.

**Print** for tours, invoices and bookings: `@media print` hides menu, footer, chat and video, opens accordions, black on white,
`break-inside: avoid` on rows and cards, and shows the address of links. Test with "Save as PDF".

**Right to left** only when the site gets Arabic, Hebrew or Urdu. It costs nothing to write `ps-4`, `text-start` and `margin-inline` from
the start.

## 14. Moving around

- **Back always works:** to the same page, filters and scroll position. React Router needs `<ScrollRestoration />`, and lists need their
  data still in the cache. Next.js does it by itself.
- New page: scroll to the top, title changes, focus on the heading. Only filters change: the position stays.
- Push or replace: what people would call a step is a push (page, filter, tab, large dialog). Corrections and typing are a replace.
- A slow change of page shows something within 100 ms: a thin bar, or the skeleton of the next page.
- Every state worth sending has an address: record, tab, filter, step. After login people return to where they wanted to go: only paths of
  our own site (`security.md`).
- Anchors: `scroll-margin-top` in the height of the sticky header. In Next.js with `scroll-behavior: smooth`, add
  `data-scroll-behavior="smooth"` to `<html>`, or every change of page scrolls slowly.
- **Menu:** the current place is marked. On a phone it is a modal: focus stays in, Esc closes, following a link closes it. An entry with a
  submenu still lets people open its own page.
- Hiding a page removes its links everywhere, or they end at a 404 (`cms.md`, "Links").

| Page | Has |
|---|---|
| 404 | Look of the site, plain words, search, main pages, contact. Real status 404 |
| 500 | "The fault is ours", try again, the phone number, reference |
| No permission | Who can give access, the way back. Not a login loop |
| Maintenance | When it ends, how to reach us. Status 503 |

| Link | Write |
|---|---|
| Other site | Normal link in the same tab. A new tab only when people would lose a form, and then say so. `rel="noopener"` is default today, `noreferrer` hides where they come from |
| Phone | `<a href="tel:+9779812345678">+977 981-2345678</a>` |
| Email | `mailto:` with `?subject=` through `encodeURIComponent`. The address also as text, because many have no mail program |
| WhatsApp | `https://wa.me/9779812345678?text=` + `encodeURIComponent(text)`. Digits only: no `+`, no spaces, no `00`. The text names the tour |
| Map | `https://www.google.com/maps/search/?api=1&query=27.7172,85.3240` opens the app on phones |
| Download | Type and size in the text: "Packing list (PDF, 240 KB)" |

Numbers and addresses come from one place in the settings.

## 15. The browser around it

**Storage**

| Where | For | Never |
|---|---|---|
| Address | Page, filters, tab, search | Personal data, tokens: it lands in logs and in analytics |
| `localStorage` | Theme, closed banner, column choice | Login tokens, personal data |
| `sessionStorage` | Draft of a form, "reloaded once" | The same |
| `HttpOnly` cookie | The session, set by the API | Anything that a script must read |

Reading and writing can throw (private mode, full): always in `try`. What you read is text from outside: check it, and give the key a
version (`filters:v2`), because old values stay for years.

**Consent.** Nothing that tracks loads before a yes: no analytics, pixel, map, video or chat that sets cookies. "Accept" and "Refuse" look
the same and are both one click. The choice is stored with date and version, and can be changed from the footer. The banner covers neither
the content nor the focus, and does not move the page. Strictly needed cookies need no question. Laws differ: the owner decides
(`security.md`, "Personal data").

**Analytics.** A handful of named events that answer a question: `booking_sent`, `phone_clicked`, `whatsapp_clicked`, `search_no_result`.
One function `track(name, data)`, so the tool can change. No names, emails, phones or message texts. In a SPA count page views once per
change of address. A sent form counts on success, not on click.

**Languages** only when the owner wants two. Then: the language is in the address (`/ne/…`), whole sentences as texts with places for
values (never glued parts), `Intl` for plurals and dates, `lang` and `hreflang`, what shows when a translation is missing (the main
language, marked with `lang`, never empty), a switch that names each language in itself ("नेपाली") and stays on the same page. No flags
for languages, no redirect by IP.

**SEO** is in `seo.md`: title, description, canonical, share picture, structured data, sitemap. What the frontend adds: real links,
headings in order, content in the HTML and not after a click.

**Security** is in `security.md`. In the frontend:

- Hiding a button is comfort. The API decides what is allowed. No secret ever reaches the browser: `NEXT_PUBLIC_` and `VITE_` are public,
  and so are source maps if you publish them.
- `dangerouslySetInnerHTML` only with cleaned HTML, through the one rich-text component.
- `href` from data: only `https:`, `mailto:`, `tel:` and own paths. `javascript:` in a link is an attack.
- JSON inside a `<script>` (JSON-LD, first state): replace `<` with `\u003c`.
- `postMessage`: check `origin`. Embedded sites: `sandbox` and only the needed `allow`.

## 16. Code

- **Size:** a component up to about 150 lines, a function up to 50, a file up to 300. Over 400 lines it is split by jobs (table, form
  section, hook, texts), not by lines. Splitting is not a goal: ten files for one form read worse than two.
- **One job per component.** Fetching in a hook, drawing in a component, calculating in a plain function that has a test.
- **No copies.** Search before writing a helper, a hook, a formatter or a component. The third similar block is extracted. Two similar
  ones may stay: a wrong shared one with 12 switches is worse.
- One date file, one API client, one place for query keys, one map for statuses. Not `utils/date`, `helpers/date` and `lib/date`.
- **Names** say what it is: `activeBookings`, not `data2`. Booleans `isOpen`, `hasSeats`, `canEdit`. Handlers `onSave` as a prop,
  `handleSave` inside. No `handleData`, `processItem`.
- Early returns, at most 3 levels deep. No nested `a ? b : c ? d : e`. Up to 3 parameters, then an object.
- **Types:** `strict` and `noUncheckedIndexedAccess`. No `any`, `as unknown as`, `!` or `@ts-ignore` without the reason beside it. Types
  of the API are generated or shared, not written twice. States as a union: `{ status: 'error', message }`, not three booleans.
- **Env:** read once in one file, checked with zod at the start, missing = the build fails with the name. `||` and not `??` for optional
  ones, because an empty line in `.env` is `""`. Origins without a path.
- **Comments** say why, not what: a business rule, a trap, a workaround with its link.
- **Clean up:** no `console.log`, unused files, exports, packages, commented code or TODO without a reason. Before deleting "unused" code
  look for dynamic imports, file routes and strings. `knip` finds candidates, `jscpd` finds copies.
- **Styles:** Tailwind classes with tokens. Long repeated lists become a component, not an `@apply` class. Inline `style` only for
  calculated values. Class names are never put together from pieces (`text-${color}`): Tailwind does not find them.
- No circular imports. Features do not import from the inside of other features.
- ESLint with the hooks and accessibility rules, formatter, type check and build pass without new warnings. Never fix a check by switching
  it off.

**Refactoring** changes no behaviour, look, text, address or class that tests use. Screenshots before and after are equal. A bug you find
on the way gets its own commit.

## 17. Tests and proof

### 17.1 What to test

| Kind | For | With |
|---|---|---|
| Plain functions | Prices shown, dates, filters, mapping of API data, page numbers | Vitest |
| Components with logic | Forms (wrong, server error, double click), table states, role-dependent parts | Testing Library in Vitest, API faked with MSW |
| Real browser | Focus, modal, Back, layout, the 3 to 5 journeys that earn money | Playwright |
| Every screen | Widths, both themes, axe, console, number of requests | The test below |

- Find things like a person does: `getByRole('button', { name: 'Send request' })`, then `getByLabel`. `data-testid` last.
- Test what is seen, not state or class names. No snapshot of HTML: nobody reads the change.
- Never a fixed wait. `await expect(…).toBeVisible()` waits by itself.
- jsdom has no layout: it knows nothing about widths, focus rings, `<dialog>` or scrolling. Those need the browser.
- A test must be able to fail: break the code once and see it red. Never change a test only to make it pass.
- Not worth a test: static text, the library's own behaviour, styles.

### 17.2 One test for every screen

```ts
// e2e/screens.spec.ts
import AxeBuilder from '@axe-core/playwright';
import { expect, test } from '@playwright/test';

const SCREENS = ['/', '/form']; // every route, also as each role that sees it
const WIDTHS = [320, 360, 390, 768, 1024, 1440, 1920];

for (const path of SCREENS)
  for (const colorScheme of ['light', 'dark'] as const)
    test(`${path} ${colorScheme}`, async ({ page }, info) => {
      const problems: string[] = [];
      const reads: string[] = [];
      page.on('console', (message) => message.type() === 'error' && problems.push(message.text()));
      page.on('pageerror', (error) => problems.push(error.message));
      page.on('response', (response) => response.status() >= 400 && problems.push(`${response.status()} ${response.url()}`));
      page.on('request', (request) => request.method() === 'GET' && request.url().includes('/api/') && reads.push(request.url()));
      await page.emulateMedia({ colorScheme, reducedMotion: 'reduce' });
      await page.goto(path);
      await page.waitForLoadState('networkidle');
      await expect(page.getByRole('heading', { level: 1 })).toHaveCount(1);
      await expect(page.getByRole('alert')).toHaveCount(0); // a tidy error message also passes every check below

      expect(new Set(reads).size, 'the same read twice').toBe(reads.length);
      expect(reads.length, 'one request per row?').toBeLessThanOrEqual(6);

      const { violations } = await new AxeBuilder({ page }).analyze();
      expect(violations.map((v) => `${v.id}: ${v.nodes.map((n) => n.target).join(', ')}`)).toEqual([]);

      for (const width of WIDTHS) {
        await page.setViewportSize({ width, height: 800 });
        const wide = await page.evaluate(() => document.documentElement.scrollWidth - document.documentElement.clientWidth);
        expect.soft(wide, `sideways scroll at ${width}`).toBeLessThanOrEqual(0);
        await info.attach(`${width}`, { body: await page.screenshot({ fullPage: true }), contentType: 'image/png' });
      }
      expect(problems).toEqual([]);
    });
```

Run it against a production build with real-looking data, in Chromium and WebKit. Comparing pictures automatically (`toHaveScreenshot`)
helps on finished design systems. Pictures differ between macOS and Linux, so make them in the same place as CI, and hide what changes
(dates, maps).

### 17.3 How an agent proves a screen

1. Look at the neighbouring screens **before** you build. Build. Run the check commands, and read their exit codes, not the end of a pipe.
2. Start the app and open it in a real browser. Not only the build: a page can compile and be empty.
3. Take screenshots at 390 and 1440 px, in each theme, as each role that sees it. **Open the pictures and look at them.** Compare with the
   design or the neighbours, and fix what does not match.
4. Go through the states: first load (slow network), empty, one, many, no match, failed, no permission, longest text. Fake the answers
   with `page.route`.
5. Fill every form: empty, wrong, very long, twice quickly, with the API switched off, and with its field errors.
6. Keyboard round, 320 px, 200 % zoom, reduced motion.
7. Reload, Back and forward, the link in a second window.
8. Console without errors. Network: no request twice, none per row, nothing in steps.
9. For a public page: Lighthouse on a production build, and `seo.md`.
10. Look at the screens that use a shared component you changed.
11. Stop what you started. Report what you saw, with the widths and browsers. What you did not check (real iPhone, screen reader) is
    **Needs Verification**.

A dev server with an old stylesheet can fool you. After a CSS change check that the rule is really there, and restart if it is not. Never
run `next build` while `next dev` runs in the same folder.

## 18. Add it when

| Thing | Add it when |
|---|---|
| Virtual lists | More than some hundred rows are visible at once, and it is measured |
| TanStack Table | People resize, reorder, pin or hide columns |
| Global store (Zustand, Redux) | State that is not from the server is used in far places, and context got slow |
| Storybook | More than one team uses the components |
| WebSocket, server-sent events | Seconds matter, and polling each 30 to 60 s is not enough |
| Service worker, offline app | People work without a network, and the owner asks |
| Micro frontends, module federation | Several teams that release alone. Not here |
| Second language, right to left | The owner has somebody who translates and maintains it |
| Automatic picture comparison | The design is stable, and CI runs in a fixed environment |
| Own design system package | A second product uses the same components |
| Animation library | A sequence that CSS cannot do, on a page that earns it |
| Error reporting service | From the first real users. Free plans are enough (`release.md`) |

## 19. Mistakes that have happened

| Mistake | Instead |
|---|---|
| A public search loaded the whole index and filtered in the browser, page and tab only in state. Back lost everything | Server search, everything in the address |
| A dropdown loaded `limit: 100`. Record 101 could not be chosen, and its name was missing in edit | Search on the server, the chosen record comes with the form |
| The page number was copied into state once. Paging did nothing after Back | The address is the only source |
| Staff could not tell whether "select all" meant the page or everything | "20 on this page" or "all 312" |
| An export fetched all pages at the same time and ran into the rate limit | The server makes the file |
| Each letter in the picture search sent a request | 300 ms, no request while a letter is being composed |
| A list showed originals of 1024 px in cells of 62 px | Small copies with `sizes` |
| `tiers.find(…) ?? tiers[0]` crashed the page when the last sponsor was hidden | Test with empty lists, `noUncheckedIndexedAccess` |
| The API's answer `400` with field errors became "Something went wrong" | Section 7.4, errors under their fields |
| `autoFocus` in a modal did nothing, and the focus sat on Close | React focuses before the dialog is open: `data-autofocus` |
| A cancelled file window closed the dialog around it | Check `event.target`, as in the modal code |
| Wizard steps only in state. Back left the page with 20 answers and a file | Steps in the address, a warning, a draft |
| A saved form had no timeout and showed "Saving…" for ever | 30 s in the client, then a sentence and the button back |
| "Happening now" came from a fixed number in the code | Compare with the real time, in the browser |
| A long word pushed the menu button off the screen | `overflow-wrap: anywhere`, and a test with the longest text allowed |
| The announcement lay behind the hero | Look at the page with each optional part switched on |
| Two `<main>` elements, one from the layout and one from the sidebar component | Count them in the test |
| Loading `0` when the request failed, so staff thought the inbox was empty | "–" and "could not load" |
| A long gradient over several lines in CSS made the dev server keep the old file | One line, then check in the browser |
| `priority` on every picture of a page | One picture, `fetchPriority="high"` |
| Tests looked for old button words and failed for weeks, so real failures were missed | Fix or remove a red test the same day |
| Generic look: blue, default icons, tinted squares, a line under each title | Section 4 |

## 20. Done means

**Look**
- [ ] The brief or the neighbouring screens are matched. Screenshots at 390 and 1440 px were opened and looked at, in each theme
- [ ] No value outside the tokens: a search for `#` and `px]` in the changed components finds nothing without a reason
- [ ] No invented fact. Placeholders are listed for the owner

**Data**
- [ ] The network tab shows no request per row, none twice, and no steps that could run together
- [ ] Page, size, sort, search and filters are in the address. Reload, Back and a second window show the same
- [ ] A filter goes back to page 1. Deleting the last row of the last page shows the page before
- [ ] Loading, empty, no match, failed and no permission were each seen on the screen
- [ ] With the API stopped every screen says so in words, and typed text stays

**Forms**
- [ ] Sent empty: errors under the fields, focus on the first. Sent twice quickly: one record
- [ ] A field error of the API appears under its field
- [ ] Leaving with changes asks. After saving it does not

**Everybody**
- [ ] The whole task was done with the keyboard, with a visible focus
- [ ] axe finds nothing. No sideways scroll from 320 to 1920 px and at 200 % zoom
- [ ] The longest name and a missing picture do not break it. Lists were tried with 10,000 rows in the database

**Speed and code**
- [ ] Public page on a production build, phone profile: LCP under 2.5 s, CLS under 0.1, TBT under 200 ms, first JavaScript under 200 KB
- [ ] Console without errors and hydration warnings
- [ ] Type check, lint, tests and build pass. The risky logic has a test that was seen failing
- [ ] Shared components were reused. Every screen that uses a changed one was looked at
- [ ] In a public page `seo.md` is followed, in a CMS `cms.md`
