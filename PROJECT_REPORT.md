# Hotel Reservation Management System — Detailed Project Report

> **Course:** Database Management System (`S5CCSI01`) — Activity-Based Learning (ABL-1 & ABL-2)  
> **Relational Database:** `hotel_reservation_system` (MySQL 8.x, `InnoDB`, `utf8mb4`, `utf8mb4_unicode_ci`, `ONLY_FULL_GROUP_BY`)  
> **NoSQL Companion:** `hotel_reservation_nosql` (MongoDB 6.x / 7.x / 8.x via `mongosh`, 3 `$jsonSchema`-validated collections)  
> **Schema Scope:** 5 Core Normalized Tables (`customers`, `room_types`, `rooms`, `bookings`, `booking_rooms`)

---

## 1. Executive Summary

The **Hotel Reservation Management System** is a dual-paradigm database engineering project implementing a normalized relational database in **MySQL 8.x** alongside a document-oriented **MongoDB** companion (`CO3`). It models the complete hotel reservation lifecycle—guest registration, room categorization, physical room inventory, multi-room reservations, historical nightly rate snapshotting, check-in/check-out status synchronization, and occupancy/revenue reporting.

The relational design eliminates spreadsheet-style anomalies through **Boyce-Codd Normal Form (BCNF)** decomposition across 5 core tables, enforces business invariants at the database layer via **1 view**, **4 CRUD stored procedures**, and **3 triggers** (`BEFORE INSERT`, `AFTER UPDATE`, `BEFORE DELETE`), and verifies correctness through **10 mandatory analytical queries (`Q1`–`Q10`)**, a **date-overlap availability bonus query**, **3 operational reports**, **happy-path CRUD demos**, and **negative validation tests**.

---

## 2. Repository Structure & Deliverables

| File / Folder | Purpose |
|---|---|
| `01_schema.sql` | Creates `hotel_reservation_system` and all 5 normalized `InnoDB` tables with `PK`, `FK`, `UNIQUE`, `CHECK`, and composite indexes |
| `02_logic.sql` | Creates 1 view (`vw_customer_bill`), 4 stored procedures, and 3 triggers (`Insert`, `Update`, `Delete`) |
| `03_data.sql` | Idempotent seed script (`TRUNCATE` + `FOREIGN_KEY_CHECKS = 0/1`) loading 8 customers, 4 room types, 12 rooms, and 13 bookings |
| `04_assignment_queries.sql` | Executes mandatory queries `Q1`–`Q10` and the Bonus date-overlap availability query |
| `05_reporting_queries.sql` | Executes 3 core operational & occupancy reports |
| `06_crud_procedures_triggers_demo.sql` | Self-contained happy-path SQL CRUD (`INSERT`, `SELECT`, `UPDATE`, `DELETE`), Stored Procedures, and Trigger lifecycle demo |
| `07_trigger_validation_tests.sql` | Negative validation tests verifying `SIGNAL SQLSTATE '45000'` (`ERROR 1644`) rejections |
| `docs/01_er_model_and_normalization.md` | Mermaid ER diagram, relational schema notation, and 1NF–BCNF normalization proof |
| `nosql/01_nosql_seed.js` | MongoDB (`mongosh`) script creating 3 `$jsonSchema`-validated collections (`rooms`, `customers`, `bookings`) with parity seed data |
| `nosql/02_nosql_crud_and_queries.js` | MongoDB CRUD operations and aggregation pipelines mirroring `Q1`–`Q10` + Bonus |
| `run_verification.ps1` | PowerShell automation script running `01`–`07` + metadata checks and capturing output to `mysql_verification_output.txt` |
| `FINAL_DBMS_ABL_REPORT.md` | Concise academic summary report |
| `README.md` | Execution order and local MySQL 8.4 / MongoDB setup instructions |
| `DBMS-ABL-1-ABL-2-2026-27.pdf` | Official DBMS ABL-1 & ABL-2 assignment and rubric reference |

---

## 3. Problem Statement & Project Objectives

