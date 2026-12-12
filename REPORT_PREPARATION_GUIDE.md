# DBMS ABL-1 & ABL-2 — Report Preparation Guide (For Report Author)

> **Purpose of This File:** Your teammate already completed the database design, SQL/NoSQL implementation, ER diagram, and live testing inside [`final_project/`](final_project/). Use this guide as a **step-by-step blueprint** to compile and format the final **Word / Google Docs / PDF report** so it scores full marks on every rubric criterion in [`DBMS-ABL-1-ABL-2-2026-27.pdf`](DBMS-ABL-1-ABL-2-2026-27.pdf).

---

## 1. Official Course & Cover Page Details

Copy these exact details onto the **Title / Cover Page** of the report (from [`DBMS-ABL-1-ABL-2-2026-27.pdf`](DBMS-ABL-1-ABL-2-2026-27.pdf)):

- **Institution:** Siddaganga Institute of Technology (Department of Computer Science & Engineering)
- **Course Title:** Database Management System
- **Course Code:** `S5CCSI01`
- **Activity:** Activity Based Learning (ABL - 1 & 2) — Group Micro Project
- **Project Title:** Hotel Reservation Management System (`hotel_reservation_system`)
- **Semester & Section:** V Semester, Section C
- **Academic Year:** 2026-27 (Odd)
- **Faculty Name:** A V Krishna Mohan
- **Team Members (4–5 students):** *[Fill in Full Names & USNs of your team]*

---

## 2. How the Report Is Graded (Rubric Checklist)

Make sure your report explicitly satisfies the **4–5 marks (top tier)** criteria from the rubric:

| Activity | Top-Tier Rubric Requirement (4–5 Marks) | How We Satisfy It |
|---|---|---|
| **ABL-1 Report** (5 marks, PO9) | *"Report prepared with proper design and also prepared as per the format."* | Include the problem statement, requirements, Crow's Foot ER diagram, participation constraints, 20-table relational mapping (PK/FK/UQ), and step-by-step **1NF → 2NF → 3NF → BCNF** normalization. |
| **ABL-2 Report** (5 marks, PO9/PO10) | *"Report with triggers and stored procedures also, with their results."* | Do **not** paste only `CREATE TABLE` or `SELECT` code! Include **DDL + Queries (`Q1`–`Q10`, Bonus, Reports) + Stored Procedures + Triggers + NoSQL CRUD**, **each paired with its actual output / screenshot**. |

---

## 3. Where to Find Every Ready-Made File

> **Important:** Use ONLY the files inside [`final_project/`](final_project/). Do **not** use the 6 older prototype files in the root folder (`schema.sql`, `data.sql`, `logic.sql`, `reporting_queries.sql`, `README.md`, `hotel_management_sys_ER.png`) — those are kept untouched for reference only.

| What You Need for the Report | Exact File to Copy / Insert From |
|---|---|
| **Pre-written text for almost every section** (24 sections) | [`final_project/FINAL_DBMS_ABL_REPORT.md`](final_project/FINAL_DBMS_ABL_REPORT.md) |
| **High-res Crow's Foot ER Diagram (image)** | [`final_project/docs/hotel_reservation_ER_diagram.png`](final_project/docs/hotel_reservation_ER_diagram.png) *(also `.svg`)* |
| **Detailed ER & 1NF–BCNF Normalization notes** | [`final_project/docs/01_er_model_and_normalization.md`](final_project/docs/01_er_model_and_normalization.md) |
| **20-Table DDL SQL (`CREATE TABLE` statements)** | [`final_project/01_schema.sql`](final_project/01_schema.sql) |
| **3 Views, 7 Stored Procedures, 6 Triggers** | [`final_project/02_logic.sql`](final_project/02_logic.sql) |
| **Sample Data Inserts** | [`final_project/03_data.sql`](final_project/03_data.sql) |
| **Mandatory Assignment Queries (`Q1`–`Q10` + Bonus)** | [`final_project/04_assignment_queries.sql`](final_project/04_assignment_queries.sql) |
| **11 Operational & Billing Reports** | [`final_project/05_reporting_queries.sql`](final_project/05_reporting_queries.sql) |
| **NoSQL (MongoDB) Schema & CRUD + Queries (CO3)** | [`final_project/nosql/01_nosql_seed.js`](final_project/nosql/01_nosql_seed.js) and [`final_project/nosql/02_nosql_crud_and_queries.js`](final_project/nosql/02_nosql_crud_and_queries.js) |
| **Live MySQL `8.0.46` Test Results (54 checks)** | [`final_project/MYSQL_INTEGRATION_TEST_REPORT.md`](final_project/MYSQL_INTEGRATION_TEST_REPORT.md) |
| **Commands to run DBs & capture screenshots** | [`start.md`](start.md) |

---

## 4. Recommended Report Structure (Table of Contents)

Follow this section order in your Word/Docs document so both **ABL-1** and **ABL-2** flow cleanly:

