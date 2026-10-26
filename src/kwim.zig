const std = @import("std");
const log = std.log.scoped(.kwim);

const wayland = @import("wayland");
const wl = wayland.client.wl;
const river = wayland.client.river;

const config = @import("config");

const types = @import("kwim/types.zig");
const Context = @import("kwim/context.zig");
const InputDevice = @import("kwim/input_device.zig");
const XkbKeyboard = @import("kwim/xkb_keyboard.zig");

pub const Button = types.Button;
pub const KeyboardRepeatInfo = InputDevice.RepeatInfo;
pub const KeyboardNumlockState = XkbKeyboard.NumlockState;
pub const KeyboardCapslockState = XkbKeyboard.CapslockState;
pub const KeyboardLayout = XkbKeyboard.Layout;
pub const Keymap = XkbKeyboard.Keymap;

pub const init = Context.init;
pub const deinit = Context.deinit;

pub const DeviceType = enum {
    @"input-device",
    @"libinput-device",
    @"xkb-keyboard",
};
pub const ListOption = struct {
    device_type: DeviceType,
    pattern: ?config.Pattern = null,
};
pub const RunOption = union(enum) {
    apply: config.Config,
    list: ListOption,
};

const ctx = Context.get();


pub fn run(wl_display: *wl.Display, option: RunOption) !void {
    Context.check_init();

    // Wait for the devices. The server sends them when it handles the bind
    // requests. A poll with a timeout can stop before a slow server sends
    // them, for example after a resume.
    if (wl_display.roundtrip() != .SUCCESS) return error.RoundtripFailed;

    switch (option) {
        .apply => |cfg| {
            log.debug("apply config: {any}", .{ cfg });
            ctx.apply_config(&cfg);
        },
        .list => |list_option| switch (list_option.device_type) {
            .@"input-device" => try ctx.list_input_devices(list_option.pattern),
            .@"libinput-device" => try ctx.list_libinput_devices(list_option.pattern),
            .@"xkb-keyboard" => try ctx.list_xkb_keyboards(list_option.pattern),
        }
    }

    // Wait until the server handles the requests. If kwim disconnects
    // before that, the server drops the requests that it did not read.
    if (wl_display.roundtrip() != .SUCCESS) return error.RoundtripFailed;
}
