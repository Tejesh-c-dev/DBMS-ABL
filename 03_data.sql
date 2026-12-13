-- ============================================================================
-- Hotel Reservation Management System (DBMS ABL Assignment)
-- Simplified Presentation Seed Data: 5 Core Tables (MySQL 8.x)
-- ============================================================================
-- Coverage Checklist:
--   * All 5 core tables populated with consistent, realistic records
--   * Multiple customers with multiple reservations (Customers 1, 2, 3, 4)
--   * Customer with zero bookings (Customer 8: Meera Krishnan)
--   * 4 room types with prices both above and below the inventory & catalog avg
--   * Multi-room bookings (same-type multi-room & mixed-type multi-room)
--   * Rooms never booked (103, 303, 402) + room with only cancelled booking (302)
--   * Rooms in maintenance status (203, 303)
--   * Dynamic current-month bookings (anchored to CURRENT_DATE) + past-month bookings
--   * Historical booked_price_per_night snapshots differing from current catalog prices
--   * Cancelled bookings (Bookings 6, 11)
--   * Deterministic 2028-02-15..2028-02-18 overlap, non-overlap & same-day turnover cases
-- ============================================================================

USE hotel_reservation_system;

-- ----------------------------------------------------------------------------
-- Clean existing rows and reset AUTO_INCREMENT counters for idempotent re-runs
-- ----------------------------------------------------------------------------
SET FOREIGN_KEY_CHECKS = 0;

TRUNCATE TABLE booking_rooms;
TRUNCATE TABLE bookings;
TRUNCATE TABLE rooms;
TRUNCATE TABLE room_types;
TRUNCATE TABLE customers;

SET FOREIGN_KEY_CHECKS = 1;

-- ============================================================================
-- 1. MASTER & LOOKUP TABLES
-- ============================================================================

-- 1.1 Customers (8 customers: 4 repeat guests, 3 single-booking, 1 zero-booking)
INSERT INTO customers (customer_id, full_name, contact_number, email, id_proof_type, id_proof_number, registration_date) VALUES
(1, 'Aarav Mehta',     '9820112233', 'aarav.mehta@example.com',     'Aadhar',          '4123-5678-9012', TIMESTAMP(DATE_FORMAT(CURRENT_DATE, '%Y-%m-01')) - INTERVAL 3 MONTH),
(2, 'Priya Nair',      '9845098765', 'priya.nair@example.com',      'Passport',        'P8912345',       TIMESTAMP(DATE_FORMAT(CURRENT_DATE, '%Y-%m-01')) - INTERVAL 2 MONTH),
(3, 'Rohan Kulkarni',  '9765432109', 'rohan.kulkarni@example.com',  'Driving License', 'MH12-20210045',  TIMESTAMP(DATE_FORMAT(CURRENT_DATE, '%Y-%m-01')) - INTERVAL 4 MONTH),
(4, 'Sneha Iyer',      '9900112244', 'sneha.iyer@example.com',      'PAN',             'ABCDE4321K',     TIMESTAMP(DATE_FORMAT(CURRENT_DATE, '%Y-%m-01')) - INTERVAL 1 MONTH),
(5, 'Vikram Joshi',    '9811223344', 'vikram.joshi@example.com',    'Aadhar',          '5234-6789-0123', TIMESTAMP(DATE_FORMAT(CURRENT_DATE, '%Y-%m-01')) - INTERVAL 2 MONTH),
(6, 'Ananya Deshmukh', '9822334455', 'ananya.deshmukh@example.com', 'Passport',        'Z7654321',       TIMESTAMP(DATE_FORMAT(CURRENT_DATE, '%Y-%m-01')) + INTERVAL 1 DAY),
(7, 'Kabir Sharma',    '9833445566', 'kabir.sharma@example.com',    'Driving License', 'DL04-20229988',  TIMESTAMP(DATE_FORMAT(CURRENT_DATE, '%Y-%m-01')) + INTERVAL 2 DAY),
(8, 'Meera Krishnan',  '9844556677', 'meera.krishnan@example.com',  'PAN',             'FGHIJ9876L',     TIMESTAMP(DATE_FORMAT(CURRENT_DATE, '%Y-%m-01')) - INTERVAL 6 MONTH);

-- 1.2 Room Types
-- Catalog average = (2500 + 4200 + 6800 + 11500) / 4 = 6250.00
-- Inventory-weighted average across 12 rooms = 67700 / 12 = 5641.67
INSERT INTO room_types (type_id, type_name, price_per_night, price_category, description) VALUES
(1, 'Single Standard',    2500.00,  'standard', 'Cozy single-occupancy room suited for solo business travelers.'),
(2, 'Double Deluxe',      4200.00,  'deluxe',   'Spacious double room with balcony and queen-size bedding.'),
(3, 'Executive Premium',  6800.00,  'premium',  'Executive corner room with dedicated workspace and lounge access.'),
(4, 'Presidential Suite', 11500.00, 'suite',    'Luxury multi-zone suite with jacuzzi, kitchenette, and panoramic view.');

