// ============================================================================
// Hotel Reservation Management System (DBMS ABL Assignment - CO3 NoSQL)
// MongoDB Seed & Schema Validation Script (Simplified 5-Table Parity)
// ============================================================================
// Target Engine   : MongoDB 6.x / 7.x / 8.x (mongosh)
// Target Database : hotel_reservation_nosql
// Parity          : Mirrors final_project/03_data.sql (12 rooms, 8 customers,
//                   13 bookings) using 3 document collections.
// ============================================================================

const dbName = "hotel_reservation_nosql";
const hmsDb = db.getSiblingDB(dbName);

// Clean reset for idempotent re-runs
hmsDb.rooms.drop();
hmsDb.customers.drop();
hmsDb.bookings.drop();

// Helper to anchor relative dates to the 1st of the current month (matches 03_data.sql)
const now = new Date();
const monthStartUTC = new Date(Date.UTC(now.getUTCFullYear(), now.getUTCMonth(), 1, 0, 0, 0));
function addDate(months, days, hours = 0) {
    const d = new Date(monthStartUTC.getTime());
    d.setUTCMonth(d.getUTCMonth() + months);
    d.setUTCDate(d.getUTCDate() + days);
    d.setUTCHours(hours, 0, 0, 0);
    return d;
}

// ============================================================================
// 1. CREATE COLLECTIONS WITH $jsonSchema VALIDATION
// ============================================================================

hmsDb.createCollection("rooms", {
    validator: {
        $jsonSchema: {
            bsonType: "object",
            required: ["room_id", "room_number", "room_type", "capacity", "floor", "current_status"],
            properties: {
                room_id: { bsonType: "int", minimum: 1 },
                room_number: { bsonType: "string" },
                room_type: {
                    bsonType: "object",
                    required: ["type_id", "type_name", "price_per_night", "price_category"],
                    properties: {
                        type_id: { bsonType: "int", minimum: 1 },
                        type_name: { bsonType: "string" },
                        price_per_night: { bsonType: ["double", "int", "decimal"], minimum: 0, exclusiveMinimum: true },
                        price_category: { enum: ["standard", "deluxe", "premium", "suite"] }
                    }
                },
                capacity: { bsonType: "int", minimum: 1 },
                floor: { bsonType: "int", minimum: 0 },
                current_status: { enum: ["available", "occupied", "maintenance", "reserved"] }
            }
        }
    }
});

hmsDb.createCollection("customers", {
    validator: {
        $jsonSchema: {
            bsonType: "object",
            required: ["customer_id", "full_name", "contact_number", "email", "id_proof"],
            properties: {
                customer_id: { bsonType: "int", minimum: 1 },
                full_name: { bsonType: "string" },
                contact_number: { bsonType: "string" },
                email: { bsonType: "string" },
                id_proof: {
                    bsonType: "object",
                    required: ["type", "number"],
                    properties: {
                        type: { enum: ["Aadhar", "Passport", "Driving License", "PAN", "Other"] },
                        number: { bsonType: "string" }
                    }
                }
            }
        }
    }
});

hmsDb.createCollection("bookings", {
    validator: {
        $jsonSchema: {
            bsonType: "object",
            required: ["booking_id", "customer_id", "check_in", "check_out", "booking_date", "status", "rooms"],
            properties: {
                booking_id: { bsonType: "int", minimum: 1 },
                customer_id: { bsonType: "int", minimum: 1 },
                check_in: { bsonType: "date" },
                check_out: { bsonType: "date" },
                booking_date: { bsonType: "date" },
                status: { enum: ["booked", "checked-in", "checked-out", "cancelled"] },
                rooms: {
                    bsonType: "array",
                    minItems: 1,
                    items: {
                        bsonType: "object",
                        required: ["room_id", "room_number", "type_name", "booked_price_per_night"],
                        properties: {
                            room_id: { bsonType: "int", minimum: 1 },
                            room_number: { bsonType: "string" },
                            type_name: { bsonType: "string" },
                            booked_price_per_night: { bsonType: ["double", "int", "decimal"], minimum: 0, exclusiveMinimum: true }
                        }
                    }
                }
            }
        }
    }
});

// Indexes
hmsDb.rooms.createIndex({ room_id: 1 }, { unique: true });
hmsDb.rooms.createIndex({ room_number: 1 }, { unique: true });
hmsDb.rooms.createIndex({ "room_type.type_name": 1, current_status: 1 });

hmsDb.customers.createIndex({ customer_id: 1 }, { unique: true });
hmsDb.customers.createIndex({ email: 1 }, { unique: true });
hmsDb.customers.createIndex({ "id_proof.type": 1, "id_proof.number": 1 }, { unique: true });

hmsDb.bookings.createIndex({ booking_id: 1 }, { unique: true });
hmsDb.bookings.createIndex({ customer_id: 1 });
hmsDb.bookings.createIndex({ "rooms.room_id": 1, check_in: 1, check_out: 1 });

// ============================================================================
// 2. SEED DATA (12 ROOMS, 8 CUSTOMERS, 13 BOOKINGS)
// ============================================================================

