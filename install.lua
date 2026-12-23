
-- ==========================================
-- POWER RANGERS: EARTH DEFENDERS
-- COMMAND CENTER INSTALLER
-- ==========================================

local BASE_URL =
"https://raw.githubusercontent.com/morgantello0-arch/earth-defenders/main/"

local files = {
    "earthdefenders.lua"
}

term.clear()
term.setCursorPos(1, 1)

print("================================")
print("   EARTH DEFENDERS INSTALLER")
print("================================")
print("")

if not http then
    print("ERROR: HTTP is disabled!")
    return
end

print("Checking Command Center...")

for _, file in ipairs(files) do
    print("Downloading " .. file .. "...")

    local response, err = http.get(BASE_URL .. file)

    if not response then
        print("Download failed: " .. tostring(err))
        return
    end

    local content = response.readAll()
    response.close()

    local handle = fs.open(file, "w")
    handle.write(content)
    handle.close()

    print(file .. " installed!")
end

-- Create automatic startup
local startup = fs.open("startup.lua", "w")

startup.write([[
shell.run("earthdefenders")
]])

startup.close()

print("")
print("================================")
print(" INSTALLATION COMPLETE!")
print("================================")
print("")
print("Restarting in 5 seconds...")

sleep(5)
os.reboot()
