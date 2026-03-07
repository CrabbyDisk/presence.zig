const std = @import("std");
const rich_presence = @import("root.zig");

const Allocator = std.mem.Allocator;
const Io = std.Io;

const Connection = @This();

const OpCode = enum(u32) {
    Handshake = 0,
    Frame = 1,
    Close = 2,
    Ping = 3,
    Pong = 4,
};

id: u64,
alloc: Allocator,
io: std.Io,
stream: std.Io.net.Stream,
buffer: [1024]u8,

pub fn open(io: Io, id: u64, alloc: Allocator) !Connection {
    const addr = try Io.net.UnixAddress.init("/run/user/1000/discord-ipc-0");
    const stream = try addr.connect(io);

    const buffer = undefined;

    var self = Connection{ .id = id, .alloc = alloc, .io = io, .stream = stream, .buffer = buffer };

    const string = try std.fmt.allocPrint(alloc, "{}", .{id});

    const handshake_payload = .{ .v = 1, .client_id = string };
    try self.write(.Handshake, handshake_payload);

    return self;
}

pub fn close(self: *Connection, io: Io) void {
    // const close_payload = .{};
    // self.write(.Frame, close_payload) catch unreachable;

    // rich_presence.readResponse(self.stream, io, self.alloc) catch unreachable;

    self.stream.close(io);
}

pub fn write(self: *Connection, opcode: OpCode, payload: anytype) !void {
    var writer = self.stream.writer(self.io, &self.buffer);

    var stringified: Io.Writer.Allocating = .init(self.alloc);
    defer stringified.deinit();

    try std.json.fmt(payload, .{}).format(&stringified.writer);

    _ = try writer.interface.write(&pack(.{ .len = @truncate(stringified.written().len), .code = opcode }));
    _ = try writer.interface.write(stringified.written());
    try writer.interface.flush();
}

pub fn set_activity(self: *Connection, activity: anytype) !void {
    const activity_payload = .{
        .cmd = "SET_ACTIVITY",
        .args = .{
            .pid = std.os.linux.getpid(),
            .activity = activity,
        },
        .nonce = &rich_presence.formatUUID(rich_presence.generateUUID(self.io)),
    };
    try self.write(.Frame, activity_payload);
}

pub const Header = extern struct {
    code: OpCode,
    len: u32,
};

fn pack(header: Header) [8]u8 {
    return @bitCast(header);
}

fn unpack(header: [8]u8) Header {
    return @bitCast(header);
}
