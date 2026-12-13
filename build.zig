const std = @import("std");
const Phpz = @import("phpz").Phpz;

pub fn build(b: *std.Build) void {
    const target = b.standardTargetOptions(.{});
    const optimize = b.standardOptimizeOption(.{});
    if (target.result.os.tag != .linux or target.result.ptrBitWidth() != 64) @panic("Iris requires 64-bit Linux");
    const php = b.option([]const u8, "php", "PHP 8.4 executable") orelse "php";
    const headers = b.option([]const u8, "php-include-dir", "PHP 8.4 include directory") orelse "/usr/include/php";
    const prefix = b.option([]const u8, "iris-prefix", "Iris C ABI install prefix") orelse "../iris-zig/zig-out";
    const phpz = Phpz.init(b.dependency("phpz", .{}), .{
        .translator = .{ .c_source_file = b.path("extension.h"), .target = target, .optimize = optimize },
        .php_include_dir = .{ .cwd_relative = headers },
    });
    const abi = b.addTranslateC(.{
        .root_source_file = .{ .cwd_relative = b.pathJoin(&.{ prefix, "include/iris.h" }) },
        .target = target,
        .optimize = optimize,
    });
    const ext = phpz.addExtension(b, .{
        .name = "iris",
        .root_module = b.createModule(.{
            .root_source_file = b.path("src/root.zig"),
            .target = target,
            .optimize = optimize,
        }),
    });
    const info = b.addOptions();
    info.addOption([:0]const u8, "version", @import("build.zig.zon").version);
    ext.root_module.addOptions("info", info);
    ext.root_module.addImport("iris", abi.createModule());
    ext.root_module.addObjectFile(.{ .cwd_relative = b.pathJoin(&.{ prefix, "lib/libiris.a" }) });
    const install = b.addInstallFileWithDir(ext.getEmittedBin(), .{ .custom = "modules" }, "iris.so");
    b.getInstallStep().dependOn(&install.step);
    const run = b.addSystemCommand(&.{ php, "-n", "-d", "zend.assertions=1", "-d" });
    run.addPrefixedFileArg("extension=", ext.getEmittedBin());
    run.addFileArg(b.path("tests/server.php"));
    b.step("test", "Exercise the PHP extension").dependOn(&run.step);
}
