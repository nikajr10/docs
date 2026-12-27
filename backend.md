---
type: standard
priority: 1
read_when: Any backend work. A table, a migration, an endpoint, a payload, a response, API docs.
then: workflow.md step 5 (Check)
---

# Backend: database, API, payloads, API docs

How to build the backend so that tables, lists, queries, payloads and API documentation are never an afterthought. Examples use NestJS,
TypeORM and PostgreSQL. In another stack, keep the rules and use that stack's tools. `language.md` has the folder structure, and
`security.md` has the login and permission rules. The code was run on PostgreSQL 18 with TypeORM 1.1 and
0.3.31, and from section 11 on with NestJS 12 and Express 5. Where Nest 11 differs, the text says so.

**Find it fast**

| You are doing this | Read |
|---|---|
| Starting any backend task | 1 |
| A new table or column: names, types, keys, constraints, delete rules | 2 |
| Bookings that must not overlap, reference numbers, trees, translations, history | 2.6 to 2.10 |
| Several of the same thing for some nights or hours: hotel rooms, rental cars | 2.11 |
| An index, or a slow query and its `EXPLAIN` | 3 |
| A list, a table screen, "load more", a filter, a sort, an export, a bulk action | 4 |
| Data of a row that comes from another table; a query in a loop (N+1) | 5 |
| Saving more than one thing, seats and stock, double clicks, two people at once, database errors | 6 |
| Pool, timeouts, slow query log, cache, numbers on a dashboard | 7 |
| Any change to a table that exists | 8 |
| TypeORM does something strange | 9 |
| Search, time zones, money, reports | 10 |
| Layers, modules, circular imports, file size, names, error classes | 11 |
| Endpoint sheet, addresses, verbs, status codes, response shape | 12.1 to 12.5 |
| `page`, `limit`, `sort`, filters, search, date ranges | 12.6 |
| Bulk actions, related data without a call per row, versions, HTTP cache, limits | 12.7 to 12.11 |
| The error shape and the exception filter | 13 |
| Validation rules per field type, null and missing, clean text, dates, numbers | 14 |
| Swagger: order, envelopes, error decorator, test, typed client | 15 |
| Idempotency keys, statuses and their moves | 16 |
| Payments and webhooks | 17 |
| Calling another service: timeout, retry, limits | 18 |
| Jobs, outbox, cron | 19 |
| Email and SMS | 20 |
| Downloads, CSV, Excel, imports, PDF | 21 |
| Live updates | 22 |
| `main.ts`, `setupApp`, env variables, health, timeouts, shutdown | 23 |
| Memory, event loop, streams | 24 |
| Logs, metrics, alerts, audit | 25 |
| Time zones in the API and in jobs | 10.2, 26 |
| Cache, second server, bigger tools, cost | 27 |
| Backend tests, permission matrix | 28 |
| Mistakes to avoid, and the final checklist | 29, 30 |

## 1. The order of work

Do these in order. Do not write a controller before steps 1 to 3 are written down.

1. **Size.** Write one line per table: rows now, rows in two years, who reads it, who writes it. It decides the paging (section 4.1) and
   the indexes. Unknown: assume 10,000 rows and say so.
2. **Tables.** Write the table sheet (section 2.1) in `architecture.md`.
3. **Contract.** List the endpoints with their request and response payloads.
4. **Entity and migration.** Write the entity, generate the migration from it, **read it**, run it up, down and up again on a local
   database.
5. **Code.** DTOs, service, controller. For every list, write down which queries one page makes before you write the first one.
6. **Swagger.** Every endpoint documented, in ascending order.
7. **Prove it.** Call every endpoint. The query count test (section 5.5) and the Swagger test pass. Fill the table with 50 rows and look
   at the log: the number of queries did not grow.

Commit after each step that works.

**Before you add something new,** look for it: a shared `paginate`, a `Crud` class, a filter for database errors. One project has one of
each.

## 2. Tables

### 2.1 The table sheet

Write this for every new or changed table, before any code:

```markdown
### bookings
One row per booking, also cancelled ones. About 3,000 a year. Written by visitors, read by staff.

| Column | Type | Null | Default | Rule |
|---|---|---|---|---|
| id | uuid | no | gen_random_uuid() | Primary key |
| reference | varchar(20) | no | | Unique. Shown to customers |
| customer_id | uuid | no | | FK customers.id, ON DELETE RESTRICT |
| status | varchar(20) | no | 'pending' | pending, confirmed, cancelled, completed, expired |
| total_amount | numeric(12,2) | no | | >= 0. Computed on the server |
| currency | char(3) | no | | ISO 4217 |

**Relations:** many bookings to one customer. One booking to many booking_items (CASCADE).
**Indexes:** customer_id. (status, created_at DESC, id DESC) for the staff list.
**Status goes:** pending -> confirmed, cancelled or expired. confirmed -> cancelled or completed. Nothing leaves the other three.
**Deleted how:** soft delete. **Kept for:** 7 years, then the name, email and phone are cleared.
```

### 2.2 Names

| Thing | Rule | Example |
|---|---|---|
| Table | Plural, snake_case | `booking_items` |
| Column | snake_case, no table prefix | `total_amount`, not `booking_total_amount` |
| Foreign key | Singular table + `_id`. Two to the same table: say which | `customer_id`, `home_team_id` |
| Join table | Both names | `tour_regions` |
| Boolean | `is_` or `has_`, and positive | `is_active`, not `is_not_hidden` |
| Time, date | `_at` for a moment, `_date` for a day | `confirmed_at`, `departure_date` |
| Unit in the name when it is not obvious | `_minutes`, `_kg`, `_minor` | `duration_minutes` |
| Index, unique, check, foreign key, exclusion | `idx_`, `uq_`, `chk_`, `fk_`, `ex_` + table + columns | `uq_tours_slug_live` |

- Give constraints a name yourself. The error carries that name, and it picks the message (section 6.7).
- Names are at most 63 characters. Postgres cuts longer ones without an error, and two of them can then collide.
- No reserved words: not `order`, `user`, `group`, `end`. Use `display_order`, `staff_users`, `end_date`. Otherwise every raw query needs
  quotes.

### 2.3 Columns every table has

| Column | Type | When |
|---|---|---|
| `id` | `uuid` primary key | Always |
| `created_at`, `updated_at` | `timestamptz(3) NOT NULL DEFAULT now()`. Milliseconds, as in JavaScript, so that a value sent back still matches | Always |
| `deleted_at` | `timestamptz(3) NULL` | People can delete it and may want it back |
| `is_active` | `boolean NOT NULL` | It can be published or hidden |
| `display_order` | `integer NOT NULL DEFAULT 0` | Staff choose the order |
| `created_by`, `updated_by` | `uuid` FK to staff, `ON DELETE SET NULL` | Somebody will ask who did it |

- `updated_at` changes by itself only through TypeORM. Every raw `UPDATE` sets `updated_at = now()` too.
- Do not set `updated_at` for things that are not edits, such as a view counter. The sitemap and the "changed by" check read it.

**Which id**

| Id | Use it | Good to know |
|---|---|---|
| UUID v4, `gen_random_uuid()` | Default, for everything a client may see | Built in since Postgres 13. Random, so new rows land all over the index. Not felt below some million rows |
| UUID v7, `uuidv7()` in Postgres 18, `crypto.randomUUIDv7()` in Node 24 | Tables that grow fast: logs, events, messages | New rows land at the end of the index, so writes stay fast. **It shows when the row was made** |
| `bigint GENERATED ALWAYS AS IDENTITY` | Inner tables that no client sees | Small and fast. In an address it can be guessed and shows how many there are. Not `serial`, not `int` |

- Set `uuidExtension: 'pgcrypto'` in the TypeORM options. Without it the default is `uuid_generate_v4()`, which needs an extension that a
  fresh database does not have, and the first migration fails.
- An id that is hard to guess is not a permission. Ownership is checked anyway (`security.md`).

### 2.4 Types

| Data | Use | Never |
|---|---|---|
| Money | `numeric(12,2)` plus a currency column, or integer minor units | `float`, `real`: 0.1 + 0.2 is 0.30000000000000004 |
| A rate or percentage | `numeric(7,4)` | `float` |
| A moment | `timestamptz(3)`, stored in UTC | `timestamp`, text |
| A day with no time (birthday, departure) | `date` | `timestamptz`: it becomes the day before in another zone |
| A local time that repeats ("opens at 09:00") | `time` plus the zone of the place | A moment in UTC |
| A future event at a place | `timestamptz`, plus the zone name `Asia/Kathmandu` when the place's clock rules may change | An offset such as `+05:45` |
| Fixed set of values | `varchar(20)` + `CHECK` | Free text |
| Short text | `varchar(n)` with the same `n` as in the DTO | `text` with no limit anywhere |
| Long text | `text`, with the limit in the DTO | |
| Email | `varchar(254)`, lowercased before saving, unique on `lower(email)` | Mixed case |
| Phone | `varchar(20)` text, with the country code | A number: it loses the zero and the plus |
| Country, currency, language | ISO codes: `NP`, `USD`, `en` | Names in words |
| File | Its URL or storage key, as text | The bytes |
| Shape that differs per row | `jsonb`, validated in the API | `jsonb` for anything you filter, join or sum |
| Yes or no | `boolean NOT NULL` | Null as a third answer. Use a status |
| Large counts | `bigint` | `int` ends at 2.1 billion |

**Enum or check?** Default: `varchar(20)` + `CHECK`, with one `as const` list in the code. A Postgres enum can only grow: a value cannot
be removed, a new one cannot be used in the transaction that adds it, and it sorts in the order it was declared. Keep enums where a
project already has them. When staff may add values themselves, it is a lookup table with a foreign key.

**Limits for `jsonb`**

- Allowed for: page content of varying shape, a snapshot of what was bought, the raw answer of an outside service.
- Not allowed for: ids of other tables (no foreign key, so they point at deleted rows), anything in `WHERE`, `ORDER BY` or a sum.
- Validate the shape in the DTO, and limit it twice: `CHECK (jsonb_typeof(extra) = 'object' AND pg_column_size(extra) < 65536)`.
- A save replaces the whole value. Two people who change two different keys overwrite each other: compare `updated_at` (section 6.4).
- One key that must be filtered after all gets its own column. Until then: `CREATE INDEX … ON t ((extra->>'color'))`.
- Do not select it in lists. A value over about 2 kB is stored apart and read with extra work.

### 2.5 Rules in the database

The database enforces the rules. Code has bugs, and two requests can pass the same check at the same time.

| Rule | How |
|---|---|
| Must be there | `NOT NULL`, unless empty means something. Then the table sheet says what |
| Only once | `UNIQUE`, or a unique index `WHERE deleted_at IS NULL` |
| Only once, where a column may be empty | `UNIQUE NULLS NOT DISTINCT (a, b)`, Postgres 15 and later. A plain one allows many rows with a null |
| A value in a range | `CHECK (seats >= 0)`. **A null passes every check**, so add `NOT NULL` |
| Two columns together | `CHECK (end_date > start_date)`, `CHECK ((status = 'cancelled') = (cancelled_at IS NOT NULL))` |
| Points at something real | A foreign key on every relation, with a chosen `ON DELETE` |
| Both belong to the same parent | A foreign key over two columns: `FOREIGN KEY (home_id, season_id) REFERENCES teams (id, season_id)`, with `UNIQUE (id, season_id)` on teams |
| No overlap | An exclusion constraint (section 2.6) |
| Only one main row | `CREATE UNIQUE INDEX uq_pages_main ON pages (is_main) WHERE is_main` |
| Exactly one row in the table (settings) | `CREATE UNIQUE INDEX uq_settings_one ON site_settings ((true))` |

| `ON DELETE` | Use it when |
|---|---|
| `CASCADE` | The child means nothing without its parent (booking items) |
| `RESTRICT` | Deleting would lose a record that matters (bookings of a customer) |
| `SET NULL` | The link is optional (author of a post) |

- **One fact in one place.** If two columns must always agree, remove one. Copy a value only when history needs it, such as the title and
  price at the time of booking, and say so in the table sheet.
- **No lists in a column.** Comma-separated ids or `item1, item2, item3` become a child table.
- **Nothing is computed twice.** A total that is always the sum of its parts is a query, or a generated column:
  `line_total numeric(12,2) GENERATED ALWAYS AS (quantity * unit_price) STORED`.
- **Status changes** are a list in the code (`pending` -> `confirmed`), and the update checks the old status:
  `UPDATE … SET status = 'confirmed' WHERE id = $1 AND status = 'pending'`. No row changed: 409.

The same rules on the entity, so that generated migrations know them:

```ts
@Entity('bookings')
@Index('uq_bookings_reference_live', ['reference'], { unique: true, where: 'deleted_at IS NULL' })
@Index('idx_bookings_room_id', ['roomId'])
@Index('idx_bookings_name_trgm', { synchronize: false }) // made by hand in a migration: never touch it
@Check('chk_bookings_status', `status IN ('pending', 'confirmed', 'cancelled', 'completed', 'expired')`)
@Check('chk_bookings_dates', 'end_date > start_date')
@Exclusion(
  'ex_bookings_room_dates',
  `USING gist (room_id WITH =, daterange(start_date, end_date, '[)') WITH &&)
   WHERE (status NOT IN ('cancelled', 'expired') AND deleted_at IS NULL)`,
)
export class Booking {
  @PrimaryGeneratedColumn('uuid')
  id!: string;

  @Column({ type: 'varchar', length: 20 })
  reference!: string;

  @Column({ name: 'room_id', type: 'uuid' })
  roomId!: string;

  @ManyToOne(() => Room, { nullable: false, onDelete: 'RESTRICT' })
  @JoinColumn({ name: 'room_id', foreignKeyConstraintName: 'fk_bookings_room_id' })
  room!: Relation<Room>;

  @Column({ name: 'start_date', type: 'date' })
  startDate!: string; // a day is text, 2027-03-01, never a Date

  @Column({ name: 'end_date', type: 'date' })
  endDate!: string;

  @Column({ type: 'varchar', length: 20, default: 'pending' })
  status!: BookingStatus;

  @Column({ name: 'total_amount', type: 'numeric', precision: 12, scale: 2 })
  totalAmount!: string; // numeric arrives as text

  @Column({ name: 'internal_note', type: 'text', nullable: true }) // `type` is needed here (section 9)
  internalNote!: string | null;

  @CreateDateColumn({ name: 'created_at', type: 'timestamptz', precision: 3 })
  createdAt!: Date;

  @UpdateDateColumn({ name: 'updated_at', type: 'timestamptz', precision: 3 })
  updatedAt!: Date;

  @DeleteDateColumn({ name: 'deleted_at', type: 'timestamptz', precision: 3 })
  deletedAt!: Date | null;
}
```

### 2.6 Bookings that must not overlap

Checking for a free room first and saving after lets two people through. The database can refuse the second one:

```sql
CREATE EXTENSION IF NOT EXISTS btree_gist;

ALTER TABLE bookings ADD CONSTRAINT ex_bookings_room_dates
  EXCLUDE USING gist (room_id WITH =, daterange(start_date, end_date, '[)') WITH &&)
  WHERE (status NOT IN ('cancelled', 'expired') AND deleted_at IS NULL);
```

- `[)` means the first day counts and the last does not, so one guest can leave on the day the next one arrives. For times use
  `tstzrange(starts_at, ends_at, '[)')`.
- The second booking gets error `23P01`. Answer 409, "These dates have just been taken", and load the calendar again.
- Time to clean between two bookings is a column of its own, `blocked_until`, and the range ends there. `ends_at + interval '30 minutes'`
  inside the constraint is refused: `functions in index expression must be marked IMMUTABLE`.
- **A held place that is not paid** is `pending` with an `expires_at`. `now()` is not allowed in the `WHERE`, so a job, and the
  booking itself just before it inserts, sets expired ones to `expired`.
- Many places per departure is not an overlap. It is a counter (section 6.5).
- Several of the same room or car, for a range of days: section 2.11.

### 2.7 Soft delete and what follows from it

Use soft delete for what people make and may want back: pages, posts, tours, bookings. Use a real delete for join rows, sessions, tokens,
logs, and for personal data that must be erased.

| What changes | Do this |
|---|---|
| Every query | TypeORM adds `deleted_at IS NULL` to `find*` and to `createQueryBuilder().getMany()`. It does **not** for `update()`, `increment()`, `delete()`, an `UPDATE` query builder, and raw SQL. Add it yourself there |
| Unique rules | A partial index, or a deleted slug can never be used again: `CREATE UNIQUE INDEX uq_tours_slug_live ON tours (slug) WHERE deleted_at IS NULL` |
| Foreign keys | They do not notice. `CASCADE`, `RESTRICT` and `SET NULL` do nothing on a soft delete. The service deletes the children, or refuses, in the same transaction |
| Child made at the same moment | It lands on a deleted parent. Lock the parent when adding a child (section 6.3) |
| Showing a child whose parent is deleted | The relation is `null` with `relations`, and the whole row is missing with `innerJoinAndSelect`. Handle both |
| Restore | The slug may be taken by now: the restored record gets the next free one (`-2`), and the answer says so (as in `cms.md`). Other unique values: catch `23505` and answer 409. Bring back only the children that were deleted **in the same delete** (same `deleted_at`), not those deleted earlier |
| Counts and sums | Raw SQL counts deleted rows |
| Files | Keep them until the row is really deleted |
| Erasing a person | Soft delete is not erasing. Really delete, or clear the personal columns |

### 2.8 History, reference numbers, slugs

**Who changed what.** Three levels, take the lowest that answers the questions people ask:

1. `created_by`, `updated_by` on the row.
2. One `audit_logs` table for the CMS (`cms.md`, "The tables"): who, what, which fields, when. Written in the same transaction as the
   change.
3. A history table per subject, `booking_events (id, booking_id, status, note, created_by, created_at)`, when the steps themselves are shown
   or argued about. Rows are only ever added. The app's database user has no `UPDATE` or `DELETE` on it.

What was agreed at the time is **copied** into the booking: title, price, currency, terms version. Changing the tour later must not change
an old booking.

**Reference numbers for people**

- Default, when the number is all somebody needs to look something up: random and without look-alike letters. 8 characters out of 30 give
  656 billion. A unique index, and on `23505` draw again, three times at most.

  ```ts
  const ALPHABET = '23456789ABCDEFGHJKMNPQRSTVWXYZ'; // no 0 O, 1 I L, U
  export const newReference = () => Array.from({ length: 8 }, () => ALPHABET[randomInt(ALPHABET.length)]).join(''); // node:crypto
  ```

- In order (`BK-2027-000042`): a sequence. It never gives a number twice, but it leaves **gaps**, since a failed save does not give its
  number back. It also tells everybody how many bookings there are.
- In order without gaps, for invoices where the law asks for it: a counter row, in the transaction of the invoice. Invoices then wait for
  each other, which is the price:

  ```sql
  INSERT INTO invoice_counters (year, last) VALUES ($1, 1)
  ON CONFLICT (year) DO UPDATE SET last = invoice_counters.last + 1 RETURNING last;
  ```

- Never `SELECT max(number) + 1` or `count(*) + 1`: two requests get the same number.
- Fill with zeros in the code: `String(n).padStart(6, '0')`. SQL `lpad('1234567', 6, '0')` **cuts** to `123456`.

**Slugs**

- Lowercase, `a-z0-9-`, at most 80 characters, no hyphen at the ends. Build it from the title only when it is empty: normalise (NFKD),
  drop the accents, replace the rest. A title in another script gives nothing: ask for a slug by hand.
- Unique among live rows. When taken: on create add `-2`, `-3` for a slug made from the title, but answer 409 for one a person typed.
- A changed slug leaves a redirect behind (`seo.md`). Refuse words that are routes: `new`, `edit`, `admin`, `api`, `public`.

### 2.9 Trees, translations, links to many kinds of things

**Trees** (menus, categories): `parent_id uuid REFERENCES categories (id) ON DELETE RESTRICT` with an index, and
`CHECK (parent_id <> id)`. Up to a few hundred nodes, load all of them with one query and build the tree in the code with a `Map`. Never
one query per level. For one branch of a big tree:

```sql
WITH RECURSIVE tree AS (
  SELECT id, parent_id, name, 1 AS depth FROM categories WHERE id = $1
  UNION ALL
  SELECT c.id, c.parent_id, c.name, t.depth + 1 FROM categories c JOIN tree t ON c.parent_id = t.id
) CYCLE id SET is_cycle USING path
SELECT id, name, depth FROM tree WHERE NOT is_cycle ORDER BY depth, name, id;
```

Before a move, check that the new parent is not inside the branch, or the branch disappears from every screen. Set a maximum depth (3 for
a menu).

**Translations**: one table per type, `tour_translations (tour_id, locale, title, slug, …)`, primary key `(tour_id, locale)`, unique
`(locale, slug)`. Not `title_en, title_de` columns, and not `jsonb`, because titles are searched and slugs are unique. A list loads the
wanted language with one join on `(tour_id, locale)`.

**A row that belongs to one of several kinds** (SEO of a page or a tour, comments on a post or a photo):

| Way | When |
|---|---|
| One nullable foreign key per kind, and `CHECK (num_nonnulls(page_id, tour_id) = 1)` | Up to about 5 kinds. Default: the database keeps the links right |
| `entity_type` + `entity_id` without a foreign key, unique together | Many kinds, and a lost row does no harm (audit log). The delete in the service cleans up, and a monthly query looks for orphans |

**Many to many**: a join table with the primary key `(tour_id, region_id)` and a second index on `(region_id)`. It gets its own entity as
soon as the link has a value of its own, such as an order.

### 2.10 Growing tables, keeping and deleting

| Rows | What to do |
|---|---|
| Up to 100,000 | Nothing special. Foreign keys indexed, lists paged |
| 100,000 to some millions | An index for each list, cursor paging or a capped count, `EXPLAIN` on every list |
| Logs, events, mail, sessions at any size | Decide **on day one** how long rows stay, and delete them every night |
| Tens of millions, always deleted by date | Partition by month, so that deleting is `DROP TABLE` of one partition. Ask the owner first |

Write the time to keep into the table sheet. Usual values: sessions until they expire, request logs 30 days, sent emails 12 months,
contact messages 24 months, bookings and invoices as long as the law asks. Delete in small steps, so that nobody waits:

```sql
WITH old AS (
  SELECT id FROM email_messages WHERE created_at < now() - interval '12 months' ORDER BY created_at LIMIT 5000 FOR UPDATE SKIP LOCKED
)
DELETE FROM email_messages USING old WHERE email_messages.id = old.id; -- repeat until no row is deleted
```

**Seeds**

- A seed holds what the app needs to start: the first admin, fixed lookup rows, the empty page structure. It is safe to run twice
  (`INSERT … ON CONFLICT DO NOTHING`) and never overwrites what staff changed.
- No website content in migrations. The first admin's password comes from an env variable and must be changed at the first login.
- Demo data is a separate command that refuses to run when `NODE_ENV=production`. Never real people.
- Have one seed that makes **many** rows (10,000 tours, 50 images each). Slow lists show up on your machine and not at the launch.
- Production data is never copied to another machine unless names, emails, phones and notes are replaced first.

### 2.11 Several of the same thing, for some nights or hours

A hotel has four double rooms, a rental firm six small cars. The guest books the **kind**, and which one it will be is decided later. An
exclusion constraint (2.6) knows only one single room, and a counter (6.5) does not know which nights are full.

| Way | Use it when |
|---|---|
| **Lock the kind, count the fullest night, insert** | Default. The guest may get any of them |
| One row per real unit, with an exclusion constraint | The unit matters: a room with its own name, a car with its number plate |

**The first way.** `rooms` is the kind and has `quantity`. `bookings` has `room_id`, the dates of 2.6, `status` and `expires_at`.

```ts
// modules/bookings/rooms-taken.ts
import type { EntityManager } from 'typeorm';

/**
 * How many of this room are taken in the fullest night from the first day until the day before the last. `until` null: all nights to come.
 * Lock the room before, or two requests read the same number.
 */
export async function roomsTaken(m: EntityManager, roomId: string, from: string, until: string | null): Promise<number> {
  const [row] = await m.query<[{ taken: number }]>(
    `WITH stays AS (
       SELECT greatest(start_date, $2::date) AS first, end_date AS gone FROM bookings
       WHERE room_id = $1 AND end_date > $2::date AND ($3::date IS NULL OR start_date < $3::date)
         AND (status = 'confirmed' OR (status = 'pending' AND expires_at > now()))
     )
     -- It is fullest on a day when somebody arrives, so only those days are counted
     SELECT coalesce(max(taken), 0)::int AS taken FROM (
       SELECT (SELECT count(*) FROM stays s WHERE s.first <= d.first AND s.gone > d.first) AS taken
       FROM (SELECT DISTINCT first FROM stays) d
     ) nights`,
    [roomId, from, until],
  );
  return row.taken;
}
```

```ts
await this.db.transaction(async (m) => {
  // Everybody who books this kind waits here, so the number is still true when we save.
  const room = await m.findOne(Room, { where: { id: dto.roomId }, lock: { mode: 'pessimistic_write' } });
  if (!room?.isActive) throw new NotFoundException('Room not found');
  if ((await roomsTaken(m, room.id, dto.startDate, dto.endDate)) >= room.quantity)
    throw new ConflictException({ message: 'This room is no longer free on these dates', code: 'sold_out' });
  await m.insert(Booking, { ...values, expiresAt: new Date(Date.now() + HOLD_MS) });
});
```

- **Count the fullest night, not the overlapping bookings.** One guest stays until the 2nd, another comes on the 3rd: both overlap a stay
  from the 1st to the 4th, but they need only one room.
- **Run on PostgreSQL 19, without the line for `expires_at`:** three rooms with three bookings of different, partly overlapping ranges, then 20
  requests at once for the one that was left. One got it, 19 got a 409. The same 20 over HTTP: one 201, 19 times 409.
- No constraint stands behind this. **Every** way to take a room uses the same lock: the form, staff who book by phone, a changed date,
  an import. `READ COMMITTED` is right: the count runs after the lock and sees what the one before has saved.
- The same lock when staff lower `quantity` or delete the kind: not below `roomsTaken(m, id, today, null)`. Else 409 with the number.
- One kind is booked by one person at a time, for some milliseconds. Other kinds do not wait.
- Index: `(room_id, start_date)`. It serves the foreign key too.
- For hours use `timestamptz` and `starts_at`, `ends_at`. Time to clean or refuel is part of the stored end (2.6).

**Does a request without an answer hold the room?** Default: yes, with an end. `expires_at` is 48 hours for a request that staff answer,
15 minutes for a payment. Without a hold two people are promised the same room. Without an end strangers fill the calendar. A past hold
stops counting at once, through the query above, and a job sets it to `expired` (section 16.2). Confirming one that has ended goes through the lock
and the count again.

**What is free on these dates,** for all kinds in one query. $1 is the first day, $2 the day of leaving. **Not run yet:**

```sql
SELECT r.id, r.name, r.quantity - coalesce(max(n.taken), 0)::int AS free
FROM rooms r
LEFT JOIN LATERAL (
  SELECT count(b.id) AS taken
  FROM generate_series($1::date, $2::date - 1, interval '1 day') AS night
  LEFT JOIN bookings b ON b.room_id = r.id AND b.start_date <= night AND b.end_date > night
    AND (b.status = 'confirmed' OR (b.status = 'pending' AND b.expires_at > now()))
  GROUP BY night
) n ON true
WHERE r.is_active AND r.deleted_at IS NULL
GROUP BY r.id
ORDER BY r.display_order, r.id;
```

It is only for showing: between looking and booking somebody else may come, and the lock decides. Allow at most 30 nights, and count it in
the limit for "Search, availability" of `security.md`, "Rate limits".

**The second way: one row per real unit.** The database refuses a double booking by itself. **Not run yet:**

```sql
CREATE TABLE room_units (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  room_id uuid NOT NULL REFERENCES rooms (id) ON DELETE RESTRICT,
  name varchar(40) NOT NULL, -- '204'
  CONSTRAINT uq_room_units_name UNIQUE (room_id, name)
);
-- bookings.unit_id uuid NOT NULL REFERENCES room_units (id) ON DELETE RESTRICT, and btree_gist as in 2.6
ALTER TABLE bookings ADD CONSTRAINT ex_bookings_unit_dates
  EXCLUDE USING gist (unit_id WITH =, daterange(start_date, end_date, '[)') WITH &&)
  WHERE (status NOT IN ('cancelled', 'expired') AND deleted_at IS NULL);

-- A unit that is free for the whole stay. No row: sold out
SELECT u.id FROM room_units u
WHERE u.room_id = $1 AND NOT EXISTS (
  SELECT 1 FROM bookings b
  WHERE b.unit_id = u.id AND b.status NOT IN ('cancelled', 'expired') AND b.deleted_at IS NULL
    AND daterange(b.start_date, b.end_date, '[)') && daterange($2, $3, '[)'))
ORDER BY u.name LIMIT 1;
```

- Two people may find the same unit. The second gets `23P01`: look for another unit and try again, three times at most, then 409.
- **It can refuse although a room is free every night:** 204 is free until the 3rd and 205 from the 3rd on, but no single one for the whole stay.
  Staff then move somebody, which is why the first way is the default.
- A past hold still blocks here, because `now()` is not allowed in the constraint. Set it to `expired` just before the insert.

## 3. Indexes

### 3.1 Which ones

