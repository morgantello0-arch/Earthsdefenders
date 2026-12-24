--========================================================
-- EARTH DEFENDERS COMMAND NETWORK
-- File: security.lua
-- Security Manager v1.1
--========================================================

local Security = {}

Security.version = "1.1"
Security.initialized = false
Security.data = nil

local DB = dofile("database.lua")

local LOCKOUT_ATTEMPTS = 3
local LOCKOUT_DURATION = 300000
local SESSION_TIMEOUT = 1800000 -- 30 minutes

--========================================================
-- UTILITIES
--========================================================

local function now()
    return os.epoch("utc")
end

local function newSalt()
    return tostring(os.getComputerID()) .. "-" ..
        tostring(now()) .. "-" ..
        tostring(math.random(100000, 999999))
end

-- Lightweight roleplay hash; NOT cryptographically secure.
local function hashPassword(password, salt)
    local value = 2166136261
    local input = salt .. password

    for i = 1, #input do
        value = (value * 33 + input:byte(i)) % 4294967296
    end

    return string.format("%08x", value)
end

local function ensureData()
    if not Security.data then
        return false, "Security database not loaded"
    end

    return true
end

local function findCredential(role)
    return Security.data.credentials[role]
end

local function save()
    return DB.save("security", {
        schema_version = 1,
        records = { Security.data }
    })
end

local function logEvent(event, computerID, details)
    table.insert(Security.data.logs, {
        event = event,
        computer_id = tostring(computerID or "LOCAL"),
        details = details or "",
        timestamp = now()
    })

    while #Security.data.logs > 500 do
        table.remove(Security.data.logs, 1)
    end
end

--========================================================
-- INITIALIZATION
--========================================================

function Security.initialize()
    local ok, err = DB.initialize()

    if not ok then
        return false, err
    end

    local database, loadError = DB.load("security")

    if not database then
        return false, loadError
    end

    if type(database.records[1]) == "table" then
        Security.data = database.records[1]
    else
        Security.data = {
            setup_complete = false,
            credentials = {},
            failed_attempts = {},
            lockouts = {},
            sessions = {},
            logs = {}
        }

        local saved, saveError = save()

        if not saved then
            return false, saveError
        end
    end

    Security.data.credentials =
        Security.data.credentials or {}

    Security.data.failed_attempts =
        Security.data.failed_attempts or {}

    Security.data.lockouts =
        Security.data.lockouts or {}

    Security.data.sessions =
        Security.data.sessions or {}

    Security.data.logs =
        Security.data.logs or {}

    Security.initialized = true

    return true, "Security Manager initialized"
end

--========================================================
-- PASSWORD SETUP
--========================================================

function Security.setupPassword(role, password)
    if not Security.initialized then
        return false, "Security Manager not initialized"
    end

    if Security.data.setup_complete then
        return false, "Initial setup already completed"
    end

    local allowed = {
        facility = true,
        administrator = true,
        ranger = true
    }

    if not allowed[role] then
        return false, "Invalid security role"
    end

    if type(password) ~= "string" or #password < 8 then
        return false, "Password must contain at least 8 characters"
    end

    local salt = newSalt()

    Security.data.credentials[role] = {
        salt = salt,
        password_hash = hashPassword(password, salt)
    }

    return save()
end

function Security.completeSetup()
    if not Security.initialized then
        return false, "Security Manager not initialized"
    end

    for _, role in ipairs({
        "facility",
        "administrator",
        "ranger"
    }) do
        if not findCredential(role) then
            return false, "Missing password for " .. role
        end
    end

    Security.data.setup_complete = true

    logEvent("INITIAL_SETUP_COMPLETED", "LOCAL")

    return save()
end

--========================================================
-- PRIVATE SETUP SCREEN
--========================================================

function Security.setupWizard()
    if not Security.initialized then
        return false, "Security Manager not initialized"
    end

    if Security.data.setup_complete then
        return false, "Setup has already been completed"
    end

    term.clear()
    term.setCursorPos(1, 1)

    print("================================")
    print(" EARTH DEFENDERS SECURITY SETUP")
    print("================================")
    print("")
    print("Create three shared passwords.")
    print("Minimum length: 8 characters.")
    print("")

    local roles = {
        {"facility", "Facility"},
        {"administrator", "Administrator"},
        {"ranger", "Ranger"}
    }

    for _, entry in ipairs(roles) do
        local role = entry[1]
        local label = entry[2]

        while true do
            print("")
            print(label .. " password:")
            local password = read("*")

            print("Confirm " .. label .. " password:")
            local confirmation = read("*")

            if password ~= confirmation then
                print("Passwords do not match.")
            elseif #password < 8 then
                print("Password must be at least 8 characters.")
            else
                local ok, err =
                    Security.setupPassword(role, password)

                if not ok then
                    print(tostring(err))
                    return false, err
                end

                print(label .. " password configured.")
                break
            end
        end
    end

    print("")
    print("Complete initial setup? (yes/no)")
    local answer = read()

    if answer:lower() ~= "yes" then
        return false, "Setup not completed"
    end

    local ok, err = Security.completeSetup()

    if not ok then
        return false, err
    end

    print("")
    print("SECURITY SETUP COMPLETE")

    return true
end

--========================================================
-- LOCKOUT MANAGEMENT
--========================================================

