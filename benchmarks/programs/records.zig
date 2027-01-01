const std = @import("std");
const P = struct { x: i64, y: i64 };
pub fn main() !void {
    const a = std.heap.page_allocator;
    var total: i64 = 0;
    var round: i64 = 0;
    while (round < 100) : (round += 1) {
        var v: std.ArrayList(P) = .empty;
        defer v.deinit(a);
        var i: i64 = 0;
        while (i < 100000) : (i += 1) try v.append(a, .{ .x = i, .y = round });
        for (v.items) |p| total += p.x + p.y;
    }
    std.debug.print("{}\n", .{total});
}
