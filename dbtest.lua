local DB = dofile("database.lua")

print("POWER RANGERS DATABASE TEST")
print("----------------------------")

if not DB then
    print("ERROR: Database manager failed to load.")
    return
end

print("Database manager loaded!")

local valid = DB.validateAll()

if valid then
    print("All databases are valid!")
    print("Creating backup...")

    local success, result = DB.backupLocal()

    if success then
        print("Backup created!")
    else
        print("Backup failed: " .. tostring(result))
    end
else
    print("Database validation failed!")
end

print("----------------------------")
print("TEST FINISHED")
