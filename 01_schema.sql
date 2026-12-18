-- =====================================================================
-- Music Festival & Concert Management  -  CMPE343 project
-- 01_schema.sql  (DDL)  -  built from the final ER diagram
--
-- ER diagram -> tables
--   PERSON (superclass) -> persons, subclasses -> customers, staff   (ISA, overlapping, partial)
--   STAFF  (superclass) -> staff,   subclasses -> medics, sound_engineers (ISA, overlapping, partial)
--   EVENT  (superclass) -> events,  subclasses -> festivals, concerts     (ISA, total, disjoint)
--   STAGE is a weak entity: key = event_id + stage_no
--   M:N relationships and the ternary relationship become link tables
--   multivalued attributes (phone, genre, skill) become their own tables
--   derived attributes (age, tickets_sold) are NOT stored, they are calculated in queries
-- =====================================================================

DROP TABLE IF EXISTS equipment_provisions, event_sponsors, performances, staff_shifts, tickets,
    access_badges, medics, sound_engineers, festivals, concerts, stages, events,
    staff_skills, staff, person_phones, customers, persons,
    artist_genres, artists, sponsors, equipment, venues CASCADE;

-- ---------- PERSON hierarchy (generalization) ----------
CREATE TABLE persons (
    person_id   SERIAL PRIMARY KEY,
    full_name   VARCHAR(80)  NOT NULL,
    email       VARCHAR(100) NOT NULL UNIQUE                       -- candidate key (UK)
                CHECK (email LIKE '%_@_%._%')
);

CREATE TABLE person_phones (                                       -- multivalued attribute phone
    person_id   INT         NOT NULL REFERENCES persons(person_id) ON DELETE CASCADE,
    phone       VARCHAR(20) NOT NULL,
    PRIMARY KEY (person_id, phone)
);

CREATE TABLE customers (                                           -- subclass: key inherited from persons
    person_id   INT PRIMARY KEY REFERENCES persons(person_id) ON DELETE CASCADE,
    birth_date  DATE NOT NULL CHECK (birth_date > DATE '1900-01-01'),
    city        VARCHAR(50) DEFAULT 'Nicosia'
);

CREATE TABLE staff (                                               -- subclass of persons, superclass of medics / sound_engineers
    person_id     INT PRIMARY KEY REFERENCES persons(person_id) ON DELETE CASCADE,
    hire_date     DATE NOT NULL DEFAULT CURRENT_DATE,
    hourly_rate   NUMERIC(6,2) NOT NULL CHECK (hourly_rate > 0),
    supervisor_id INT REFERENCES staff(person_id) ON DELETE SET NULL   -- recursive relationship "supervises" (1:N)
                  CHECK (supervisor_id <> person_id)
);

CREATE TABLE staff_skills (                                        -- multivalued attribute skills
    person_id   INT         NOT NULL REFERENCES staff(person_id) ON DELETE CASCADE,
    skill       VARCHAR(40) NOT NULL,
    PRIMARY KEY (person_id, skill)
);

CREATE TABLE medics (                                              -- specialization of staff
    person_id   INT PRIMARY KEY REFERENCES staff(person_id) ON DELETE CASCADE,
    license_no  VARCHAR(20) NOT NULL UNIQUE
);

CREATE TABLE sound_engineers (                                     -- specialization of staff
    person_id   INT PRIMARY KEY REFERENCES staff(person_id) ON DELETE CASCADE,
    cert_level  VARCHAR(10) NOT NULL CHECK (cert_level IN ('Junior', 'Senior', 'Lead'))
);

CREATE TABLE access_badges (                                       -- staff 1:1 access_badge (both total)
    badge_no    SERIAL PRIMARY KEY,
    person_id   INT NOT NULL UNIQUE REFERENCES staff(person_id) ON DELETE CASCADE,   -- UNIQUE makes it 1:1
    issue_date  DATE NOT NULL DEFAULT CURRENT_DATE,
    level       VARCHAR(10) NOT NULL DEFAULT 'Crew' CHECK (level IN ('Crew', 'Backstage', 'All Areas'))
);

-- ---------- places, artists, sponsors, equipment ----------
CREATE TABLE venues (
    venue_id    SERIAL PRIMARY KEY,
    name        VARCHAR(80) NOT NULL UNIQUE,
    capacity    INT         NOT NULL CHECK (capacity > 0),
    street      VARCHAR(80),                                       -- composite attribute address (street, city)
    city        VARCHAR(50) NOT NULL
);

CREATE TABLE artists (
    artist_id   SERIAL PRIMARY KEY,
    name        VARCHAR(80) NOT NULL UNIQUE,
    country     VARCHAR(50)
);

CREATE TABLE artist_genres (                                       -- multivalued attribute genre
    artist_id   INT         NOT NULL REFERENCES artists(artist_id) ON DELETE CASCADE,
    genre       VARCHAR(30) NOT NULL,
    PRIMARY KEY (artist_id, genre)
);

CREATE TABLE sponsors (
    sponsor_id  SERIAL PRIMARY KEY,
    name        VARCHAR(80) NOT NULL UNIQUE,
    industry    VARCHAR(50)
);

CREATE TABLE equipment (
    equipment_id SERIAL PRIMARY KEY,
    name         VARCHAR(80) NOT NULL UNIQUE,
    type         VARCHAR(30) NOT NULL CHECK (type IN ('Sound', 'Light', 'Stage', 'Safety'))
);

