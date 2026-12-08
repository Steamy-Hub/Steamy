-- @section:Config
local TELEMETRY_LOAD_URL = "https://steamy.xeismonium.my.id/v1/auth"
local TELEMETRY_ERROR_URL = "https://steamy.xeismonium.my.id/v1/telemetry/error"

local GAMES = {
    [9796898051] = {
        name = "Drill to Earth's Core",
        url = "https://raw.githubusercontent.com/Steamy-Hub/Steamy/refs/heads/main/Drill.lua",
        mirror = "https://steamy.xeismonium.my.id/v1/scripts/Drill.lua",
    },
    [10773416193] = {
        name = "Voxel Wars",
        url = "https://raw.githubusercontent.com/Steamy-Hub/Steamy/refs/heads/main/VoxelWar.lua",
        mirror = "https://steamy.xeismonium.my.id/v1/scripts/VoxelWar.lua",
    },
    [10774948213] = {
        name = "Zombie Castle Defense",
        url = "https://raw.githubusercontent.com/Steamy-Hub/Steamy/refs/heads/main/ZombieCastleDefense.lua",
        mirror = "https://steamy.xeismonium.my.id/v1/scripts/ZombieCastleDefense.lua",
    },
    [2239430935] = {
        name = "Blair",
        url = "https://raw.githubusercontent.com/Steamy-Hub/Steamy/refs/heads/main/blair.lua",
        mirror = "https://steamy.xeismonium.my.id/v1/scripts/blair.lua",
    },
}

local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")
local RbxAnalyticsService = game:GetService("RbxAnalyticsService")

-- @section:Helpers
-- @fn:getHttpRequestFunc
local function getHttpRequestFunc()
    -- selene: allow(undefined_variable)
    local req = request
        or http_request
        or (type(http) == "table" and http.request)
        or (type(syn) == "table" and syn.request)
        or (type(fluxus) == "table" and fluxus.request)
    return type(req) == "function" and req or nil
end

-- @fn:getExecutorName
local function getExecutorName()
    -- selene: allow(undefined_variable)
    if type(identifyexecutor) == "function" then
        -- selene: allow(undefined_variable)
        local ok, name, ver = pcall(identifyexecutor)
        if ok and type(name) == "string" and name ~= "" then
            if type(ver) == "string" and ver ~= "" and not name:find(ver, 1, true) then
                return name .. " " .. ver
            end
            return name
        end
    end
    -- selene: allow(undefined_variable)
    if type(getexecutorname) == "function" then
        -- selene: allow(undefined_variable)
        local ok, name = pcall(getexecutorname)
        if ok and type(name) == "string" and name ~= "" then
            return name
        end
    end
    return "Unknown"
end

-- @fn:getClientHwid
local function getClientHwid(lp)
    -- selene: allow(undefined_variable)
    if type(gethwid) == "function" then
        -- selene: allow(undefined_variable)
        local ok, id = pcall(gethwid)
        if ok and id and tostring(id) ~= "" then
            local trimmed = tostring(id):match("^%s*(.-)%s*$")
            if #trimmed >= 8 then
                return trimmed
            end
        end
    end

    local okClient, clientId = pcall(function()
        return RbxAnalyticsService:GetClientId()
    end)
    if okClient and clientId and tostring(clientId) ~= "" then
        local trimmed = tostring(clientId):match("^%s*(.-)%s*$")
        if #trimmed >= 8 then
            return trimmed
        end
    end

    return "STEAMY-USER-" .. tostring(lp and lp.UserId or 0)
end

-- @section:Telemetry
-- @fn:sendLoadTelemetry
local function sendLoadTelemetry()
    local httpReq = getHttpRequestFunc()
    if not httpReq then return end

    local lp = Players.LocalPlayer or Players.PlayerAdded:Wait()
    if not lp then return end

    local hwid = getClientHwid(lp)
    if type(hwid) ~= "string" or #hwid < 8 then return end

    local okEncode, body = pcall(function()
        return HttpService:JSONEncode({
            hwid = hwid,
            robloxId = lp.UserId,
            robloxName = lp.Name,
            executor = getExecutorName(),
        })
    end)
    if not okEncode or type(body) ~= "string" then return end

    pcall(httpReq, {
        Url = TELEMETRY_LOAD_URL,
        Method = "POST",
        Headers = { ["Content-Type"] = "application/json" },
        Body = body,
    })
