---
type: standard
priority: 1
read_when: Any backend work. A table, a migration, an endpoint, a payload, a response, API docs.
then: workflow.md step 5 (Check)
---

# Backend: tables, payloads, API docs

How to build the backend so that tables, payloads and API documentation are never an afterthought. Examples use NestJS,
TypeORM and PostgreSQL. In another stack, keep the rules and use that stack's tools. `language.md` has the folder structure,
and `security.md` has the login and permission rules.

## 1. The order of work

Do these in order. Do not write a controller before steps 1 to 3 are written down.

1. **Tables.** Write the table sheet (section 2.1) in `architecture.md`.
2. **Entity and migration.** Write the entity, generate the migration from it, read it, run it up, down and up again on a local database.
3. **Contract.** List the endpoints with their request and response payloads (section 3.1).
4. **Code.** DTOs, service, controller.
5. **Swagger.** Every endpoint documented, in ascending order (section 5).
6. **Prove it.** Call every endpoint. The Swagger test (section 5.4) passes.

## 2. Database

### 2.1 The table sheet

Write this for every new or changed table, before any code:

```markdown
### bookings
One row per confirmed or pending booking.

| Column | Type | Null | Default | Rule |
|---|---|---|---|---|
| id | uuid | no | gen_random_uuid() | Primary key |
| reference | varchar(20) | no | | Unique. Shown to customers |
| customer_id | uuid | no | | FK customers.id, ON DELETE RESTRICT |
| status | varchar(20) | no | 'pending' | pending, confirmed, cancelled |
| total_amount | numeric(12,2) | no | | >= 0. Computed on the server |

**Relations:** many bookings to one customer. One booking to many booking_items (CASCADE).
**Indexes:** customer_id. (status, created_at DESC) for the staff list.
**Deleted how:** soft delete.
```

### 2.2 Names

| Thing | Rule | Example |
|---|---|---|
| Table | Plural, snake_case | `booking_items` |
| Column | snake_case, no table prefix | `total_amount`, not `booking_total_amount` |
| Foreign key | Singular table + `_id` | `customer_id` |
| Join table | Both names | `tour_regions` |
| Boolean | `is_` or `has_` | `is_active` |
| Time, date | `_at` for a moment, `_date` for a day | `confirmed_at`, `departure_date` |
| Index, unique, check | `idx_`, `uq_`, `chk_` + table + columns | `uq_tours_slug_live` |

### 2.3 Columns every table has

| Column | Type | When |
|---|---|---|
| `id` | `uuid` primary key | Always |
| `created_at`, `updated_at` | `timestamptz(3) NOT NULL DEFAULT now()`. Milliseconds, as in JavaScript, so that a value sent back still matches | Always |
| `deleted_at` | `timestamptz NULL` | People can delete it and may want it back |
| `is_active` | `boolean NOT NULL` | It can be published or hidden |
| `display_order` | `integer NOT NULL DEFAULT 0` | Staff choose the order |
| `created_by`, `updated_by` | `uuid` FK | Somebody will ask who did it |

### 2.4 Types

| Data | Use | Never |
|---|---|---|
| Money | `numeric(12,2)` plus a currency column, or integer minor units | `float`, `real` |
| A moment | `timestamptz`, stored in UTC | `timestamp`, text |
| A day with no time | `date` | `timestamptz` |
| Fixed set of values | `varchar` + `CHECK`, or a Postgres enum | Free text |
| Email | Lowercased before saving, with a unique index | Mixed case |
| Phone | Text, with the country code | A number |
| File | Its URL or storage key, as text | The bytes |
| Shape that differs per row | `jsonb`, validated in the API | `jsonb` for anything you filter, join or sum |

### 2.5 Structure rules

- **One fact in one place.** If two columns must always agree, remove one. Copy a value only when history needs it, such as
  the price at the time of booking, and say so in the table sheet.
- **No lists in a column.** Comma-separated ids or `item1, item2, item3` become a child table.
- **The database enforces the rules**: `NOT NULL` unless empty means something, `UNIQUE`, `CHECK`, and a real foreign key on
  every relation with a chosen `ON DELETE`.

  | `ON DELETE` | Use it when |
  |---|---|
  | `CASCADE` | The child means nothing without its parent (section items) |
  | `RESTRICT` | Deleting would lose a record that matters (bookings of a customer) |
  | `SET NULL` | The link is optional (author of a post) |

- **Unique with soft delete** needs a partial index, or a deleted slug can never be used again:
  `CREATE UNIQUE INDEX uq_tours_slug_live ON tours (slug) WHERE deleted_at IS NULL;`
