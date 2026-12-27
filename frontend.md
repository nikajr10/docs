---
type: standard
priority: 1
read_when: Any visible UI. A website, page, section, component, dashboard or app screen.
then: workflow.md step 5 (Check)
---

# Frontend: design, components, data

How to build an interface that looks designed and not generated. `laws-of-ux.md` has the reasons behind the UX rules.
`language.md` has the folder structure for React and Next.js. A CMS also follows `cms.md`, and a public page follows `seo.md`.

## 1. Where the design comes from

Take the first that exists:

1. **The owner's design** (Figma, screenshot, link). Build exactly that. Do not improve it on your own.
2. **The product's existing screens.** A new screen looks like it was always there. Reuse its components, spacing and words.
3. **No design:** design it yourself from the sources below.

| Source | Use it for |
|---|---|
| **https://21st.dev/** (main) | Heroes, pricing, features, testimonials, footers, page patterns |
| https://uiarc.dev/ | More blocks and layouts |
| https://ui.watermelon.sh/ | Polished components and sections |
| https://reactbits.dev/ | Motion, text effects, backgrounds. Use lightly |
| https://coss.com/ | Clean product-style UI |
| https://getdesign.md/ | One design system as the base for type, colour and spacing |

- Open the sources and look, before writing UI. Pick one or two references per section, and say in your brief which ones and what you
  take from each.
- Take the idea, not a copy. Never copy a logo, a brand name, pictures or text. Code only under an open licence, with its address in
  a comment.
- One design system as the base. Mixing several looks like a template shop.

**Before building a new site or a major new UI**, write in your brief: who it is for, the one action each page wants, the pages and
their sections, the style in one line, and the references. Then build.

## 2. Design tokens first

All values live in one place (CSS variables or the Tailwind theme). Components use tokens only, never a random colour or size.

| Token | Rule |
|---|---|
| Type | At most two families. Body 16 px or more, line height 1.5 to 1.7. Headings 1.1 to 1.3. Lines of 60 to 75 characters |
| Colour | One main, one accent, neutrals, and success, warning, error. Text contrast 4.5:1, large text 3:1 |
| Spacing | A 4 or 8 px scale. Sections 64 to 128 px apart on desktop, 48 to 80 px on a phone |
| Layout | Content 1200 to 1280 px wide, the same side padding everywhere |
| Radius, shadow | Few levels, used the same way everywhere |

## 3. Shared components

Look for an existing component before making one. A feature never builds its own raw `<button>`, `<input>`, modal, table or loader when
a shared one exists.

- **The usual set:** Button, Input, Textarea, Select, Checkbox, Switch, DatePicker, FileUpload, FormField (label, input, hint, error),
  Modal, ConfirmDialog, Drawer, Menu, Tooltip, Toast, Table with paging and its states, Card, Badge, Tabs, Skeleton, EmptyState,
  ErrorState, PageHeader.
- They live in `components/ui` or `components/common`. A component used by one feature stays in that feature.
- Differences are props (`variant`, `size`, `loading`), not copies such as `BlueButton` or `NewModal`.
- They hold no API calls and no business rules. Labels, focus, keyboard and ARIA are built in once.
- With shadcn/ui or another library, wrap it. Do not rebuild it.
- Before changing one, check every place that uses it.

## 4. Data and the API

- Component -> custom hook -> API function -> API client. No `fetch` or `axios` inside a component.
- Server data lives in the query cache (TanStack Query) or in Server Components. Never copy it into `useState`.
- Types match the backend's response classes and use the same field names (`backend.md` section 4).
- After a change, refresh the lists it affects.
- Filters, search and page numbers live in the address.
- Lists are paged, filtered and sorted by the server. Never load everything and filter in the browser.
- Forms check with zod, show each error under its field, show the API's field errors the same way, and block a second submit.
- Hiding a button is comfort. The API decides what is allowed. No secret ever reaches the browser.

## 5. Every screen

- [ ] One goal and **one** main button. Other actions look quieter
- [ ] The heading says what this is, in the reader's words
- [ ] Loading, empty, error and "no results" states, each designed
- [ ] Every action answers: hover, pressed, busy, done, failed
- [ ] Works at 360, 768, 1024 and 1440 px, with no sideways scroll. Touch targets 44 px
- [ ] Works with the keyboard, with a visible focus ring. Inputs have labels, pictures have alt text
- [ ] Colour is never the only sign of a meaning
- [ ] Long names, empty values and 1,000 rows do not break it
- [ ] Motion explains something, takes 150 to 300 ms, and respects `prefers-reduced-motion`
- [ ] Pictures have fixed sizes and load late below the fold
- [ ] In a public page: `seo.md` is followed

## 6. What makes a UI look generated

Leave these out unless the owner's design has them:

- Purple gradients, glowing blobs, glass cards, and an icon in a tinted square on every card.
- Three equal cards in every section, and every section centred.
- Cards inside cards. Four big numbers nobody acts on.
- Slogans that would fit any company. Write what this business does.
- Emojis as icons. Mixed icon sets.
- An effect on every section. One strong moment per page is enough.
- Invented facts: reviews, prices, client logos, numbers. Use a marked placeholder and list it for the owner.

## 7. What makes it feel finished

- Skeletons in the shape of the content, not a spinner in the middle of the page.
- The next step is always there: a related tour, the contact, the way back.
- Filters show how many results they give, and can be cleared with one click.
- The 404 page looks like the site, and offers search and the main pages.
- Forms say what happens next and when: "We answer within one working day". Input survives an error.
- Phone numbers and emails can be tapped. WhatsApp opens with a ready message.
- Real content in every state you test: the longest name, one item, none, a missing picture.
- One memorable moment per page, made from the subject itself: a route drawn on a map, a real photo at full width.

## 8. Prove it

1. Open it in a browser at phone and desktop widths, in each theme, as each role that sees it. Take screenshots and **look at them**.
2. Put it beside the design or the neighbouring screens. Fix what does not match.
3. Fill every form: empty, wrong, very long, and with the API switched off.
4. Check the console for errors, and the network tab for repeated calls.
5. For a public page, run Lighthouse on a production build: LCP under 2.5 s, CLS under 0.1, INP under 200 ms.