### Front Matter
1. **Cover Page** (college header, course details from Section 1, project title, team table, faculty name).
2. **Table of Contents**, **List of Figures** (ER Diagram, output screenshots), and **List of Tables**.
3. **Abstract / Introduction** — Copy/adapt *Section 1 (Introduction)* from [`FINAL_DBMS_ABL_REPORT.md`](final_project/FINAL_DBMS_ABL_REPORT.md).

### Part 1 — Requirement Analysis & Database Specification
4. **Problem Statement** — The 6 structural problems solved (*Section 2* of `FINAL_DBMS_ABL_REPORT.md`).
5. **Project Objectives & Functional Requirements (`FR-01` to `FR-10`)** — *Sections 3 & 4* of `FINAL_DBMS_ABL_REPORT.md`.
6. **System & Database Specification** — MySQL `8.0.46` (`InnoDB`, `utf8mb4`), MongoDB `7` (`hotel_reservation_nosql`), 20 tables, 3 views, 7 procedures, 6 triggers (*Section 5* of `FINAL_DBMS_ABL_REPORT.md`).

### Part 2 — ABL-1: Conceptual Design, Relational Model & Normalization (`CO2`, `CO4`)
7. **Entity-Relationship (ER) Model:**
   - Insert [`final_project/docs/hotel_reservation_ER_diagram.png`](final_project/docs/hotel_reservation_ER_diagram.png) as a full-width figure.
   - Include the 3-layer classification table (10 Core + 2 Normalization + 8 Supplementary/Audit/Archive tables = **20 tables**) from *Section 6* of `FINAL_DBMS_ABL_REPORT.md`.
   - Include **Core Entities & Attributes**, **Relationship Cardinalities**, and **Participation Constraints** (*Sections 7, 8.3, and 9* of `FINAL_DBMS_ABL_REPORT.md`).
8. **Relational Schema & Integrity Constraints:**
   - Include the 20-table Relational Schema notation with **PK**, `*` (FK), and `[UQ]` (*Section 10* of `FINAL_DBMS_ABL_REPORT.md`).
   - Include the **20 Foreign Keys & `ON DELETE`/`ON UPDATE` Policies** table (*Section 11* of `FINAL_DBMS_ABL_REPORT.md`).
9. **Normalization (`1NF`, `2NF`, `3NF`, `BCNF`):**
   - Explain each normal form transformation (*Section 12* of `FINAL_DBMS_ABL_REPORT.md` + `docs/01_er_model_and_normalization.md`):
     - **1NF:** Split comma-separated `amenities` into `amenities` + `room_type_amenities`; split single-room `bookings` into `bookings` + `booking_rooms`.
     - **2NF:** Verify composite-key tables (`room_type_amenities`, `booking_rooms`, `booking_services` with `(booking_id, service_id, service_date)`).
     - **3NF & BCNF:** Moved `price_category` out of `rooms` to `room_types`; removed derived counts (`no_of_rooms`, `total_bookings`).

### Part 3 — ABL-2: SQL Implementation, Queries, Procedures & Triggers (`CO3`)
10. **DDL Implementation (`01_schema.sql`) + Results:**
    - Briefly describe the 5-script execution order (`01` → `02` → `03` → `04` → `05`).
    - Include key `CREATE TABLE` SQL snippets from [`01_schema.sql`](final_project/01_schema.sql) (or full DDL in Appendix) + **Screenshot of `SHOW TABLES;` showing all 20 tables**.
11. **Sample Data Population (`03_data.sql`) + Results:**
    - Summarize the dataset (*Section 6* of [`final_project/README.md`](final_project/README.md)) + **Screenshot of table row counts**.
12. **SQL Queries (`Q1`–`Q10` & Bonus) + Results:**
    - For each query in [`04_assignment_queries.sql`](final_project/04_assignment_queries.sql): write the **Question**, **SQL Code**, **Explanation** (*Sections 15–17* of `FINAL_DBMS_ABL_REPORT.md`), and **Output Table / Screenshot**.
    - Highlight `vw_customer_bill` (`Q10`) and explain how independent derived tables prevent Cartesian join fan-out.
    - Highlight the **Bonus Date-Overlap Query** (`existing.check_in < @requested_check_out AND existing.check_out > @requested_check_in`, returning `7` available rooms for `2028-02-15` to `2028-02-18`).
13. **Analytical & Operational Reports (`05_reporting_queries.sql`) + Results:**
    - Document Reports 1–11 (*Sections 18–19* of `FINAL_DBMS_ABL_REPORT.md`) with selected output tables/screenshots (especially **Report 1** live occupancy, **Report 4** billing audit with `0` discrepancies, **Report 7** payment methods, and **Report 11** archives).
14. **Stored Procedures & Triggers (`02_logic.sql`) + Execution Results *(Crucial for 5/5 Marks)*:**
    - Include the summary tables of all **7 Stored Procedures** and **6 Triggers** (*Section 14* of `FINAL_DBMS_ABL_REPORT.md`).
    - Show **live input + output results** (run the commands in [`start.md`](start.md) Section 4E) for:
      1. `sp_get_available_rooms` (returns available rooms for a date window).
      2. `sp_create_reservation` (multi-room atomic booking + auto-captured `booked_price_per_night`).
      3. `sp_update_booking_status` (`checked-in` → `checked-out`, showing `trg_bookings_au_status_sync`, `trg_rooms_au_status_log` writing `room_status_logs`, and `employee_activity_logs`).
      4. `sp_archive_booking` (copies stay into `booking_history` & `booking_history_rooms`).
      5. **Negative / Trigger Protection Test:** Show an overlap rejection (`ERROR 1644 (45000)`) or historical price protection (`ERROR 1644`) to prove triggers actively guard the database.

