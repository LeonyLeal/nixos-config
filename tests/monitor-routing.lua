local callbacks, moves, windows, environments = {}, {}, {}, {}
local dp2 = { name = "DP-2", active_workspace = { id = 1 } }
local dp3 = { name = "DP-3", active_workspace = { id = 6 } }
local monitors = { ["DP-2"] = dp2, ["DP-3"] = dp3 }
hl = {
    on = function(event, callback) callbacks[event] = callback end,
    get_windows = function() return windows end,
    get_monitor = function(name) return monitors[name] end,
    dispatch = function(move) table.insert(moves, move) end,
    dsp = { window = { move = function(options) return options end } },
}
local real_open = io.open
io.open = function(path, mode)
    local pid = path:match("^/proc/(%d+)/environ$")
    if not pid then return real_open(path, mode) end
    local content = environments[tonumber(pid)]
    if not content then return nil end
    return { read = function() return content end, close = function() end }
end
dofile(arg[1])
local function open(window)
    moves = {}
    callbacks["window.open"](window)
    return moves[1]
end
local app = { address = "0x100", pid = 100, class = "kitty", monitor = dp3 }
environments[100] = "DMS_LAUNCH_MONITOR=DP-2\0"
assert(open(app).workspace == 1, "DMS launch must ignore pointer/current monitor")
windows = { { address = "0x100", pid = 100, class = "kitty", monitor = dp3, mapped = true } }
assert(open(app).workspace == 1, "A second wrapper for the opening window must not override its origin")
windows = { { address = "0x101", pid = 100, class = "kitty", monitor = dp3, mapped = true } }
assert(open(app) == nil, "Later windows must follow an existing window after it was moved")
windows = {}
environments[100] = "DMS_LAUNCH_MONITOR=DP-3\0"
app.monitor = dp2
assert(open(app).workspace == 6, "DMS launch must work in both directions")
app.monitor = dp3
assert(open(app) == nil, "Already placed windows must stay put")
environments[100] = "DMS_LAUNCH_MONITOR=DP-9\0"
assert(open(app) == nil, "Disconnected launch monitor must not fail")
environments[100] = nil
assert(open(app) == nil, "Unmarked apps must retain compositor placement")

local steam = { pid = 200, class = "steam", title = "Steam", monitor = dp2, mapped = true }
local dialog = { pid = 201, class = "steam", title = "Friends List", monitor = dp3, mapped = true }
windows = { dialog, steam }
local game = { pid = 300, class = "steam_app_123", monitor = dp3 }
assert(open(game).workspace == 1, "Games must use the main Steam window, not friends")
steam.monitor = dp3
game.monitor = dp2
environments[300] = "DMS_LAUNCH_MONITOR=DP-2\0SteamAppId=123\0"
assert(open(game).workspace == 6, "Moving Steam must override its inherited launch monitor")
game.class = "some-native-game"
assert(open(game).workspace == 6, "Games without steam_app class must use SteamAppId")
environments[300] = "SteamGameId=456\0"
assert(open(game).workspace == 6, "Proton/SteamGameId launches must be detected")
environments[300] = "SteamAppId=0\0SteamGameId=456\0"
assert(open(game).workspace == 6, "A valid SteamGameId must work even with SteamAppId=0")
environments[300] = "SteamAppId=0\0"
assert(open(game) == nil, "SteamAppId=0 is not a game")
windows = {}
assert(open(game) == nil, "Absent Steam UI must keep normal placement")
assert(open(nil) == nil, "Empty event must be harmless")
print("Monitor routing scenarios passed")
