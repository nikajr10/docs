---
type: standard
priority: 2
read_when: A new project, folder structure, naming, lint and type settings, or the choice of stack. Read Shared standards and that stack's section.
---

# Stack, structure and naming

Where things go and what they are called. How to build them is in `backend.md`, `frontend.md`, `cms.md` and `security.md`.

**Existing projects win.** What a project already does outranks everything in this file. These standards apply to new projects, and to new
code where the project has no pattern of its own. Never move a project to TypeScript, a new library or a new structure because this file
says so. Items for tools the project does not have are not applicable.

**Find it fast**

| Looking for | Section |
|---|---|
| Which stack for a new project | 1 |
| Repository layout, shared package | 2.1, 2.2 |
| Versions, package manager, workspace file | 2.3 |
| TypeScript and lint settings | 2.4, 2.5 |
| Names, imports, env names, `.gitignore` | 2.6 to 2.9 |
| NestJS and TypeORM | 3 |
| Next.js | 4 |
| React with Vite | 5 |
| Node.js scripts and small services | 6 |
| Python | 7 |

## 1. Which stack

| Stack | Usually for |
|---|---|
| **NestJS + TypeORM + PostgreSQL** | APIs with a database, login and roles |
| **Next.js** | Public websites, everything that needs SEO |
| **React with Vite** | CMS, admin panels, dashboards behind a login, prototypes |
| **Node.js** | Scripts, small services, command line tools, workers, webhooks |
| **Python** | Data, AI, scraping, automation, learning |

This is what the owner uses most, not an order of priority. A project can be in any language.

1. **Existing project:** its own stack, also if it is not in this list.
2. **New project, stack named in the brief:** that one.
3. **New project, nothing named:** take the default from the table, without waiting, and name it in your reply. **Ask only** before you
   leave the table, or for something that costs money.
4. **A stack that is not here:** apply section 2, then that language's own conventions and standard tools.

## 2. Shared standards

### 2.1 One repository

Default for a project with an API, a site and a CMS: one repository, one `pnpm` workspace. One change that touches all three is one commit.

```text
project/
├── backend/                 # NestJS API
├── frontend/                # Next.js site
├── cms/                     # React + Vite
├── packages/
│   └── shared/              # what two or more of them need (2.2)
├── docs/                    # this folder
├── .github/workflows/ci.yml
├── compose.dev.yaml         # local database and mailbox
├── compose.yaml, Dockerfile, .dockerignore, db-init.sh, deploy.sh, backup.sh, server-setup.sh    # release.md
├── package.json             # scripts for all, "packageManager", "engines"
├── pnpm-workspace.yaml, pnpm-lock.yaml, turbo.json
├── tsconfig.base.json, eslint.config.mjs, .prettierrc
├── .nvmrc, .gitignore, .env.example
└── README.md
```

- One app only (a small site without its own API): the app is the root, without `packages/`.
- Separate repositories only when separate teams release at different times.
- **Turborepo** builds shared packages first and skips what did not change. With two apps or fewer, `pnpm -r build` is enough.
- Ports are fixed per project and written in `overview.md`: API 8000, site 3000, CMS 5173, database 5436. A second project takes 8100, 3100
  and so on, or one answers for the other.

### 2.2 The shared package

| Belongs in it | Does not |
|---|---|
| The section registry of the CMS, picture shapes (`cms.md`) | Components |
| Types of requests and answers, when they are not generated from Swagger | Entities and anything with TypeORM |
| Fixed lists: statuses, roles, permissions, `seo_type` | Secrets, env values |
| Pure functions that both sides must agree on: price, slug, dates | Code that only one app uses |

```json
{
  "name": "@shop/shared",
  "private": true,
  "type": "module",
  "exports": { ".": { "types": "./dist/index.d.ts", "default": "./dist/index.js" } },
  "scripts": { "build": "tsc -p tsconfig.json", "typecheck": "tsc --noEmit" },
  "devDependencies": { "typescript": "~6.0.0" }
}
```

