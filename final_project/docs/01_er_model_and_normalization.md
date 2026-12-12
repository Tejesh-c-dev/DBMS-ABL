# ER Model, Relational Schema & Normalization (5-Table Core)

## 1. Entity-Relationship (ER) Diagram

This simplified 5-entity ER model captures the complete reservation workflow with zero redundant tables—ideal for live DBMS presentations and viva defense.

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

    CUSTOMERS ||--o{ BOOKINGS : "places"
    ROOM_TYPES ||--o{ ROOMS : "categorizes"
    BOOKINGS ||--|{ BOOKING_ROOMS : "allocates"
    ROOMS ||--o{ BOOKING_ROOMS : "assigned_to"
```

---

## 2. Cardinality & Relationships

1. **`CUSTOMERS` (1) → (0..N) `BOOKINGS`**: A customer can place zero, one, or many reservations; every booking belongs to exactly one customer (`FK customer_id`).
2. **`ROOM_TYPES` (1) → (0..N) `ROOMS`**: Each room type (e.g., `Single Standard`, `Double Deluxe`, `Executive Premium`, `Presidential Suite`) categorizes multiple physical rooms (`FK type_id`).
3. **`BOOKINGS` (M) ↔ (N) `ROOMS` via `BOOKING_ROOMS`**: A single booking can allocate one or more rooms (multi-room reservations), and a room can be booked across many non-overlapping reservations over time. `booking_rooms` also stores `booked_price_per_night` as a historical rate snapshot.

---

## 3. Relational Schema (5 Tables)

1. `customers(<u>customer_id</u>, full_name, contact_number, email, id_proof_type, id_proof_number, registration_date)`
   - `UNIQUE (email)`, `UNIQUE (id_proof_type, id_proof_number)`
2. `room_types(<u>type_id</u>, type_name, price_per_night, price_category, description)`
   - `UNIQUE (type_name)`, `CHECK (price_per_night > 0)`
3. `rooms(<u>room_id</u>, room_number, <i>type_id</i>, capacity, floor, current_status)`
   - `UNIQUE (room_number)`, `FK type_id -> room_types(type_id)`
4. `bookings(<u>booking_id</u>, <i>customer_id</i>, check_in, check_out, booking_date, status)`
   - `FK customer_id -> customers(customer_id)`, `CHECK (check_out > check_in)`
5. `booking_rooms(<u><i>booking_id</i>, <i>room_id</i></u>, booked_price_per_night)`
   - Composite PK `(booking_id, room_id)`, `FK booking_id -> bookings(booking_id)`, `FK room_id -> rooms(room_id)`

---

## 4. Normalization Analysis (1NF → BCNF)

| Normal Form | Verification Across All 5 Tables |
|---|---|
| **1NF (First Normal Form)** | Every attribute is atomic (no repeating groups or multi-valued columns). Each table has a well-defined primary key (`customer_id`, `type_id`, `room_id`, `booking_id`, `(booking_id, room_id)`). |
| **2NF (Second Normal Form)** | Tables with single-column PKs (`customers`, `room_types`, `rooms`, `bookings`) are automatically in 2NF. In `booking_rooms`, the sole non-key attribute `booked_price_per_night` depends on the full composite key `(booking_id, room_id)`—not on `booking_id` or `room_id` alone. |
| **3NF (Third Normal Form)** | No transitive dependencies exist. Room pricing (`price_per_night`, `price_category`) is separated into `room_types` instead of repeating in `rooms`, so updating a category's rate does not cause update anomalies. |
| **BCNF (Boyce-Codd Normal Form)** | Every non-trivial functional dependency has a superkey as its determinant: `customer_id`, `email`, and `(id_proof_type, id_proof_number)` in `customers`; `type_id` and `type_name` in `room_types`; `room_id` and `room_number` in `rooms`; `booking_id` in `bookings`; `(booking_id, room_id)` in `booking_rooms`. |
