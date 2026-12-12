# Hotel Reservation Management System — Final DBMS ABL Project Report

> **Course:** Database Management System (`S5CCSI01`) — Activity-Based Learning (ABL-1 & ABL-2)  
> **Database Name:** `hotel_reservation_system` (MySQL 8.x, `InnoDB`, `utf8mb4`)  
> **NoSQL Companion:** `hotel_reservation_nosql` (MongoDB, 3 Collections)  
> **Schema Scope:** Simplified 5-Table Core (`customers`, `room_types`, `rooms`, `bookings`, `booking_rooms`)

---

## 1. Introduction

The **Hotel Reservation Management System** (`hotel_reservation_system`) is a normalized relational database designed in MySQL 8.x (`InnoDB`) with a companion MongoDB document store (`hotel_reservation_nosql`). It models guests, room categories, physical rooms, reservations, and multi-room allocations while preventing double-booking and preserving historical nightly rates.

---

## 2. Problem Statement

Traditional hotel spreadsheets or unnormalized schemas suffer from four core issues:
1. **Single-Room Bottleneck:** Storing `room_id` directly in `bookings` prevents multi-room reservations under a single booking.
2. **Transitive Dependencies (3NF Violation):** Repeating `price_per_night` or `price_category` in `rooms` causes update anomalies.
3. **Retroactive Rate Corruption:** Changing a room type's catalog rate alters historical reservation bills if the booked rate is not snapshotted.
4. **Double-Booking Race Conditions:** Concurrent bookings can overlap on the same room without row-level locking and trigger validation.

---

## 3. Project Objectives

1. Design a **5-table BCNF-normalized** relational schema with full PK, FK, `UNIQUE`, and `CHECK` constraints.
2. Support **multi-room bookings** and **frozen historical nightly rates** via `booking_rooms`.
3. Enforce **concurrency-safe, double-booking-free** reservations using stored procedures (`FOR UPDATE`) and triggers.
4. Implement all **10 mandatory SQL queries (`Q1`–`Q10`)**, the **Bonus date-overlap availability query**, and **3 core occupancy reports**.
5. Provide a **MongoDB NoSQL companion** (`CO3`) demonstrating full CRUD and aggregation parity.

---

## 4. Database Specification (5 Core Tables)

| # | Table | Purpose | Key Constraints |
|---|---|---|---|
| 1 | `customers` | Guest profiles & ID proofs | PK `customer_id`, `UNIQUE(email)`, `UNIQUE(id_proof_type, id_proof_number)` |
| 2 | `room_types` | Room categories & nightly rates | PK `type_id`, `UNIQUE(type_name)`, `CHECK(price_per_night > 0)` |
| 3 | `rooms` | Physical room inventory & status | PK `room_id`, `UNIQUE(room_number)`, FK `type_id`, `CHECK(capacity > 0)`, `CHECK(floor >= 0)` |
| 4 | `bookings` | Reservation headers & stay dates | PK `booking_id`, FK `customer_id`, `CHECK(check_out > check_in)` |
| 5 | `booking_rooms` | M:N room allocations + rate snapshot | Composite PK `(booking_id, room_id)`, FKs `booking_id`, `room_id`, `CHECK(booked_price_per_night > 0)` |

---

## 5. ER Diagram & Cardinalities

```mermaid
erDiagram
    CUSTOMERS ||--o{ BOOKINGS : "places (1:0..N)"
    ROOM_TYPES ||--o{ ROOMS : "categorizes (1:0..N)"
    BOOKINGS ||--|{ BOOKING_ROOMS : "allocates (1:1..N)"
    ROOMS ||--o{ BOOKING_ROOMS : "assigned_to (1:0..N)"
```

- **`CUSTOMERS` (1) → (0..N) `BOOKINGS`:** A customer can place zero or more bookings; each booking belongs to one customer.
- **`ROOM_TYPES` (1) → (0..N) `ROOMS`:** A room type categorizes zero or more physical rooms; each room belongs to one type.
- **`BOOKINGS` (M) ↔ (N) `ROOMS` via `BOOKING_ROOMS`:** A booking can allocate multiple rooms, and a room can appear in multiple non-overlapping bookings over time.

---

## 6. Relational Schema & Normalization (`1NF`–`BCNF`)

1. `customers(customer_id, full_name, contact_number, email, id_proof_type, id_proof_number, registration_date)`
2. `room_types(type_id, type_name, price_per_night, price_category, description)`
3. `rooms(room_id, room_number, type_id, capacity, floor, current_status)`
4. `bookings(booking_id, customer_id, check_in, check_out, booking_date, status)`
5. `booking_rooms(booking_id, room_id, booked_price_per_night)`

- **1NF:** All attributes are atomic; multi-room assignments are modeled via `booking_rooms`.
- **2NF:** All single-key tables are automatically in 2NF; in `booking_rooms`, `booked_price_per_night` depends on the full composite key `(booking_id, room_id)`.
- **3NF & BCNF:** Catalog pricing lives in `room_types` (eliminating transitive dependencies in `rooms`), and every non-trivial determinant is a candidate key.