- Built to `dist` and imported as `@shop/shared`. All three apps build with it (tested with Nest 12, Next.js 16.5 and Vite 8).
- No dependencies, except a schema library that all sides use.
- **One source for the types of the API.** Either generated from Swagger (`backend.md`, "A typed client from the docs") or written here. Not
  both.

### 2.3 Versions and packages

- **`pnpm`**, or what the lockfile of the project says. One lockfile, never two.
- Pinned: Node in `.nvmrc` and `engines`, pnpm in `packageManager`, all packages by the lockfile. Install in CI with `--frozen-lockfile`.
- Node: a version marked LTS (24 or 26 at the end of 2026). The same in `.nvmrc`, CI and Docker.
- Look at the **installed** version in `package.json` before writing code for a library. Models remember old ones. Changes that often go
  wrong:

| Library | Old habit | Now |
|---|---|---|
| Next.js 16 | `middleware.ts`, `params.slug`, `priority` on images, `dynamic = '...'` | `proxy.ts`, `await params`, `loading="eager"` with `fetchPriority="high"`, `cacheComponents` with `'use cache'` |
| Tailwind 4 | `tailwind.config.ts`, `@tailwind base` | `@import 'tailwindcss'` and `@theme` in the CSS. No config file |
| TypeORM 1 | `where: { x: null }`, `relations: ['a']`, `getRepository()` | `IsNull()`, `relations: { a: true }`, `dataSource.getRepository()` |
| NestJS 12 | Webpack and Jest by default | ES modules inside, Vitest for new ESM projects. CommonJS projects go on working |
| Framer Motion | `framer-motion` | `motion`, imported from `motion/react` |
| React Router | `react-router-dom` | `react-router` |
| PostgreSQL 18 in Docker | Volume on `/var/lib/postgresql/data` | `/var/lib/postgresql` |

- TypeScript 7 is out, but tools that read the compiler may lag behind. The Nest 12 tools need TypeScript 6: stay on what the framework
  names.
- Before adding a package: `security.md`, "Packages and CI".

`pnpm-workspace.yaml`:

```yaml
packages: [backend, cms, frontend, packages/*]
minimumReleaseAge: 10080   # 7 days, in minutes. Most poisoned releases are found sooner
allowBuilds:               # only these may run install scripts. Decide each one by name: pnpm 11 reports an error for one that is missing here
  '@nestjs/core': false
  '@scarf/scarf': false    # usage statistics, comes with Swagger UI
  argon2: false
  esbuild: false
  sharp: false
```

### 2.4 TypeScript

`tsconfig.base.json`, extended by each app:

```json
{
  "compilerOptions": {
    "strict": true,
    "noUncheckedIndexedAccess": true,
    "noImplicitOverride": true,
    "noFallthroughCasesInSwitch": true,
    "noUnusedLocals": true,
    "noUnusedParameters": true,
    "forceConsistentCasingInFileNames": true,
    "isolatedModules": true,
    "skipLibCheck": true
  }
}
```

- `noUncheckedIndexedAccess`: `list[0]` may be `undefined`, and the compiler says so. This finds real bugs.
- NestJS adds `experimentalDecorators`, `emitDecoratorMetadata` and `"strictPropertyInitialization": false` (for entities and DTOs).
- The API as CommonJS, as the printed code expects: imports without a file ending, `__dirname`, and **no** `"type": "module"` in its
  `package.json`. Nest 12 itself is ES modules, and Node 24 loads them from CommonJS. `backend/tsconfig.json`:

  ```json
  {
    "extends": "../tsconfig.base.json",
    "compilerOptions": {
      "target": "ES2023", "module": "nodenext", "rootDir": ".", "noEmit": true, "types": ["node"], "esModuleInterop": true,
      "experimentalDecorators": true, "emitDecoratorMetadata": true, "strictPropertyInitialization": false
    },
    "include": ["src", "test"]
  }
  ```

  `backend/tsconfig.build.json`, so that `src/main.ts` becomes `dist/main.js`:

  ```json
  { "extends": "./tsconfig.json", "compilerOptions": { "rootDir": "src", "outDir": "dist", "noEmit": false }, "include": ["src"] }
  ```

