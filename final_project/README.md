# Hotel Reservation Management System (Simplified Presentation Version)

> **Target Engine:** MySQL 8.x (`InnoDB`, `utf8mb4`, `utf8mb4_unicode_ci`, `ONLY_FULL_GROUP_BY` enabled)  
> **Database Name:** `hotel_reservation_system`  
> **Schema Scope:** 5 Core Normalized Tables (`customers`, `room_types`, `rooms`, `bookings`, `booking_rooms`)  
> **Repository Policy:** Original root SQL files (`schema.sql`, `data.sql`, `logic.sql`, `reporting_queries.sql`) are preserved unchanged as reference.

---

## 1. Deliverables Directory Structure (`final_project/`)

| File / Folder | Purpose |
|---|---|
| `01_schema.sql` | 5-table normalized DDL (`InnoDB`, `utf8mb4_unicode_ci`, PK/FK/UNIQUE/CHECK constraints) |
| `02_logic.sql` | 1 view (`vw_customer_bill`), 2 stored procedures (`sp_get_available_rooms`, `sp_create_reservation`), 2 validation triggers |
| `03_data.sql` | Idempotent seed data across all 5 tables (8 customers, 4 room types, 12 rooms, 13 bookings) |
| `04_assignment_queries.sql` | All 10 mandatory DBMS queries `Q1`–`Q10` (`vw_customer_bill`) + Bonus date-overlap availability query |
| `05_reporting_queries.sql` | 3 core occupancy & revenue reports (Room Inventory, Monthly Summary, Pending Check-Ins) |
| `docs/01_er_model_and_normalization.md` | 5-entity ER diagram, relational schema, and 1NF–BCNF normalization verification |
| `FINAL_DBMS_ABL_REPORT.md` | Academic DBMS ABL project report aligned with the 5-table schema |
| `nosql/01_nosql_seed.js` | MongoDB (`mongosh`) seed script (`12` rooms, `8` customers, `13` bookings) |
| `nosql/02_nosql_crud_and_queries.js` | MongoDB CRUD & `Q1`–`Q10` + Bonus availability pipelines |

---

## 2. Five-Script Execution Order

Execute the SQL scripts in strict dependency order:

1. `01_schema.sql` — Creates `hotel_reservation_system` and all 5 normalized tables.
2. `02_logic.sql` — Creates `vw_customer_bill`, 2 stored procedures, and 2 validation triggers.
3. `03_data.sql` — Truncates tables idempotently and loads sample records.
4. `04_assignment_queries.sql` — Executes `Q1`–`Q10` and the Bonus availability query.
5. `05_reporting_queries.sql` — Executes Reports 1–3.

---

## 3. Docker Execution (MySQL 8.0, PowerShell)

```powershell
# 1. Start a temporary MySQL 8.0 container
docker run -d --name hms-mysql8 -e MYSQL_ROOT_PASSWORD=testroot -p 3307:3306 mysql:8.0

# 2. Wait until mysqld is ready
docker exec hms-mysql8 mysqladmin ping -h 127.0.0.1 -uroot -ptestroot

# 3. Copy SQL scripts into the container
docker cp .\final_project hms-mysql8:/tmp/final_project

# 4. Execute all 5 scripts in strict order
foreach ($f in @('01_schema.sql', '02_logic.sql', '03_data.sql', '04_assignment_queries.sql', '05_reporting_queries.sql')) {
    Write-Host "=== Running $f ==="
    docker exec -i hms-mysql8 sh -c "mysql -uroot -ptestroot --default-character-set=utf8mb4 --table < /tmp/final_project/$f"
}

# 5. Clean up
docker rm -f hms-mysql8
```

---

## 4. MySQL Workbench Instructions

1. Connect to your MySQL 8.x instance.
2. Open and execute each script in order via **File -> Open SQL Script...** and **Execute (Lightning Bolt)**:
   1. `final_project/01_schema.sql`
   2. `final_project/02_logic.sql` *(uses `DELIMITER $$`; run the entire script via Lightning Bolt)*
   3. `final_project/03_data.sql`
   4. `final_project/04_assignment_queries.sql`
   5. `final_project/05_reporting_queries.sql`