- **Every foreign key.** Postgres does not make one by itself. Without it, a delete of the parent reads the whole child table.
- **The columns each list filters and sorts by**, as one index per list, not one per column.
- **Every unique rule** already is an index. Do not add a second one on the same columns.
- Not on small tables (below about 1,000 rows), and not on `is_active` alone. Postgres reads the table anyway.
- Each index makes every write slower and takes space. On 1 million rows one normal index was 39 MB and a search index 142 MB.

**Order of the columns:** first those compared with `=`, then the sort columns in the direction of the list, then `id`.

```sql
-- WHERE author_id = $1 AND deleted_at IS NULL ORDER BY created_at DESC, id DESC LIMIT 20
CREATE INDEX idx_posts_author_created ON posts (author_id, created_at DESC, id DESC) WHERE deleted_at IS NULL;
```

Measured on 1 million rows: 75 ms without it, 0.1 ms with it. An index on `(a, b)` also serves a filter on `a` alone, but hardly one on
`b` alone (Postgres 18 can skip through it when `a` has few values).

| Kind | Example | Use it for |
|---|---|---|
| Partial | `… WHERE status = 'pending'` | A small part that is asked for all the time: open tasks, live rows. The query must contain the same condition |
| Covering | `… (author_id, created_at) INCLUDE (title)` | A very hot list that needs only few columns. Then the table itself is not read |
| On an expression | `… (lower(email))` | The query uses the same expression. `WHERE lower(email) = …` does not use an index on `email` |
| GIN with `pg_trgm` | `… USING gin (title gin_trgm_ops)` | `ILIKE '%word%'` (section 10.1) |
| GIN on `jsonb` or arrays | `… USING gin (tags)` | `@>` and `&&` |
| BRIN | `… USING brin (created_at)` | Huge tables that are only added to. Tiny, and reads ranges of dates |

These stop an index from being used: a function around the column (`WHERE date(created_at) = …`: use a range), `ILIKE '%x'` without a
trigram index, a type that differs, `OR` over two columns (each needs its index), a sort with `NULLS LAST` that the index does not have, a
sort in mixed directions.

### 3.2 Finding what is missing or unused

```sql
-- Foreign keys without an index
SELECT c.conrelid::regclass AS "table", c.conname AS foreign_key
FROM pg_constraint c
WHERE c.contype = 'f'
  AND NOT EXISTS (
    SELECT 1 FROM pg_index i
    WHERE i.indrelid = c.conrelid AND i.indpred IS NULL
      AND (i.indkey::int2[])[0:cardinality(c.conkey) - 1] @> c.conkey)
ORDER BY 1, 2;

-- Indexes nobody used since the statistics began. Look after a month of real use, on every server that reads
SELECT relname, indexrelname, idx_scan, pg_size_pretty(pg_relation_size(indexrelid)) AS size
FROM pg_stat_user_indexes JOIN pg_index USING (indexrelid)
WHERE idx_scan = 0 AND NOT indisunique
ORDER BY pg_relation_size(indexrelid) DESC;
```

### 3.3 Reading EXPLAIN

`EXPLAIN (ANALYZE, BUFFERS) SELECT …` **runs** the query. For a write, put it between `BEGIN` and `ROLLBACK`. Test with as many rows as
production has: on 50 rows Postgres reads the whole table, rightly, and the plan tells you nothing. Run `ANALYZE table` after loading test
data.

| You see | It means | Do |
|---|---|---|
| `Seq Scan` with `Rows Removed by Filter: 995000` | Reads everything, keeps little | An index on the filter |
| `Sort` above many rows, `Sort Method: external merge Disk` | Sorts the whole result, even on disk | An index that ends with the sort columns |
| `Index Scan` with a large `Rows Removed by Filter` | The index finds too much | Add the filter column to the index, before the sort |
| `actual rows` far from the estimated `rows` (10 times and more) | Old statistics, or columns that depend on each other | `ANALYZE table`, then `CREATE STATISTICS` |
| `Nested Loop` with `loops=10000` | The inner part runs that often | Index on the join column. Time shown is per loop: multiply |
| `Buffers: shared read=41000` | 41,000 pages of 8 kB came from disk, 320 MB | Fewer rows, or fewer columns |
| `Heap Fetches` high on an `Index Only Scan` | The table must be looked at anyway | `VACUUM table` |

Read it from the inside out, and compare the **buffers** before and after. They stay the same from run to run, and milliseconds do not.

## 4. Lists and paging

**No endpoint returns an unlimited list.** Not the public one, not the dropdown, not "it is only 20 rows today". Each of the lists below
has a maximum that the server enforces.

### 4.1 Which paging

| The list | Way | Request -> `meta` |
|---|---|---|
| CMS tables, search results, blog archive: up to about 100,000 rows | **Pages** (offset). Default | `?page=2&limit=20` -> `{ page, limit, total, totalPages }` |
| "Load more" and endless scrolling, logs, messages, an app that syncs, more than 100,000 rows | **Cursor** (keyset) | `?cursor=…&limit=20` -> `{ limit, nextCursor }`, with `nextCursor: null` at the end |
| Fixed small lists: menu, footer, FAQ on a page | No paging, `take: 200` in the query | none |
| Choices for a dropdown | Search as you type, `limit=20`, only `id` and the label. Under 100 choices: all, once | |
| Export of everything | Batches by cursor, streamed (section 4.6) | a file |

Why not always pages: `OFFSET 500000` reads and throws away 500,000 rows. Measured on 1 million rows, all with the right index:

| Query | Time | Pages of 8 kB read |
|---|---|---|
| `OFFSET 0 LIMIT 20` | 0.04 ms | 5 |
| `OFFSET 500000 LIMIT 20` | 104 ms | 23,301 |
| Cursor at the same place | 0.06 ms | 5 |
| `count(*)` of everything | 109 ms | 41,667 |

With pages, a row that is added while somebody reads moves the others: one shows twice on the next page, and after a delete one is never
seen. For a CMS table that is fine. For "load more" it is not: use a cursor there.

### 4.2 The query, once for the whole app

`common/pagination.ts`:

```ts
import { ApiProperty, ApiPropertyOptional } from '@nestjs/swagger';
import { Transform, Type } from 'class-transformer';
import { IsInt, IsOptional, IsString, Max, MaxLength, Min } from 'class-validator';
import { ObjectLiteral, SelectQueryBuilder } from 'typeorm';

/** Every list query extends this and adds its own named filters. */
export class PageQueryDto {
  @ApiPropertyOptional({ default: 1, minimum: 1, maximum: 10_000 })
  @IsOptional() @Type(() => Number) @IsInt() @Min(1) @Max(10_000)
  page: number = 1;

  @ApiPropertyOptional({ default: 20, minimum: 1, maximum: 100 })
  @IsOptional() @Type(() => Number) @IsInt() @Min(1) @Max(100)
  limit: number = 20;

  @ApiPropertyOptional({ maxLength: 100, example: 'everest' })
  @IsOptional() @IsString() @MaxLength(100)
  @Transform(({ value }: { value: unknown }) => (typeof value === 'string' ? value.trim() || undefined : value))
  search?: string;
}

export class PageMeta {
  @ApiProperty({ example: 1 }) page!: number;
  @ApiProperty({ example: 20 }) limit!: number;
  @ApiProperty({ example: 57 }) total!: number;
  @ApiProperty({ example: 3 }) totalPages!: number;
}

export const pageMeta = (page: number, limit: number, total: number): PageMeta => ({
  page, limit, total, totalPages: Math.ceil(total / limit),
});

/** What a client may sort by: the name in the URL -> the entity property. Nothing else reaches ORDER BY. */
export type SortMap = Record<string, string>;

/** For `@IsIn(sortValues(TOUR_SORT))`: every name, and the same name with a minus for descending. */
export const sortValues = (map: SortMap) => Object.keys(map).flatMap((name) => [name, `-${name}`]);

/** `nullable`: the names whose column may be empty, such as ['departure']. */
export function applySort<T extends ObjectLiteral>(qb: SelectQueryBuilder<T>, map: SortMap, sort: string, nullable: string[] = []) {
  const down = sort.startsWith('-');
  const name = down ? sort.slice(1) : sort;
  // hasOwn: `map['constructor']` is not undefined.
  if (!Object.hasOwn(map, name)) throw new Error(`Unknown sort: ${name}`); // the DTO refuses it first, with a 400
  const dir = down ? 'DESC' : 'ASC';
  // Empty values go last in both directions: Postgres shows them first when descending. Only for columns that can be empty,
  // because NULLS LAST keeps Postgres from using a plain (created_at DESC, id DESC) index.
  // The id goes the same way as the column, so that this index gives the whole order.
  return qb.addOrderBy(map[name]!, dir, nullable.includes(name) ? 'NULLS LAST' : undefined).addOrderBy(`${qb.alias}.id`, dir);
}

/** One page. Adds the id to the order, so that no row is shown twice or left out when the sort has equal values. */
export async function paginate<T extends ObjectLiteral & { id: string }>(
  qb: SelectQueryBuilder<T>,
  { page, limit }: Pick<PageQueryDto, 'page' | 'limit'>,
): Promise<{ rows: T[]; meta: PageMeta }> {
  const id = `${qb.alias}.id`;
  if (!(id in qb.expressionMap.orderBys)) qb.addOrderBy(id, 'ASC'); // applySort has done it already
  const [rows, total] = await qb
    .skip((page - 1) * limit)
    .take(limit)
    .getManyAndCount();
  return { rows, meta: pageMeta(page, limit, total) };
}
```

`common/like.ts`:

```ts
/** `50%` must find the text "50%", not every row. The backslash is the default escape character of Postgres. */
export const likeTerm = (term: string) => `%${term.replace(/[\\%_]/g, '\\$&')}%`;
```

A list with its own filters and sorts:

```ts
export const TOUR_SORT = { title: 'tour.title', price: 'tour.price', departure: 'tour.departureDate', createdAt: 'tour.createdAt' };

export class TourQueryDto extends PageQueryDto {
  @ApiPropertyOptional({ type: Boolean })
  @IsOptional() @TextToBoolean() @IsBoolean() // section 14.3. Never @Type(() => Boolean): it turns "false" into true
  isActive?: boolean;

  @ApiPropertyOptional({ enum: sortValues(TOUR_SORT), default: '-createdAt' })
  @IsOptional() @IsIn(sortValues(TOUR_SORT))
  sort: string = '-createdAt';
}
```

Rules behind it:

- `page` from 1, at most 10,000. Without a maximum, `page=1e18` overflows the offset and gives a 500. `limit` 20 when missing, 100 at
  most, and `limit=101` is a 400 and not a silent 100: a client that asks for 500 must see that it got less.
- `limit=0`, `limit=abc`, `page=1.5`, `search=a&search=b` (an array) and unknown names are a 400. Test them.
- An empty `search=` means no search. It is trimmed, at most 100 characters, and `%` and `_` lose their special meaning.
- **A page beyond the end** is 200 with `[]` and the real `total`. The screen then goes to the last page. This happens every time somebody
  deletes the last row of the last page.
- With no rows, `total` and `totalPages` are 0. The screen shows "Page 1 of 1" or no pager.
- Any change of filter, search, sort or limit goes back to page 1.
- **Every sort ends with a unique column.** With `ORDER BY price` and forty tours at the same price, Postgres may give them in another
  order each time, so tours show twice or never. `applySort` adds the id in the direction of the sort, and `paginate` adds it where there is
  no `applySort`.
- **The index has the same order as the query.** Measured on 5,000 bookings with the index `(created_at DESC, id DESC)`:
  `ORDER BY created_at DESC, id DESC` read 3 pages from the index. With `NULLS LAST` and `id ASC` Postgres read the whole table, 189 pages,
  and sorted it. A column that can be empty is named in `nullable`, and its index is made with `DESC NULLS LAST` too.
- **Sort columns come from a list in the code.** A column name cannot be a bound parameter, so free text there is SQL injection. Each
  entry in the list has an index, or the table is small.
- A table without clickable headers has no `sort` parameter. The order is fixed in the service.
- Filters: each is named and typed (`status`, `from`, `to`, `categoryId`). Several values: `status=pending,confirmed`, split with
  `@TextToList()` (section 14.3) and checked in the DTO, at most 20. No general `filter[field][op]` language.
- `from` and `to` are days in the time zone of the business (section 10.2), and `to` includes its day.
- A filter by a column of a child table uses `EXISTS`, not a join. A join gives a tour once per matching image, and the count is wrong:
  `qb.andWhere('EXISTS (SELECT 1 FROM tour_regions tr WHERE tr.tour_id = tour.id AND tr.region_id = :regionId)', { regionId })`.
- Number badges on tabs ("Pending 12, Confirmed 40") are one query: `SELECT status, count(*)::int … GROUP BY status`.
- Public lists filter `is_active` on the server and take no parameter that shows hidden rows.

### 4.3 What TypeORM does with it

| You write | It runs | So |
|---|---|---|
| `find({ skip, take })`, no relations | One query with `LIMIT` | Good |
| `take` with a joined to-many relation | **Two** queries: first `SELECT DISTINCT` for the ids of the page, then the rows for those ids | Right, always two, but the first one sorts all matching rows |
| `limit` with a joined to-many relation | One query, `LIMIT` on the **joined** rows | **Wrong.** With three images each, `limit(5)` gave two tours, the second with two images. Never `limit`/`offset` with such a join |
| `take` with `getRawMany()` and a join | `take` is ignored, everything comes | Use `limit` in raw queries, and no to-many join |
| `findAndCount`, `getManyAndCount` | A second query for the count, with the same joins and `COUNT(DISTINCT id)` | Join only what the filter needs. Load the rest after (section 5.3) |
| The same, when the page is not full | No count query: the total follows from the rows | A test with a full page counts one query more. Not a bug |
| `getCount()` with `groupBy` | Counts the rows, not the groups | Count over a subquery |
| `orderBy('lower(tour.title)')` with `take` and a join | Throws `alias was not found` | Sort by a property, or do not join |
| `orderBy` a column that is not in `select`, with `take` and a join | Throws `column distinctAlias.… does not exist` | Select it |

The best list query is therefore: **one table, only many-to-one joins, only the columns the list shows, then the children in a second
step.**

### 4.4 Cursor

The next page starts after the last row seen: `WHERE (created_at, id) < ($1, $2) ORDER BY created_at DESC, id DESC LIMIT 21`. One row more
than asked tells whether there is a next page.

`common/cursor.ts`, for any number of columns, mixed directions and empty values:

```ts
import { BadRequestException } from '@nestjs/common';
import { ObjectLiteral, SelectQueryBuilder } from 'typeorm';

type CursorValue = string | number | boolean | null;

/** One column of the order. The last one must be unique: the id. */
export interface KeysetColumn<T> {
  /** Property path in the query, such as `post.createdAt`. */
  path: string;
  dir: 'ASC' | 'DESC';
  /** Empty values are always put last. */
  nullable?: boolean;
  /** The value of a row, as it goes into the cursor. */
  read: (row: T) => Date | CursorValue;
}

export function encodeCursor(sort: string, values: (Date | CursorValue)[]): string {
  return Buffer.from(JSON.stringify([sort, ...values])).toString('base64url'); // a Date becomes ISO text
}

/** A cursor comes from outside: wrong shape, another sort or a wrong length is a 400, never a 500. */
export function decodeCursor(cursor: string, sort: string, length: number): CursorValue[] {
  try {
    const [from, ...values] = JSON.parse(Buffer.from(cursor, 'base64url').toString('utf8')) as unknown[];
    const plain = values.every((v) => v === null || ['string', 'number', 'boolean'].includes(typeof v));
    if (from === sort && values.length === length && plain) return values as CursorValue[];
  } catch {
    // Not base64 or not JSON: answered below.
  }
  throw new BadRequestException('The cursor is not valid. Load the list again from the start');
}

/** "Every row after these values", for any mix of directions and empty values. */
function rowsAfter<T>(columns: KeysetColumn<T>[], values: CursorValue[], params: ObjectLiteral, i = 0): string {
  const { path, dir, nullable } = columns[i]!;
  const value = values[i]!;
  const rest = i + 1 < columns.length ? rowsAfter(columns, values, params, i + 1) : 'FALSE';
  if (value === null) return `(${path} IS NULL AND ${rest})`; // empty ones are last, so only the next columns decide
  const name = `keyset${i}`;
  params[name] = value;
  const op = dir === 'ASC' ? '>' : '<';
  if (nullable) return `(${path} ${op} :${name} OR ${path} IS NULL OR (${path} = :${name} AND ${rest}))`;
  // The first half says nothing new. It lets Postgres start inside the index instead of reading up to the page.
  return `(${path} ${op}= :${name} AND (${path} ${op} :${name} OR ${rest}))`;
}

export async function keysetPage<T extends ObjectLiteral>(
  qb: SelectQueryBuilder<T>,
  columns: KeysetColumn<T>[],
  { cursor, limit, sort }: { cursor?: string; limit: number; sort: string },
): Promise<{ rows: T[]; meta: { limit: number; nextCursor: string | null } }> {
  for (const { path, dir, nullable } of columns) qb.addOrderBy(path, dir, nullable ? 'NULLS LAST' : undefined);
  if (cursor) {
    const params: ObjectLiteral = {};
    qb.andWhere(rowsAfter(columns, decodeCursor(cursor, sort, columns.length), params), params);
  }
  const rows = await qb.take(limit + 1).getMany(); // one more than asked: it tells whether there is a next page
  const more = rows.length > limit;
  if (more) rows.pop();
  const last = rows.at(-1);
  return {
    rows,
    meta: { limit, nextCursor: more && last ? encodeCursor(sort, columns.map((c) => c.read(last))) : null },
  };
}

/** Every row of a query, a batch at a time, without ever holding all of them. For exports, reports and nightly jobs. */
export async function* keysetAll<T extends ObjectLiteral>(
  build: () => SelectQueryBuilder<T>,
  columns: KeysetColumn<T>[],
  size = 1000,
): AsyncGenerator<T[]> {
  let cursor: string | undefined;
  do {
    const { rows, meta } = await keysetPage(build(), columns, { cursor, limit: size, sort: 'all' });
    if (rows.length) yield rows;
    cursor = meta.nextCursor ?? undefined;
  } while (cursor);
}
```

```ts
const NEWEST_FIRST: KeysetColumn<Post>[] = [
  { path: 'post.createdAt', dir: 'DESC', read: (post) => post.createdAt },
  { path: 'post.id', dir: 'DESC', read: (post) => post.id },
];
const { rows, meta } = await keysetPage(qb, NEWEST_FIRST, { cursor: query.cursor, limit: query.limit, sort: 'newest' });
```

- The order columns are the ones of an index, in the same order and direction: `(created_at DESC, id DESC)`.
- Write `created_at <= $1 AND (created_at < $1 OR …)`, as the helper does. With the `OR` alone Postgres reads from the start of the index:
  100 ms instead of 0.02 ms on the same data.
- `timestamptz(3)`, not the default six digits. JavaScript drops the microseconds, and then rows are skipped or repeated at each page
  border.
- The cursor is base64url of the sort name and the last values. It is **not secret and not trusted**: the values are bound parameters, a
  broken one is a 400, and the filter for "your own rows" is applied on every page as well.
- It belongs to one sort and one set of filters. When they change, start without a cursor.
- `limit` 1 to 100, `cursor` at most 500 characters. No total and no "page 7": show "Load more", not numbers.
- Going back: keep the pages already loaded in the browser. An address that can be shared or refreshed deep inside a list is a reason for
  pages.
- For the public site, endless scrolling hides the footer and gives search engines nothing to follow. Use "Load more" with real page
  addresses (`seo.md`).
- New rows on top while somebody scrolls: do not push them in. Show "3 new", which loads from the start.

### 4.5 When the count gets slow

Below about 100,000 matching rows: count. Above that, in this order:

1. No count at all: a cursor list, or only "next" and "previous".
2. A count with a ceiling. 2 ms instead of 109 ms, and the screen shows "10,000+":
   `SELECT count(*)::int FROM (SELECT 1 FROM posts WHERE status = $1 AND deleted_at IS NULL LIMIT 10001) AS some`.
3. The estimate, only for the whole table without filters: `SELECT reltuples::bigint FROM pg_class WHERE oid = 'posts'::regclass`.
4. Keep the total of the first page in the browser, and ask for it again only when a filter changes.

### 4.6 Exports

- The export uses the same filters as the screen, and the button says how many rows it will hold.
- It reads in batches by cursor and streams the answer, so 200,000 rows need no more memory than 1,000. Never `find()` without `take`.

```ts
import { Readable } from 'node:stream';
import { StreamableFile } from '@nestjs/common';
import { Repository } from 'typeorm';
import { KeysetColumn, keysetAll } from '../common/cursor';
import { Tour } from '../entities';

const NEWEST_FIRST: KeysetColumn<Tour>[] = [
  { path: 'tour.createdAt', dir: 'DESC', read: (tour) => tour.createdAt },
  { path: 'tour.id', dir: 'DESC', read: (tour) => tour.id },
];

/** Spreadsheets run a text that starts with = + - @ as a formula, also full-width and after hidden characters. Such a text gets an
 *  apostrophe in front. Real numbers stay numbers. */
const FORMULA = /^[\s\u0000-\u001f\u200b\ufeff]*[=+\-@\uff1d\uff0b\uff0d\uff20]/;
export const cell = (value: unknown) => {
  if (typeof value === 'number' || typeof value === 'bigint') return String(value);
  const text = value instanceof Date ? value.toISOString() : String(value ?? '');
  return `"${(FORMULA.test(text) ? `'${text}` : text).replaceAll('"', '""')}"`;
};
const line = (values: unknown[]) => values.map(cell).join(',') + '\r\n';

async function* csv(tours: Repository<Tour>) {
  yield '\uFEFF' + line(['Title', 'Price', 'Created']); // the first character tells Excel that it is UTF-8
  const build = () => tours.createQueryBuilder('tour').select(['tour.id', 'tour.title', 'tour.price', 'tour.createdAt']);
  for await (const rows of keysetAll(build, NEWEST_FIRST))
    yield rows.map((tour) => line([tour.title, tour.price, tour.createdAt])).join('');
}

export const exportTours = (tours: Repository<Tour>) =>
  new StreamableFile(Readable.from(csv(tours)), {
    type: 'text/csv; charset=utf-8',
    disposition: 'attachment; filename="tours.csv"',
  });
