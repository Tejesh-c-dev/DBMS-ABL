// ============================================================================
// Hotel Reservation Management System (DBMS ABL Assignment - CO3 NoSQL)
// MongoDB CRUD Operations & Analytical Queries (Q1-Q10 + Bonus)
// ============================================================================
// Target Engine   : MongoDB 6.x / 7.x / 8.x (mongosh)
// Target Database : hotel_reservation_nosql (seeded by 01_nosql_seed.js)
// ============================================================================

const hmsDb = db.getSiblingDB("hotel_reservation_nosql");

function section(title) {
    print("\n=== " + title + " ===");
}

// ============================================================================
// PART A: RETRIEVE (Q1-Q10 + BONUS AVAILABILITY QUERY)
// ============================================================================

section("Q1: Available 'Double Deluxe' rooms sorted by room_number");
printjson(
    hmsDb.rooms.find(
        { "room_type.type_name": "Double Deluxe", current_status: "available" },
        { _id: 0, room_id: 1, room_number: 1, "room_type.type_name": 1, "room_type.price_per_night": 1, capacity: 1, floor: 1, current_status: 1 }
    ).sort({ room_number: 1 }).toArray()
);

section("Q2: Calculate room bill for each reservation (historical booked_price_per_night)");
printjson(
    hmsDb.bookings.aggregate([
        {
            $lookup: {
                from: "customers",
                localField: "customer_id",
                foreignField: "customer_id",
                as: "customer"
            }
        },
        { $unwind: "$customer" },
        {
            $addFields: {
                nights_stayed: {
                    $dateDiff: {
                        startDate: { $dateTrunc: { date: "$check_in", unit: "day" } },
                        endDate: { $dateTrunc: { date: "$check_out", unit: "day" } },
                        unit: "day"
                    }
                }
            }
        },
        {
            $project: {
                _id: 0,
                booking_id: 1,
                customer_name: "$customer.full_name",
                status: 1,
                nights_stayed: 1,
                assigned_rooms: { $size: "$rooms" },
                total_room_bill: {
                    $multiply: ["$nights_stayed", { $sum: "$rooms.booked_price_per_night" }]
                }
            }
        },
        { $sort: { booking_id: 1 } }
    ]).toArray()
);

section("Q3: Number of distinct reservations per room type");
printjson(
    hmsDb.bookings.aggregate([
        { $unwind: "$rooms" },
        {
            $group: {
                _id: "$rooms.type_name",
                distinct_bookings: { $addToSet: "$booking_id" }
            }
        },
        {
            $project: {
                _id: 0,
                room_type: "$_id",
                total_reservations: { $size: "$distinct_bookings" }
            }
        },
        { $sort: { total_reservations: -1, room_type: 1 } }
    ]).toArray()
);

section("Q4: Customers with more than one reservation");
printjson(
    hmsDb.bookings.aggregate([
        { $group: { _id: "$customer_id", total_reservations: { $sum: 1 } } },
        { $match: { total_reservations: { $gt: 1 } } },
        {
            $lookup: {
                from: "customers",
                localField: "_id",
                foreignField: "customer_id",
                as: "customer"
            }
        },
        { $unwind: "$customer" },
        {
            $project: {
                _id: 0,
                customer_id: "$_id",
                full_name: "$customer.full_name",
                email: "$customer.email",
                total_reservations: 1
            }
        },
        { $sort: { total_reservations: -1, customer_id: 1 } }
    ]).toArray()
);

section("Q5: Reservation details combining customer, room, and room type");
printjson(
    hmsDb.bookings.aggregate([
        { $unwind: "$rooms" },
        {
            $lookup: {
                from: "customers",
                localField: "customer_id",
                foreignField: "customer_id",
                as: "customer"
            }
        },
        { $unwind: "$customer" },
        {
            $project: {
                _id: 0,
                booking_id: 1,
                customer_name: "$customer.full_name",
                room_number: "$rooms.room_number",
                type_name: "$rooms.type_name",
                booked_price_per_night: "$rooms.booked_price_per_night",
                status: 1
            }
        },
        { $sort: { booking_id: 1, room_number: 1 } }
    ]).toArray()
);

