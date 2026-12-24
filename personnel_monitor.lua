
-- POWER RANGERS: EARTH DEFENDERS
-- UNIVERSAL PERSONNEL MONITOR
-- Multi-result search with pagination
-- CC: Tweaked

local Personnel = dofile("personnel.lua")
local DB = dofile("database.lua")

local USERNAME = "TestPlayer01"

local monitor
local monitorName
local width, height

local page = "HOME"
local buttons = {}

local searchText = ""
local searchMode = "username"
local searchResults = {}
local selectedProfile = nil
local searchPage = 1
local capsLock = true

-- MONITOR DETECTION

local function findMonitor()
    for _, name in ipairs(peripheral.getNames()) do
        if peripheral.getType(name) == "monitor" then
            return peripheral.wrap(name), name
        end
    end

    return nil, nil
end

local function connectMonitor()
    monitor, monitorName = findMonitor()

    if not monitor then
        error("No monitor connected.")
    end

    monitor.setTextScale(0.5)
    width, height = monitor.getSize()
    monitor.setBackgroundColor(colors.black)
    monitor.setTextColor(colors.white)
end

connectMonitor()

-- DISPLAY FUNCTIONS

local function clear()
    monitor.setBackgroundColor(colors.black)
    monitor.setTextColor(colors.white)
    monitor.clear()
    monitor.setCursorPos(1, 1)
end