```

- An error after the first byte cannot become a 500 any more: the download breaks off. So do everything that can fail (rights, filters)
  before.
- Times and dates in the time zone of the business, with the zone in the column title. Amounts and currency in two columns.
- Over about 50,000 rows, or 10 seconds: a background job that writes a private file and gives a link that ends after 24 hours.
- Only staff who may see the data. An export of personal data is written to the audit log, and the endpoint has a rate limit.

### 4.7 Actions on many rows

- **Chosen rows:** `POST /bookings/bulk-cancel` with `{ ids: [...] }`, 1 to 500, all checked as UUIDs. One statement:
  `UPDATE … WHERE id = ANY($1::uuid[]) AND status = 'pending' AND deleted_at IS NULL RETURNING id`. Never one request per row, and never
  one query per row.
- **"Select all 1,240 results":** the browser has only the ids of one page. Send the filters instead, the ids that were unticked, and the
  number that was shown: `{ filter: {...}, except: [...], expected: 1240 }`. The server builds the same `WHERE` as the list. When the
  number differs, 409 "The list has changed".
- Rights are checked for all rows in the `WHERE`, not only for the first.
- All or nothing by default, in one transaction. When single rows may fail: 200 with `{ data: { done: 48, failed: [{ id, message }] } }`.
- A selection lives until the filter changes. Say "20 on this page" or "all 1,240", never just "all".
- Over 1,000 rows, or work outside the database for each row (an email): a job.
- **Changing the order** by dragging: send all ids of that list, once, on drop. One statement (section 5.4). Refuse it while a filter or
  search is on.

## 5. No queries in a loop (N+1)

One query for the list, then one for each row: 50 rows make 51 queries, 100 rows 101. On your machine each takes 0.3 ms and nobody
notices. With the database 2 ms away and 100 rows, one screen waits 200 ms for nothing and takes a connection from ten others.

**The rule: one request makes a fixed number of queries, whatever the number of rows. A list needs 2 to 6. More than 15 needs a reason in
a comment.**

### 5.1 Where it hides

| Hiding place | Looks like |
|---|---|
| `await` in a loop | `for (const tour of tours) tour.images = await this.images.findBy(…)` |
| `Promise.all` over rows | `Promise.all(tours.map((t) => this.reviews.countBy(…)))`. Not better: 50 queries at once empty the pool for everybody |
| A service called per row | `rows.map((row) => this.toDto(row))` where `toDto` is async and asks for the cover image |
| The usual small lookups | Per row: a count, the cover picture, the SEO record, the author's name, "is it a favourite", the last message |
| Lazy relations (`Promise<…>` properties) | Each `await booking.customer` is a query. Do not use lazy relations at all |
| Getters, `@AfterLoad`, subscribers, `@Transform` in a DTO | A query that no service shows. None of them may touch the database |
| `eager: true` | Always loaded by `find*`, wanted or not, also inside other relations. The query builder ignores it, so the same entity has different content. Do not use it |
| Validators | A custom `@IsUniqueSlug()` or "does this id exist" for each item of an array |
| Guards and interceptors | The user, the roles and the settings loaded again by each. Load once, put it on the request |
| **The browser** | A table where each row asks for its details, or a site page that calls one endpoint per card. The list endpoint must give what the list shows |
| Writes | `for (const item of items) await repo.save(item)`: at least three trips per item outside a transaction |
| Seeds, imports, jobs, migrations | The same loop with 10,000 rows |

Find them: turn on the ESLint rule `no-await-in-loop`, search for `\.map\(async` and `for .* of`, and read the query log of each page
once. A loop over a **fixed** list (three upload fields, five tables of a dashboard) is fine: it does not grow.

### 5.2 Which fix

| You need | Do |
|---|---|
| One thing per row (author, category) | `leftJoinAndSelect` in the same query, with only its needed columns |
| A list per row (images, regions) | A second query with `IN (:...ids)`, then `groupBy` in the code |
| Two or more lists per row | One query for each. **Never join two lists**: 30 tours with 3 images and 4 reviews gave 360 rows. With 20 and 50 it is 1,000 rows per tour, each with the long text of the tour |
| The same, for one record with `find` | `relations: { images: true, reviews: true }, relationLoadStrategy: 'query'`: a fixed two queries per relation instead of a join. The default is `join` |
| A number per row (reviews, average) | One query with `GROUP BY tour_id` for the ids of the page |
| Whether something exists per row | One query for the ids that have it, then a `Set` |
| The newest 3 per row | `LATERAL` (below) |
| Many ids from the client | One `SELECT id … WHERE id = ANY($1)`, then compare the numbers |
| Something from an outside API per row | One call for all, if it has one. Else a cache, or at most 5 at a time. Never while the visitor waits |

The newest three per author, 0.2 ms for 20 authors. `row_number()` over the same table took 207 ms:

```sql
SELECT a.id AS "authorId", p.id, p.title
FROM authors a
CROSS JOIN LATERAL (
  SELECT id, title FROM posts
  WHERE author_id = a.id AND deleted_at IS NULL
  ORDER BY created_at DESC, id DESC LIMIT 3
) p
WHERE a.id = ANY($1::uuid[]);
```

### 5.3 The list, complete

`common/group.ts`:

```ts
/** Rows by a key, for joining in memory. One pass, instead of a `filter` for every parent. */
export function groupBy<T, K>(rows: readonly T[], key: (row: T) => K): Map<K, T[]> {
  const groups = new Map<K, T[]>();
  for (const row of rows) {
    const group = groups.get(key(row));
    if (group) group.push(row);
    else groups.set(key(row), [row]);
  }
  return groups;
}
```

```ts
async list(query: TourQueryDto) {
  const qb = this.tours
    .createQueryBuilder('tour')
    .select(['tour.id', 'tour.title', 'tour.slug', 'tour.price', 'tour.departureDate', 'tour.isActive', 'tour.createdAt']);
  if (query.isActive !== undefined) qb.andWhere('tour.isActive = :isActive', { isActive: query.isActive });
  if (query.search)
    qb.andWhere('(tour.title ILIKE :term OR tour.slug ILIKE :term)', { term: likeTerm(query.search) });
  applySort(qb, TOUR_SORT, query.sort, ['departure']); // the only one of these columns that may be empty
  const { rows, meta } = await paginate(qb, query);

  // Two more queries for the whole page, however many rows it has. With no rows, none.
  const ids = rows.map((tour) => tour.id);
  const [images, ratings] = ids.length
    ? await Promise.all([
        this.images.find({ where: { tourId: In(ids) }, order: { displayOrder: 'ASC', id: 'ASC' } }),
        this.reviews
          .createQueryBuilder('r')
          .select('r.tourId', 'tourId')
          .addSelect('count(*)::int', 'count')
          .addSelect('round(avg(r.rating), 1)::float', 'average')
          .where('r.tourId IN (:...ids)', { ids })
          .groupBy('r.tourId')
          .getRawMany<{ tourId: string; count: number; average: number }>(),
      ])
    : [[], []];
  const imagesOf = groupBy(images, (image) => image.tourId);
  const ratingOf = new Map(ratings.map((r) => [r.tourId, r]));
  return {
    data: rows.map((tour) => ({
      id: tour.id,
      title: tour.title,
      slug: tour.slug,
      price: tour.price,
      cover: imagesOf.get(tour.id)?.[0]?.url ?? null,
      reviewCount: ratingOf.get(tour.id)?.count ?? 0,
      rating: ratingOf.get(tour.id)?.average ?? null,
    })),
    meta,
  };
}
```

- Four queries at most: rows, count, images, ratings. The same for one tour and for a hundred.
- **Join in memory with a `Map`,** never with `find` or `filter` inside `map`: 100 rows times 5,000 images is 500,000 steps for each
  request.
- With no rows, skip the second step. `IN ()` with an empty `...ids` is an SQL error in the query builder. `In([])` in `find` is safe: it
  matches nothing.
- **Select only what is used.** No long text, no `jsonb`, no password hash in a list. On lists it saves more than any index. A selected
  entity has the other fields as `undefined`: never `save()` such a partial row, and turn it into a DTO at once.
- `Promise.all` is right for a **fixed** number of independent reads. Inside a transaction it brings nothing: one connection runs one
  query after another.

### 5.4 Writing many rows

| Wrong | Right |
|---|---|
| `save` in a loop | `repo.insert(rows)`: one statement. `save(rows)` inserts together too, but **updates row by row** |
| Different values for many rows | `UPDATE … FROM unnest(…)`, one statement |
| Create or change | `INSERT … ON CONFLICT DO UPDATE` |

```ts
// New order after dragging. The position in the array is the order
await manager.query(
  `UPDATE tours AS t SET display_order = v.position - 1, updated_at = now()
   FROM unnest($1::uuid[]) WITH ORDINALITY AS v(id, position)
   WHERE t.id = v.id AND t.deleted_at IS NULL`,
  [ids],
);

// Another price for each row
await manager.query(
  `UPDATE tours AS t SET price = v.price, updated_at = now()
   FROM unnest($1::uuid[], $2::numeric[]) AS v(id, price) WHERE t.id = v.id`,
  [ids, prices],
);

// An import that can run again. The first WHERE names the partial unique index, the last one leaves unchanged rows alone
await manager.query(
  `INSERT INTO tours (slug, title, price)
   SELECT * FROM unnest($1::text[], $2::text[], $3::numeric[])
   ON CONFLICT (slug) WHERE deleted_at IS NULL
   DO UPDATE SET title = EXCLUDED.title, price = EXCLUDED.price, updated_at = now()
   WHERE (tours.title, tours.price) IS DISTINCT FROM (EXCLUDED.title, EXCLUDED.price)`,
  [slugs, titles, prices],
);
```

- One statement takes at most 65,535 parameters. 25,000 rows with 3 columns failed with a message that says nothing useful:
  `bind message has 9464 parameter formats but 0 parameters`. Send at most 1,000 rows at a time, or `unnest`, where each column is one
  parameter.
- The same slug twice in one import: `ON CONFLICT DO UPDATE command cannot affect row a second time`. Remove doubles in the code first.
- In TypeORM, `upsert` on a partial unique index needs `{ conflictPaths: ['slug'], indexPredicate: 'deleted_at IS NULL' }`.

### 5.5 The test that catches it

`common/query-counter.ts`:

```ts
import { AsyncLocalStorage } from 'node:async_hooks';
import { CallHandler, ExecutionContext, Injectable, NestInterceptor } from '@nestjs/common';
import type { NextFunction, Request, Response } from 'express';
import type { Logger } from 'typeorm';
import { tap } from 'rxjs';

const request = new AsyncLocalStorage<{ queries: string[] }>();

/** Counts the SQL of each request. For development and tests: `logger: new QueryCounter(), logging: true`. */
export class QueryCounter implements Logger {
  logQuery(query: string) {
    request.getStore()?.queries.push(query);
  }
  logQueryError(error: string | Error, query: string) {
    console.error(query, error);
  }
  logQuerySlow(time: number, query: string) {
    console.warn(`${time} ms: ${query}`);
  }
  logSchemaBuild() {}
  logMigration() {}
  log() {}
}

/** app.use(countQueries), before the routes. */
export const countQueries = (_req: Request, _res: Response, next: NextFunction) =>
  request.run({ queries: [] }, next);

/** app.useGlobalInterceptors(new QueryCountHeader()). Never in production: it tells strangers how the API works. */
@Injectable()
export class QueryCountHeader implements NestInterceptor {
  intercept(context: ExecutionContext, next: CallHandler) {
    return next.handle().pipe(
      tap(() => {
        const queries = request.getStore()?.queries ?? [];
        context.switchToHttp().getResponse<Response>().setHeader('X-Query-Count', queries.length);
        if (queries.length > 15) console.warn(`${queries.length} queries in one request`, queries);
      }),
    );
  }
}
```

In the test app: `TypeOrmModule.forRoot({ …, logger: new QueryCounter(), logging: true })`, `app.use(countQueries)` and
`app.useGlobalInterceptors(new QueryCountHeader())`. Then for **every** list endpoint:

```ts
it('makes the same number of queries for 1 row and for 50', async () => {
  const count = async () => {
    const res = await request(app.getHttpServer()).get('/api/v1/tours?limit=100').set('Cookie', staffCookie).expect(200);
    return { rows: res.body.data.length, queries: Number(res.headers['x-query-count']) };
  };
  await addTours(1); // each with 2 images and a review: rows without children hide the problem
  const one = await count();
  await addTours(49);
  const fifty = await count();
  expect([one.rows, fifty.rows]).toEqual([1, 50]);
  expect(fifty.queries).toBe(one.queries);
});
```

- The rows need children, or there is nothing to load in a loop.
- `limit` must be larger than 50. On a full page TypeORM adds the count query, and the numbers differ by one.
- Tried on a list with a count per row: 2 queries for one row, 51 for fifty. The list of section 5.3: 3 and 3.
- The same test with 1 and 50 **items inside one record** finds loops on the detail and save endpoints.

## 6. Writing: transactions, locks, races

### 6.1 Transactions

- Several writes that belong together go in one transaction. If the second fails, the first is undone.
- **Everything inside uses the `manager` that was handed in.** `this.tours.save()` inside the callback runs on **another connection**,
  outside the transaction: it stays when the rest is undone, and it does not see the new rows. With a small pool it also locks up the app:
  every transaction holds one connection and waits for a second. Two of them on a pool of two ended in
  `timeout exceeded when trying to connect`.
- A service method that is used inside and outside takes it as an argument: `create(dto, manager: EntityManager = this.tours.manager)`.
- **No outside call inside:** no HTTP, no email, no file upload, no image work, no password hashing. The rows stay locked and the
  connection is taken while a stranger's server thinks. Do that before, or write a row into an outbox table inside, and let a job send it
  after the commit.
- Clear caches and tell the website **after** the commit. Inside, others still read the old rows, and a rollback leaves a lie.
- Short: read, check, write, done. Under 100 ms.
- An error inside aborts everything: after it, each query says `current transaction is aborted`. To go on after a part that may fail, put
  that part in `manager.transaction(…)` again. That makes a savepoint.
- Catch errors **around** the transaction, not in it. A `catch` inside that returns normally commits half the work.

### 6.2 Isolation, and trying again

| Level | What it does | Use |
|---|---|---|
| `READ COMMITTED` | Each statement sees what was committed before it began | Default. Together with one-statement updates or a lock it is enough for nearly everything |
| `REPEATABLE READ` | One picture for the whole transaction. A change by somebody else to a row you update: error `40001` | A report of several queries that must agree |
| `SERIALIZABLE` | As if one ran after the other. Breaks off with `40001` when it cannot | Rules over several rows that no constraint can hold ("at least one doctor on duty") |

A deadlock (`40P01`) can happen at every level. Both errors mean: everything was undone, the same work may be done again.

```ts
import { setTimeout as sleep } from 'node:timers/promises';
import { DataSource, EntityManager, QueryFailedError } from 'typeorm';

export const pgCode = (error: unknown) =>
  error instanceof QueryFailedError ? (error.driverError as { code?: string }).code : undefined;

/** Serialization failure and deadlock: Postgres undid everything, and the same work can be done again. */
const RETRY = new Set(['40001', '40P01']);

export async function inTransaction<T>(
  dataSource: DataSource,
  work: (manager: EntityManager) => Promise<T>,
  isolation: 'READ COMMITTED' | 'REPEATABLE READ' | 'SERIALIZABLE' = 'READ COMMITTED',
): Promise<T> {
  for (let attempt = 1; ; attempt++) {
    try {
      return await dataSource.transaction(isolation, work);
    } catch (error) {
      if (attempt === 4 || !RETRY.has(pgCode(error) ?? '')) throw error;
      await sleep(2 ** attempt * 10 + Math.random() * 50);
    }
  }
}
```

The work runs more than once, so it must not do anything outside the database. Try again only these two codes. A `23505` comes back every
time.

### 6.3 Locks

| Lock | Use |
|---|---|
| None, one statement | `UPDATE … SET seats = seats - 1 WHERE … AND seats >= 1`. First choice |
| `FOR UPDATE` (`lock: { mode: 'pessimistic_write' }`) | Read a row, decide in the code, write it |
| `FOR SHARE` (`'pessimistic_read'`) | "The parent must still exist while I add a child" |
| `FOR UPDATE SKIP LOCKED` (`onLocked: 'skip_locked'`) | Several workers take jobs from one table |
| `FOR UPDATE NOWAIT` (`onLocked: 'nowait'`) | Rather say "somebody is editing this" than wait |
| `pg_advisory_xact_lock(hashtextextended($1, 0))` | There is no row to lock yet: the next `display_order` in a list, "one registration per company at a time", one migration at a time |

- Locks only work inside a transaction, and end with it. TypeORM refuses them outside.
- **With `relations`, a lock fails:** `FOR UPDATE cannot be applied to the nullable side of an outer join`. Lock the row alone, then load
  the rest.
- **Always lock in the same order**, or two requests wait for each other: parent before child, several rows by id.
- Keep `lock_timeout` (5 s) above `deadlock_timeout` (1 s), or a deadlock ends as a lock timeout and is not tried again.
- A soft delete does not lock out new children. Tested: a picture added while its tour was being deleted stayed as an orphan. With this in
  front, it did not:

```ts
await dataSource.transaction(async (manager) => {
  const tour = await manager.findOne(Tour, { where: { id: tourId }, select: { id: true }, lock: { mode: 'pessimistic_read' } });
  if (!tour) throw new NotFoundException('Tour not found');
  await manager.insert(TourImage, { tourId, url });
});
```

Workers that never take the same job:

```sql
SELECT id, type, payload FROM outbox
WHERE status = 'queued' AND run_at <= now()
ORDER BY run_at, id LIMIT 10 FOR UPDATE SKIP LOCKED;
```

The complete worker, with retries and what happens when it dies, is in section 19.2.

### 6.4 Two people edit the same record

The form sends back the `updatedAt` it opened. The update names it:

```ts
const { affected } = await this.tours.update({ id, updatedAt: new Date(dto.updatedAt) }, changes);
if (!affected) throw new ConflictException('Somebody else has changed this meanwhile'); // or 404 when the row is gone
```

- It needs `timestamptz(3)`. With the default precision it **never** matches (tested), and every save is a 409.
- `@VersionColumn` alone protects nothing. Two stale copies saved with `save()` both went through, and the second won. The version has to
  be in the `WHERE`.
- A record with children: the parent's `updated_at` changes also when only a child did, or the next person does not notice.

### 6.5 Counters, seats, stock

Reading, adding in the code and writing back loses changes. Three parallel "+1" gave +1.

```sql
UPDATE departures SET booked = booked + $2, updated_at = now()
WHERE id = $1 AND deleted_at IS NULL AND is_active AND booked + $2 <= seats
RETURNING seats - booked AS left;
```

- No row back: full, or gone. Read once more to say which. 20 requests for the last seat: exactly one got it.
- In the same transaction as the booking. A cancelled booking gives its seats back in the same transaction as its status change, **once**:
  only the request that really changed the status does it (`moveBooking`, section 16.2).
- `CHECK (booked BETWEEN 0 AND seats)` on the table as a second net.
- The number is never set from a form. Staff change `seats`, not `booked`.
- **Switches** too: `SET is_active = NOT is_active` in one statement. Read, flip, save lost flips in 4 of 5 parallel tests. Better still,
  the client sends the wanted value, so that sending twice does no harm.
- The next `display_order`: `max + 1` under an advisory lock, or ten new rows get the same number.
- View counters: not one `UPDATE` per page view on the content row. Collect and write once a minute, or leave it to analytics.

### 6.6 The same request twice

A double click, a phone that tries again, a payment service that sends its message three times. The client makes a UUID when the **form
opens** and sends the same one with each try (`Idempotency-Key`). A unique column keeps it:

```sql
INSERT INTO bookings (request_id, tour_id, total_amount) VALUES ($1, $2, $3)
ON CONFLICT (request_id) DO NOTHING RETURNING id;
-- no row back: it exists. SELECT id FROM bookings WHERE request_id = $1, and answer the same as the first time
```

- `DO NOTHING` returns nothing when the row was there. That is why the second query is needed.
- Do seats, emails and payment only when the row was new. Ten parallel requests made one order.
- The same key with other content: 422, not the old answer. Keep a hash of the body when that matters (payments).
- Payments, or several endpoints that need it: the shared key table of section 16.1.
- Messages from a payment service: its event id is a unique column in `payment_events`. Insert first, work after, in one transaction.
- Where no key can be sent: refuse the same email and tour within 10 minutes, under an advisory lock on both values.

### 6.7 Database errors become answers

Save, and let the constraint decide. Looking first ("does this slug exist?") is only for a friendly message while typing. Two requests can
pass it.

`common/database-answer.ts`:

```ts
import { QueryFailedError } from 'typeorm';

/** What the client gets when a write reaches the database and breaks a rule there. */
const RULES: Record<string, [status: number, message: string]> = {
  '23505': [409, 'A record with these values already exists'],
  '23P01': [409, 'This overlaps with an existing record'],
  '23001': [409, 'Other records still use this one'], // RESTRICT, since Postgres 18
  '23514': [400, 'A value breaks a rule of this record'],
  '23502': [400, 'A required value is missing'],
  '22P02': [400, 'A value has the wrong format'], // a text that is no uuid, number or enum value
  '22001': [400, 'A text is too long'],
  '22003': [400, 'A number is out of range'],
  '22007': [400, 'A date is not valid'],
  '22008': [400, 'A date is not valid'],
  '22021': [400, 'A text has characters that cannot be stored'], // NUL in text
  '22P05': [400, 'A text has characters that cannot be stored'], // NUL in jsonb
};

const BUSY = new Set([
  '40001', '40P01', // still in conflict after the retries
  '55P03', '57014', '25P03', // lock_timeout, statement_timeout, idle in transaction
  '53300', '57P01', '57P02', '57P03', // too many connections, shutting down, starting
]);

/** Null: not a database rule, so it is a 500. The constraint name picks a better message: CONSTRAINTS in the filter. */
export function databaseAnswer(error: unknown): { status: number; message: string; constraint?: string } | null {
  const pg = (error instanceof QueryFailedError ? error.driverError : error) as
    { code?: string; constraint?: string; detail?: string; message?: string } | undefined;
  const code = pg?.code ?? '';
  // The same code for two things: the parent does not exist, or the parent still has children.
  if (code === '23503')
    return pg?.detail?.includes('still referenced')
      ? { status: 409, message: 'Other records still use this one', constraint: pg.constraint }
      : { status: 400, message: 'A linked record does not exist', constraint: pg?.constraint };
  const rule = Object.hasOwn(RULES, code) ? RULES[code] : undefined;
  if (rule) return { status: rule[0], message: rule[1], constraint: pg?.constraint };
  const lost = /^(08|ECONN|ETIMEDOUT|ENOTFOUND|EPIPE)/.test(code);
  if (lost || BUSY.has(code) || /timeout exceeded when trying to connect|Connection terminated|Query read timeout/.test(pg?.message ?? ''))
    return { status: 503, message: 'The service is busy. Try again in a moment' };
  return null;
}
```

- The global exception filter (section 13.3) asks this function. The answer has the shape of every other error. `detail` and the SQL go to the log only:
  `detail` holds the values, such as an email address.
- `CONSTRAINTS` in the filter turns the constraint name into the exact field and text: `uq_tours_slug_live` ->
  `{ field: 'slug', message: 'This address is already in use' }`.
- **Postgres 18 reports `RESTRICT` as `23001`**, older versions as `23503`. Handle both.
- A `503` gets `Retry-After: 5`.
- A 400 from the database means a DTO rule is missing. Add it: `22P02` for an id is a missing `ParseUUIDPipe`.

## 7. Connections, slow queries, cache

### 7.1 Limits, set once

Every wait has an end. Without these, one locked table held all ten connections, and the health check and unrelated pages hung for a
minute.

```ts
TypeOrmModule.forRootAsync({
  inject: [ConfigService],
  useFactory: (config: ConfigService<Env, true>) => ({ // section 23.2
    type: 'postgres' as const,
    url: config.get('DATABASE_URL', { infer: true }),
    autoLoadEntities: true,
    synchronize: false, // always, also locally
    uuidExtension: 'pgcrypto' as const, // gen_random_uuid()
    invalidWhereValuesBehavior: { null: 'throw' as const, undefined: 'throw' as const }, // the default in 1.x, not in 0.3 (section 9)
    poolSize: config.get('DB_POOL_MAX', { infer: true }), // 10
    maxQueryExecutionTime: 300, // logs slower ones as a warning, with the SQL
    extra: {
      connectionTimeoutMillis: 5_000, // connecting, and waiting for a free connection
      idleTimeoutMillis: 30_000,
      statement_timeout: 15_000, // one statement
      lock_timeout: 5_000, // waiting for somebody's lock
      idle_in_transaction_session_timeout: 30_000, // a transaction that was forgotten
      query_timeout: 20_000, // for a server that no longer answers
    },
  }),
});
```

- Migrations, exports and reports that need longer use their own connection, or `SET LOCAL statement_timeout = '5min'` in their
  transaction.
- The health check asks `SELECT 1` with a limit of 2 seconds, and answers 503 without it.
- On shutdown: stop taking requests, let the running ones finish, close the pool (`enableShutdownHooks`, 23.4).

**How many connections.** Postgres allows 100 (`max_connections`), 3 of them only for the superuser. Count:
`servers x processes per server x poolSize + jobs + migration + you with psql` stays below 80. During a deploy the old and the new version
run together: twice. A pool of 10 is enough for hundreds of requests per second when a query takes 5 ms. When requests wait for a
connection, look for slow queries and long transactions first. A bigger pool on a small server makes everything slower.

**With PgBouncer or a hosted pooler in transaction mode** these do not work: `SET` for the session, session advisory locks, `LISTEN`, SQL
`PREPARE`. Use `SET LOCAL` and `pg_advisory_xact_lock`. Set the timeouts on the role: `ALTER ROLE app_user SET statement_timeout = '15s'`.
Migrations use the direct address. Named prepared statements need `max_prepared_statements` above 0.

**Two database users.** The app's user may only read and write rows. Tested: it cannot drop, alter or truncate. Migrations run as the
owner of the tables.

```sql
CREATE ROLE app_user LOGIN PASSWORD '…';
GRANT USAGE ON SCHEMA public TO app_user;
GRANT SELECT, INSERT, UPDATE, DELETE ON ALL TABLES IN SCHEMA public TO app_user;
GRANT USAGE, SELECT ON ALL SEQUENCES IN SCHEMA public TO app_user;
-- also for tables that later migrations make. Run it as the owner
ALTER DEFAULT PRIVILEGES IN SCHEMA public GRANT SELECT, INSERT, UPDATE, DELETE ON TABLES TO app_user;
ALTER DEFAULT PRIVILEGES IN SCHEMA public GRANT USAGE, SELECT ON SEQUENCES TO app_user;
```

When the API runs its own migrations at the start on a small project, one user is accepted, but never the superuser. The database port is
closed to the internet.

### 7.2 Budgets, and finding what is slow

| What | Budget |
|---|---|
| One query on a list or detail page | 50 ms at production size. Over 300 ms is a bug |
| A list endpoint, 95 of 100 requests | 300 ms |
| Queries per request | 2 to 6, at most 15 |
| Rows sent to the client | 100 |
| A transaction | 100 ms |

- Turn on `pg_stat_statements` in production from the first day: `shared_preload_libraries = 'pg_stat_statements'` (needs a restart), then
  `CREATE EXTENSION pg_stat_statements`. Also `log_min_duration_statement = 500` and `log_lock_waits = on`.
- Once a month look at the first ten, and after each launch of something new. Sort by **total** time, not by the slowest. A query of 3 ms
  that runs 2 million times a day is the problem, and a huge `calls` is an N+1:

```sql
SELECT round(total_exec_time) AS total_ms, calls, round(mean_exec_time::numeric, 1) AS mean_ms, rows, left(query, 200) AS query
FROM pg_stat_statements
WHERE dbid = (SELECT oid FROM pg_database WHERE datname = current_database())
ORDER BY total_exec_time DESC LIMIT 20;

-- What runs right now, and who blocks whom
SELECT pid, state, wait_event_type, now() - xact_start AS open_for, pg_blocking_pids(pid) AS blocked_by, left(query, 80) AS query
FROM pg_stat_activity
WHERE datname = current_database() AND state <> 'idle'
ORDER BY xact_start;
```

**Order of repair:** remove the N+1, select fewer columns, add the index, rewrite the query, cache, a bigger server. In this order, with
the measured time before and after.

**Dead rows.** An `UPDATE` writes a new copy of the row, and vacuum clears the old one later. It runs by itself after 20 % of a table has
changed. Leave it on. It cannot clean while a transaction is open for hours. For a hot table:
`ALTER TABLE outbox SET (autovacuum_vacuum_scale_factor = 0.02)`. After a large import or delete run `VACUUM (ANALYZE) table`. `VACUUM FULL`
locks the table for everybody. See `n_dead_tup` in `pg_stat_user_tables`.

### 7.3 Cache

First make the query fast. A list that takes 5 ms needs no cache, and each cache is one more place with old data.

| Layer | For | How long |
|---|---|---|
| The public site (Next.js data cache) | All public content. Default for a site with a CMS | Until the CMS saves (`cms.md`, "Shown on the site at once"), and a minute as a safety net (`frontend.md`, "Caching, version 16") |
| `Cache-Control` on public API answers | Section 12.10 | `public, no-cache` with an ETag, so that a CMS save shows at once |
| In the process | Settings, menu, roles, exchange rates | 30 to 300 seconds |
| Redis | Only with a second server, or for limits and queues that must survive a restart | As above |
| A stored number | Sums over many rows for a dashboard (below) | A job, or with each write |

```ts
/** Answers that are the same for everybody. One process, so every server has its own copy. */
export class TtlCache {
  private readonly entries = new Map<string, { until: number; value: Promise<unknown> }>();
  constructor(private readonly maxEntries = 500) {}

  /** Fifty requests at once load it once: they all wait for the same promise. */
  get<T>(key: string, ttlMs: number, load: () => Promise<T>): Promise<T> {
    const hit = this.entries.get(key);
    if (hit && hit.until > Date.now()) return hit.value as Promise<T>;
    const value = load();
    const entry = { until: Date.now() + ttlMs * (0.9 + Math.random() * 0.2), value }; // not all at the same moment
    this.entries.delete(key);
    this.entries.set(key, entry);
    if (this.entries.size > this.maxEntries) this.entries.delete(this.entries.keys().next().value!);
    // An error is not kept.
    value.catch(() => this.entries.get(key) === entry && this.entries.delete(key));
    return value;
  }

  /** After the commit: `cache.drop('tours:')` removes every key that starts with it. */
  drop(prefix: string) {
    for (const key of this.entries.keys()) if (key.startsWith(prefix)) this.entries.delete(key);
  }
}
```

- **The key holds everything that changes the answer:** `tours:list:v1:en:page=2:limit=20:sort=-createdAt`. Language, page, filters, role.
- **Never cache an answer that depends on the person** under a key without the person. That is how one customer sees another's bookings.
  Staff and account answers carry `Cache-Control: private, no-store`.
- Never build keys from free text such as `search` without a limit on the number of entries: strangers fill the memory.
- Never cache: seats left at booking time, prices at checkout, permissions, logins, balances. Read them fresh in the transaction.
- **Clear after the commit**, in the service that writes. The time limit is only the safety net for a forgotten place.
- **Stampede:** a popular key ends and 200 requests run the same slow query. The class above lets them share one promise, and spreads the
  ends by 10 %.
- Do not keep errors. A "not found" may stay for 30 seconds, so that a wrong address does not ask the database each time.
- When the cache is down, the app reads from the database. Test it once.
- TypeORM's `cache: true` stores results and knows nothing about your writes. Do not use it.

**Stored numbers.** A dashboard asks for its five numbers in one endpoint, with `count(*) FILTER (WHERE …)`, not in five. When that takes
over 300 ms:

1. A counter column (`review_count`), changed in the same transaction as the review, with a nightly query that compares and repairs.
2. `CREATE MATERIALIZED VIEW`, refreshed by a job. `REFRESH … CONCURRENTLY` lets people read meanwhile, and needs a unique index on it.
   Show "As of 14:00".

### 7.4 Add it when

| Tool | When | Not before |
|---|---|---|
| Redis | A second server shares limits, sessions or cache | One server |
| PgBouncer | The connection count above passes 80, or serverless functions connect | |
| A read replica | Reads fill the server after indexes and cache. A page after a save must still read the main one | |
| Partitions | Tens of millions of rows that are deleted by date | |
| Row-level security | Browsers talk to the database directly (Supabase), or many tenants share the tables | Only the API connects |
| Sharding, another database | Practically never here. Ask the owner first | |

## 8. Migrations

### 8.1 Rules

- Every schema change is a migration, committed with the code that needs it. `synchronize` stays `false`. Nobody changes a table by hand.
- **Read every generated migration.** These came out of TypeORM, tested in 1.1 and 0.3.31:

| You changed | It generated | Write instead |
|---|---|---|
| `length: 200` to `250` | **`DROP COLUMN "title"`, then `ADD "title"`: all titles are gone** | `ALTER TABLE tours ALTER COLUMN title TYPE varchar(250)` |
| The name of a property | Sometimes `RENAME COLUMN`, sometimes drop and add | `ALTER TABLE … RENAME COLUMN a TO b`, but see 8.3 |
| Nothing, but there is an index made by hand | `DROP INDEX` of it, each time | `@Index('its_name', { synchronize: false })` on the entity |
| An enum value removed or renamed | A new type and a cast that fails on old rows | Change the rows first, or use `varchar` + `CHECK` |
| The type of a column | Drop and add | `ALTER COLUMN … TYPE … USING …` |

- Search the file for `DROP` before you run it. Each one needs a reason.
- Never edit one that has run somewhere else. Write a new one.
- `down` brings the old schema back. When data is gone for good, `down` throws an error that says so, instead of pretending.
- One subject per migration, with a name that says it: `AddStatusToBookings`.
- Raw SQL in migrations, never entities or services: those change later, and the old migration breaks. Use fixed values, not constants
  from the code.
- **Prove it:** `up`, `down`, `up` on a copy with real-looking data, count the rows before and after, and generate once more. The result
  must be "No changes". In CI: run all from an empty database.
- A backup before a migration that deletes or rewrites, and somebody has tried to restore one.

**The data source of the command line.** `migration:generate`, `migration:run` and the seeds use this file, not the Nest app:

```ts
// database/data-source.ts
import { existsSync } from 'node:fs';
import { join } from 'node:path';
import { DataSource } from 'typeorm';
import { Booking } from '../modules/bookings/entities/booking.entity';
import { Room } from '../modules/rooms/entities/room.entity';

if (existsSync('.env')) process.loadEnvFile('.env'); // it does not replace what the environment has already

/** In a deployed copy DATABASE_URL is the owner of the tables here, not app_user. */
export default new DataSource({
  type: 'postgres',
  url: process.env.DATABASE_URL,
  synchronize: false,
  uuidExtension: 'pgcrypto', // the same as in the app, or each generated migration differs
  invalidWhereValuesBehavior: { null: 'throw', undefined: 'throw' },
  entities: [Room, Booking], // every entity. One that is missing here is not migrated
  migrations: [join(__dirname, 'migrations', '*.js')],
  migrationsTransactionMode: 'each',
});
```

```json
"migration:generate": "typeorm migration:generate -d dist/database/data-source.js",
"migration:run": "typeorm migration:run -d dist/database/data-source.js",
"migration:revert": "typeorm migration:revert -d dist/database/data-source.js"
```

- It reads the built files: build first. `migration:check` is in `release.md`, "CI".
- Tables without an entity (`staff_users`, `staff_sessions`, `rate_hits`) are left alone by `migration:generate`. Their migration is written by hand.

### 8.2 What locks, and for how long

Most `ALTER TABLE` need a lock that stops even reading. That is no problem for a millisecond. It is one when the statement reads or
rewrites the whole table. Tested on PostgreSQL 18:

| Change | Whole table rewritten | Do it like this on a big table (over 100,000 rows) |
|---|---|---|
| New nullable column | no | As it is |
| New column with a fixed default, also `NOT NULL DEFAULT 0` or `now()` | no | As it is |
| New column with `DEFAULT gen_random_uuid()` or another changing value | **yes** | Add it nullable, fill in batches, then set the default |
| New `NOT NULL` column without a default | fails when there are rows | Section 8.3 |
| `varchar(50)` to `varchar(100)` or `text`, `numeric(10,2)` to `(12,2)` | no | As it is |
| `varchar` shorter, `int` to `bigint`, `timestamptz` to `timestamptz(3)`, `text` to `jsonb` | **yes** | A new column (section 8.3) |
| `SET NOT NULL` | no, but it reads everything | First `ADD CONSTRAINT c CHECK (x IS NOT NULL) NOT VALID`, then `VALIDATE CONSTRAINT c`, then `SET NOT NULL`: it uses the proof |
| `CHECK` or foreign key | no, but it reads everything | `ADD CONSTRAINT … NOT VALID`, and in the **next** migration `VALIDATE CONSTRAINT`, which lets everybody write |
| `CREATE INDEX` | no, but it stops writes until it is done (9 s for a search index on 1 million rows) | `CREATE INDEX CONCURRENTLY` |
| `UNIQUE` constraint | no, but it stops reads too | `CREATE UNIQUE INDEX CONCURRENTLY`, then `ADD CONSTRAINT … UNIQUE USING INDEX …` |
| Generated column, `STORED` | **yes** | `VIRTUAL` (Postgres 18), or a plain column |
| Rename or drop a column, drop a default | no | Fast, but the running code breaks (section 8.3) |

**The queue is the danger, not the lock.** An `ALTER TABLE` that waits for one long report makes everybody behind it wait too, also those
who only read: tested, a plain `count` stood still for 2 seconds. So begin each migration on a live table with
`SET LOCAL lock_timeout = '3s'`. It fails, nothing happened, run it again.

**`CREATE INDEX CONCURRENTLY`** cannot run in a transaction:

```ts
export class IndexBookingsRoom1767000000000 implements MigrationInterface {
  name = 'IndexBookingsRoom1767000000000';
  transaction = false as const;

  async up(q: QueryRunner): Promise<void> {
    await q.query('DROP INDEX CONCURRENTLY IF EXISTS idx_bookings_room_id'); // the broken rest of a failed try
    await q.query('CREATE INDEX CONCURRENTLY idx_bookings_room_id ON bookings (room_id)');
  }

  async down(q: QueryRunner): Promise<void> {
    await q.query('DROP INDEX CONCURRENTLY IF EXISTS idx_bookings_room_id');
  }
}
```

- It needs `migrationsTransactionMode: 'each'` in the data source. With the default `'all'`, TypeORM refuses to start.
- **Going back ignores `transaction = false`** (tested in 1.1 and 0.3.31) and fails. Revert with `migration:revert --transaction none`.
- A failed `CONCURRENTLY` leaves an index that is broken but there, and `IF NOT EXISTS` then says all is well. That is why `up` drops it
  first. Look for them: `SELECT indexrelid::regclass FROM pg_index WHERE NOT indisvalid`.
- Nothing else in that migration, since it can stop half way.

### 8.3 Changing something that is in use

During a deploy the old code and the new table run together. So: **first add, later remove**, in two releases.

| Step | Rename `phone` to `contact_phone` | Release |
|---|---|---|
| 1 | Add `contact_phone`, nullable | 1 |
| 2 | The code writes both, and reads the old one | 1 |
| 3 | Copy the old rows in batches | 1, after the code runs |
| 4 | The code reads the new one, `NOT NULL` is set | 2 |
| 5 | The code stops writing the old one | 2 |
| 6 | `DROP COLUMN phone` | 3, when nobody asks for it any more |

A small site that may be away for one minute does it in one step: say so in the plan, stop the API, migrate, start.

The same for a new required column (add nullable, write it, fill, require), a split table, a new type. A new `CHECK` or enum value is
allowed in the database **before** the code writes it.

**Filling many rows**, in batches that each commit:

```ts
export class BackfillGuestCountry1767000000001 implements MigrationInterface {
  name = 'BackfillGuestCountry1767000000001';
  transaction = false as const; // each batch commits by itself

  async up(q: QueryRunner): Promise<void> {
    let done: number;
    do {
      const [, count] = (await q.query(`
        UPDATE bookings SET guest_country = 'NP'
        WHERE id IN (SELECT id FROM bookings WHERE guest_country IS NULL ORDER BY id LIMIT 5000)
      `)) as [unknown[], number];
      done = count;
    } while (done > 0);
  }

  async down(): Promise<void> {} // the column itself goes in the migration before this one
}
```

It can stop and start again, because it only takes rows that are not done. When the value can stay empty, use an id border instead, or the
loop never ends.

### 8.4 Deploy order, and two developers

- Order: backup, migration, API, then CMS and site. For a removal: code first, migration in the next release.
- **One migration run at a time.** Two copies of the API that start together both make the same table. Run it as one step of the deploy.
  When the API migrates at the start, hold a lock around it:

```ts
export async function migrate(dataSource: DataSource) {
  const session = dataSource.createQueryRunner(); // one connection that keeps the lock. Not through a pooler in transaction mode
  try {
    await session.query('SELECT pg_advisory_lock(4711)'); // any number, the same for every copy
    await dataSource.runMigrations({ transaction: 'each' });
  } finally {
    await session.query('SELECT pg_advisory_unlock(4711)');
    await session.release();
  }
}
```

- A failed migration stops the deploy. The old version keeps running, because the change only added something.
- Going back means deploying the old code. Do not run `down` in production without the owner: it can delete new data.
- **Two branches with a migration each:** they run in the order of their timestamps, and one that is older than the last that ran is still
  run, but later than its author thought. After merging, run all of them on an empty database. When both change the same table, generate
  the later one again.
- Never join old migrations into one while a database somewhere has run only half of them.

## 9. TypeORM traps

Tested in 1.1.4 and 0.3.31. Check the version in `package.json` first.

| Trap | What happens | Do |
|---|---|---|
| `findOneBy({ id: undefined })` | **0.3: the condition is left out, and you get the first row of the table.** `findBy` gives all rows. 1.x throws | In 0.3.31 set `invalidWhereValuesBehavior` to `throw` for both (section 7.1) |
| `null` in `where` | 0.3 leaves it out, 1.x throws. In the query builder it becomes `= NULL`, which is never true | `IsNull()` |
| `Not('x')` on a nullable column | Rows with null do not match | `[{ note: Not('x') }, { note: IsNull() }]` |
| `NOT IN (subquery)` with a null in it | Never true for any row | `NOT EXISTS` |
| `save()` with an id | Reads the row first, then writes. When the id does not exist, it **inserts** a new row | `update()` for some fields, and look at `affected` |
| `save()` with `undefined`, with `null` | Leaves the column, clears the column | Know which one the DTO sends |
| `save()` of a whole entity read long before | Writes the changed fields over somebody else's | Section 6.4 |
| `update()` and `insert()` | One statement, no cascades, no `@BeforeUpdate` hooks. `updated_at` and `version` are set | Default for simple changes |
| Raw `query()` with `UPDATE … RETURNING` | Gives `[rows, count]`, not rows. A `SELECT` or `INSERT` gives rows | `const [rows] = await …` |
| `numeric` and `bigint` | Arrive as text. `'10.10' + 1` is `'10.101'` | Section 10.3 |
| `count(*)` and `sum()` in raw SQL | Text | `count(*)::int` |
| A `date` in raw SQL | Arrives as a `Date` at local midnight: **`2027-03-01` became `2027-02-28T18:15Z`**. Through an entity it is text | `departure_date::text` |
| `string \| null` without `type` | `Data type "Object" is not supported` at the start | `@Column({ type: 'text', nullable: true })` |
| `cascade: true` with a list | An assigned list **replaces** the children: missing ones are set to null, or deleted with `orphanedRowAction: 'delete'` or, in 1.x, when the foreign key is required. Also when you never loaded the old ones | Leave the property `undefined` when the request does not send it. Prefer an explicit delete and insert in one transaction |
| `softRemove()` | Works on a loaded entity and follows cascades. `Entity does not have delete date columns` when a child has none | `softDelete(id)`, and the children yourself |
| `update()` on a soft-deleted row | Changes it, and says 1 | Add `deletedAt: IsNull()` |
| `nullable: false` relation | 1.x uses `INNER JOIN`: a row without its parent disappears from the list | A real foreign key, so that it cannot happen |
| `select: false` | Left out by `find`, but still in the object that `save()` returns | Response DTOs |
| `.where()` twice | The second replaces the first, and with it your filter for the owner | `.where()` once, then `.andWhere()` |
| `.orWhere()` after `.andWhere()` | `a AND b OR c`: the `OR` opens everything | `.andWhere('(b OR c)')` |
| The same parameter name twice | The last value counts for both | Different names |
| A column transformer | Does not run for raw SQL, sums and query builder parameters | Convert in the DTO |
| `manager.clear()`, `synchronize`, `dropSchema` | Empty the database | Never outside a test database |
| `find({ order })` without a unique column | Rows jump between pages | Add `id` |
| Upgrading 0.3 to 1.x | `select` and `relations` as arrays, `findByIds`, `@RelationCount`, `pessimistic_partial_write` are gone. `@nestjs/typeorm` 11.0.1 or later | `npx @typeorm/codemod v1 src/`, then the tests |

- Use `repo` for one table, the query builder for lists, and `manager.query()` with parameters for `unnest`, `LATERAL` and reports. No
  repository classes that only pass on.
- **Values are always parameters**, `:name` or `$1`. No `${}` in SQL, except names that come from a list in the code.
- Look at the SQL of each new query once: `logging: ['query', 'error']` locally. In production `['error', 'warn']`, since the parameters
  hold personal data.

## 10. Search, time, money, reports

### 10.1 Search

| Step | Way | Until |
|---|---|---|
| 1 | `ILIKE '%word%'` on two to four short columns, with `likeTerm` | About 50,000 rows, or 100 ms |
| 2 | The same query with a trigram index. 272 ms became 1 ms on 1 million rows | Millions, for names, titles, references, emails |
| 3 | Full text (`tsvector`): words in any order, long text, the best hit first | |
| 4 | A search engine | Typing mistakes, facets and ranking are what the site is about. Ask the owner |

```sql
CREATE EXTENSION IF NOT EXISTS pg_trgm;
CREATE INDEX CONCURRENTLY idx_tours_title_trgm ON tours USING gin (title gin_trgm_ops);
```

- A trigram index needs three letters. "zq" reads the whole table again. Ask for two or three letters before searching, and wait 300 ms
  while somebody types.
- Each searched column needs its own index, or one without slows down the whole `OR`.
- Without `likeTerm`, a search for `%` finds everything and one for `_` too. `50%` must find "50%".
- Search in what the list shows: people do not understand a hit in a hidden field. Phone numbers: compare digits only.
- A several-word search: split it, at most 5 words, and each word must match somewhere.
- Encrypted columns cannot be searched. Keep a keyed hash next to them for exact matches, such as an email (`security.md`).

Full text, without accents, so that "cafe" finds "Café":

```sql
CREATE EXTENSION IF NOT EXISTS unaccent;
CREATE FUNCTION f_unaccent(text) RETURNS text LANGUAGE sql IMMUTABLE STRICT PARALLEL SAFE
  AS $$ SELECT public.unaccent('public.unaccent', $1) $$; -- the original is not allowed in an index

ALTER TABLE posts ADD COLUMN search tsvector GENERATED ALWAYS AS (
  setweight(to_tsvector('simple', f_unaccent(title)), 'A') || setweight(to_tsvector('simple', f_unaccent(body)), 'B')
) STORED;
CREATE INDEX idx_posts_search ON posts USING gin (search);

SELECT id, title FROM posts, websearch_to_tsquery('simple', f_unaccent($1)) AS q
WHERE search @@ q AND deleted_at IS NULL
ORDER BY ts_rank(search, q) DESC, id LIMIT 20;
```

`websearch_to_tsquery` takes anything people type and never fails. `to_tsquery` fails on a stray bracket. `'simple'` works for every
language. `'english'` also finds "mountains" for "mountain", but for one language only, and not every word: "trek" does not find
"trekking". The body must be plain text, without HTML.

**Letters and sorting.** Create the database with UTF-8 and a real locale. With locale `C`, `lower('É')` stays `É`, so searches miss it,
and "Zebra" comes before "apple". The Alpine image of Postgres sorts by bytes too, unless an ICU locale was given when the database was
made. Check: `SELECT lower('É'), 'a' < 'B'` gives `é` and true. For lists that people read, one collation, `ORDER BY name COLLATE people`:
`CREATE COLLATION people (provider = icu, locale = 'en-u-kn-true')`. It also puts "Item 9" before "Item 10".

### 10.2 Time

- Stored in UTC, sent as ISO with `Z`, shown in the zone of the business. The server's own zone never matters: `TZ=UTC` in production
  **and** in tests, and one test run with another.
- The zone is a name in the settings, `Asia/Kathmandu`. Not an offset: summer time changes it.
- **A day is a range:** from its start to the start of the next day, without it. `BETWEEN '2027-03-01' AND '2027-03-31'` loses the whole
  31st.

```sql
WHERE created_at >= $1::date::timestamp AT TIME ZONE 'Asia/Kathmandu'
  AND created_at <  ($2::date + 1)::timestamp AT TIME ZONE 'Asia/Kathmandu'
```

- Group by the local day: `date_trunc('day', created_at, 'Asia/Kathmandu')`. By UTC, the sales of the evening count for another day.
- "Today" is asked once per request, in the zone of the business, and passed on. Not `new Date()` in five places.
- `departureDate: '2027-03-01'` stays text from the form to the database. `new Date('2027-03-01')` is midnight in UTC and shows as 28
  February in America.
- Months: 31 January plus one month is 28 February in Postgres and 3 March in JavaScript. Compute in one place.
- Time checks in jobs use the database clock (`now()`), so that two servers agree. `now()` stays the same during a transaction.

### 10.3 Money

- `numeric` in the database, text in JSON, with its currency. Add and compare in SQL, or in whole cents in the code:
  `Math.round(Number('19.99') * 100)`. For percentages and long calculations use a decimal library, and never `parseFloat` and `+`.
- Round once, at the end, half up, to the digits of the currency: 2 for USD, 0 for JPY, 3 for KWD.
- Splitting 100.00 by three: 33.33, 33.33, 33.34. The last part takes the rest, so that the sum is right.
- Never add two currencies. `GROUP BY currency`. A converted amount keeps the rate and its date.
- The server computes the price from its own tables. A price in the request is ignored, or compared: "The price has changed" is a 409.
- Payments, refunds and corrections are rows that are only added. The balance is their sum. No amount is ever overwritten.

### 10.4 Reports

Every day has a row, also those without bookings, in local days:

```sql
WITH days AS (
  SELECT d::date AS day FROM generate_series($1::date, $2::date, interval '1 day') AS d
)
SELECT days.day::text, count(b.id)::int AS bookings, coalesce(sum(b.total_amount), 0) AS total
FROM days
LEFT JOIN bookings b
  ON b.created_at >= days.day::timestamp AT TIME ZONE 'Asia/Kathmandu'
 AND b.created_at < (days.day + 1)::timestamp AT TIME ZONE 'Asia/Kathmandu'
GROUP BY days.day ORDER BY days.day;
```

- **A sum over a join counts double.** One booking of 10.00 with two payments gives 20.00. Sum each table in its own subquery, then join.
- `count(b.id)`, not `count(*)`, with a `LEFT JOIN`: the empty day counts as 1 otherwise.
- Several numbers at once: `count(*) FILTER (WHERE status = 'pending')::int`.
- Say in the report what counts: with or without cancelled and deleted ones, by booking day or by departure day.
- At most 400 days per request. Over one second: a stored result (section 7.3) or a job.

## 11. How the code is organised

`language.md` has the folder tree. These are the rules inside it.

### 11.1 Layers

| Layer | Does | Never does |
|---|---|---|
| Middleware | Request id, headers, body size | Business rules |
| Guard | Who is this, may this role enter | Load the record to check the owner. That is the service |
| Pipe and DTO | Shape, type, length, range, clean text | Ask the database |
| Controller | Route, decorators, one call to a service, HTTP things (file, status, header) | `if` about business, queries, `try/catch` |
| Service | Rules, ownership, transactions, prices, status moves, mapping to the response DTO | Know `Request` or `Response`. A cron or a script must be able to call it |
| Entity or SQL | The table | Leave the service |
| Handler of a job | One job type, calls a service | Hold rules of its own |

- No repository class around TypeORM's repository, and no interface with one class behind it. Add one when a second real version exists.
- A query longer than about 30 lines gets its own file, `tours.queries.ts`, beside the service.
- A rule without side effects (price, refund, opening hours) is a plain function in `tour-price.ts`. It is tested without Nest or a
  database.

### 11.2 Modules

- One module per subject, not per table. `bookings` owns `bookings`, `booking_items` and `booking_events`.
- **Only the owner writes its tables.** Others call its service. A read-only join across modules for a list or a report is fine, and faster.
- A module exports its service only when another module uses it. `@Global()` only for config, database, logger, mailer and outbox.
- **Circular imports.** `forwardRef` hides the fault. Pick one:

| Why they need each other | Fix |
|---|---|
| Both use the same helper or type | Move it to `common/` or to the lower module |
| B only has to react to A (send an email after a booking) | A writes an outbox job (section 19), B registers the handler |
| A shows some data of B | A reads it with a join |
| They always change together | They are one module |

- Check in CI: `pnpm dlx madge --circular --extensions ts src`. Entities that point to each other are allowed: write the relation with
  TypeORM's `Relation<Tour>` type, or an ES module build fails with "Cannot access before initialization".
- No `index.ts` that re-exports a folder inside the API. It is the most common cause of circular imports.

### 11.3 Size and names

| Thing | Limit, then split by job |
|---|---|
| File | 300 lines, 400 at most. `bookings.service.ts` never also holds the email text, the PDF and the price rules |
| Function | 40 lines, 3 levels deep, 3 parameters. More parameters become one object |
| Controller | One per audience when it grows: `tours.controller.ts`, `tours-public.controller.ts` |

- Verb first: `createBooking`, `cancelBooking`, `findTourBySlug` (may be null), `getTour` (throws a 404). Not `handleData`, `processItem`.
- Booleans: `isActive`, `hasSeats`, `canEdit`. Lists in the plural. Units in the name: `timeoutMs`, `sizeBytes`, `priceMinor`.
- No `any`, `@ts-ignore`, `as unknown as` without a comment that says why.
- Values used twice become a constant with a name. Status and role values live in one `as const` list, and DTO, Swagger and types read it.
- Comments say why: the business rule, the trap, the workaround. No commented-out code.
- `strict` on, `no-floating-promises` on in ESLint. A forgotten `await` is a lost error, and Node stops the process for it.

### 11.4 Error classes

Use Nest's own: `BadRequestException`, `NotFoundException`, `ConflictException`, `ForbiddenException`, `ServiceUnavailableException`.
Services throw them. The filter (section 13) does the rest.

- Own classes only where code catches them: `OutsideError` (section 18), `PermanentError` (section 19).
- Catch only what you can act on: turn it into a better message, clean up, or carry on without it on purpose. Otherwise let it go up.
- Rethrow with the cause: `throw new Error('Could not price the booking', { cause: error })`.
- An error in a login, permission, price or signature check means **no**. Never `catch { return true }`.
- Messages are for people: "Not enough seats left", not "Constraint violated". They never hold an id of somebody else, a path or SQL.

## 12. The API contract

### 12.1 The endpoint sheet

Write this before the controller. The frontend and the CMS build against it.

```markdown
| # | Method and path | Who | Request | Success | Errors | Cache | Limit |
|---|---|---|---|---|---|---|---|
| 1 | GET /api/v1/tours/public | Anyone | page, limit, search | 200 TourCard[] + meta | 400 | no-cache + ETag | general, 300/min |
| 2 | POST /api/v1/tours | Editor | CreateTour | 201 Tour | 400, 401, 403, 409 slug | no-store | general, 300/min |
| 3 | POST /api/v1/bookings/public | Anyone | CreateBooking + Idempotency-Key | 201 Booking | 400, 409 sold_out, 422 | no-store | 5/min |
```

For each write also decide: what happens when it is sent twice, when two people do it at once, who gets an email, what goes to the audit
log.

### 12.2 Addresses

- `/api/v1/` + plural noun in kebab-case: `/api/v1/blog-posts/:id`. Made by the global prefix `api` and URI versioning.
- No verbs, except an action that is not an edit: `POST /bookings/:id/cancel`.
- One level of nesting at most: `/tours/:tourId/reviews`. A review that has its own id is changed at `/reviews/:id`.
- Ids are uuids and go through `ParseUUIDPipe`. Without it a wrong id reaches the database.
- Nothing personal in an address or query: no email, name, token or phone. Addresses end up in logs, history and analytics.
- An API address in an env variable is the **origin only**. Each client adds `/api/v1` once.

**The standard set.**

| # | Route | Who | Success |
|---|---|---|---|
| 1 | `GET /things/public` | Anyone | 200, active only |
| 2 | `GET /things/public/:slug` | Anyone | 200, or 404 when missing or hidden |
| 3 | `GET /things` | Staff | 200, paginated, includes hidden |
| 4 | `GET /things/:id` | Staff | 200 |
| 5 | `POST /things` | Staff who may write | 201 |
| 6 | `POST /things/bulk-delete`, `/bulk-hide` | Staff who may write | 200, section 12.7 |
| 7 | `PATCH /things/:id/toggle` | Staff who may write | 200, flips `isActive` in one statement (section 6.5) |
| 8 | `PATCH /things/:id` | Staff who may write | 200, changes only the fields sent |
| 9 | `DELETE /things/:id` | Staff who may write | 204, no body |

**Fixed words come before `:id`**, or the router reads `public` as an id. Nest 12 can do it for you: `routeResolutionStrategy:
'specificity'` (section 23.1). Keep the order in the file anyway. On Nest 11 the order in the file is all there is.

### 12.3 Verbs

| Verb | Twice is the same as once | Use |
|---|---|---|
| `GET` | Yes | Read. **Never changes anything**: browsers, bots and link previews open it unasked |
| `POST` | No | Create, or an action. Section 16 makes it safe to repeat |
| `PATCH` | Yes, if it sets values and does not add | Change some fields. The default for edits |
| `PUT` | Yes | Replace a whole thing whose id the client knows: settings, menu, section with its items |
| `DELETE` | The second time gives 404, and the client treats that as done | Remove |

A search with a long or private filter is `POST /things/search`, and answers 200.

### 12.4 Status codes

| Code | Use it for |
|---|---|
| 200, 201, 204 | Read or changed, created, deleted |
| 202 | Accepted, the work runs in the background. The body has the id to ask for (section 19.5) |
| 206, 304 | Part of a file, not changed. Express does both by itself |
| 400 | The payload is wrong. Also validation: this API does not use 422 for that |
| 401, 403 | Not logged in, logged in but not allowed |
| 404 | Does not exist, or this user may not know that it does |
| 409 | Conflicts with what is there: duplicate slug, sold out, changed by somebody else, status does not allow it |
| 413, 415 | Too large, wrong type |
| 422 | Only: this `Idempotency-Key` was used for a different request |
| 429 | Too many requests, with `Retry-After` in seconds |
| 500 | Our bug. Never on purpose |
| 503 | Busy or a needed service is down, with `Retry-After` |

Never 200 with `{ "success": false }`. Clients, monitoring and caches look at the code.

### 12.5 Responses: one shape everywhere

```jsonc
{ "data": { "id": "…", "title": "Everest" } }                                              // one record
{ "data": [ … ], "meta": { "page": 1, "limit": 20, "total": 57, "totalPages": 3 } }       // a list. Empty is 200 with []
{ "message": "Tour created", "data": { … } }                                               // a write. The CMS shows the message
```

- `data` is always an object or an array, never a bare number or text, so that a field can be added later.
- Every field is always there. Empty is `null`, not missing. An empty list is `[]`, not `null`.
- A write answers with the **saved** record as `GET /:id` shows it, so the client does not have to read it again.
- A public form answers with a message and a reference, never with the stored row.
- An existing project keeps the shape it has. Never mix two shapes in one project.

### 12.6 Lists: page, limit, sort, filters, search, dates

Section 4 has the rules, the shared `PageQueryDto`, `paginate`, sorting and cursors. In the contract:

| Parameter | In the sheet and in Swagger |
|---|---|
| `page`, `limit` | On every list from its first day. Adding them later breaks the clients. Answer: `meta: { page, limit, total, totalPages }` |
| `cursor`, `limit` | "Load more" lists. Answer: `meta: { limit, nextCursor }` |
| `sort` | The allowed names as an enum, with the default: `-createdAt` |
| Filters | Each one named, typed and with an example |
| `search` | Which fields it looks in, in the description |
| `from`, `to` | Days, **both included**, on the clock of the business (section 10.2) |
| Unknown parameter | 400. A misspelt filter must not show everything |

Two dates on many lists, so once for all of them:

```ts
// common/day-range.dto.ts
import { ApiPropertyOptional } from '@nestjs/swagger';
import { IsOptional } from 'class-validator';
import { Day } from './fields';
import { PageQueryDto } from './pagination';

/** A list that can be limited to days. Both days are included, on the clock of the business. */
export class DayRangeQueryDto extends PageQueryDto {
  @ApiPropertyOptional({ format: 'date', example: '2027-03-01', description: 'From this day on' })
  @IsOptional()
  @Day()
  from?: string;

  @ApiPropertyOptional({ format: 'date', example: '2027-03-31', description: 'Up to and including this day' })
  @IsOptional()
  @Day()
  to?: string;
}

/** The column stays bare, so its index works. $1 = from, $2 = to, $3 = zone. Either day may be null. */
export const DAY_RANGE_SQL = (column: string, first = 1) => `
  ($${first}::date IS NULL OR ${column} >= $${first}::date::timestamp AT TIME ZONE $${first + 2}::text)
  AND ($${first + 1}::date IS NULL OR ${column} < ($${first + 1}::date + 1)::timestamp AT TIME ZONE $${first + 2}::text)`;
```

- Tested over the change to summer time in London, where that day has 23 hours: the record at 23:59 is in, the one at 00:00 of the next day
  is not.
- A `date` column needs no zone: compare it with `BETWEEN from AND to`.
- `from` after `to` is a 400 in the service. For heavy reports limit the range to 400 days.
- The list DTO holds everything that the table on the screen shows. If the screen would call `GET /:id` for a row, the list is missing a
  field.

### 12.7 Bulk actions

One request for many rows, never one request per row. Section 4.7 has the SQL, "select all results" and the limits. The contract:

- `POST /tours/bulk-hide`, `/bulk-delete`, `/bulk-restore`, with `{ ids: [...] }` or `{ filter, except, expected }`. The verb is in the
  address, so each one has its own role and its own line in the audit log.
- Write in the sheet whether it is **all or nothing** (default), or **what can be done is done**.
- Partly failed is still a 200: `{ message: "48 hidden, 2 not", data: { done: 48, failed: [{ id, message }] } }`. The screen keeps the
  failed rows selected and shows why. A 207 is not used: most clients do not know it.
- Rows that belong to somebody else are answered like rows that do not exist.
- Slow work for each row (email, files): 202 and a job with progress (section 19.5).

### 12.8 Related data without a call per row

| The client needs | Give it |
|---|---|
| The name of the category in a tour list | A small object in the list DTO: `category: { id, title }`, loaded with a join |
| Numbers per row (bookings per tour) | `bookingCount` from one grouped query |
| The details of 20 known ids | `GET /tours?ids=a,b,c`, at most 100 |
| Different sizes of the same thing | Two DTOs: `TourCardDto` for lists, `TourDto` for the page |
| Something only one screen needs, and it costs much | `?include=reviews`, from an allow-list, one level deep |
| Everything for one public page | One endpoint for that page |

No `?fields=a,b,c` and no GraphQL by default. They move the design of the query to the client and make caching and permissions harder.

### 12.9 Versions and changes that break

| Safe, any time | Breaks a client: needs `v2` or two steps |
|---|---|
| New endpoint, new optional parameter | Remove or rename a field or a parameter |
| New field in a response | Other type or meaning, `null` where there was a value |
| A limit that gets wider | Narrower limit, new required field, other default |
| New error text | Other status code, other error shape |
| | New value of a status: old clients do not know it. Let clients show unknown values as text |

- CMS and site open in a browser keep running the **old** code for hours after a deploy. So even inside one repository:
  1. the API accepts and answers old and new, 2. the clients change, 3. a later release removes the old.
- `v2` only for the controllers that change: `@Controller({ path: 'tours', version: '2' })`. `v1` stays, with the headers `Deprecation:
  @1798761600` (a Unix time) and `Sunset: Fri, 01 Jan 2027 00:00:00 GMT`. Log who still calls it, then remove it.
- Every endpoint is in Swagger and in the permission matrix (section 28.4). What nobody calls is deleted. Forgotten endpoints are holes.

### 12.10 HTTP cache

| Route | `Cache-Control` | Why |
|---|---|---|
| Everything, set once in `setupApp` | `no-store` | Personal data must not stay in a browser or proxy |
| Public reads | `public, no-cache` | May be kept, but asks each time. Unchanged is a 304 without a body |
| Public reads with heavy traffic behind a CDN | `public, max-age=0, s-maxage=60, stale-while-revalidate=300` | Only when a minute of old content is fine, or the CDN is purged on save |
| Uploads with a random name | `public, max-age=31536000, immutable` | The content under this name never changes |
| Private files | `private, no-store` | |

- Default for public reads is `no-cache` and not `max-age=60`: after a save in the CMS the site asks the API again at once, and must not get
  the old text from a cache in between (`cms.md`, "Shown on the site at once").
- Express puts a weak `ETag` on every JSON answer and gives the 304 itself. It saves the transfer, not the query.
- The same address with a different answer per user is never `public`. `Vary: Origin` comes with the CORS list by itself.
- Two people editing: `updatedAt` in the body decides (section 6.4), with a 409. `If-Match` headers are not used.
- Errors are `no-store`. The filter does that.

### 12.11 Compression and limits

| Limit | Value | Where |
|---|---|---|
| JSON body | 100 kB. More only on routes that need it, such as long rich text: 1 MB, with the line below | `useBodyParser` |
| Address and headers | 16 kB, Node's own limit | Node |
| Array in a body | A number for each array: 100 as a start, 500 ids for a bulk action | DTO |
| File | Per route, checked while it arrives | Multer `limits: { fileSize, files, fields, fieldSize }` |
| Whole request at the proxy | A bit more than the largest file | `client_max_body_size` in nginx is only 1 MB by default |
| Requests | `security.md` has the numbers. Count per person and address, not per route | Throttler |

A route with a larger body gets its own parser **above** the general one, or the general one answers 413 first (tested):

```ts
import { json } from 'express';

// in setupApp, step 6, before app.useBodyParser('json', …)
app.use('/api/v1/pages', json({ limit: '1mb' }));
```

- Compress JSON above 1 kB, in the proxy **or** in the app, not in both. `compression()` holds back server-sent events: send them with
  `Cache-Control: no-cache, no-transform`.
- Pictures, PDFs and zips are compressed already.
- `@nestjs/throttler` counts per route by default. With 40 routes one address gets 40 times the limit. Give it a `generateKey` without the
  route for the general limit, and keep separate limits for login and forms.

## 13. Errors

### 13.1 The one shape

```jsonc
{ "statusCode": 400, "message": "Validation failed",
  "errors": [ { "field": "items.0.quantity", "message": "quantity must not be less than 1" } ],
  "correlationId": "0b0e4a52-…" }

{ "statusCode": 409, "message": "Not enough seats left", "code": "sold_out", "correlationId": "…" }

{ "statusCode": 500, "message": "Internal server error", "correlationId": "…" }
```

- `message` is always one text, never a list. `errors` only when a field is to blame. The form shows it under that field.
- `code` is optional. Add it only when the client must **act** differently for two errors with the same status. Clients never compare the
  text of `message`.
- `correlationId` is also in the header `X-Request-Id`, and in every log line. The CMS shows it with a 500: "Something went wrong (ref
  0b0e4a52)".

### 13.2 The request id

```ts
// common/correlation.ts
import { AsyncLocalStorage } from 'node:async_hooks';
import { randomUUID } from 'node:crypto';
import type { NextFunction, Request, Response } from 'express';

export const requestContext = new AsyncLocalStorage<{ correlationId: string }>();

/** Every request gets an id: in the answer's header, in errors, in every log line. */
export function correlation(req: Request, res: Response, next: NextFunction) {
  const sent = req.get('x-request-id');
  const correlationId = sent && /^[\w-]{8,64}$/.test(sent) ? sent : randomUUID(); // never log free text from outside
  res.setHeader('X-Request-Id', correlationId);
  requestContext.run({ correlationId }, next);
}
```

Proxy, API, jobs and outgoing calls carry the same id. Put it into the payload of a job, so its log lines can be found too.

### 13.3 The filter

```ts
// common/all-exceptions.filter.ts
import { ArgumentsHost, Catch, ExceptionFilter, HttpException, Logger } from '@nestjs/common';
import type { Request, Response } from 'express';
import { MulterError } from 'multer';
import { EntityNotFoundError, QueryFailedError } from 'typeorm';
import { databaseAnswer } from './database-answer';

export interface FieldError {
  field: string;
  message: string;
}
interface PublicError {
  status: number;
  message: string;
  errors?: FieldError[];
  code?: string;
  retryAfter?: number;
}

/** Unique and other rules by the name of the constraint. One line per rule that a person can break. */
export const CONSTRAINTS: Record<string, FieldError> = {
  uq_tours_slug_live: { field: 'slug', message: 'This address is already in use' },
  uq_staff_users_email: { field: 'email', message: 'This email is already in use' },
};

function fromDatabase(error: Error): PublicError | undefined {
  const answer = databaseAnswer(error); // the table of codes in section 6.7
  if (!answer) return undefined;
  const field = CONSTRAINTS[answer.constraint ?? ''];
  return {
    status: answer.status,
    message: field?.message ?? answer.message,
    errors: field && [field],
    retryAfter: answer.status === 503 ? 5 : undefined,
  };
}

export function toPublicError(error: unknown): PublicError {
  // Nest wraps the errors of the body parser, and their text quotes what was sent. Look at the original.
  if (error instanceof HttpException && (error.cause as { expose?: boolean } | undefined)?.expose)
    return toPublicError(error.cause);
  if (error instanceof HttpException) {
    const status = error.getStatus();
    const body = error.getResponse();
    const { message, errors, code } = (typeof body === 'string' ? { message: body } : body) as {
      message?: string | string[];
      errors?: FieldError[];
      code?: string;
    };
    // `Limits` of security.md puts the seconds here
    const wait = (error.cause as { retryAfter?: number } | undefined)?.retryAfter;
    if (status >= 500 && status !== 503) return { status, message: 'Internal server error' };
    const text = Array.isArray(message) ? message.join('. ') : (message ?? 'Request refused');
    return { status, message: text, errors, code, retryAfter: wait ?? (status === 503 ? 5 : undefined) };
  }
  if (error instanceof MulterError)
    return error.code === 'LIMIT_FILE_SIZE'
      ? { status: 413, message: 'The file is too large' }
      : { status: 400, message: 'The files cannot be accepted' };
  if (error instanceof EntityNotFoundError) return { status: 404, message: 'Not found' };
  if (error instanceof Error) {
    const known = fromDatabase(error);
    if (known) return known;
  }
  // body-parser and friends: `expose` means the sender's fault. Their own text quotes the input.
  const { expose, status } = (error ?? {}) as { expose?: boolean; status?: number };
  if (expose && status && status < 500)
    return {
      status,
      message:
        status === 413
          ? 'The request is too large'
          : status === 415
            ? 'Send the body as application/json'
            : 'The request body is not valid',
    };
  return { status: 500, message: 'Internal server error' };
}

@Catch()
export class AllExceptionsFilter implements ExceptionFilter {
  private readonly logger = new Logger('Exceptions');

  catch(error: unknown, host: ArgumentsHost) {
    const http = host.switchToHttp();
    const req = http.getRequest<Request>();
    const res = http.getResponse<Response>();
    const correlationId = String(res.getHeader('X-Request-Id') ?? '');
    const { status, message, errors, code, retryAfter } = toPublicError(error);
    // req.path has no query string, which can hold a name or an email.
    const line = `${req.method} ${req.path} ${status} [${correlationId}]`;

    if (status >= 500) this.logger.error(line, error instanceof Error ? error.stack : String(error));
    else if (error instanceof QueryFailedError)
      this.logger.warn(`${line} ${(error.driverError as { constraint?: string }).constraint ?? ''}`);

    // An export broke halfway. Cut the connection, or the half file looks complete.
    if (res.headersSent) return void res.destroy();
    if (retryAfter) res.setHeader('Retry-After', retryAfter);
    // With named limits the throttler sends Retry-After-minute and so on, which no client reads.
    const named = Object.entries(res.getHeaders())
      .filter(([name]) => name.startsWith('retry-after-'))
      .map(([, wait]) => Number(wait));
    if (status === 429 && named.length) res.setHeader('Retry-After', Math.max(...named));
    res
      .status(status)
      .setHeader('Cache-Control', 'no-store')
      .json({
        statusCode: status,
        message,
        ...(errors?.length && { errors }),
        ...(code && { code }),
        ...(correlationId && { correlationId }),
      });
  }
}
```

What it was tested with:

| Case | Answer |
|---|---|
| `throw new Error('secret path')` | 500, general text, the stack only in the log |
| Broken JSON, 200 kB body, form post | 400, 413, 415, without quoting the input |
| Duplicate slug | 409, with the field |
| Delete something in use, link to something missing | 409, 400 |
| NUL character, text too long for the column | 400 |
| Statement timeout, no free connection, database down | 503 with `Retry-After` |
| A CSV that breaks after half the rows | The connection is cut, so the browser reports a failed download |
| 429 with named limits, or with the seconds in `cause.retryAfter` (`Limits` of `security.md`) | One standard `Retry-After`, the longest |

- The mapping of `23505` is not a fallback, it is **the** check for uniqueness. Asking first and saving after lets two requests through.

## 14. Payloads

### 14.1 One class per direction

| Class | Holds | Never holds |
|---|---|---|
| `CreateTourDto` | What the client may set | `id`, dates, `createdBy`, role, totals, a status it may not choose |
| `UpdateTourDto` | `PartialType(CreateTourDto, { skipNullProperties: false })`, plus `updatedAt` where two people may edit: it is compared, never written | Fields that cannot change after creation: `OmitType` first |
| `TourQueryDto` | Extends `PageQueryDto` or `DayRangeQueryDto`, plus filters and `sort` | |
| `TourDto` | What a staff screen shows | Password hash, tokens, internal notes for others |
| `TourCardDto` | What a public list shows | Long text and fields the card does not draw |

Import `PartialType`, `PickType` and `OmitType` from `@nestjs/swagger`, not from `@nestjs/mapped-types`, or Swagger loses the fields.

**No default values in a create DTO.** Tested: with `isActive: boolean = true` in `CreateTourDto`, `PATCH { "title": "x" }` arrives as `{
"title": "x", "isActive": true }`. Changing a title publishes a hidden tour. The default belongs in the column, or in the service. Query
DTOs may have defaults, because nobody makes them partial.

### 14.2 Set it once

```ts
// common/validation.ts
import { ArgumentMetadata, BadRequestException, PipeTransform, ValidationError, ValidationPipe } from '@nestjs/common';
import type { FieldError } from './all-exceptions.filter';

/** Nested errors get a dotted path: items.0.quantity */
export function flattenErrors(errors: ValidationError[], parent = ''): FieldError[] {
  return errors.flatMap((e) => {
    const field = parent ? `${parent}.${e.property}` : e.property;
    return [
      ...Object.values(e.constraints ?? {}).map((message) => ({ field, message })),
      ...flattenErrors(e.children ?? [], field),
    ];
  });
}

export const validationPipe = () =>
  new ValidationPipe({
    whitelist: true,
    forbidNonWhitelisted: true,
    transform: true,
    stopAtFirstError: true, // one message per field is what a form can show
    exceptionFactory: (errors) =>
      new BadRequestException({ message: 'Validation failed', errors: flattenErrors(errors).slice(0, 50) }),
  });

// eslint-disable-next-line no-control-regex -- finding them is the point
const CONTROL = /[\u0000-\u0008\u000B\u000C\u000E-\u001F\u007F]/;
/** Zero-width space, direction marks and overrides, word joiner, BOM. Not U+200C/200D: Devanagari and emoji need them. */
const INVISIBLE = /[\u200B\u200E\u200F\u202A-\u202E\u2060-\u2064\u2066-\u2069\uFEFF]/g;

export function cleanText(value: unknown, key = ''): unknown {
  if (typeof value === 'string') {
    if (CONTROL.test(value)) throw new BadRequestException('Text must not contain control characters');
    return /password/i.test(key) ? value : value.normalize('NFC').replace(INVISIBLE, '');
  }
  if (Array.isArray(value)) return value.map((v) => cleanText(v, key));
  if (value && typeof value === 'object' && [Object.prototype, null].includes(Object.getPrototypeOf(value) as object | null))
    return Object.fromEntries(Object.entries(value).map(([k, v]) => [k, cleanText(v, k)]));
  return value;
}

/** Runs before the validation, on body, query and params. */
export class CleanTextPipe implements PipeTransform {
  transform(value: unknown, metadata: ArgumentMetadata) {
    return metadata.type === 'custom' ? value : cleanText(value);
  }
}
```

| Option | Without it |
|---|---|
| `whitelist` + `forbidNonWhitelisted` | Somebody sends `role: "admin"` or `price: 1` and it is saved. Typing mistakes pass in silence |
| `transform` | `@Transform`, `@Type` and the defaults of the query do nothing |
| **No** `enableImplicitConversion` | With it `"false"` becomes `true`, `""` becomes `0`, and an object becomes the text `"[object Object]"` |
| `stopAtFirstError` | Five messages for one empty field. With stacked decorators the **lowest** one speaks first, so put `@IsString()` at the bottom |

### 14.3 Rules per field

Ready-made decorators, so that every email in the project follows one rule:

```ts
// common/fields.ts
import { applyDecorators } from '@nestjs/common';
import { Transform } from 'class-transformer';
import {
  IsEmail,
  IsISO8601,
  IsNotEmpty,
  IsPhoneNumber,
  IsString,
  IsUrl,
  Matches,
  MaxLength,
  ValidateIf,
} from 'class-validator';

const onText = (change: (text: string) => unknown) =>
  Transform(({ value }: { value: unknown }) => (typeof value === 'string' ? change(value) : value));

/** Required text: trimmed, not blank. */
export const Text = (max: number) =>
  applyDecorators(
    onText((t) => t.trim()),
    IsString(),
    IsNotEmpty(),
    MaxLength(max),
  );

/** Text that may be cleared: "" becomes null. Put @IsOptional() beside it. */
export const ClearableText = (max: number) =>
  applyDecorators(
    onText((t) => t.trim() || null),
    IsString(),
    MaxLength(max),
  );

export const Email = () =>
  applyDecorators(
    onText((t) => t.trim().toLowerCase()),
    IsEmail(),
    MaxLength(254),
  );

/** +9779812345678. Spaces, dashes and brackets are removed first. */
export const Phone = () =>
  applyDecorators(
    onText((t) => t.replace(/[\s().-]/g, '')),
    IsPhoneNumber(),
  );

export const HttpsUrl = () =>
  applyDecorators(
    onText((t) => t.trim()),
    IsUrl({ protocols: ['https'], require_protocol: true, disallow_auth: true }),
    MaxLength(2048),
  );

export const Slug = () =>
  applyDecorators(Matches(/^[a-z0-9]+(-[a-z0-9]+)*$/, { message: 'Use small letters, numbers and dashes' }), MaxLength(120));

/** "1250.00": what numeric(12,2) holds, zero and up. */
export const Money = () => Matches(/^(0|[1-9]\d{0,9})(\.\d{1,2})?$/, { message: 'Use an amount such as 1250.00' });

/** 2027-03-01, and a day that exists. */
export const Day = () =>
  applyDecorators(Matches(/^\d{4}-\d{2}-\d{2}$/, { message: 'Use a date such as 2027-03-01' }), IsISO8601({ strict: true }));

/** 2027-03-01T09:30:00Z. The zone is required, or the server would guess it. */
export const Moment = () =>
  applyDecorators(
    Matches(/^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}(:\d{2}(\.\d{1,3})?)?(Z|[+-]\d{2}:\d{2})$/, {
      message: 'Use a time such as 2027-03-01T09:30:00Z',
    }),
    IsISO8601({ strict: true }),
  );

