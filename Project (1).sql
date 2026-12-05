DROP VIEW v_booking_details;
DROP VIEW v_member_summary;
DROP VIEW v_pending_requests;
DROP FUNCTION fn_member_spent;
DROP PROCEDURE book_court;
DROP PROCEDURE approve_request;
DROP PROCEDURE reject_request;
DROP PROCEDURE add_sport;
DROP TABLE booking_request  CASCADE CONSTRAINTS;
DROP TABLE cancellation_log CASCADE CONSTRAINTS;
DROP TABLE payment          CASCADE CONSTRAINTS;
DROP TABLE reservation      CASCADE CONSTRAINTS;
DROP TABLE time_slot        CASCADE CONSTRAINTS;
DROP TABLE member           CASCADE CONSTRAINTS;
DROP TABLE court            CASCADE CONSTRAINTS;
DROP TABLE sport            CASCADE CONSTRAINTS;
DROP TABLE admin            CASCADE CONSTRAINTS;
DROP SEQUENCE seq_log;


CREATE TABLE admin (
    admin_id     NUMBER(3)     PRIMARY KEY,
    name         VARCHAR2(50)  NOT NULL,
    email        VARCHAR2(60)  NOT NULL UNIQUE,
    phone        VARCHAR2(15),
    role         VARCHAR2(10)  NOT NULL CHECK (role IN ('Manager', 'Staff'))
);

CREATE TABLE sport (
    sport_id     NUMBER(3)     PRIMARY KEY,
    sport_name   VARCHAR2(30)  NOT NULL UNIQUE,
    max_players  NUMBER(2)     NOT NULL CHECK (max_players BETWEEN 1 AND 20),
    added_by     NUMBER(3)     NOT NULL,
    CONSTRAINT fk_sport_admin FOREIGN KEY (added_by) REFERENCES admin(admin_id)
);

CREATE TABLE court (
    court_id     NUMBER(3)     PRIMARY KEY,
    court_name   VARCHAR2(40)  NOT NULL,
    sport_id     NUMBER(3)     NOT NULL,
    location     VARCHAR2(40)  NOT NULL,
    hourly_fee   NUMBER(6,2)   NOT NULL CHECK (hourly_fee >= 0),
    status       VARCHAR2(12)  DEFAULT 'Open' NOT NULL
                 CHECK (status IN ('Open', 'Maintenance')),
    CONSTRAINT fk_court_sport FOREIGN KEY (sport_id) REFERENCES sport(sport_id)
);

CREATE TABLE member (
    member_id    NUMBER(5)     PRIMARY KEY,
    name         VARCHAR2(50)  NOT NULL,
    email        VARCHAR2(60)  NOT NULL UNIQUE,
    phone        VARCHAR2(15),
    member_type  VARCHAR2(10)  NOT NULL
                 CHECK (member_type IN ('Student', 'Faculty', 'Staff')),
    join_date    DATE          DEFAULT SYSDATE NOT NULL
);

CREATE TABLE time_slot (
    slot_id      NUMBER(2)     PRIMARY KEY,
    start_time   VARCHAR2(5)   NOT NULL,
    end_time     VARCHAR2(5)   NOT NULL,
    CONSTRAINT chk_slot_order CHECK (start_time < end_time),
    CONSTRAINT uq_slot_start  UNIQUE (start_time)
);

CREATE TABLE reservation (
    reservation_id NUMBER(6)   PRIMARY KEY,
    member_id      NUMBER(5)   NOT NULL,
    court_id       NUMBER(3)   NOT NULL,
    slot_id        NUMBER(2)   NOT NULL,
    booking_date   DATE        NOT NULL,
    status         VARCHAR2(10) DEFAULT 'Booked' NOT NULL
                   CHECK (status IN ('Booked', 'Completed', 'NoShow')),
    CONSTRAINT fk_res_member FOREIGN KEY (member_id) REFERENCES member(member_id),
    CONSTRAINT fk_res_court  FOREIGN KEY (court_id)  REFERENCES court(court_id),
    CONSTRAINT fk_res_slot   FOREIGN KEY (slot_id)   REFERENCES time_slot(slot_id),
    CONSTRAINT uq_no_double_booking UNIQUE (court_id, slot_id, booking_date)
);

CREATE TABLE payment (
    payment_id     NUMBER(6)    PRIMARY KEY,
    reservation_id NUMBER(6)    NOT NULL UNIQUE,
    amount         NUMBER(6,2)  NOT NULL CHECK (amount >= 0),
    method         VARCHAR2(10) NOT NULL CHECK (method IN ('Cash', 'bKash', 'Card')),
    paid_on        DATE         NOT NULL,
    CONSTRAINT fk_pay_res FOREIGN KEY (reservation_id)
        REFERENCES reservation(reservation_id) ON DELETE CASCADE
);