- An old project becomes strict folder by folder, not in one commit.
- `any` is forbidden. What comes from outside is `unknown` until it is checked.

### 2.5 Lint and format

One `eslint.config.mjs` in the root. Run on the sample project with ESLint 10 and typescript-eslint 8:

```js
import js from '@eslint/js';
import tseslint from 'typescript-eslint';

export default tseslint.config(
  { ignores: ['**/dist', '**/.next', '**/coverage', '**/next-env.d.ts'] },
  js.configs.recommended,
  tseslint.configs.recommendedTypeChecked,
  { languageOptions: { parserOptions: { projectService: true, tsconfigRootDir: import.meta.dirname } } },
  { files: ['**/*.{js,mjs}'], extends: [tseslint.configs.disableTypeChecked] },
  {
    files: ['**/*.{ts,tsx}'],
    rules: {
      '@typescript-eslint/no-explicit-any': 'error',
      '@typescript-eslint/no-floating-promises': 'error', // a forgotten await loses the error
      '@typescript-eslint/ban-ts-comment': 'error',
      '@typescript-eslint/switch-exhaustiveness-check': 'error', // a new status must be handled everywhere
      'no-await-in-loop': 'error', // a query or a call in a loop. Use one query or Promise.all, or disable the line with the reason
      'no-console': ['error', { allow: ['warn', 'error'] }],
      eqeqeq: ['error', 'smart'],
    },
  },
  { files: ['frontend/**', 'cms/**'], rules: { 'no-restricted-imports': ['error', { patterns: ['**/backend/**', '@/features/*/*/**'] }] } },
  { files: ['**/*.spec.ts', '**/scripts/**', '**/seeds/**', '**/migrations/**'], rules: { 'no-await-in-loop': 'off', 'no-console': 'off' } },
  {
    // The body of an answer is `any` in a test, and node:test waits for describe and it by itself.
    files: ['**/test/**', '**/*.spec.ts'],
    rules: {
      'no-await-in-loop': 'off',
      '@typescript-eslint/no-explicit-any': 'off',
      '@typescript-eslint/no-unsafe-argument': 'off',
      '@typescript-eslint/no-unsafe-assignment': 'off',
      '@typescript-eslint/no-unsafe-call': 'off',
      '@typescript-eslint/no-unsafe-member-access': 'off',
      '@typescript-eslint/no-unsafe-return': 'off',
      '@typescript-eslint/no-floating-promises': [
        'error',
        { allowForKnownSafeCalls: [{ from: 'package', package: 'node:test', name: ['describe', 'it', 'before', 'after', 'beforeEach'] }] },
      ],
    },
  },
);
```

- It found the query in a loop by itself: `no-await-in-loop`. Where a loop is right (batches one after the other), disable the one line and
  say why.
- **`db.query()` gives `any`, and the `no-unsafe-*` rules refuse that.** Name the rows: `db.query<{ id: string }[]>('SELECT id …')`, and
  `db.query<[{ id: string }[], number]>('UPDATE … RETURNING id')`. Some printed blocks of `backend.md`, `security.md` and `cms.md` still have
  the short form: add the type when you copy them, and never switch the rule off for the app. A loop that is meant to wait
  (retries, batches) gets `// eslint-disable-next-line no-await-in-loop -- <why>`.
- React apps add `eslint-plugin-react-hooks` and `eslint-plugin-jsx-a11y`.
- Oxlint comes with new Nest 12 projects. It is much faster. Keep it if `no-floating-promises` runs with it, else ESLint.
- **Prettier** formats: `{ "singleQuote": true, "printWidth": 120 }`. Nobody discusses format, and a format change is its own commit.
- Zero warnings. A rule that is always ignored is removed, or it hides the real ones.

### 2.6 Names