/** For query strings and multipart, where everything is text. Anything but true and false stays, and @IsBoolean() refuses it. */
export const TextToBoolean = () => onText((t) => (t === 'true' ? true : t === 'false' ? false : t));

/** ?status=pending,confirmed and ?status=pending&status=confirmed both give a list. */
export const TextToList = () =>
  onText((t) =>
    t
      .split(',')
      .map((s) => s.trim())
      .filter(Boolean),
  );

/** A JSON string inside multipart. Broken JSON stays text, and @IsObject() or @IsArray() refuses it. */
export const TextToJson = () =>
  onText((t) => {
    try {
      return JSON.parse(t) as unknown;
    } catch {
      return t;
    }
  });

/** May be missing, but null is refused. For fields of a PATCH whose column is NOT NULL. */
export const MayBeMissing = () => ValidateIf((_, value) => value !== undefined);
```

| Field | Use | Trap that was tested |
|---|---|---|
| Short text, required | `@Text(120)` | `@IsNotEmpty()` alone accepts `"   "` |
| Text that may be empty | `@IsOptional() @ClearableText(300)` | Both `""` and `null` in one column. Store only `null` |
| Long text | `@Text(20_000)` | Without a maximum one field fills the table |
| HTML from an editor | `@Text(50_000)`, then the allow-list of `cms.md`, "Rich text" | Cleaning only in the browser |
| Email | `@Email()` | Spaces and capitals make two accounts of one person |
| Phone | `@Phone()` | `@IsPhoneNumber()` without a country refuses numbers without `+`. Let the form add the code |
| Web address | `@HttpsUrl()` | `@IsUrl()` accepts `example.com` and `ftp://a.com`. `@HttpsUrl()` still accepts IP addresses: a server that opens it needs the check of `security.md`, "Outside requests: an address that came from a user (SSRF)" |
| Link inside the site | A pattern that starts with one `/` and has no `\` | `/\evil.com` opens another website in browsers |
| Slug | `@Slug()` | `a--b`, capitals, letters outside a-z. Make the slug on the server from the title when it is empty |
| Money | `@Money()`, a text | A number: `0.1 + 0.2` is not `0.3`. `@IsDecimal()` accepts `-1` |
| Quantity | `@IsInt() @Min(1) @Max(20)` | `@IsInt()` alone accepts `-1` and `1e21` |
| Percent, rating, latitude | `@IsNumber({ maxDecimalPlaces: 2 }) @Min(0) @Max(100)` | No range |
| A day | `@Day()` | `@IsDateString()` accepts `2026-02-30`, `2027` and `2027-W10` |
| A moment | `@Moment()` | `@IsDateString()` accepts a time without a zone, and the server guesses it |
| Clock time | `@Matches(/^([01]\d\|2[0-3]):[0-5]\d$/)` | |
| Fixed values | `@IsIn(TOUR_STATUS)` with an `as const` list | `@IsEnum()` with a number enum accepts `0` |
| Boolean in JSON | `@IsBoolean()` | |
| Boolean in a query or multipart | `@TextToBoolean() @IsBoolean()` | `@Type(() => Boolean)` turns `"false"` and `"0"` into `true` |
| Number in a query or multipart | `@Type(() => Number) @IsInt() @Min() @Max()` | `""` becomes `0`, `"0x10"` becomes `16`. The minimum catches the empty one |
| Id | `@IsUUID('all')`, in a path `ParseUUIDPipe` | The right shape does not mean it exists or is theirs |
| List of values | `@IsArray() @ArrayMaxSize(50) @ArrayUnique()` + `{ each: true }` on the rule | `{ each: true }` without `@IsArray()` accepts a single text where a list was meant |
| List of objects | `@IsArray() @ArrayMaxSize(50) @IsObject({ each: true }) @ValidateNested({ each: true }) @Type(() => ItemDto)` | Without `@IsObject` a list inside the list, `[[{…}]]`, passes |
| One object | `@IsObject() @ValidateNested() @Type(() => AddressDto)` | Without `@Type()` nothing inside it is checked, or all of it is refused |
| Free JSON | `@IsObject()`, then a schema per kind in the service, and a size limit | Saving whatever arrives |
| Password | `@IsString() @MinLength() @MaxLength(128)`, never trimmed or cleaned | |
| File | Not in the DTO. `security.md` and `cms.md`, "Upload and storage" | Trusting the name or `Content-Type` |

**Rules between fields** go in the service: end after start, `from` before `to`, at least one phone or email. So does everything that needs
the database: the category exists, the tour is active, the date is not full.

**Regex safety.** No nested repeats such as `(a+)+` on text from outside, and `MaxLength` on the same field. Never build a `RegExp` from
input.

### 14.4 Missing, null, empty

| Sent in a PATCH | Means |
|---|---|
| Field is missing | Leave it |
| `null` | Clear it. Only for a column that may be empty |
| `""` in a text that may be empty | Clear it, saved as `null` |
| `null` in a required field | 400. `skipNullProperties: false` does this. Without it `null` reaches the database |
| `[]` | Remove all |
| A list | Replaces the whole list, in one transaction |

- `@IsOptional()` lets `null` through as well as "missing". On a column that is `NOT NULL` use `@MayBeMissing()`, or put the field in the
  create DTO as required and let `PartialType` do it.
- Build the update from what is there: `dto[key] !== undefined`. Do not `Object.assign(entity, dto)`: with an ES2022 target every field of
  the class exists as `undefined` and wipes the loaded values.
- An empty PATCH `{}` is a 200 that changes nothing. Build no `UPDATE` without columns.

### 14.5 Clean text

`CleanTextPipe` runs before the rules, on every body, query and path value:

- **NUL and control characters are refused.** Postgres cannot store NUL and answers with an error.
- **Unicode NFC:** `é` can be one character or two. Without this the same name is two different names.
- **Invisible characters are removed**, so a "blank" name of zero-width spaces is blank, and nobody turns a text around with direction
  marks. U+200C and U+200D stay: Devanagari and emoji need them.
- `MaxLength` counts code points, as Postgres `varchar(n)` does. The family emoji counts as 7. A counter in a form must count the same way:
  `[...text].length`.
- Nest removes `__proto__`, `constructor` and `prototype` keys. Never merge a body into an object with your own deep merge.
- Escaping `<` when saving is wrong: it damages the text everywhere. Escape when showing (`security.md`).

### 14.6 Multipart, for forms that send file and text together

**A new project with a CMS** uploads first and then sends plain JSON (`cms.md`, "What the form sends"). For the other case:

- Every value is text. Objects and arrays travel as one JSON text: `@TextToJson() @IsArray() …`. Booleans need `@TextToBoolean()`.
- Each file has a partner field: `coverImage` (the file) and `coverImageUrl`. A new file wins, then the address. An empty address clears it.
  Neither one leaves it as it is.
- Save the row, then the file, and delete the replaced file after the commit. If a step fails, remove the new file. A nightly job deletes
  files that no row knows and that are older than a day.

### 14.7 What goes out

- An explicit mapping function, `toDto(row)`, names each field. A new column stays private until somebody adds it. `@Exclude()` works the
  other way round: forget it once and the hash is public.
- Select only those columns. A list never loads the long text.
- The same person may see different fields by role: two DTOs, not `if` in the client.

| Type | In JSON | Why |
|---|---|---|
| `numeric` | Text `"1250.00"` with `currency: "NPR"` beside it | `pg` gives text. A number loses digits. Convert only to show it |
| `bigint` | Text | `JSON.stringify(1n)` throws, and above 9,007,199,254,740,991 a number is wrong |
| `count(*)` | Number: write `count(*)::int` | `pg` gives text: `"5" + 1` is `"51"` |
| Moment | `2027-03-01T09:30:00.000Z`, always UTC | The client shows it in its zone |
| `date` | `"2027-03-01"` | `pg` turns a `date` into local midnight, and `toISOString()` shows the day before. Read it as text: `types.setTypeParser(1082, (v) => v)` |
| `NaN`, `Infinity` | Do not let it get there | They become `null` without a word |
| Enum | The word, `"pending"` | Not a number that nobody can read |

- **Computed on the server:** totals, "seats left", "can be cancelled" (`canCancel: true`). The client does not repeat the rule.
- **Large answers:** more than about 200 kB of JSON means paging, a smaller DTO or a file.

### 14.8 Never

`eval`, `new Function` or `require()` with input. `yaml.load` or XML with external entities on files from outside. Shell commands with
input: use `execFile` with a list. A file path from input: use a name you made, and check that `path.resolve` stays in the folder.

## 15. API documentation with Swagger

An endpoint that is not in Swagger is not finished. The docs come from the code, so they are written in the same commit.

### 15.1 Setup, envelopes, errors

```ts
// common/swagger.ts
import { applyDecorators, INestApplication, Type } from '@nestjs/common';
import {
  ApiExtraModels,
  ApiProperty,
  ApiPropertyOptional,
  ApiResponse,
  DocumentBuilder,
  getSchemaPath,
  OpenAPIObject,
  SwaggerModule,
} from '@nestjs/swagger';
import { PageMeta } from './pagination';
import { SESSION_COOKIE } from './sessions';

