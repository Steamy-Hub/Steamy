-- @section:Config
local LOADER_VERSION = "v1.1.0" -- bump on every loader release
local TELEMETRY_LOAD_URL = "https://steamy.xeismonium.my.id/v1/auth"
local TELEMETRY_ERROR_URL = "https://steamy.xeismonium.my.id/v1/telemetry/error"

local GAMES = {
    [9796898051] = {
        name = "Drill to Earth's Core",
        url = "https://steamy.xeismonium.my.id/v1/scripts/Drill.lua",
        mirror = "https://raw.githubusercontent.com/Steamy-Hub/Steamy/refs/heads/main/Drill.lua",
    },
    [10773416193] = {
        name = "Voxel Wars",
        url = "https://steamy.xeismonium.my.id/v1/scripts/VoxelWar.lua",
        mirror = "https://raw.githubusercontent.com/Steamy-Hub/Steamy/refs/heads/main/VoxelWar.lua",
    },
    [10774948213] = {
        name = "Zombie Castle Defense",
        url = "https://steamy.xeismonium.my.id/v1/scripts/ZombieCastleDefense.lua",
        mirror = "https://raw.githubusercontent.com/Steamy-Hub/Steamy/refs/heads/main/ZombieCastleDefense.lua",
    },
    [2239430935] = {
        name = "Blair",
        url = "https://steamy.xeismonium.my.id/v1/scripts/blair.lua",
        mirror = "https://raw.githubusercontent.com/Steamy-Hub/Steamy/refs/heads/main/blair.lua",
    },
    [10774764208] = {
        name = "Anime Pixel Legends",
        url = "https://steamy.xeismonium.my.id/v1/scripts/AnimePixelLegends.lua",
        mirror = "https://raw.githubusercontent.com/Steamy-Hub/Steamy/refs/heads/main/AnimePixelLegends.lua",
    },
}

local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")
local RbxAnalyticsService = game:GetService("RbxAnalyticsService")
local TweenService = game:GetService("TweenService")
local CoreGui = game:GetService("CoreGui")

-- @section:Helpers
-- @fn:elevateThread
local function elevateThread()
    -- selene: allow(undefined_variable)
    local fn = setthreadidentity or setidentity or setthreadcontext
    if type(fn) == "function" then
        pcall(fn, 8)
    end
end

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
            loaderVersion = LOADER_VERSION,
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
                loaderVersion = LOADER_VERSION,
                -- set by the game script on its first line; nil if it never ran
                scriptVersion = _G.SteamyScriptVersion,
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

