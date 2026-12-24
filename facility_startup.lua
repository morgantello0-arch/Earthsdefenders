--========================================================
-- EARTH DEFENDERS
-- FACILITY STARTUP
--========================================================

local Config = dofile("network_config.lua")

local DISCOVERY_PROTOCOL = "EDCN_DISCOVERY_V1"
local MAIN_PROTOCOL = "EDCN_MAIN_V1"

local mainframeID = nil
local networkID = Config.NETWORK_ID

local function log(message)
    print("[FACILITY] " .. message)
end

--========================================================
-- OPEN NETWORK
--========================================================

log("Opening network...")

Config.openWiredNetwork()

if not rednet.isOpen() then
    error("No modem available. Check wired modem connection.")
end

log("Network opened.")

--========================================================
-- DISCOVER MAINFRAME
--========================================================

local function discoverMainframe()

    for attempt = 1, 5 do

        log("Searching for mainframe...")
        log("Attempt " .. attempt .. " of 5")

        rednet.broadcast({
            type = "DISCOVER_MAINFRAME",
            network_id = networkID
        }, DISCOVERY_PROTOCOL)

        local senderID, message =
            rednet.receive(DISCOVERY_PROTOCOL, 5)

        if senderID and type(message) == "table" then

            if message.type == "MAINFRAME_DISCOVERY_RESPONSE" then

                mainframeID = senderID

                log("Mainframe discovered!")
                log("Mainframe ID: " .. senderID)

                return true
            end
        end

        log("No response received.")
    end

    return false
end

--========================================================
-- REGISTER FACILITY
--========================================================

if not discoverMainframe() then
    error(
        "Mainframe discovery failed. " ..
        "Check that the mainframe is running."
    )
end

local computerID = os.getComputerID()
local computerLabel = os.getComputerLabel()

if not computerLabel or computerLabel == "" then
    computerLabel = "FACILITY_" .. computerID
end

log("Registering facility...")

rednet.send(mainframeID, {
    type = "DEVICE_REGISTER",
    network_id = networkID,
    computer_id = computerID,
    sender_name = computerLabel,
    device_type = "FACILITY"
}, MAIN_PROTOCOL)

log("Registration message sent.")

--========================================================
-- HEARTBEAT
--========================================================

log("Facility network active.")

while true do

    rednet.send(mainframeID, {
        type = "HEARTBEAT",
        network_id = networkID,
        computer_id = computerID,
        sender_name = computerLabel,
        device_type = "FACILITY"
    }, MAIN_PROTOCOL)

    sleep(20)
end--========================================================
-- EARTH DEFENDERS
-- FACILITY STARTUP
--========================================================

local Config = dofile("network_config.lua")

local DISCOVERY_PROTOCOL = "EDCN_DISCOVERY_V1"
local MAIN_PROTOCOL = "EDCN_MAIN_V1"

local mainframeID = nil
local networkID = Config.NETWORK_ID

local function log(message)
    print("[FACILITY] " .. message)
end

--========================================================
-- OPEN NETWORK
--========================================================

log("Opening network...")

Config.openWiredNetwork()

if not rednet.isOpen() then
    error("No modem available. Check wired modem connection.")
end

log("Network opened.")

--========================================================
-- DISCOVER MAINFRAME
--========================================================

local function discoverMainframe()

    for attempt = 1, 5 do

        log("Searching for mainframe...")
        log("Attempt " .. attempt .. " of 5")

        rednet.broadcast({
            type = "DISCOVER_MAINFRAME",
            network_id = networkID
        }, DISCOVERY_PROTOCOL)

        local senderID, message =
            rednet.receive(DISCOVERY_PROTOCOL, 5)

        if senderID and type(message) == "table" then

            if message.type == "MAINFRAME_DISCOVERY_RESPONSE" then

                mainframeID = senderID

                log("Mainframe discovered!")
                log("Mainframe ID: " .. senderID)

                return true
            end
        end

        log("No response received.")
    end

    return false
end

--========================================================
-- REGISTER FACILITY
--========================================================

if not discoverMainframe() then
    error(
        "Mainframe discovery failed. " ..
        "Check that the mainframe is running."
    )
end

local computerID = os.getComputerID()
local computerLabel = os.getComputerLabel()

if not computerLabel or computerLabel == "" then
    computerLabel = "FACILITY_" .. computerID
end

log("Registering facility...")

rednet.send(mainframeID, {
    type = "DEVICE_REGISTER",
    network_id = networkID,
    computer_id = computerID,
    sender_name = computerLabel,
    device_type = "FACILITY"
}, MAIN_PROTOCOL)

log("Registration message sent.")

--========================================================
-- HEARTBEAT
--========================================================

log("Facility network active.")

while true do

    rednet.send(mainframeID, {
        type = "HEARTBEAT",
        network_id = networkID,
        computer_id = computerID,
        sender_name = computerLabel,
        device_type = "FACILITY"
    }, MAIN_PROTOCOL)

    sleep(20)
end