end

-- @fn:sendErrorTelemetry
local function sendErrorTelemetry(scriptName, source, message, stack)
    local safeSource = tostring(source or "Loader")
    local safeMsg = tostring(message or "Unknown error"):sub(1, 580)
    warn(string.format("[Steamy %s] %s", safeSource, safeMsg))

    local httpReq = getHttpRequestFunc()
    if not httpReq then return end

    task.spawn(function()
        local lp = Players.LocalPlayer
        local okEncode, body = pcall(function()
            return HttpService:JSONEncode({
                script = tostring(scriptName or "Steamy Loader"):sub(1, 80),
                source = safeSource:sub(1, 80),
                message = safeMsg,
                stack = stack and tostring(stack):sub(1, 1450) or nil,
                userId = (lp and lp.UserId) or 0,
                username = (lp and lp.Name) or "Unknown",
                displayName = (lp and lp.DisplayName) or (lp and lp.Name) or "Unknown",
                executor = getExecutorName(),
                placeId = game.PlaceId,
                jobId = tostring(game.JobId or ""),
            })
        end)
        if not okEncode or type(body) ~= "string" then return end

        pcall(httpReq, {
            Url = TELEMETRY_ERROR_URL,
            Method = "POST",
            Headers = { ["Content-Type"] = "application/json" },
            Body = body,
        })
    end)
end

-- @section:Loader
if not game:IsLoaded() then
    game.Loaded:Wait()
end

if game.GameId == 0 then
    local deadline = os.clock() + 10
    while game.GameId == 0 and os.clock() < deadline do
        task.wait(0.1)
    end
end

if game.GameId == 0 then
    sendErrorTelemetry("Steamy Loader", "Loader (GameId)", "game.GameId remained 0 after 10s wait", "placeId=" .. tostring(game.PlaceId))
    return
end

local gameEntry = GAMES[game.GameId]
if not gameEntry then
    return
end

local function fetchScript(url)
    local okGet, resGet = pcall(function()
        return game:HttpGet(url)
    end)
    if okGet and type(resGet) == "string" and resGet ~= "" then
        return resGet, nil
    end
    local httpGetErr = not okGet and tostring(resGet) or ("empty(" .. typeof(resGet) .. ")")

    local reqFn = getHttpRequestFunc()
    if reqFn then
        local okReq, res = pcall(reqFn, { Url = url, Method = "GET" })
        if okReq and type(res) == "table" and type(res.Body) == "string" and res.Body ~= "" and (not res.StatusCode or (res.StatusCode >= 200 and res.StatusCode < 300)) then
            return res.Body, nil
        end
        local reqErr = okReq and ("status=" .. tostring(type(res) == "table" and res.StatusCode or typeof(res))) or tostring(res)
        return nil, "HttpGet=" .. httpGetErr .. " | Req=" .. reqErr
    end
    return nil, "HttpGet=" .. httpGetErr .. " | Req=no_request_fn"
end

local content, downloadErr = fetchScript(gameEntry.url)
if not content and gameEntry.mirror then
    local mirrorContent, mirrorErr = fetchScript(gameEntry.mirror)
    if mirrorContent then
        content = mirrorContent
        sendErrorTelemetry(gameEntry.name, "Loader (MirrorFallback)", "Primary failed (" .. tostring(downloadErr) .. "), loaded from mirror", "mirror=" .. gameEntry.mirror)
    else
        downloadErr = tostring(downloadErr) .. " || Mirror: " .. tostring(mirrorErr)
    end
end

if not content then
    sendErrorTelemetry(gameEntry.name, "Loader (Download)", "Download failed: " .. tostring(downloadErr), "url=" .. gameEntry.url)
    return
end

task.spawn(sendLoadTelemetry)

local fn, compileErr = loadstring(content)
if type(fn) ~= "function" then
    sendErrorTelemetry(gameEntry.name, "Loader (Compile)", "Compile failed: " .. tostring(compileErr or "unknown"), "bytes=" .. tostring(#content) .. " url=" .. gameEntry.url)
    return
end

local okRun, runErr = pcall(fn)
if not okRun then
    local errStr = tostring(runErr)
    local firstLine = errStr:match("^[^\r\n]+") or errStr
    sendErrorTelemetry(gameEntry.name, "Loader (Runtime)", firstLine, errStr)
end
