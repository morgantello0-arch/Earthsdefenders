-- Power Rangers: Earth Defenders
-- Database Manager v1 test
--
-- Place this beside database.lua, then run:
--   lua dbtest.lua

term.clear()
term.setCursorPos(1, 1)
print("POWER RANGERS")
print("DATABASE MANAGER TEST")
print("---------------------")

local ok, DB = pcall(dofile, "database.lua")
if not ok then
    print("LOAD ERROR:")
    print(tostring(DB))
    return
end

if not DB.initialized then
    print("INITIALIZATION FAILED:")
    print(tostring(DB.initMessage))
    return
end

print("Database initialized.")
print("Checking database files...")

local report = DB.validateAll()
local allValid = true

for name, result in pairs(report) do
    if result.valid then
        print("[OK] " .. name)
    else
        print("[ERROR] " .. name .. ": " .. result.message)
        allValid = false
    end
end

if allValid then
    print("Creating local backup...")
    local backupOK, backupMessage = DB.backupLocal()
    if backupOK then
        print("[OK] " .. backupMessage)
    else
        print("[ERROR] " .. tostring(backupMessage))
    end
else
    print("Backup skipped: fix database errors first.")
end

print("---------------------")
print("TEST COMPLETE")
