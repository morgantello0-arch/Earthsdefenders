
--========================================================
-- POWER RANGERS: EARTH DEFENDERS
-- File: ed_startup.lua
-- Universal Mainframe Startup
--========================================================

local Startup = {}

Startup.VERSION = "2.0"

Startup.REQUIRED_FILES = {
    "mainframe.lua",
    "network.lua",
    "network_config.lua",
    "database.lua",
    "security.lua",
    "ranger_registry.lua",
    "personnel.lua"
}

Startup.monitor = nil
Startup.monitorName = nil
Startup.Mainframe = nil

--========================================================
-- STATUS
--========================================================

local function printStatus(message)
    print("[EARTH DEFENDERS] " .. tostring(message))
end

--========================================================
-- CHECK FILES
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
-- FIND MONITOR
--========================================================

function Startup.findMonitor()

    printStatus("Searching for monitor...")

    Startup.monitor = nil
    Startup.monitorName = nil

    for _, name in ipairs(peripheral.getNames()) do

        if peripheral.getType(name) == "monitor" then

            local monitor = peripheral.wrap(name)

            if monitor then
                Startup.monitor = monitor
                Startup.monitorName = name
                break
            end

        end
    end

    if not Startup.monitor then
        return false, "No monitor connected."
    end

    -- Always use the actual discovered peripheral name.
    local monitorName = Startup.monitorName or "UNKNOWN_MONITOR"

    local ok, err = pcall(function()

        Startup.monitor.setTextScale(0.5)
        Startup.monitor.setBackgroundColor(colors.black)
        Startup.monitor.setTextColor(colors.white)
        Startup.monitor.clear()
        Startup.monitor.setCursorPos(1, 1)

    end)

    if not ok then
        return false, "Monitor configuration failed: " .. tostring(err)
    end

    local width, height = Startup.monitor.getSize()

    Startup.monitorWidth = width
    Startup.monitorHeight = height

    printStatus("Monitor detected: " .. monitorName)
    printStatus("Resolution: " .. width .. "x" .. height)

    return true
end

--========================================================
-- LOAD MAINFRAME
--========================================================

function Startup.loadMainframe()

    printStatus("Loading mainframe...")

    local ok, result = pcall(dofile, "mainframe.lua")

    if not ok then
        return false, tostring(result)
    end

    if type(result) ~= "table" then
        return false, "Invalid mainframe module."
    end

    Startup.Mainframe = result

    return true
end

--========================================================
-- INITIALIZE SERVICES
--========================================================

function Startup.initializeMainframe()

    printStatus("Initializing services...")

    local Mainframe = Startup.Mainframe

    if type(Mainframe.initialize) ~= "function" then
        return false, "Initialize function missing."
    end

    local ok, result, message = pcall(
        Mainframe.initialize
    )

    if not ok then
        return false, tostring(result)
    end

    if result == false then
        return false, tostring(message or "Initialization failed.")
    end

    printStatus("All mainframe services loaded.")

    return true
end

--========================================================
-- CONNECT MONITOR
--========================================================

function Startup.connectMonitor()

    local Mainframe = Startup.Mainframe

    Mainframe.monitor = Startup.monitor
    Mainframe.monitorName =
        Startup.monitorName or "UNKNOWN_MONITOR"

    printStatus("Monitor connected to mainframe.")

    return true
end

--========================================================
-- VERIFY NETWORK
--========================================================

function Startup.verifyNetwork()

    local Network = Startup.Mainframe.Network

    if type(Network) ~= "table" then
        return false, "Network module missing."
    end

    local requiredFunctions = {
        "start",
        "stop",
        "broadcastStatus",
        "checkDisconnected",
        "registerDevice"
    }

    for _, functionName in ipairs(requiredFunctions) do

        if type(Network[functionName]) ~= "function" then
            return false, "Missing network function: " .. functionName
        end

    end

    printStatus("Network controller verified.")

    return true
end

--========================================================
-- START
--========================================================

function Startup.launch()

    printStatus("Starting Earth Defenders...")

    if type(Startup.Mainframe.start) ~= "function" then
        return false, "Mainframe start function missing."
    end

    return Startup.Mainframe.start()
end

--========================================================
-- RUN EVERYTHING
--========================================================

function Startup.run()

    printStatus("================================")
    printStatus("EARTH DEFENDERS MAINFRAME")
    printStatus("VERSION " .. Startup.VERSION)
    printStatus("================================")

    local success, message

    success, message = Startup.checkFiles()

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

    success, message = Startup.initializeMainframe()

    if not success then
        printStatus(message)
        return false
    end

    success, message = Startup.connectMonitor()

    if not success then
        printStatus(message)
        return false
    end

    success, message = Startup.verifyNetwork()

    if not success then
        printStatus(message)
        return false
    end

    printStatus("All checks passed.")

    return Startup.launch()
end

return Startup
