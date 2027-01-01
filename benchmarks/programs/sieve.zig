const std = @import("std");
pub fn main() !void {
    const a = std.heap.page_allocator;
    const n: usize = 20000000;
    var v: std.ArrayList(i64) = .empty;
    var k: usize = 0;
    while (k < n) : (k += 1) try v.append(a, 0);
    var count: i64 = 0;
    var i: usize = 2;
    while (i < n) : (i += 1) {
        if (v.items[i] == 0) {
            count += 1;
            var j = i * i;
            while (j < n) : (j += i) v.items[j] = 1;
        }
    }
    std.debug.print("{}\n", .{count});
}