### 3.1 Problems Addressed
Traditional hotel spreadsheets and unnormalized schemas suffer from four structural defects:
1. **Single-Room Bottleneck:** Placing `room_id` directly inside `bookings` prevents a guest from reserving multiple rooms under a single booking ID.
2. **Transitive Dependencies (3NF Violation):** Storing `price_per_night` and `price_category` inside `rooms` duplicates category pricing across every physical room and causes update anomalies.
3. **Retroactive Rate Corruption:** Calculating historical bills from the current `room_types.price_per_night` corrupts past invoices whenever catalog rates change.
4. **Double-Booking & Lifecycle Desynchronization:** Without trigger-level date-overlap checks and status synchronization, direct `INSERT`s can double-book rooms and check-in/check-out events can leave `rooms.current_status` out of sync.

### 3.2 Objectives
1. Design a **5-table BCNF-normalized** relational schema with strict domain, entity, and referential integrity.
2. Support **multi-room bookings** (same-type and mixed-type) with **frozen historical nightly rates** via `booking_rooms.booked_price_per_night`.
3. Enforce **double-booking prevention**, **room status synchronization**, and **active-stay delete protection** using stored procedures and triggers.
4. Implement all **10 mandatory SQL queries (`Q1`–`Q10`)**, the **Bonus date-overlap availability query**, and **3 occupancy/revenue reports** compliant with `ONLY_FULL_GROUP_BY`.
5. Deliver a **MongoDB NoSQL companion (`CO3`)** with `$jsonSchema` validation and aggregation parity.

---

## 4. Database Architecture & Data Modeling

### 4.1 Entity-Relationship (ER) Diagram

```mermaid
erDiagram
    CUSTOMERS {
        int customer_id PK
        varchar full_name
        varchar contact_number
        varchar email UK
        enum id_proof_type
        varchar id_proof_number
        datetime registration_date
    }

    ROOM_TYPES {
        int type_id PK
        varchar type_name UK
        decimal price_per_night
        enum price_category
        text description
    }

    ROOMS {
        int room_id PK
        varchar room_number UK
        int type_id FK
        int capacity
        int floor
        enum current_status
    }

    BOOKINGS {
        int booking_id PK
        int customer_id FK
        datetime check_in
        datetime check_out
        datetime booking_date
        enum status
    }

    BOOKING_ROOMS {
        int booking_id PK,FK
        int room_id PK,FK
        decimal booked_price_per_night
    }

    CUSTOMERS ||--o{ BOOKINGS : "places (1:0..N)"
    ROOM_TYPES ||--o{ ROOMS : "categorizes (1:0..N)"
    BOOKINGS ||--|{ BOOKING_ROOMS : "allocates (1:1..N)"
    ROOMS ||--o{ BOOKING_ROOMS : "assigned_to (1:0..N)"
```

### 4.2 Detailed Table Specifications (`01_schema.sql`)

#### 1. `customers`
Stores guest profiles and government ID proof details.
- **Columns:** `customer_id` (`INT AUTO_INCREMENT PK`), `full_name` (`VARCHAR(100) NOT NULL`), `contact_number` (`VARCHAR(15) NOT NULL`), `email` (`VARCHAR(100) NULL`), `id_proof_type` (`ENUM('Aadhar', 'Passport', 'Driving License', 'PAN', 'Other') NOT NULL`), `id_proof_number` (`VARCHAR(50) NOT NULL`), `registration_date` (`DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP`).
- **Constraints & Indexes:** `uq_customers_email` (`UNIQUE (email)`), `uq_customers_id_proof` (`UNIQUE (id_proof_type, id_proof_number)`), `idx_customers_name` (`full_name`).

#### 2. `room_types`
Catalog of room categories and current nightly tariffs.
- **Columns:** `type_id` (`INT AUTO_INCREMENT PK`), `type_name` (`VARCHAR(50) NOT NULL`), `price_per_night` (`DECIMAL(10,2) NOT NULL`), `price_category` (`ENUM('standard', 'premium', 'deluxe', 'suite') NOT NULL`), `description` (`TEXT NULL`).
- **Constraints:** `uq_room_types_name` (`UNIQUE (type_name)`), `chk_room_types_price` (`CHECK (price_per_night > 0)`).