CREATE TABLE booking_request (
    request_id     NUMBER(6)    PRIMARY KEY,
    member_id      NUMBER(5)    NOT NULL,
    court_id       NUMBER(3)    NOT NULL,
    slot_id        NUMBER(2)    NOT NULL,
    wanted_date    DATE         NOT NULL,
    requested_on   DATE         DEFAULT SYSDATE NOT NULL,
    status         VARCHAR2(10) DEFAULT 'Pending' NOT NULL
                   CHECK (status IN ('Pending', 'Approved', 'Rejected')),
    admin_id       NUMBER(3),
    handled_on     DATE,
    reservation_id NUMBER(6)    UNIQUE,
    note           VARCHAR2(100),
    CONSTRAINT fk_req_member FOREIGN KEY (member_id) REFERENCES member(member_id),
    CONSTRAINT fk_req_court  FOREIGN KEY (court_id)  REFERENCES court(court_id),
    CONSTRAINT fk_req_slot   FOREIGN KEY (slot_id)   REFERENCES time_slot(slot_id),
    CONSTRAINT fk_req_admin  FOREIGN KEY (admin_id)  REFERENCES admin(admin_id),
    CONSTRAINT fk_req_res    FOREIGN KEY (reservation_id) REFERENCES reservation(reservation_id)
        ON DELETE SET NULL,
    CONSTRAINT chk_req_dates CHECK (requested_on <= wanted_date),
    CONSTRAINT chk_req_handled CHECK (
        (status = 'Pending'  AND admin_id IS NULL     AND handled_on IS NULL) OR
        (status <> 'Pending' AND admin_id IS NOT NULL AND handled_on IS NOT NULL))
);

CREATE TABLE cancellation_log (
    log_id         NUMBER(6)    PRIMARY KEY,
    reservation_id NUMBER(6)    NOT NULL,
    member_id      NUMBER(5)    NOT NULL,
    court_id       NUMBER(3)    NOT NULL,
    booking_date   DATE         NOT NULL,
    cancelled_on   DATE         DEFAULT SYSDATE NOT NULL
);

CREATE SEQUENCE seq_log START WITH 1 INCREMENT BY 1;

--- Insert Sample Data then commits.
INSERT INTO admin VALUES (1, 'Nazmul Karim',  'nazmul.karim@example.com',  '01811000001', 'Manager');
INSERT INTO admin VALUES (2, 'Sharmin Akter', 'sharmin.akter@example.com', '01811000002', 'Staff');

INSERT INTO sport VALUES (1, 'Badminton', 4, 1);
INSERT INTO sport VALUES (2, 'Table Tennis', 4, 1);
INSERT INTO sport VALUES (3, 'Basketball', 10, 2);
INSERT INTO sport VALUES (4, 'Futsal', 10, 2);

INSERT INTO court VALUES (101, 'Badminton Court A', 1, 'Indoor Hall', 200, 'Open');
INSERT INTO court VALUES (102, 'Badminton Court B', 1, 'Indoor Hall', 200, 'Open');
INSERT INTO court VALUES (103, 'TT Table 1', 2, 'Games Room', 100, 'Open');
INSERT INTO court VALUES (104, 'TT Table 2', 2, 'Games Room', 100, 'Maintenance');
INSERT INTO court VALUES (105, 'Basketball Court', 3, 'Rooftop', 400, 'Open');
INSERT INTO court VALUES (106, 'Futsal Ground', 4, 'Outdoor Field', 500, 'Open');

INSERT INTO member VALUES (1001, 'Ayesha Rahman', 'ayesha.rahman@example.com', '01711000137', 'Student', DATE '2026-01-27');
INSERT INTO member VALUES (1002, 'Tanvir Hasan', 'tanvir.hasan@example.com', '01711000274', 'Student', DATE '2026-02-13');
INSERT INTO member VALUES (1003, 'Nusrat Jahan', 'nusrat.jahan@example.com', '01711000411', 'Student', DATE '2026-03-02');
INSERT INTO member VALUES (1004, 'Rafiq Islam', 'rafiq.islam@example.com', '01711000548', 'Faculty', DATE '2026-03-19');
INSERT INTO member VALUES (1005, 'Sadia Akter', 'sadia.akter@example.com', '01711000685', 'Student', DATE '2026-04-05');
INSERT INTO member VALUES (1006, 'Imran Hossain', 'imran.hossain@example.com', '01711000822', 'Student', DATE '2026-04-22');
INSERT INTO member VALUES (1007, 'Farhana Yasmin', 'farhana.yasmin@example.com', '01711000959', 'Staff', DATE '2026-05-09');
INSERT INTO member VALUES (1008, 'Mehedi Hasan', 'mehedi.hasan@example.com', '01711001096', 'Student', DATE '2026-05-26');
INSERT INTO member VALUES (1009, 'Tahmina Sultana', 'tahmina.sultana@example.com', '01711001233', 'Faculty', DATE '2026-06-12');
INSERT INTO member VALUES (1010, 'Arif Chowdhury', 'arif.chowdhury@example.com', '01711001370', 'Student', DATE '2026-06-29');
INSERT INTO member VALUES (1011, 'Riya Das', 'riya.das@example.com', '01711001507', 'Student', DATE '2026-07-16');
INSERT INTO member VALUES (1012, 'Kamal Uddin', 'kamal.uddin@example.com', '01711001644', 'Staff', DATE '2026-11-25');

