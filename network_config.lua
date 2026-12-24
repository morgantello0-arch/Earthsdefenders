
--========================================================
-- EARTH DEFENDERS COMMAND NETWORK
-- File: network_config.lua
-- Purpose: Mainframe identity and network configuration
--========================================================

local Config = {}

-- Mainframe identity
Config.MAINFRAME_NAME = "EARTH_DEFENDERS_MAINFRAME"
Config.DEVICE_LABEL = "ED_MAINFRAME_01"

-- Generate a unique ID from this computer's CC:T computer ID.
-- This remains consistent across restarts.
Config.NETWORK_ID = "EDCN-MF-" .. tostring(os.getComputerID())

-- Network identification
Config.NETWORK_NAME = "EARTH DEFENDERS COMMAND NETWORK"
Config.NETWORK_VERSION = "1.0"

-- Discovery protocols
Config.DISCOVERY_PROTOCOL = "EDCN_DISCOVERY_V1"
Config.FALLBACK_PROTOCOL = "EDCN_FIXED_CHANNEL_V1"
Config.MAIN_PROTOCOL = "EDCN_MAIN_V1"

-- Device communication protocols
Config.FACILITY_PROTOCOL = "EDCN_FACILITY_V1"
Config.ADMIN_PROTOCOL = "EDCN_ADMIN_V1"
Config.RANGER_PROTOCOL = "EDCN_RANGER_V1"

-- Network mode
Config.WIRED_ENABLED = true
Config.WIRELESS_ENABLED = false

-- Mainframe settings
Config.AUTO_DISCOVERY = true
Config.FIXED_CHANNEL_FALLBACK = true
Config.HEARTBEAT_INTERVAL = 10

-- Security settings
-- Passwords will be configured separately.
-- Never place real passwords in this file or GitHub.
Config.AUTHENTICATION_REQUIRED = true

-- Return the mainframe's readable identity.
function Config.getIdentity()
    local label = os.getComputerLabel()

    if not label or label == "" then
        label = Config.DEVICE_LABEL
    end

    return {
        name = Config.MAINFRAME_NAME,
        label = label,
        network_id = Config.NETWORK_ID,
        computer_id = os.getComputerID(),
        network = Config.NETWORK_NAME,
        version = Config.NETWORK_VERSION
    }
end

-- Find all attached wired modems.
function Config.findWiredModems()
    local found = {}

    for _, name in ipairs(peripheral.getNames()) do
        if peripheral.getType(name) == "modem" then
            local success, wireless = pcall(
                peripheral.call,
                name,
                "isWireless"
            )

            if success and wireless == false then
                table.insert(found, name)
            end
        end
    end

    return found
end

-- Open all detected wired modems for Rednet.
function Config.openWiredNetwork()
    local modems = Config.findWiredModems()
    local opened = {}

    for _, name in ipairs(modems) do
        if not rednet.isOpen(name) then
            local success = pcall(rednet.open, name)

            if success then
                table.insert(opened, name)
            end
        else
            table.insert(opened, name)
        end
    end

    return opened
end

-- Check whether at least one wired modem is available.
function Config.hasWiredNetwork()
    return #Config.findWiredModems() > 0
end

return Config