-- 1.3 Rooms (12 rooms across 4 floors & 4 types)
-- Never booked: 103, 303, 402 | Maintenance: 203, 303 | Only cancelled booking: 302
INSERT INTO rooms (room_id, room_number, type_id, capacity, floor, current_status) VALUES
(1,  '101', 1, 1, 1, 'available'),
(2,  '102', 1, 1, 1, 'occupied'),
(3,  '103', 1, 1, 1, 'available'),
(4,  '201', 2, 2, 2, 'available'),
(5,  '202', 2, 2, 2, 'reserved'),
(6,  '203', 2, 2, 2, 'maintenance'),
(7,  '204', 2, 2, 2, 'available'),
(8,  '301', 3, 3, 3, 'occupied'),
(9,  '302', 3, 3, 3, 'available'),
(10, '303', 3, 3, 3, 'maintenance'),
(11, '401', 4, 4, 4, 'reserved'),
(12, '402', 4, 4, 4, 'available');

-- ============================================================================
-- 2. RESERVATIONS & ROOM ALLOCATIONS
-- ============================================================================
INSERT INTO bookings (booking_id, customer_id, check_in, check_out, booking_date, status) VALUES
-- Booking 1: Aarav Mehta (-2M, checked-out, 3 nights, multi-room mixed types)
(1,  1,
     TIMESTAMP(DATE_FORMAT(CURRENT_DATE, '%Y-%m-01')) - INTERVAL 2 MONTH + INTERVAL 5 DAY + INTERVAL 14 HOUR,
     TIMESTAMP(DATE_FORMAT(CURRENT_DATE, '%Y-%m-01')) - INTERVAL 2 MONTH + INTERVAL 8 DAY + INTERVAL 11 HOUR,
     TIMESTAMP(DATE_FORMAT(CURRENT_DATE, '%Y-%m-01')) - INTERVAL 2 MONTH + INTERVAL 1 DAY + INTERVAL 10 HOUR,
     'checked-out'),
-- Booking 2: Aarav Mehta (current month, checked-in, 4 nights)
(2,  1,
     TIMESTAMP(DATE_FORMAT(CURRENT_DATE, '%Y-%m-01')) + INTERVAL 3 DAY + INTERVAL 14 HOUR,
     TIMESTAMP(DATE_FORMAT(CURRENT_DATE, '%Y-%m-01')) + INTERVAL 7 DAY + INTERVAL 11 HOUR,
     TIMESTAMP(DATE_FORMAT(CURRENT_DATE, '%Y-%m-01')) + INTERVAL 1 DAY + INTERVAL 9 HOUR,
     'checked-in'),
-- Booking 3: Aarav Mehta (current-month booking_date, future stay 2028-02-14..2028-02-17)
(3,  1,
     '2028-02-14 14:00:00',
     '2028-02-17 11:00:00',
     TIMESTAMP(DATE_FORMAT(CURRENT_DATE, '%Y-%m-01')) + INTERVAL 2 DAY + INTERVAL 11 HOUR,
     'booked'),
-- Booking 4: Priya Nair (-1M, checked-out, 3 nights, 2 Single Standard rooms)
(4,  2,
     TIMESTAMP(DATE_FORMAT(CURRENT_DATE, '%Y-%m-01')) - INTERVAL 1 MONTH + INTERVAL 10 DAY + INTERVAL 14 HOUR,
     TIMESTAMP(DATE_FORMAT(CURRENT_DATE, '%Y-%m-01')) - INTERVAL 1 MONTH + INTERVAL 13 DAY + INTERVAL 11 HOUR,
     TIMESTAMP(DATE_FORMAT(CURRENT_DATE, '%Y-%m-01')) - INTERVAL 1 MONTH + INTERVAL 2 DAY + INTERVAL 15 HOUR,
     'checked-out'),
-- Booking 5: Priya Nair (current month, booked, 3 nights)
(5,  2,
     TIMESTAMP(DATE_FORMAT(CURRENT_DATE, '%Y-%m-01')) + INTERVAL 10 DAY + INTERVAL 14 HOUR,
     TIMESTAMP(DATE_FORMAT(CURRENT_DATE, '%Y-%m-01')) + INTERVAL 13 DAY + INTERVAL 11 HOUR,
     TIMESTAMP(DATE_FORMAT(CURRENT_DATE, '%Y-%m-01')) + INTERVAL 2 DAY + INTERVAL 16 HOUR,
     'booked'),
-- Booking 6: Priya Nair (-1M booking_date, 2028-02-15..2028-02-18, CANCELLED)
(6,  2,
     '2028-02-15 14:00:00',
     '2028-02-18 11:00:00',
     TIMESTAMP(DATE_FORMAT(CURRENT_DATE, '%Y-%m-01')) - INTERVAL 1 MONTH + INTERVAL 18 DAY + INTERVAL 12 HOUR,
     'cancelled'),