#### 3. `rooms`
Physical room inventory mapped to categories and operational status.
- **Columns:** `room_id` (`INT AUTO_INCREMENT PK`), `room_number` (`VARCHAR(10) NOT NULL`), `type_id` (`INT NOT NULL`), `capacity` (`INT NOT NULL`), `floor` (`INT NOT NULL`), `current_status` (`ENUM('available', 'occupied', 'maintenance', 'reserved') NOT NULL DEFAULT 'available'`).
- **Constraints & Indexes:** `uq_rooms_number` (`UNIQUE (room_number)`), `chk_rooms_capacity` (`CHECK (capacity > 0)`), `chk_rooms_floor` (`CHECK (floor >= 0)`), `fk_rooms_room_type` (`FOREIGN KEY (type_id) REFERENCES room_types(type_id) ON DELETE RESTRICT ON UPDATE CASCADE`), `idx_rooms_type_status_num` (`(type_id, current_status, room_number)`).

#### 4. `bookings`
Reservation headers, stay windows, and lifecycle state.
- **Columns:** `booking_id` (`INT AUTO_INCREMENT PK`), `customer_id` (`INT NOT NULL`), `check_in` (`DATETIME NOT NULL`), `check_out` (`DATETIME NOT NULL`), `booking_date` (`DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP`), `status` (`ENUM('booked', 'checked-in', 'checked-out', 'cancelled') NOT NULL DEFAULT 'booked'`).
- **Constraints & Indexes:** `chk_bookings_dates` (`CHECK (check_out > check_in)`), `fk_bookings_customer` (`FOREIGN KEY (customer_id) REFERENCES customers(customer_id) ON DELETE RESTRICT ON UPDATE CASCADE`), `idx_bookings_customer_checkin` (`(customer_id, check_in)`), `idx_bookings_dates_status` (`(check_in, check_out, status)`).

#### 5. `booking_rooms`
Many-to-many junction table linking reservations to physical rooms while snapshotting the nightly rate.
- **Columns:** `booking_id` (`INT NOT NULL`), `room_id` (`INT NOT NULL`), `booked_price_per_night` (`DECIMAL(10,2) NOT NULL DEFAULT 0.00`).
- **Notes on Sentinel Default:** `DEFAULT 0.00` acts as a sentinel so `trg_prevent_double_booking` can auto-populate `room_types.price_per_night` when omitted on `INSERT`, while `CHECK (booked_price_per_night > 0)` guarantees `0.00` is never persisted.
- **Constraints & Indexes:** `PRIMARY KEY (booking_id, room_id)`, `chk_booking_rooms_price` (`CHECK (booked_price_per_night > 0)`), `fk_booking_rooms_booking` (`ON DELETE CASCADE ON UPDATE CASCADE`), `fk_booking_rooms_room` (`ON DELETE RESTRICT ON UPDATE CASCADE`), `idx_booking_rooms_room` (`(room_id, booking_id)`).

### 4.3 Normalization Analysis (`1NF` → `BCNF`)

| Normal Form | Verification |
|---|---|
| **1NF** | All attributes are atomic; repeating room allocations are separated into `booking_rooms`. Every table has a primary key. |
| **2NF** | Single-key tables (`customers`, `room_types`, `rooms`, `bookings`) are automatically in 2NF. In `booking_rooms`, `booked_price_per_night` depends on the full composite key `(booking_id, room_id)` (reflecting negotiated/snapshotted rate per room per booking), not on either key column alone. |
| **3NF** | No transitive dependencies exist. `price_per_night` and `price_category` reside in `room_types` rather than `rooms`, preventing update anomalies when category tariffs change. |
| **BCNF** | Every non-trivial functional dependency has a superkey as its determinant: `{customer_id}`, `{email}`, `{id_proof_type, id_proof_number}` in `customers`; `{type_id}`, `{type_name}` in `room_types`; `{room_id}`, `{room_number}` in `rooms`; `{booking_id}` in `bookings`; `{booking_id, room_id}` in `booking_rooms`. |

---

## 5. Views, Stored Procedures & Triggers (`02_logic.sql`)

### 5.1 View
- **`vw_customer_bill`**: Left-joins `customers`, `bookings`, and `booking_rooms` to compute `total_reservations` (`COUNT(DISTINCT b.booking_id)`) and `total_bill` (`COALESCE(SUM(CASE WHEN b.status <> 'cancelled' THEN DATEDIFF(b.check_out, b.check_in) * br.booked_price_per_night ELSE 0 END), 0.00)`) for every customer, including guests with zero bookings.

