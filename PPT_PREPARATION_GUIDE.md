# DBMS ABL-1 & ABL-2 — PowerPoint (PPT) Preparation Guide (9 Slides)

> **Purpose of This File:** A concise **9-slide blueprint** for building a crisp PowerPoint / Google Slides presentation for your **DBMS ABL-1 & ABL-2** evaluation, aligned with [`DBMS-ABL-1-ABL-2-2026-27.pdf`](DBMS-ABL-1-ABL-2-2026-27.pdf) and the simplified **5-table** [`final_project/`](final_project/).

---

## 1. Official Course & Rubric Target

- **Institution:** Siddaganga Institute of Technology (Department of Computer Science & Engineering)
- **Course:** Database Management System (`S5CCSI01`) — V Semester, Section C, 2026-27 (Odd)
- **Faculty:** A V Krishna Mohan
- **Presentation & Demo Rubric (Top Tier: 4–5 Marks Each):**
  - **ABL-1 Presentation (5 marks, PO9):** *"Organized and presented well."*
  - **ABL-2 Demonstration (5 marks, PO9):** *"Demonstrated SQL queries, stored procedures and triggers."* (+ NoSQL CRUD for **CO3**).

---

## 2. 9-Slide Blueprint

> **Rule of Thumb:** Keep each slide visual and concise (4–6 short bullets, 18pt+ font). Do **not** paste huge SQL files onto slides—use tables, diagrams, and output screenshots, and run full queries during the live demo.

### Slide 1 — Title Slide
- **Content:**
  - Siddaganga Institute of Technology, Dept. of CSE
  - **Title:** *Hotel Reservation Management System (`hotel_reservation_system`)*
  - **Subtitle:** DBMS Activity-Based Learning (ABL-1 & ABL-2) | Course Code: `S5CCSI01`
  - **Team Members:** *[Names & USNs of 4–5 members]*
  - **Faculty Guide:** A V Krishna Mohan | Semester V, Section C (2026-27 Odd)

### Slide 2 — Problem Statement, Objectives & System Overview
- **Source:** [`FINAL_DBMS_ABL_REPORT.md`](final_project/FINAL_DBMS_ABL_REPORT.md)
- **Bullets:**
  - **Problems Solved:** Single-room-per-booking bottleneck, 1NF/3NF violations, retroactive rate corruption after price hikes, and double-booking race conditions.
  - **Tech Stack:** MySQL `8.x` (`InnoDB`, `utf8mb4`) + MongoDB (`hotel_reservation_nosql`, CO3).
  - **Lean 5-Table Architecture:** `customers`, `room_types`, `rooms`, `bookings`, `booking_rooms` (`1` view, `2` procedures, `2` triggers, `10+1` assignment queries, `3` occupancy reports).

### Slide 3 — Conceptual Design: ER Diagram *(ABL-1)*
- **Visual:** Render the 5-entity Mermaid ER diagram from [`final_project/docs/01_er_model_and_normalization.md`](final_project/docs/01_er_model_and_normalization.md) (5 clean entities: `CUSTOMERS`, `ROOM_TYPES`, `ROOMS`, `BOOKINGS`, `BOOKING_ROOMS`).
- **Speaker Notes:** Highlight `CUSTOMERS (1) → (0..N) BOOKINGS`, `ROOM_TYPES (1) → (0..N) ROOMS`, and the M:N junction `BOOKING_ROOMS` storing `booked_price_per_night` as a historical rate snapshot.

### Slide 4 — Relational Schema, Integrity & Normalization (`1NF`–`BCNF`) *(ABL-1)*
- **Source:** [`final_project/docs/01_er_model_and_normalization.md`](final_project/docs/01_er_model_and_normalization.md)
- **Content:**
  - **Constraints:** `5` PKs (including composite PK `(booking_id, room_id)`), `4` FKs (`RESTRICT` on master/room deletes, `CASCADE` on `booking_rooms`), `4` `UNIQUE` constraints, `4` `CHECK` constraints (`price_per_night > 0`, `capacity > 0`, `floor >= 0`, `check_out > check_in`, `booked_price_per_night > 0`).
  - **Normalization Proof:**
    - **1NF:** Atomic columns; M:N `booking_rooms` replaces single-room-per-booking.
    - **2NF:** `booked_price_per_night` depends on the full composite key `(booking_id, room_id)`.
    - **3NF & BCNF:** `price_per_night` and `price_category` live in `room_types` (not repeated in `rooms`); every determinant is a superkey.