-- Booking 7: Rohan Kulkarni (-3M, checked-out, 2 nights, 3 rooms)
(7,  3,
     TIMESTAMP(DATE_FORMAT(CURRENT_DATE, '%Y-%m-01')) - INTERVAL 3 MONTH + INTERVAL 12 DAY + INTERVAL 14 HOUR,
     TIMESTAMP(DATE_FORMAT(CURRENT_DATE, '%Y-%m-01')) - INTERVAL 3 MONTH + INTERVAL 14 DAY + INTERVAL 11 HOUR,
     TIMESTAMP(DATE_FORMAT(CURRENT_DATE, '%Y-%m-01')) - INTERVAL 3 MONTH + INTERVAL 5 DAY + INTERVAL 10 HOUR,
     'checked-out'),
-- Booking 8: Rohan Kulkarni (current month, checked-out, 2 nights)
(8,  3,
     TIMESTAMP(DATE_FORMAT(CURRENT_DATE, '%Y-%m-01')) + INTERVAL 2 DAY + INTERVAL 14 HOUR,
     TIMESTAMP(DATE_FORMAT(CURRENT_DATE, '%Y-%m-01')) + INTERVAL 4 DAY + INTERVAL 11 HOUR,
     TIMESTAMP(DATE_FORMAT(CURRENT_DATE, '%Y-%m-01')) + INTERVAL 1 DAY + INTERVAL 14 HOUR,
     'checked-out'),
-- Booking 9: Sneha Iyer (current month, checked-in, 2 nights)
(9,  4,
     TIMESTAMP(DATE_FORMAT(CURRENT_DATE, '%Y-%m-01')) + INTERVAL 4 DAY + INTERVAL 14 HOUR,
     TIMESTAMP(DATE_FORMAT(CURRENT_DATE, '%Y-%m-01')) + INTERVAL 6 DAY + INTERVAL 11 HOUR,
     TIMESTAMP(DATE_FORMAT(CURRENT_DATE, '%Y-%m-01')) + INTERVAL 3 DAY + INTERVAL 10 HOUR,
     'checked-in'),
-- Booking 10: Sneha Iyer (-1M booking_date, 2028-02-10..2028-02-15 -> same-day checkout turnover on 2028-02-15)
(10, 4,
     '2028-02-10 14:00:00',
     '2028-02-15 11:00:00',
     TIMESTAMP(DATE_FORMAT(CURRENT_DATE, '%Y-%m-01')) - INTERVAL 1 MONTH + INTERVAL 20 DAY + INTERVAL 9 HOUR,
     'booked'),
-- Booking 11: Vikram Joshi (-1M, cancelled)
(11, 5,
     TIMESTAMP(DATE_FORMAT(CURRENT_DATE, '%Y-%m-01')) - INTERVAL 1 MONTH + INTERVAL 15 DAY + INTERVAL 14 HOUR,
     TIMESTAMP(DATE_FORMAT(CURRENT_DATE, '%Y-%m-01')) - INTERVAL 1 MONTH + INTERVAL 18 DAY + INTERVAL 11 HOUR,
     TIMESTAMP(DATE_FORMAT(CURRENT_DATE, '%Y-%m-01')) - INTERVAL 1 MONTH + INTERVAL 5 DAY + INTERVAL 12 HOUR,
     'cancelled'),
-- Booking 12: Ananya Deshmukh (current-month booking_date, 2028-02-18..2028-02-21 -> same-day check-in turnover on 2028-02-18)
(12, 6,
     '2028-02-18 14:00:00',
     '2028-02-21 11:00:00',
     TIMESTAMP(DATE_FORMAT(CURRENT_DATE, '%Y-%m-01')) + INTERVAL 4 DAY + INTERVAL 11 HOUR,
     'booked'),
-- Booking 13: Kabir Sharma (current-month booking_date, 2028-02-16..2028-02-19 -> multi-room overlapping test window)
(13, 7,
     '2028-02-16 14:00:00',
     '2028-02-19 11:00:00',
     TIMESTAMP(DATE_FORMAT(CURRENT_DATE, '%Y-%m-01')) + INTERVAL 5 DAY + INTERVAL 15 HOUR,
     'booked');

-- 2.2 Booking Room Allocations (M:N + historical nightly rate snapshot)
INSERT INTO booking_rooms (booking_id, room_id, booked_price_per_night) VALUES
(1,  1,  2200.00),
(1,  4,  4000.00),
(2,  8,  6800.00),
(3,  5,  4200.00),
(4,  1,  2500.00),
(4,  2,  2500.00),
(5,  11, 13500.00),
(6,  9,  6800.00),
(7,  4,  4200.00),
(7,  6,  4200.00),
(7,  8,  6800.00),
(8,  7,  4200.00),
(9,  2,  2500.00),
(10, 4,  4200.00),
(11, 5,  4200.00),
(12, 7,  4200.00),
(13, 8,  6800.00),
(13, 11, 11500.00);