INSERT INTO time_slot VALUES (1, '08:00', '09:00');
INSERT INTO time_slot VALUES (2, '09:00', '10:00');
INSERT INTO time_slot VALUES (3, '16:00', '17:00');
INSERT INTO time_slot VALUES (4, '17:00', '18:00');
INSERT INTO time_slot VALUES (5, '18:00', '19:00');
INSERT INTO time_slot VALUES (6, '19:00', '20:00');

INSERT INTO reservation VALUES (1, 1003, 102, 1, DATE '2026-11-23', 'Completed');
INSERT INTO reservation VALUES (2, 1003, 103, 4, DATE '2026-11-24', 'NoShow');
INSERT INTO reservation VALUES (3, 1002, 103, 5, DATE '2026-11-24', 'NoShow');
INSERT INTO reservation VALUES (4, 1001, 103, 5, DATE '2026-11-25', 'Completed');
INSERT INTO reservation VALUES (5, 1002, 105, 5, DATE '2026-11-25', 'Completed');
INSERT INTO reservation VALUES (6, 1011, 106, 1, DATE '2026-11-26', 'Completed');
INSERT INTO reservation VALUES (7, 1006, 103, 5, DATE '2026-11-26', 'Completed');
INSERT INTO reservation VALUES (8, 1010, 106, 5, DATE '2026-11-27', 'Completed');
INSERT INTO reservation VALUES (9, 1002, 101, 5, DATE '2026-11-28', 'Completed');
INSERT INTO reservation VALUES (10, 1009, 103, 6, DATE '2026-11-28', 'NoShow');
INSERT INTO reservation VALUES (11, 1006, 101, 3, DATE '2026-11-29', 'Completed');
INSERT INTO reservation VALUES (12, 1001, 101, 3, DATE '2026-11-30', 'Completed');
INSERT INTO reservation VALUES (13, 1010, 103, 6, DATE '2026-11-30', 'Completed');
INSERT INTO reservation VALUES (14, 1008, 105, 2, DATE '2026-12-02', 'Completed');
INSERT INTO reservation VALUES (15, 1007, 101, 5, DATE '2026-12-02', 'Completed');
INSERT INTO reservation VALUES (16, 1004, 103, 6, DATE '2026-12-02', 'Completed');
INSERT INTO reservation VALUES (17, 1005, 105, 6, DATE '2026-12-02', 'Completed');
INSERT INTO reservation VALUES (18, 1010, 106, 3, DATE '2026-12-04', 'Booked');
INSERT INTO reservation VALUES (19, 1009, 106, 4, DATE '2026-12-04', 'Booked');
INSERT INTO reservation VALUES (20, 1003, 106, 5, DATE '2026-12-04', 'Booked');
INSERT INTO reservation VALUES (21, 1002, 106, 6, DATE '2026-12-04', 'Booked');
INSERT INTO reservation VALUES (22, 1006, 101, 5, DATE '2026-12-05', 'Booked');
INSERT INTO reservation VALUES (23, 1009, 106, 5, DATE '2026-12-05', 'Booked');
INSERT INTO reservation VALUES (24, 1003, 101, 6, DATE '2026-12-05', 'Booked');
INSERT INTO reservation VALUES (25, 1001, 102, 3, DATE '2026-12-06', 'Booked');
INSERT INTO reservation VALUES (26, 1006, 105, 4, DATE '2026-12-06', 'Booked');
INSERT INTO reservation VALUES (27, 1001, 101, 5, DATE '2026-12-06', 'Booked');
INSERT INTO reservation VALUES (28, 1008, 103, 6, DATE '2026-12-06', 'Booked');
INSERT INTO reservation VALUES (29, 1008, 103, 3, DATE '2026-12-07', 'Booked');
INSERT INTO reservation VALUES (30, 1009, 103, 4, DATE '2026-12-07', 'Booked');
INSERT INTO reservation VALUES (31, 1009, 105, 4, DATE '2026-12-07', 'Booked');
INSERT INTO reservation VALUES (32, 1003, 101, 3, DATE '2026-12-08', 'Booked');
INSERT INTO reservation VALUES (33, 1001, 103, 3, DATE '2026-12-08', 'Booked');
INSERT INTO reservation VALUES (34, 1008, 103, 4, DATE '2026-12-08', 'Booked');
INSERT INTO reservation VALUES (35, 1002, 103, 6, DATE '2026-12-08', 'Booked');
INSERT INTO reservation VALUES (36, 1006, 106, 5, DATE '2026-12-09', 'Booked');