| Item | Style | Example |
|---|---|---|
| Files and folders (JS, TS) | kebab-case | `booking-form.tsx`, `date-range.ts` |
| Nest files | Name and role | `bookings.service.ts`, `create-booking.dto.ts`, `booking.entity.ts` |
| Classes, components, types | PascalCase | `BookingService`, `BookingCard` |
| Variables, functions, JSON fields | camelCase | `getBookings`, `departsAt` |
| Yes or no | `is`, `has`, `can` | `isActive`, `hasSeats`, `canEdit` |
| Hooks | `use` | `useBookings`, `useCreateBooking` |
| Constants, env values | UPPER_SNAKE_CASE | `MAX_PAGE_SIZE`, `DATABASE_URL` |
| Tables, columns | snake_case, tables in the plural | `booking_items`, `created_at` |
| Addresses of the API | kebab-case, plural | `/api/v1/tour-packages` |
| Fixed values in data | snake_case text | `pending_payment` |
| Python files, functions | snake_case | `load_data.py`, `get_bookings` |
| Migrations | Verb and subject | `AddStatusToBookings` |

- One word for one thing, in the table, the API, the CMS and the site. Not `trip`, `tour` and `package` for the same.
- Units in the name: `timeoutMs`, `sizeBytes`, `priceMinor`.
- No `utils.ts` with everything. `lib/dates.ts`, `lib/money.ts`.

### 2.7 Imports

- `@/` stands for the `src` of the app, in the site and the CMS. Neighbours in the same feature use `./`.
- Direction: pages -> features -> shared parts -> lib. Never back, and never from the inside of one feature into another.
- An app never imports from another app. What both need goes into `packages/shared`.
- No `index.ts` that only exports a folder again: it causes circles, slows the build, and puts too much into the bundle. The one of a
  package is the exception.
- Order: outside packages, `@/`, `./`. The formatter does it.

### 2.8 Env names

| Name | Where | What |
|---|---|---|
| `NODE_ENV` | All | How it runs: `production` in every deployed copy. From the real environment (image, script), never from `.env` |
| `APP_ENV` | API | Where it runs: `local`, `staging`, `production` |
| `PORT` | API, site | |
| `DATABASE_URL` | API | Deployed: the user `app_user`. Only the migration step gets the address of the owner of the tables, under the same name |
| `FRONTEND_URL`, `CMS_URL` | API | Origins, for CORS and links in emails |
| `NEXT_PUBLIC_SITE_URL`, `NEXT_PUBLIC_API_URL` | Site | Public, fixed at build time |
| `API_INTERNAL_URL` | Site, on the server | The short way to the API inside the same machine |
| `SITE_INTERNAL_URL` | API | The short way to the site, for "refresh this page" |
| `INTERNAL_API_TOKEN` | API and site | The same value on both sides. **The API does not start without it.** The site needs it during the build too |
| `REVALIDATE_SECRET` | API and site | The same value on both sides |
| `FILE_LINK_SECRET` | API | Signs links to private files. Required only when the project has them. There is no `SESSION_SECRET`: the cookie holds a random token |
| `BUSINESS_TIME_ZONE` | API | Required, such as `Asia/Kathmandu` |
| `FIELD_KEYS` | API | Only with encrypted columns |
| `VITE_API_URL`, `VITE_SITE_URL` | CMS | Public, fixed at build time |

- Addresses are **origins**: `https://api.example.com`, without a path and without a slash at the end.
- Name by what it is, not by the supplier, when it can change: `SMTP_URL`, not `GMAIL_URL`. Times and sizes with the unit: `DRAIN_MS`.
- The full list with the checks: `backend.md`, "Env variables". The rules per environment: `release.md`, "Branches, environments and config".

### 2.9 `.gitignore`

```text
node_modules/
dist/
.next/
out/
coverage/
.turbo/
*.tsbuildinfo
*.log
.DS_Store
test-results/
playwright-report/

# Secrets. Only the examples are committed
.env
.env.*
!.env.example

# Runtime data, by full path. A bare "uploads/" also hides backend/src/modules/uploads
/backend/uploads/
/backend/private/

# Written by deploy.sh on the server
/current
/deploys.log
/shop-active.conf
/.deploy.lock

# Made by Next.js
next-env.d.ts
```

