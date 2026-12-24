--========================================================
-- EARTH DEFENDERS
-- Facility Installation Script
--========================================================

local BASE_URL =
"https://raw.githubusercontent.com/morgantello0-arch/Earthsdefenders/main/"

local function download(file)
    print("")
    print("[INSTALLER] Downloading " .. file .. "...")

    local success = shell.run(
        "wget",
        BASE_URL .. file,
        file
    )

    if not success then
        error("Download failed: " .. file)
    end

    print("[INSTALLER] " .. file .. " downloaded.")
end

term.clear()
term.setCursorPos(1, 1)

print("EARTH DEFENDERS")
print("FACILITY INSTALLER")
print("------------------------------")

if not http then
    error("HTTP is unavailable. Check CC:Tweaked settings.")
end

download("network_config.lua")
download("facility_startup.lua")

print("")
print("------------------------------")
print("INSTALLATION COMPLETE")
print("Starting facility system...")
sleep(2)

dofile("facility_startup.lua")