- **Index** every foreign key, and the columns each list filters and sorts by. In a combined index, put the columns compared
  with `=` first and the sort column last. Check a slow query with `EXPLAIN ANALYZE`; do not guess.

### 2.6 Migrations

- Every schema change is a migration. `synchronize` stays `false`.
- Read a generated migration before running it. ORMs sometimes drop and recreate a column instead of renaming it, which
  deletes the data.
- Never edit one that has already run elsewhere. Write a new one.
- A new required column on a table with rows needs a default or a backfill.
- To rename or remove a column in a live system: add the new one, write both, copy the old data, read the new one, and remove
  the old one in a later release.
- No website content in migrations. First admin and fixed lookup rows go in a seed that is safe to run twice.

### 2.7 Queries

- Never run a query inside a loop. Load related rows with a join or `WHERE id IN (...)`. Write in batches.
- Select only what the response needs. Never return an unlimited list.
- Several writes that belong together go in one transaction. No HTTP calls or emails inside it.
- Uniqueness: save, then turn Postgres error `23505` into a 409. Checking first and saving after lets two requests through.
- Counters and stock change in one statement: `UPDATE ... SET seats = seats - 1 WHERE id = $1 AND seats > 0`.
- Values always go in as parameters. Sort columns come from an allow-list.

## 3. API contract

### 3.1 The endpoint sheet

Write this before the controller. The frontend and CMS build against it.

```markdown
| # | Method and path | Who | Request | Success | Errors |
|---|---|---|---|---|---|
| 1 | GET /api/v1/tours/public | Anyone | ?page, limit, search | 200 TourCard[] + meta | 400 |
| 2 | POST /api/v1/tours | Editor | CreateTour | 201 Tour | 400, 401, 403, 409 |
```

### 3.2 Addresses

- `/api/v1/` + plural noun in kebab-case: `/api/v1/blog-posts/:id`. No verbs, except an action that is not an edit:
  `POST /bookings/:id/cancel`.
- One level of nesting at most: `/tours/:tourId/reviews`.
- An API address in an env variable is the **origin only**. Each client adds `/api/v1` once.

**The standard set, in this order in the controller.** Fixed words come before `:id`, or the router reads `public` as an id.

| # | Route | Who | Success |
|---|---|---|---|
| 1 | `GET /things/public` | Anyone | 200, active only |
| 2 | `GET /things/public/:slug` | Anyone | 200, or 404 when missing or hidden |
| 3 | `GET /things` | Staff | 200, paginated, includes hidden |
| 4 | `GET /things/:id` | Staff | 200 |
| 5 | `POST /things` | Staff who may write | 201 |
| 6 | `PATCH /things/:id/toggle` | Staff who may write | 200, flips `isActive` |
| 7 | `PATCH /things/:id` | Staff who may write | 200, changes only the fields sent |
| 8 | `DELETE /things/:id` | Staff who may write | 204, no body |

### 3.3 Responses: one shape everywhere

```jsonc
// One record
{ "data": { "id": "…", "title": "Everest" } }

// A list. An empty list is 200 with [], never 404
{ "data": [ … ], "meta": { "page": 1, "limit": 20, "total": 57, "totalPages": 3 } }

// A write. The CMS shows this message
{ "message": "Tour created", "data": { … } }

// Any error
{ "statusCode": 400, "message": "Validation failed",
  "errors": [ { "field": "title", "message": "title should not be empty" } ] }

// A server error. The detail is in the log, under this id
{ "statusCode": 500, "message": "Internal server error", "correlationId": "…" }
```

An existing project keeps the shape it has. Never mix two shapes in one project.

| Code | Use it for |
|---|---|
| 200, 201, 204 | Read or changed, created, deleted |
| 400 | Payload is wrong |
| 401, 403 | Not logged in, logged in but not allowed |
| 404 | Does not exist, or this user may not know that it does |
| 409 | Conflicts with what is there: duplicate slug, sold out |
| 413, 415, 429 | Too large, wrong file type, too many requests |

### 3.4 Lists

- `page` (from 1), `limit` (default 20, maximum 100, enforced on the server), `search`, then named filters such as `status`.
- The sort order is fixed and ends with `id`, so no row shows twice or goes missing between pages.
- Very large or fast-growing tables use a cursor instead of page numbers.

## 4. Payloads

### 4.1 One class per direction

| Class | Holds | Never holds |
|---|---|---|
| `CreateTourDto` | What the client may set | `id`, dates, `createdBy`, role, totals, status it may not choose |
| `UpdateTourDto` | `PartialType(CreateTourDto, { skipNullProperties: false })`, plus `updatedAt` where two people may edit: it is compared, never written | Fields that cannot change after creation |
| `TourQueryDto` | Page, limit, search, filters | |
| `TourResponseDto` | What a staff screen shows | Password hash, tokens, internal notes |
| `TourCardDto` | What a public list shows | Long text and fields the card does not draw |

