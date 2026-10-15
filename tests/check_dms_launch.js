// Exercise the installed QML launch methods, replacing only desktop services
// and process spawning. Command arguments and environment remain observable.
const fs = require("node:fs");
const vm = require("node:vm");
const assert = require("node:assert/strict");
const source = fs.readFileSync(process.argv[2], "utf8");
const calls = [];
const context = {
    CompositorService: {
        isHyprland: true,
        getFocusedScreen: () => ({ name: "DP-3" }),
        closeNiriOverviewOnWindowFocus: () => {},
    },
    SettingsData: { launchPrefix: "", getCursorEnvironment: () => ({ XCURSOR_SIZE: "24" }) },
    SessionData: { getAppOverride: () => null, resolveTerminal: () => "kitty" },
    Quickshell: {
        env: name => name === "HOME" ? "/home/test" : null,
        execDetached: options => calls.push(options),
    },
    nvidiaCommand: "nvidia-offload",
};
vm.createContext(context);
// QML methods are ordinary JavaScript; retain their original bodies.
for (const name of ["escapeShellArg", "needsShellExecution", "restoreWrapperEnv",
                    "withLaunchMonitor", "launchDesktopEntry", "launchDesktopAction"]) {
    const start = source.indexOf(`    function ${name}(`);
    assert(start >= 0, `Missing QML method: ${name}`);
    const end = source.indexOf("\n    }", start) + "\n    }".length;
    vm.runInContext(source.slice(start, end), context);
}
const app = { id: "test", command: ["example", "argument with spaces", "$(literal)"] };
context.launchDesktopEntry(app, false, { name: "DP-2" });
assert.deepEqual(calls.at(-1).command, app.command);
assert.equal(calls.at(-1).environment.DMS_LAUNCH_MONITOR, "DP-2");
assert.equal(calls.at(-1).environment.XCURSOR_SIZE, "24");
context.launchDesktopEntry(app, true, { name: "DP-3" });
assert.equal(calls.at(-1).command[0], "nvidia-offload");
assert.equal(calls.at(-1).environment.DMS_LAUNCH_MONITOR, "DP-3");
context.launchDesktopEntry({ ...app, runInTerminal: true }, false, { name: "DP-2" });
assert.equal(calls.at(-1).command[0], "kitty");
assert.equal(calls.at(-1).environment.DMS_LAUNCH_MONITOR, "DP-2");
context.SettingsData.launchPrefix = "env EXAMPLE='value with spaces'";
context.launchDesktopAction(app, { command: ["example", "--new-window"] }, false, { name: "DP-2" });
assert.equal(calls.at(-1).environment.DMS_LAUNCH_MONITOR, "DP-2");
assert.equal(calls.at(-1).command[0], "sh");
context.launchDesktopEntry(app);
assert.equal(calls.at(-1).environment.DMS_LAUNCH_MONITOR, "DP-3");
console.log("DMS launch preserves origin, arguments, cursor environment, GPU, terminal and actions");