Afterwards `git status --ignored --short` shows what is hidden. Look for source folders in it: a bare `uploads/`, `docs/`, `lib/` or `build/`
also hides folders with that name deeper down.

### 2.10 Git

- Work on `njr`. `main` is what is live or about to be. How to commit: `workflow.md` step 4. Who merges and tags: `release.md`.
- Never in git: secrets, dumps, uploads, build output, videos over 5 MB.

### 2.11 Always

- Errors are handled or passed on, never swallowed.
- Times in UTC, shown in the zone of the business. Money as `numeric` or whole minor units, never a float.
- API contract, tables, Swagger: `backend.md` decides, for every stack.

## 3. NestJS + TypeORM

| Area | Tool |
|---|---|
| Database | PostgreSQL |
| Settings | `@nestjs/config` with a schema (Joi 18 or zod) that stops the start |
| Input | `class-validator`, `class-transformer` |
| Login | **Server sessions in an `HttpOnly` cookie, passwords with argon2id** (`security.md`, "Login") |
| API docs | `@nestjs/swagger` |
| Protection | `helmet`, `@nestjs/throttler`, CORS with exact origins |
| Logs | pino |
| Tests | Vitest or Jest, as the project was made, with Supertest and a real PostgreSQL |

```text
backend/
├── src/
│   ├── main.ts                  # start only
│   ├── setup-app.ts             # pipes, filters, prefix, version, CORS: main.ts and the tests use it
│   ├── app.module.ts
│   ├── config/                  # env.ts
│   ├── common/
│   │   ├── access.ts            # AccessGuard, @Public, @Roles, @CurrentUser. One flat folder: the printed code imports './access'
│   │   ├── sessions.ts, passwords.ts, limits.ts, csrf.ts, throttle.ts    # security.md
│   │   ├── all-exceptions.filter.ts, database-answer.ts    # the one filter
│   │   ├── pagination.ts, day-range.dto.ts, fields.ts      # page and limit DTO, the list query, rules per field
│   │   ├── outside.ts           # calling other services
│   │   └── correlation.ts, validation.ts, swagger.ts
│   ├── database/
│   │   ├── data-source.ts       # for the TypeORM command line. Same options as the app
│   │   ├── migrations/
│   │   └── seeds/
│   └── modules/
│       ├── auth/  users/  uploads/  seo/  jobs/
│       └── bookings/
│           ├── dto/             # create, update, list query, response
│           ├── entities/        # booking.entity.ts
│           ├── bookings.controller.ts
│           ├── bookings-public.controller.ts
│           ├── bookings.service.ts
│           ├── booking-price.ts # pure rules, with a test beside it
│           ├── booking-price.spec.ts
│           └── bookings.module.ts
├── test/                        # API tests, builders
├── .env.example
├── nest-cli.json, tsconfig.json
└── package.json
```

- Request: middleware -> guard -> pipe -> controller -> service -> database -> interceptor -> answer. Errors go through the one filter.
- **One global `AccessGuard`.** Every route is closed. `@Public()` opens one, `@Roles('admin')` names who may enter. No guard per
  controller that somebody can forget.
- Prefix `api` and version `1` give `/api/v1`.
- Scripts in `package.json`: `migration:generate`, `migration:run`, `migration:revert`, `migration:check`.
- Status and role columns are `varchar(20)` with a `CHECK` and one `as const` list in the code, not a database enum (`backend.md`, "Types").
- The rest: `backend.md`, "How the code is organised", "TypeORM traps" and "Start, settings, stop".

## 4. Next.js

| Area | Tool |
|---|---|
| Router | App Router |
| Look | Tailwind CSS 4, tokens in the CSS file |
| Parts | shadcn/ui, icons from lucide-react |
| Data on the server | Server Components with `'use cache'` and tags |
| Data in the browser | TanStack Query in own hooks, only where the page changes after loading |
| Forms | react-hook-form with zod |
| Movement | CSS. `motion` for what CSS cannot do |
| Pictures, fonts | `next/image`, `next/font` |

