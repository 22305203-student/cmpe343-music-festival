-- =====================================================================
-- 04_queries.sql  (17 management queries)
-- =====================================================================

-- Q1. All events with venue and city (INNER JOIN, date format)
SELECT e.name AS event, e.event_type, v.name AS venue, v.city,
       TO_CHAR(e.event_date, 'DD Mon YYYY') AS event_date, e.status
FROM   events e
JOIN   venues v ON v.venue_id = e.venue_id
ORDER  BY e.event_date;

-- Q2. Tickets sold and revenue per event (JOIN, COUNT, SUM, GROUP BY)
SELECT e.name AS event, COUNT(t.ticket_id) AS tickets_sold, SUM(t.price) AS revenue
FROM   events e
JOIN   tickets t ON t.event_id = e.event_id
GROUP  BY e.name
ORDER  BY revenue DESC;

-- Q3. Tickets sold per event split by ticket type (COUNT with FILTER, conditional aggregation)
SELECT e.name AS event,
       COUNT(*) FILTER (WHERE t.ticket_type = 'Standard') AS standard,
       COUNT(*) FILTER (WHERE t.ticket_type = 'VIP')      AS vip,
       COUNT(*) FILTER (WHERE t.ticket_type = 'Student')  AS student,
       COUNT(*) AS total
FROM   events e
JOIN   tickets t ON t.event_id = e.event_id
GROUP  BY e.name
ORDER  BY total DESC;

-- Q4. Average ticket price for each ticket type (AVG, MIN, MAX)
SELECT ticket_type, COUNT(*) AS tickets, ROUND(AVG(price), 2) AS avg_price,
       MIN(price) AS cheapest, MAX(price) AS most_expensive
FROM   tickets
GROUP  BY ticket_type
ORDER  BY avg_price DESC;

-- Q5. Festivals with their length and camping option (ISA: events + festivals, CASE)
SELECT e.name AS festival, f.num_days AS days,
       CASE WHEN f.camping THEN 'Yes' ELSE 'No' END AS camping,
       TO_CHAR(e.event_date, 'FMMonth YYYY') AS month
FROM   events e
JOIN   festivals f ON f.event_id = e.event_id
ORDER  BY f.num_days DESC, e.name;

-- Q6. Artists with their genres, number of performances and total fees (LEFT JOIN, STRING_AGG)
SELECT a.name AS artist, a.country,
       (SELECT STRING_AGG(g.genre, ', ' ORDER BY g.genre) FROM artist_genres g WHERE g.artist_id = a.artist_id) AS genres,
       COUNT(p.event_id) AS performances,
       COALESCE(SUM(p.fee), 0) AS total_fees
FROM   artists a
LEFT   JOIN performances p ON p.artist_id = a.artist_id
GROUP  BY a.artist_id, a.name, a.country
ORDER  BY total_fees DESC;

-- Q7. Profit of each event = tickets + sponsors - artist fees - staff cost (CTE, subqueries)
WITH tick AS (SELECT event_id, SUM(price) AS amount FROM tickets GROUP BY event_id),
     spon AS (SELECT event_id, SUM(amount) AS amount FROM event_sponsors GROUP BY event_id),
     fees AS (SELECT event_id, SUM(fee) AS amount FROM performances GROUP BY event_id),
     crew AS (SELECT s.event_id, SUM(s.hours * st.hourly_rate) AS amount
              FROM staff_shifts s JOIN staff st ON st.person_id = s.person_id GROUP BY s.event_id)
SELECT e.name AS event, COALESCE(tick.amount, 0) AS tickets, COALESCE(spon.amount, 0) AS sponsors,
       COALESCE(fees.amount, 0) AS artist_fees, ROUND(COALESCE(crew.amount, 0), 2) AS staff_cost,
       ROUND(COALESCE(tick.amount,0) + COALESCE(spon.amount,0)
             - COALESCE(fees.amount,0) - COALESCE(crew.amount,0), 2) AS profit
FROM   events e
LEFT   JOIN tick USING (event_id) LEFT JOIN spon USING (event_id)
LEFT   JOIN fees USING (event_id) LEFT JOIN crew USING (event_id)
ORDER  BY profit DESC;

