
--========================================================
-- POWER RANGERS: EARTH DEFENDERS
-- File: mainframe.lua
-- Earth Defenders Command Network
-- Version: 2.0
--========================================================

local Mainframe = {}

Mainframe.name = "EARTH_DEFENDERS_MAINFRAME"
Mainframe.running = false

Mainframe.services = {
    database = false,
    registry = false,
    personnel = false,
    security = false,
    network = false,
    console = false
}

Mainframe.selectedDevice = nil
Mainframe.monitor = nil
Mainframe.monitorName = nil

--========================================================
-- LOAD DATABASE
--========================================================

function Mainframe.loadDatabase()
    print("[MAINFRAME] Loading database...")

    local success, result = pcall(dofile, "database.lua")

    if not success or type(result) ~= "table" then
        return false, "Database loading failed: " .. tostring(result)
    end

    Mainframe.DB = result
    DB = result

    local valid, validation = pcall(DB.validateAll)

    if not valid then
        return false, "Database validation failed: " .. tostring(validation)
    end

    Mainframe.services.database = true
    print("[MAINFRAME] Database ready.")

    return true
end

--========================================================
-- LOAD RANGER REGISTRY
--========================================================

function Mainframe.loadRegistry()
    print("[MAINFRAME] Loading Ranger Registry...")

    local success, result = pcall(dofile, "ranger_registry.lua")

    if not success or type(result) ~= "table" then
        return false, "Registry loading failed: " .. tostring(result)
    end

    Mainframe.Registry = result
    Registry = result

    if type(Registry.initializePositions) == "function" then
        local ok, err = pcall(Registry.initializePositions)

        if not ok then
            return false, tostring(err)
        end
    end

    Mainframe.services.registry = true
    print("[MAINFRAME] Ranger Registry ready.")

    return true
end

--========================================================
-- LOAD PERSONNEL
--========================================================

function Mainframe.loadPersonnel()
    print("[MAINFRAME] Loading Personnel Management...")

    local success, result = pcall(dofile, "personnel.lua")

    if not success or type(result) ~= "table" then
        return false, "Personnel loading failed: " .. tostring(result)
    end

    Mainframe.Personnel = result
    Mainframe.services.personnel = true

    print("[MAINFRAME] Personnel Management ready.")

    return true
end

--========================================================
-- LOAD SECURITY
--========================================================

function Mainframe.loadSecurity()
    print("[MAINFRAME] Loading Security Manager...")

    local success, result = pcall(dofile, "security.lua")

    if not success or type(result) ~= "table" then
        return false, "Security loading failed: " .. tostring(result)
    end

    Mainframe.Security = result
    Security = result

    local initialized, message = Security.initialize()

    if not initialized then
        return false, tostring(message)
    end

    Mainframe.services.security = true

    print("[MAINFRAME] Security Manager ready.")

    return true
end

--========================================================
-- LOAD NETWORK
--========================================================

function Mainframe.loadNetwork()
    print("[MAINFRAME] Loading EDCN network...")

    local success, result = pcall(dofile, "network.lua")

    if not success or type(result) ~= "table" then
        return false, "Network loading failed: " .. tostring(result)
    end

    Mainframe.Network = result
    Mainframe.services.network = true

    print("[MAINFRAME] Network module ready.")

    return true
end

--========================================================
-- INITIALIZATION
--========================================================

function Mainframe.initialize()
    print("")
    print("================================")
    print(" POWER RANGERS COMMAND CENTER")
    print(" EARTH DEFENDERS MAINFRAME")
    print("================================")
    print("")

    local steps = {
        Mainframe.loadDatabase,
        Mainframe.loadRegistry,
        Mainframe.loadPersonnel,
        Mainframe.loadSecurity,
        Mainframe.loadNetwork
    }

    for _, step in ipairs(steps) do
        local success, result = step()

        if not success then
            print("[MAINFRAME ERROR]")
            print(tostring(result))
            return false, result
        end
    end

    print("")
    print("[MAINFRAME] All services loaded.")
    return true
end

--========================================================
-- MONITOR DISCOVERY
--========================================================

function Mainframe.findMonitor()
    if not peripheral then
        return false
    end

    local monitor = peripheral.find("monitor")

    if not monitor then
        return false
    end

    Mainframe.monitor = monitor
    Mainframe.monitorName = peripheral.getName(monitor)

    monitor.setTextScale(0.5)

    Mainframe.services.console = true

    return true
end

--========================================================
-- CONSOLE DRAWING
--========================================================

local function writeLine(monitor, x, y, text)
    local width, height = monitor.getSize()

    if y < 1 or y > height then
        return
    end

    monitor.setCursorPos(x, y)
    monitor.write(tostring(text):sub(1, width - x + 1))
end