const roomTypes = {
    1: { type_id: NumberInt(1), type_name: "Single Standard",    price_per_night: 2500,  price_category: "standard" },
    2: { type_id: NumberInt(2), type_name: "Double Deluxe",      price_per_night: 4200,  price_category: "deluxe" },
    3: { type_id: NumberInt(3), type_name: "Executive Premium",  price_per_night: 6800,  price_category: "premium" },
    4: { type_id: NumberInt(4), type_name: "Presidential Suite", price_per_night: 11500, price_category: "suite" }
};

function makeRoom(id, num, typeId, cap, floor, status) {
    const rt = roomTypes[typeId];
    return {
        room_id: NumberInt(id),
        room_number: num,
        room_type: {
            type_id: rt.type_id,
            type_name: rt.type_name,
            price_per_night: rt.price_per_night,
            price_category: rt.price_category
        },
        capacity: NumberInt(cap),
        floor: NumberInt(floor),
        current_status: status
    };
}

hmsDb.rooms.insertMany([
    makeRoom(1,  "101", 1, 1, 1, "available"),
    makeRoom(2,  "102", 1, 1, 1, "occupied"),
    makeRoom(3,  "103", 1, 1, 1, "available"),
    makeRoom(4,  "201", 2, 2, 2, "available"),
    makeRoom(5,  "202", 2, 2, 2, "reserved"),
    makeRoom(6,  "203", 2, 2, 2, "maintenance"),
    makeRoom(7,  "204", 2, 2, 2, "available"),
    makeRoom(8,  "301", 3, 3, 3, "occupied"),
    makeRoom(9,  "302", 3, 3, 3, "available"),
    makeRoom(10, "303", 3, 3, 3, "maintenance"),
    makeRoom(11, "401", 4, 4, 4, "reserved"),
    makeRoom(12, "402", 4, 4, 4, "available")
]);

hmsDb.customers.insertMany([
    { customer_id: NumberInt(1), full_name: "Aarav Mehta",     contact_number: "9820112233", email: "aarav.mehta@example.com",     id_proof: { type: "Aadhar",          number: "4123-5678-9012" }, registration_date: addDate(-3, 0) },
    { customer_id: NumberInt(2), full_name: "Priya Nair",      contact_number: "9845098765", email: "priya.nair@example.com",      id_proof: { type: "Passport",        number: "P8912345" },       registration_date: addDate(-2, 0) },
    { customer_id: NumberInt(3), full_name: "Rohan Kulkarni",  contact_number: "9765432109", email: "rohan.kulkarni@example.com",  id_proof: { type: "Driving License", number: "MH12-20210045" },  registration_date: addDate(-4, 0) },
    { customer_id: NumberInt(4), full_name: "Sneha Iyer",      contact_number: "9900112244", email: "sneha.iyer@example.com",      id_proof: { type: "PAN",             number: "ABCDE4321K" },     registration_date: addDate(-1, 0) },
    { customer_id: NumberInt(5), full_name: "Vikram Joshi",    contact_number: "9811223344", email: "vikram.joshi@example.com",    id_proof: { type: "Aadhar",          number: "5234-6789-0123" }, registration_date: addDate(-2, 0) },
    { customer_id: NumberInt(6), full_name: "Ananya Deshmukh", contact_number: "9822334455", email: "ananya.deshmukh@example.com", id_proof: { type: "Passport",        number: "Z7654321" },       registration_date: addDate(0, 1) },
    { customer_id: NumberInt(7), full_name: "Kabir Sharma",    contact_number: "9833445566", email: "kabir.sharma@example.com",    id_proof: { type: "Driving License", number: "DL04-20229988" },  registration_date: addDate(0, 2) },
    { customer_id: NumberInt(8), full_name: "Meera Krishnan",  contact_number: "9844556677", email: "meera.krishnan@example.com",  id_proof: { type: "PAN",             number: "FGHIJ9876L" },     registration_date: addDate(-6, 0) }
]);