### Part 4 — NoSQL (MongoDB) Implementation & CRUD (`CO3`)
15. **MongoDB Document Design & CRUD Parity (`final_project/nosql/`):**
    - Explain the 3 `$jsonSchema`-validated collections (`rooms`, `customers`, `bookings`) from *Section 23* of `FINAL_DBMS_ABL_REPORT.md`.
    - Show **Create (`insertOne`)**, **Retrieve (`find` / `aggregate` — e.g., `Q1`, `Q6`, `Q10`)**, **Update (`updateOne`)**, and **Delete (`deleteOne`)** commands + output screenshots from [`start.md`](start.md) Section 4 and [`02_nosql_crud_and_queries.js`](final_project/nosql/02_nosql_crud_and_queries.js).

### Part 5 — Testing, Evaluation & Conclusion
16. **Integration Testing Summary (MySQL `8.0.46`):**
    - Summarize the **54 / 54 passing checks** and the 3 MySQL 8.0 fixes (`ERROR 3569`, `ERROR 1442`, `ERROR 1267`) from *Section 20* of `FINAL_DBMS_ABL_REPORT.md` and [`MYSQL_INTEGRATION_TEST_REPORT.md`](final_project/MYSQL_INTEGRATION_TEST_REPORT.md).
17. **Advantages, Limitations & Conclusion:**
    - *Sections 21, 22, and 24* of `FINAL_DBMS_ABL_REPORT.md`.

---

## 5. Screenshot Capture Checklist (Follow [`start.md`](start.md))

If you need fresh screenshots of query/procedure/trigger/NoSQL outputs, use [`start.md`](start.md) to spin up MySQL & MongoDB in Docker (or MySQL Workbench) and capture these:

- [ ] **DDL & Seed:** `SHOW TABLES;` (20 tables) and `SELECT COUNT(*)` summary or Workbench Schemas sidebar (`Tables (20)`, `Views (3)`, `Stored Procedures (7)`).
- [ ] **Assignment Queries:** Results of `Q1` through `Q10` (`vw_customer_bill`) and `BONUS QUERY`.
- [ ] **Reporting Queries:** Sample results from `05_reporting_queries.sql` (e.g., Reports 1, 4, 7, 11).
- [ ] **Stored Procedures & Triggers (Mandatory):**
  - [ ] `CALL sp_get_available_rooms('2028-02-15 14:00:00', '2028-02-18 11:00:00', NULL);`
  - [ ] `CALL sp_create_reservation(8, 2, '2028-09-10 14:00:00', '2028-09-13 11:00:00', '[3, 12]', @new_booking_id);` + `SELECT * FROM booking_rooms WHERE booking_id = @new_booking_id;`
  - [ ] `CALL sp_update_booking_status(@new_booking_id, 'checked-in', 2);` + `SELECT * FROM room_status_logs ORDER BY log_id DESC LIMIT 5;`
  - [ ] `CALL sp_archive_booking(@new_booking_id, FALSE);` (after `'checked-out'`) + `SELECT * FROM booking_history;`
  - [ ] One error screenshot showing trigger/procedure overlap rejection (`ERROR 1644`).
- [ ] **NoSQL (`mongosh`):** Output of `02_nosql_crud_and_queries.js` or interactive `insertOne`, `find`/`aggregate`, `updateOne`, `deleteOne` from `start.md`.

---

## 6. Formatting Tips & Common Mistakes to Avoid

1. **Don't paste raw `mermaid` code into Word:** `FINAL_DBMS_ABL_REPORT.md` uses Mermaid syntax for diagrams in Section 8. In Word/Google Docs, insert the pre-rendered [`final_project/docs/hotel_reservation_ER_diagram.png`](final_project/docs/hotel_reservation_ER_diagram.png) instead (or render Mermaid at `mermaid.live` if you want the 3-layer overview diagram as an image).
2. **Use the RIGHT ER diagram:** Insert `final_project/docs/hotel_reservation_ER_diagram.png` (20 entities), **not** `hotel_management_sys_ER.png` in the root folder.
3. **Never omit results:** The ABL-2 rubric explicitly awards 5/5 only for *"Report with triggers and stored procedures also, **with their results**."* Always pair SQL/NoSQL code blocks with a formatted result table or terminal/Workbench screenshot.
4. **Keep SQL code readable:** Use a monospace font (e.g., `Consolas` or `Courier New`, 9–10 pt) with light gray shading for SQL/MongoDB code blocks, and caption every figure (`Figure 1: ...`) and table (`Table 1: ...`).
5. **Reset cleanly after taking screenshots:** If you ran demo commands in MySQL or MongoDB, re-run `final_project/03_data.sql` (or `01_nosql_seed.js`) so the database is back in its clean state for the live demo.
