
local DB = dofile("database.lua")

local Registry = {}

local DATABASE = "rangers"
local ID_FIELD = "username"

local VALID_DESIGNATIONS = {
    RED = true,
    BLUE = true,
    BLACK = true,
    YELLOW = true,
    PINK = true,
    GREEN = true
}

local function loadRangers()
    return DB.load(DATABASE) or {}
end

function Registry.register(username, designation, permission)
    if not username or username == "" then
        return false, "Missing username"
    end

    designation = string.upper(designation or "")
    permission = permission or "RANGER"

    if not VALID_DESIGNATIONS[designation] then
        return false, "Invalid designation"
    end

    local rangers = loadRangers()

    for _, ranger in ipairs(rangers) do
        if ranger.username == username then
            return false, "Username already registered"
        end

        if ranger.designation == designation
        and ranger.status == "ACTIVE" then
            return false, "Designation already occupied"
        end
    end

    local record = {
        username = username,
        designation = designation,
        status = "ACTIVE",
        permission = permission,
        communicator_access = true,
        registered_at = os.epoch("utc")
    }

    local success, result = DB.insert(
        DATABASE,
        record,
        ID_FIELD
    )

    if not success then
        return false, result
    end

    return true, "Ranger registered"
end

function Registry.findByUsername(username)
    local rangers = loadRangers()

    for _, ranger in ipairs(rangers) do
        if ranger.username == username then
            return ranger
        end
    end

    return nil
end

function Registry.findByDesignation(designation)
    local rangers = loadRangers()
    designation = string.upper(designation or "")

    for _, ranger in ipairs(rangers) do
        if ranger.designation == designation
        and ranger.status == "ACTIVE" then
            return ranger
        end
    end

    return nil
end

function Registry.hasCommunicatorAccess(username)
    local ranger = Registry.findByUsername(username)

    return ranger ~= nil
        and ranger.status == "ACTIVE"
        and ranger.communicator_access == true
end

function Registry.updatePermission(username, permission)
    local ranger = Registry.findByUsername(username)

    if not ranger then
        return false, "Ranger not found"
    end

    ranger.permission = permission

    return DB.update(
        DATABASE,
        username,
        ranger,
        ID_FIELD
    )
end

function Registry.revoke(username)
    local ranger = Registry.findByUsername(username)

    if not ranger then
        return false, "Ranger not found"
    end

    ranger.status = "REMOVED"
    ranger.communicator_access = false
    ranger.removed_at = os.epoch("utc")

    return DB.update(
        DATABASE,
        username,
        ranger,
        ID_FIELD
    )
end

function Registry.initializePositions()
    local data = DB.load(DATABASE)

    if type(data) ~= "table" then
        data = {}
    end

    if type(data.records) ~= "table" then
        data.records = {}
    end

    if type(data.positions) ~= "table" then
        data.positions = {}
    end

    local positions = {
        RED = "Tyrannosaurus",
        BLUE = "Triceratops",
        BLACK = "Mastodon",
        YELLOW = "Sabertooth Tiger",
        PINK = "Pterodactyl"
    }

    for designation, zord in pairs(positions) do
        if not data.positions[designation] then
            data.positions[designation] = {
                designation = designation,
                zord = zord,
                status = "VACANT",
                username = nil
            }
        end
    end

    return DB.save(DATABASE, data)
end

Registry.initializePositions()

return Registry
