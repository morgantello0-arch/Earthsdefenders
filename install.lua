local monitor = peripheral.find("monitor")

if not monitor then
    error("No monitor connected!")
end

monitor.setTextScale(0.5)
monitor.setBackgroundColor(colors.black)
monitor.setTextColor(colors.white)
monitor.clear()

local function center(y, message, color)
    local width, height = monitor.getSize()
    monitor.setCursorPos(
        math.max(1, math.floor((width - #message) / 2) + 1),
        y
    )
    monitor.setTextColor(color)
    monitor.write(message)
end

local function display()
    monitor.clear()

    center(2, "EARTH DEFENDERS",
        colors.cyan)

    center(4, "COMMAND CENTER",
        colors.white)

    center(6, "GLOBAL MONITORING SYSTEM",
        colors.lightBlue)

    center(9, "RANGER STATUS: 5 / 5",
        colors.lime)

    center(11, "THREAT LEVEL: LOW",
        colors.green)

    center(14, "CURRENT MISSION",
        colors.yellow)

    center(16, "AWAITING ASSIGNMENTS",
        colors.white)
end

display()