An entity never leaves the service. A request body never goes straight into `save()`.

### 4.2 Rules

- **JSON is camelCase, the database is snake_case.** The entity maps between them. A field has the same name in the request, the
  response, the CMS and the site.
- **Unknown fields are refused** (`whitelist` + `forbidNonWhitelisted`), so nobody can send `role` or `price`.
- **Every string has a maximum length**, every number a range, every array a maximum size, every nested object its own class with
  `@ValidateNested()` and `@Type()`.
- **The server decides** prices, totals, ownership, status changes and dates. The client sends ids and quantities.
- **Dates** travel as ISO 8601 in UTC (`2027-03-01T09:30:00Z`). A plain day is `2027-03-01`.
- **Money** travels as a string or in minor units, with its currency. Postgres `numeric` arrives in Node as a string: convert it in
  one place.
- **In a PATCH**, a missing field means "leave it", and `null` means "clear it". Only optional fields can be cleared. `null` in
  a required one is a 400, which is what `skipNullProperties: false` does. Without it, `null` reaches the database and gives a 500.
- **Child lists** are replaced as a whole when sent, in one transaction, and untouched when missing.
- **Retries are safe** for payments, orders and bookings: accept an `Idempotency-Key` header and return the first result again.

### 4.3 Files

**A new project with a CMS** uploads first and then sends plain JSON (`cms.md` sections 5.3 and 14.5). The rules below are for forms that send
the file together with the text.

- A request with files is `multipart/form-data`, where every value is text. Send objects and arrays as one JSON string and parse
  them in the DTO. Turn booleans from text explicitly: automatic conversion makes `"false"` become `true`.
- Each file has a partner field for its address: `coverImage` (the file) and `coverImageUrl`. A new file wins, then the URL.
  An empty URL clears it, and neither one leaves it as it is.
- Check the type from the bytes, limit the size, name the file yourself, and convert images to WebP.
- Save the row first and store the file after, so a refused save leaves no stray file. Delete the file it replaced.

### 4.4 Set it once, for the whole app

```ts
app.useGlobalPipes(
  new ValidationPipe({
    whitelist: true,
    forbidNonWhitelisted: true,
    transform: true,
    exceptionFactory: (errors) =>
      new BadRequestException({ statusCode: 400, message: 'Validation failed', errors: flattenErrors(errors) }),
  }),
);

/** Nested errors get a dotted path: items.0.quantity */
export function flattenErrors(errors: ValidationError[], parent = ''): { field: string; message: string }[] {
  return errors.flatMap((e) => {
    const field = parent ? `${parent}.${e.property}` : e.property;
    return [
      ...Object.values(e.constraints ?? {}).map((message) => ({ field, message })),
      ...flattenErrors(e.children ?? [], field),
    ];
  });
}
```

Also once: security headers, a CORS list of exact origins, rate limits (tighter on login and public forms), a body size limit,
env variables checked at startup, one exception filter for the error shape, and a health check.

## 5. API documentation with Swagger

An endpoint that is not in Swagger is not finished. The docs come from the code, so they are written in the same commit.

### 5.1 Setup

```ts
if (config.get('SWAGGER_ENABLED') === true) { // Joi.boolean().default(false) in the env schema, or the text "false" counts as on
  // on locally and in staging, off in production unless it is behind a login
  const document = SwaggerModule.createDocument(
    app,
    new DocumentBuilder().setTitle('Project API').setVersion('1.0').addBearerAuth().build(),
  );
  SwaggerModule.setup('api/docs', app, document, {
    jsonDocumentUrl: 'api/docs/json',
    swaggerOptions: { tagsSorter: 'alpha', operationsSorter: 'alpha', persistAuthorization: true },
  });
}
```

If staff log in with a cookie, use `addCookieAuth` instead of `addBearerAuth`.

### 5.2 Ascending order

Swagger UI sorts groups by their text, so **every tag starts with a two-digit number**. Number them in the order a new developer
would use the API. Inside a group, endpoints sort by path.

| Tag | Holds |
|---|---|
| `01. Auth` | Login, logout, refresh, me |
| `02. Users` | Staff and roles |
| `03. Pages` … | One per module, in the order of the CMS menu |
| `90. Public forms` | Contact, booking, newsletter |
| `98. Uploads`, `99. Health` | Shared pieces |