### 5.2 Stored Procedures (4 CRUD Routines)

| Procedure | CRUD Role | Behavior & Validation |
|---|---|---|
| `sp_get_available_rooms(p_check_in, p_check_out)` | **Retrieve** | Lists rooms where `current_status <> 'maintenance'` and `room_id NOT IN (...)` for any non-cancelled booking overlapping `[p_check_in, p_check_out)`. |
| `sp_create_reservation(p_customer_id, p_room_id, p_check_in, p_check_out)` | **Create** | Validates `p_check_out > p_check_in`, verifies customer exists, verifies room exists and is not `'maintenance'`, checks date-overlap conflicts (`b.status <> 'cancelled' AND b.check_in < p_check_out AND b.check_out > p_check_in`), snapshots `rt.price_per_night`, inserts into `bookings` and `booking_rooms`, and returns `new_booking_id`. |
| `sp_update_booking_status(p_booking_id, p_new_status)` | **Update** | Verifies booking exists, blocks transitions out of `'cancelled'` or `'checked-out'`, updates `bookings.status` (firing `trg_sync_room_status`), and returns previous/updated status alongside synced room status. |
| `sp_delete_booking(p_booking_id)` | **Delete** | Verifies booking exists and executes `DELETE FROM bookings` (guarded by `trg_before_delete_booking`; cascades to `booking_rooms`). |

### 5.3 Triggers (3 Lifecycle Triggers)

| Trigger | Timing & Event | Purpose |
|---|---|---|
| `trg_prevent_double_booking` | `BEFORE INSERT ON booking_rooms` | Blocks overlapping non-cancelled bookings for the same `room_id` (`SIGNAL SQLSTATE '45000'`) even on direct `INSERT`s bypassing procedures. Also auto-fills `booked_price_per_night` from `room_types.price_per_night` when `0.00` is passed. |
| `trg_sync_room_status` | `AFTER UPDATE ON bookings` | Sets `rooms.current_status = 'occupied'` when status transitions to `'checked-in'`; resets to `'available'` when status transitions to `'checked-out'` or `'cancelled'` (skipping rooms in `'maintenance'`). |
| `trg_before_delete_booking` | `BEFORE DELETE ON bookings` | Blocks deletion of active `'checked-in'` bookings (`SIGNAL SQLSTATE '45000'`); if a `'booked'` reservation is deleted, releases any `'reserved'` rooms back to `'available'`. |

---

## 6. Seed Dataset Design (`03_data.sql`)

The seed script is idempotent (`SET FOREIGN_KEY_CHECKS = 0`, `TRUNCATE TABLE`, `SET FOREIGN_KEY_CHECKS = 1`) and covers all assignment edge cases:

- **8 Customers (`customer_id` 1–8):**
  - Repeat guests (`1` Aarav Mehta, `2` Priya Nair, `3` Rohan Kulkarni, `4` Sneha Iyer)
  - Single-booking guests (`5` Vikram Joshi, `6` Ananya Deshmukh, `7` Kabir Sharma)
  - Zero-booking guest (`8` Meera Krishnan)
- **4 Room Types:**
  - `Single Standard` (`2500.00`), `Double Deluxe` (`4200.00`), `Executive Premium` (`6800.00`), `Presidential Suite` (`11500.00`)
  - Catalog average = `6250.00`; inventory-weighted average across 12 rooms = `5641.67`.
- **12 Physical Rooms (Floors 1–4):**
  - Maintenance rooms: `203`, `303`
  - Never-booked rooms: `103`, `303`, `402`
  - Cancelled-only booking room: `302` (Booking `6`)
- **13 Bookings:**
  - Dynamic current-month & relative-month timestamps anchored to `DATE_FORMAT(CURRENT_DATE, '%Y-%m-01')`
  - Multi-room same-type & mixed-type bookings (e.g., Booking `1`, Booking `4`, Booking `7`, Booking `13`)
  - Historical rate snapshots differing from current catalog prices
  - Cancelled bookings (`6`, `11`)
  - Deterministic `2028-02-15 14:00:00` to `2028-02-18 11:00:00` test window covering same-day checkout turnover (Booking `10` on Room `201`), same-day check-in turnover (Booking `12` on Room `204`), cancelled overlap (Booking `6` on Room `302`), and active multi-room overlap (Booking `3`, Booking `13`).

