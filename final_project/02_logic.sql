-- ============================================================================
-- Hotel Reservation Management System (DBMS ABL Assignment)
-- Simple & Presentation-Friendly Logic: 1 View, 2 Procedures, 2 Triggers
-- ============================================================================
-- Target Engine: MySQL 8.x (InnoDB, utf8mb4_unicode_ci)
-- ============================================================================

USE hotel_reservation_system;

-- Clean up any previous objects
DROP TRIGGER IF EXISTS trg_room_types_au_price_history;
DROP TRIGGER IF EXISTS trg_rooms_au_status_log;
DROP TRIGGER IF EXISTS trg_bookings_au_status_sync;
DROP TRIGGER IF EXISTS trg_bookings_bu_validate_dates;
DROP TRIGGER IF EXISTS trg_booking_rooms_bu_validate;
DROP TRIGGER IF EXISTS trg_booking_rooms_bi_validate;
DROP TRIGGER IF EXISTS trg_prevent_double_booking;
DROP TRIGGER IF EXISTS trg_sync_room_status;

DROP PROCEDURE IF EXISTS sp_archive_booking;
DROP PROCEDURE IF EXISTS sp_update_room_status;
DROP PROCEDURE IF EXISTS sp_update_booking_status;
DROP PROCEDURE IF EXISTS sp_allocate_booking_room;
DROP PROCEDURE IF EXISTS sp_create_reservation;
DROP PROCEDURE IF EXISTS sp_get_available_rooms;
DROP PROCEDURE IF EXISTS sp_resolve_room_rate;

DROP VIEW IF EXISTS vw_room_occupancy_summary;
DROP VIEW IF EXISTS vw_booking_invoice_summary;
DROP VIEW IF EXISTS vw_customer_bill;

-- ============================================================================
-- 1. VIEW: vw_customer_bill
-- ============================================================================
-- Shows total reservations and total room bill for every customer.
CREATE OR REPLACE VIEW vw_customer_bill AS
SELECT
    c.customer_id,
    c.full_name AS customer_name,
    COUNT(DISTINCT b.booking_id) AS total_reservations,
    COALESCE(SUM(
        CASE
            WHEN b.status <> 'cancelled'
            THEN DATEDIFF(b.check_out, b.check_in) * br.booked_price_per_night
            ELSE 0
        END
    ), 0.00) AS total_bill
FROM customers c
LEFT JOIN bookings b ON c.customer_id = b.customer_id
LEFT JOIN booking_rooms br ON b.booking_id = br.booking_id
GROUP BY c.customer_id, c.full_name;

-- ============================================================================
-- 2. STORED PROCEDURES (Plain SQL, Easy to Explain)
-- ============================================================================
DELIMITER $$

-- ----------------------------------------------------------------------------
-- 2.1 sp_get_available_rooms(check_in, check_out)
-- Lists all rooms that are NOT in maintenance and NOT booked in that window.
-- Example call:
--   CALL sp_get_available_rooms('2028-02-15 14:00:00', '2028-02-18 11:00:00');
-- ----------------------------------------------------------------------------
CREATE PROCEDURE sp_get_available_rooms(
    IN p_check_in  DATETIME,
    IN p_check_out DATETIME
)
BEGIN
    SELECT
        r.room_id,
        r.room_number,
        rt.type_name AS room_type,
        rt.price_per_night,
        r.floor,
        r.current_status
    FROM rooms r
    INNER JOIN room_types rt ON r.type_id = rt.type_id
    WHERE r.current_status <> 'maintenance'
      AND r.room_id NOT IN (
          SELECT br.room_id
          FROM booking_rooms br
          INNER JOIN bookings b ON br.booking_id = b.booking_id
          WHERE b.status <> 'cancelled'
            AND b.check_in < p_check_out
            AND b.check_out > p_check_in
      )
    ORDER BY r.room_number ASC;
END$$