### Slide 5 — Stored Procedures & Triggers *(ABL-2)*
- **Source:** [`02_logic.sql`](final_project/02_logic.sql)
- **Content (2-Column Layout):**
  - **Stored Procedures (`2`):**
    - `sp_get_available_rooms(check_in, check_out)`: Plain `SELECT ... WHERE room_id NOT IN (...)` listing rooms free between two dates.
    - `sp_create_reservation(customer_id, room_id, check_in, check_out)`: Checks dates and overlapping bookings, fetches catalog price, and inserts into `bookings` + `booking_rooms`.
  - **Triggers (`2`):**
    - `trg_prevent_double_booking` (`BEFORE INSERT ON booking_rooms`): Blocks overlapping reservations on the same room and auto-fills `booked_price_per_night` if `0.00`.
    - `trg_sync_room_status` (`AFTER UPDATE ON bookings`): Marks rooms `'occupied'` on `'checked-in'` and `'available'` on `'checked-out'` / `'cancelled'`.

### Slide 6 — SQL Queries (`Q1`–`Q10`, Bonus) & Reports *(ABL-2)*
- **Source:** [`04_assignment_queries.sql`](final_project/04_assignment_queries.sql) & [`05_reporting_queries.sql`](final_project/05_reporting_queries.sql)
- **Content:**
  - **Assignment Queries (`Q1`–`Q10` + Bonus):**
    - `Q1` Available `Double Deluxe` rooms (`201`, `204`)
    - `Q2` Bill per reservation (`DATEDIFF * booked_price_per_night`)
    - `Q3` Reservations per room type (`COUNT(DISTINCT booking_id)`)
    - `Q4` Repeat customers (`HAVING COUNT(*) > 1`)
    - `Q5` Full reservation details (4-table join)
    - `Q6` Never-booked rooms (`103`, `303`, `402` via `NOT EXISTS`)
    - `Q7` Highest-billed customer (`Aarav Mehta` at `58,400.00`)
    - `Q8` Current-month reservations
    - `Q9` Above-average priced rooms
    - `Q10` `vw_customer_bill` view
    - `BONUS` Date-overlap availability (`7` available rooms for `2028-02-15` to `2028-02-18`)
  - **Core Reports (`1`–`3`):** Live Room Inventory Breakdown, Monthly Bookings & Revenue Summary, Reserved Rooms Pending Check-In.

### Slide 7 — NoSQL Companion: MongoDB (`CO3`)
- **Source:** [`final_project/nosql/`](final_project/nosql/02_nosql_crud_and_queries.js)
- **Content:**
  - **3 `$jsonSchema`-Validated Collections:** `rooms` (embeds `room_type`), `customers` (embeds `id_proof`), `bookings` (embeds `rooms[]` with `booked_price_per_night`).
  - **Full CRUD Parity:** `insertOne` (Customer 9 & Booking 14), `find`/`aggregate` (reproduces `Q1`–`Q10` + Bonus), `updateOne` (check-in + room status), `deleteOne` (clean revert).

### Slide 8 — Live Demo Plan *(ABL-2 Demo)*
- **Live Demo Flow (2–3 min):**
  1. Show 5-table schema (`SHOW TABLES;`)
  2. Run key SQL queries (`Q1`, `Q2`, `Q7`, `Q10` `vw_customer_bill`, `BONUS`)
  3. Call `sp_get_available_rooms` and `sp_create_reservation` (and show trigger blocking a double-booking)
  4. Run MongoDB CRUD (`02_nosql_crud_and_queries.js`)

### Slide 9 — Advantages, Limitations & Conclusion
- **Content:**
  - **Advantages:** Clean 5-table BCNF design, historical rate immutability (`booked_price_per_night`), automatic double-booking prevention, and easy-to-explain SQL logic.
  - **Limitations:** Whole-night `DATEDIFF` billing; payment/service tracking omitted to keep the core model focused.
  - **Conclusion & Q&A.**

---

## 3. Suggested 4–5 Member Speaking Split
- Member 1: Slides 1–2 (Intro, Problem, 5-Table Overview)
- Member 2: Slides 3–4 (ER Diagram, Relational Schema, 1NF–BCNF)
- Member 3: Slides 5–6 (Stored Procedures, Triggers, SQL Queries & Reports)
- Member 4: Slides 7–8 (NoSQL MongoDB & Live Demo)
- Member 5 (or shared): Slide 9 (Advantages, Limitations, Conclusion & Q&A)
