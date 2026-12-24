
--========================================================
-- POWER RANGERS: EARTH DEFENDERS
-- File: mainframe.lua
-- Earth Defenders Administration Console
--========================================================

local Mainframe = {}

Mainframe.name = "EARTH_DEFENDERS_MAINFRAME"
Mainframe.running = false
Mainframe.initialized = false

Mainframe.monitor = nil
Mainframe.monitorName = nil
Mainframe.selectedDevice = nil

Mainframe.services = {
    database = false,
    registry = false,
    personnel = false,
    security = false,
    network = false,
    console = false
}

--========================================================
-- LOAD DATABASE
--========================================================

function Mainframe.loadDatabase()

    local ok, result = pcall(dofile, "database.lua")

    if not ok then
        return false, tostring(result)
    end

    DB = result
    Mainframe.services.database = true

    return true
end

--========================================================
-- LOAD REGISTRY
--========================================================

function Mainframe.loadRegistry()

    local ok, result = pcall(dofile, "ranger_registry.lua")

    if not ok then
        return false, tostring(result)
    end

    Registry = result
    Mainframe.services.registry = true

    return true
end

--========================================================
-- LOAD PERSONNEL
--========================================================

function Mainframe.loadPersonnel()

    local ok, result = pcall(dofile, "personnel.lua")

    if not ok then
        return false, tostring(result)
    end

    Personnel = result
    Mainframe.services.personnel = true

    return true
end

--========================================================
-- LOAD SECURITY
--========================================================

function Mainframe.loadSecurity()

    local ok, result = pcall(dofile, "security.lua")

    if not ok then
        return false, tostring(result)
    end

    Security = result

    if Security.initialize then
        local success, message = Security.initialize()

        if success == false then
            return false, tostring(message)
        end
    end

    Mainframe.services.security = true

    return true
end

--========================================================
-- LOAD NETWORK
--========================================================

function Mainframe.loadNetwork()

    local ok, result = pcall(dofile, "network.lua")

    if not ok then
        return false, tostring(result)
    end

    Mainframe.Network = result

    Mainframe.services.network = true

    return true
end

--========================================================
-- INITIALIZE
--========================================================

function Mainframe.initialize()

    if Mainframe.initialized then
        return true
    end

    local loaders = {
        Mainframe.loadDatabase,
        Mainframe.loadRegistry,
        Mainframe.loadPersonnel,
        Mainframe.loadSecurity,
        Mainframe.loadNetwork
    }

    for _, loader in ipairs(loaders) do

        local success, message = loader()

        if not success then
            print("[MAINFRAME ERROR] " .. tostring(message))
            return false, message
        end
    end

    Mainframe.initialized = true

    print("[MAINFRAME] All services loaded successfully")

    return true
end

--========================================================
-- FIND MONITOR
--========================================================

function Mainframe.findMonitor()

    if not peripheral then
        return false
    end

    for _, name in ipairs(peripheral.getNames()) do

        if peripheral.getType(name) == "monitor" then

            local monitor = peripheral.wrap(name)

            if monitor then

                Mainframe.monitor = monitor
                Mainframe.monitorName = name

                monitor.setTextScale(0.5)

                Mainframe.services.console = true

                print("[MAINFRAME] Monitor connected: " .. name)

                return true
            end
        end
    end

    return false
end

--========================================================
-- DRAW HEADER
--========================================================

function Mainframe.drawHeader()

    local monitor = Mainframe.monitor

    local width, height = monitor.getSize()

    monitor.setBackgroundColor(colors.black)
    monitor.setTextColor(colors.white)
    monitor.clear()

    monitor.setCursorPos(1, 1)
    monitor.write(" EARTH DEFENDERS COMMAND NETWORK")

    monitor.setCursorPos(1, 2)
    monitor.write(string.rep("=", width))

    monitor.setCursorPos(1, 3)
    monitor.write(" MAINFRAME: ONLINE")

    monitor.setCursorPos(1, 4)
    monitor.write(" COMPUTER ID: " .. os.getComputerID())

    monitor.setCursorPos(1, 5)
    monitor.write(string.rep("-", width))
end

--========================================================
-- GET DEVICES
--========================================================

function Mainframe.getDevices()

    if not Mainframe.Network then
        return {}
    end

    if Mainframe.Network.getdevices then
        return Mainframe.Network.getdevices()
    end

    if Mainframe.Network.getDevices then
        return Mainframe.Network.getDevices()
    end

    return Mainframe.Network.devices or {}
end

--========================================================
-- DRAW DEVICE LIST
--========================================================

