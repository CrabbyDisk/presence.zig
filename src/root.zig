const std = @import("std");
pub const Connection = @import("Connection.zig");
const Io = std.Io;
const Allocator = std.mem.Allocator;

pub fn unpack(header: [8]u8) Connection.Header {
    return @bitCast(header);
}

pub fn readResponse(conn: Io.net.Stream, io: Io, alloc: Allocator) !void {
    var read_buffer: [1024]u8 = undefined;
    var reader = conn.reader(io, &read_buffer);
    var head_bytes: [8]u8 = undefined;
    _ = try reader.interface.readSliceAll(&head_bytes);
    const header = unpack(head_bytes);
    const out = try reader.interface.readAlloc(alloc, header.len);
    std.debug.print("{s} {}\n", .{ out, header });
}