---

## 7. Mandatory SQL Queries & Reports

### 7.1 Mandatory Queries (`04_assignment_queries.sql`)

| Query | Requirement | SQL Techniques | Expected Outcome (Seed Data) |
|---|---|---|---|
| **Q1** | Available rooms of a given type (`Double Deluxe`) sorted by room number | `INNER JOIN`, `WHERE`, `ORDER BY` | Rooms `201`, `204` (`202` reserved, `203` maintenance) |
| **Q2** | Calculate the bill for each reservation | `DATEDIFF()`, `COUNT()`, `SUM()`, `GROUP BY` | All 13 bookings using frozen `booked_price_per_night` (e.g., Booking `1`: `18600.00`, Booking `7`: `30400.00`, Booking `13`: `54900.00`) |
| **Q3** | Number of reservations per room type | `LEFT JOIN`, `COUNT(DISTINCT br.booking_id)` | `Double Deluxe` (7), `Executive Premium` (4), `Single Standard` (3), `Presidential Suite` (2) |
| **Q4** | Customers with more than one reservation | `INNER JOIN`, `GROUP BY`, `HAVING COUNT(b.booking_id) > 1` | `Aarav Mehta` (3), `Priya Nair` (3), `Rohan Kulkarni` (2), `Sneha Iyer` (2) |
| **Q5** | Reservation details combining customer, room, and room type | 5-table `INNER JOIN` | 18 rows (one per `booking_rooms` allocation across 13 bookings) |
| **Q6** | Rooms that have never been booked | `LEFT JOIN booking_rooms`, `WHERE br.booking_id IS NULL` | Rooms `103`, `303`, `402` (`302` excluded because it has cancelled Booking `6`) |
| **Q7** | Customer with the highest total bill | Derived table `MAX()`, `HAVING`, `WHERE b.status <> 'cancelled'` | `Aarav Mehta` (`customer_id = 1`) at `58400.00` |
| **Q8** | Reservations placed in the current month | `YEAR(b.booking_date) = YEAR(CURRENT_DATE) AND MONTH(b.booking_date) = MONTH(CURRENT_DATE)` | Current-month bookings (`2`, `3`, `5`, `8`, `9`, `12`, `13`) |
| **Q9** | Rooms whose price is above the average room price | Scalar subquery `AVG(rt2.price_per_night)` | 5 rooms: `301`, `302`, `303` (`6800.00`) and `401`, `402` (`11500.00`) |
| **Q10** | Customer billing view (`vw_customer_bill`) | `CREATE OR REPLACE VIEW`, `LEFT JOIN`, `CASE`, `COALESCE` | All 8 customers including `Meera Krishnan` (`0.00`) |
| **Bonus** | Rooms available between two given dates (`2028-02-15 14:00:00` to `2028-02-18 11:00:00`) | `NOT EXISTS`, half-open interval `existing.check_in < @requested_check_out AND existing.check_out > @requested_check_in` | 7 rooms: `101`, `102`, `103`, `201`, `204`, `302`, `402` |

### 7.2 Operational Reports (`05_reporting_queries.sql`)
1. **Report 1 — Current Room Inventory & Live Status Breakdown by Room Type:** Aggregates `total_rooms`, `available_rooms`, `occupied_rooms`, `reserved_rooms`, `maintenance_rooms`, and `live_occupancy_pct` per room type.
2. **Report 2 — Monthly Bookings & Room-Nights Summary by Room Type:** Groups non-cancelled bookings by `DATE_FORMAT(b.check_in, '%Y-%m')` and `rt.type_name` to compute `total_bookings`, `total_room_nights`, and `total_revenue`.
3. **Report 3 — Reserved Rooms Pending Check-In:** Lists confirmed `'booked'` reservations with guest contact, room number, room type, stay dates, and `nights` ordered by `check_in ASC, room_number ASC`.

---

## 8. CRUD Verification & Negative Validation Tests

