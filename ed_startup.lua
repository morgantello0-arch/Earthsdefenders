
--========================================================
-- POWER RANGERS: EARTH DEFENDERS
-- File: ed_startup.lua
-- Automatic Mainframe & Monitor Startup
--========================================================

local Startup = {}

Startup.VERSION = "1.0"

Startup.REQUIRED_FILES = {
    "mainframe.lua",
    "network.lua",
    "network_config.lua",
    "database.lua",
    "security.lua",
    "ranger_registry.lua",
    "personnel.lua"
}

--========================================================
-- DISPLAY
--========================================================

local function printStatus(message)
    print("[EARTH DEFENDERS] " .. message)
end

--========================================================
-- FILE CHECK
--========================================================

function Startup.checkFiles()
    printStatus("Checking system files...")

    for _, file in ipairs(Startup.REQUIRED_FILES) do
        if not fs.exists(file) then
            return false, "Missing file: " .. file
        end
    end

    printStatus("All required files found.")

    return true
end

--========================================================
-- MONITOR DETECTION
--========================================================

function Startup.findMonitor()
    printStatus("Searching for monitor...")

    local monitor, monitorName =
        peripheral.find("monitor")

    if not monitor then
        return false, "No monitor detected."
    end

    Startup.monitor = monitor
    Startup.monitorName = monitorName

    local ok, err = pcall(function()
        monitor.setTextScale(0.5)
    end)

    if not ok then
        return false, "Monitor setup failed: " .. tostring(err)
    end

    local width, height = monitor.getSize()

    printStatus("Monitor detected: " .. monitorName)
    printStatus("Resolution: " .. width .. "x" .. height)

    return true
end

--========================================================
-- LOAD MAINFRAME
--========================================================

function Startup.loadMainframe()
    printStatus("Loading mainframe controller...")

    local ok, result = pcall(dofile, "mainframe.lua")

    if not ok then
        return false, "Mainframe loading failed: " .. tostring(result)
    end

    if type(result) ~= "table" then
        return false, "Invalid mainframe controller."
    end

    Startup.Mainframe = result

    return true
end

--========================================================
-- CONNECT MONITOR
--========================================================

function Startup.connectMonitor()
    local Mainframe = Startup.Mainframe

    if type(Mainframe.findMonitor) == "function" then
        local ok, result = pcall(Mainframe.findMonitor)

        if not ok then
            return false, tostring(result)
        end
    end

    -- Ensure the detected monitor is available.
    if not Mainframe.monitor then
        Mainframe.monitor = Startup.monitor
        Mainframe.monitorName = Startup.monitorName
    end

    if not Mainframe.monitor then
        return false, "Mainframe monitor connection failed."
    end

    return true
end

--========================================================
-- START MAINFRAME
--========================================================

function Startup.launch()
    printStatus("Starting Earth Defenders...")

    if type(Startup.Mainframe.start) ~= "function" then
        return false, "Mainframe start function missing."
    end

    local ok, result = pcall(Startup.Mainframe.start)

    if not ok then
        return false, "Startup error: " .. tostring(result)
    end

    return result
end

--========================================================
-- COMPLETE STARTUP
--========================================================

function Startup.run()
    printStatus("================================")
    printStatus("EARTH DEFENDERS MAINFRAME")
    printStatus("Startup Version " .. Startup.VERSION)
    printStatus("================================")

    local success, message = Startup.checkFiles()

    if not success then
        printStatus(message)
        return false
    end

    success, message = Startup.findMonitor()

    if not success then
        printStatus(message)
        return false
    end

    success, message = Startup.loadMainframe()

    if not success then
        printStatus(message)
        return false
    end

    success, message = Startup.connectMonitor()

    if not success then
        printStatus(message)
        return false
    end

    printStatus("Monitor connected.")
    printStatus("Launching administration console...")

    return Startup.launch()
end

--========================================================
-- EXECUTE
--========================================================

return Startup
