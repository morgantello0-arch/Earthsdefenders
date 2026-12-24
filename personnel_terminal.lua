-- POWER RANGERS: EARTH DEFENDERS
-- PERSONNEL MANAGEMENT TERMINAL
-- Requires database.lua, ranger_registry.lua,
-- and personnel.lua

local Personnel = dofile("personnel.lua")
local Registry = dofile("ranger_registry.lua")

local VERSION = "1.0"

local function line()
    print("--------------------------------")
end

local function pause()
    print("")
    print("Press ENTER to continue...")
    read()
end

local function header()
    term.clear()
    term.setCursorPos(1, 1)

    term.setTextColor(colors.cyan)
    print("POWER RANGERS")
    print("PERSONNEL MANAGEMENT")
    term.setTextColor(colors.white)

    line()
    print("VERSION " .. VERSION)
    line()
end

local function input(prompt)
    write(prompt .. ": ")
    return read()
end

local function confirm(message)
    print("")
    print(message)
    write("Confirm? (Y/N): ")

    local answer = read():upper()
    return answer == "Y"
end

local function showError(message)
    print("")
    term.setTextColor(colors.red)
    print("ERROR: " .. tostring(message))
    term.setTextColor(colors.white)
    pause()
end

local function showSuccess(message)
    print("")
    term.setTextColor(colors.lime)
    print(tostring(message))
    term.setTextColor(colors.white)
    pause()
end

local function authenticate()
    header()

    print("PERSONNEL AUTHENTICATION")
    line()

    local username = os.getComputerLabel()

    if not username or username == "" then
        username = input("Enter Minecraft username")
    else
        print("Computer label: " .. username)
    end

    local data, err = Personnel.getRoster(username)

    if not data then
        showError(err)
        return nil
    end

    return username
end

local function showRoster(username)
    header()
    print("ACTIVE RANGER ROSTER")
    line()

    local roster, err = Personnel.getRoster(username)

    if not roster then
        showError(err)
        return
    end

    for _, position in ipairs(roster) do
        local status = position.status or "VACANT"

        print("")
        print(position.designation .. " RANGER")

        if status == "ACTIVE" then
            print("Assigned to: " .. tostring(position.username))
            print("Status: ACTIVE")
        else
            print("Assigned to: NONE")
            print("Status: VACANT")
        end
    end

    pause()
end

local function showVacancies(username)
    header()
    print("VACANT POSITIONS")
    line()

    local vacancies, err = Personnel.getVacancies(username)

    if not vacancies then
        showError(err)
        return
    end

    if #vacancies == 0 then
        print("No vacant positions.")
    else
        for _, position in ipairs(vacancies) do
            print(position.designation .. " RANGER")
        end
    end

    pause()
end

local function showCandidates(username)
    header()
    print("ELIGIBLE CANDIDATES")
    line()

    local candidates, err =
        Personnel.getEligibleCandidates(username)

    if not candidates then
        showError(err)
        return
    end

    if #candidates == 0 then
        print("No eligible candidates.")
    else
        for _, candidate in ipairs(candidates) do
            print(candidate.username)
            print("Status: ELIGIBLE")
            print("")
        end
    end

    pause()
end

local function searchProfile(username)
    header()
    print("PERSONNEL PROFILE SEARCH")
    line()

    print("1. Search by Minecraft username")
    print("2. Search by Ranger designation")
    print("")

    local choice = input("Select option")

    local queryType

    if choice == "1" then
        queryType = "username"
    elseif choice == "2" then
        queryType = "designation"
    else
        return
    end

    local query = input("Enter search value")

    local profile, err =
        Personnel.getProfile(username, query, queryType)

    if not profile then
        showError(err)
        return
    end

    header()
    print("PERSONNEL PROFILE")
    line()

    print("Username: " .. profile.username)
    print("Designation: " .. tostring(profile.current_designation))
    print("Status: " .. tostring(profile.current_status))
    print("Permission: " .. tostring(profile.permission))
    print("Communicator: " ..
        tostring(profile.communicator_access))

    print("")
    print("RECORD HISTORY")
    line()

    for _, record in ipairs(profile.records) do
        print("Designation: " .. tostring(record.designation))
        print("Status: " .. tostring(record.status))
        print("Permission: " .. tostring(record.permission))
        print("")
    end

    pause()
