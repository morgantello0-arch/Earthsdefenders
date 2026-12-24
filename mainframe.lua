
--========================================================
-- POWER RANGERS: EARTH DEFENDERS
-- File: mainframe.lua
-- Earth Defenders Command Network
--========================================================

local Mainframe = {}

Mainframe.name = "EARTH_DEFENDERS_MAINFRAME"
Mainframe.running = false

Mainframe.services = {
    database = false,
    registry = false,
    network = false
}

--========================================================
-- LOAD DATABASE
--========================================================

function Mainframe.loadDatabase()
    print("[MAINFRAME] Loading database...")

    local success, result = pcall(dofile, "database.lua")

    if not success then
        return false, "Database error: " .. tostring(result)
    end

    if type(result) ~= "table" then
        return false, "Database module did not return a table"
    end

    Mainframe.DB = result

    if type(Mainframe.DB.validateAll) == "function" then
        local valid, validationResult =
            pcall(Mainframe.DB.validateAll)

        if not valid then
            return false,
                "Database validation error: " ..
                tostring(validationResult)
        end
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

    if not success then
        return false, "Registry error: " .. tostring(result)
    end

    if type(result) ~= "table" then
        return false, "Registry module did not return a table"
    end

    Mainframe.Registry = result

    if type(Mainframe.Registry.initializePositions) == "function" then
        local initialized, initResult =
            pcall(Mainframe.Registry.initializePositions)

        if not initialized then
            return false,
                "Registry initialization error: " ..
                tostring(initResult)
        end
    end

    Mainframe.services.registry = true

    print("[MAINFRAME] Ranger Registry ready.")
    return true
end

--========================================================
-- LOAD PERSONNEL MANAGEMENT
--========================================================

function Mainframe.loadPersonnel()
    print("[MAINFRAME] Loading Personnel Management...")

    local success, result = pcall(dofile, "personnel.lua")

    if not success then
        return false, "Personnel error: " .. tostring(result)
    end

    if type(result) ~= "table" then
        return false, "Personnel module did not return a table"
    end

    Mainframe.Personnel = result

    print("[MAINFRAME] Personnel Management ready.")
    return true
end

--========================================================
-- LOAD NETWORK
--========================================================

function Mainframe.loadNetwork()
    print("[MAINFRAME] Loading EDCN network...")

    local success, result = pcall(dofile, "network.lua")

    if not success then
        return false, "Network error: " .. tostring(result)
    end

    if type(result) ~= "table" then
        return false, "Network module did not return a table"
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
        Mainframe.loadNetwork
    }

    for _, step in ipairs(steps) do
        local success, result = step()

        if not success then
            print("")
            print("[MAINFRAME ERROR]")
            print(tostring(result))
            return false, result
        end
    end

    print("")
    print("[MAINFRAME] All services loaded.")
    print("")

    return true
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
    print("")

    for service, active in pairs(status.services) do
        print(
            service:upper() .. ": " ..
            (active and "READY" or "OFFLINE")
        )
    end

    print("==============================")
    print("")
end

--========================================================
-- START NETWORK SERVICE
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

    print("[MAINFRAME] Starting network service...")

    Mainframe.running = true

    local networkSuccess, networkResult =
        pcall(Mainframe.Network.start)

    Mainframe.running = false

    if not networkSuccess then
        print("[MAINFRAME ERROR] " .. tostring(networkResult))
        return false, networkResult
    end

    return true
end

return Mainframe
