-- DMS passes the screen of the menu/dock through the launched process.
-- Steam games follow the current main Steam window, even if Steam was moved
-- since launch. Only place new windows; never constrain later manual moves.
local function launch_environment(pid)
    if not pid or pid <= 0 then return {} end
    local file = io.open("/proc/" .. pid .. "/environ", "rb")
    if not file then return {} end
    local content = file:read("*a")
    file:close()
    local result = {}
    for key, value in content:gmatch("([^=%z]+)=([^%z]*)%z") do
        if key == "DMS_LAUNCH_MONITOR" or key == "SteamAppId" or key == "SteamGameId" then
            result[key] = value
        end
    end
    return result
end

local function steam_monitor(windows)
    for _, candidate in ipairs(windows) do
        local class = (candidate.class or ""):lower()
        local title = (candidate.title or ""):lower()
        if candidate.mapped and class == "steam"
            and (title == "steam" or title:find("^steam big picture")) then
            return candidate.monitor
        end
    end
end

hl.on("window.open", function(window)
    if not window then return end
    local environment = launch_environment(window.pid)
    local is_game = (window.class or ""):match("^steam_app_%d+$")
        or (tonumber(environment.SteamAppId) or 0) > 0
        or (tonumber(environment.SteamGameId) or 0) > 0
    local target
    if is_game then
        target = steam_monitor(hl.get_windows())
    elseif environment.DMS_LAUNCH_MONITOR then
        target = hl.get_monitor(environment.DMS_LAUNCH_MONITOR)
        -- Further windows of an app follow its current window after manual moves.
        for _, candidate in ipairs(hl.get_windows()) do
            if candidate.address ~= window.address and candidate.pid == window.pid and candidate.mapped then
                target = candidate.monitor or target
                break
            end
        end
    end
    if not target or not target.active_workspace then return end
    if window.monitor and window.monitor.name == target.name then return end
    hl.dispatch(hl.dsp.window.move({
        window = window,
        workspace = target.active_workspace.id,
        follow = false,
    }))
end)
