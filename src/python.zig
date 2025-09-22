// Copyright The OpenTelemetry Authors
// SPDX-License-Identifier: Apache-2.0

const std = @import("std");

const alloc = @import("allocator.zig");
const config = @import("config.zig");
const print = @import("print.zig");
const types = @import("types.zig");
const test_util = @import("test_util.zig");

const testing = std.testing;

pub const pythonpath_env_var_name = "PYTHONPATH";
const injection_happened_msg = "injecting the Python OpenTelemetry auto instrumentation agent";

pub fn checkPythonAutoInstrumentationAgentAndGetModifiedPythonpathValue(
    original_value_optional: ?[:0]const u8,
    configuration: config.InjectorConfiguration,
) ?types.NullTerminatedString {
    const python_auto_instrumentation_agent_path_prefix = std.fmt.allocPrintZ(alloc.page_allocator, "{s}", .{
        configuration.python_auto_instrumentation_agent_path_prefix,
    }) catch |err| {
        print.printError("Cannot null terminate Python auto instrumentation agent path prefix: {}", .{err});
        return null;
    };
    return doCheckPythonAutoInstrumentationAgentAndGetModifiedPythonpathValue(
        original_value_optional,
        python_auto_instrumentation_agent_path_prefix,
    );
}

fn doCheckPythonAutoInstrumentationAgentAndGetModifiedPythonpathValue(
    original_value_optional: ?[:0]const u8,
    python_auto_instrumentation_agent_path_prefix: [:0]const u8,
) ?types.NullTerminatedString {
    if (python_auto_instrumentation_agent_path_prefix.len == 0) {
        print.printMessage("Skipping the injection of the Python OpenTelemetry auto instrumentation because it has been explicitly disabled.", .{});
        if (original_value_optional) |original_value| {
            return original_value;
        }
        return null;
    }

    // Check the existence of the Python module so we don't raise importin errors.
    std.fs.cwd().access(python_auto_instrumentation_agent_path_prefix, .{}) catch |err| {
        print.printError("Skipping the injection of the Python OpenTelemetry auto instrumentation in \"{s}\" because of an issue accessing the Python module at \"{s}\": {}", .{ pythonpath_env_var_name, python_auto_instrumentation_agent_path_prefix, err });
        if (original_value_optional) |original_value| {
            return original_value;
        }
        return null;
    };

    return getModifiedPythonpathValue(
        original_value_optional,
        python_auto_instrumentation_agent_path_prefix,
    );
}

test "doCheckPythonAutoInstrumentationAgentAndGetModifiedPythonpathValue: should return null if the Python OTel auto instrumentation agent cannot be accessed" {
    const modifiedPythonpathValue =
        doCheckPythonAutoInstrumentationAgentAndGetModifiedPythonpathValue(
            null,
            try std.fmt.allocPrintZ(test_util.test_allocator, "/invalid/path", .{}),
        );
    try testing.expect(modifiedPythonpathValue == null);
}

test "doCheckPythonAutoInstrumentationAgentAndGetModifiedPythonValue: should return the original value if the Python OTel auto instrumentation agent cannot be accessed" {
    const modifiedPythonpathValue =
        doCheckPythonAutoInstrumentationAgentAndGetModifiedPythonpathValue(
            "--abort-on-uncaught-exception"[0.. :0],
            try std.fmt.allocPrintZ(test_util.test_allocator, "/invalid/path", .{}),
        );
    try testing.expectEqualStrings(
        "--abort-on-uncaught-exception",
        std.mem.span(modifiedPythonpathValue orelse "-"),
    );
}

fn getModifiedPythonpathValue(original_value_optional: ?[:0]const u8, python_auto_instrumentation_agent_path_prefix: [:0]const u8) ?types.NullTerminatedString {
    if (original_value_optional) |original_value| {
        // If PYTHONPATH is already set, prepend the path to the original value.
        // Note: We must never free the return_buffer, or we may cause a USE_AFTER_FREE memory corruption in the
        // parent process.
        const return_buffer = std.fmt.allocPrintZ(alloc.page_allocator, "{s}:{s}", .{ python_auto_instrumentation_agent_path_prefix, original_value }) catch |err| {
            print.printError("Cannot allocate memory to manipulate the value of \"{s}\": {}", .{ pythonpath_env_var_name, err });
            return original_value;
        };

        print.printMessage(injection_happened_msg, .{});
        return return_buffer.ptr;
    }

    // If PYTHONPATH is not set, simply return the agent path.
    print.printMessage(injection_happened_msg, .{});
    return python_auto_instrumentation_agent_path_prefix[0..];
}

test "getModifiedPythonpathValue: should return agent path if original value is unset" {
    const modifiedPythonpathValue =
        getModifiedPythonpathValue(
            null,
            "/__otel_auto_instrumentation/python/",
        );
    try testing.expectEqualStrings(
        "/__otel_auto_instrumentation/python/",
        std.mem.span(modifiedPythonpathValue orelse "-"),
    );
}

test "getModifiedPythonpathValue: should prepend agent path if original value exists" {
    const original_value: [:0]const u8 = "/some/path";
    const modified_pythonpath_value =
        getModifiedPythonpathValue(
            original_value,
            "/__otel_auto_instrumentation/python/",
        );
    try testing.expectEqualStrings(
        "/__otel_auto_instrumentation/python/:/some/path",
        std.mem.span(modified_pythonpath_value orelse "-"),
    );
}
