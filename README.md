# Hotel Reservation Management System (Simplified Presentation Version)

> **Target Engine:** MySQL 8.x (`InnoDB`, `utf8mb4`, `utf8mb4_unicode_ci`, `ONLY_FULL_GROUP_BY` enabled)  
> **Database Name:** `hotel_reservation_system`  
> **Schema Scope:** 5 Core Normalized Tables (`customers`, `room_types`, `rooms`, `bookings`, `booking_rooms`)

---

## 1. Deliverables Directory Structure

| File / Folder | Purpose |
|---|---|
| `01_schema.sql` | 5-table normalized DDL (`InnoDB`, `utf8mb4_unicode_ci`, PK/FK/UNIQUE/CHECK constraints) |
| `02_logic.sql` | 1 view (`vw_customer_bill`), 4 CRUD stored procedures (`sp_get_available_rooms`, `sp_create_reservation`, `sp_update_booking_status`, `sp_delete_booking`), 3 triggers (`trg_prevent_double_booking`, `trg_sync_room_status`, `trg_before_delete_booking`) |
| `03_data.sql` | Idempotent seed data across all 5 tables (8 customers, 4 room types, 12 rooms, 13 bookings) |
| `04_assignment_queries.sql` | All 10 mandatory DBMS queries `Q1`–`Q10` (`vw_customer_bill`) + Bonus date-overlap availability query |
| `05_reporting_queries.sql` | 3 core occupancy & revenue reports (Room Inventory, Monthly Summary, Pending Check-Ins) |
| `06_crud_procedures_triggers_demo.sql` | Happy-path SQL CRUD (`INSERT`, `SELECT`, `UPDATE`, `DELETE`), Stored Procedures, and Trigger demonstrations |
| `07_trigger_validation_tests.sql` | Negative validation tests (double-booking block, maintenance block, active-booking delete block) |
| `docs/01_er_model_and_normalization.md` | 5-entity ER diagram, relational schema, and 1NF–BCNF normalization verification |
| `FINAL_DBMS_ABL_REPORT.md` | Academic DBMS ABL project report aligned with the 5-table schema |
| `nosql/01_nosql_seed.js` | MongoDB (`mongosh`) seed script (`12` rooms, `8` customers, `13` bookings) |
| `nosql/02_nosql_crud_and_queries.js` | MongoDB CRUD & `Q1`–`Q10` + Bonus availability pipelines |
| `DBMS-ABL-1-ABL-2-2026-27.pdf` | Official DBMS ABL-1 & ABL-2 assignment and rubric reference |

---

## 2. Five-Script Execution Order

Execute the SQL scripts in strict dependency order:

1. `01_schema.sql` — Creates `hotel_reservation_system` and all 5 normalized tables.
2. `02_logic.sql` — Creates `vw_customer_bill`, 4 CRUD stored procedures, and 3 validation/sync triggers.
3. `03_data.sql` — Truncates tables idempotently and loads sample records.
4. `04_assignment_queries.sql` — Executes `Q1`–`Q10` and the Bonus availability query.
5. `05_reporting_queries.sql` — Executes Reports 1–3.
6. `06_crud_procedures_triggers_demo.sql` — Demonstrates SQL CRUD, stored procedures, and triggers.
7. `07_trigger_validation_tests.sql` — Demonstrates trigger/procedure error rejections (run with `--force`).

---

## 3. Local Execution (MySQL 8.4 & MongoDB `mongosh`, Windows PowerShell)

### 3.1 MySQL 8.4 (`127.0.0.1:3306`)

1. Start the manual-startup `MySQL84` Windows service (run PowerShell **as Administrator**):

```powershell
Start-Service MySQL84
```

2. Execute all 5 SQL scripts in strict order from the repository root (you will be prompted for your `root` password):

```powershell
foreach ($f in @('01_schema.sql', '02_logic.sql', '03_data.sql', '04_assignment_queries.sql', '05_reporting_queries.sql')) {
    Write-Host "=== Running $f ==="
    Get-Content $f -Raw | mysql -u root -p --default-character-set=utf8mb4 --table
}
```

3. Stop the service when finished to save memory:

```powershell
Stop-Service MySQL84
```

### 3.2 MongoDB & `mongosh` (`127.0.0.1:27017`)

1. Ensure the local `MongoDB` server is running on `127.0.0.1:27017` (for example, `Start-Service MongoDB` in an Administrator PowerShell).
2. Seed the `hotel_reservation_nosql` database and run the CRUD/aggregation pipelines using `mongosh`:

```powershell
mongosh --file nosql/01_nosql_seed.js
mongosh --file nosql/02_nosql_crud_and_queries.js
```

> **Note (Windows 11 Smart App Control):** Official `mongod.exe` binaries on Windows are unsigned; if Windows Smart App Control blocks `mongod.exe`, either turn off Smart App Control in **Windows Security -> App & browser control -> Smart App Control settings** (cannot be re-enabled without reinstalling Windows) or point `mongosh` at a MongoDB Atlas connection string (`mongosh "<connection-string>" --file ...`).

---

## 4. MySQL Workbench Instructions

1. Connect to your MySQL 8.x instance.
2. Open and execute each script in order via **File -> Open SQL Script...** and **Execute (Lightning Bolt)**:
   1. `01_schema.sql`
   2. `02_logic.sql` *(uses `DELIMITER $$`; run the entire script via Lightning Bolt)*
   3. `03_data.sql`
   4. `04_assignment_queries.sql`
   5. `05_reporting_queries.sql`