INSERT INTO payment VALUES (1, 1, 200, 'bKash', DATE '2026-11-23');
INSERT INTO payment VALUES (2, 2, 100, 'bKash', DATE '2026-11-23');
INSERT INTO payment VALUES (3, 3, 100, 'Cash', DATE '2026-11-22');
INSERT INTO payment VALUES (4, 4, 100, 'Cash', DATE '2026-11-25');
INSERT INTO payment VALUES (5, 5, 400, 'bKash', DATE '2026-11-24');
INSERT INTO payment VALUES (6, 6, 500, 'Card', DATE '2026-11-26');
INSERT INTO payment VALUES (7, 7, 100, 'bKash', DATE '2026-11-24');
INSERT INTO payment VALUES (8, 8, 500, 'Cash', DATE '2026-11-25');
INSERT INTO payment VALUES (9, 9, 200, 'bKash', DATE '2026-11-26');
INSERT INTO payment VALUES (10, 10, 100, 'bKash', DATE '2026-11-28');
INSERT INTO payment VALUES (11, 11, 200, 'bKash', DATE '2026-11-29');
INSERT INTO payment VALUES (12, 12, 200, 'bKash', DATE '2026-11-28');
INSERT INTO payment VALUES (13, 13, 100, 'bKash', DATE '2026-11-29');
INSERT INTO payment VALUES (14, 14, 400, 'bKash', DATE '2026-12-02');
INSERT INTO payment VALUES (15, 15, 200, 'Card', DATE '2026-12-02');
INSERT INTO payment VALUES (16, 16, 100, 'bKash', DATE '2026-12-01');
INSERT INTO payment VALUES (17, 17, 400, 'Card', DATE '2026-11-30');
INSERT INTO payment VALUES (18, 20, 500, 'bKash', DATE '2026-12-02');
INSERT INTO payment VALUES (19, 21, 500, 'bKash', DATE '2026-12-03');
INSERT INTO payment VALUES (20, 22, 200, 'bKash', DATE '2026-12-04');
INSERT INTO payment VALUES (21, 24, 200, 'bKash', DATE '2026-12-03');
INSERT INTO payment VALUES (22, 25, 200, 'bKash', DATE '2026-12-03');
INSERT INTO payment VALUES (23, 26, 400, 'Card', DATE '2026-12-04');
INSERT INTO payment VALUES (24, 27, 200, 'Card', DATE '2026-12-03');
INSERT INTO payment VALUES (25, 28, 100, 'Card', DATE '2026-12-04');
INSERT INTO payment VALUES (26, 29, 100, 'Cash', DATE '2026-12-03');
INSERT INTO payment VALUES (27, 30, 100, 'bKash', DATE '2026-12-03');
INSERT INTO payment VALUES (28, 32, 200, 'bKash', DATE '2026-12-03');
INSERT INTO payment VALUES (29, 33, 100, 'Card', DATE '2026-12-04');
INSERT INTO payment VALUES (30, 35, 100, 'bKash', DATE '2026-12-04');

INSERT INTO booking_request VALUES (1, 1006, 101, 5, DATE '2026-12-05', DATE '2026-12-02', 'Approved', 1, DATE '2026-12-02', 22, NULL);
INSERT INTO booking_request VALUES (2, 1001, 102, 3, DATE '2026-12-06', DATE '2026-12-03', 'Approved', 2, DATE '2026-12-03', 25, NULL);
INSERT INTO booking_request VALUES (3, 1001, 101, 5, DATE '2026-12-06', DATE '2026-12-03', 'Approved', 1, DATE '2026-12-03', 27, NULL);
INSERT INTO booking_request VALUES (4, 1009, 103, 4, DATE '2026-12-07', DATE '2026-12-04', 'Approved', 2, DATE '2026-12-04', 30, NULL);
INSERT INTO booking_request VALUES (5, 1003, 101, 3, DATE '2026-12-08', DATE '2026-12-04', 'Approved', 1, DATE '2026-12-04', 32, NULL);
INSERT INTO booking_request VALUES (6, 1006, 106, 5, DATE '2026-12-09', DATE '2026-12-04', 'Approved', 2, DATE '2026-12-04', 36, NULL);
INSERT INTO booking_request VALUES (7, 1011, 101, 5, DATE '2026-12-05', DATE '2026-12-03', 'Rejected', 1, DATE '2026-12-03', NULL, 'Slot already booked');
INSERT INTO booking_request VALUES (8, 1005, 104, 3, DATE '2026-12-06', DATE '2026-12-03', 'Rejected', 2, DATE '2026-12-03', NULL, 'Court under maintenance');
INSERT INTO booking_request VALUES (9, 1004, 106, 5, DATE '2026-12-09', DATE '2026-12-04', 'Rejected', 1, DATE '2026-12-04', NULL, 'Slot already booked');
INSERT INTO booking_request VALUES (10, 1012, 102, 4, DATE '2026-12-06', DATE '2026-12-04', 'Pending', NULL, NULL, NULL, NULL);
INSERT INTO booking_request VALUES (11, 1011, 105, 5, DATE '2026-12-07', DATE '2026-12-04', 'Pending', NULL, NULL, NULL, NULL);
INSERT INTO booking_request VALUES (12, 1007, 101, 4, DATE '2026-12-08', DATE '2026-12-04', 'Pending', NULL, NULL, NULL, NULL);
INSERT INTO booking_request VALUES (13, 1005, 103, 4, DATE '2026-12-08', DATE '2026-12-04', 'Pending', NULL, NULL, NULL, NULL);