-- @section:LoadingUI
-- @fn:createLoadingUI
local function createLoadingUI()
    local gui = Instance.new("ScreenGui")
    gui.Name = "SteamyLoaderUI"
    gui.ResetOnSpawn = false
    gui.IgnoreGuiInset = true
    gui.DisplayOrder = 999

    local parented = false
    local function tryParent(target)
        if parented or typeof(target) ~= "Instance" then return end
        local okFind, old = pcall(function() return target:FindFirstChild("SteamyLoaderUI") end)
        if okFind and old then
            pcall(function() old:Destroy() end)
        end
        local okSet = pcall(function()
            gui.Parent = target
        end)
        if okSet and gui.Parent == target then
            parented = true
        end
    end

    -- selene: allow(undefined_variable)
    if type(gethui) == "function" then
        -- selene: allow(undefined_variable)
        local okHui, hui = pcall(gethui)
        if okHui and typeof(hui) == "Instance" then
            tryParent(hui)
        end
    end

    if not parented then
        tryParent(CoreGui)
    end

    if not parented then
        local lp = Players.LocalPlayer
        if not lp then
            local waitStart = os.clock()
            while not Players.LocalPlayer and (os.clock() - waitStart) < 5 do
                task.wait(0.05)
            end
            lp = Players.LocalPlayer
        end
        local pg = lp and (lp:FindFirstChildOfClass("PlayerGui") or lp:WaitForChild("PlayerGui", 5))
        tryParent(pg)
    end

    if not parented then
        pcall(function() gui:Destroy() end)
        return {
            setStatus = function() end,
            finish = function() end,
        }
    end

    local card = Instance.new("Frame")
    card.Size = UDim2.fromOffset(260, 70)
    card.Position = UDim2.new(0.5, 0, 0.5, 0)
    card.AnchorPoint = Vector2.new(0.5, 0.5)
    card.BackgroundColor3 = Color3.fromRGB(20, 20, 26)
    card.BorderSizePixel = 0
    card.Parent = gui

    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 8)
    corner.Parent = card

    local stroke = Instance.new("UIStroke")
    stroke.Color = Color3.fromRGB(48, 48, 60)
    stroke.Thickness = 1
    stroke.Parent = card

    local title = Instance.new("TextLabel")
    title.Size = UDim2.new(1, -24, 0, 18)
    title.Position = UDim2.fromOffset(12, 10)
    title.BackgroundTransparency = 1
    title.Font = Enum.Font.GothamBold
    title.Text = "STEAMY HUB"
    title.TextColor3 = Color3.fromRGB(240, 240, 245)
    title.TextSize = 13
    title.TextXAlignment = Enum.TextXAlignment.Left
    title.Parent = card

    local statusLabel = Instance.new("TextLabel")
    statusLabel.Size = UDim2.new(1, -24, 0, 16)
    statusLabel.Position = UDim2.fromOffset(12, 29)
    statusLabel.BackgroundTransparency = 1
    statusLabel.Font = Enum.Font.Gotham
    statusLabel.Text = "Downloading script..."
    statusLabel.TextColor3 = Color3.fromRGB(165, 165, 180)
    statusLabel.TextSize = 11
    statusLabel.TextXAlignment = Enum.TextXAlignment.Left
    statusLabel.Parent = card

    local track = Instance.new("Frame")
    track.Size = UDim2.new(1, -24, 0, 4)
    track.Position = UDim2.fromOffset(12, 54)
    track.BackgroundColor3 = Color3.fromRGB(36, 36, 46)
    track.BorderSizePixel = 0
    track.ClipsDescendants = true
    track.Parent = card

    local trackCorner = Instance.new("UICorner")
    trackCorner.CornerRadius = UDim.new(1, 0)
    trackCorner.Parent = track

    local fill = Instance.new("Frame")
    fill.Size = UDim2.fromScale(0.35, 1)
    fill.Position = UDim2.fromScale(-0.35, 0)
    fill.BackgroundColor3 = Color3.fromRGB(99, 102, 241)
    fill.BorderSizePixel = 0
    fill.Parent = track

    local fillCorner = Instance.new("UICorner")
    fillCorner.CornerRadius = UDim.new(1, 0)
    fillCorner.Parent = fill

    local slideTween = TweenService:Create(
        fill,
        TweenInfo.new(0.9, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, false),
        { Position = UDim2.fromScale(1, 0) }
    )
    slideTween:Play()

    local function setStatus(text)
        statusLabel.Text = text
        task.wait()
    end

    local function finish(ok, text)
        slideTween:Cancel()
        fill.Position = UDim2.fromScale(0, 0)
        fill.Size = UDim2.fromScale(1, 1)
        fill.BackgroundColor3 = ok and Color3.fromRGB(34, 197, 94) or Color3.fromRGB(239, 68, 68)
        statusLabel.TextColor3 = ok and Color3.fromRGB(187, 247, 208) or Color3.fromRGB(254, 202, 202)
        statusLabel.Text = text
        task.delay(ok and 1.0 or 2.5, function()
            if gui.Parent then
                gui:Destroy()
            end
        end)
    end

    return {
        setStatus = setStatus,
        finish = finish,
    }
end

-- @section:Loader
_G.SteamyScriptVersion = nil -- never report a version left over from an earlier run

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

elevateThread()
local okUi, uiRes = pcall(createLoadingUI)
local ui = (okUi and type(uiRes) == "table") and uiRes or {
    setStatus = function() end,
    finish = function() end,
}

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
    ui.setStatus("Trying mirror...")
    local mirrorContent, mirrorErr = fetchScript(gameEntry.mirror)
    if mirrorContent then
        content = mirrorContent
        sendErrorTelemetry(gameEntry.name, "Loader (MirrorFallback)", "Primary failed (" .. tostring(downloadErr) .. "), loaded from mirror", "mirror=" .. gameEntry.mirror)
    else
        downloadErr = tostring(downloadErr) .. " || Mirror: " .. tostring(mirrorErr)
    end
end

if not content then
    ui.finish(false, "Download failed")
    sendErrorTelemetry(gameEntry.name, "Loader (Download)", "Download failed: " .. tostring(downloadErr), "url=" .. gameEntry.url)
    return
end

task.spawn(sendLoadTelemetry)

ui.setStatus("Compiling script...")
local fn, compileErr = loadstring(content)
if type(fn) ~= "function" then
    ui.finish(false, "Compile failed")
    sendErrorTelemetry(gameEntry.name, "Loader (Compile)", "Compile failed: " .. tostring(compileErr or "unknown"), "bytes=" .. tostring(#content) .. " url=" .. gameEntry.url)
    return
end

ui.finish(true, "Loaded!")
elevateThread()

local okRun, runErr = pcall(fn)
if not okRun then
    local errStr = tostring(runErr)
    local firstLine = errStr:match("^[^\r\n]+") or errStr
    sendErrorTelemetry(gameEntry.name, "Loader (Runtime)", firstLine, errStr)
end