hmsDb.bookings.insertMany([
    {
        booking_id: NumberInt(1), customer_id: NumberInt(1),
        check_in: addDate(-2, 5, 14), check_out: addDate(-2, 8, 11), booking_date: addDate(-2, 1, 10),
        status: "checked-out",
        rooms: [
            { room_id: NumberInt(1), room_number: "101", type_name: "Single Standard", booked_price_per_night: 2200 },
            { room_id: NumberInt(4), room_number: "201", type_name: "Double Deluxe",   booked_price_per_night: 4000 }
        ]
    },
    {
        booking_id: NumberInt(2), customer_id: NumberInt(1),
        check_in: addDate(0, 3, 14), check_out: addDate(0, 7, 11), booking_date: addDate(0, 1, 9),
        status: "checked-in",
        rooms: [{ room_id: NumberInt(8), room_number: "301", type_name: "Executive Premium", booked_price_per_night: 6800 }]
    },
    {
        booking_id: NumberInt(3), customer_id: NumberInt(1),
        check_in: ISODate("2028-02-14T14:00:00Z"), check_out: ISODate("2028-02-17T11:00:00Z"), booking_date: addDate(0, 2, 11),
        status: "booked",
        rooms: [{ room_id: NumberInt(5), room_number: "202", type_name: "Double Deluxe", booked_price_per_night: 4200 }]
    },
    {
        booking_id: NumberInt(4), customer_id: NumberInt(2),
        check_in: addDate(-1, 10, 14), check_out: addDate(-1, 13, 11), booking_date: addDate(-1, 2, 15),
        status: "checked-out",
        rooms: [
            { room_id: NumberInt(1), room_number: "101", type_name: "Single Standard", booked_price_per_night: 2500 },
            { room_id: NumberInt(2), room_number: "102", type_name: "Single Standard", booked_price_per_night: 2500 }
        ]
    },
    {
        booking_id: NumberInt(5), customer_id: NumberInt(2),
        check_in: addDate(0, 10, 14), check_out: addDate(0, 13, 11), booking_date: addDate(0, 2, 16),
        status: "booked",
        rooms: [{ room_id: NumberInt(11), room_number: "401", type_name: "Presidential Suite", booked_price_per_night: 13500 }]
    },
    {
        booking_id: NumberInt(6), customer_id: NumberInt(2),
        check_in: ISODate("2028-02-15T14:00:00Z"), check_out: ISODate("2028-02-18T11:00:00Z"), booking_date: addDate(-1, 18, 12),
        status: "cancelled",
        rooms: [{ room_id: NumberInt(9), room_number: "302", type_name: "Executive Premium", booked_price_per_night: 6800 }]
    },
    {
        booking_id: NumberInt(7), customer_id: NumberInt(3),
        check_in: addDate(-3, 12, 14), check_out: addDate(-3, 14, 11), booking_date: addDate(-3, 5, 10),
        status: "checked-out",
        rooms: [
            { room_id: NumberInt(4), room_number: "201", type_name: "Double Deluxe",     booked_price_per_night: 4200 },
            { room_id: NumberInt(6), room_number: "203", type_name: "Double Deluxe",     booked_price_per_night: 4200 },
            { room_id: NumberInt(8), room_number: "301", type_name: "Executive Premium", booked_price_per_night: 6800 }
        ]
    },
    {
        booking_id: NumberInt(8), customer_id: NumberInt(3),
        check_in: addDate(0, 2, 14), check_out: addDate(0, 4, 11), booking_date: addDate(0, 1, 14),
        status: "checked-out",
        rooms: [{ room_id: NumberInt(7), room_number: "204", type_name: "Double Deluxe", booked_price_per_night: 4200 }]
    },
    {
        booking_id: NumberInt(9), customer_id: NumberInt(4),
        check_in: addDate(0, 4, 14), check_out: addDate(0, 6, 11), booking_date: addDate(0, 3, 10),
        status: "checked-in",
        rooms: [{ room_id: NumberInt(2), room_number: "102", type_name: "Single Standard", booked_price_per_night: 2500 }]
    },
    {
        booking_id: NumberInt(10), customer_id: NumberInt(4),
        check_in: ISODate("2028-02-10T14:00:00Z"), check_out: ISODate("2028-02-15T11:00:00Z"), booking_date: addDate(-1, 20, 9),
        status: "booked",
        rooms: [{ room_id: NumberInt(4), room_number: "201", type_name: "Double Deluxe", booked_price_per_night: 4200 }]
    },
    {
        booking_id: NumberInt(11), customer_id: NumberInt(5),
        check_in: addDate(-1, 15, 14), check_out: addDate(-1, 18, 11), booking_date: addDate(-1, 5, 12),
        status: "cancelled",
        rooms: [{ room_id: NumberInt(5), room_number: "202", type_name: "Double Deluxe", booked_price_per_night: 4200 }]
    },
    {
        booking_id: NumberInt(12), customer_id: NumberInt(6),
        check_in: ISODate("2028-02-18T14:00:00Z"), check_out: ISODate("2028-02-21T11:00:00Z"), booking_date: addDate(0, 4, 11),
        status: "booked",
        rooms: [{ room_id: NumberInt(7), room_number: "204", type_name: "Double Deluxe", booked_price_per_night: 4200 }]
    },
    {
        booking_id: NumberInt(13), customer_id: NumberInt(7),
        check_in: ISODate("2028-02-16T14:00:00Z"), check_out: ISODate("2028-02-19T11:00:00Z"), booking_date: addDate(0, 5, 15),
        status: "booked",
        rooms: [
            { room_id: NumberInt(8),  room_number: "301", type_name: "Executive Premium",  booked_price_per_night: 6800 },
            { room_id: NumberInt(11), room_number: "401", type_name: "Presidential Suite", booked_price_per_night: 11500 }
        ]
    }
]);

print("Seeded hotel_reservation_nosql:");
printjson({
    rooms: hmsDb.rooms.countDocuments(),
    customers: hmsDb.customers.countDocuments(),
    bookings: hmsDb.bookings.countDocuments()
});
