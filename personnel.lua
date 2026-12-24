
-- Power Rangers: Earth Defenders
-- Personnel Management System v1
-- Requires database.lua and ranger_registry.lua

local DB = dofile("database.lua")
local Registry = dofile("ranger_registry.lua")

local Personnel = {}
local DATABASE = "rangers"

local function loadData()
    local data, err = DB.load(DATABASE)

    if type(data) ~= "table" then
        return nil, err or "Personnel database unavailable"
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

local function latestRecords(data)
    local latest = {}

    for _, record in ipairs(data.records) do
        if type(record.username) == "string" then
            latest[record.username] = record
        end
    end

    return latest
end

local function activeRecord(data, username)
    local latest = latestRecords(data)
    local record = latest[username]

    if record and record.status == "ACTIVE" then
        return record
    end

    return nil
end

local function actorRecord(data, username)
    if type(username) ~= "string" or username == "" then
        return nil, "A valid Minecraft username is required"
    end

    local record = activeRecord(data, username)

    if not record then
        return nil, "Active Ranger access required"
    end

    return record
end

local function isRedRanger(record)
    return record
        and record.status == "ACTIVE"
        and record.designation == "RED"
        and record.permission == "RED_RANGER"
end

local function isAdministrator(record)
    return record
        and record.status == "ACTIVE"
        and record.permission == "ADMINISTRATOR"
end

local function requireManagement(data, username)
    local actor, err = actorRecord(data, username)

    if not actor then
        return nil, err
    end

    if not isRedRanger(actor) and not isAdministrator(actor) then
        return nil, "Administrator or Red Ranger access required"
    end

    return actor
end

local function requireRed(data, username)
    local actor, err = actorRecord(data, username)

    if not actor then
        return nil, err
    end

    if not isRedRanger(actor) then
        return nil, "Red Ranger authorization required"
    end

    return actor
end

local function requireAdministrator(data, username)
    local actor, err = actorRecord(data, username)

    if not actor then
        return nil, err
    end

    if not isAdministrator(actor) then
        return nil, "Administrator authorization required"
    end

    return actor
end

local function sortedDesignations(positions)
    local order = {
        "RED",
        "BLUE",
        "BLACK",
        "YELLOW",
        "PINK"
    }

    local result = {}

    for _, designation in ipairs(order) do
        local position = positions[designation]

        if position then
            result[#result + 1] = {
                designation = designation,
                username = position.username,
                status = position.status or "VACANT",
                replacement_requires_approval =
                    position.replacement_requires_approval == true
            }
        end
    end

    return result
end

local function latestEligible(data)
    local latest = latestRecords(data)
    local result = {}

    for username, record in pairs(latest) do
        if record.status == "ELIGIBLE" then
            result[#result + 1] = {
                username = username,
                status = record.status,
                eligible_at = record.eligible_at
            }
        end
    end

    table.sort(result, function(a, b)
        return a.username:lower() < b.username:lower()
    end)

    return result
end

local function makeTimeline(data, username)
    local events = {}

    for _, record in ipairs(data.records) do
        if record.username == username then

            if record.eligible_at then
                events[#events + 1] = {
                    timestamp = record.eligible_at,
                    event = "CANDIDATE_ELIGIBLE",
                    designation = record.designation
                }
            end

            if record.registered_at then
                events[#events + 1] = {
                    timestamp = record.registered_at,
                    event = record.initial_appointment
                        and "INITIAL_RED_APPOINTMENT"
                        or "RANGER_REGISTERED",
                    designation = record.designation
                }
            end

            if record.approved_at then
                events[#events + 1] = {
                    timestamp = record.approved_at,
                    event = "REPLACEMENT_APPROVED",
                    designation = record.designation,
                    authorized_by = record.approved_by
                }
            end

            if record.removed_at then
                events[#events + 1] = {
                    timestamp = record.removed_at,
                    event = record.removal_reason or "RANGER_REMOVED",
                    designation = record.designation,
                    authorized_by = record.removed_by
                }
            end
        end
    end

    for _, entry in ipairs(data.audit_log) do
        if entry.new_username == username
        or entry.previous_username == username then

            events[#events + 1] = {
                timestamp = entry.timestamp,
                event = entry.action,
                designation = entry.designation,
                previous_username = entry.previous_username,
                new_username = entry.new_username,
                authorized_by = entry.authorized_by
            }
        end
    end

    table.sort(events, function(a, b)
        return (a.timestamp or 0) < (b.timestamp or 0)
    end)

    return events
end

local function findActiveDesignation(data, designation)
    local latest = latestRecords(data)

    for _, record in pairs(latest) do
        if record.status == "ACTIVE"
        and record.designation == designation then
            return record
        end
    end

    return nil
end

-- MONITOR DASHBOARD

function Personnel.getDashboard(username)
    local data, err = loadData()

    if not data then
        return nil, err
    end

    local actor, actorError = actorRecord(data, username)

    if not actor then
        return nil, actorError
    end

    local roster = sortedDesignations(data.positions)

    local activeCount = 0
    local vacantCount = 0

    for _, position in ipairs(roster) do
        if position.status == "ACTIVE" then
            activeCount = activeCount + 1
        else
            vacantCount = vacantCount + 1
        end
    end

    return {
        roster = roster,
        active_count = activeCount,
        vacant_count = vacantCount,
        eligible_count = #latestEligible(data)
    }
end

-- ACTIVE RANGER ROSTER

