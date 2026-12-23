local DB = dofile("database.lua")

local Registry = {}
local DATABASE = "rangers"

local POSITIONS = {
    RED = {
        designation = "RED",
        zord = "Tyrannosaurus"
    },
    BLUE = {
        designation = "BLUE",
        zord = "Triceratops"
    },
    BLACK = {
        designation = "BLACK",
        zord = "Mastodon"
    },
    YELLOW = {
        designation = "YELLOW",
        zord = "Sabertooth Tiger"
    },
    PINK = {
        designation = "PINK",
        zord = "Pterodactyl"
    }
}

local function timestamp()
    return os.epoch("utc")
end

local function loadData()
    local data = DB.load(DATABASE)

    if type(data) ~= "table" then
        return nil
    end

    if type(data.records) ~= "table" then
        data.records = {}
    end

    if type(data.positions) ~= "table" then
        data.positions = {}
    end

    if type(data.audit_log) ~= "table" then
        data.audit_log = {}
    end

    return data
end

local function findRecord(data, username)
    for i = #data.records, 1, -1 do
        local ranger = data.records[i]

        if ranger.username == username then
            return ranger
        end
    end

    return nil
end

local function findActiveRecord(data, username)
    local ranger = findRecord(data, username)

    if ranger and ranger.status == "ACTIVE" then
        return ranger
    end

    return nil
end

local function addAudit(data, action, designation,
    previousUsername, newUsername, authorizedBy)

    table.insert(data.audit_log, {
        action = action,
        designation = designation,
        previous_username = previousUsername,
        new_username = newUsername,
        authorized_by = authorizedBy,
        timestamp = timestamp()
    })
end

local function saveData(data)
    return DB.save(DATABASE, data)
end

local function hashUsername(username)
    local hash = 5381

    for i = 1, #username do
        hash = (hash * 33 + string.byte(username, i)) % 2147483647
    end

    return hash
end

-- INITIALIZE RANGER POSITIONS

function Registry.initializePositions()
    local data = loadData()

    if not data then
        return false, "Database unavailable"
    end

    for designation, info in pairs(POSITIONS) do
        if not data.positions[designation] then
            data.positions[designation] = {
                designation = designation,
                zord = info.zord,
                status = "VACANT",
                username = nil,
                replacement_requires_approval = false
            }
        end
    end

    -- Reconcile existing active Ranger records.
    for _, ranger in ipairs(data.records) do
        if ranger.status == "ACTIVE"
        and POSITIONS[ranger.designation] then

            local position = data.positions[ranger.designation]

            if not position.username
            or position.username == ranger.username then
                position.status = "ACTIVE"
                position.username = ranger.username
            end
        end
    end

    return saveData(data)
end

-- FIND RANGERS

function Registry.findByUsername(username)
    local data = loadData()
    if not data then return nil end

    return findRecord(data, username)
end

function Registry.findByDesignation(designation)
    local data = loadData()
    if not data then return nil end

    for _, ranger in ipairs(data.records) do
        if ranger.designation == designation
        and ranger.status == "ACTIVE" then
            return ranger
        end
    end

    return nil
end

function Registry.hasCommunicatorAccess(username)
    local data = loadData()
    if not data then return false end

    local ranger = findActiveRecord(data, username)

    return ranger ~= nil
        and ranger.communicator_access == true
end

-- QUEST ELIGIBILITY

function Registry.markEligible(username)
    if type(username) ~= "string" or username == "" then
        return false, "Invalid username"
    end

    local data = loadData()
    if not data then
        return false, "Database unavailable"
    end

    local previous = findRecord(data, username)

    if previous and previous.status ~= "REMOVED" then
        return false, "Username already registered or eligible"
    end

    table.insert(data.records, {
        username = username,
        designation = nil,
        permission = "RANGER",
        status = "ELIGIBLE",
        communicator_access = false,
        eligible_at = timestamp()
    })

    addAudit(
        data,
        "CANDIDATE_ELIGIBLE",
        previous and previous.designation or nil,
        nil,
        username,
        "FTB_QUESTS"
    )

    return saveData(data)