-- ---------- EVENT hierarchy (specialization) ----------
CREATE TABLE events (
    event_id    SERIAL PRIMARY KEY,
    venue_id    INT          NOT NULL REFERENCES venues(venue_id),          -- hosts (1:N, event total)
    name        VARCHAR(100) NOT NULL,
    event_date  DATE         NOT NULL,
    status      VARCHAR(15)  NOT NULL DEFAULT 'Planned'
                CHECK (status IN ('Planned', 'On Sale', 'Sold Out', 'Completed', 'Cancelled')),
    event_type  VARCHAR(10)  NOT NULL CHECK (event_type IN ('Festival', 'Concert')),   -- total + disjoint
    UNIQUE (event_id, event_type)
);

CREATE TABLE festivals (
    event_id    INT PRIMARY KEY,
    event_type  VARCHAR(10) NOT NULL DEFAULT 'Festival' CHECK (event_type = 'Festival'),
    num_days    INT NOT NULL DEFAULT 1 CHECK (num_days BETWEEN 1 AND 10),
    camping     BOOLEAN NOT NULL DEFAULT FALSE,
    FOREIGN KEY (event_id, event_type) REFERENCES events(event_id, event_type) ON DELETE CASCADE
);

CREATE TABLE concerts (
    event_id    INT PRIMARY KEY,
    event_type  VARCHAR(10) NOT NULL DEFAULT 'Concert' CHECK (event_type = 'Concert'),
    tour_name   VARCHAR(80),
    FOREIGN KEY (event_id, event_type) REFERENCES events(event_id, event_type) ON DELETE CASCADE
);

-- ---------- weak entity STAGE ----------
CREATE TABLE stages (
    event_id    INT         NOT NULL REFERENCES events(event_id) ON DELETE CASCADE,   -- identifying relationship "has"
    stage_no    INT         NOT NULL CHECK (stage_no > 0),                          -- partial key
    name        VARCHAR(50) NOT NULL,
    capacity    INT         NOT NULL CHECK (capacity > 0),
    PRIMARY KEY (event_id, stage_no)                                                -- owner key + partial key
);

-- ---------- link tables (M:N) ----------
CREATE TABLE performances (                                        -- artist M:N stage  (performs)
    artist_id   INT          NOT NULL REFERENCES artists(artist_id),
    event_id    INT          NOT NULL,
    stage_no    INT          NOT NULL,
    start_time  TIME         NOT NULL,
    fee         NUMERIC(10,2) NOT NULL CHECK (fee >= 0),
    PRIMARY KEY (artist_id, event_id, stage_no),
    FOREIGN KEY (event_id, stage_no) REFERENCES stages(event_id, stage_no) ON DELETE CASCADE
);

CREATE TABLE event_sponsors (                                      -- event M:N sponsor  (sponsors)
    event_id    INT NOT NULL REFERENCES events(event_id) ON DELETE CASCADE,
    sponsor_id  INT NOT NULL REFERENCES sponsors(sponsor_id),
    amount      NUMERIC(10,2) NOT NULL CHECK (amount > 0),
    package     VARCHAR(10) NOT NULL DEFAULT 'Bronze' CHECK (package IN ('Bronze', 'Silver', 'Gold')),
    PRIMARY KEY (event_id, sponsor_id)
);

CREATE TABLE staff_shifts (                                        -- staff M:N event  (works_at)
    person_id   INT  NOT NULL REFERENCES staff(person_id) ON DELETE CASCADE,
    event_id    INT  NOT NULL REFERENCES events(event_id) ON DELETE CASCADE,
    shift_date  DATE NOT NULL,
    hours       NUMERIC(4,1) NOT NULL CHECK (hours > 0 AND hours <= 16),
    PRIMARY KEY (person_id, event_id, shift_date)
);

CREATE TABLE equipment_provisions (                                -- ternary relationship "provides"
    event_id     INT NOT NULL REFERENCES events(event_id) ON DELETE CASCADE,     -- 1 : N : M
    sponsor_id   INT NOT NULL REFERENCES sponsors(sponsor_id),
    equipment_id INT NOT NULL REFERENCES equipment(equipment_id),
    quantity     INT NOT NULL CHECK (quantity > 0),
    PRIMARY KEY (event_id, sponsor_id, equipment_id)
);

-- ---------- tickets (1:N from events and from customers, both total) ----------
CREATE TABLE tickets (
    ticket_id     SERIAL PRIMARY KEY,
    event_id      INT NOT NULL REFERENCES events(event_id) ON DELETE CASCADE,       -- sells
    customer_id   INT NOT NULL REFERENCES customers(person_id),                     -- buys
    ticket_type   VARCHAR(10)   NOT NULL DEFAULT 'Standard' CHECK (ticket_type IN ('Standard', 'VIP', 'Student')),
    price         NUMERIC(8,2)  NOT NULL CHECK (price >= 0),
    purchase_date DATE          NOT NULL DEFAULT CURRENT_DATE
);

-- helpful indexes on foreign keys that are searched a lot
CREATE INDEX idx_tickets_event    ON tickets(event_id);
CREATE INDEX idx_tickets_customer ON tickets(customer_id);
CREATE INDEX idx_events_venue     ON events(venue_id);
