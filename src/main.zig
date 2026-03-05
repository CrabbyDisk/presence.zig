const std = @import("std");
const Io = std.Io;
const Allocator = std.mem.Allocator;

const rich_presence = @import("presence");
const Connection = rich_presence.Connection;

const ActivityType = enum(u8) {
    /// Activity type "Playing X"
    Playing = 0,
    /// Activity type "Listening to X"
    Listening = 2,
    /// Activity type "Watching X"
    Watching = 3,
    /// Activity type "Competing in X"
    Competing = 5,
};

fn generateUUID(io: Io) u128 {
    var uuid: u128 = undefined;
    io.random(std.mem.asBytes(&uuid));

    uuid &= 0xffffffffffffff3fff0fffffffffffff;
    uuid |= 0x00000000000000800040000000000000;
    return uuid;
}

fn formatUUID(uuid: u128) [36]u8 {
    const bytes: *align(16) const [16]u8 = std.mem.asBytes(&uuid);
    var out: [36]u8 = undefined;
    out[0..8].* = std.fmt.bytesToHex(bytes[0..4], .lower);
    out[8] = '-';
    out[9..13].* = std.fmt.bytesToHex(bytes[4..6], .lower);
    out[13] = '-';
    out[14..18].* = std.fmt.bytesToHex(bytes[6..8], .lower);
    out[18] = '-';
    out[19..23].* = std.fmt.bytesToHex(bytes[8..10], .lower);
    out[23] = '-';
    out[24..36].* = std.fmt.bytesToHex(bytes[10..16], .lower);

    return out;
}

fn unpack(header: [8]u8) Connection.Header {
    return @bitCast(header);
}

pub fn main(init: std.process.Init) !void {

    // This is appropriate for anything that lives as long as the process.
    const arena: std.mem.Allocator = init.arena.allocator();

    // Accessing command line arguments:
    const args = try init.minimal.args.toSlice(arena);
    for (args) |arg| {
        std.log.info("arg: {s}", .{arg});
    }

    const io = init.io;

    var conn = try Connection.open(io, 844998483836272663, arena);
    try rich_presence.readResponse(conn.stream, io, arena);

    const activity_payload = .{
        .cmd = "SET_ACTIVITY",
        .args = .{
            .pid = std.os.linux.getpid(),
            .activity = .{ .name = "another" },
        },
        .nonce = &formatUUID(generateUUID(io)),
    };
    const clock = std.Io.Clock.real;

    try conn.write(.Frame, activity_payload);

    try io.sleep(.fromMilliseconds(5000), clock);

    const activity_payload2 = .{
        .cmd = "SET_ACTIVITY",
        .args = .{
            .pid = std.os.linux.getpid(),
            .activity = .{ .name = "second state" },
        },
        .nonce = &formatUUID(generateUUID(io)),
    };
    try conn.write(.Frame, activity_payload2);
    try io.sleep(.fromMilliseconds(5000), clock);
    try rich_presence.readResponse(conn.stream, io, arena);

    conn.close(io);
}