- Keep all tags in one file, `common/swagger-tags.ts`. Controllers use the constant and never type the text.
- Always two digits. Without the zero, `10` sorts before `2`.
- Leave gaps between groups, so a new module does not renumber the others.

### 5.3 What every endpoint has

```ts
@ApiTags(TAGS.tours)
@Controller({ path: 'tours', version: '1' })
export class TourController {
  @Post()
  @Roles(...WRITE_ROLES)
  @ApiBearerAuth()
  @ApiOperation({ summary: 'Create a tour', description: 'Starts hidden. Fills the slug from the title when it is empty.' })
  @ApiCreatedResponse({ type: TourEnvelopeDto })
  @ApiBadRequestResponse({ type: ApiErrorDto, description: 'A field is missing or wrong' })
  @ApiUnauthorizedResponse({ type: ApiErrorDto })
  @ApiForbiddenResponse({ type: ApiErrorDto })
  @ApiConflictResponse({ type: ApiErrorDto, description: 'The slug is taken' })
  create(@Body() dto: CreateTourDto) { … }
}
```

| Needs | Rule |
|---|---|
| Tag | From `TAGS` |
| Summary | Starts with a verb, says what it does in plain words |
| Request | A DTO class. Every field has `@ApiProperty` with an **example**, and its limits |
| Success | The real response class, including the `data` wrapper |
| Errors | Each code from the endpoint sheet, with when it happens |
| Login | `@ApiBearerAuth()` on guarded routes. Public routes have none |
| Files | `@ApiConsumes('multipart/form-data')`, and `format: 'binary'` on the field |

Examples are realistic (`"Everest Base Camp"`, not `"string"`) and never real customer data.

### 5.4 A test that keeps the docs complete

Add this once. It fails when somebody forgets.

```ts
/** Every endpoint has a numbered tag, a summary and a described success response. */
export function findSwaggerGaps(document: OpenAPIObject): string[] {
  const gaps: string[] = [];
  for (const [path, item] of Object.entries(document.paths)) {
    for (const method of ['get', 'post', 'put', 'patch', 'delete'] as const) {
      const op = item[method];
      if (!op) continue;
      const at = `${method.toUpperCase()} ${path}`;
      if (!op.tags?.some((tag) => /^\d{2}\. /.test(tag))) gaps.push(`${at}: no numbered tag`);
      if (!op.summary) gaps.push(`${at}: no summary`);
      const ok = Object.entries(op.responses).find(([code]) => code.startsWith('2'));
      if (!ok || (ok[0] !== '204' && !(ok[1] && 'content' in ok[1] && ok[1].content))) gaps.push(`${at}: no success response type`);
    }
  }
  return gaps;
}

it('documents every endpoint', () => {
  expect(findSwaggerGaps(document)).toEqual([]);
});
```

## 6. Running it well

**Layers.** Controller: route, guard, DTO, one service call. Service: rules, ownership checks, transactions. Entity: the table. One
module per subject. Reading another module's data goes through its service.

**When something outside fails.** Every outside call has a timeout. Retry only what is safe to repeat, with growing waits. An error in a
login, permission or payment check means **no**. Never swallow an error.

**Logs.** One line per failure, with the correlation id, method and path. No passwords, tokens, query strings or personal data.

**Worth building from the start**, because it is hard to add later: one test that calls every route as nobody, as each role and as a disabled
user; env variables checked at startup; personal documents encrypted in their column; the correlation id in every error; and a health
check that also asks the database.

**Add a tool only when its moment has come.** Start with one app and one Postgres.

| Tool | Add it when |
|---|---|
| Background job queue | Work takes over about 500 ms, or must be retried: emails, exports, image work |
| Redis | More than one server shares limits, sessions or cache, or a measured query stays slow after indexing |
| Object storage (S3, R2) | More than one server, or uploads must survive a redeploy |
| Postgres full-text search | `ILIKE` gets slow. A search engine only after that |
| Websockets or SSE | People must see changes within seconds, and refreshing is not enough |
| Microservices, Kafka, Kubernetes | Practically never here. Ask the owner first |

## 7. Done means

- [ ] The table sheet is in `architecture.md` and matches the real table
- [ ] The migration ran up, down and up again
- [ ] Foreign keys, unique rules, checks and indexes are in the database, not only in the code
- [ ] Each endpoint was called: success, bad payload, unknown field, no login, wrong role, someone else's record, not found, duplicate
- [ ] All responses and errors use the one shape
- [ ] Lists are paginated with a maximum, and one page makes a fixed number of queries
- [ ] No entity, secret or internal field is in a response
- [ ] Swagger shows every endpoint in ascending order, with examples, and its test passes
- [ ] The CMS and the site use the same field names, and still work
