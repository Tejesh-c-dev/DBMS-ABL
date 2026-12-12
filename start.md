# Hotel Reservation Management System — Beginner-Friendly Quick Start & Demo Guide

Welcome! This guide helps you **set up, run, and present** the Hotel Reservation Management System for your **DBMS ABL-1 & ABL-2** evaluation without getting lost in technical jargon.

> **Where are the project files?**
> Everything you need is inside [`final_project/`](final_project/). (The 6 original prototype files in the root folder are kept untouched for reference.)

---

## 1. What Is Inside This Project?

- **SQL Database (MySQL 8.x):** 20 normalized tables, 3 views, 7 stored procedures, 6 triggers, sample data, 10 assignment queries + Bonus query, and 11 reports.
- **NoSQL Database (MongoDB):** 3 validated collections (`rooms`, `customers`, `bookings`) with full CRUD and matching queries in [`final_project/nosql/`](final_project/nosql/).
- **ER Diagram & Report:**
  - Crow's Foot ER Diagram: [`final_project/docs/hotel_reservation_ER_diagram.png`](final_project/docs/hotel_reservation_ER_diagram.png)
  - Normalization & ER Notes: [`final_project/docs/01_er_model_and_normalization.md`](final_project/docs/01_er_model_and_normalization.md)
  - Full Project Report: [`final_project/FINAL_DBMS_ABL_REPORT.md`](final_project/FINAL_DBMS_ABL_REPORT.md)

---

## 2. Step 1 — Run the SQL Database (Pick ONE Method)

Always run the 5 SQL files in this exact order:
`01_schema.sql` → `02_logic.sql` → `03_data.sql` → `04_assignment_queries.sql` → `05_reporting_queries.sql`

### Method A: MySQL Workbench (Easiest Visual Way)
1. Open **MySQL Workbench** and connect to your local MySQL 8.x server (`127.0.0.1:3306`).
2. Click **File → Open SQL Script...** and run each file one by one using the **Lightning Bolt (⚡)** icon:
   1. `final_project/01_schema.sql` *(creates database & 20 tables)*
   2. `final_project/02_logic.sql` *(creates views, procedures & triggers — click ⚡ with nothing highlighted)*
   3. `final_project/03_data.sql` *(loads sample data)*
   4. `final_project/04_assignment_queries.sql` *(runs Q1–Q10 & Bonus)*
   5. `final_project/05_reporting_queries.sql` *(runs Reports 1–11)*
3. Refresh the **Schemas** panel on the left to see `hotel_reservation_system`.

### Method B: Docker (No MySQL Installation Needed)
Copy and paste this in **Windows PowerShell** from the project root folder:

```powershell
# 1. Start a fresh temporary MySQL 8.0 container
docker rm -f hms-mysql8 2>$null
docker run -d --name hms-mysql8 -e MYSQL_ROOT_PASSWORD=testroot -p 3307:3306 mysql:8.0

# 2. Wait until MySQL is ready
do { Start-Sleep -Seconds 2; docker exec hms-mysql8 mysqladmin ping -h 127.0.0.1 -uroot -ptestroot --silent 2>$null } until ($LASTEXITCODE -eq 0)

# 3. Copy scripts and run all 5 in order
docker cp .\final_project hms-mysql8:/tmp/final_project
foreach ($f in @('01_schema.sql', '02_logic.sql', '03_data.sql', '04_assignment_queries.sql', '05_reporting_queries.sql')) {
    Write-Host "=== Running $f ==="
    docker exec -i hms-mysql8 sh -c "mysql -uroot -ptestroot --default-character-set=utf8mb4 --table < /tmp/final_project/$f"
}
```

### Method C: Local MySQL Command Line
```powershell
foreach ($f in @('01_schema.sql', '02_logic.sql', '03_data.sql', '04_assignment_queries.sql', '05_reporting_queries.sql')) {
    Write-Host "=== Running $f ==="
    Get-Content ".\final_project\$f" -Raw | mysql -h 127.0.0.1 -P 3306 -u root -p --default-character-set=utf8mb4 --table
}
```

---

## 3. Step 2 — Run the NoSQL Database (MongoDB)

Run this in **PowerShell** from the project root folder (make sure **Docker Desktop** is running):

```powershell
# 1. Start a fresh temporary MongoDB container
docker rm -f hms-mongo 2>$null
docker run -d --name hms-mongo -p 27018:27017 mongo:7

# 2. Wait until MongoDB is ready
do { Start-Sleep -Seconds 2; docker exec hms-mongo mongosh --quiet --eval "db.runCommand({ ping: 1 }).ok" 2>$null } until ($LASTEXITCODE -eq 0)

# 3. Copy and run the NoSQL seed & CRUD/query scripts
docker cp .\final_project\nosql\01_nosql_seed.js hms-mongo:/tmp/01_nosql_seed.js
docker cp .\final_project\nosql\02_nosql_crud_and_queries.js hms-mongo:/tmp/02_nosql_crud_and_queries.js
docker exec hms-mongo mongosh --quiet /tmp/01_nosql_seed.js
docker exec hms-mongo mongosh --quiet /tmp/02_nosql_crud_and_queries.js
```

### How to Run Interactive NoSQL Commands (`mongosh`)
Do **not** paste `db.rooms...` commands directly into PowerShell. First open the MongoDB shell inside the container:

```powershell
docker exec -it hms-mongo mongosh hotel_reservation_nosql
```
Once you see the `hotel_reservation_nosql>` prompt, you can paste any of the NoSQL commands from Section 4 below. (Type `exit` to leave the shell.)

---

## 4. Presentation & Live Demo Cheat Sheet (SQL vs NoSQL CRUD)