section("Q6: Rooms that have never been booked");
printjson(
    hmsDb.rooms.aggregate([
        {
            $lookup: {
                from: "bookings",
                localField: "room_id",
                foreignField: "rooms.room_id",
                as: "matched_bookings"
            }
        },
        { $match: { matched_bookings: { $size: 0 } } },
        {
            $project: {
                _id: 0,
                room_id: 1,
                room_number: 1,
                type_name: "$room_type.type_name",
                current_status: 1
            }
        },
        { $sort: { room_number: 1 } }
    ]).toArray()
);

section("Q7: Customer(s) with the highest total bill");
printjson(
    hmsDb.bookings.aggregate([
        { $match: { status: { $ne: "cancelled" } } },
        {
            $addFields: {
                nights: {
                    $dateDiff: {
                        startDate: { $dateTrunc: { date: "$check_in", unit: "day" } },
                        endDate: { $dateTrunc: { date: "$check_out", unit: "day" } },
                        unit: "day"
                    }
                }
            }
        },
        {
            $addFields: {
                booking_bill: {
                    $multiply: ["$nights", { $sum: "$rooms.booked_price_per_night" }]
                }
            }
        },
        {
            $group: {
                _id: "$customer_id",
                total_bill: { $sum: "$booking_bill" }
            }
        },
        {
            $group: {
                _id: null,
                max_bill: { $max: "$total_bill" },
                customers: { $push: { customer_id: "$_id", total_bill: "$total_bill" } }
            }
        },
        { $unwind: "$customers" },
        { $match: { $expr: { $eq: ["$customers.total_bill", "$max_bill"] } } },
        {
            $lookup: {
                from: "customers",
                localField: "customers.customer_id",
                foreignField: "customer_id",
                as: "cust"
            }
        },
        { $unwind: "$cust" },
        {
            $project: {
                _id: 0,
                customer_id: "$customers.customer_id",
                full_name: "$cust.full_name",
                total_bill: "$customers.total_bill"
            }
        },
        { $sort: { customer_id: 1 } }
    ]).toArray()
);

section("Q8: Reservations placed in the current month");
const now = new Date();
printjson(
    hmsDb.bookings.find(
        {
            $expr: {
                $and: [
                    { $eq: [{ $year: "$booking_date" }, now.getUTCFullYear()] },
                    { $eq: [{ $month: "$booking_date" }, now.getUTCMonth() + 1] }
                ]
            }
        },
        { _id: 0, booking_id: 1, customer_id: 1, booking_date: 1, status: 1 }
    ).sort({ booking_id: 1 }).toArray()
);

section("Q9: Rooms whose catalog price is above average room price");
printjson(
    hmsDb.rooms.aggregate([
        {
            $setWindowFields: {
                output: { avg_price: { $avg: "$room_type.price_per_night" } }
            }
        },
        { $match: { $expr: { $gt: ["$room_type.price_per_night", "$avg_price"] } } },
        {
            $project: {
                _id: 0,
                room_number: 1,
                type_name: "$room_type.type_name",
                price_per_night: "$room_type.price_per_night",
                avg_price: { $round: ["$avg_price", 2] }
            }
        },
        { $sort: { price_per_night: -1, room_number: 1 } }
    ]).toArray()
);

section("Q10: Customer Billing Summary");
printjson(
    hmsDb.customers.aggregate([
        {
            $lookup: {
                from: "bookings",
                localField: "customer_id",
                foreignField: "customer_id",
                as: "cust_bookings"
            }
        },
        {
            $project: {
                _id: 0,
                customer_id: 1,
                customer_name: "$full_name",
                total_reservations: { $size: "$cust_bookings" },
                total_bill: {
                    $sum: {
                        $map: {
                            input: {
                                $filter: {
                                    input: "$cust_bookings",
                                    as: "b",
                                    cond: { $ne: ["$$b.status", "cancelled"] }
                                }
                            },
                            as: "b",
                            in: {
                                $multiply: [
                                    {
                                        $dateDiff: {
                                            startDate: { $dateTrunc: { date: "$$b.check_in", unit: "day" } },
                                            endDate: { $dateTrunc: { date: "$$b.check_out", unit: "day" } },
                                            unit: "day"
                                        }
                                    },
                                    { $sum: "$$b.rooms.booked_price_per_night" }
                                ]
                            }
                        }
                    }
                }
            }
        },
        { $sort: { total_bill: -1, customer_id: 1 } }
    ]).toArray()
);

