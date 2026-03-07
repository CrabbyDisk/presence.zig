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

pub fn formatUUID(uuid: u128) [36]u8 {
    const bytes = std.mem.asBytes(&uuid);
    var out: [36]u8 = undefined;
    _ = std.fmt.bufPrint(&out, "{s}-{s}-{s}-{s}-{s}", .{
        std.fmt.bytesToHex(bytes[0..4], .lower),
        std.fmt.bytesToHex(bytes[4..6], .lower),
        std.fmt.bytesToHex(bytes[6..8], .lower),
        std.fmt.bytesToHex(bytes[8..10], .lower),
        std.fmt.bytesToHex(bytes[10..16], .lower),
    }) catch unreachable;

    return out;
}

pub fn generateUUID(io: Io) u128 {
    var uuid: u128 = undefined;
    io.random(std.mem.asBytes(&uuid));

    uuid &= 0xffffffffffffff3fff0fffffffffffff;
    uuid |= 0x00000000000000800040000000000000;
    return uuid;
}