function Mainframe.drawConsole()
    local monitor = Mainframe.monitor

    if not monitor then
        return false
    end

    local width, height = monitor.getSize()

    monitor.setBackgroundColor(colors.black)
    monitor.setTextColor(colors.white)
    monitor.clear()

    -- Header
    monitor.setBackgroundColor(colors.blue)
    monitor.setTextColor(colors.white)

    monitor.setCursorPos(1, 1)
    monitor.write(string.rep(" ", width))

    writeLine(
        monitor,
        2,
        1,
        "EARTH DEFENDERS | NETWORK ADMIN"
    )

    monitor.setBackgroundColor(colors.black)

    -- System status
    local devices = Mainframe.Network.getDevices()
    local connected = 0
    local disconnected = 0

    for _, device in pairs(devices) do
        if device.connection_status == "CONNECTED" then
            connected = connected + 1
        else
            disconnected = disconnected + 1
        end
    end

    writeLine(monitor, 2, 3, "NETWORK STATUS: ONLINE")
    writeLine(monitor, 2, 4, "CONNECTED: " .. connected)
    writeLine(monitor, 2, 5, "DISCONNECTED: " .. disconnected)

    -- Device list
    monitor.setTextColor(colors.cyan)
    writeLine(monitor, 2, 7, "REGISTERED DEVICES")

    monitor.setTextColor(colors.white)

    local y = 8
    local deviceIDs = {}

    for id in pairs(devices) do
        table.insert(deviceIDs, id)
    end

    table.sort(deviceIDs)

    for _, id in ipairs(deviceIDs) do
        if y >= height - 4 then
            break
        end

        local device = devices[id]
        local status = device.connection_status

        if status == "CONNECTED" then
            monitor.setTextColor(colors.lime)
        else
            monitor.setTextColor(colors.red)
        end

        local marker = Mainframe.selectedDevice == id and ">" or " "

        writeLine(
            monitor,
            2,
            y,
            marker .. " [" .. tostring(id) .. "] " ..
            tostring(device.name)
        )

        writeLine(
            monitor,
            3,
            y + 1,
            status
        )

        y = y + 2
    end

    -- Selected device information
    monitor.setTextColor(colors.yellow)

    writeLine(monitor, 2, height - 4, "SELECTED DEVICE")

    local selected = Mainframe.selectedDevice
    local device = selected and devices[selected]

    if device then
        monitor.setTextColor(colors.white)

        writeLine(
            monitor,
            2,
            height - 3,
            "ID: " .. tostring(selected)
        )

        writeLine(
            monitor,
            2,
            height - 2,
            "NAME: " .. tostring(device.name)
        )

        writeLine(
            monitor,
            2,
            height - 1,
            "STATUS: " .. tostring(device.connection_status)
        )
    else
        writeLine(monitor, 2, height - 2, "Select a device above.")
    end

    -- Footer
    monitor.setBackgroundColor(colors.blue)
    monitor.setTextColor(colors.white)

    monitor.setCursorPos(1, height)
    monitor.write(string.rep(" ", width))

    writeLine(monitor, 2, height, "TAP DEVICE TO SELECT")

    monitor.setBackgroundColor(colors.black)

    return true
end

--========================================================
-- CONSOLE INTERACTION
--========================================================

function Mainframe.handleConsoleTouch(side, x, y)
    if side ~= Mainframe.monitorName then
        return
    end

    local devices = Mainframe.Network.getDevices()
    local deviceIDs = {}

    for id in pairs(devices) do
        table.insert(deviceIDs, id)
    end

    table.sort(deviceIDs)

    local height = Mainframe.monitor.getSize()

    local selectedY = 8
    local index = 1

    for _, id in ipairs(deviceIDs) do
        if selectedY >= height - 4 then
            break
        end

        if y >= selectedY and y <= selectedY + 1 then
            Mainframe.selectedDevice = id
            Mainframe.drawConsole()
            return
        end

        selectedY = selectedY + 2
        index = index + 1
    end
end

--========================================================
-- CONSOLE LOOP
--========================================================

function Mainframe.runConsole()
    if not Mainframe.findMonitor() then
        print("[CONSOLE] No monitor detected.")
        print("[CONSOLE] Network will continue without monitor.")
        return
    end

    print("[CONSOLE] Administration Console online.")
    print("[CONSOLE] Monitor: " .. tostring(Mainframe.monitorName))

    while Mainframe.running do
        Mainframe.drawConsole()

        local timer = os.startTimer(2)

        while Mainframe.running do
            local event, a, b, c = os.pullEvent()

            if event == "monitor_touch" then
                Mainframe.handleConsoleTouch(a, b, c)
            elseif event == "timer" and a == timer then
                break
            end
        end
    end
end

--========================================================
-- SYSTEM STATUS
--========================================================

function Mainframe.getStatus()
    return {
        name = Mainframe.name,
        computer_id = os.getComputerID(),
        computer_label = os.getComputerLabel(),
        running = Mainframe.running,
        services = Mainframe.services
    }
end

function Mainframe.printStatus()
    local status = Mainframe.getStatus()

    print("")
    print("====== MAINFRAME STATUS ======")
    print("Name: " .. status.name)
    print("Computer ID: " .. status.computer_id)
    print("Label: " .. tostring(status.computer_label))

    for service, active in pairs(status.services) do
        print(
            service:upper() .. ": " ..
            (active and "READY" or "OFFLINE")
        )
    end

    print("==============================")
end

--========================================================
-- START MAINFRAME
--========================================================

function Mainframe.start()
    if Mainframe.running then
        return false, "Mainframe is already running"
    end

    local success, reason = Mainframe.initialize()

    if not success then
        return false, reason
    end

    Mainframe.printStatus()

    Mainframe.running = true

    print("[MAINFRAME] Starting network service...")
    print("[MAINFRAME] Starting administration console...")

    local networkTask = function()
        Mainframe.Network.start()
    end

    local consoleTask = function()
        Mainframe.runConsole()
    end

    parallel.waitForAny(networkTask, consoleTask)

    Mainframe.running = false

    if Mainframe.Network then
        Mainframe.Network.stop()
    end

    return true
end

return Mainframe
