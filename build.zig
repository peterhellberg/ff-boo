const std = @import("std");

pub fn build(b: *std.Build) !void {
    const id = "peter.boo";

    const exe = b.addExecutable(.{
        .name = id,
        .root_module = b.createModule(.{
            .root_source_file = b.path("src/main.zig"),
            .target = b.resolveTargetQuery(.{
                .os_tag = .freestanding,
                .cpu_arch = .wasm32,
                .cpu_features_add = std.Target.wasm.featureSet(&.{
                    .simd128,
                }),
            }),
            .optimize = .small,
        }),
    });

    exe.root_module.addImport(
        "ff",
        b.dependency("ff", .{}).module("ff"),
    );

    exe.entry = .disabled;
    exe.rdynamic = true;

    exe.import_memory = false;
    exe.initial_memory = 65536;
    exe.max_memory = 65536;
    exe.stack_size = 14752;

    b.installArtifact(exe);

    const build_cmd = b.addSystemCommand(&[_][]const u8{
        "firefly_cli",
        "build",
        "--no-tip",
    });

    build_cmd.step.dependOn(b.getInstallStep());

    const reload_cmd = b.addSystemCommand(&[_][]const u8{
        "sh",
        "-c",
        b.fmt(
            "firefly_cli runtime launch {s} >/dev/null 2>&1 || " ++
                "(firefly_cli emulator --id {s} &)",
            .{ id, id },
        ),
    });

    reload_cmd.step.dependOn(&build_cmd.step);

    const run_step = b.step(
        "run",
        "Build, install, and reload app " ++
            "in the Firefly Zero emulator",
    );

    run_step.dependOn(&reload_cmd.step);
}