local function center(y, value, color)
    local text = tostring(value)

    if y < 1 or y > height then
        return
    end

    monitor.setTextColor(color or colors.white)

    local x = math.max(1, math.floor((width - #text) / 2) + 1)

    monitor.setCursorPos(x, y)
    monitor.write(text:sub(1, width))
end

local function header(title)
    clear()

    monitor.setBackgroundColor(colors.blue)
    monitor.setTextColor(colors.white)

    for x = 1, width do
        monitor.setCursorPos(x, 1)
        monitor.write(" ")
    end

    center(1, "POWER RANGERS COMMAND CENTER", colors.white)

    monitor.setBackgroundColor(colors.black)
    center(3, title, colors.cyan)
end

-- BUTTON SYSTEM

local function button(x, y, w, label, action, color)
    if y < 1 or y > height or w < 1 then
        return
    end

    x = math.max(1, x)
    w = math.min(w, width - x + 1)

    if w < 1 then
        return
    end

    label = tostring(label):sub(1, w)

    monitor.setBackgroundColor(color or colors.blue)
    monitor.setTextColor(colors.white)
    monitor.setCursorPos(x, y)
    monitor.write(string.rep(" ", w))

    local textX = x + math.max(0, math.floor((w - #label) / 2))

    monitor.setCursorPos(textX, y)
    monitor.write(label)

    buttons[#buttons + 1] = {
        x1 = x,
        x2 = x + w - 1,
        y1 = y,
        y2 = y,
        action = action
    }

    monitor.setBackgroundColor(colors.black)
end

local function backButton()
    button(
        2,
        height - 1,
        math.min(12, width - 2),
        "< BACK",
        "HOME",
        colors.gray
    )
end

-- HOME DASHBOARD

local function drawHome()
    header("PERSONNEL MANAGEMENT")

    local data, err = Personnel.getDashboard(USERNAME)

    if not data then
        center(7, "ACCESS ERROR", colors.red)
        center(9, tostring(err), colors.red)
        return
    end

    center(5, "USER: " .. USERNAME, colors.lime)
    center(7, "ACTIVE RANGERS: " .. data.active_count, colors.lime)
    center(8, "VACANT POSITIONS: " .. data.vacant_count, colors.orange)
    center(9, "ELIGIBLE: " .. data.eligible_count, colors.cyan)

    local buttonWidth = math.max(1, math.floor((width - 6) / 2))
    local left = 2
    local right = left + buttonWidth + 2

    local rows = {
        {"RANGER ROSTER", "ROSTER"},
        {"VACANCIES", "VACANCIES"},
        {"CANDIDATES", "CANDIDATES"},
        {"PERSONNEL SEARCH", "SEARCH"},
        {"PERSONNEL HISTORY", "HISTORY"},
        {"REFRESH", "HOME"}
    }

    local startY = math.max(11, math.floor(height / 2) - 3)

    for i, item in ipairs(rows) do
        local column = (i - 1) % 2
        local row = math.floor((i - 1) / 2)

        local x = column == 0 and left or right
        local y = startY + row * 2

        if x + buttonWidth - 1 <= width then
            button(
                x,
                y,
                buttonWidth,
                item[1],
                item[2],
                item[2] == "HOME" and colors.green or colors.blue
            )
        end
    end

    center(height, "PERSONNEL SYSTEM ONLINE", colors.cyan)
end

-- RANGER ROSTER

local function drawRoster()
    header("ACTIVE RANGER ROSTER")

    local roster, err = Personnel.getRoster(USERNAME)

    if not roster then
        center(7, tostring(err), colors.red)
        backButton()
        return
    end

    local y = 6

    for _, position in ipairs(roster) do
        if y >= height - 2 then
            break
        end

        monitor.setCursorPos(2, y)
        monitor.setTextColor(colors.cyan)
        monitor.write(position.designation .. " RANGER")

        monitor.setCursorPos(math.floor(width / 2) + 1, y)

        if position.status == "ACTIVE" then
            monitor.setTextColor(colors.lime)
            monitor.write(
                tostring(position.username):sub(1, math.floor(width / 2))
            )
        else
            monitor.setTextColor(colors.orange)
            monitor.write("VACANT")
        end

        y = y + 2
    end

    backButton()
end

-- VACANCIES

local function drawVacancies()
    header("VACANT POSITIONS")

    local vacancies, err = Personnel.getVacancies(USERNAME)

    if not vacancies then
        center(7, tostring(err), colors.red)
        backButton()
        return
    end

    if #vacancies == 0 then
        center(9, "ALL POSITIONS FILLED", colors.lime)
    else
        for i, position in ipairs(vacancies) do
            local y = 5 + i * 2

            if y >= height - 2 then
                break
            end

            center(
                y,
                position.designation .. " - VACANT",
                colors.orange
            )
        end
    end

    backButton()
end

-- ELIGIBLE CANDIDATES

local function drawCandidates()
    header("ELIGIBLE CANDIDATES")

    local candidates, err =
        Personnel.getEligibleCandidates(USERNAME)

    if not candidates then
        center(7, tostring(err), colors.red)
        backButton()
        return
    end

    if #candidates == 0 then
        center(9, "NO ELIGIBLE CANDIDATES", colors.orange)
    else
        for i, candidate in ipairs(candidates) do
            local y = 5 + i * 2

            if y >= height - 2 then
                break
            end

            center(y, candidate.username, colors.lime)
        end
    end

    backButton()
end

-- MULTI-RESULT SEARCH

local function performSearch()
    searchResults = {}
    selectedProfile = nil
    searchPage = 1

    if searchText == "" then
        return
    end

    local data, err = DB.load("rangers")

    if type(data) ~= "table"
    or type(data.records) ~= "table" then
        print("Database error: " .. tostring(err))
        return
    end

    -- Collect unique usernames from the personnel database.

    local usernames = {}

    for _, record in ipairs(data.records) do
        if type(record.username) == "string" then
            usernames[record.username] = true
        end
    end

    local query = searchText:lower()

    -- Look up each profile through Personnel.
    -- The existing profile function checks management access.

    for username in pairs(usernames) do
        local profile = Personnel.getProfile(
            USERNAME,
            username,
            "username"
        )

        if profile then
            local matched = false

            if searchMode == "username" then
                matched = username:lower():find(
                    query, 1, true
                ) ~= nil

            elseif searchMode == "designation" then
                local designation =
                    tostring(profile.current_designation or "")

                matched = designation:lower():find(
                    query, 1, true
                ) ~= nil
            end

            if matched then
                searchResults[#searchResults + 1] = profile
            end
        end
    end

    table.sort(searchResults, function(a, b)
        return a.username:lower() < b.username:lower()
    end)
end

-- ON-SCREEN KEYBOARD

local function drawKeyboard()
    local keyboard = {
        {"1","2","3","4","5","6","7","8","9","0"},
        {"Q","W","E","R","T","Y","U","I","O","P"},
        {"A","S","D","F","G","H","J","K","L"},
        {"Z","X","C","V","B","N","M"}
    }

    local keyWidth = math.max(2, math.floor(width / 11))
    local startY = math.max(11, math.floor(height / 2))

    for row, keys in ipairs(keyboard) do
        local totalWidth = #keys * keyWidth
        local startX = math.max(
            1,
            math.floor((width - totalWidth) / 2)
        )

        for column, original in ipairs(keys) do
            local x = startX + (column - 1) * keyWidth
            local y = startY + (row - 1) * 2

            local character = original

            if row > 1 and not capsLock then
                character = string.lower(original)
            end

            button(
                x,
                y,
                keyWidth - 1,
                character,
                "KEY_" .. original,
                colors.blue
            )
        end
    end

    local actionY = startY + 8

    button(2, actionY, 7, "SPACE", "KEY_SPACE", colors.gray)
    button(10, actionY, 7, "DELETE", "KEY_DELETE", colors.orange)
    button(18, actionY, 7, "CLEAR", "KEY_CLEAR", colors.red)

    button(
        math.max(1, width - 10),
        actionY,
        9,
        "SEARCH",
        "KEY_SEARCH",
        colors.green
    )

    button(
        2,
        actionY + 1,
        12,
        capsLock and "CAPS: ON" or "CAPS: OFF",
        "KEY_CAPS",
        capsLock and colors.purple or colors.gray
    )
end

local function drawSearch()
    header("PERSONNEL SEARCH")

    center(5, "SEARCH FIELD", colors.cyan)
    center(7, "QUERY: " .. searchText, colors.white)

    button(
        2,
        9,
        16,
        "USERNAME",
        "MODE_USERNAME",
        searchMode == "username" and colors.green or colors.blue
    )

    button(
        20,
        9,
        17,
        "DESIGNATION",
        "MODE_DESIGNATION",
        searchMode == "designation" and colors.green or colors.blue
    )

    drawKeyboard()
    backButton()
end

-- PAGINATED SEARCH RESULTS

local function drawSearchResults()
    header("SEARCH RESULTS")

    local total = #searchResults
    local pageSize = 5
    local pages = math.max(1, math.ceil(total / pageSize))

    if total == 0 then
        center(8, "NO RESULTS FOUND", colors.orange)
        backButton()
        return
    end

    searchPage = math.max(1, math.min(searchPage, pages))

    center(5, "MATCHES: " .. total, colors.cyan)
    center(
        6,
        "PAGE " .. searchPage .. " / " .. pages,
        colors.white
    )

    local first = (searchPage - 1) * pageSize + 1
    local last = math.min(first + pageSize - 1, total)

    for i = first, last do
        local profile = searchResults[i]
        local y = 8 + (i - first) * 2

        local label = profile.username
            .. " - "
            .. tostring(profile.current_designation)

        button(
            2,
            y,
            width - 3,
            label,
            "PROFILE_" .. i,
            colors.green
        )
    end

    if searchPage > 1 then
        button(
            2,
            height - 3,
            10,
            "PREVIOUS",
            "PREV_PAGE",
            colors.blue
        )
    end

    if searchPage < pages then
        button(
            width - 11,
            height - 3,
            10,
            "NEXT",
            "NEXT_PAGE",
            colors.blue
        )
    end

    backButton()
end

-- PERSONNEL PROFILE

local function drawProfile()
    header("PERSONNEL PROFILE")

    if not selectedProfile then
        center(8, "PROFILE UNAVAILABLE", colors.red)
        backButton()
        return
    end

    center(
        6,
        "USERNAME: " .. selectedProfile.username,
        colors.white
    )

    center(
        8,
        "DESIGNATION: " ..
            tostring(selectedProfile.current_designation),
        colors.cyan
    )

    center(
        10,
        "STATUS: " ..
            tostring(selectedProfile.current_status),
        colors.lime
    )

    center(
        12,
        "PERMISSION: " ..
            tostring(selectedProfile.permission),
        colors.white
    )

    center(
        14,
        "COMMUNICATOR: " ..
            tostring(selectedProfile.communicator_access),
        colors.cyan
    )

    center(
        17,
        "RECORDS: " ..
            tostring(#selectedProfile.records),
        colors.white
    )

    backButton()
end

-- PERSONNEL HISTORY

local function drawHistory()
    header("PERSONNEL HISTORY")

    local history, err = Personnel.getAuditLog(USERNAME)

    if not history then
        center(7, tostring(err), colors.red)
        backButton()
        return
    end

    if #history == 0 then
        center(9, "NO HISTORY AVAILABLE", colors.orange)
    else
        local y = 5

        for i = #history, math.max(1, #history - 5), -1 do
            if y >= height - 2 then
                break
            end

            local entry = history[i]

            center(
                y,
                entry.action or "PERSONNEL EVENT",
                colors.cyan
            )

            center(
                y + 1,
                entry.username or entry.new_username or "Unknown"
            )

            y = y + 3
        end
    end

    backButton()
end

-- SCREEN ROUTER

local function draw()
    buttons = {}

    if page == "HOME" then
        drawHome()

    elseif page == "ROSTER" then
        drawRoster()

    elseif page == "VACANCIES" then
        drawVacancies()

    elseif page == "CANDIDATES" then
        drawCandidates()

    elseif page == "SEARCH" then
        drawSearch()

    elseif page == "SEARCH_RESULTS" then
        drawSearchResults()

    elseif page == "PROFILE" then
        drawProfile()

    elseif page == "HISTORY" then
        drawHistory()
    end
end

-- TOUCH HANDLING

local function handleClick(x, y)
    for _, b in ipairs(buttons) do
        if x >= b.x1 and x <= b.x2
        and y >= b.y1 and y <= b.y2 then

            local action = b.action

            if action == "HOME" then
                page = "HOME"

            elseif action == "ROSTER"
            or action == "VACANCIES"
            or action == "CANDIDATES"
            or action == "HISTORY" then
                page = action

            elseif action == "SEARCH" then
                searchText = ""
                searchMode = "username"
                searchResults = {}
                searchPage = 1
                capsLock = true
                page = "SEARCH"

            elseif action == "MODE_USERNAME" then
                searchMode = "username"

            elseif action == "MODE_DESIGNATION" then
                searchMode = "designation"

            elseif action == "NEXT_PAGE" then
                searchPage = searchPage + 1

            elseif action == "PREV_PAGE" then
                searchPage = math.max(1, searchPage - 1)

            elseif action == "KEY_CAPS" then
                capsLock = not capsLock

            elseif action == "KEY_SPACE" then
                searchText = searchText .. " "

            elseif action == "KEY_DELETE" then
                searchText = searchText:sub(1, -2)

            elseif action == "KEY_CLEAR" then
                searchText = ""

            elseif action == "KEY_SEARCH" then
                performSearch()
                searchPage = 1
                page = "SEARCH_RESULTS"

            elseif action:sub(1, 4) == "KEY_" then
                local key = action:sub(5)

                if key:match("^%d$") then
                    searchText = searchText .. key

                elseif capsLock then
                    searchText = searchText .. key

                else
                    searchText = searchText .. string.lower(key)
                end

            elseif action:sub(1, 8) == "PROFILE_" then
                local index = tonumber(action:sub(9))

                selectedProfile = searchResults[index]
                page = "PROFILE"
            end

            draw()
            return
        end
    end
end

-- MAIN LOOP

draw()

while true do
    local event, side, x, y = os.pullEvent()

    if event == "monitor_touch" and side == monitorName then
        handleClick(x, y)

    elseif event == "monitor_resize" then
        width, height = monitor.getSize()
        draw()

    elseif event == "peripheral_detach" then
        connectMonitor()
        draw()

    elseif event == "peripheral" then
        if peripheral.getType(side) == "monitor" then
            connectMonitor()
            draw()
        end
    end
end
