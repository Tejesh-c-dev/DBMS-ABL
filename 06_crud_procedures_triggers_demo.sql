-- ============================================================================
-- Hotel Reservation Management System (DBMS ABL-2 Assignment)
-- Stage 6: SQL CRUD Operations, Stored Procedures & Triggers Demonstration
-- ============================================================================
-- Target Engine   : MySQL 8.x (InnoDB, utf8mb4_unicode_ci)
-- Target Database : hotel_reservation_system (01_schema.sql + 02_logic.sql + 03_data.sql)
-- Note            : Self-contained happy-path demo; cleans up temporary demo
--                   rows at the end so baseline seed data remains intact.
-- ============================================================================

USE hotel_reservation_system;

-- ============================================================================
-- PART 1: SQL CRUD OPERATIONS (Create, Retrieve, Update, Delete)
-- ============================================================================

-- 1.1 CREATE (INSERT): Add a new walk-in guest
INSERT INTO customers (full_name, contact_number, email, id_proof_type, id_proof_number)
VALUES ('Karan Malhotra', '9876501234', 'karan.malhotra@example.com', 'Aadhar', '6123-7890-4512');

SET @demo_customer_id = LAST_INSERT_ID();

-- 1.2 RETRIEVE (SELECT): Verify newly inserted guest record
SELECT customer_id, full_name, contact_number, email, id_proof_type, id_proof_number
FROM customers
WHERE customer_id = @demo_customer_id;

-- 1.3 UPDATE: Update guest contact number and email
UPDATE customers
SET contact_number = '9876599999',
    email = 'karan.m.updated@example.com'
WHERE customer_id = @demo_customer_id;

SELECT customer_id, full_name, contact_number, email
FROM customers
WHERE customer_id = @demo_customer_id;

-- 1.4 CREATE + TRIGGER AUTO-PRICE SNAPSHOT: Insert a booking & room allocation
-- Passing default booked_price_per_night (omitted = 0.00) fires trg_prevent_double_booking
-- which auto-captures 2500.00 from room_types for Room 103 (Single Standard).
INSERT INTO bookings (customer_id, check_in, check_out, status)
VALUES (@demo_customer_id, '2028-04-01 14:00:00', '2028-04-04 11:00:00', 'booked');

SET @crud_booking_id = LAST_INSERT_ID();

INSERT INTO booking_rooms (booking_id, room_id)
VALUES (@crud_booking_id, 3);

-- RETRIEVE: Confirm trg_prevent_double_booking auto-filled booked_price_per_night = 2500.00
SELECT
    b.booking_id,
    c.full_name AS customer_name,
    r.room_number,
    rt.type_name,
    br.booked_price_per_night,
    DATEDIFF(b.check_out, b.check_in) AS nights,
    DATEDIFF(b.check_out, b.check_in) * br.booked_price_per_night AS calculated_bill,
    b.status
FROM bookings b
INNER JOIN customers c ON b.customer_id = c.customer_id
INNER JOIN booking_rooms br ON b.booking_id = br.booking_id
INNER JOIN rooms r ON br.room_id = r.room_id
INNER JOIN room_types rt ON r.type_id = rt.type_id
WHERE b.booking_id = @crud_booking_id;

-- 1.5 DELETE: Delete the SQL CRUD demo booking (cascades booking_rooms) and demo guest
DELETE FROM bookings WHERE booking_id = @crud_booking_id;
DELETE FROM customers WHERE customer_id = @demo_customer_id;

SELECT COUNT(*) AS remaining_demo_customers
FROM customers
WHERE email = 'karan.m.updated@example.com';


-- ============================================================================
-- PART 2: STORED PROCEDURES & TRIGGERS END-TO-END LIFECYCLE DEMO
-- ============================================================================

-- 2.1 RETRIEVE Procedure: Find available rooms for 2028-02-15 to 2028-02-18
CALL sp_get_available_rooms('2028-02-15 14:00:00', '2028-02-18 11:00:00');

-- 2.2 CREATE Procedure: Reserve Room 103 (room_id=3) for Customer 8 (Meera Krishnan)
CALL sp_create_reservation(8, 3, '2028-05-10 14:00:00', '2028-05-13 11:00:00');

SELECT MAX(booking_id) INTO @sp_booking_id
FROM bookings
WHERE customer_id = 8;

-- Check Room 103 status before check-in
SELECT room_id, room_number, current_status AS status_before_checkin
FROM rooms
WHERE room_id = 3;

-- 2.3 UPDATE Procedure + AFTER UPDATE Trigger (trg_sync_room_status):
-- Check-in updates bookings.status -> 'checked-in' and auto-sets Room 103 -> 'occupied'
CALL sp_update_booking_status(@sp_booking_id, 'checked-in');

-- Check-out updates bookings.status -> 'checked-out' and auto-sets Room 103 -> 'available'
CALL sp_update_booking_status(@sp_booking_id, 'checked-out');

-- 2.4 DELETE Procedure + BEFORE DELETE Trigger (trg_before_delete_booking):
-- Deletes the checked-out demo reservation cleanly
CALL sp_delete_booking(@sp_booking_id);

-- 2.5 Bonus Trigger Check (trg_before_delete_booking freeing a 'reserved' room):
-- Create a temporary 'booked' reservation on Room 103, mark room 'reserved', then delete booking
CALL sp_create_reservation(8, 3, '2028-06-01 14:00:00', '2028-06-03 11:00:00');
SELECT MAX(booking_id) INTO @temp_reserved_booking_id FROM bookings WHERE customer_id = 8;
UPDATE rooms SET current_status = 'reserved' WHERE room_id = 3;

SELECT room_id, room_number, current_status AS status_while_reserved
FROM rooms WHERE room_id = 3;

CALL sp_delete_booking(@temp_reserved_booking_id);

SELECT room_id, room_number, current_status AS status_after_delete_trigger
FROM rooms WHERE room_id = 3;
