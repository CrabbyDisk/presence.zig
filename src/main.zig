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

    try conn.set_activity(.{ .name = "second state" });
    try rich_presence.readResponse(conn.stream, io, arena);

    const authorize_payload = .{
        .cmd = "AUTHORIZE",
        .args = .{
            .client_id = "844998483836272663",
            .scopes = [_][]const u8{ "rpc", "identify" },
        },
        .nonce = &rich_presence.formatUUID(rich_presence.generateUUID(io)),
    };
    try conn.write(.Frame, authorize_payload);
    try rich_presence.readResponse(conn.stream, io, arena);

    conn.close(io);
}