```text
frontend/
├── public/                      # files with a fixed address
├── src/
│   ├── app/
│   │   ├── layout.tsx, page.tsx, globals.css
│   │   ├── error.tsx, not-found.tsx, global-error.tsx
│   │   ├── sitemap.ts, robots.ts, manifest.ts, icon.png
│   │   ├── tours/
│   │   │   ├── page.tsx, loading.tsx
│   │   │   └── [slug]/page.tsx, opengraph-image.tsx
│   │   └── api/revalidate/route.ts
│   ├── components/
│   │   ├── ui/                  # shadcn parts
│   │   ├── layout/              # navbar, footer
│   │   └── sections/            # hero, faq: one per section key of the CMS
│   ├── features/
│   │   └── bookings/            # components, hooks, api.ts, schema.ts
│   ├── lib/                     # cms.ts, seo.ts, json-ld.tsx, env.ts, dates.ts, money.ts
│   └── proxy.ts                 # redirects and real 404s. Before Next.js 16: middleware.ts
├── next.config.ts, tsconfig.json
└── package.json
```

- `page.tsx` is short: read data, put sections together. `(group)` folders sort pages without changing the address.
- `lib/cms.ts` is the only file that reads the API on the server.
- Remote pictures: **one exact host and one folder** in `images.remotePatterns`. Never `**`: then our server resizes pictures for everybody.
- `proxy.ts` sends visitors on. It is not the lock: permission is checked where the data is read.
- The rest: `frontend.md`, "Next.js App Router", and `seo.md`.

## 5. React with Vite

| Area | Tool |
|---|---|
| Routes | React Router, each route loaded when needed |
| Look | Tailwind CSS 4, shadcn/ui |
| **Data of the server** | **TanStack Query, for every call** |
| Requests | One client file, `lib/api.ts` (`frontend.md`, "The client"). An old project keeps its axios instance |
| State of the app | `useState`, then context. Zustand when far places share it |
| Forms | react-hook-form with zod |
| Tables, charts | TanStack Table, Recharts |
| Tests | Vitest, React Testing Library, MSW for a made-up API |

```text
cms/
├── src/
│   ├── main.tsx                 # providers, router
│   ├── routes.tsx               # all addresses, lazy
│   ├── layouts/                 # frame with sidebar, login
│   ├── pages/                   # one per route, thin
│   ├── components/
│   │   ├── ui/                  # shadcn parts
│   │   └── shared/              # data table, form field, confirm, empty, error, picture field
│   ├── features/
│   │   └── bookings/
│   │       ├── api.ts           # plain functions that call the API
│   │       ├── hooks.ts         # useBookings, useCreateBooking
│   │       ├── schema.ts        # zod
│   │       └── components/
│   ├── lib/                     # api.ts, query-client.ts, query-keys.ts, dates.ts, money.ts
│   └── index.css                # Tailwind and tokens
├── nginx.conf                   # release.md, "Docker"
├── vite.config.ts, tsconfig.json
└── package.json
```

- Component -> hook -> function -> client -> API. No `fetch` in a component or an effect.
- Filters, search and page live in the address. Data of the server never goes into `useState` or a store.
- `vite.config.ts` stops the build when `VITE_API_URL` is missing.
- For a prototype the made-up data sits in MSW or in `api.ts`. Then screens and hooks stay when the real API comes. Remove it before launch.
- The rest: `frontend.md` and `cms.md`.

## 6. Node.js: scripts, workers, small services

| Area | Tool |
|---|---|
| Run | Node runs TypeScript files directly (types are only removed, not checked: `tsc --noEmit` does that). `tsx` for decorators and enums |
| Small API | Fastify or Express |
| Input, settings | zod, `node --env-file=.env` |
| Requests | `fetch` with `AbortSignal.timeout` |
| Jobs | `croner` or cron of the server. A queue in PostgreSQL first, BullMQ with Redis later (`backend.md`, "Which queue") |
| Logs | pino |