export const TAGS = {
  auth: '01. Auth',
  tours: '10. Tours',
  bookings: '20. Bookings',
  webhooks: '95. Webhooks',
  health: '99. Health',
} as const;

export class FieldErrorDto {
  @ApiProperty({ example: 'items.0.quantity' }) field!: string;
  @ApiProperty({ example: 'quantity must not be less than 1' }) message!: string;
}
export class ApiErrorDto {
  @ApiProperty({ type: 'integer', example: 400 }) statusCode!: number;
  @ApiProperty({ example: 'Validation failed' }) message!: string;
  @ApiPropertyOptional({ type: [FieldErrorDto] }) errors?: FieldErrorDto[];
  @ApiPropertyOptional({ example: 'sold_out' }) code?: string;
  @ApiPropertyOptional({ example: '0b0e4a52-8a4c-4f0a-9d3e-0f7f0d6f8f11' }) correlationId?: string;
}

/** Documents { data }, { data, meta } or { message, data } around any DTO. */
export function ApiData(model: Type, { list = false, message = false, status = 200, description = 'OK' } = {}) {
  const one = { $ref: getSchemaPath(model) };
  return applyDecorators(
    ApiExtraModels(model, PageMeta),
    ApiResponse({
      status,
      description,
      schema: {
        type: 'object',
        required: ['data', ...(list ? ['meta'] : []), ...(message ? ['message'] : [])],
        properties: {
          ...(message && { message: { type: 'string', example: 'Saved' } }),
          data: list ? { type: 'array', items: one } : one,
          ...(list && { meta: { $ref: getSchemaPath(PageMeta) } }),
        },
      },
    }),
  );
}

const WHY = {
  400: 'A field is missing or wrong',
  401: 'Not logged in',
  403: 'This role may not do it',
  404: 'Does not exist, or is not yours',
  409: 'Conflicts with what is there',
  413: 'Too large',
  415: 'Wrong type of body or file',
  422: 'The Idempotency-Key was used for another request',
  429: 'Too many requests. See Retry-After',
  503: 'Busy. Try again after Retry-After',
};
type Code = keyof typeof WHY;

/** @ApiErrors(400, 401, [409, 'The slug is taken']) */
export const ApiErrors = (...codes: (Code | [Code, string])[]) =>
  applyDecorators(
    ...codes.map((c) => {
      const [status, description] = Array.isArray(c) ? c : [c, WHY[c]];
      return ApiResponse({ status, description, type: ApiErrorDto });
    }),
  );

export function buildDocument(app: INestApplication): OpenAPIObject {
  return SwaggerModule.createDocument(
    app,
    new DocumentBuilder().setTitle('Project API').setVersion('1.0').addCookieAuth(SESSION_COOKIE).build(),
    { operationIdFactory: (controller, method) => `${controller.replace('Controller', '')}_${method}` },
  );
}

export function setupSwagger(app: INestApplication) {
  SwaggerModule.setup('api/docs', app, buildDocument(app), {
    jsonDocumentUrl: 'api/docs/json',
    swaggerOptions: { tagsSorter: 'alpha', operationsSorter: 'alpha', persistAuthorization: true },
  });
}
```

Turn it on with `SWAGGER_ENABLED`, a real boolean from the env schema (the text `"false"` counts as on). On locally and in staging, off in
production unless it is behind a login. The login is the session cookie, so the docs use `addCookieAuth` with the name from `security.md`,
"Sessions".

### 15.2 Ascending order

Swagger UI sorts groups by their text, so **every tag starts with a two-digit number**. Number them in the order a new developer would use
the API. Inside a group, endpoints sort by path.

| Tag | Holds |
|---|---|
| `01. Auth` | Login, logout, refresh, me |
| `02. Users` | Staff and roles |
| `03. Pages` … | One per module, in the order of the CMS menu |
| `90. Public forms` | Contact, booking, newsletter |
| `98. Uploads`, `99. Health` | Shared pieces |

- All tags are in one constant. Controllers use it and never type the text. Always two digits: without the zero, `10` sorts before `2`.
- Leave gaps between groups, so a new module does not renumber the others.

### 15.3 What every endpoint has

```ts
@Post()
@Roles('admin', 'editor')
@ApiCookieAuth()
@ApiOperation({ summary: 'Create a tour', description: 'Starts hidden. Fills the slug from the title when it is empty.' })
@ApiData(TourDto, { status: 201, message: true, description: 'Created' })
@ApiErrors(400, 401, 403, [409, 'The slug is taken'])
create(@Body() dto: CreateTourDto) {
  return this.tours.create(dto);
}
```

| Needs | Rule |
|---|---|
| Tag | From `TAGS` |
| Summary | Starts with a verb, says what it does in plain words |
| Description | Only side effects and surprises: sends an email, starts hidden, needs `Idempotency-Key` |
| Request | A DTO class. Every field has `@ApiProperty` with an **example** and its limits |
| Success | `@ApiData(Dto)`, the real shape with `data`. 204 has `@ApiNoContentResponse()` |
| Errors | `@ApiErrors(...)`: each code from the endpoint sheet |
| Login | `@ApiCookieAuth()` on guarded routes. Public routes have none |
| Enum | `@ApiProperty({ enum: TOUR_STATUS, enumName: 'TourStatus' })`. Without `enumName` the client gets the same type many times |
| Field that may be null | `nullable: true` **and** `type: String`, or it is documented as an object |
| File in | `@ApiConsumes('multipart/form-data')`, and `{ type: 'string', format: 'binary' }` on the field |
| File out | `@ApiProduces('text/csv')` and `@ApiOkResponse({ schema: { type: 'string', format: 'binary' } })` |
| Header | `@ApiHeader({ name: 'Idempotency-Key', required: true })` |
| Not for people | `@ApiExcludeController()` on webhooks and health |

Examples are realistic (`"Everest Base Camp"`, not `"string"`) and never real customer data. The CLI plugin of `@nestjs/swagger` can fill
types and limits, but not examples: with `@Text()` and the other own decorators write `@ApiProperty` yourself.

### 15.4 A test that keeps the docs complete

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
      if (!ok || (ok[0] !== '204' && !(ok[1] && 'content' in ok[1] && ok[1].content)))
        gaps.push(`${at}: no success response type`);
    }
  }
  return gaps;
}

it('documents every endpoint', () => {
  expect(findSwaggerGaps(buildDocument(app))).toEqual([]);
});
```