-- Q8. Customers who spent more than the average customer (subquery in HAVING)
SELECT p.full_name AS customer, c.city, COUNT(t.ticket_id) AS tickets, SUM(t.price) AS spent
FROM   customers c
JOIN   persons p ON p.person_id = c.person_id
JOIN   tickets t ON t.customer_id = c.person_id
GROUP  BY p.full_name, c.city
HAVING SUM(t.price) > (SELECT AVG(total) FROM (SELECT SUM(price) AS total FROM tickets GROUP BY customer_id) x)
ORDER  BY spent DESC;

-- Q9. Customers by age group (date function AGE, EXTRACT, CASE)
SELECT CASE WHEN age < 21 THEN 'Under 21'
            WHEN age BETWEEN 21 AND 30 THEN '21 - 30'
            ELSE 'Over 30' END AS age_group,
       COUNT(*) AS customers
FROM  (SELECT EXTRACT(YEAR FROM AGE(birth_date))::INT AS age FROM customers) x
GROUP BY 1
ORDER BY MIN(age);

-- Q10. Top 3 best paid artists with ranking (window function RANK)
SELECT * FROM (
    SELECT a.name AS artist, SUM(p.fee) AS total_fees,
           RANK() OVER (ORDER BY SUM(p.fee) DESC) AS rank
    FROM   artists a
    JOIN   performances p ON p.artist_id = a.artist_id
    GROUP  BY a.name
) r
WHERE rank <= 3;

-- Q11. Who supervises whom? (recursive relationship, SELF JOIN, COALESCE)
SELECT p.full_name AS employee, s.hourly_rate,
       COALESCE(bp.full_name, '- (top manager)') AS supervisor
FROM   staff s
JOIN   persons p ON p.person_id = s.person_id
LEFT   JOIN persons bp ON bp.person_id = s.supervisor_id
ORDER  BY s.supervisor_id NULLS FIRST, p.full_name;

-- Q12. Staff who are both medic and sound engineer (overlapping ISA, 3-table JOIN)
SELECT p.full_name AS staff_member, m.license_no, se.cert_level
FROM   medics m
JOIN   sound_engineers se ON se.person_id = m.person_id
JOIN   persons p ON p.person_id = m.person_id;

-- Q13. Staff cost per event = hours x hourly rate (JOIN, SUM, numeric functions)
SELECT e.name AS event, COUNT(DISTINCT s.person_id) AS staff, SUM(s.hours) AS total_hours,
       ROUND(SUM(s.hours * st.hourly_rate), 2) AS staff_cost
FROM   staff_shifts s
JOIN   staff st ON st.person_id = s.person_id
JOIN   events e ON e.event_id = s.event_id
GROUP  BY e.name
ORDER  BY staff_cost DESC;

-- Q14. Sponsors: events supported and money given (JOIN, SUM, HAVING)
SELECT sp.name AS sponsor, sp.industry, COUNT(*) AS events, SUM(es.amount) AS total_amount,
       STRING_AGG(DISTINCT es.package, '/' ORDER BY es.package) AS packages
FROM   sponsors sp
JOIN   event_sponsors es ON es.sponsor_id = sp.sponsor_id
GROUP  BY sp.name, sp.industry
HAVING SUM(es.amount) > 3000
ORDER  BY total_amount DESC;

-- Q15. Equipment provided by sponsors for each event (ternary relationship, 4 tables)
SELECT e.name AS event, sp.name AS sponsor, q.name AS equipment, q.type, pr.quantity
FROM   equipment_provisions pr
JOIN   events e     ON e.event_id = pr.event_id
JOIN   sponsors sp  ON sp.sponsor_id = pr.sponsor_id
JOIN   equipment q  ON q.equipment_id = pr.equipment_id
ORDER  BY e.event_date, sp.name;

-- Q16. People who are customers AND staff (overlapping ISA, string functions)
SELECT UPPER(p.full_name) AS name, LENGTH(p.full_name) AS name_length,
       SPLIT_PART(p.email, '@', 2) AS email_domain, c.city,
       TO_CHAR(s.hire_date, 'DD/MM/YYYY') AS hired
FROM   persons p
JOIN   customers c ON c.person_id = p.person_id
JOIN   staff s     ON s.person_id = p.person_id;

-- Q17. Monthly ticket sales with running total (date functions, window SUM)
SELECT TO_CHAR(purchase_date, 'YYYY-MM') AS month, COUNT(*) AS tickets, SUM(price) AS revenue,
       SUM(SUM(price)) OVER (ORDER BY TO_CHAR(purchase_date, 'YYYY-MM')) AS running_total
FROM   tickets
GROUP  BY TO_CHAR(purchase_date, 'YYYY-MM')
ORDER  BY month;
