-- =====================================================================
-- 03_modify.sql  (DML - INSERT / UPDATE / DELETE)
-- =====================================================================

-- ---------- INSERT ----------
-- 1) a new customer: first a person, then the customer subclass row (same person_id)
INSERT INTO persons (full_name, email)
VALUES ('Tuna Sezer', 'tuna.sezer@gmail.com');

INSERT INTO customers (person_id, birth_date, city)
VALUES ((SELECT person_id FROM persons WHERE email = 'tuna.sezer@gmail.com'), '2003-04-18', 'Nicosia');

-- 2) a ticket for the new customer (Winter Pop Concert)
INSERT INTO tickets (event_id, customer_id, ticket_type, price)
VALUES (4, (SELECT person_id FROM persons WHERE email = 'tuna.sezer@gmail.com'), 'Student', 28);

-- 3) a new artist with a genre (artist is not booked yet)
INSERT INTO artists (name, country) VALUES ('Olive Grove Collective', 'Cyprus');
INSERT INTO artist_genres (artist_id, genre)
VALUES ((SELECT artist_id FROM artists WHERE name = 'Olive Grove Collective'), 'Folk');

-- 4) a new shift for a staff member
INSERT INTO staff_shifts (person_id, event_id, shift_date, hours)
VALUES (24, 4, '2026-12-26', 8);

-- ---------- UPDATE ----------
-- 1) open ticket sales for the Spring Indie Festival
UPDATE events SET status = 'On Sale' WHERE name = 'Spring Indie Festival';

-- 2) raise VIP prices of the Winter Pop Concert by 10%
UPDATE tickets SET price = ROUND(price * 1.10, 2)
WHERE event_id = 4 AND ticket_type = 'VIP';

-- 3) pop artists get a 5% fee increase for future events
UPDATE performances SET fee = ROUND(fee * 1.05, 2)
WHERE artist_id IN (SELECT artist_id FROM artist_genres WHERE genre = 'Pop')
  AND event_id  IN (SELECT event_id FROM events WHERE event_date > CURRENT_DATE);

-- 4) supervisors get a 5% raise
UPDATE staff SET hourly_rate = ROUND(hourly_rate * 1.05, 2)
WHERE person_id IN (SELECT DISTINCT supervisor_id FROM staff WHERE supervisor_id IS NOT NULL);

-- ---------- DELETE ----------
-- 1) remove the artist that was never booked (its genre rows go with it: ON DELETE CASCADE)
DELETE FROM artists
WHERE artist_id NOT IN (SELECT artist_id FROM performances);

-- 2) remove customers who never bought a ticket (the persons rows stay)
DELETE FROM customers
WHERE person_id NOT IN (SELECT customer_id FROM tickets);

-- 3) remove the lowest-paid booking of the Spring Indie Festival
DELETE FROM performances
WHERE event_id = 5 AND fee < 1000;

-- 4) remove a staff shift that was planned by mistake
DELETE FROM staff_shifts
WHERE event_id = 6 AND person_id = 24;