---

## 7. Views, Stored Procedures & Triggers (`02_logic.sql`)

### 7.1 View
- **`vw_customer_bill`**: Aggregates `total_reservations` and active (non-cancelled) `total_bill` per customer from `customers`, `bookings`, and `booking_rooms`.

### 7.2 Stored Procedures
1. **`sp_get_available_rooms(p_check_in, p_check_out)`**: Returns non-maintenance rooms whose `room_id` is not in any overlapping non-cancelled booking during `[p_check_in, p_check_out)`.
2. **`sp_create_reservation(p_customer_id, p_room_id, p_check_in, p_check_out)`**: Validates `check_out > check_in`, checks for overlapping bookings on `p_room_id`, reads `price_per_night` from `room_types`, and inserts into `bookings` and `booking_rooms`.

### 7.3 Triggers
1. **`trg_prevent_double_booking` (`BEFORE INSERT ON booking_rooms`)**: Blocks overlapping non-cancelled reservations for the same `room_id` and auto-fills `booked_price_per_night` from `room_types` if `0.00` is passed.
2. **`trg_sync_room_status` (`AFTER UPDATE ON bookings`)**: Automatically updates `rooms.current_status` to `'occupied'` on check-in and `'available'` on check-out or cancellation (skipping rooms in `'maintenance'`).

---

## 8. Mandatory SQL Queries (`04_assignment_queries.sql`)

| Query | Objective | Key SQL Concepts |
|---|---|---|
| **Q1** | Available rooms of a given type (`Double Deluxe`) sorted by room number | `INNER JOIN`, `WHERE`, `ORDER BY` |
| **Q2** | Calculate the bill for each reservation | `DATEDIFF()`, `SUM()`, `GROUP BY` |
| **Q3** | Number of reservations per room type | `LEFT JOIN`, `COUNT(DISTINCT br.booking_id)` |
| **Q4** | Customers with more than one reservation | `GROUP BY`, `HAVING COUNT(*) > 1` |
| **Q5** | Reservation details combining customer, room, and room type | 5-table `INNER JOIN` |
| **Q6** | Rooms that have never been booked (`103`, `303`, `402`) | `NOT EXISTS` correlated subquery |
| **Q7** | Customer with the highest total bill (`Aarav Mehta`, `58,400.00`) | Derived-table `MAX()`, `HAVING` |
| **Q8** | Reservations placed in the current month | `YEAR()`, `MONTH()`, `CURRENT_DATE` |
| **Q9** | Rooms whose price is above the average room price | Scalar subquery `AVG()` |
| **Q10** | Customer billing view (`vw_customer_bill`) | `CREATE OR REPLACE VIEW`, `LEFT JOIN`, `CASE` |
| **Bonus** | Rooms available between two given dates (`2028-02-15` to `2028-02-18`) | Half-open interval overlap `check_in < @out AND check_out > @in`, `NOT EXISTS` |

---

## 9. Core Occupancy Reports (`05_reporting_queries.sql`)

1. **Report 1 — Current Room Inventory & Live Status Breakdown:** Counts `available`, `occupied`, `reserved`, and `maintenance` rooms plus live occupancy % per room type.
2. **Report 2 — Monthly Bookings & Revenue Summary:** Uses `DATE_FORMAT()` and `GROUP BY` to summarize total bookings, room-nights, and revenue per check-in month and room type.
3. **Report 3 — Reserved Rooms Pending Check-In:** Lists confirmed `'booked'` reservations with customer contact and assigned room details.

---

## 10. NoSQL Companion: MongoDB (`final_project/nosql/`)

- **3 `$jsonSchema`-Validated Collections:**
  - `rooms` (embeds `room_type` subdocument)
  - `customers` (embeds `id_proof` subdocument)
  - `bookings` (embeds `rooms[]` array with `booked_price_per_night`)
- **CRUD & Aggregation Parity:** `02_nosql_crud_and_queries.js` reproduces `Q1`–`Q10`, the Bonus availability query, and demonstrates `insertOne`, `find`/`aggregate`, `updateOne`, and `deleteOne`.

---

## 11. Advantages, Limitations & Conclusion

- **Advantages:** Simple 5-table BCNF design, easy to explain in viva/presentations, multi-room booking support, frozen historical rates, and automatic trigger-based double-booking prevention.
- **Limitations:** Whole-night `DATEDIFF` billing; payment, invoice, and add-on service tracking are intentionally omitted to keep the presentation schema focused on core reservation management.
- **Conclusion:** The simplified 5-table architecture retains 100% of the core relational integrity, concurrency safety, mandatory SQL queries (`Q1`–`Q10` + Bonus), and MongoDB parity while eliminating presentation clutter.
