-- ============================================================================
-- Hotel Reservation Management System (DBMS ABL Assignment)
-- Stored Logic: 1 View, 4 CRUD Stored Procedures, 3 Triggers (Insert/Update/Delete)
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
DROP TRIGGER IF EXISTS trg_before_delete_booking;

DROP PROCEDURE IF EXISTS sp_archive_booking;
DROP PROCEDURE IF EXISTS sp_update_room_status;
DROP PROCEDURE IF EXISTS sp_update_booking_status;
DROP PROCEDURE IF EXISTS sp_delete_booking;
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
-- 2.2 sp_create_reservation(customer_id, room_id, check_in, check_out) [CREATE]
-- Books a single room after checking dates, room status, and overlaps.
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
    DECLARE v_conflicts      INT DEFAULT 0;
    DECLARE v_booking_id     INT;
    DECLARE v_price          DECIMAL(10,2);
    DECLARE v_room_status    VARCHAR(20);
    DECLARE v_customer_found INT DEFAULT 0;

    -- 1. Validate dates
    IF p_check_out <= p_check_in THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Error: check_out must be after check_in.';
    END IF;

    -- 2. Validate customer exists
    SELECT COUNT(*) INTO v_customer_found
    FROM customers
    WHERE customer_id = p_customer_id;

    IF v_customer_found = 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Error: Customer not found.';
    END IF;

    -- 3. Validate room exists and is not under maintenance
    SELECT r.current_status, rt.price_per_night
    INTO v_room_status, v_price
    FROM rooms r
    INNER JOIN room_types rt ON r.type_id = rt.type_id
    WHERE r.room_id = p_room_id;

    IF v_room_status IS NULL THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Error: Room not found.';
    END IF;

    IF v_room_status = 'maintenance' THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Error: Room is currently under maintenance.';
    END IF;

    -- 4. Check if the room is already booked for overlapping dates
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

    -- 5. Insert into bookings and booking_rooms
    INSERT INTO bookings (customer_id, check_in, check_out, status)
    VALUES (p_customer_id, p_check_in, p_check_out, 'booked');

    SET v_booking_id = LAST_INSERT_ID();

    INSERT INTO booking_rooms (booking_id, room_id, booked_price_per_night)
    VALUES (v_booking_id, p_room_id, v_price);

    -- 6. Return the created booking ID
    SELECT v_booking_id AS new_booking_id, 'Reservation created successfully' AS message;
END$$

-- ----------------------------------------------------------------------------
-- 2.3 sp_update_booking_status(booking_id, new_status) [UPDATE]
-- Updates reservation status (checked-in / checked-out / cancelled) and lets
-- trg_sync_room_status synchronize physical room status automatically.
-- Example call:
--   CALL sp_update_booking_status(5, 'checked-in');
-- ----------------------------------------------------------------------------
CREATE PROCEDURE sp_update_booking_status(
    IN p_booking_id INT,
    IN p_new_status ENUM('booked', 'checked-in', 'checked-out', 'cancelled')
)
BEGIN
    DECLARE v_old_status VARCHAR(20);

    SELECT status INTO v_old_status
    FROM bookings
    WHERE booking_id = p_booking_id;

    IF v_old_status IS NULL THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Error: Booking not found.';
    END IF;

    IF v_old_status IN ('cancelled', 'checked-out') AND p_new_status <> v_old_status THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Error: Cannot modify a completed or cancelled booking.';
    END IF;

    UPDATE bookings
    SET status = p_new_status
    WHERE booking_id = p_booking_id;

    SELECT
        b.booking_id,
        v_old_status AS previous_status,
        b.status AS updated_status,
        r.room_number,
        r.current_status AS synced_room_status
    FROM bookings b
    LEFT JOIN booking_rooms br ON b.booking_id = br.booking_id
    LEFT JOIN rooms r ON br.room_id = r.room_id
    WHERE b.booking_id = p_booking_id;
END$$

-- ----------------------------------------------------------------------------
-- 2.4 sp_delete_booking(booking_id) [DELETE]
-- Deletes a reservation by ID (blocked for active 'checked-in' stays by
-- trg_before_delete_booking; cascades booking_rooms automatically).
-- Example call:
--   CALL sp_delete_booking(14);
-- ----------------------------------------------------------------------------
CREATE PROCEDURE sp_delete_booking(
    IN p_booking_id INT
)
BEGIN
    DECLARE v_found INT DEFAULT 0;

    SELECT COUNT(*) INTO v_found
    FROM bookings
    WHERE booking_id = p_booking_id;

    IF v_found = 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Error: Booking not found.';
    END IF;

    DELETE FROM bookings
    WHERE booking_id = p_booking_id;

    SELECT p_booking_id AS deleted_booking_id, 'Booking deleted successfully' AS message;
END$$

-- ============================================================================
-- 3. TRIGGERS (Insert, Update, Delete — Plain SQL, Easy to Explain)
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

-- ----------------------------------------------------------------------------
-- 3.3 trg_before_delete_booking (BEFORE DELETE on bookings)
-- Blocks deletion of active 'checked-in' bookings and releases any 'reserved'
-- rooms back to 'available' when a 'booked' reservation is deleted.
-- ----------------------------------------------------------------------------
CREATE TRIGGER trg_before_delete_booking
BEFORE DELETE ON bookings
FOR EACH ROW
BEGIN
    IF OLD.status = 'checked-in' THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Delete blocked: cannot delete an active checked-in booking.';
    END IF;

    IF OLD.status = 'booked' THEN
        UPDATE rooms r
        INNER JOIN booking_rooms br ON r.room_id = br.room_id
        SET r.current_status = 'available'
        WHERE br.booking_id = OLD.booking_id
          AND r.current_status = 'reserved';
    END IF;
END$$

DELIMITER ;