section("BONUS: Available rooms for window 2028-02-15 14:00 to 2028-02-18 11:00");
const reqIn = ISODate("2028-02-15T14:00:00Z");
const reqOut = ISODate("2028-02-18T11:00:00Z");
printjson(
    hmsDb.rooms.aggregate([
        { $match: { current_status: { $ne: "maintenance" } } },
        {
            $lookup: {
                from: "bookings",
                let: { rid: "$room_id" },
                pipeline: [
                    {
                        $match: {
                            $expr: {
                                $and: [
                                    { $in: ["$$rid", "$rooms.room_id"] },
                                    { $ne: ["$status", "cancelled"] },
                                    { $lt: ["$check_in", reqOut] },
                                    { $gt: ["$check_out", reqIn] }
                                ]
                            }
                        }
                    }
                ],
                as: "overlapping"
            }
        },
        { $match: { overlapping: { $size: 0 } } },
        {
            $project: {
                _id: 0,
                room_id: 1,
                room_number: 1,
                type_name: "$room_type.type_name",
                price_per_night: "$room_type.price_per_night"
            }
        },
        { $sort: { room_number: 1 } }
    ]).toArray()
);

// ============================================================================
// PART B: CREATE, UPDATE, DELETE (CRUD DEMONSTRATION)
// ============================================================================

section("CRUD - CREATE: Insert customer 9 and multi-room booking 14");
const insCust = hmsDb.customers.insertOne({
    customer_id: NumberInt(9),
    full_name: "Nikhil Verma",
    contact_number: "9855667788",
    email: "nikhil.verma@example.com",
    id_proof: { type: "Passport", number: "M9988776" },
    registration_date: new Date()
});
const insBooking = hmsDb.bookings.insertOne({
    booking_id: NumberInt(14),
    customer_id: NumberInt(9),
    check_in: ISODate("2028-05-10T14:00:00Z"),
    check_out: ISODate("2028-05-12T11:00:00Z"),
    booking_date: new Date(),
    status: "booked",
    rooms: [
        { room_id: NumberInt(3),  room_number: "103", type_name: "Single Standard",    booked_price_per_night: 2500 },
        { room_id: NumberInt(12), room_number: "402", type_name: "Presidential Suite", booked_price_per_night: 11500 }
    ]
});
printjson({ insertedCustomer: insCust.acknowledged, insertedBooking: insBooking.acknowledged });

section("CRUD - UPDATE: Check-in booking 14 and mark room 103 occupied");
const updBooking = hmsDb.bookings.updateOne(
    { booking_id: 14 },
    { $set: { status: "checked-in" } }
);
const updRoom = hmsDb.rooms.updateOne(
    { room_number: "103" },
    { $set: { current_status: "occupied" } }
);
printjson({
    modifiedBooking: updBooking.modifiedCount,
    modifiedRoom: updRoom.modifiedCount,
    updatedBookingDoc: hmsDb.bookings.findOne({ booking_id: 14 }, { _id: 0, booking_id: 1, status: 1, rooms: 1 })
});

section("CRUD - DELETE: Remove test booking 14 and customer 9, revert room 103");
const delBooking = hmsDb.bookings.deleteOne({ booking_id: 14 });
const delCustomer = hmsDb.customers.deleteOne({ customer_id: 9 });
const revRoom = hmsDb.rooms.updateOne({ room_number: "103" }, { $set: { current_status: "available" } });
printjson({
    deletedBookings: delBooking.deletedCount,
    deletedCustomers: delCustomer.deletedCount,
    revertedRoom: revRoom.modifiedCount,
    finalCounts: {
        rooms: hmsDb.rooms.countDocuments(),
        customers: hmsDb.customers.countDocuments(),
        bookings: hmsDb.bookings.countDocuments()
    }
});