### 15.5 A typed client from the docs

The frontend and the CMS do not write API types by hand. They come from the JSON, and a renamed field becomes a type error.

```bash
curl -s http://localhost:8000/api/docs/json -o openapi.json
pnpm dlx openapi-typescript openapi.json -o src/lib/api-schema.d.ts
```

```ts
import createClient from 'openapi-fetch';
import type { components, paths } from './api-schema';

export type Tour = components['schemas']['TourDto'];
export const api = createClient<paths>({ baseUrl: import.meta.env.VITE_API_URL, credentials: 'include' });

const { data, error } = await api.GET('/api/v1/tours', { params: { query: { page: 1, limit: 20 } } });
```

- `createClient` is the smallest client (Next.js reads its own env variable). RTK Query or an own fetch wrapper can use the same types.
- Commit the generated file. CI generates it again and fails when `git diff --exit-code` shows a difference.
- This works only when `@ApiData` tells the truth. The contract check of section 28.5 proves it.

## 16. Idempotency keys and status moves

People click twice, phones lose the network after the server has finished, and proxies and jobs try again. Every write must survive it.

| Kind of write | Protection |
|---|---|
| Set a value (`PATCH`, `PUT`) | Safe by itself |
| Create with a natural key (slug, email) | Unique index, 409 |
| **Create a booking, order or payment** | `Idempotency-Key`, below |
| Newsletter sign-up | `ON CONFLICT DO NOTHING`, and the same friendly answer |
| Contact form | The button is off while it sends, plus the same key |
| Change of a status | Section 16.2 |
| Webhook, job | The id of the event, sections 17 and 19 |

### 16.1 Idempotency-Key

The client makes the key when the form opens (section 6.6), not when the button is clicked: then every click has its own.

| Way | Use it when |
|---|---|
| A unique `request_id` column on the row itself (section 6.6) | Default. One endpoint creates one kind of row |
| The table below, with a stored answer | Payments, several endpoints that need it, one request that creates several things, or the answer cannot be built again from the row |

```sql
CREATE TABLE idempotency_keys (
  scope        varchar(60)  NOT NULL,   -- 'bookings.create', with the user id when there is one
  key          varchar(100) NOT NULL,
  request_hash char(64)     NOT NULL,
  response     jsonb,
  created_at   timestamptz(3) NOT NULL DEFAULT now(),
  PRIMARY KEY (scope, key)
);
```

```ts
// common/idempotency.ts
import { BadRequestException, Injectable, UnprocessableEntityException } from '@nestjs/common';
import { createHash } from 'node:crypto';
import { DataSource, EntityManager } from 'typeorm';

@Injectable()
export class IdempotencyService {
  constructor(private readonly db: DataSource) {}

  /**
   * The key and the work are saved in one transaction. A second request with the same key waits at the INSERT until the
   * first is done, and then gets its answer. If the first failed, its key is gone too and the second does the work.
   */
  once<T>(scope: string, header: string | undefined, payload: unknown, work: (m: EntityManager) => Promise<T>): Promise<T> {
    const key = header?.replace(/^"|"$/g, ''); // the draft standard puts it in quotes, most clients do not
    if (!key || !/^[\w-]{16,100}$/.test(key))
      throw new BadRequestException('Send an Idempotency-Key header, such as a new UUID');
    const hash = createHash('sha256').update(JSON.stringify(payload)).digest('hex');
    return this.db.transaction(async (m) => {
      const mine: unknown[] = await m.query(
        `INSERT INTO idempotency_keys (scope, key, request_hash) VALUES ($1, $2, $3) ON CONFLICT DO NOTHING RETURNING key`,
        [scope, key, hash],
      );
      if (!mine.length) {
        const [first] = await m.query(`SELECT request_hash, response FROM idempotency_keys WHERE scope = $1 AND key = $2`, [
          scope,
          key,
        ]);
        if (first.request_hash !== hash)
          throw new UnprocessableEntityException('This Idempotency-Key was used for another request');
        return first.response as T;
      }
      const response = await work(m);
      await m.query(`UPDATE idempotency_keys SET response = $3 WHERE scope = $1 AND key = $2`, [
        scope,
        key,
        JSON.stringify(response),
      ]);
      return response;
    });
  }
}
```

```ts
const answer = await this.once.once('bookings.create', key, dto, async (m) => {
  // every query in here uses m, the transaction
  await this.departures.takeSeats(m, dto.departureId, dto.seats); // the UPDATE of section 6.5. Throws 409 sold_out
  const booking = await this.insert(m, dto);
  await this.outbox.add(m, 'email.booking-received', { bookingId: booking.id }, { dedupeKey: `booking-received:${booking.id}` });
  return { data: toDto(booking) };
});
```

Tested with real connections: 20 requests at once with one key make **one** booking and 20 equal answers. 20 different keys for 4 free seats
make 4 bookings and 16 times 409.

- Missing key: 400. Same key with another body: 422. These are the codes of the IETF draft.
- Only success is stored. After a 409 or a 500 the same key may try again.
- **No call to another service inside `work`.** The transaction would stay open. Save the order first, then call the provider with the order
  id as **its** idempotency key.
- `response` can hold personal data. Delete rows older than 48 hours each night.
- With a login, the user id is part of `scope`. Otherwise somebody who knows a key could read the answer of another person.

### 16.2 Statuses and their moves

Draw it before the code. Every status answers: who sets it, what may follow, who gets an email, what happens with seats and money.

```ts
export type BookingStatus = 'pending' | 'confirmed' | 'cancelled' | 'completed' | 'expired';

/** From -> to. What is not here is not allowed. */
export const BOOKING_MOVES: Record<BookingStatus, readonly BookingStatus[]> = {
  pending: ['confirmed', 'cancelled', 'expired'],
  confirmed: ['cancelled', 'completed'],
  cancelled: [],
  completed: [],
  expired: [],
};

/** Checks and changes in one statement, so two people cannot both win. */
export async function moveBooking(m: EntityManager, id: string, to: BookingStatus, by: string | null) {
  const from = Object.entries(BOOKING_MOVES)
    .filter(([, next]) => next.includes(to))
    .map(([status]) => status);
  const [rows] = await m.query(
    `UPDATE bookings SET status = $2, updated_at = now() WHERE id = $1 AND status = ANY($3) RETURNING id, status`,
    [id, to, from],
  );
  if (!rows.length) {
    const [now] = await m.query(`SELECT status FROM bookings WHERE id = $1`, [id]);
    if (!now) throw new NotFoundException('Booking not found');
    throw new ConflictException(
      now.status === to ? `This booking is already ${to}` : `A ${now.status} booking cannot become ${to}`,
    );
  }
  await m.query(`INSERT INTO booking_events (booking_id, status, created_by) VALUES ($1, $2, $3)`, [id, to, by]);
  return rows[0] as { id: string; status: BookingStatus };
}
```

- The status is never a field of an update DTO. Each move has its own endpoint: `/confirm`, `/cancel`. Each has its own rights and effects.
- Only one request wins the `UPDATE`. Tested: 5 cancels at the same time give one 200 and four 409. So the caller gives the seats back right
  after `moveBooking`, in the same transaction, and it happens once.
- `booking_events` keeps who and when for every move. Staff will ask.
- A `CHECK` in the table holds the list of allowed words.
- Things that expire (an unpaid hold after 15 minutes) have `expires_at`. Everything that counts free places treats a past one as free **at
  once**. A job, and the next booking just before it inserts, move it to `expired`.

## 17. Payments and webhooks

### 17.1 The flow

```text
1. POST /bookings/public    order saved as "pending", price from the database, hold until 15 min    (16.1)
2. API -> provider          create checkout: amount, currency, order id, idempotency key = order id
3. Browser -> provider      card data goes only there. It never touches our server or logs
4. provider -> webhook      signature, save the event, 200. A job then checks and marks "paid"        (17.2)
5. Browser -> return page   asks GET /bookings/public/:reference/status until it is final. It never marks anything as paid
6. Each night               reconciliation compares both sides                                        (17.4)
```

- **The server decides the amount**, from ids and quantities. Prices, tax and discount are copied to the order, so a later price change does
  not change history.
- Amounts are minor units for most providers: 1250.00 is `125000`. JPY has no minor units: 1250 stays `1250`. Convert with one tested
  function (section 10.3): `19.99 * 100` is 1998.9999999999998, so round. Providers also have a smallest amount, about 0.50 USD: check it
  before the checkout.
- **Paid needs all of these:** right signature, order exists, amount and currency are equal, live mode in production, status allows the
  move.
- The customer may close the tab before the return page. The webhook alone must be enough. Page and webhook may both call the same
  `markPaid(orderId)`, which works once.
- Money that arrives after the hold ended: if seats are free, confirm. If not, refund and tell both sides. Decide it before launch.
- Bank transfers and wallets finish later: "completed" is not always "paid". Handle succeeded, failed and expired as events of their own.
- **Refunds** are rows: amount, reason, who, provider id. Their sum never passes the paid sum, checked under a lock on the order. Only some
  roles.
- **Disputes** have a deadline. The event creates a task and an email for the owner.
- **Keys:** restricted to what the app does, separate for test and live, and each webhook has its own secret.
- **Try in test mode:** paid, declined, 3-D Secure, tab closed after paying, double click, timeout, partial refund, dispute, hold ended
  before the money came.
- Some local wallets have no webhook, only a redirect with a code. Then the server asks the provider's "look up" endpoint before it believes
  anything, and a job asks again for orders that stay pending.

### 17.2 Receiving a webhook

```ts
// payments/webhook.controller.ts
const TOLERANCE_SECONDS = 300;

/** Header: t=<unix seconds>,v1=<hex hmac of "t.body">, possibly several v1 while the secret is being changed. */
export function isSigned(raw: Buffer, header: string, secret: string, now = Date.now()): boolean {
  const parts = header.split(',').map((p) => p.trim().split('=', 2));
  const time = Number(parts.find(([k]) => k === 't')?.[1]);
  if (!Number.isInteger(time) || Math.abs(now / 1000 - time) > TOLERANCE_SECONDS) return false;
  const expected = createHmac('sha256', secret).update(`${time}.`).update(raw).digest();
  return parts.some(([k, v = '']) => {
    const given = Buffer.from(v, 'hex');
    return k === 'v1' && given.length === expected.length && timingSafeEqual(given, expected);
  });
}

@ApiExcludeController() // only the provider calls it
@Public() // the signature is the login
@Controller({ path: 'webhooks', version: '1' })
export class WebhookController {
  constructor(
    private readonly db: DataSource,
    private readonly outbox: OutboxService,
    private readonly config: ConfigService<Env, true>,
  ) {}

  @Post('payments')
  @HttpCode(200)
  async payments(@RawBody() raw: Buffer | undefined, @Headers('payment-signature') signature = '') {
    const secret = this.config.get('PAYMENT_WEBHOOK_SECRET', { infer: true });
    if (!secret || !raw || !isSigned(raw, signature, secret)) throw new BadRequestException('Wrong signature');
    const event = JSON.parse(raw.toString('utf8')) as { id: string; type: string };
    // Save and answer. The work happens in the background, and the same event twice adds nothing.
    await this.outbox.add(this.db.manager, 'payment.event', event, { dedupeKey: `payment:${event.id}` });
    void this.outbox.drain();
    return { data: { received: true } };
  }
}
```

- **Use the provider's own library when it has one** (`stripe.webhooks.constructEvent(raw, header, secret)`). The code above is the same
  check for providers without one. A provider that sends time and
  signature in two headers: read both there, the rest stays the same.
- The signature is over the **raw bytes**. `rawBody: true` in `main.ts` keeps them. `JSON.stringify(req.body)` gives other bytes.
- Tested: right signature 200, the same event twice is one job, 400 seconds old, one changed byte, empty and broken header are all 400.
- Answer in under a second. Slow handlers look like failures, and the provider sends again. Stripe tries for up to three days.
- **Order is not guaranteed.** The job fetches the current state from the provider, or only makes moves that section 16.2 allows.
- No login, tight rate limit or redirect on this route. A 301 counts as failure. `csrf()` lets it through, because it has no `Origin` and no
  cookie (tested).
- The clock of the server runs with NTP. Five minutes off, and every signature is refused.
- The job writes the event id into `payment_events` (section 6.6) in the transaction that marks the order as paid. The `dedupe_key` only
  keeps the queue clean: `done` rows are deleted after 30 days.
- Subscribe only to the events you handle. An unknown type is a 200 and is ignored.
- One secret per environment. While a secret is changed the header holds two signatures, and one match is enough.

### 17.3 Sending webhooks to others

