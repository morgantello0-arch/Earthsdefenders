
--========================================================
-- POWER RANGERS: EARTH DEFENDERS
-- CC: Tweaked Database Manager v1
-- File: database.lua
--========================================================

local DB = {}

DB.ROOT = "/earthdefenders"
DB.DATA_DIR = DB.ROOT .. "/data"
DB.BACKUP_DIR = DB.ROOT .. "/backups/local"
DB.SCHEMA_VERSION = 1

--========================================================
-- DATABASE REGISTRY
--========================================================

DB.DATABASES = {
    rangers = "rangers.json",
    settlements = "settlements.json",
    locations = "locations.json",
    threats = "threats.json",
    missions = "missions.json",
    messages = "messages.json",
    settings = "settings.json",
    security = "security.json"
}

--========================================================
-- DIRECTORY MANAGEMENT
--========================================================

local function ensureDirectory(path)
    if not fs.exists(path) then
        fs.makeDir(path)
    elseif not fs.isDir(path) then
        return false, path .. " exists but is not a directory"
    end

    return true
end

--========================================================
-- DATABASE PATH
--========================================================

local function databasePath(name)
    local filename = DB.DATABASES[name]

    if not filename then
        return nil, "Unknown database: " .. tostring(name)
    end

    return DB.DATA_DIR .. "/" .. filename
end

--========================================================
-- JSON READING
--========================================================

local function readJSON(path)
    if not fs.exists(path) then
        return nil, "File does not exist"
    end

    local handle, openError = fs.open(path, "r")

    if not handle then
        return nil, openError or "Could not open file"
    end

    local contents = handle.readAll()
    handle.close()

    local ok, result = pcall(
        textutils.unserializeJSON,
        contents
    )

    if not ok or type(result) ~= "table" then
        return nil, "Invalid JSON data"
    end

    return result
end

--========================================================
-- JSON WRITING
--========================================================

local function writeJSON(path, value)
    local encodedOK, encoded = pcall(
        textutils.serializeJSON,
        value
    )

    if not encodedOK or type(encoded) ~= "string" then
        return false, "Could not encode database as JSON"
    end

    local tempPath = path .. ".tmp"

    local handle, openError = fs.open(tempPath, "w")

    if not handle then
        return false, openError or "Could not open temporary file"
    end

    handle.write(encoded)
    handle.close()

    if fs.exists(path) then
        fs.delete(path)
    end

    local moved, moveError = pcall(
        fs.move,
        tempPath,
        path
    )

    if not moved then
        if fs.exists(tempPath) then
            fs.delete(tempPath)
        end

        return false, tostring(moveError)
    end

    return true
end

--========================================================
-- NEW DATABASE TEMPLATE
--========================================================

local function newDatabase()
    return {
        schema_version = DB.SCHEMA_VERSION,
        records = {}
    }
end

--========================================================
-- INITIALIZATION
--========================================================

function DB.initialize()

    local ok, err = ensureDirectory(DB.ROOT)

    if not ok then
        return false, err
    end

    ok, err = ensureDirectory(DB.DATA_DIR)

    if not ok then
        return false, err
    end

    ok, err = ensureDirectory(DB.BACKUP_DIR)

    if not ok then
        return false, err
    end

    for name in pairs(DB.DATABASES) do

        local path = databasePath(name)

        if not fs.exists(path) then

            local saved, saveError = writeJSON(
                path,
                newDatabase()
            )

            if not saved then
                return false,
                    "Could not create " ..
                    name .. ": " .. tostring(saveError)
            end

        else

            local data, readError = readJSON(path)

            if not data then
                return false,
                    name .. " database is unreadable: " ..
                    tostring(readError)
            end

            if type(data.records) ~= "table" then
                return false,
                    name .. " database has no valid records table"
            end

        end

    end

    return true, "Database system initialized"
end

--========================================================
-- LOAD DATABASE
--========================================================

function DB.load(name)

    local path, pathError = databasePath(name)

    if not path then
        return nil, pathError
    end

    local data, readError = readJSON(path)

    if not data then
        return nil, readError
    end

    if type(data.records) ~= "table" then
        return nil, "Database records are missing or invalid"
    end

    return data
end

--========================================================
-- SAVE DATABASE
--========================================================

