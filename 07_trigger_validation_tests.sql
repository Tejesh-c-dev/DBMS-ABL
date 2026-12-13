-- ============================================================================
-- Hotel Reservation Management System (DBMS ABL-2 Assignment)
-- Stage 7: Negative Validation Tests (Triggers & Stored Procedures)
-- ============================================================================
-- Purpose : Demonstrates constraint & trigger rejections (expected SIGNAL errors).
-- Run via : mysql -u root -p --force < 07_trigger_validation_tests.sql
-- ============================================================================

USE hotel_reservation_system;

-- 1. Trigger Test: trg_prevent_double_booking blocks overlapping direct INSERT
-- Booking 3 already holds Room 202 (room_id = 5) from 2028-02-14 to 2028-02-17.
INSERT INTO bookings (customer_id, check_in, check_out, status)
VALUES (8, '2028-02-15 14:00:00', '2028-02-16 11:00:00', 'booked');

SET @conflict_booking_id = LAST_INSERT_ID();

-- Expected ERROR 1644 (45000): Double-booking blocked: room is already booked on these dates.
INSERT INTO booking_rooms (booking_id, room_id, booked_price_per_night)
VALUES (@conflict_booking_id, 5, 4200.00);

-- Clean up the unallocated booking header created for the negative test
DELETE FROM bookings WHERE booking_id = @conflict_booking_id;

-- 2. Stored Procedure Test: sp_create_reservation blocks maintenance room (Room 203, room_id = 6)
-- Expected ERROR 1644 (45000): Error: Room is currently under maintenance.
CALL sp_create_reservation(8, 6, '2028-07-01 14:00:00', '2028-07-03 11:00:00');

-- 3. Trigger Test: trg_before_delete_booking blocks deleting an active 'checked-in' booking (Booking 2)
-- Expected ERROR 1644 (45000): Delete blocked: cannot delete an active checked-in booking.
CALL sp_delete_booking(2);