local function isLocked(computerID)
    local id = tostring(computerID)
    local expiration = Security.data.lockouts[id]

    if not expiration then
        return false
    end

    if now() < expiration then
        return true, expiration - now()
    end

    Security.data.lockouts[id] = nil
    Security.data.failed_attempts[id] = 0

    save()

    return false
end

function Security.getLockout(computerID)
    local locked, remaining = isLocked(computerID)

    return locked, remaining or 0
end

--========================================================
-- AUTHENTICATION
--========================================================

function Security.authenticate(role, password, computerID, username)
    if not Security.initialized then
        return false, "Security Manager not initialized"
    end

    if not Security.data.setup_complete then
        return false, "Security setup incomplete"
    end

    local allowed = {
        facility = true,
        administrator = true,
        ranger = true
    }

    if not allowed[role] then
        return false, "Invalid access role"
    end

    -- Validate Ranger identity.
    if role == "ranger" then
        if type(username) ~= "string" or username == "" then
            return false, "Ranger username required"
        end

        if type(Registry) ~= "table"
            or type(Registry.findByUsername) ~= "function" then
            return false, "Ranger Registry unavailable"
        end

        local ranger = Registry.findByUsername(username)

        if not ranger then
            return false, "Ranger not registered"
        end

        local status = string.lower(tostring(ranger.status or ""))

        if status ~= "active" then
            return false, "Ranger is not active"
        end
    end

    local id = tostring(computerID or "LOCAL")

    local locked, remaining = isLocked(id)

    if locked then
        return false,
            "Device locked. Remaining milliseconds: " ..
            tostring(remaining)
    end

    local credential = findCredential(role)

    if not credential then
        return false, "Credential not configured"
    end

    local supplied = hashPassword(
        tostring(password or ""),
        credential.salt
    )

    if supplied ~= credential.password_hash then
        Security.data.failed_attempts[id] =
            (Security.data.failed_attempts[id] or 0) + 1

        local attempts = Security.data.failed_attempts[id]

        logEvent("FAILED_LOGIN", id, role)

        if attempts >= LOCKOUT_ATTEMPTS then
            Security.data.lockouts[id] =
                now() + LOCKOUT_DURATION

            logEvent("DEVICE_LOCKED", id, role)
        end

        save()

        return false, "Invalid credentials"
    end

    Security.data.failed_attempts[id] = 0

    local currentTime = now()

    local session = {
        role = role,
        computer_id = id,
        username = username,
        created = currentTime,
        last_activity = currentTime,
        active = true
    }

    Security.data.sessions[id] = session

    logEvent("LOGIN_SUCCESS", id, role)

    local saved, saveError = save()

    if not saved then
        Security.data.sessions[id] = nil
        return false, saveError
    end

    return true, session
end

--========================================================
-- SESSION MANAGEMENT
--========================================================

function Security.getSession(computerID)
    if not Security.initialized then
        return nil
    end

    local id = tostring(computerID)
    local session = Security.data.sessions[id]

    if not session or not session.active then
        return nil
    end

    local currentTime = now()

    -- Support sessions created before this update.
    if not session.last_activity then
        session.last_activity = session.created or currentTime
    end

    -- Expire inactive sessions.
    if currentTime - session.last_activity >= SESSION_TIMEOUT then
        session.active = false
        session.ended = currentTime
        session.expired = true

        logEvent("SESSION_EXPIRED", id, session.role)

        save()

        return nil
    end

    -- Refresh inactivity timer.
    session.last_activity = currentTime

    save()

    return session
end

function Security.logout(computerID)
    if not Security.initialized then
        return false, "Security Manager not initialized"
    end

    local id = tostring(computerID)
    local session = Security.data.sessions[id]

    if not session or not session.active then
        return false, "No active session"
    end

    session.active = false
    session.ended = now()

    logEvent("LOGOUT", id, session.role)

    return save()
end

function Security.getSessionTimeout()
    return SESSION_TIMEOUT
end

--========================================================
-- OPERATOR PASSWORD RESET
--========================================================

function Security.operatorResetPassword(role, password)
    if os.getComputerID() ~= 0 then
        return false, "Operator reset restricted to mainframe ID 0"
    end

    if not Security.initialized then
        return false, "Security Manager not initialized"
    end

    if not Security.data.setup_complete then
        return false, "Initial setup incomplete"
    end

    local allowed = {
        facility = true,
        administrator = true,
        ranger = true
    }

    if not allowed[role] then
        return false, "Invalid security role"
    end

    if type(password) ~= "string" or #password < 8 then
        return false, "Password must contain at least 8 characters"
    end

    local salt = newSalt()

    Security.data.credentials[role] = {
        salt = salt,
        password_hash = hashPassword(password, salt)
    }

    logEvent("PASSWORD_RESET", 0, role)

    return save()
end

--========================================================
-- SECURITY LOG
--========================================================

function Security.getLogs()
    if not Security.initialized then
        return {}
    end

    return Security.data.logs
end

function Security.getStatus()
    if not Security.initialized then
        return {
            initialized = false
        }
    end

    return {
        initialized = true,
        setup_complete = Security.data.setup_complete,
        active_sessions = Security.data.sessions,
        locked_devices = Security.data.lockouts
    }
end

return Security