function Personnel.getRoster(username)
    local data, err = loadData()

    if not data then
        return nil, err
    end

    local actor, authError = requireManagement(data, username)

    if not actor then
        return nil, authError
    end

    return sortedDesignations(data.positions)
end

-- VACANT POSITIONS

function Personnel.getVacancies(username)
    local roster, err = Personnel.getRoster(username)

    if not roster then
        return nil, err
    end

    local result = {}

    for _, position in ipairs(roster) do
        if position.status ~= "ACTIVE" then
            result[#result + 1] = position
        end
    end

    return result
end

-- ELIGIBLE CANDIDATES

function Personnel.getEligibleCandidates(username)
    local data, err = loadData()

    if not data then
        return nil, err
    end

    local actor, authError = requireManagement(data, username)

    if not actor then
        return nil, authError
    end

    return latestEligible(data)
end

-- INDIVIDUAL PERSONNEL PROFILE
-- queryType: "username" or "designation"

function Personnel.getProfile(requestingUsername, query, queryType)
    local data, err = loadData()

    if not data then
        return nil, err
    end

    local actor, authError =
        requireManagement(data, requestingUsername)

    if not actor then
        return nil, authError
    end

    if type(query) ~= "string" or query == "" then
        return nil, "A search value is required"
    end

    local targetUsername

    if queryType == "username" then
        targetUsername = query

    elseif queryType == "designation" then
        local target = findActiveDesignation(data, query:upper())

        if target then
            targetUsername = target.username
        end

    else
        return nil, "Search type must be username or designation"
    end

    if not targetUsername then
        return nil, "Personnel profile not found"
    end

    local history = {}

    for _, record in ipairs(data.records) do
        if record.username == targetUsername then
            history[#history + 1] = record
        end
    end

    if #history == 0 then
        return nil, "Personnel profile not found"
    end

    local current = history[#history]

    return {
        username = targetUsername,
        current_designation = current.designation,
        current_status = current.status,
        permission = current.permission,
        communicator_access =
            current.communicator_access == true,
        records = history,
        timeline = makeTimeline(data, targetUsername)
    }
end

-- AUDIT LOG

function Personnel.getAuditLog(username)
    local data, err = loadData()

    if not data then
        return nil, err
    end

    local actor, authError = requireManagement(data, username)

    if not actor then
        return nil, authError
    end

    return data.audit_log
end

-- REPLACEMENT APPROVAL

function Personnel.approveReplacement(
    actorUsername,
    candidateUsername,
    designation,
    confirmed
)
    if confirmed ~= true then
        return false, "Confirmation required; no changes were made"
    end

    local data, err = loadData()

    if not data then
        return false, err
    end

    local actor, authError = requireRed(data, actorUsername)

    if not actor then
        return false, authError
    end

    return Registry.approveReplacement(
        candidateUsername,
        designation,
        actorUsername
    )
end

-- RANGER REMOVAL

function Personnel.removeRanger(
    actorUsername,
    targetUsername,
    reason,
    confirmed
)
    if confirmed ~= true then
        return false, "Confirmation required; no changes were made"
    end

    local data, err = loadData()

    if not data then
        return false, err
    end

    local actor, authError = requireRed(data, actorUsername)

    if not actor then
        return false, authError
    end

    if type(targetUsername) ~= "string"
    or targetUsername == "" then
        return false, "A target username is required"
    end

    if targetUsername == actorUsername then
        return false, "The Red Ranger cannot remove themselves"
    end

    local success, message =
        Registry.revoke(targetUsername, actorUsername)

    if not success then
        return false, message
    end

    local updated, loadError = loadData()

    if not updated then
        return false, loadError
    end

    local latest = latestRecords(updated)[targetUsername]

    if latest and latest.status == "REMOVED" then
        latest.removal_reason =
            reason or "REMOVED_BY_RED_RANGER"

        if not DB.save(DATABASE, updated) then
            return false,
                "Ranger removed, but reason could not be saved"
        end
    end

    return true, "Ranger membership revoked"
end

-- PERMISSION MANAGEMENT

function Personnel.changePermission(
    actorUsername,
    targetUsername,
    newPermission,
    confirmed
)
    if confirmed ~= true then
        return false, "Confirmation required; no changes were made"
    end

    local data, err = loadData()

    if not data then
        return false, err
    end

    local actor, authError =
        requireAdministrator(data, actorUsername)

    if not actor then
        return false, authError
    end

    if newPermission ~= "RANGER"
    and newPermission ~= "ADMINISTRATOR" then
        return false,
            "Administrators cannot assign RED_RANGER"
    end

    local target = activeRecord(data, targetUsername)

    if not target then
        return false, "Active Ranger not found"
    end

    if target.designation == "RED" then
        return false,
            "The Red Ranger permission cannot be changed here"
    end

    local oldPermission = target.permission

    local success, message = Registry.updatePermission(
        targetUsername,
        newPermission
    )

    if not success then
        return false, message
    end

    local savedData, loadError = loadData()

    if not savedData then
        return false, loadError
    end

    table.insert(savedData.audit_log, {
        action = "PERMISSION_CHANGED",
        username = targetUsername,
        previous_permission = oldPermission,
        new_permission = newPermission,
        authorized_by = actorUsername,
        timestamp = os.epoch("utc")
    })

    local saved, saveError = DB.save(DATABASE, savedData)

    if not saved then
        return false, saveError
    end

    return true, "Permission updated"
end

return Personnel