function Mainframe.drawDeviceList()

    local monitor = Mainframe.monitor

    local width, height = monitor.getSize()

    local devices = Mainframe.getDevices()

    local startY = 7
    local listWidth = math.floor(width * 0.55)

    monitor.setCursorPos(2, 6)
    monitor.setTextColor(colors.yellow)
    monitor.write("REGISTERED DEVICES")

    monitor.setTextColor(colors.white)

    monitor.setCursorPos(1, startY)
    monitor.write(string.rep("-", listWidth))

    local row = startY + 1

    local ids = {}

    for computerID in pairs(devices) do
        table.insert(ids, computerID)
    end

    table.sort(ids)

    Mainframe.deviceRows = {}

    for _, computerID in ipairs(ids) do

        if row >= height - 1 then
            break
        end

        local device = devices[computerID]

        local selected =
            Mainframe.selectedDevice == computerID

        if selected then
            monitor.setBackgroundColor(colors.blue)
        else
            monitor.setBackgroundColor(colors.black)
        end

        monitor.setTextColor(colors.white)

        monitor.setCursorPos(1, row)

        local name = tostring(device.sender_name or "UNKNOWN")
        local status = tostring(device.connection_status or "UNKNOWN")

        local line = " " .. computerID .. " | " .. name

        local available = listWidth - #line - #status - 2

        if available > 0 then
            line = line .. string.rep(" ", available)
        end

        line = line .. status

        monitor.write(line:sub(1, listWidth))

        Mainframe.deviceRows[row] = computerID

        row = row + 1
    end

    monitor.setBackgroundColor(colors.black)
    monitor.setTextColor(colors.white)

    monitor.setCursorPos(1, height - 1)
    monitor.write(string.rep("=", width))
end

--========================================================
-- DRAW DEVICE DETAILS
--========================================================

function Mainframe.drawDeviceDetails()

    local monitor = Mainframe.monitor

    local width, height = monitor.getSize()

    local devices = Mainframe.getDevices()

    local detailsX = math.floor(width * 0.58)

    monitor.setCursorPos(detailsX, 6)
    monitor.setTextColor(colors.yellow)
    monitor.write("DEVICE DETAILS")

    monitor.setTextColor(colors.white)

    local device =
        devices[Mainframe.selectedDevice]

    local lines = {}

    if device then

        lines = {
            "ID: " .. tostring(device.computer_id),
            "NAME: " .. tostring(device.sender_name),
            "TYPE: " .. tostring(device.device_type),
            "STATUS: " .. tostring(device.connection_status),
            "LAST CONTACT:",
            tostring(device.last_communication or "UNKNOWN"),
            "",
            "DISCONNECT REASON:",
            tostring(device.disconnect_reason or "NONE")
        }

    else

        lines = {
            "NO DEVICE SELECTED",
            "",
            "Touch a device row",
            "to view its details."
        }

    end

    local maxLines = height - 8

    for i = 1, maxLines do

        monitor.setCursorPos(detailsX, 7 + i)

        monitor.write(
            string.rep(" ", width - detailsX + 1)
        )

        if lines[i] then
            monitor.setCursorPos(detailsX, 7 + i)
            monitor.write(lines[i]:sub(1, width - detailsX + 1))
        end
    end
end

--========================================================
-- DRAW CONSOLE
--========================================================

function Mainframe.drawConsole()

    if not Mainframe.monitor then
        return false
    end

    Mainframe.drawHeader()
    Mainframe.drawDeviceList()
    Mainframe.drawDeviceDetails()

    Mainframe.monitor.setBackgroundColor(colors.black)
    Mainframe.monitor.setTextColor(colors.white)

    return true
end

--========================================================
-- HANDLE MONITOR TOUCH
--========================================================

function Mainframe.handleMonitorTouch(side, x, y)

    if side ~= Mainframe.monitorName then
        return false
    end

    if not Mainframe.deviceRows then
        return false
    end

    local computerID = Mainframe.deviceRows[y]

    if computerID then

        Mainframe.selectedDevice = computerID

        print(
            "[CONSOLE] Selected device: "
            .. tostring(computerID)
        )

        Mainframe.drawConsole()

        return true
    end

    return false
end

--========================================================
-- RUN CONSOLE
--========================================================

function Mainframe.runConsole()

    if not Mainframe.monitor then
        print("[CONSOLE] No monitor connected")
        return
    end

    Mainframe.drawConsole()

    local timer = os.startTimer(2)

    while Mainframe.running do

        local event, p1, p2, p3 = os.pullEvent()

        if event == "monitor_touch" then

            Mainframe.handleMonitorTouch(
                p1,
                p2,
                p3
            )

        elseif event == "timer" and p1 == timer then

            Mainframe.drawConsole()

            timer = os.startTimer(2)
        end
    end
end

--========================================================
-- START MAINFRAME
--========================================================

function Mainframe.start()

    local success, message = Mainframe.initialize()

    if not success then
        print("[MAINFRAME ERROR] " .. tostring(message))
        return false
    end

    if not Mainframe.monitor then
        Mainframe.findMonitor()
    end

    Mainframe.running = true

    print("[MAINFRAME] Administration console started")

    if Mainframe.Network then

        parallel.waitForAll(
            function()
                Mainframe.Network.start()
            end,

            function()
                Mainframe.runConsole()
            end
        )

    else

        Mainframe.runConsole()

    end

    return true
end

--========================================================
-- STOP MAINFRAME
--========================================================

function Mainframe.stop()

    Mainframe.running = false

    if Mainframe.Network and Mainframe.Network.stop then
        Mainframe.Network.stop()
    end

    print("[MAINFRAME] Shutdown requested")

    return true
end

--========================================================
-- RETURN MODULE
--========================================================

return Mainframe