Per subscriber a secret, the same signature header, the outbox for retries, a list of deliveries with "send again", and off after a week of
failures with an email. The address comes from a user: block private networks (`security.md`, "Outside requests: an address that came from
a user (SSRF)") and do not follow
redirects.

### 17.4 Reconciliation

A job each night reads the payments of the last 3 days from the provider, page by page, and compares them with the orders.

| Found | Do |
|---|---|
| Paid there, pending here | Run `markPaid`, and warn: a webhook was missed |
| Paid here, unknown there | Alert a person. Never fix it by code |
| Other amount or currency | Alert a person |
| Refunded there, not here | Save the refund row |
| Pending on both sides for more than a day | Expire, give the seats back |

## 18. Calling another service

### 18.1 The one way to call

Email, payment, maps, SMS, captcha, exchange rates: each has one file, `modules/<name>/<name>.client.ts`, and nobody else calls `fetch`.

```ts
// common/outside.ts
import { setTimeout as sleep } from 'node:timers/promises';

export class OutsideError extends Error {
  constructor(
    readonly service: string,
    readonly status: number | undefined,
    readonly canRetry: boolean,
    options?: ErrorOptions,
  ) {
    super(`${service} ${status ?? 'did not answer'}`, options); // no address and no body: they hold keys and personal data
  }
}

interface Options extends Omit<RequestInit, 'signal'> {
  service: string;
  timeoutMs?: number;
  /** Tries in total. More than 1 only for reads, or for writes that carry an idempotency key. */
  tries?: number;
  maxBytes?: number;
}

const TEMPORARY = new Set([408, 425, 429, 500, 502, 503, 504]);

/** Full jitter: a random wait up to 0.3 s, 0.6 s, 1.2 s … Without the randomness all clients come back together. */
export const backoffMs = (attempt: number, base = 300, max = 10_000) =>
  Math.random() * Math.min(max, base * 2 ** (attempt - 1));

/** The one way to call another server. */
export async function callOutside(
  url: string | URL,
  { service, timeoutMs = 5000, tries = 1, maxBytes = 1_000_000, ...init }: Options,
): Promise<unknown> {
  for (let attempt = 1; ; attempt++) {
    let failure: OutsideError;
    let wait = backoffMs(attempt);
    try {
      const res = await fetch(url, { redirect: 'manual', ...init, signal: AbortSignal.timeout(timeoutMs) });
      if (res.ok) return JSON.parse(await readText(res, maxBytes)) as unknown;
      await res.body?.cancel(); // gives the connection back
      failure = new OutsideError(service, res.status, TEMPORARY.has(res.status));
      const asked = Number(res.headers.get('retry-after')) * 1000;
      if (asked > 0) wait = Math.min(asked, 10_000);
    } catch (cause) {
      // Broken JSON will be broken again. Everything else is the network or the timeout.
      failure = new OutsideError(service, undefined, !(cause instanceof SyntaxError) && !(cause instanceof RangeError), {
        cause,
      });
    }
    if (!failure.canRetry || attempt >= tries) throw failure;
    await sleep(wait);
  }
}

async function readText(res: Response, maxBytes: number) {
  const chunks: Uint8Array[] = [];
  let size = 0;
  for await (const chunk of res.body ?? []) {
    size += chunk.byteLength;
    if (size > maxBytes) throw new RangeError('Answer too large');
    chunks.push(chunk);
  }
  return Buffer.concat(chunks).toString('utf8');
}
```

- **Timeout** 5 s for a call that a person waits for, 30 s in a job. `fetch` alone waits for minutes.
- **Try again** only reads, or writes with an idempotency key, and only for temporary failures. A 400 stays a 400. In a request at most 2
  tries, or the person waits too long. In a job let the outbox do it.
- Retries on one level only. Three tries in the client, three in the service and three in the job are 27 calls to a server that is ill.
- **Check the answer.** It is input from outside: read the 3 fields you need, check type and length, and treat the rest as unknown. A `200`
  with `{}` must not overwrite good data.
- Redirects are not followed, the answer has a maximum size, and errors never hold the address or the body: they have keys in them.
- Test keys everywhere but in production. A key only in the server's env.

### 18.2 When it is down

Decide for each service and write it in `architecture.md`, "External services":

| Service | When it fails |
|---|---|
| Email, SMS, chat, analytics | The request succeeds. The job tries again |
| Payment | 503 "Payment is not available right now". The order stays pending, nothing is lost |
| Captcha | Forms: let it through with a tighter rate limit, or refuse with a clear text. Choose, and write it down |
| Exchange rate, weather, map | Last good value from the table, with its date. After a day show nothing |
| Object storage | 503, and no row without its file |
| AI | The feature says that it is not available. The rest works |

### 18.3 Many calls: a limit, never a loop

```ts
// common/map-limit.ts
/** Runs `work` for every item, at most `limit` at a time. One failure does not stop the others. Results keep the order. */
export async function mapLimit<T, R>(
  items: readonly T[],
  limit: number,
  work: (item: T, index: number) => Promise<R>,
): Promise<PromiseSettledResult<R>[]> {
  const results: PromiseSettledResult<R>[] = new Array(items.length);
  let next = 0;
  const lane = async () => {
    while (next < items.length) {
      const i = next++;
      try {
        results[i] = { status: 'fulfilled', value: await work(items[i]!, i) };
      } catch (reason) {
        results[i] = { status: 'rejected', reason };
      }
    }
  };
  await Promise.all(Array.from({ length: Math.min(limit, items.length) }, lane));
  return results;
}
```

| Case | Do |
|---|---|
| Two or three calls that do not depend on each other | `Promise.all([a(), b()])`. One failure fails all |
| The page should appear even if one fails | `Promise.allSettled` |
| The service has a batch endpoint | One call with 100 ids. Always look for it first |
| Many items | `mapLimit(items, 5, work)`, in a job |
| Each call needs the answer of the one before | `for … await` is right here. Say so in a comment |
| Database queries | Not parallel either: one query with `= ANY($1)`. A pool of 10 is empty after 10 |

`await` in a loop of 100 calls of 200 ms is 20 seconds. `Promise.all` over 1000 items is 1000 connections at once, and a block from the
other side. Inside a transaction there is one connection, so `Promise.all` does not make its queries faster.

### 18.4 Circuit breaker

Add it when a service that people wait for has failed for minutes and every request waited for the timeout. Not before.

```ts
/** After `limit` failures in a row nobody waits for the timeout any more. After `pauseMs` one call tries again. */
export function breaker(limit = 5, pauseMs = 30_000) {
  let failures = 0;
  let openUntil = 0;
  return async <T>(work: () => Promise<T>): Promise<T> => {
    if (failures >= limit) {
      if (Date.now() < openUntil) throw new OutsideError('breaker', undefined, true);
      openUntil = Date.now() + pauseMs; // this call is the test, the others keep being refused
    }
    try {
      const result = await work();
      failures = 0;
      return result;
    } catch (error) {
      if (++failures >= limit) openUntil = Date.now() + pauseMs;
      throw error;
    }
  };
}
```

One `const mapsBreaker = breaker()` per service, and `mapsBreaker(() => callOutside(…))`. It lives in one process, which is good enough.

## 19. Work in the background

### 19.1 What goes there

| In the request | In a job |
|---|---|
| Needed for the answer, under 500 ms | Email, SMS, calls that may fail, PDF, large export and import, image sizes, refreshing the site, anything over a second |

`void sendEmail()` after the answer is not a job: a restart loses it, and nobody knows.

### 19.2 The outbox

The job is a row, written in **the same transaction** as the change. No booking without its email, and no email for a booking that was
rolled back. Postgres is enough for this: no Redis needed.

```sql
CREATE TABLE outbox (
  id          uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  type        varchar(60)  NOT NULL,                -- 'email.booking-received'
  payload     jsonb        NOT NULL,                -- ids, not whole records: the handler reads the newest state
  dedupe_key  varchar(200) UNIQUE,                  -- the same key again adds nothing
  status      varchar(10)  NOT NULL DEFAULT 'queued' CHECK (status IN ('queued', 'done', 'dead')),
  attempts    int          NOT NULL DEFAULT 0,
  run_at      timestamptz(3) NOT NULL DEFAULT now(),  -- also for "tomorrow at 9"
  last_error  varchar(300),
  created_at  timestamptz(3) NOT NULL DEFAULT now(),
  finished_at timestamptz(3)
);
CREATE INDEX idx_outbox_due ON outbox (run_at, id) WHERE status = 'queued';
```

```ts
// jobs/outbox.ts
import { Injectable, Logger, OnApplicationBootstrap, OnModuleDestroy } from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import { DataSource, EntityManager } from 'typeorm';
import type { Env } from '../config/env';

export interface Job {
  id: string;
  type: string;
  payload: Record<string, unknown>;
  attempts: number;
}
type Handler = (job: Job) => Promise<void>;
/** Throw this when trying again cannot help, such as an address that does not exist. */
export class PermanentError extends Error {}

const POLL_MS = 5000;
const LEASE_MINUTES = 5; // longer than the slowest job, or a second worker takes it too
const MAX_TRIES = 6; // about 1, 2, 4, 8 and 16 minutes apart
const PARALLEL = 5;

@Injectable()
export class OutboxService implements OnApplicationBootstrap, OnModuleDestroy {
  private readonly logger = new Logger('Outbox');
  private readonly handlers = new Map<string, Handler>();
  private timer?: NodeJS.Timeout;
  private running?: Promise<void>;
  private stopping = false;

  constructor(
    private readonly db: DataSource,
    private readonly config: ConfigService<Env, true>,
  ) {}

  /** A module registers its handler in onModuleInit. */
  handle(type: string, handler: Handler) {
    this.handlers.set(type, handler);
  }

  /** In the transaction of the change it belongs to: both are saved, or neither. `dedupeKey` makes a second add do nothing. */
  async add(m: EntityManager, type: string, payload: object, { dedupeKey = null as string | null, runAt = new Date() } = {}) {
    await m.query(
      `INSERT INTO outbox (type, payload, dedupe_key, run_at) VALUES ($1, $2, $3, $4) ON CONFLICT (dedupe_key) DO NOTHING`,
      [type, JSON.stringify(payload), dedupeKey, runAt],
    );
  }

  onApplicationBootstrap() {
    if (!this.config.get('WORKER_ENABLED', { infer: true })) return;
    this.timer = setInterval(() => void this.drain(), POLL_MS);
  }

  async onModuleDestroy() {
    this.stopping = true;
    clearInterval(this.timer);
    await this.running; // the jobs in hand finish. The rest waits in the table
  }

  /** Call it after a commit to send at once. The timer catches what is left, also after a crash. */
  drain(): Promise<void> {
    return (this.running ??= this.work()
      .catch((error) => this.logger.error('The worker stopped for now', error))
      .finally(() => (this.running = undefined)));
  }

  private async work() {
    while (!this.stopping) {
      const jobs = await this.take();
      if (!jobs.length) return;
      await Promise.all(jobs.map((job) => this.run(job)));
    }
  }

  /** SKIP LOCKED: two workers never take the same row. The new run_at is the lease: a job whose process died comes back. */
  private async take(): Promise<Job[]> {
    const [rows] = await this.db.query(
      `UPDATE outbox SET attempts = attempts + 1, run_at = now() + $1 * interval '1 minute'
        WHERE id IN (SELECT id FROM outbox WHERE status = 'queued' AND run_at <= now()
                     ORDER BY run_at, id LIMIT $2 FOR UPDATE SKIP LOCKED)
        RETURNING id, type, payload, attempts`,
      [LEASE_MINUTES, PARALLEL],
    );
    return rows;
  }

  private async run(job: Job) {
    try {
      if (job.attempts > MAX_TRIES) throw new PermanentError('The process died on every try');
      const handler = this.handlers.get(job.type);
      if (!handler) throw new PermanentError(`No handler for ${job.type}`);
      await handler(job);
      await this.finish(job, `status = 'done', finished_at = now(), last_error = NULL`);
    } catch (error) {
      const text = error instanceof Error ? error.message.slice(0, 300) : 'unknown';
      if (error instanceof PermanentError || job.attempts >= MAX_TRIES) {
        await this.finish(job, `status = 'dead', finished_at = now(), last_error = $3`, text);
        this.logger.error('job is dead', { id: job.id, type: job.type, attempts: job.attempts, error: text }); // alert on this line
      } else {
        const seconds = 60 * 2 ** (job.attempts - 1) * (0.5 + Math.random() / 2);
        await this.finish(job, `run_at = now() + $4 * interval '1 second', last_error = $3`, text, seconds);
        this.logger.warn('job failed, will retry', { id: job.id, type: job.type, attempts: job.attempts, error: text });
      }
    }
  }

  /** `attempts` is part of the key: a worker whose lease ran out must not overwrite the work of the next one. */
  private finish(job: Job, set: string, ...more: unknown[]) {
    return this.db.query(`UPDATE outbox SET ${set} WHERE id = $1 AND attempts = $2 AND status = 'queued'`, [
      job.id,
      job.attempts,
      ...more,
    ]);
  }
}
```

```ts
onModuleInit() {
  this.outbox.handle('email.booking-received', async (job) => {
    const booking = await this.bookings.forEmail(String(job.payload.bookingId));
    if (!booking || booking.status === 'cancelled') return; // the world has moved on
    await this.mailer.send({ id: job.id, ...bookingReceived(booking) });
  });
}
```

Tested on PostgreSQL 18: two workers at once, 50 jobs, each ran exactly once. A rolled-back transaction leaves no job. A failure waits and
tries again, six failures are `dead`, a `PermanentError` is `dead` at once. A job whose process died comes back after the lease.

### 19.3 Rules for handlers

- **It can run twice.** The process may die after the email and before `done`. So: check the state first, use a stable message id, write
  with `ON CONFLICT`, give the provider the job id as its idempotency key.
- It checks at run time whether it still makes sense: no reminder for a cancelled booking.
- It has timeouts, and they are shorter than the lease.
- Order is not promised. If B needs A, then A adds B at its end.
- Long work is cut into pieces: each job does 500 rows and adds the next one with the last id.
- **Dead jobs are looked at.** The dashboard shows their number, staff see them in plain words with "Try again" (`status = 'queued'`,
  `attempts = 0`), and more than 0 raises an alert.
- Delete `done` rows after 30 days.

### 19.4 Cron

```ts
@Cron('0 9 * * *', { name: 'reminders', timeZone: 'Asia/Kathmandu', waitForCompletion: true })
async reminders() {
  const today = new Date().toLocaleDateString('en-CA', { timeZone: 'Asia/Kathmandu' }); // 2027-03-01
  await oncePerSlot(this.db, 'reminders', today, () => this.sendReminders());
}
```

```sql
CREATE TABLE job_runs (
  name        varchar(60) NOT NULL,
  slot        varchar(40) NOT NULL,   -- '2027-03-01', or '2027-03-01T09:15' for a job that runs more often
  started_at  timestamptz(3) NOT NULL DEFAULT now(),
  finished_at timestamptz(3),
  failed_at   timestamptz(3),
  PRIMARY KEY (name, slot)
);
```

```ts
// jobs/once-per-slot.ts
import { Logger } from '@nestjs/common';
import type { DataSource } from 'typeorm';

/**
 * Every instance runs the cron, one of them wins the row. The table also shows when each job ran last.
 * `slot` is the planned time and not "now": the clocks of two servers differ a little.
 */
export async function oncePerSlot(db: DataSource, name: string, slot: string, work: () => Promise<void>): Promise<boolean> {
  const won: unknown[] = await db.query(
    `INSERT INTO job_runs (name, slot) VALUES ($1, $2) ON CONFLICT DO NOTHING RETURNING name`,
    [name, slot],
  );
  if (!won.length) return false;
  try {
    await work();
    await db.query(`UPDATE job_runs SET finished_at = now() WHERE name = $1 AND slot = $2`, [name, slot]);
  } catch (error) {
    await db.query(`UPDATE job_runs SET failed_at = now() WHERE name = $1 AND slot = $2`, [name, slot]);
    new Logger('Cron').error(`${name} ${slot} failed`, error instanceof Error ? error.stack : String(error));
  }
  return true;
}
```

- Always a `timeZone`. Servers run in UTC.
- Even with one server a deploy runs two copies for a moment. `oncePerSlot` is the guard. PM2 cluster mode and two containers are the usual
  reason for four equal reminders.
- **Ask what is due, not what is now:** `WHERE remind_at <= now() AND reminded_at IS NULL`. If the server was down at 09:00, the next run
  catches up. A run every 5 to 15 minutes is easier to get right than one moment per day.
- The cron only finds the work and adds jobs. The outbox does it, with retries.
- A job that must not be missed pings a monitor at its end (healthchecks.io or similar). No ping raises the alarm. No error appears when a
  job simply never starts.
- Not between 00:00 and 03:00 local time in countries with summer time: that hour is missing or comes twice.

| Common jobs | How often |
|---|---|
| Expire unpaid holds | 1 minute |
| Publish what is scheduled | 1 minute |
| Reminders | 15 minutes |
| Delete old sessions, codes, idempotency keys, done jobs, orphan files | Night |
| Payment reconciliation | Night |
| Delete personal data after its time | Night |
| Digest or report by email | Morning, local time |

Deletes run in batches of 1000 to 5000 rows, so that no lock lasts long.

### 19.5 Work that a person waits for

`POST /exports` answers **202** with `{ data: { id, status: "queued" } }`. The screen asks `GET /exports/:id` every 2 seconds: `{ status:
"running", done: 4200, total: 10000 }`, then `{ status: "done", url }`, or `failed` with a text.

- The job writes its progress at most once a second or every 500 rows, in a statement of its own, not inside the big transaction.
- The person may leave the page. The result stays under "Exports" for 24 hours, and an email says that it is ready.
- Only the person who started it may read it. One running export per person.

### 19.6 Which queue

| Tool | When |
|---|---|
| The outbox table above | Default. Up to some tens of jobs per second |
| `pg-boss` | You want priorities, groups and schedules, and stay on Postgres |
| BullMQ + Redis | Hundreds of jobs per second, many workers, or Redis is there anyway. Redis with `maxmemory-policy noeviction` and AOF, or it drops jobs. Keep the outbox row to feed it, or a crash after the commit loses the job |
| SQS, RabbitMQ | Several services in different languages |
| Kafka | Never here. Ask the owner first |

**A separate worker process** (`WORKER_ENABLED=false` in the API, the same image started as a worker) when jobs use much CPU or memory, or
slow down the requests.

## 20. Email and SMS

### 20.1 Sending

```ts
// common/mailer.ts
const oneLine = (text: string) =>
  text
    .replace(/[\r\n\t]+/g, ' ')
    .trim()
    .slice(0, 200);

@Injectable()
export class Mailer {
  private readonly logger = new Logger('Mail');
  private readonly transport?: Transporter;

  constructor(private readonly config: ConfigService<Env, true>) {
    const url = config.get('SMTP_URL', { infer: true });
    if (url && config.get('NODE_ENV', { infer: true }) !== 'test')
      this.transport = createTransport({
        url,
        pool: true,
        maxConnections: 2,
        connectionTimeout: 10_000,
        greetingTimeout: 10_000,
        socketTimeout: 30_000,
      });
  }

  async send(mail: Mail): Promise<void> {
    const live = this.config.get('APP_ENV', { infer: true }) === 'production';
    // Staging holds copies of real addresses. Nothing may reach them.
    const to = live ? mail.to : this.config.get('MAIL_REDIRECT_TO', { infer: true });
    if (!this.transport || !to)
      return this.logger.log(`Not sent (${this.transport ? 'no MAIL_REDIRECT_TO' : 'mail is off'}): ${mail.id}`);
    const from = this.config.get('MAIL_FROM', { infer: true })!;
    try {
      await this.transport.sendMail({
        from,
        to,
        replyTo: mail.replyTo,
        text: mail.text,
        html: mail.html,
        subject: oneLine(live ? mail.subject : `[staging, for ${mail.to}] ${mail.subject}`),
        messageId: `<${mail.id}@${from.split('@')[1]!.replace('>', '')}>`, // the same on a second try, so mail programs can see the double
        disableFileAccess: true,
        disableUrlAccess: true,
        headers: { 'Auto-Submitted': 'auto-generated' }, // no out-of-office answers
      });
    } catch (error) {
      const { code = 'unknown', responseCode = 0 } = error as { code?: string; responseCode?: number };
      // The words of a mail server quote addresses. Only the codes go into our log and table.
      const text = `Mail ${code} ${responseCode}`;
      if (responseCode >= 500 && code !== 'EAUTH') throw new PermanentError(text);
      throw new Error(text);
    }
  }
}
```

- **Never in the request**, always through the outbox. The form succeeds when the row is saved.
- **Outside production nothing reaches a customer.** Staging sends all to `MAIL_REDIRECT_TO`, tests have no transport at all. Locally use
  Mailpit (`smtp://localhost:1025`) to look at them.
- **Header injection:** a name with a line break can add `Bcc:`. `oneLine` removes it. The visitor's address goes into `replyTo`, never into
  `from`, or SPF and DMARC fail and the mail is refused.
- Escape every value in HTML mail. A guest's name can hold a link.
- Do not copy the text of the mail server into logs or answers. It quotes addresses.

### 20.2 What is in a mail

- Always a plain text version beside the HTML. HTML in tables with inline styles, 600 px wide, under 100 kB (Gmail cuts longer ones),
  pictures by https with alt text. It must make sense without pictures.
- A template is a function: `bookingReceived(booking) => { to, subject, text, html }`. It is tested, and a preview route exists in
  development only.
- If staff may edit the text: fixed placeholders such as `{{customerName}}`, checked when saving. Not a template language that runs code.
- A booking mail has: reference, what, date, **time with its zone**, place, price, how to cancel, whom to call, and an `.ics` file.
- Links come from `FRONTEND_URL`, never from the `Host` header.
- No medical, identity or payment details in a mail. A link to the CMS instead.
- One mail to the customer, one to the desk. No list of customers in `To` or `Cc`.

### 20.3 Arriving

| Needed | Why |
|---|---|
| A mail provider, from a subdomain such as `mail.example.com` | The address of a new server lands in spam, and many hosts block port 25 |
| SPF and DKIM (2048 bit), and DMARC first with `p=none`, later `quarantine` | Without SPF or DKIM Gmail refuses. DMARC is required from 5000 mails a day |
| `From` on the domain that is signed | DMARC compares exactly this |
| Spam complaints under 0.1 %, never 0.3 % | Google's limit |
| `List-Unsubscribe` and `List-Unsubscribe-Post` with a visible link, in newsletters | One click must be enough |
| Newsletter and booking mails apart (subdomain, unsubscribe list) | Unsubscribing must not stop a receipt |
| Webhook for bounces and complaints, saved in `email_suppressions` | Sending again to dead addresses ruins the reputation |

Check it: send one to a Gmail address, open "Show original", and read `SPF: PASS, DKIM: PASS, DMARC: PASS`.

### 20.4 Limits, and SMS

- Per person: 3 codes or reset mails an hour. Per form: `security.md`. A limit per day for all mails together stops a disaster.
- SMS costs money for each message, and bots earn from it. Allow only countries you serve, 3 a day per number, 20 a day per address, and a
  daily budget with an alert.
- 160 characters are one SMS. One letter outside the basic alphabet, such as Nepali, makes it 70.

## 21. Files

Uploads: `security.md`, "Files", and `cms.md`, "Upload and storage". This section is about what goes out and what is read in.

### 21.1 Downloads

```ts
@Get(':id/document')
@Header('Cache-Control', 'private, no-store')
async document(@Param('id', ParseUUIDPipe) id: string, @CurrentUser() user: User, @Res() res: Response) {
  const file = await this.bookings.documentFor(id, user); // 404 unless it is theirs. Writes the audit line
  res.attachment(file.originalName); // also right for names in other alphabets
  res.sendFile(file.storedName, { root: PRIVATE_DIR, dotfiles: 'deny', cacheControl: false });
}
```

- `sendFile` with `root` streams, refuses `../`, and answers ranges (tested: `bytes=2-4` gives a 206 with 3 bytes), so a broken download can
  go on and videos can jump.
- Private files are never below a static folder. In object storage: check the right, then redirect to a signed link that lives 5 minutes.
- Files from users go out as `attachment` with `nosniff`. Never `inline` HTML or SVG from your own address.
- Never `readFile` for something larger than about 1 MB. Always a stream.

### 21.2 CSV

Section 4.6 has the streamed export with cursor batches, protection against formulas and the BOM for Excel. What belongs to the endpoint:

- The file name says what and when: `bookings-2027-03-01.csv`. A name with other letters goes through `res.attachment(name)` or
  `StreamableFile`, which write the `filename*` form. CORS must expose `Content-Disposition`, or the CMS cannot read the name (`setupApp`
  does).
- **Formulas:** `cell` of section 4.6 is the only CSV helper. It covers full-width signs and characters hidden before the sign. Phone
  numbers with `+` get the apostrophe too, which also saves them from becoming `9.77981E+12`.
- `cell` leaves real numbers alone, but `numeric` arrives from the database as text. For a column that can be negative (refund, balance)
  pass `Number(row.amount)`, or `-5.00` gets an apostrophe and no sum works.
- In some countries Excel expects `;`. Offer XLSX to those people and do not guess.
- A failure in the middle cuts the connection (section 13.3), so the browser reports a failed download. Tested. Without that, staff work
  with half a list.
- A role of its own, and a line in the audit log with the filter and the number of rows.

### 21.3 Excel

CSV is the default. For real `.xlsx` with types and widths use `write-excel-file` (tested):

```ts
import writeXlsx from 'write-excel-file/node';

const sheet = writeXlsx(
  [
    [{ value: 'Title', fontWeight: 'bold' }, { value: 'Price', fontWeight: 'bold' }],
    ...rows.map((r) => [{ type: String, value: r.title }, { type: Number, value: Number(r.price), format: '#,##0.00' }]),
  ],
  { sheet: 'Tours', columns: [{ width: 30 }, { width: 12 }] },
);
const buffer = await sheet.toBuffer(); // up to about 10,000 rows. More goes out as CSV
```

A cell of type `String` is text, so formulas do not run. Not `exceljs`: its last release is old, and `npm audit` reports a high finding in
what it installs.

### 21.4 Imports

```ts
// common/csv-import.ts
import { BadRequestException } from '@nestjs/common';
import { plainToInstance } from 'class-transformer';
import { validate } from 'class-validator';
import { parse } from 'csv-parse/sync';
import { flattenErrors } from './validation';

const MAX_ROWS = 5000;

/** Checks every row with the same DTO as the form. `row` counts like Excel: the headings are row 1. */
export async function readCsv<T extends object>(file: Buffer, dto: new () => T, columns: Record<string, string>) {
  let raw: Record<string, string>[];
  try {
    raw = parse(new TextDecoder('utf-8', { fatal: true }).decode(file), {
      bom: true,
      trim: true,
      relax_column_count: true,
      to: MAX_ROWS + 1,
      max_record_size: 100_000,
      columns: (heads: string[]) => heads.map((h) => columns[h.trim().toLowerCase()] ?? false), // unknown columns are left out
    });
  } catch {
    throw new BadRequestException('This is not a CSV file in UTF-8');
  }
  if (raw.length > MAX_ROWS) throw new BadRequestException(`At most ${MAX_ROWS} rows in one file`);
  const rows: { row: number; value: T }[] = [];
  const errors: { row: number; field: string; message: string }[] = [];
  for (const [i, record] of raw.entries()) {
    if (!Object.values(record).some(Boolean)) continue; // an empty line still counts, or the row numbers shift
    const value = plainToInstance(dto, record);
    const wrong = flattenErrors(await validate(value, { whitelist: true, stopAtFirstError: true }));
    if (wrong.length) errors.push(...wrong.map((e) => ({ row: i + 2, ...e })));
    else rows.push({ row: i + 2, value });
  }
  return { rows, errors };
}
```

1. **Upload and check.** Nothing is saved. The answer: how many are new, how many change, and every error with row and field.
2. **The person sees it and confirms.** All or nothing: rows with errors stop the import, unless the person chooses to leave them out.
3. **Save** with `INSERT … ON CONFLICT … DO UPDATE` in batches of 500, in one transaction up to about 5000 rows.

- The same DTO as the form. An import that skips the rules is the back door for bad data.
- Two rows in the file with the same key are an error too.
- Links by a name people know (slug, email), looked up with one query for the whole file.
- Offer a sample file. Its headings are the ones the export writes, so export, edit, import works.
- The import has an id, and the rows know it. So "undo this import" is possible on the same day.

### 21.5 PDF

| Need | Use |
|---|---|
| Ticket, receipt, invoice | `pdfkit`: small, fast, streams. Put a font with your letters into the project, or Nepali text becomes boxes |
| A page that looks like the website | Headless Chromium (Playwright), in the worker only: about 300 MB of memory each, one at a time, closed after use, no access to the internal network |
| One time for one person | The print view of the browser with a print stylesheet |

An invoice is made once, stored and numbered without gaps. It is never drawn again from data that has changed.

## 22. Live updates

| Need | Use |
|---|---|
| Fresh after own change, or when coming back to the tab | Refetch in the client. Default |
| New bookings within half a minute | Ask every 15 to 30 s, only while the tab is visible |
| Within a second or two, server to browser | Server-sent events, `@Sse()`. Runs over normal HTTP, with the cookie, and connects again by itself |
| Both ways: chat, shared editing | WebSocket (`@nestjs/websockets`) |
| Phone notification | Web Push |

For SSE and WebSocket: check login and rights at connect **and** again later, a sign of life every 25 s or the proxy cuts at 60 s, no
buffering in the proxy (`X-Accel-Buffering: no`), send only "bookings changed" and let the client read it with its own rights, close all at
shutdown, and at most 5 connections per person. A second server needs Postgres `LISTEN/NOTIFY` or Redis between them.

## 23. Start, settings, stop

### 23.1 main.ts

```ts
// main.ts
import { ConsoleLogger, Logger } from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import { NestFactory } from '@nestjs/core';
import type { NestExpressApplication } from '@nestjs/platform-express';
import { AppModule } from './app.module';
import type { Env } from './config/env';
import { setupApp } from './setup-app';

// Unknown state: write it down and stop. Docker or systemd starts a clean process.
for (const event of ['unhandledRejection', 'uncaughtException'] as const)
  process.on(event, (error) => {
    new Logger('Process').fatal(event, error instanceof Error ? error.stack : String(error));
    process.exit(1);
  });

async function bootstrap() {
  const app = await NestFactory.create<NestExpressApplication>(AppModule, {
    bodyParser: false, // setupApp adds the one we want
    rawBody: true,
    // Nest 12 only. On Nest 11 leave these two out, and write fixed words above `:id` in the controller
    routeConflictPolicy: { duplicate: 'error' }, // two routes with one address stop the start
    routeResolutionStrategy: 'specificity', // /tours/public goes before /tours/:id, whatever the order in the file
    logger: new ConsoleLogger({ json: process.env.NODE_ENV === 'production' }),
  });
  setupApp(app);
  const config = app.get<ConfigService<Env, true>>(ConfigService);
  const server = await app.listen(config.get('PORT', { infer: true }));
  server.keepAliveTimeout = 65_000; // longer than the 60 s of nginx, or it sends requests into a closing connection: random 502
  server.headersTimeout = 66_000;
  server.requestTimeout = 60_000; // for the whole request to arrive. Raise it when people upload large files on slow lines
  Logger.log(`Listening on ${config.get('PORT', { infer: true })}`, 'Bootstrap');
}
void bootstrap();
```

```ts
// setup-app.ts
import { Logger, ShutdownSignal, UnsupportedMediaTypeException, VersioningType } from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import type { NestExpressApplication } from '@nestjs/platform-express';
import compression from 'compression';
import type { NextFunction, Request, Response } from 'express';
import helmet from 'helmet';
import { AllExceptionsFilter } from './common/all-exceptions.filter';
import { correlation } from './common/correlation';
import { csrf } from './common/csrf';
import { setupSwagger } from './common/swagger';
import { CleanTextPipe, validationPipe } from './common/validation';
import type { Env } from './config/env';

const SLOW_MS = 1000;
const logger = new Logger('Request');

/** One line per request, written when the answer is out. The route and not the address: ids make every line different. */
function logRequest(req: Request, res: Response, next: NextFunction) {
  const start = performance.now();
  res.on('close', () => {
    const route = (req.route as { path?: string } | undefined)?.path ?? 'no route';
    if (route.endsWith('/health/live')) return;
    const ms = Math.round(performance.now() - start);
    logger[ms > SLOW_MS ? 'warn' : 'log']('request', {
      method: req.method,
      route,
      status: res.statusCode,
      ms,
      bytes: Number(res.getHeader('content-length') ?? 0),
      aborted: !res.writableFinished,
      userId: (req as Request & { user?: { id: string } }).user?.id, // the guard sets it. Missing on public routes
      correlationId: res.getHeader('X-Request-Id'),
    });
  });
  next();
}

/** A form post from another website needs no permission from the browser. JSON does, so this also helps against CSRF. */
function refuseOtherBodies(req: Request, _res: Response, next: NextFunction) {
  const hasBody = req.headers['transfer-encoding'] !== undefined || Number(req.headers['content-length'] ?? 0) > 0;
  next(
    !hasBody || req.is(['application/json', 'multipart/form-data'])
      ? undefined
      : new UnsupportedMediaTypeException('Send the body as application/json'),
  );
}

/** Everything around the routes, in this order. The tests call it too, so they test what really runs. */
export function setupApp(app: NestExpressApplication) {
  const config = app.get<ConfigService<Env, true>>(ConfigService);
  const swagger = config.get('SWAGGER_ENABLED', { infer: true });

  // 1. The visitor's address, from as many proxies as really stand in front. Never `true`: anybody could then fake it.
  app.set('trust proxy', config.get('TRUST_PROXY_HOPS', { infer: true }));
  app.set('query parser', 'simple'); // ?a[b]=c stays text, so no object can arrive where text is expected
  app.disable('x-powered-by');

  // 2. An id and a log line for every request, also for the refused ones.
  app.use(correlation, logRequest);

  // 3. Headers. The API answers JSON, so nothing may load or frame it. Only the Swagger page has scripts.
  const headers = (contentSecurityPolicy: Record<string, string[] | null>) =>
    helmet({
      contentSecurityPolicy: { directives: { defaultSrc: ["'none'"], frameAncestors: ["'none'"], ...contentSecurityPolicy } },
      crossOriginResourcePolicy: { policy: 'same-site' }, // the site and the CMS show pictures from here
      frameguard: { action: 'deny' },
      strictTransportSecurity: { maxAge: 31_536_000, includeSubDomains: false }, // step by step: security.md, "HTTPS and HSTS, in steps"
    });
  const closed = headers({});
  const docs = headers({
    scriptSrc: ["'self'"],
    styleSrc: ["'self'", "'unsafe-inline'"],
    imgSrc: ["'self'", 'data:'],
    connectSrc: ["'self'"],
    upgradeInsecureRequests: null,
  });
  app.use((req: Request, res: Response, next: NextFunction) =>
    (swagger && req.path.startsWith('/api/docs') ? docs : closed)(req, res, next),
  );

  // 4. Exact origins. `false` and not an Error for the others: an Error would become a 500.
  const cms = [config.get('CMS_URL', { infer: true })];
  // Swagger UI sends the address of the API itself. Locally only.
  if (swagger && config.get('APP_ENV', { infer: true }) === 'local')
    cms.push(`http://localhost:${config.get('PORT', { infer: true })}`);
  const all = [...cms, config.get('FRONTEND_URL', { infer: true })];
  app.enableCors({
    origin: all,
    credentials: true,
    methods: ['GET', 'POST', 'PUT', 'PATCH', 'DELETE'],
    allowedHeaders: ['Content-Type', 'Idempotency-Key', 'X-Request-Id', 'If-None-Match'],
    exposedHeaders: ['X-Request-Id', 'Retry-After', 'Content-Disposition'],
    maxAge: 600, // the browser asks once in ten minutes, not before every request
  });
  app.use(csrf({ cms, all })); // security.md, "CSRF: another site uses the login of our user"

  // 5. Nothing is kept by a browser or proxy unless the route says so.
  app.use((_req: Request, res: Response, next: NextFunction) => {
    res.setHeader('Cache-Control', 'no-store');
    res.setHeader('X-Robots-Tag', 'noindex');
    next();
  });
  app.use(compression({ threshold: 1024 }));

  // 6. Only JSON, and small. The raw bytes stay available for webhook signatures.
  app.use(refuseOtherBodies);
  app.useBodyParser('json', { limit: '100kb' });

  // 7. /api/v1/...
  app.setGlobalPrefix('api');
  app.enableVersioning({ type: VersioningType.URI, defaultVersion: '1' });

  // 8. Clean, then check, then one error shape.
  app.useGlobalPipes(new CleanTextPipe(), validationPipe());
  app.useGlobalFilters(new AllExceptionsFilter());

  if (swagger) setupSwagger(app);
  app.enableShutdownHooks([ShutdownSignal.SIGTERM, ShutdownSignal.SIGINT]); // without the list also SIGUSR2: a heap snapshot stops the API
}
```

**The order matters:**

| Step | If it is wrong |
|---|---|
| `trust proxy` with the exact number | `true`: anybody fakes an address and passes every limit. 0 behind a proxy: all visitors are one |
| Request id before everything | Refused requests have no id |
| CORS before the body parser | A 413 or 400 has no CORS headers, and the browser shows a useless "network error" |
| `csrf()` right after CORS | Before it: the refusal has no CORS headers. After the body parser: strangers may send 100 kB first |
| Own body parser, `bodyParser: false` | Nest also reads form posts, which any website can send with the visitor's cookie |
| Clean text before validation | `"\u200B"` passes as a name |
| `setupApp` apart from `main.ts` | Tests test another app than the one that runs |

- The visitor's address is `req.ip`. Never read `X-Forwarded-For` yourself.
- `csrf()`, the session cookie and what each header does: `security.md`, "The browser: CSRF, CORS, headers". Tested: a POST with a session
  cookie from a foreign `Origin`, from the public site or without `Origin` is a 403. From the CMS it passes.
- HSTS of one year needs HTTPS on this host for good. Go there in the steps of `security.md`, "HTTPS and HSTS, in steps".
- **On Nest 11** `routeConflictPolicy` and `routeResolutionStrategy` do not exist: TypeScript refuses them. Leave both out. Then the order
  in the file decides: in each controller all fixed words (`public`, `export`, `bulk-hide`) above `:id`. When two controllers share an
  address, the one with the fixed words comes first in `controllers: []`. Check it with a request to `/tours/public` without login: 200, not
  401.
- Nest 12 needs Node 20.19 or newer. Its CLI needs Node 22.22.3 or newer and TypeScript 6. Jest can load it from Node 24.9.

### 23.2 Env variables

```ts
// config/env.ts
import Joi from 'joi';
import { checkSecrets } from '../common/check-secrets';

export interface Env {
  NODE_ENV: 'development' | 'test' | 'production';
  APP_ENV: 'local' | 'staging' | 'production';
  PORT: number;
  DATABASE_URL: string;
  DB_POOL_MAX: number;
  FRONTEND_URL: string;
  CMS_URL: string;
  TRUST_PROXY_HOPS: number;
  BUSINESS_TIME_ZONE: string;
  FILE_LINK_SECRET?: string;
  INTERNAL_API_TOKEN: string;
  FIELD_KEYS?: string;
  PAYMENT_WEBHOOK_SECRET?: string;
  SMTP_URL?: string;
  MAIL_FROM?: string;
  MAIL_REDIRECT_TO?: string;
  SWAGGER_ENABLED: boolean;
  WORKER_ENABLED: boolean;
  DRAIN_MS: number;
}

const origin = Joi.string()
  .uri({ scheme: ['http', 'https'] })
  .pattern(/[^/]$/, 'origin without a slash at the end');
/** checkSecrets is in security.md, "The app does not start with a weak one". */
const secret = Joi.string().custom((value: string) => {
  checkSecrets({ secret: value }, ['secret']);
  return value;
});
/** Needed in production. Elsewhere it may be missing, and the feature says that it is off. */
const inProduction = (s: Joi.StringSchema) => s.empty('').when('APP_ENV', { is: 'production', then: Joi.required() });

const schema = Joi.object<Env>({
  NODE_ENV: Joi.string().valid('development', 'test', 'production').required(),
  APP_ENV: Joi.string().valid('local', 'staging', 'production').required(),
  PORT: Joi.number().port().empty('').default(8000),
  DATABASE_URL: Joi.string()
    .uri({ scheme: ['postgres', 'postgresql'] })
    .required(),
  DB_POOL_MAX: Joi.number().integer().min(1).max(50).empty('').default(10),
  FRONTEND_URL: origin.required(),
  CMS_URL: origin.required(),
  TRUST_PROXY_HOPS: Joi.number().integer().min(0).max(3).empty('').default(0),
  BUSINESS_TIME_ZONE: Joi.string()
    .valid(...Intl.supportedValuesOf('timeZone'), 'Asia/Kathmandu', 'UTC')
    .required(),
  FILE_LINK_SECRET: secret.empty(''), // signs links to private files. With private files: .required()
  INTERNAL_API_TOKEN: secret.required(), // the site's own server sends it (security.md, "Rate limits")
  FIELD_KEYS: Joi.string().empty(''), // only with encrypted columns (security.md, "Encrypted columns")
  PAYMENT_WEBHOOK_SECRET: inProduction(Joi.string().min(16)),
  SMTP_URL: inProduction(Joi.string().uri({ scheme: ['smtp', 'smtps'] })),
  MAIL_FROM: inProduction(Joi.string()),
  // Outside production every email goes here. Without it nothing is sent.
  MAIL_REDIRECT_TO: Joi.string().email({ tlds: false }).empty(''),
  SWAGGER_ENABLED: Joi.boolean().empty('').default(false),
  WORKER_ENABLED: Joi.boolean().empty('').default(true),
  DRAIN_MS: Joi.number().integer().min(0).max(20_000).empty('').default(0),
});

/** Lists every problem at once, by name. Never prints a value: it can be a secret. */
export function validateEnv(raw: Record<string, unknown>): Env {
  const result = schema.validate(raw, { abortEarly: false, stripUnknown: true });
  const { error } = result;
  if (error) throw new Error(`Wrong env variables: ${error.details.map((d) => `${d.path.join('.')} (${d.type})`).join(', ')}`);
  return result.value;
}
```

```ts
ConfigModule.forRoot({ isGlobal: true, validate: validateEnv, skipProcessEnv: true });
// use
config.get('PORT', { infer: true }); // ConfigService<Env, true>: a wrong name is a type error
```

- **`skipProcessEnv: true`.** Without it `get()` falls back to the raw `process.env`, so an optional key that is empty in `.env` arrives as
  `""`, though the schema had removed it. In code without the service write `a || b`, not `a ?? b`.
- **A name that is not in the schema does not exist.** `stripUnknown` removes it, also for code that reads `process.env` (tested). So each
  new variable goes here first: `REVALIDATE_SECRET`, `SITE_INTERNAL_URL`, `UPLOADS_DIR`, `PRIVATE_DIR`.
- **`NODE_ENV` comes from the real environment** (Dockerfile, `package.json` script), not from the `.env` file. `sessions.ts` and `main.ts`
  read it before that file is loaded.
- The start fails with **all** wrong names at once, and never prints a value.
- What starts with `NEXT_PUBLIC_` or `VITE_` is public and fixed at build time: one built image cannot serve two environments, and no secret
  goes there.
- For each secret write down where it lives, who owns it and how to change it. A leaked one is changed at once. Deleting the commit is not
  enough.
- `NODE_ENV` says how the code runs. `APP_ENV` says where. Staging has `NODE_ENV=production` and `APP_ENV=staging`, and must not send real
  mail.
- Our own secrets (`INTERNAL_API_TOKEN`, and `FILE_LINK_SECRET` that signs links to private files) go through `checkSecrets` of `security.md`, "The app does not start with a weak
  one": 32 characters, not a placeholder. Two of them must not be equal: call it once more with all names. Sessions need no secret, because
  the cookie holds a random token.
- No default for a secret. No secret shared between environments.
- `.env.example` has every key with a comment and no value. A test compares it with the schema.
- Read `process.env` only in `env.ts`, `main.ts`, the data source of the migrations, and in the two files of `security.md` that work without
  Nest: `NODE_ENV` for the cookie and `FIELD_KEYS` for encryption.

**Feature flags.** A boolean in the env for "not finished yet", or a row in the settings when staff switch it. The API checks it too, not
only the screen. Each flag has a date, and is deleted after the release. A paid flag service: never here.

### 23.3 Health

```ts
// modules/health/health.controller.ts
import { setTimeout as sleep } from 'node:timers/promises';
import { BeforeApplicationShutdown, Controller, Get, Injectable, ServiceUnavailableException } from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import { ApiExcludeController } from '@nestjs/swagger';
import { DataSource } from 'typeorm';
import { Public } from '../../common/access';
import type { Env } from '../../config/env';

@Injectable()
export class Readiness implements BeforeApplicationShutdown {
  closing = false;
  constructor(private readonly config: ConfigService<Env, true>) {}

  /** Says "not ready" first, and gives the proxy time to notice. 0 with one server: nobody else can take over. */
  async beforeApplicationShutdown() {
    this.closing = true;
    await sleep(this.config.get('DRAIN_MS', { infer: true }));
  }
}

@ApiExcludeController()
@Public()
@Controller({ path: 'health', version: '1' })
export class HealthController {
  constructor(
    private readonly db: DataSource,
    private readonly readiness: Readiness,
  ) {}

  /** Is the process alive? Docker restarts on this one. It never asks the database: a restart does not repair that. */
  @Get('live')
  live() {
    return { data: { status: 'ok' } };
  }