end

local function showHistory(username)
    header()
    print("PERSONNEL AUDIT HISTORY")
    line()

    local history, err = Personnel.getAuditLog(username)

    if not history then
        showError(err)
        return
    end

    if #history == 0 then
        print("No personnel history available.")
    else
        for _, entry in ipairs(history) do
            print("Action: " .. tostring(entry.action))
            print("Username: " ..
                tostring(entry.username or entry.new_username))
            print("Authorized by: " ..
                tostring(entry.authorized_by))
            print("Time: " .. tostring(entry.timestamp))
            print("")
        end
    end

    pause()
end

local function approveReplacement(username)
    header()
    print("REPLACEMENT APPROVAL")
    line()

    local candidate = input("Candidate Minecraft username")
    local designation = input("Ranger designation"):upper()

    print("")
    print("Candidate: " .. candidate)
    print("Designation: " .. designation)

    if not confirm("Approve this replacement?") then
        print("Operation cancelled.")
        pause()
        return
    end

    local success, message =
        Personnel.approveReplacement(
            username,
            candidate,
            designation,
            true
        )

    if not success then
        showError(message)
        return
    end

    showSuccess(message)
end

local function removeRanger(username)
    header()
    print("RANGER REMOVAL")
    line()

    local target = input("Ranger Minecraft username")
    local reason = input("Reason for removal")

    print("")
    print("Target: " .. target)
    print("Reason: " .. reason)

    if not confirm("Permanently revoke this Ranger's access?") then
        print("Operation cancelled.")
        pause()
        return
    end

    local success, message =
        Personnel.removeRanger(
            username,
            target,
            reason,
            true
        )

    if not success then
        showError(message)
        return
    end

    showSuccess(message)
end

local function changePermission(username)
    header()
    print("PERMISSION MANAGEMENT")
    line()

    local target = input("Target Minecraft username")

    print("")
    print("Available permissions:")
    print("1. RANGER")
    print("2. ADMINISTRATOR")
    print("")

    local choice = input("Select permission")

    local permission

    if choice == "1" then
        permission = "RANGER"
    elseif choice == "2" then
        permission = "ADMINISTRATOR"
    else
        return
    end

    print("")
    print("Target: " .. target)
    print("New permission: " .. permission)

    if not confirm("Apply this permission change?") then
        print("Operation cancelled.")
        pause()
        return
    end

    local success, message =
        Personnel.changePermission(
            username,
            target,
            permission,
            true
        )

    if not success then
        showError(message)
        return
    end

    showSuccess(message)
end

local function mainMenu(username)
    while true do
        header()

        print("AUTHORIZED USER: " .. username)
        line()

        print("1. View Ranger roster")
        print("2. View vacant positions")
        print("3. View eligible candidates")
        print("4. Search personnel profiles")
        print("5. View personnel history")
        print("6. Approve replacements")
        print("7. Remove Rangers")
        print("8. Change permissions")
        print("9. Exit")

        line()

        local choice = input("Select option")

        if choice == "1" then
            showRoster(username)

        elseif choice == "2" then
            showVacancies(username)

        elseif choice == "3" then
            showCandidates(username)

        elseif choice == "4" then
            searchProfile(username)

        elseif choice == "5" then
            showHistory(username)

        elseif choice == "6" then
            approveReplacement(username)

        elseif choice == "7" then
            removeRanger(username)

        elseif choice == "8" then
            changePermission(username)

        elseif choice == "9" then
            break

        else
            showError("Invalid menu selection.")
        end
    end

    header()
    print("PERSONNEL TERMINAL CLOSED")
end

local username = authenticate()

if username then
    mainMenu(username)
end