COMMIT;

-- Create Views.
CREATE OR REPLACE VIEW v_booking_details AS
SELECT r.reservation_id,
       r.booking_date,
       t.start_time || '-' || t.end_time AS slot,
       c.court_name,
       s.sport_name,
       m.name        AS member_name,
       m.member_type,
       r.status
FROM   reservation r
JOIN   member    m ON m.member_id = r.member_id
JOIN   court     c ON c.court_id  = r.court_id
JOIN   sport     s ON s.sport_id  = c.sport_id
JOIN   time_slot t ON t.slot_id   = r.slot_id;

CREATE OR REPLACE VIEW v_member_summary AS
SELECT m.member_id,
       m.name,
       m.member_type,
       COUNT(r.reservation_id)                                   AS total_bookings,
       SUM(CASE WHEN r.status = 'Completed' THEN 1 ELSE 0 END)   AS completed,
       SUM(CASE WHEN r.status = 'NoShow'    THEN 1 ELSE 0 END)   AS no_shows
FROM   member m
LEFT JOIN reservation r ON r.member_id = m.member_id
GROUP BY m.member_id, m.name, m.member_type;

CREATE OR REPLACE VIEW v_pending_requests AS
SELECT q.request_id,
       q.wanted_date,
       t.start_time,
       t.start_time || '-' || t.end_time AS slot,
       c.court_name,
       s.sport_name,
       m.name AS member_name,
       q.requested_on
FROM   booking_request q
JOIN   member    m ON m.member_id = q.member_id
JOIN   court     c ON c.court_id  = q.court_id
JOIN   sport     s ON s.sport_id  = c.sport_id
JOIN   time_slot t ON t.slot_id   = q.slot_id
WHERE  q.status = 'Pending';

-- Create Function & Procedures: Defines a function to calculate member spending and four procedures to automate bookings and admin actions.
CREATE OR REPLACE FUNCTION fn_member_spent (
    p_member_id IN NUMBER
) RETURN NUMBER IS
    v_total NUMBER;
BEGIN
    SELECT NVL(SUM(p.amount), 0)
    INTO   v_total
    FROM   payment p
    JOIN   reservation r ON r.reservation_id = p.reservation_id
    WHERE  r.member_id = p_member_id;
    RETURN v_total;
END;
/

CREATE OR REPLACE PROCEDURE book_court (
    p_member_id IN  NUMBER,
    p_court_id  IN  NUMBER,
    p_slot_id   IN  NUMBER,
    p_date      IN  DATE,
    p_new_id    OUT NUMBER
) IS
BEGIN
    SELECT NVL(MAX(reservation_id), 0) + 1 INTO p_new_id FROM reservation;

    INSERT INTO reservation (reservation_id, member_id, court_id, slot_id, booking_date, status)
    VALUES (p_new_id, p_member_id, p_court_id, p_slot_id, p_date, 'Booked');
END;
/

CREATE OR REPLACE PROCEDURE approve_request (
    p_request_id IN NUMBER,
    p_admin_id   IN NUMBER
) IS
    v_req   booking_request%ROWTYPE;
    v_taken NUMBER;
    v_res   NUMBER;
