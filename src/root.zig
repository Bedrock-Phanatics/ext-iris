const std = @import("std");
const phpz = @import("phpz");
const abi = @import("iris");
const exception = phpz.exception;
const Array = phpz.zend.Array;

comptime {
    phpz.module(.{
        .name = "iris",
        .version = @import("info").version,
        .classes = &.{phpz.Class("Iris\\Server", Server, .{ .deinit = Server.shutdown })},
    });
}

fn check(status: c_int) !void {
    if (status < 0) return exception.throwException(phpz.ClassEntry.builtin("Exception"), std.mem.span(abi.iris_status_string(status)), status);
}

const Server = struct {
    loop: ?*abi.iris_loop = null,
    owner: std.Thread.Id = 0,

    fn get(self: *Server) !*abi.iris_loop {
        const loop = self.loop orelse return exception.throwError(null, "Iris server is closed", .{});
        if (self.owner != std.Thread.getCurrentId()) return exception.throwError(null, "Iris server used from another thread", .{});
        return loop;
    }

    pub fn __construct(endpoint: []const u8, port: i64, limit: i64, ca: ?[]const u8, cert: ?[]const u8, key: ?[]const u8, pin: ?[]const u8) !Server {
        var self: Server = .{};
        if (abi.iris_abi_version() != abi.IRIS_ABI_VERSION) return exception.throwError(null, "Unsupported Iris ABI", .{});
        if (endpoint.len == 0 or endpoint.len >= 108 or std.mem.indexOfScalar(u8, endpoint, 0) != null)
            return exception.argumentValueError(1, "must be an absolute Unix path or numeric IP", .{});
        const tcp_port = std.math.cast(u16, port) orelse return exception.argumentValueError(2, "must be between 0 and 65535", .{});
        if (limit < 1 or limit > 65536) return exception.argumentValueError(3, "must be between 1 and 65536", .{});
        var address: [108]u8 = undefined;
        @memcpy(address[0..endpoint.len], endpoint);
        address[endpoint.len] = 0;
        var tls: ?*abi.iris_tls = null;
        defer if (tls) |ctx| abi.iris_tls_release(ctx);
        if (port == 0) {
            if (endpoint[0] != '/' or ca != null or cert != null or key != null or pin != null)
                return exception.argumentValueError(1, "Unix listeners require an absolute path and no TLS options", .{});
        } else {
            if (ca == null or cert == null or key == null or pin == null or pin.?.len != 64)
                return exception.argumentValueError(4, "TCP requires a CA, certificate, key and SHA-256 peer pin", .{});
            var digest: [32]u8 = undefined;
            _ = std.fmt.hexToBytes(&digest, pin.?) catch return exception.argumentValueError(7, "must be hexadecimal", .{});
            const opts: abi.iris_tls_options = .{
                .struct_size = @sizeOf(abi.iris_tls_options),
                .role = abi.IRIS_TLS_SERVER,
                .ca_pem = ca.?.ptr,
                .ca_pem_len = ca.?.len,
                .cert_pem = cert.?.ptr,
                .cert_pem_len = cert.?.len,
                .key_pem = key.?.ptr,
                .key_pem_len = key.?.len,
                .spki_sha256 = &digest,
                .spki_count = 1,
            };
            try check(abi.iris_tls_create(&opts, &tls));
        }
        const opts: abi.iris_loop_options = .{
            .struct_size = @sizeOf(abi.iris_loop_options),
            .max_connections = @intCast(limit),
            .max_events_per_poll = 256,
            .buffer_size = (4 << 10) + 16,
            .handshakes_per_poll = 2,
        };
        const conn: abi.iris_conn_options = .{
            .struct_size = @sizeOf(abi.iris_conn_options),
            .max_message = 2 << 20,
            .send_high_watermark = 4 << 20,
            .send_low_watermark = 1 << 20,
        };
        try check(abi.iris_loop_create(&opts, &self.loop));
        errdefer self.shutdown();
        self.owner = std.Thread.getCurrentId();
        var listener: abi.iris_listener = undefined;
        try check(if (tls) |ctx| abi.iris_listen_tcp(self.loop, &address, tcp_port, ctx, 0, &conn, &listener) else abi.iris_listen_unix(self.loop, &address, null, null, &conn, &listener));
        return self;
    }

    pub fn shutdown(self: *Server) void {
        if (self.loop) |loop| abi.iris_loop_destroy(loop);
        self.loop = null;
    }

    pub fn poll(self: *Server) !void {
        try check(abi.iris_poll(try self.get(), 0));
    }

    pub fn flush(self: *Server) !void {
        abi.iris_flush(try self.get());
    }

    pub fn next(self: *Server) !?*Array {
        var event: abi.iris_event = undefined;
        const status = abi.iris_next(try self.get(), &event);
        try check(status);
        if (status == 0) return null;
        var list = Array.ListBuilder.init(3);
        list.appendAssumeCapacity(.int, switch (event.type) {
            abi.IRIS_EVENT_CLOSED => 3,
            abi.IRIS_EVENT_WRITABLE => 4,
            else => event.type,
        });
        list.appendAssumeCapacity(.int, @bitCast(event.conn));
        if (event.type == abi.IRIS_EVENT_MESSAGE) {
            const bytes: [*]const u8 = @ptrCast(event.data);
            list.appendAssumeCapacity(.string, bytes[0..event.len]);
        } else list.appendAssumeCapacity(.int, event.reason);
        return list.finish();
    }

    pub fn send(self: *Server, id: i64, payload: []const u8) !i64 {
        var seq: u64 = undefined;
        try check(abi.iris_send(try self.get(), @bitCast(id), payload.ptr, payload.len, &seq));
        return @bitCast(seq);
    }

    pub fn acknowledged(self: *Server, id: i64) !i64 {
        var delivery: abi.iris_delivery = undefined;
        try check(abi.iris_delivery_info(try self.get(), @bitCast(id), &delivery));
        return @bitCast(delivery.acknowledged);
    }

    pub fn close(self: *Server, id: i64, drain: bool) !void {
        const status = abi.iris_close(try self.get(), @bitCast(id), if (drain) abi.IRIS_CLOSE_MODE_GRACEFUL else abi.IRIS_CLOSE_MODE_ABORT);
        if (status != abi.IRIS_E_INVALID_HANDLE) try check(status);
    }

    pub fn fd(self: *Server) !i64 {
        return abi.iris_loop_fd(try self.get());
    }

    pub fn timeoutMs(self: *Server) !i64 {
        return abi.iris_loop_timeout_ms(try self.get());
    }

    pub fn wait(descriptor: i64, timeout: i64) !bool {
        const linux = std.os.linux;
        if (descriptor < 0 or descriptor > std.math.maxInt(i32)) return exception.argumentValueError(1, "invalid descriptor", .{});
        if (timeout < 0 or timeout > 1000) return exception.argumentValueError(2, "must be between 0 and 1000 ms", .{});
        var fds = [_]linux.pollfd{.{ .fd = @intCast(descriptor), .events = linux.POLL.IN, .revents = 0 }};
        const rc = linux.poll(&fds, 1, @intCast(timeout));
        return switch (linux.errno(rc)) {
            .SUCCESS => if (fds[0].revents & linux.POLL.NVAL != 0) exception.throwError(null, "Invalid Iris descriptor", .{}) else rc != 0,
            .INTR => false,
            else => exception.throwError(null, "Iris poll failed", .{}),
        };
    }
};