-- ----------------------------------------------------------------------------
-- 2.2 sp_create_reservation(customer_id, room_id, check_in, check_out)
-- Books a single room after checking dates and overlapping reservations.
-- Example call:
--   CALL sp_create_reservation(1, 3, '2028-03-10 14:00:00', '2028-03-12 11:00:00');
-- ----------------------------------------------------------------------------
CREATE PROCEDURE sp_create_reservation(
    IN p_customer_id INT,
    IN p_room_id     INT,
    IN p_check_in    DATETIME,
    IN p_check_out   DATETIME
)
BEGIN
    DECLARE v_conflicts INT DEFAULT 0;
    DECLARE v_booking_id INT;
    DECLARE v_price DECIMAL(10,2);

    -- 1. Validate dates
    IF p_check_out <= p_check_in THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Error: check_out must be after check_in.';
    END IF;

    -- 2. Check if the room is already booked for overlapping dates
    SELECT COUNT(*) INTO v_conflicts
    FROM booking_rooms br
    INNER JOIN bookings b ON br.booking_id = b.booking_id
    WHERE br.room_id = p_room_id
      AND b.status <> 'cancelled'
      AND b.check_in < p_check_out
      AND b.check_out > p_check_in;

    IF v_conflicts > 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Error: Room is already booked for those dates.';
    END IF;

    -- 3. Get the room's current nightly price
    SELECT rt.price_per_night INTO v_price
    FROM rooms r
    INNER JOIN room_types rt ON r.type_id = rt.type_id
    WHERE r.room_id = p_room_id;

    -- 4. Insert into bookings and booking_rooms
    INSERT INTO bookings (customer_id, check_in, check_out, status)
    VALUES (p_customer_id, p_check_in, p_check_out, 'booked');

    SET v_booking_id = LAST_INSERT_ID();

    INSERT INTO booking_rooms (booking_id, room_id, booked_price_per_night)
    VALUES (v_booking_id, p_room_id, v_price);

    -- 5. Return the created booking ID
    SELECT v_booking_id AS new_booking_id, 'Reservation created successfully' AS message;
END$$

-- ============================================================================
-- 3. TRIGGERS (Plain SQL, Easy to Explain)
-- ============================================================================

-- ----------------------------------------------------------------------------
-- 3.1 trg_prevent_double_booking (BEFORE INSERT on booking_rooms)
-- Automatically blocks double-booking even on direct INSERTs, and fills
-- booked_price_per_night from room_types if 0.00 is passed.
-- ----------------------------------------------------------------------------
CREATE TRIGGER trg_prevent_double_booking
BEFORE INSERT ON booking_rooms
FOR EACH ROW
BEGIN
    DECLARE v_check_in  DATETIME;
    DECLARE v_check_out DATETIME;
    DECLARE v_status    VARCHAR(20);
    DECLARE v_conflicts INT DEFAULT 0;
    DECLARE v_price     DECIMAL(10,2);

    -- Get dates and status of the booking being inserted
    SELECT check_in, check_out, status
    INTO v_check_in, v_check_out, v_status
    FROM bookings
    WHERE booking_id = NEW.booking_id;

    -- Check for overlapping active bookings on the same room
    IF v_status <> 'cancelled' THEN
        SELECT COUNT(*) INTO v_conflicts
        FROM booking_rooms br
        INNER JOIN bookings b ON br.booking_id = b.booking_id
        WHERE br.room_id = NEW.room_id
          AND b.status <> 'cancelled'
          AND b.check_in < v_check_out
          AND b.check_out > v_check_in;

        IF v_conflicts > 0 THEN
            SIGNAL SQLSTATE '45000'
                SET MESSAGE_TEXT = 'Double-booking blocked: room is already booked on these dates.';
        END IF;
    END IF;

    -- Auto-fill nightly price if omitted (0.00)
    IF NEW.booked_price_per_night = 0.00 THEN
        SELECT rt.price_per_night INTO v_price
        FROM rooms r
        INNER JOIN room_types rt ON r.type_id = rt.type_id
        WHERE r.room_id = NEW.room_id;

        SET NEW.booked_price_per_night = v_price;
    END IF;
END$$

-- ----------------------------------------------------------------------------
-- 3.2 trg_sync_room_status (AFTER UPDATE on bookings)
-- Automatically updates room status when a guest checks in or checks out.
-- ----------------------------------------------------------------------------
CREATE TRIGGER trg_sync_room_status
AFTER UPDATE ON bookings
FOR EACH ROW
BEGIN
    IF NEW.status = 'checked-in' AND OLD.status <> 'checked-in' THEN
        UPDATE rooms r
        INNER JOIN booking_rooms br ON r.room_id = br.room_id
        SET r.current_status = 'occupied'
        WHERE br.booking_id = NEW.booking_id;
    ELSEIF NEW.status IN ('checked-out', 'cancelled') AND OLD.status <> NEW.status THEN
        UPDATE rooms r
        INNER JOIN booking_rooms br ON r.room_id = br.room_id
        SET r.current_status = 'available'
        WHERE br.booking_id = NEW.booking_id
          AND r.current_status <> 'maintenance';
    END IF;
END$$

DELIMITER ;
