
--========================================================
-- POWER RANGERS: EARTH DEFENDERS
-- File: ed_startup.lua
-- Universal Mainframe Startup System
--========================================================

local Startup = {}

Startup.VERSION = "1.1"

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
-- STATUS OUTPUT
--========================================================

local function printStatus(message)
    print("[EARTH DEFENDERS] " .. tostring(message))
end

--========================================================
-- CHECK REQUIRED FILES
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
-- UNIVERSAL MONITOR DETECTION
--========================================================

function Startup.findMonitor()

    printStatus("Searching for monitors...")

    Startup.monitor = nil
    Startup.monitorName = nil

    local monitorNames = {}

    for _, name in ipairs(peripheral.getNames()) do

        if peripheral.getType(name) == "monitor" then
            table.insert(monitorNames, name)
        end

    end

    if #monitorNames == 0 then
        return false, "No monitor detected."
    end

    -- Prefer the first available monitor.
    local selectedName = monitorNames[1]

    local selectedMonitor = peripheral.wrap(selectedName)

    if not selectedMonitor then
        return false, "Unable to connect to monitor."
    end

    Startup.monitor = selectedMonitor
    Startup.monitorName = selectedName

    -- Configure monitor.
    local ok, err = pcall(function()

        selectedMonitor.setTextScale(0.5)

        selectedMonitor.setBackgroundColor(colors.black)
        selectedMonitor.setTextColor(colors.white)

        selectedMonitor.clear()
        selectedMonitor.setCursorPos(1, 1)

    end)

    if not ok then
        return false, "Monitor setup failed: " .. tostring(err)
    end

    local width, height = selectedMonitor.getSize()

    Startup.monitorWidth = width
    Startup.monitorHeight = height

    printStatus("Monitor detected: " .. selectedName)

    printStatus(
        "Resolution: "
        .. tostring(width)
        .. "x"
        .. tostring(height)
    )

    printStatus("Monitor configuration complete.")

    return true
end

--========================================================
-- LOAD MAINFRAME
--========================================================

function Startup.loadMainframe()

    printStatus("Loading mainframe controller...")

    local ok, result = pcall(dofile, "mainframe.lua")

    if not ok then
        return false,
            "Mainframe loading failed: " .. tostring(result)
    end

    if type(result) ~= "table" then
        return false, "Invalid mainframe controller."
    end

    Startup.Mainframe = result

    printStatus("Mainframe controller loaded.")

    return true
end

--========================================================
-- CONNECT MONITOR TO MAINFRAME
--========================================================

function Startup.connectMonitor()

    local Mainframe = Startup.Mainframe

    if type(Mainframe.findMonitor) == "function" then

        local ok, result = pcall(
            Mainframe.findMonitor
        )

        if not ok then
            printStatus(
                "Automatic monitor detection failed: "
                .. tostring(result)
            )
        end

    end

    -- Assign our confirmed monitor directly.
    Mainframe.monitor = Startup.monitor
    Mainframe.monitorName = Startup.monitorName

    if not Mainframe.monitor then
        return false, "Mainframe monitor connection failed."
    end

    printStatus("Monitor connected to mainframe.")

    return true
end

--========================================================
-- VERIFY MAINFRAME SERVICES
--========================================================

function Startup.verifyServices()

    local Mainframe = Startup.Mainframe

    if type(Mainframe.initialize) ~= "function" then
        return false, "Mainframe initialize function missing."
    end

    printStatus("Initializing mainframe services...")

    local ok, result, message = pcall(
        Mainframe.initialize
    )

    if not ok then
        return false, tostring(result)
    end

    if result == false then
        return false, tostring(message or "Initialization failed.")
    end

    printStatus("Mainframe services initialized.")

    return true
end

--========================================================
-- VERIFY NETWORK
--========================================================

function Startup.verifyNetwork()

    local Network = Startup.Mainframe.Network

    if type(Network) ~= "table" then
        return false, "Network module unavailable."
    end

    if type(Network.broadcastStatus) ~= "function" then
        return false, "Network broadcast function missing."
    end

    if type(Network.start) ~= "function" then
        return false, "Network start function missing."
    end

    printStatus("Network controller verified.")

    return true
end

--========================================================
-- LAUNCH MAINFRAME
--========================================================

function Startup.launch()

    printStatus("================================")
    printStatus("EARTH DEFENDERS ONLINE")
    printStatus("================================")

    if type(Startup.Mainframe.start) ~= "function" then
        return false, "Mainframe start function missing."
    end

    printStatus("Launching administration console...")

    return Startup.Mainframe.start()
end

--========================================================
-- COMPLETE STARTUP
--========================================================

function Startup.run()

    printStatus("================================")
    printStatus("EARTH DEFENDERS MAINFRAME")
    printStatus("STARTUP VERSION " .. Startup.VERSION)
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

    success, message = Startup.verifyServices()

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

    printStatus("All startup checks passed.")

    return Startup.launch()
end

--========================================================
-- RETURN STARTUP MODULE
--========================================================

return Startup