```text
service/
├── src/
│   ├── index.ts                 # start and stop
│   ├── app.ts                   # routes, middleware
│   ├── config.ts                # checked settings
│   ├── routes/                  # address -> check input -> service -> answer
│   ├── services/                # rules. Knows no request and no response
│   ├── db/                      # queries
│   ├── clients/                 # other services
│   └── jobs/
├── scripts/                     # one-off, each with a comment on top: what, how to run, safe to repeat?
├── test/
└── package.json
```

- ES modules: `"type": "module"`.
- One error handler. A failed request does not end the process. An error outside of any request is logged and ends it with code 1.
- On SIGTERM: take nothing new, finish, close the database, leave.
- A script that changes data has `--dry-run` as its default, prints what it would do, can run twice, and refuses a database that is not local.
- Large files as a stream, not into memory. Nothing long and blocking in a request.
- Paths from user input: `path.resolve`, then check that it still starts with the allowed folder.
- Webhooks: `backend.md`, "Receiving a webhook".

## 7. Python

| Area | Tool |
|---|---|
| Version | 3.12 or newer |
| Environment and packages | `uv` with `pyproject.toml` and `uv.lock`. `venv` with `requirements.txt` where a project has it |
| Lint and format | Ruff for both |
| Types | Hints on all functions, checked with mypy or pyright |
| API | FastAPI, Pydantic, SQLAlchemy, Alembic |
| Data | pandas or polars |
| Requests | httpx with a timeout |
| Scraping | BeautifulSoup, Playwright |
| Tests | pytest |

```text
app/                                learning/
├── pyproject.toml, uv.lock         ├── basics/  data/  api/  ai/
├── src/app/                        ├── notebooks/
│   ├── main.py                     ├── notes.md        # what I learned, in simple words
│   ├── core/       # settings      └── pyproject.toml
│   ├── routers/
│   ├── schemas/    # Pydantic
│   ├── services/
│   └── models/     # and session
├── migrations/     # Alembic
└── tests/
```

```bash
uv init && uv add httpx && uv run main.py        # makes .venv by itself
python3 -m venv .venv && source .venv/bin/activate && pip install -r requirements.txt     # without uv
```

- Never install into the Python of the system.
- Files with `encoding='utf-8'`, or Devanagari text breaks on some machines. Paths with `pathlib`.
- SQL with parameters, never with f-strings. `if __name__ == '__main__':` in scripts.
- Settings through Pydantic settings. Times with a zone: `datetime.now(timezone.utc)`.
- When the owner is learning: explain each new idea with a small example that runs, and a line in `notes.md`.

## 8. Mistakes that have happened

| Mistake | Instead |
|---|---|
| Code for an older version of the library | Read `package.json` first, then the docs of that version |
| `docs/` in `.gitignore` also hid a page folder of the site named `docs` | A slash in front: `/docs/` |
| The registry was copied into the CMS and the site, and one copy was changed | `packages/shared` |
| A default with `??` for an env value that was `""` | The "or" operator, which also replaces an empty text |
| Two lockfiles, and the server installed other versions | One package manager |
| Works on a Mac, "module not found" on the server: `Button.tsx` and `./button` | kebab-case for files, and `forceConsistentCasingInFileNames` |
| `utils.ts` with 900 lines | A file per subject |
| A folder for each layer (`controllers/`, `services/`) in a large app | A folder for each feature |

## 9. Done means

- [ ] Structure and names follow the project, then this file
- [ ] A new project uses the default stack and the reply names it, or the owner said yes to another one
- [ ] Types, lint and format pass without warnings, and no rule was switched off to get there
- [ ] No import across apps, from the inside of another feature, or in a circle
- [ ] New env values are in `.env.example`, in the check at the start, and in `overview.md`
- [ ] `git status --ignored --short` hides no source file
- [ ] One lockfile changed, only for packages the task needed