end

-- NORMAL REGISTRATION


function Registry.register(username, designation, permission)
    local data = loadData()
    if not data then return false, "Database unavailable" end

    if type(username) ~= "string" or username == "" then
        return false, "Invalid username"
    end

    if not POSITIONS[designation] then
        return false, "Invalid designation"
    end

    local previous = findRecord(data, username)

    if previous and previous.status ~= "REMOVED" then
        return false, "Username already registered"
    end

    local position = data.positions[designation]

    if not position or position.status ~= "VACANT" then
        return false, "Position unavailable"
    end

    if position.replacement_requires_approval == true then
        return false, "Red Ranger approval required"
    end

    table.insert(data.records, {
        username = username,
        designation = designation,
        permission = permission or "RANGER",
        status = "ACTIVE",
        communicator_access = true,
        registered_at = timestamp()
    })

    position.status = "ACTIVE"
    position.username = username

    addAudit(
        data,
        "RANGER_REGISTERED",
        designation,
        previous and previous.designation or nil,
        username,
        "REGISTRY"
    )

    return saveData(data)
end


-- RANDOM ASSIGNMENT

function Registry.assignRandom(username)
    local data = loadData()
    if not data then return false, "Database unavailable" end

    if type(username) ~= "string" or username == "" then
        return false, "Invalid username"
    end

    if findRecord(data, username) then
        return false, "Username already registered"
    end

    local available = {}

    for designation, position in pairs(data.positions) do
        if POSITIONS[designation]
        and position.status == "VACANT"
        and position.replacement_requires_approval ~= true then
            table.insert(available, designation)
        end
    end

    table.sort(available)

    if #available == 0 then
        return false, "No available Ranger positions"
    end

    local index = (hashUsername(username) % #available) + 1
    local selected = available[index]
    local position = data.positions[selected]

    table.insert(data.records, {
        username = username,
        designation = selected,
        permission = "RANGER",
        status = "ACTIVE",
        communicator_access = true,
        registered_at = timestamp()
    })

    position.status = "ACTIVE"
    position.username = username

    addAudit(
        data,
        "RANGER_ASSIGNED",
        selected,
        nil,
        username,
        "RANDOM_REGISTRY"
    )

    local success, err = saveData(data)

    if not success then
        return false, err or "Database save failed"
    end

    return true, selected
end

-- RED RANGER AUTHORIZATION

local function isActiveRedRanger(data, username)
    local actor = findActiveRecord(data, username)

    return actor ~= nil
        and actor.designation == "RED"
end

-- REMOVE A RANGER

function Registry.revoke(targetUsername, actorUsername)
    local data = loadData()
    if not data then return false, "Database unavailable" end

    if not isActiveRedRanger(data, actorUsername) then
        return false, "Red Ranger authorization required"
    end

    if targetUsername == actorUsername then
        return false, "Use resignation instead"
    end

    local target = findActiveRecord(data, targetUsername)

    if not target then
        return false, "Target Ranger not found or inactive"
    end

    local position = data.positions[target.designation]

    if not position
    or position.username ~= targetUsername then
        return false, "Position ownership mismatch"
    end

    local designation = target.designation

    target.status = "REMOVED"
    target.communicator_access = false
    target.removed_at = timestamp()
    target.removal_reason = "REMOVED_BY_RED_RANGER"
    target.removed_by = actorUsername

    position.status = "VACANT"
    position.username = nil
    position.replacement_requires_approval = true

    addAudit(
        data,
        "RANGER_REMOVED",
        designation,
        targetUsername,
        nil,
        actorUsername
    )

    return saveData(data)
end

-- VOLUNTARY RESIGNATION

function Registry.resign(username)
    local data = loadData()
    if not data then return false, "Database unavailable" end

    local target = findActiveRecord(data, username)

    if not target then
        return false, "Active Ranger not found"
    end

    local designation = target.designation
    local position = data.positions[designation]

    if not position
    or position.username ~= username then
        return false, "Position ownership mismatch"
    end

    target.status = "REMOVED"
    target.communicator_access = false
    target.removed_at = timestamp()
    target.removal_reason = "RESIGNED"

    position.status = "VACANT"
    position.username = nil

    -- Red's vacancy can be filled automatically.
    position.replacement_requires_approval =
        designation ~= "RED"

    addAudit(
        data,
        "RANGER_RESIGNED",
        designation,
        username,
        nil,
        username
    )

    return saveData(data)
end

-- APPROVE A REPLACEMENT

function Registry.approveReplacement(
    username,
    designation,
    actorUsername
)
    local data = loadData()
    if not data then return false, "Database unavailable" end

    if not isActiveRedRanger(data, actorUsername) then
        return false, "Red Ranger authorization required"
    end

    if not POSITIONS[designation] then
        return false, "Invalid designation"
    end

    if username == actorUsername then
        return false, "Cannot replace yourself"
    end

    local candidate = findRecord(data, username)

    if not candidate or candidate.status ~= "ELIGIBLE" then
        return false, "Candidate must complete registration quest"
    end

    local position = data.positions[designation]

    if not position or position.status ~= "VACANT" then
        return false, "Position is not vacant"
    end

    if position.replacement_requires_approval ~= true then
        return false, "Position does not require approval"
    end

    local previousUsername = nil

    candidate.designation = designation
    candidate.status = "ACTIVE"
    candidate.permission = "RANGER"
    candidate.communicator_access = true
    candidate.registered_at = timestamp()
    candidate.approved_by = actorUsername
    candidate.approved_at = timestamp()

    position.status = "ACTIVE"
    position.username = username
    position.replacement_requires_approval = false

    addAudit(
        data,
        "REPLACEMENT_APPROVED",
        designation,
        previousUsername,
        username,
        actorUsername
    )

    return saveData(data)
end

-- PERMISSION MANAGEMENT

function Registry.updatePermission(username, permission)
    local data = loadData()
    if not data then return false, "Database unavailable" end

    local ranger = findActiveRecord(data, username)

    if not ranger then
        return false, "Active Ranger not found"
    end

    local allowed = {
        RANGER = true,
        ADMINISTRATOR = true,
        RED_RANGER = true
    }

    if not allowed[permission] then
        return false, "Invalid permission"
    end

    ranger.permission = permission

    return saveData(data)
end

-- PERSONNEL AUDIT LOG

function Registry.getAuditLog(requestingUsername)
    local data = loadData()
    if not data then return nil, "Database unavailable" end

    if not findActiveRecord(data, requestingUsername) then
        return nil, "Active Ranger access required"
    end

    return data.audit_log
end


function Registry.initializeFirstRedRanger(username)
    local data = loadData()
    if not data then return false, "Database unavailable" end

    if type(username) ~= "string" or username == "" then
        return false, "Invalid username"
    end

    local position = data.positions.RED

    if not position or position.status ~= "VACANT" then
        return false, "Red position is not vacant"
    end

    if isActiveRedRanger(data, username) then
        return false, "Already an active Red Ranger"
    end

   local candidate = findRecord(data, username)

if not candidate or candidate.status ~= "ELIGIBLE" then
    return false, "Candidate must complete registration quest"
end

    table.insert(data.records, {
        username = username,
        designation = "RED",
        permission = "RED_RANGER",
        status = "ACTIVE",
        communicator_access = true,
        registered_at = timestamp(),
        initial_appointment = true
    })

    position.status = "ACTIVE"
    position.username = username
    position.replacement_requires_approval = false

    addAudit(
        data,
        "FIRST_RED_RANGER_APPOINTED",
        "RED",
        previous and previous.designation or nil,
        username,
        "INITIAL_SETUP"
    )

    return saveData(data)
end
Registry.initializePositions()
return Registry
