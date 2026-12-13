-- ============================================================================
-- Hotel Reservation Management System (DBMS ABL Assignment)
-- Simplified Presentation Reports: 3 Core Occupancy Reports (MySQL 8.x)
-- ============================================================================
-- Target Engine   : MySQL 8.x (ONLY_FULL_GROUP_BY compliant, uses CTEs)
-- Target Database : hotel_reservation_system (5-table core schema)
-- ============================================================================

USE hotel_reservation_system;

-- ----------------------------------------------------------------------------
-- Report 1: Current Room Inventory & Live Status Breakdown by Room Type
-- Purpose : Instant snapshot of room readiness and live occupancy percentage
--           per room category.
-- ----------------------------------------------------------------------------
SELECT
    rt.type_id,
    rt.type_name AS room_type,
    rt.price_per_night,
    COUNT(r.room_id) AS total_rooms,
    SUM(CASE WHEN r.current_status = 'available'   THEN 1 ELSE 0 END) AS available_rooms,
    SUM(CASE WHEN r.current_status = 'occupied'    THEN 1 ELSE 0 END) AS occupied_rooms,
    SUM(CASE WHEN r.current_status = 'reserved'    THEN 1 ELSE 0 END) AS reserved_rooms,
    SUM(CASE WHEN r.current_status = 'maintenance' THEN 1 ELSE 0 END) AS maintenance_rooms,
    ROUND(
        100.0 * SUM(CASE WHEN r.current_status = 'occupied' THEN 1 ELSE 0 END)
        / NULLIF(COUNT(r.room_id), 0),
        2
    ) AS live_occupancy_pct
FROM room_types rt
LEFT JOIN rooms r ON rt.type_id = r.type_id
GROUP BY rt.type_id, rt.type_name, rt.price_per_night
ORDER BY rt.price_per_night ASC;

-- ----------------------------------------------------------------------------
-- Report 2: Monthly Bookings & Room-Nights Summary by Room Type
-- Purpose : Summarizes total bookings, total room-nights, and revenue per
--           check-in month and room category (excluding cancelled bookings).
-- ----------------------------------------------------------------------------
SELECT
    DATE_FORMAT(b.check_in, '%Y-%m') AS stay_month,
    rt.type_name AS room_type,
    COUNT(DISTINCT b.booking_id) AS total_bookings,
    SUM(DATEDIFF(b.check_out, b.check_in)) AS total_room_nights,
    SUM(DATEDIFF(b.check_out, b.check_in) * br.booked_price_per_night) AS total_revenue
FROM bookings b
INNER JOIN booking_rooms br ON b.booking_id = br.booking_id
INNER JOIN rooms r ON br.room_id = r.room_id
INNER JOIN room_types rt ON r.type_id = rt.type_id
WHERE b.status <> 'cancelled'
GROUP BY DATE_FORMAT(b.check_in, '%Y-%m'), rt.type_name
ORDER BY stay_month ASC, rt.type_name ASC;

-- ----------------------------------------------------------------------------
-- Report 3: Reserved Rooms Pending Check-In
-- Purpose : Lists confirmed reservations ('booked') with their assigned rooms
--           so reception can prepare arrivals and room readiness.
-- ----------------------------------------------------------------------------
SELECT
    b.booking_id,
    c.full_name AS customer_name,
    c.contact_number,
    r.room_number,
    rt.type_name AS room_type,
    b.check_in,
    b.check_out,
    DATEDIFF(b.check_out, b.check_in) AS nights
FROM bookings b
INNER JOIN customers c ON b.customer_id = c.customer_id
INNER JOIN booking_rooms br ON b.booking_id = br.booking_id
INNER JOIN rooms r ON br.room_id = r.room_id
INNER JOIN room_types rt ON r.type_id = rt.type_id
WHERE b.status = 'booked'
ORDER BY b.check_in ASC, r.room_number ASC;