BEGIN
    SELECT * INTO v_req FROM booking_request WHERE request_id = p_request_id;

    IF v_req.status <> 'Pending' THEN
        RAISE_APPLICATION_ERROR(-20002, 'Request ' || p_request_id || ' is already ' || v_req.status || '.');
    END IF;

    SELECT COUNT(*) INTO v_taken
    FROM   reservation
    WHERE  court_id = v_req.court_id
    AND    slot_id = v_req.slot_id
    AND    booking_date = v_req.wanted_date;

    IF v_taken > 0 THEN
        UPDATE booking_request
        SET    status = 'Rejected', admin_id = p_admin_id, handled_on = SYSDATE,
               note = 'Slot already booked'
        WHERE  request_id = p_request_id;
        DBMS_OUTPUT.PUT_LINE('Request ' || p_request_id || ' rejected: slot already booked.');
    ELSE
        book_court(v_req.member_id, v_req.court_id, v_req.slot_id, v_req.wanted_date, v_res);
        UPDATE booking_request
        SET    status = 'Approved', admin_id = p_admin_id, handled_on = SYSDATE,
               reservation_id = v_res
        WHERE  request_id = p_request_id;
        DBMS_OUTPUT.PUT_LINE('Request ' || p_request_id || ' approved. Reservation id = ' || v_res);
    END IF;
END;
/

CREATE OR REPLACE PROCEDURE reject_request (
    p_request_id IN NUMBER,
    p_admin_id   IN NUMBER,
    p_note       IN VARCHAR2
) IS
BEGIN
    UPDATE booking_request
    SET    status = 'Rejected', admin_id = p_admin_id, handled_on = SYSDATE, note = p_note
    WHERE  request_id = p_request_id AND status = 'Pending';

    IF SQL%ROWCOUNT = 0 THEN
        RAISE_APPLICATION_ERROR(-20003, 'Request ' || p_request_id || ' is not pending.');
    END IF;
END;
/

CREATE OR REPLACE PROCEDURE add_sport (
    p_admin_id    IN  NUMBER,
    p_sport_name  IN  VARCHAR2,
    p_max_players IN  NUMBER,
    p_new_id      OUT NUMBER
) IS
BEGIN
    SELECT NVL(MAX(sport_id), 0) + 1 INTO p_new_id FROM sport;
    INSERT INTO sport (sport_id, sport_name, max_players, added_by)
    VALUES (p_new_id, p_sport_name, p_max_players, p_admin_id);
END;
/

-- Create Triggers: Implements two automated triggers to block bookings on maintenance courts and log deleted reservations.
CREATE OR REPLACE TRIGGER trg_court_must_be_open
BEFORE INSERT ON reservation
FOR EACH ROW
DECLARE
    v_status court.status%TYPE;
BEGIN
    SELECT status INTO v_status FROM court WHERE court_id = :NEW.court_id;
    IF v_status = 'Maintenance' THEN
        RAISE_APPLICATION_ERROR(-20001, 'Court ' || :NEW.court_id || ' is under maintenance.');
    END IF;
END;
/

CREATE OR REPLACE TRIGGER trg_log_cancellation
AFTER DELETE ON reservation
FOR EACH ROW
BEGIN
    INSERT INTO cancellation_log (log_id, reservation_id, member_id, court_id, booking_date, cancelled_on)
    VALUES (seq_log.NEXTVAL, :OLD.reservation_id, :OLD.member_id, :OLD.court_id, :OLD.booking_date, SYSDATE);
END;
/

-- Basic Queries & Joins (Q1-Q3): Retrieves available courts and fees, searches members by partial name, and lists upcoming bookings using a view.
--Q1. Which courts can be booked right now, and how much do they cost?
SELECT c.court_id, c.court_name, s.sport_name, c.location, c.hourly_fee
FROM   court c
JOIN   sport s ON s.sport_id = c.sport_id
WHERE  c.status = 'Open'
ORDER BY c.hourly_fee, c.court_name;

---Q2. Find a member by part of the name (search box).
SELECT member_id, name, member_type, email
FROM   member
WHERE  LOWER(name) LIKE '%hasan%';

---Q3. Upcoming bookings from today (uses VIEW v_booking_details).
SELECT reservation_id, booking_date, slot, court_name, member_name
FROM   v_booking_details
WHERE  booking_date >= DATE '2026-12-04'
ORDER BY booking_date, slot;

--Aggregates & Grouping (Q4-Q8).
---Q4. How many times was each court booked?
SELECT c.court_name, COUNT(r.reservation_id) AS bookings
FROM   court c
LEFT JOIN reservation r ON r.court_id = c.court_id
GROUP BY c.court_name
ORDER BY bookings DESC;

---Q5. Peak hours: which time slots are most popular?
SELECT t.start_time || '-' || t.end_time AS slot, COUNT(*) AS bookings
FROM   reservation r
JOIN   time_slot t ON t.slot_id = r.slot_id
GROUP BY t.start_time, t.end_time
ORDER BY bookings DESC;

---Q6. Money collected per sport.
SELECT s.sport_name, COUNT(p.payment_id) AS payments, SUM(p.amount) AS total_taka
FROM   payment p
JOIN   reservation r ON r.reservation_id = p.reservation_id
JOIN   court c       ON c.court_id = r.court_id
JOIN   sport s       ON s.sport_id = c.sport_id
GROUP BY s.sport_name
ORDER BY total_taka DESC;

