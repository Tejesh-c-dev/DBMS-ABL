-- ============================================================================
-- Hotel Reservation Management System (DBMS ABL Assignment)
-- Simplified Presentation Schema: MySQL 8.x Normalized DDL (5 Core Tables)
-- ============================================================================
-- Tables:
--   1. customers     - Guest profiles and unique ID proofs
--   2. room_types    - Room categories and catalog nightly rates
--   3. rooms         - Physical room inventory and current status
--   4. bookings      - Reservation headers, stay dates, and status
--   5. booking_rooms - M:N room allocations with frozen nightly rate snapshots
-- Target Engine: MySQL 8.x (InnoDB, utf8mb4)
-- ============================================================================

CREATE DATABASE IF NOT EXISTS hotel_reservation_system
    CHARACTER SET utf8mb4
    COLLATE utf8mb4_unicode_ci;

USE hotel_reservation_system;

-- ----------------------------------------------------------------------------
-- Drop tables in reverse foreign-key dependency order for clean re-runs
-- ----------------------------------------------------------------------------
DROP TABLE IF EXISTS booking_rooms;
DROP TABLE IF EXISTS bookings;
DROP TABLE IF EXISTS rooms;
DROP TABLE IF EXISTS room_types;
DROP TABLE IF EXISTS customers;

-- ============================================================================
-- 1. customers
-- ============================================================================
CREATE TABLE customers (
    customer_id        INT AUTO_INCREMENT PRIMARY KEY,
    full_name          VARCHAR(100) NOT NULL,
    contact_number     VARCHAR(15) NOT NULL,
    email              VARCHAR(100) NULL,
    id_proof_type      ENUM('Aadhar', 'Passport', 'Driving License', 'PAN', 'Other') NOT NULL,
    id_proof_number    VARCHAR(50) NOT NULL,
    registration_date  DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT uq_customers_email UNIQUE (email),
    CONSTRAINT uq_customers_id_proof UNIQUE (id_proof_type, id_proof_number),
    INDEX idx_customers_name (full_name)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ============================================================================
-- 2. room_types
-- ============================================================================
CREATE TABLE room_types (
    type_id          INT AUTO_INCREMENT PRIMARY KEY,
    type_name        VARCHAR(50) NOT NULL,
    price_per_night  DECIMAL(10,2) NOT NULL,
    price_category   ENUM('standard', 'premium', 'deluxe', 'suite') NOT NULL,
    description      TEXT NULL,

    CONSTRAINT uq_room_types_name UNIQUE (type_name),
    CONSTRAINT chk_room_types_price CHECK (price_per_night > 0)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ============================================================================
-- 3. rooms
-- ============================================================================
CREATE TABLE rooms (
    room_id         INT AUTO_INCREMENT PRIMARY KEY,
    room_number     VARCHAR(10) NOT NULL,
    type_id         INT NOT NULL,
    capacity        INT NOT NULL,
    floor           INT NOT NULL,
    current_status  ENUM('available', 'occupied', 'maintenance', 'reserved') NOT NULL DEFAULT 'available',

    CONSTRAINT uq_rooms_number UNIQUE (room_number),
    CONSTRAINT chk_rooms_capacity CHECK (capacity > 0),
    CONSTRAINT chk_rooms_floor CHECK (floor >= 0),
    CONSTRAINT fk_rooms_room_type
        FOREIGN KEY (type_id) REFERENCES room_types(type_id)
        ON DELETE RESTRICT ON UPDATE CASCADE,
    INDEX idx_rooms_type_status_num (type_id, current_status, room_number)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ============================================================================
-- 4. bookings
-- ============================================================================
CREATE TABLE bookings (
    booking_id    INT AUTO_INCREMENT PRIMARY KEY,
    customer_id   INT NOT NULL,
    check_in      DATETIME NOT NULL,
    check_out     DATETIME NOT NULL,
    booking_date  DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    status        ENUM('booked', 'checked-in', 'checked-out', 'cancelled') NOT NULL DEFAULT 'booked',

    CONSTRAINT chk_bookings_dates CHECK (check_out > check_in),
    CONSTRAINT fk_bookings_customer
        FOREIGN KEY (customer_id) REFERENCES customers(customer_id)
        ON DELETE RESTRICT ON UPDATE CASCADE,
    INDEX idx_bookings_customer_checkin (customer_id, check_in),
    INDEX idx_bookings_dates_status (check_in, check_out, status)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ============================================================================
-- 5. booking_rooms (M:N junction + historical nightly rate snapshot)
-- ============================================================================
-- DEFAULT 0.00 acts as a sentinel for trg_booking_rooms_bi_validate to
-- auto-capture room_types.price_per_night when omitted; CHECK (> 0) prevents 0.00 storage.
CREATE TABLE booking_rooms (
    booking_id              INT NOT NULL,
    room_id                 INT NOT NULL,
    booked_price_per_night  DECIMAL(10,2) NOT NULL DEFAULT 0.00,

    PRIMARY KEY (booking_id, room_id),
    CONSTRAINT chk_booking_rooms_price CHECK (booked_price_per_night > 0),
    CONSTRAINT fk_booking_rooms_booking
        FOREIGN KEY (booking_id) REFERENCES bookings(booking_id)
        ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT fk_booking_rooms_room
        FOREIGN KEY (room_id) REFERENCES rooms(room_id)
        ON DELETE RESTRICT ON UPDATE CASCADE,
    INDEX idx_booking_rooms_room (room_id, booking_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
