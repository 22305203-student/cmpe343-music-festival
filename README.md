# Music Festival & Concert Management Database

CMPE343 Database Management Systems and Programming I - Project

A PostgreSQL database for festivals and concerts, built from our ER diagram: 22 tables with generalization (PERSON), specialization (EVENT, STAFF), a weak entity (STAGE), a recursive, a 1:1 and a ternary relationship. All data is fictional.

**Group members:** _add names and student IDs_

| File | Purpose |
| --- | --- |
| `01_schema.sql` | DDL: 22 tables with primary keys, foreign keys, constraints, defaults |
| `02_data.sql` | DML: sample data |
| `03_modify.sql` | DML: INSERT, UPDATE and DELETE statements |
| `04_queries.sql` | 17 management queries |
| `screenshots/` | Result screenshots of Q1-Q17 and of the stored records |

## How to run
Run the files in order on any PostgreSQL database (Supabase, Railway, Render):

```bash
psql "$DATABASE_URL" -f 01_schema.sql
psql "$DATABASE_URL" -f 02_data.sql
psql "$DATABASE_URL" -f 03_modify.sql
psql "$DATABASE_URL" -f 04_queries.sql
```