---Q7. Regular players: members with more than 3 bookings (HAVING).
SELECT m.name, COUNT(*) AS bookings
FROM   member m
JOIN   reservation r ON r.member_id = m.member_id
GROUP BY m.name
HAVING COUNT(*) > 3
ORDER BY bookings DESC;

---Q8. Payment method share (CASE inside an aggregate).
SELECT method,
       COUNT(*)                                     AS payments,
       SUM(amount)                                  AS total_taka,
       SUM(CASE WHEN amount >= 400 THEN 1 ELSE 0 END) AS big_payments
FROM   payment
GROUP BY method;

--Subqueries & Set Operations (Q9-Q13): Finds inactive members, counts no-shows, spots unpaid bookings, checks free court slots, and finds dual-sport players.
---Q9. Members who have never booked a court (NOT EXISTS).
SELECT m.member_id, m.name, m.join_date
FROM   member m
WHERE  NOT EXISTS (SELECT 1 FROM reservation r WHERE r.member_id = m.member_id);

---Q10. Members who missed a booking (no-show), with how many times (IN subquery).
SELECT name, member_type,
       (SELECT COUNT(*) FROM reservation r
        WHERE r.member_id = m.member_id AND r.status = 'NoShow') AS no_shows
FROM   member m
WHERE  member_id IN (SELECT member_id FROM reservation WHERE status = 'NoShow');

---Q11. Upcoming bookings that are not paid yet (LEFT OUTER JOIN ... IS NULL).
SELECT r.reservation_id, r.booking_date, c.court_name, m.name, c.hourly_fee AS amount_due
FROM   reservation r
JOIN   court  c ON c.court_id  = r.court_id
JOIN   member m ON m.member_id = r.member_id
LEFT JOIN payment p ON p.reservation_id = r.reservation_id
WHERE  r.status = 'Booked' AND p.payment_id IS NULL
ORDER BY r.booking_date;

---Q12. Free slots for Badminton Court A on 2026-12-05 (NOT IN subquery).
SELECT t.slot_id, t.start_time || '-' || t.end_time AS free_slot
FROM   time_slot t
WHERE  t.slot_id NOT IN (SELECT r.slot_id
                         FROM   reservation r
                         WHERE  r.court_id = 101
                         AND    r.booking_date = DATE '2026-12-05')
ORDER BY t.slot_id;

---Q13. Members who played both Badminton and Futsal (INTERSECT).
SELECT m.name FROM member m
JOIN reservation r ON r.member_id = m.member_id
JOIN court c ON c.court_id = r.court_id
WHERE c.sport_id = 1
INTERSECT
SELECT m.name FROM member m
JOIN reservation r ON r.member_id = m.member_id
JOIN court c ON c.court_id = r.court_id
WHERE c.sport_id = 4;

--Common Table Expressions & Window Functions (Q14-Q16): Uses a CTE to find above-average spenders and window functions to rank members and courts.
---Q14. Members who spent more than the average member (that has paid at least once).
WITH member_spend AS (
    SELECT r.member_id, SUM(p.amount) AS spent
    FROM   payment p
    JOIN   reservation r ON r.reservation_id = p.reservation_id
    GROUP BY r.member_id
)
SELECT m.name, ms.spent
FROM   member_spend ms
JOIN   member m ON m.member_id = ms.member_id
WHERE  ms.spent > (SELECT AVG(spent) FROM member_spend)
ORDER BY ms.spent DESC;

---Q15. Rank members by number of bookings (RANK vs DENSE_RANK).
SELECT m.name,
       COUNT(r.reservation_id) AS bookings,
       RANK()       OVER (ORDER BY COUNT(r.reservation_id) DESC) AS rnk,
       DENSE_RANK() OVER (ORDER BY COUNT(r.reservation_id) DESC) AS dense_rnk
FROM   member m
JOIN   reservation r ON r.member_id = m.member_id
GROUP BY m.name
ORDER BY rnk, m.name;

---Q16. Most used court inside each sport (PARTITION BY).
SELECT sport_name, court_name, bookings, rank_in_sport
FROM (
    SELECT s.sport_name, c.court_name, COUNT(r.reservation_id) AS bookings,
           RANK() OVER (PARTITION BY s.sport_name
                        ORDER BY COUNT(r.reservation_id) DESC) AS rank_in_sport
    FROM   court c
    JOIN   sport s ON s.sport_id = c.sport_id
    LEFT JOIN reservation r ON r.court_id = c.court_id
    GROUP BY s.sport_name, c.court_name
)
ORDER BY sport_name, rank_in_sport;

