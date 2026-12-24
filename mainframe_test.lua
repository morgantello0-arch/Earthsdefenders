
--========================================================
-- EARTH DEFENDERS MAINFRAME DIAGNOSTICS
-- File: mainframe_test.lua
--========================================================

print("")
print("================================")
print(" EARTH DEFENDERS DIAGNOSTICS")
print("================================")

local function testFile(filename)
    if fs.exists(filename) then
        print("[OK] " .. filename)
        return true
    else
        print("[MISSING] " .. filename)
        return false
    end
end

local files = {
    "database.lua",
    "ranger_registry.lua",
    "personnel.lua",
    "personnel_monitor.lua",
    "network_config.lua",
    "network.lua",
    "mainframe.lua"
}

local allPresent = true

for _, filename in ipairs(files) do
    if not testFile(filename) then
        allPresent = false
    end
end

print("")

if not allPresent then
    print("DIAGNOSTIC RESULT: FILES MISSING")
    return
end

print("[OK] All required files found.")

print("")
print("Checking modem...")

local modemFound = false

for _, name in ipairs(peripheral.getNames()) do
    if peripheral.getType(name) == "modem" then
        local success, wireless = pcall(
            peripheral.call,
            name,
            "isWireless"
        )

        if success and wireless == false then
            print("[OK] Wired modem: " .. name)
            modemFound = true
        end
    end
end

if not modemFound then
    print("[WARNING] No wired modem detected.")
end

print("")
print("Checking computer identity...")
print("Computer ID: " .. os.getComputerID())
print("Computer label: " .. tostring(os.getComputerLabel()))

print("")
print("================================")

if allPresent and modemFound then
    print("DIAGNOSTIC RESULT: READY FOR TESTING")
else
    print("DIAGNOSTIC RESULT: CHECK WARNINGS")
end

print("================================")