  /** Can it do work? The proxy and the monitoring ask this one. */
  @Get('ready')
  async ready() {
    if (this.readiness.closing) throw new ServiceUnavailableException('Closing');
    const answer = await Promise.race([
      this.db.query('SELECT 1').then(
        () => 'ok',
        () => 'error',
      ),
      sleep(2000, 'timeout', { ref: false }),
    ]);
    if (answer !== 'ok') throw new ServiceUnavailableException('Database does not answer');
    return { data: { status: 'ok' } };
  }
}
```

| Route | Asks | Used by |
|---|---|---|
| `/health/live` | Nothing | Docker `HEALTHCHECK`. A database problem must not restart the API again and again |
| `/health/ready` | The database, 2 s at most | Proxy, deploy script, monitoring from outside |

No versions, host names or error texts in the answer. Mail, payment and the like are not part of it: if they fail, the API still works.

### 23.4 Stop without losing anything

SIGTERM comes at every deploy. With `enableShutdownHooks([ShutdownSignal.SIGTERM, ShutdownSignal.SIGINT])` this happens (tested): `/ready`
says 503, no new connections, running requests finish, the worker finishes its jobs, the database closes, the process ends.

- Docker sends SIGTERM only to process 1. Start with `CMD ["node", "dist/main.js"]`, not through `npm` or `pnpm`, which may swallow the
  signal.
- Docker kills after 10 s. Set `stop_grace_period: 30s`, longer than the slowest request.
- With two servers set `DRAIN_MS=10000`, so the proxy sees the 503 before the door closes.
- Clear every `setInterval` in `onModuleDestroy`. Nest 12 runs these hooks level by level, not in import order: do not rely on an order.

### 23.5 Timeouts from outside to inside

Each layer waits longer than the one inside it. Otherwise the outer one gives up first, and the work goes on for nobody.

```text
browser 30 s  >  proxy 25 s  >  API request 20 s  >  statement_timeout 15 s  >  lock_timeout 5 s
                                                  >  call to another service 5 s
```

- The 20 s of the API are `query_timeout` and the time limits of outside calls. No extra timeout around the handler: it would answer while
  the work goes on.
- **Idle connections the other way round:** Node must keep them open **longer** than the proxy. Node's default is 5 s, nginx keeps 60 s,
  Caddy 2 minutes. Node closes just when the proxy sends: a 502 now and then that nobody can repeat. So 65 s behind nginx, 125 s behind
  Caddy.
- nginx keeps connections to the API since 1.29.7 by default. Before, it needs `keepalive 32`, `proxy_http_version 1.1` and an empty
  `Connection` header.
- Large uploads and exports get their own location in the proxy with longer times. Do not raise them for all.

### 23.6 Errors outside a request

An unhandled rejection stops Node, and that is right: the state is unknown. Log it, exit with 1, and let Docker (`restart: unless-stopped`)
start a clean process. Never an empty handler that carries on. A promise you do not wait for gets its own `.catch` with a log line. An
`EventEmitter` or stream without an `error` listener stops the process as well.

## 24. What makes Node slow or stops it

One process handles all requests on one thread. 200 ms of work is 200 ms of waiting for everybody.

| Blocks everybody | Instead |
|---|---|
| Password hashing in JavaScript (`bcryptjs`), `scryptSync`, `readFileSync` | `argon2`, `bcrypt` or async `scrypt`, which run in other threads. Measured in one project with 100 logins at once: other requests waited 26 s before, 14 ms after |
| `JSON.parse` or `stringify` of many MB | Pages, streams, limits |
| Sorting or joining 100,000 rows in memory | SQL |
| `find` inside a `map` over two lists | A `Map` by id first: `new Map(tours.map((t) => [t.id, t]))` |
| A bad regular expression | Section 14.3 |
| Image work, PDF, zip | At most 2 at once, the rest waits or gets a 503. Or a worker process |

The gate for pictures. Two at once, 20 wait, then a 503:

```ts
// common/turns.ts
import { ServiceUnavailableException } from '@nestjs/common';

export class Turns {
  private running = 0;
  private readonly queue: (() => void)[] = [];
  constructor(private readonly atOnce = 2, private readonly waiting = 20) {}

  async run<T>(work: () => Promise<T>): Promise<T> {
    if (this.running >= this.atOnce) {
      if (this.queue.length >= this.waiting) throw new ServiceUnavailableException('Too many pictures at once. Try again in a moment');
      await new Promise<void>((next) => this.queue.push(next)); // the one before hands over its place
    } else this.running++;
    try {
      return await work();
    } finally {
      const next = this.queue.shift();
      if (next) next();
      else this.running--;
    }
  }
}
```

One `Turns` for the whole process: `const pictures = new Turns()`, then `pictures.run(() => processImage(buffer, 'file'))`. The waiting and the
503 were not run yet. It counts per process.

- **Memory.** `--max-old-space-size` at about 75 % of the container: 384 for 512 MB. Pictures live outside of it: one photo of 7000 x 7000
  takes about 500 MB when it is opened, so limit pixels and not only bytes.
- **Leaks:** a `Map` as cache without a maximum, listeners added per request, timers that are never cleared. If memory after each quiet
  night is higher than the night before, take two heap snapshots and compare.
- **Streams** with `pipeline` from `node:stream/promises`, never `a.pipe(b)`: `pipe` does not pass errors on and leaves files open.
- **When the client is gone** (`res.on('close')`), stop long work.
- `UV_THREADPOOL_SIZE` is 4: hashing, file reads and images share it. Set it to the number of cores when images are slow.
- Every pool has a size: database (section 7.1), images, outgoing calls. Without one, a rush fills the memory instead of a queue.
- Find it: `node --cpu-prof dist/main.js`, then load, then open the file in Chrome DevTools. Measure `monitorEventLoopDelay` from
  `node:perf_hooks`: p99 above 100 ms is a problem.

## 25. Logs, metrics, alerts

### 25.1 Logs

JSON lines to stdout in production, one line per event. Docker or the host collects them. Nest's own `ConsoleLogger({ json: true })` is
enough. `pino` when more than about 1000 lines a second are written.

```json
{"level":"log","timestamp":1798357120432,"message":"request","context":"Request","params":{"method":"GET","route":"/api/v1/tours/:id","status":200,"ms":3,"bytes":240,"aborted":false,"userId":"7c1e…","correlationId":"d51db037-…"}}
```

| Level | Means | Example |
|---|---|---|
| `error` | Somebody has to look | 500, a dead job, reconciliation differs |
| `warn` | Strange, handled | Retry, slow request over 1 s, 503, many failed logins |
| `log` | Business and life of the app | Request line, start, booking confirmed (id only) |
| `debug` | Off in production | |

- **Never in a log:** passwords, tokens, cookies, `Authorization`, codes, reset links, card, passport or health data, whole bodies, query
  strings, email addresses and names. Write the **id**.
- Log chosen fields, never `req.headers`, `req.body` or a whole entity: then no filter for secret names is needed. A test logs in with a known
  password, and the output does not contain it.
- **Nest 11** has no `params`: it writes the second argument as a line of its own. Give one object there:
  `logger.log({ event: 'request', method, route })`.
- Values from outside go in as a **field** of the object, never glued into the text. A line break in a name would write a false log line.
- The same error is logged once, where it is handled. Not in every layer.
- 4xx are normal life: the request line is enough. 401 and 403 count as security events.
- Rotate: Docker's `max-size: 10m`, `max-file: 5`. Without it logs fill the disk, and a full disk stops Postgres. Keep 30 days outside the
  server.

### 25.2 What to measure

| Number | Good | Alert |
|---|---|---|
| Up, asked from outside each minute (`/health/ready` and one page) | 99.9 % | 2 failures in a row |
| 5xx per request | under 0.1 % | over 1 % for 5 minutes |
| Time p95 per route | reads 300 ms, writes 500 ms | twice the target for 10 minutes |
| Dead jobs, oldest waiting job | 0, under 1 minute | any, over 15 minutes |
| Free disk, memory | | disk under 20 %, memory over 90 % |
| Database connections, slow queries (`pg_stat_statements`) | under 70 % of the pool | over 90 % |
| **No booking, payment or message for an unusually long time** | | The best alert of all: everything is "up" and the form is broken |
| Certificate, domain, backup | | 14 days before the end, no backup in 26 hours |

- First step: an uptime monitor, an error tracker (Sentry or GlitchTip, without personal data, with the release number) and the request line
  above. Prometheus and Grafana, tracing: section 27.
- An alert goes to a named person and says what to do. One that is ignored twice gets fixed or removed. Send a test alert each month.

### 25.3 Audit log

A table and not the log file, for what staff do and for money: `audit_logs (id, staff_id, action, entity_type, entity_id, changed_fields,
correlation_id, created_at)`.

- Written in the transaction of the change. Which fields changed, old and new, with secret and private fields only named: `"passport":
  "changed"`.
- Logins, failed logins, role changes, exports, opened private documents, refunds, deletes, settings.
- The app's database user may only `INSERT` and `SELECT` here. Kept 12 months. How staff see it: `cms.md`, "Staff, roles, activity".

### 25.4 Reports by email

A cron adds one job per receiver. The numbers come from SQL with a fixed range in the zone of the business (yesterday 00:00 to 24:00), so
running it again gives the same. Say "0 bookings" instead of sending nothing. Sums and a link, no list of customers.

## 26. Time in the API and in jobs

Section 10.2 has the rules for zones, days and ranges. For the API and jobs, also:

| Kind | Store | Example |
|---|---|---|
| It happened | `timestamptz(3)` | `created_at`, `paid_at` |
| A day on the calendar | `date` | Birthday, departure day, holiday |
| A plan on a local clock | Local `date` + `time` + zone name, and the `timestamptz` worked out from it | A meeting at 09:00 in London next summer. Governments change zones |
| A length | `integer` with the unit in the name | `duration_minutes` |

- "Today" in the code: `new Date().toLocaleDateString('en-CA', { timeZone: 'Asia/Kathmandu' })`. `toISOString().slice(0, 10)` is still
  yesterday in Nepal until 05:45 in the morning.
- A day is not always 24 hours. Add days with `+ interval '1 day'` on the local time, not `+ 86400000`.
- Ranges include the start and exclude the end: `[start, end)`. Two slots side by side then do not overlap.
- In an answer show the zone where the place matters: `{ startsAt: "2027-03-01T03:15:00.000Z", timeZone: "Asia/Kathmandu" }`.

## 27. Bigger tools: only when their moment has come

Start with one server, one API process, one Postgres. Write the trigger into `architecture.md` instead of building ahead.

### 27.1 Cache, once more

Section 7.3 has the layers, the keys, the class and the rules against a stampede. HTTP headers are in section 12.10. Three things to add:

- Write each cached thing down in `architecture.md`: key, how long, who clears it, how old it may be. A cache without the third column is a
  bug.
- If Redis is down, read from the database, with a Redis timeout of 200 ms. A cache never decides about money, seats or rights.
- Redis for a cache and Redis for a queue are two instances: the first may throw things away, the second must not.

### 27.2 Which tool, and from when

Redis, PgBouncer, read replicas and partitions are in section 7.4.

| Tool | Add it when |
|---|---|
| Second API process | One core is full (about 500 simple requests a second), or no pause at deploy is needed |
| Object storage (S3, R2) | More than one server, or uploads must survive a new server |
| `pg_trgm`, then Postgres full-text search | Section 10.1: about 50,000 rows, or 100 ms |
| Meilisearch, Typesense | People need typo tolerance and facets over many thousand items. Fill it through the outbox |
| Elasticsearch | Practically never here |
| Prometheus, Grafana, OpenTelemetry tracing | More than two services, or a slow path that logs cannot explain |
| GraphQL | Several different clients of other teams need very different data. Then with limits for depth and cost |
| gRPC, message broker, microservices, Kafka, Kubernetes | Several teams with their own releases. Ask the owner first |

### 27.3 The day a second process starts

These work in one process only, and break in silence with two: rate limit counters, login locks, in-memory cache, queues in memory, cron
without `oncePerSlot`, files on the local disk, WebSocket rooms, "it runs one after another" helpers. Search for `new Map(` and
`setInterval(` before you start the second one. Pool size times processes stays below `max_connections`. Migrations run once, before the
start, not in each process.

**Several customers in one database:** a `tenant_id` in every table and every unique index, taken from the session, and row level security
as the second lock. A database for each customer only when a contract asks for it.

### 27.4 Cost

- An alert at 50, 80 and 100 % of the monthly budget, for hosting, maps, SMS, mail and AI. A hard limit where the provider offers one.
- Paid calls are limited per person and day, counted on the server. A public form must not start a paid call without a captcha.
- Map tiles, address search and AI answers for the same question are stored, where the terms allow it.
- Watch what grows: logs, uploads, `outbox`, `audit_logs`, old backups. Each has a rule when it is deleted.
- A list of all paid services with owner, price and renewal date in `architecture.md`.

## 28. Backend tests

`release.md` covers load tests, browser tests and CI. This is what stands beside the code.

### 28.1 What kind

| Kind | For | Speed |
|---|---|---|
| Unit | Pure rules: price, refund, dates, moves, CSV, signatures, `flattenErrors` | ms |
| **Integration**: real app through `setupApp`, real Postgres, HTTP | Every endpoint. Most tests are here | 5 to 50 ms each |
| Faked | Only other people's servers: a small local HTTP server, or a fake of your own client class | |

- **Never fake the database, and never use SQLite instead.** Unique, check, foreign keys, locks, `ON CONFLICT` and time zones are what
  breaks.
- No test may reach the internet, a real mailbox or a payment provider.
- Do not test that Nest calls your service. Test what comes out and what is in the table.

### 28.2 Data

```ts
// test/db.ts
import { randomUUID } from 'node:crypto';
import type { DataSource } from 'typeorm';

/** Before each test file, through a connection of the OWNER of the tables: app_user may not truncate. Faster than building the tables again, and works with commits and several connections. */
export async function emptyDatabase(db: DataSource) {
  const [{ name }] = await db.query<[{ name: string }]>(`SELECT current_database() AS name`);
  if (!/test/.test(name)) throw new Error(`Refusing to empty ${name}`);
  const tables = await db.query<{ t: string }[]>(
    `SELECT format('%I.%I', schemaname, tablename) AS t FROM pg_tables WHERE schemaname = 'public' AND tablename <> 'migrations'`,
  );
  if (tables.length) await db.query(`TRUNCATE ${tables.map((x) => x.t).join(', ')} RESTART IDENTITY CASCADE`);
}

/** One small function per table: valid by itself, and the test names only what it is about. */
export async function tourRow(db: DataSource, over: Record<string, unknown> = {}) {
  const row: Record<string, unknown> = {
    title: 'Everest Base Camp',
    slug: `tour-${randomUUID()}`,
    price: '1250.00',
    is_active: true,
    ...over,
  };
  const names = Object.keys(row);
  const [saved] = await db.query<[{ id: string; slug: string }]>(
    `INSERT INTO tours (${names.join(', ')}) VALUES (${names.map((_, i) => `$${i + 1}`).join(', ')}) RETURNING *`,
    Object.values(row),
  );
  return saved;
}
```

- **The app under test connects as `app_user`, the helpers as the owner of the tables** (section 7.1). With `app_user` the `TRUNCATE` ends in
  `permission denied`:

  ```ts
  const owner = await new DataSource({ type: 'postgres', url: process.env.TEST_OWNER_URL }).initialize();
  await emptyDatabase(owner); // and owner.destroy() in after(), before app.close()
  ```

- Give the runner a limit, `node --test --test-timeout=60000`. A `before` that fails can leave the app open, and the run then never ends.
  Close with `app?.close()` in `after`.
- Test files that share a database run one after another: `node --test --test-concurrency=1`, or `jest --runInBand`. Otherwise one file
  empties the tables of another, and tests fail at random. Seen while testing this guide.
- For speed, one database per test worker (`app_test_1`), made from a template: `CREATE DATABASE app_test_1 TEMPLATE app_test_template`. The
  template is built by running the **migrations**, so they are tested as well.
- Emptying the tables works with real commits and several connections. "One transaction per test, rolled back at the end" does not: it hides
  faults in transactions and cannot test two requests at once.
- Each test makes its own rows. No shared fixture that ten tests depend on. Unique values from `randomUUID()`.
- The name check in `emptyDatabase` has saved real data. Keep it.

### 28.3 Time and chance

- Rules take the time as a parameter: `isOpen(now = new Date())`. Then no fake is needed.
- Where it is needed, fake only the date, or the database driver hangs:

```ts
jest.useFakeTimers({
  now: new Date('2027-03-28T18:20:00Z'),
  doNotFake: ['nextTick', 'setImmediate', 'setTimeout', 'setInterval', 'clearTimeout', 'clearInterval', 'queueMicrotask', 'performance', 'hrtime'],
});
```

- `now()` in SQL is not faked. Put the time into the row, or pass it to the query.
- Test the edges: 23:59 in the zone of the business, the change to summer time, 29 February, the last day of a month.
- Never `sleep(1000)` and hope. Call the worker's `drain()`, or wait for the condition.

### 28.4 The permission matrix

One test that walks **every route the router knows**. A new route without a line in the table fails, so nobody forgets a guard.

```ts
const ALL = ['nobody', 'editor', 'admin', 'owner'] as const;
/** Who may use each route. A new route that is not here fails the test. */
const ACCESS: Record<string, readonly (typeof ALL)[number][]> = {
  'GET /api/v1/tours/public': ALL,
  'GET /api/v1/tours': ['editor', 'admin'],
  'GET /api/v1/tours/export': ['admin'],
  'GET /api/v1/tours/:id': ['editor', 'admin'],
  'POST /api/v1/tours': ['editor', 'admin'],
  'POST /api/v1/tours/bulk-hide': ['editor', 'admin'],
  'PATCH /api/v1/tours/:id': ['editor', 'admin'],
  'DELETE /api/v1/tours/:id': ['editor', 'admin'],
  'POST /api/v1/bookings/public': ALL,
  'POST /api/v1/bookings/:id/cancel': ['admin'],
  'POST /api/v1/webhooks/payments': ALL,
  'GET /api/v1/health/live': ALL,
  'GET /api/v1/health/ready': ALL,
};
/** The routes that really answer, from the router itself. */
function routesOf(app: { getHttpAdapter(): { getInstance(): any } }): string[] {
  return app
    .getHttpAdapter()
    .getInstance()
    .router.stack.filter((layer: any) => layer.route)
    .flatMap((layer: any) => Object.keys(layer.route.methods).map((m) => `${m.toUpperCase()} ${layer.route.path}`));
}
it('lets in exactly the right roles', async () => {
  const routes = routesOf(t.app).filter((r) => !r.includes('/api/docs') && !r.includes('/probe/'));
  expect(routes.sort()).toEqual(Object.keys(ACCESS).sort());
  const wrong: string[] = [];
  for (const [route, allowed] of Object.entries(ACCESS))
    for (const who of ALL) {
      const [method, path] = route.split(' ');
      const { status } = await t.call(
        method,
        path.replace(/:\w+/g, randomUUID()),
        undefined,
        who === 'nobody' ? {} : { 'x-test-role': who },
      );
      const refused = status === 401 || status === 403;
      const may = allowed.includes(who) || (who === 'owner' && allowed.includes('admin')); // as in the guard
      if (refused === may) wrong.push(`${who} ${route}: ${status}`);
    }
  expect(wrong).toEqual([]);
});
```

- Guards run before validation, so a random id and no body are enough. Allowed means "not 401 and not 403": a 400 or 404 is fine.
- `call` sends the request, here with a role. Use a real login for each role in the project, plus two more visitors: a **disabled** user and
  one with an **expired** session. Both must get 401 everywhere.
- It covers roles, not ownership. For each route with somebody's data one more test: user B asks for the record of user A and gets **404**.

### 28.5 What to test per endpoint

| Endpoint | At least |
|---|---|
| Every one | Success with the exact shape, no login, wrong role |
| With a body | One field missing, wrong type, unknown field, longest text, `null` |
| `PATCH` | Only the sent field changes. `{}` changes nothing. `null` clears |
| With an id | Not a uuid 400, missing 404, somebody else's 404, deleted 404 |
| List | Empty, second page, `limit=101`, unknown `sort`, filter, `%` in search, both ends of a date range. **Same number of queries for 1 and for 50 rows** (section 5.5) |
| With a unique value | The second one is 409 with the field |
| Seats, stock, coupons | 20 at once for the last one: exactly 1 works (section 6.5) |
| Status | Every move that is not allowed is 409 |
| Money | Rounding, 0, highest value, price from the client is ignored |
| Webhook | Bad signature, old, twice, wrong order |
| Job | Twice, failing, dead |
| Email | One row in the outbox, none after a rollback |
| Public | Hidden and deleted records do not appear, and no private field is in the text of the answer |

- **Contract check.** Compares the real answer with what Swagger promises. It finds a field that the docs miss, and a private one in the
  answer:

```ts
// test/contract.ts
import type { OpenAPIObject } from '@nestjs/swagger';
import { Ajv } from 'ajv';
import addFormats from 'ajv-formats';

/** Compares an answer with its schema in Swagger. A field that the docs do not know is an error too. */
export function contract(document: OpenAPIObject) {
  const text = JSON.stringify(document, (_, v) => {
    if (v?.type === 'object' && v.properties) return { additionalProperties: false, ...v };
    // "This DTO or null" is written as nullable + allOf, and ajv reads nullable only beside a type.
    if (v?.nullable && v.allOf) return { anyOf: [{ allOf: v.allOf }, { type: 'null' }] };
    return v;
  });
  const ajv = new Ajv({ strict: false, allErrors: true });
  (addFormats as unknown as (a: Ajv) => void)(ajv);
  ajv.addSchema(JSON.parse(text), 'api');
  return (method: string, path: string, status: number, body: unknown) => {
    const at = ['paths', path, method, 'responses', String(status), 'content', 'application/json', 'schema'];
    const pointer = at.map((p) => encodeURIComponent(p.replaceAll('~', '~0').replaceAll('/', '~1'))).join('/');
    const validate = ajv.compile({ $ref: `api#/${pointer}` });
    return validate(body)
      ? []
      : (validate.errors ?? []).map((e) => `${e.instancePath} ${e.message} ${JSON.stringify(e.params)}`);
  };
}
```

```ts
const check = contract(buildDocument(app));
expect(check('get', '/api/v1/tours', res.status, res.body)).toEqual([]);
// ['/data/0 must NOT have additional properties {"additionalProperty":"internalNote"}']
```

- **A fixed bug gets a test first** that fails, then the fix.
- See each new test fail once. A test that cannot fail proves nothing. Never weaken a test to make it pass.
- Order: `lint`, `typecheck`, `test`, `build`. Look at the exit code, not at the last line of a pipe: `cmd | tail -1` always "succeeds".

## 29. Mistakes that have happened

| Mistake | Instead |
|---|---|
| Lists sorted by order and date, but not by id: rows jump between pages | `applySort` and `paginate` add the id |
| `ILIKE '%${search}%'` without escaping, copied into every service | `likeTerm`, once |
| `getOne()` with a sort, without a limit, read the whole table | `.limit(1)`, or `findOne` |
| A public list without a maximum loads every tour with all its text | `take`, and only the columns of the card |
| `page=1000000000000` gave a 500 | `@Max(10_000)` (4.2) |
| Read, flip, save on the "shown" switch: parallel clicks were lost | One `UPDATE` |
| 20 registrations for the last place were all accepted | The conditional `UPDATE` of section 6.5 |
| Ten new rows got the same `display_order` | An advisory lock around `max + 1` |
| A section created while its page was being deleted stayed for ever | `FOR SHARE` on the parent |
| One locked table made every page and the health check hang for a minute | The limits of section 7.1, 503, and `ready` with 2 s (23.3, 23.5) |
| Two copies of the API started, and both made the same tables | An advisory lock around the migrations |
| `updated_at` never matched, and every save said "somebody else changed this" | `timestamptz(3)` |
| A NUL character in a text field or a search gave a 500 | `CleanTextPipe` (14.5), and `22021` as a backstop |
| An erasure ran one delete per booking, half of it outside a transaction | One statement per table, one transaction |
| `isActive = true` as a default in the create DTO. Editing the title published the record | No defaults in create DTOs (14.1) |
| `enableImplicitConversion: true` turned `"false"` into `true` | Off. `@TextToBoolean()` (14.2) |
| `[[{…}]]` passed the check of a list and was saved in a shape nobody could read | `@IsObject({ each: true })` (14.3) |
| `/\evil.com` was accepted as an internal link | No backslash in links (14.3) |
| A login rush stopped the whole API: hashing in JavaScript on the main thread | Native, async hashing (24) |
| The rate limit counted per route, so one address had 40 times the room | One general limit per person (12.11) |
| Login limits counted good logins. A whole office was locked out | Count first, give it back when the login works (`security.md`, "Guessing, without letting strangers lock people out") |
| 429 without a `Retry-After` that clients read | The filter sets it (13.3) |
| An empty optional env value arrived as `""`, and calls went to nowhere | `skipProcessEnv`, `\|\|` (23.2) |
| Email was sent with `void send()`. After a restart it was lost, and nobody saw it | Outbox (19.2) |
| A crash in the middle left private files without a row | Row first, nightly cleanup of orphans (14.6) |
| A missed "refresh the site" call was never repeated | It is a job too (19.1) |
| Text of the mail server, with addresses in it, was in the log | Codes only (20.1) |
| A formula behind a NUL character passed the CSV protection | `cell` skips hidden characters (4.6) |
| Staff data had no `Cache-Control` and stayed in the browser after logout | `no-store` as default (12.10) |
| A 200 with `{}` from another server replaced good data with nothing | Check the shape first (18.1) |
| The body parser's own words quoted the input back | The filter has its own text (13.3) |
| The build was "green": `cmd \| tail` hid the failure | Exit codes (28.5) |

Not yet seen in a project, but reproduced while this guide was tested:

| Mistake | Instead |
|---|---|
| `limit(5)` with joined images showed two tours | `take`, or load the images after |
| A longer `varchar` dropped the column and all its text | Read the generated migration, write `ALTER COLUMN` |
| A generated migration dropped the search index every time | `@Index(name, { synchronize: false })` |
| Only `23503` was handled, and Postgres 18 sends `23001` | Section 6.7 |
| A departure date showed as the day before | `date` stays text |
| An expired hold still blocked the room | `expired` is in the `WHERE` of the exclusion constraint (2.6) |
| Two test files emptied each other's tables | One after another, or a database each (28.2) |

## 30. Done means

**Tables**

- [ ] The table sheet is in `architecture.md` and matches `\d bookings` in `psql`
- [ ] Unique rules, checks, foreign keys and their `ON DELETE` are in the database: each was tried once with a wrong row in `psql`
- [ ] The foreign key query of section 3.2 returns no row that you cannot explain
- [ ] After a soft delete: gone from lists, counts and the public site, its slug can be used again, and restore works or says why not

**Migrations**

- [ ] Up, down and up again on a database with rows, and the number of rows is the same
- [ ] Every `DROP` in it was read and has a reason. Generating again gives no changes
- [ ] The version that runs now still works with the new tables

**Lists**

- [ ] `limit=101`, `page=0`, `limit=abc`, an unknown `sort` and an unknown name are a 400. `page=9999` is 200 with `[]` and the right total
- [ ] Reading all pages gives each row exactly once, with a sort where many values are equal
- [ ] A search for `%` and for `_` does not return everything
- [ ] The test with 1 and 50 rows gives the same number of queries, for every list endpoint
- [ ] `EXPLAIN (ANALYZE, BUFFERS)` of the list with production-size data shows no `Seq Scan` on a table over 10,000 rows, or you can say why
- [ ] No `await` in a loop that grows with the data: `no-await-in-loop` is on

**Writes**

- [ ] 20 parallel requests for the last seat: one gets it, 19 get a 409, and the number is right
- [ ] The same request sent 20 times at once with the same key makes one row
- [ ] Two open forms: the second save is a 409, and nothing is lost
- [ ] When the last step of a transaction fails, nothing of it is in the database
- [ ] A duplicate, a missing parent and a wrong id are 409 or 400, never a 500

**API**

- [ ] The endpoint sheet is in `architecture.md`, and the router has exactly these routes
- [ ] The permission matrix passes for every role, nobody, a disabled user and an expired session. User B gets 404 for a record of user A
- [ ] Each endpoint was called: success, bad payload, unknown field, `null`, no login, wrong role, somebody else's record, not found,
      duplicate
- [ ] All answers and errors have the one shape. A thrown `Error('secret')` shows "Internal server error", and its id finds the stack in the
      log
- [ ] A date range includes its last day, tried with a record at 23:59 local time
- [ ] No screen makes a request per row: open the network tab with 50 rows and with 2, and count
- [ ] `PATCH` with one field changes only that column, compared in the database
- [ ] A webhook with a wrong signature is 400, and twice the same event changes one thing once
- [ ] A CSV with `=1+1`, `+977…` and Nepali letters opens correctly in Excel
- [ ] Swagger shows every endpoint in ascending order, with examples, its test passes, and the generated client compiles
- [ ] A POST with a session cookie and a foreign `Origin` is 403, the CMS passes, a signed webhook without `Origin` passes

**Running**

- [ ] The five limits of section 7.1 are set. With one table locked (`BEGIN; LOCK TABLE tours;`), other pages work and the health check
      answers
- [ ] The app's user cannot drop a table, or the reason is written down
- [ ] Every table that grows has a time to keep, and the job that deletes ran once
- [ ] With the mail server switched off, forms still work, and the mail leaves when it is back
- [ ] Every outside call has a timeout, tried with a server that never answers
- [ ] Staging cannot write to a real customer: `MAIL_REDIRECT_TO` was seen to work
- [ ] The API does not start without a required env variable, and names it
- [ ] `docker stop` during a slow request: the request finishes, the exit takes under 30 s
- [ ] `/health/ready` is 503 within 3 s when the database is stopped, and 200 again without a restart
- [ ] Ten minutes of the log were read: no email address, name, token or query string
- [ ] An alert arrived when a test job was made to die