function DB.save(name, data)

    local path, pathError = databasePath(name)

    if not path then
        return false, pathError
    end

    if type(data) ~= "table"
        or type(data.records) ~= "table" then

        return false,
            "Expected a database table with a records table"
    end

    data.schema_version = DB.SCHEMA_VERSION

    return writeJSON(path, data)
end

--========================================================
-- LIST RECORDS
--========================================================

function DB.list(name)

    local data, err = DB.load(name)

    if not data then
        return nil, err
    end

    return data.records
end

--========================================================
-- FIND RECORD
--========================================================

function DB.find(name, id, idField)

    idField = idField or "id"

    local records, err = DB.list(name)

    if not records then
        return nil, err
    end

    for index, record in ipairs(records) do

        if record[idField] == id then
            return record, index
        end

    end

    return nil, "Record not found"
end

--========================================================
-- INSERT RECORD
--========================================================

function DB.insert(name, record, idField)

    idField = idField or "id"

    if type(record) ~= "table" then
        return false, "Record must be a table"
    end

    if record[idField] == nil then
        return false,
            "Record is missing its " .. idField .. " field"
    end

    local data, err = DB.load(name)

    if not data then
        return false, err
    end

    for _, existing in ipairs(data.records) do

        if existing[idField] == record[idField] then
            return false,
                "A record with that ID already exists"
        end

    end

    table.insert(data.records, record)

    return DB.save(name, data)
end

--========================================================
-- UPDATE RECORD
--========================================================

function DB.update(name, id, changes, idField)

    idField = idField or "id"

    if type(changes) ~= "table" then
        return false, "Changes must be a table"
    end

    local data, err = DB.load(name)

    if not data then
        return false, err
    end

    for _, record in ipairs(data.records) do

        if record[idField] == id then

            for key, value in pairs(changes) do

                if key ~= idField then
                    record[key] = value
                end

            end

            return DB.save(name, data)
        end

    end

    return false, "Record not found"
end

--========================================================
-- REMOVE RECORD
--========================================================

function DB.remove(name, id, idField)

    idField = idField or "id"

    local data, err = DB.load(name)

    if not data then
        return false, err
    end

    for index, record in ipairs(data.records) do

        if record[idField] == id then

            table.remove(data.records, index)

            return DB.save(name, data)
        end

    end

    return false, "Record not found"
end

--========================================================
-- BACKUP MANAGEMENT
--========================================================

local function backupFolderName()

    local day = os.day and os.day() or 0
    local time = os.time and os.time() or 0

    local ticks = math.floor(time * 10000)

    return "day-" .. tostring(day) ..
        "-time-" .. tostring(ticks)
end

local function pruneBackups(keepCount)

    keepCount = keepCount or 10

    local folders = fs.list(DB.BACKUP_DIR)

    table.sort(folders)

    while #folders > keepCount do

        local oldest = table.remove(folders, 1)

        fs.delete(DB.BACKUP_DIR .. "/" .. oldest)

    end
end

--========================================================
-- CREATE LOCAL BACKUP
--========================================================

function DB.backupLocal()

    local ok, err = ensureDirectory(DB.BACKUP_DIR)

    if not ok then
        return false, err
    end

    local folder = DB.BACKUP_DIR ..
        "/" .. backupFolderName()

    if fs.exists(folder) then

        folder = folder .. "-" ..
            tostring(math.random(1000, 9999))

    end

    fs.makeDir(folder)

    for name, filename in pairs(DB.DATABASES) do

        local source = DB.DATA_DIR .. "/" .. filename

        if fs.exists(source) then

            local copied, copyError = pcall(
                fs.copy,
                source,
                folder .. "/" .. filename
            )

            if not copied then

                fs.delete(folder)

                return false,
                    "Backup failed for " ..
                    name .. ": " .. tostring(copyError)

            end

        end

    end

    pruneBackups(10)

    return true,
        "Local backup created: " .. folder
end

--========================================================
-- VALIDATE ALL DATABASES
--========================================================

function DB.validateAll()

    local report = {}

    for name in pairs(DB.DATABASES) do

        local data, err = DB.load(name)

        report[name] = {
            valid = data ~= nil,
            message = data and "OK" or tostring(err)
        }

    end

    return report
end

--========================================================
-- AUTOMATIC INITIALIZATION
--========================================================

local initialized, initMessage = DB.initialize()

DB.initialized = initialized
DB.initMessage = initMessage

return DB