### 8.1 Happy-Path CRUD & Lifecycle Demo (`06_crud_procedures_triggers_demo.sql`)
- **Part 1 (SQL CRUD):** Inserts guest `Karan Malhotra`, retrieves and updates contact/email, inserts a booking + `booking_rooms` row omitting `booked_price_per_night` to verify `trg_prevent_double_booking` auto-captures `2500.00`, and deletes the demo records cleanly.
- **Part 2 (Stored Procedures & Triggers):** Calls `sp_get_available_rooms`, reserves Room `103` for Customer `8` via `sp_create_reservation`, checks in (`trg_sync_room_status` sets Room `103` → `'occupied'`), checks out (`trg_sync_room_status` sets Room `103` → `'available'`), deletes via `sp_delete_booking`, and verifies `trg_before_delete_booking` resets a `'reserved'` room back to `'available'` when a `'booked'` reservation is deleted.

### 8.2 Negative Validation Tests (`07_trigger_validation_tests.sql`)
Executed with `mysql --force` to observe expected `ERROR 1644 (45000)` rejections:
1. **Double-Booking Trigger Block:** Attempting to insert Room `202` (`room_id = 5`) for `2028-02-15`–`2028-02-16` while Booking `3` holds it (`2028-02-14`–`2028-02-17`) raises `Double-booking blocked: room is already booked on these dates.`
2. **Maintenance Room Procedure Block:** Calling `sp_create_reservation(8, 6, ...)` on Room `203` (`maintenance`) raises `Error: Room is currently under maintenance.`
3. **Active Stay Delete Trigger Block:** Calling `sp_delete_booking(2)` on active `'checked-in'` Booking `2` raises `Delete blocked: cannot delete an active checked-in booking.`

---

## 9. NoSQL Companion Implementation (`nosql/`)

### 9.1 Document Schema & Validation (`nosql/01_nosql_seed.js`)
Mirrors the 12 rooms, 8 customers, and 13 bookings in `hotel_reservation_nosql` across 3 `$jsonSchema`-validated collections:
- **`rooms`:** Embeds `room_type` (`type_id`, `type_name`, `price_per_night`, `price_category`). Unique indexes on `room_id`, `room_number`; compound index on `(room_type.type_name, current_status)`.
- **`customers`:** Embeds `id_proof` (`type`, `number`). Unique indexes on `customer_id`, `email`, and `(id_proof.type, id_proof.number)`.
- **`bookings`:** Embeds `rooms[]` array (`minItems: 1`) where each element stores `room_id`, `room_number`, `type_name`, and `booked_price_per_night`.

### 9.2 Aggregation & CRUD Parity (`nosql/02_nosql_crud_and_queries.js`)
Reproduces `Q1`–`Q10` and the Bonus date-overlap query using MongoDB aggregation pipelines (`$lookup`, `$unwind`, `$dateDiff`, `$dateTrunc`, `$addToSet`, `$group`, `$match`) and demonstrates `insertOne`, `find`/`aggregate`, `updateOne`, and `deleteOne`.

---

## 10. Execution & Verification Guide

### 10.1 Automated PowerShell Verification (MySQL 8.4)
```powershell
Start-Service MySQL84
.\run_verification.ps1
```
This runs `01_schema.sql` through `06_crud_procedures_triggers_demo.sql`, captures `SHOW TABLES`, `DESCRIBE`, `SHOW PROCEDURE STATUS`, and `SHOW TRIGGERS`, runs `07_trigger_validation_tests.sql` with `--force`, and writes all output to `mysql_verification_output.txt`.

### 10.2 MongoDB Verification (`mongosh`)
```powershell
mongosh --file nosql/01_nosql_seed.js
mongosh --file nosql/02_nosql_crud_and_queries.js
```

---

## 11. Advantages, Limitations & Conclusion

- **Advantages:** Clean 5-table BCNF architecture; supports multi-room reservations and immutable historical pricing; prevents double-booking and stale room statuses at the database layer; provides full SQL and MongoDB NoSQL parity.
- **Limitations:** Billing uses whole-night `DATEDIFF(check_out, check_in)` calculation; payment transactions, tax invoices, and ancillary service charges are intentionally scoped out to keep the 5-table core focused on reservation management.
- **Conclusion:** The **Hotel Reservation Management System** satisfies all DBMS ABL-1 and ABL-2 requirements—combining rigorous relational normalization, procedural and trigger-based integrity, comprehensive analytical reporting, and NoSQL document-store parity.
