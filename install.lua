
-- EARTH DEFENDERS DIAGNOSTIC INSTALLER

local BASE_URL =
"https://raw.githubusercontent.com/YOUR_USERNAME/earth-defenders/main/"

local files = {
    "earthdefenders.lua"
}

term.clear()
term.setCursorPos(1, 1)

print("EARTH DEFENDERS INSTALLER")
print("-------------------------")

if not http then
    printError("HTTP API unavailable.")
    return
end

for _, file in ipairs(files) do
    local url = BASE_URL .. file

    print("Connecting to GitHub...")
    print(url)

    local response, err = http.get(url)

    if not response then
        printError("DOWNLOAD ERROR:")
        printError(tostring(err))
        print("")
        print("Check URL, HTTP settings and internet.")
        return
    end

    local status = response.getResponseCode()
    print("HTTP status: " .. tostring(status))

    if status ~= 200 then
        response.close()
        printError("GitHub returned an error.")
        return
    end

    local content = response.readAll()
    response.close()

    if not content or #content == 0 then
        printError("Downloaded file is empty.")
        return
    end

    local handle = fs.open(file, "w")

    if not handle then
        printError("Could not save " .. file)
        return
    end

    handle.write(content)
    handle.close()

    print(file .. " installed!")
end

local startup = fs.open("startup.lua", "w")

if not startup then
    printError("Could not create startup.lua")
    return
end

startup.write('shell.run("earthdefenders")\n')
startup.close()

print("")
print("INSTALLATION COMPLETE!")
print("Restarting in 5 seconds...")

sleep(5)
os.reboot()