Use these simple, ready-to-run queries during your **ABL-2 live demonstration** to show **Create, Retrieve, Update, Delete (CRUD)** in both **SQL** and **NoSQL**.

### A. CREATE (`INSERT` / `insertOne`)
**SQL (MySQL):**
```sql
USE hotel_reservation_system;

INSERT INTO customers (customer_id, full_name, contact_number, email, id_proof_type, id_proof_number)
VALUES (9, 'Nikhil Verma', '9855667788', 'nikhil.verma@example.com', 'Passport', 'M9988776');
```
**NoSQL (MongoDB `mongosh`):**
```javascript
use hotel_reservation_nosql;

db.customers.insertOne({
  customer_id: 9,
  full_name: "Nikhil Verma",
  contact_number: "9855667788",
  email: "nikhil.verma@example.com",
  id_proof: { type: "Passport", number: "M9988776" },
  registration_date: new Date()
});
```

---

### B. RETRIEVE (`SELECT` / `find` & `aggregate`)

**1. Show available `Double Deluxe` rooms (`Q1`):**
```sql
-- SQL
SELECT r.room_number, rt.type_name, rt.price_per_night
FROM rooms r
JOIN room_types rt ON r.type_id = rt.type_id
WHERE rt.type_name = 'Double Deluxe'
  AND r.current_status = 'available'
ORDER BY r.room_number;
```
```javascript
// NoSQL
db.rooms.find(
  { "room_type.type_name": "Double Deluxe", current_status: "available" },
  { _id: 0, room_number: 1, "room_type.type_name": 1, "room_type.price_per_night": 1 }
).sort({ room_number: 1 });
```

**2. Find rooms that have never been booked (`Q6`):**
```sql
-- SQL (simple subquery)
SELECT room_number, current_status
FROM rooms
WHERE room_id NOT IN (SELECT room_id FROM booking_rooms)
ORDER BY room_number;
```
```javascript
// NoSQL (find rooms not in the list of booked room IDs)
db.rooms.find(
  { room_id: { $nin: db.bookings.distinct("rooms.room_id") } },
  { _id: 0, room_number: 1, current_status: 1 }
).sort({ room_number: 1 });
```

**3. Customer Billing Summary (`Q10`):**
```sql
-- SQL (reads from pre-built view)
SELECT customer_name, total_reservations, total_bill, total_paid, outstanding_balance
FROM vw_customer_bill;
```
```javascript
// NoSQL (group bookings by customer_id)
db.bookings.aggregate([
  {
    $group: {
      _id: "$customer_id",
      total_reservations: { $sum: 1 },
      total_bill: { $sum: "$invoice.total_amount" }
    }
  },
  { $sort: { total_bill: -1 } }
]);
```

---

### C. UPDATE (`UPDATE` / `updateOne`)
**SQL (MySQL):**
```sql
UPDATE customers
SET contact_number = '9999888877'
WHERE customer_id = 9;
```
**NoSQL (MongoDB `mongosh`):**
```javascript
db.customers.updateOne(
  { customer_id: 9 },
  { $set: { contact_number: "9999888877" } }
);
```

---

### D. DELETE (`DELETE` / `deleteOne`)
**SQL (MySQL):**
```sql
DELETE FROM customers
WHERE customer_id = 9;
```
**NoSQL (MongoDB `mongosh`):**
```javascript
db.customers.deleteOne({ customer_id: 9 });
```

---

### E. Stored Procedures & Triggers Demo (MySQL — 2-Minute Showcase)
Run these in MySQL Workbench or CLI to demonstrate **stored procedures**, **automatic rate capture**, **triggers**, and **archival**:

```sql
USE hotel_reservation_system;

-- 1. Check which rooms are free for Feb 15–18, 2028
CALL sp_get_available_rooms('2028-02-15 14:00:00', '2028-02-18 11:00:00', NULL);

-- 2. Book 2 rooms (103 and 402) atomically for Customer 8
CALL sp_create_reservation(8, 2, '2028-09-10 14:00:00', '2028-09-13 11:00:00', '[3, 12]', @new_booking_id);
SELECT @new_booking_id AS created_booking_id;

-- 3. Check-in and check-out (triggers automatically sync room status & write audit logs!)
CALL sp_update_booking_status(@new_booking_id, 'checked-in', 2);
CALL sp_update_booking_status(@new_booking_id, 'checked-out', 2);

-- 4. Archive the completed booking into booking_history
CALL sp_archive_booking(@new_booking_id, FALSE);
```

---

## 5. Quick Reset & Cleanup

- **Reset MySQL sample data:** Re-run `final_project/03_data.sql` anytime to restore the clean 20-table seed state.
- **Reset NoSQL sample data:** Re-run `final_project/nosql/01_nosql_seed.js` anytime.
- **Stop Docker containers after demo:**
  ```powershell
  docker rm -f hms-mysql8 hms-mongo
  ```

---

## 6. Common Errors & Quick Fixes

- **MySQL Workbench syntax error in `02_logic.sql`:** Do not run line-by-line. Click the **Lightning Bolt (⚡)** with no text selected.
- **MySQL `SUPER` / trigger error:** Run `SET GLOBAL log_bin_trust_function_creators = 1;` as root before `02_logic.sql`.
- **Where are the full test results?** See [`final_project/MYSQL_INTEGRATION_TEST_REPORT.md`](final_project/MYSQL_INTEGRATION_TEST_REPORT.md) (54 live MySQL checks) and [`final_project/FINAL_DBMS_ABL_REPORT.md`](final_project/FINAL_DBMS_ABL_REPORT.md).
