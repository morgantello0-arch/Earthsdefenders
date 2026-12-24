
-- POWER RANGERS: EARTH DEFENDERS
-- PERSONNEL MANAGEMENT MONITOR
-- CC: Tweaked
-- Monitor: monitor_1
-- Resolution: 39x26

local Personnel = dofile("personnel.lua")

local MONITOR_NAME = "monitor_1"
local USERNAME = "TestPlayer01"

local monitor = peripheral.wrap(MONITOR_NAME)

if not monitor then
    error("Personnel monitor not found: " .. MONITOR_NAME)
end

local width, height = monitor.getSize()

monitor.setTextScale(0.5)
monitor.setBackgroundColor(colors.black)
monitor.setTextColor(colors.white)

local page = "HOME"
local searchQuery = ""

local function clear()
    monitor.setBackgroundColor(colors.black)
    monitor.setTextColor(colors.white)
    monitor.clear()
    monitor.setCursorPos(1, 1)
end

local function center(y, text, color)
    monitor.setTextColor(color or colors.white)
    local x = math.max(1, math.floor((width - #text) / 2) + 1)
    monitor.setCursorPos(x, y)
    monitor.write(text)
end

local function header(title)
    clear()

    monitor.setBackgroundColor(colors.blue)
    monitor.setTextColor(colors.white)
    monitor.setCursorPos(1, 1)
    monitor.write(string.rep(" ", width))

    center(1, "POWER RANGERS COMMAND CENTER", colors.white)
    center(3, title, colors.cyan)

    monitor.setBackgroundColor(colors.black)
end

local buttons = {}

local function button(x, y, w, label, action, color)
    color = color or colors.blue

    monitor.setBackgroundColor(color)
    monitor.setTextColor(colors.white)
    monitor.setCursorPos(x, y)
    monitor.write(string.rep(" ", w))

    local text = label
    local textX = x + math.max(0, math.floor((w - #text) / 2))

    monitor.setCursorPos(textX, y)
    monitor.write(text)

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
    button(2, height - 2, 12, "< BACK", "HOME", colors.gray)
end

local function getDashboard()
    return Personnel.getDashboard(USERNAME)
end

local function drawHome()
    header("PERSONNEL MANAGEMENT")

    local data, err = getDashboard()

    if not data then
        center(6, "ACCESS ERROR", colors.red)
        center(8, tostring(err), colors.red)
        return
    end

    center(5, "AUTHORIZED USER: " .. USERNAME, colors.lime)

    center(7, "ACTIVE RANGERS: " .. data.active_count, colors.lime)
    center(8, "VACANT POSITIONS: " .. data.vacant_count, colors.orange)
    center(9, "ELIGIBLE CANDIDATES: " .. data.eligible_count, colors.cyan)

    local left = 3
    local right = math.floor(width / 2) + 2
    local buttonWidth = math.floor((width - 8) / 2)

    button(left, 12, buttonWidth, "RANGER ROSTER", "ROSTER")
    button(right, 12, buttonWidth, "VACANCIES", "VACANCIES")

    button(left, 15, buttonWidth, "ELIGIBLE CANDIDATES", "CANDIDATES")
    button(right, 15, buttonWidth, "PERSONNEL SEARCH", "SEARCH")

    button(left, 18, buttonWidth, "PERSONNEL HISTORY", "HISTORY")
    button(right, 18, buttonWidth, "REFRESH", "HOME", colors.green)

    center(height - 1, "PERSONNEL SYSTEM ONLINE", colors.cyan)
end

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
        if y >= height - 4 then
            break
        end

        local status = position.status or "VACANT"
        local color = status == "ACTIVE" and colors.lime or colors.orange

        monitor.setCursorPos(3, y)
        monitor.setTextColor(colors.cyan)
        monitor.write(position.designation .. " RANGER")

        monitor.setCursorPos(22, y)
        monitor.setTextColor(color)

        if status == "ACTIVE" then
            monitor.write(tostring(position.username))
        else
            monitor.write("VACANT")
        end

        y = y + 2
    end

    backButton()
end

local function drawVacancies()
    header("VACANT POSITIONS")

    local vacancies, err = Personnel.getVacancies(USERNAME)

    if not vacancies then
        center(7, tostring(err), colors.red)
        backButton()
        return
    end

    if #vacancies == 0 then
        center(9, "ALL RANGER POSITIONS FILLED", colors.lime)
    else
        for i, position in ipairs(vacancies) do
            monitor.setCursorPos(4, 6 + i * 2)
            monitor.setTextColor(colors.orange)
            monitor.write(position.designation .. " RANGER - VACANT")
        end
    end

    backButton()
end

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
            if i > height - 9 then
                break
            end

            monitor.setCursorPos(4, 5 + i * 2)
            monitor.setTextColor(colors.lime)
            monitor.write(candidate.username)

            monitor.setCursorPos(25, 5 + i * 2)
            monitor.setTextColor(colors.cyan)
            monitor.write("ELIGIBLE")
        end
    end

    backButton()
end

local function drawSearch()
    header("PERSONNEL SEARCH")

    center(6, "Search using the terminal:", colors.white)
    center(8, "Enter a Minecraft username", colors.cyan)
    center(10, "or Ranger designation.", colors.cyan)

    button(4, 14, 30, "SEARCH IN TERMINAL", "TERMINAL_SEARCH")
    backButton()
end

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
        local startIndex = math.max(1, #history - 7)

        local y = 5

        for i = #history, startIndex, -1 do
            local entry = history[i]

            if y >= height - 3 then
                break
            end

            monitor.setCursorPos(2, y)
            monitor.setTextColor(colors.cyan)
            monitor.write(tostring(entry.action or "EVENT"))

            monitor.setCursorPos(2, y + 1)
            monitor.setTextColor(colors.white)
            monitor.write(tostring(entry.username or entry.new_username or "Unknown"))

            y = y + 3
        end
    end

    backButton()
end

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
    elseif page == "HISTORY" then
        drawHistory()
    end
end

local function handleClick(x, y)
    for _, b in ipairs(buttons) do
        if x >= b.x1 and x <= b.x2
        and y >= b.y1 and y <= b.y2 then

            if b.action == "TERMINAL_SEARCH" then
                page = "SEARCH"
                draw()

                print("Enter a username or designation:")
                local query = read()

                local profile, err =
                    Personnel.getProfile(USERNAME, query, "username")

                if not profile then
                    print("Search failed: " .. tostring(err))
                else
                    print("PROFILE FOUND")
                    print("Username: " .. profile.username)
                    print("Designation: " .. tostring(profile.current_designation))
                    print("Status: " .. tostring(profile.current_status))
                    print("Permission: " .. tostring(profile.permission))
                end

                print("Press ENTER to return to monitor.")
                read()

            else
                page = b.action
            end

            draw()
            return
        end
    end
end

draw()

while true do
    local event, side, x, y = os.pullEvent("monitor_touch")

    if side == MONITOR_NAME then
        handleClick(x, y)
    end
end