-- View, Function & Admin Reporting Queries (Q17-Q21): Combines views and functions for member spending, orders pending requests, and tracks admin activity.
---Q17. Member summary (VIEW v_member_summary) plus total spent (FUNCTION fn_member_spent).
SELECT member_id, name, member_type, total_bookings, completed, no_shows,
       fn_member_spent(member_id) AS spent_taka
FROM   v_member_summary
ORDER BY total_bookings DESC, name;

---Q18. Pending booking requests, in order of date and time (uses VIEW v_pending_requests).
SELECT request_id, wanted_date, slot, court_name, member_name, requested_on
FROM   v_pending_requests
ORDER BY wanted_date, start_time;

---Q19. How many requests each admin approved and rejected.
SELECT a.name AS admin_name, a.role,
       SUM(CASE WHEN q.status = 'Approved' THEN 1 ELSE 0 END) AS approved,
       SUM(CASE WHEN q.status = 'Rejected' THEN 1 ELSE 0 END) AS rejected,
       COUNT(q.request_id)                                    AS total_handled
FROM   admin a
LEFT JOIN booking_request q ON q.admin_id = a.admin_id
GROUP BY a.name, a.role
ORDER BY total_handled DESC;

---Q20. Share of requests in each status (window function SUM OVER).
SELECT status,
       COUNT(*) AS requests,
       ROUND(100 * COUNT(*) / SUM(COUNT(*)) OVER (), 1) AS percent
FROM   booking_request
GROUP BY status
ORDER BY requests DESC;

---Q21. Which admin added each sport, and how many courts it has.
SELECT s.sport_name, a.name AS added_by, COUNT(c.court_id) AS courts
FROM   sport s
JOIN   admin a ON a.admin_id = s.added_by
LEFT JOIN court c ON c.sport_id = s.sport_id
GROUP BY s.sport_name, a.name
ORDER BY s.sport_name;

--Demo Changes & Transactions (Steps 1-10): Tests live procedures, constraints, triggers, savepoints, and admin actions before rolling back all changes.
SET SERVEROUTPUT ON;

Step 1. Book a court with the PROCEDURE (member 1012 books Futsal on 2026-12-08, 17:00)
DECLARE
    v_id NUMBER;
BEGIN
    book_court(1012, 106, 4, DATE '2026-12-08', v_id);
    DBMS_OUTPUT.PUT_LINE('New reservation id = ' || v_id);
END;
/
SELECT * FROM v_booking_details WHERE member_name = 'Kamal Uddin';

Step 2. 
Try to book the SAME court, slot and date again -> blocked by UNIQUE constraint
INSERT INTO reservation VALUES (900, 1001, 106, 4, DATE '2026-12-08', 'Booked');

Step 3.
 Try to book TT Table 2, which is under maintenance -> blocked by TRIGGER 1
INSERT INTO reservation VALUES (901, 1001, 104, 3, DATE '2026-12-08', 'Booked');

Step 4.
 UPDATE: a booked game was played -> mark it Completed
UPDATE reservation SET status = 'Completed' WHERE reservation_id = 18;
SELECT reservation_id, status FROM reservation WHERE reservation_id = 18;

Step 5.
 DELETE (cancel) a booking -> TRIGGER 2 writes it into cancellation_log
DELETE FROM reservation WHERE reservation_id = 36;
SELECT * FROM cancellation_log;

Step 6.
 Transaction: book + pay must happen together, SAVEPOINT shows partial undo
SAVEPOINT before_payment;
INSERT INTO payment VALUES (100, 34, 100, 'Cash', DATE '2026-12-04');
SELECT * FROM payment WHERE payment_id = 100;
ROLLBACK TO before_payment;
SELECT COUNT(*) AS payment_100_rows FROM payment WHERE payment_id = 100;

Step 7.
 Admin 1 approves request 10 (slot is free) -> a reservation is created
EXEC approve_request(10, 1);
SELECT request_id, status, admin_id, reservation_id FROM booking_request WHERE request_id = 10;
SELECT * FROM v_booking_details WHERE reservation_id = (SELECT reservation_id FROM booking_request WHERE request_id = 10);

Step 8.
 Admin 2 tries to approve request 13, but that slot is already booked -> it is rejected
EXEC approve_request(13, 2);
SELECT request_id, status, admin_id, note FROM booking_request WHERE request_id = 13;

Step 9.
 Admin 2 rejects request 11 with a reason
EXEC reject_request(11, 2, 'Court booked for a tournament');
SELECT request_id, status, admin_id, note FROM booking_request WHERE request_id = 11;

Step 10.
 Admin 1 adds a new sport type
DECLARE
    v_id NUMBER;
BEGIN
    add_sport(1, 'Squash', 2, v_id);
    DBMS_OUTPUT.PUT_LINE('New sport id = ' || v_id);
END;
/
SELECT sport_id, sport_name, max_players, added_by FROM sport ORDER BY sport_id;

ROLLBACK;