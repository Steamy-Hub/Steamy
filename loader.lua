-- @section:Config
local TELEMETRY_LOAD_URL = "https://steamy.xeismonium.my.id/v1/auth"

local GAMES = {
    -- Drill to Earth's Core
    [9796898051] = "https://raw.githubusercontent.com/Steamy-Hub/Steamy/refs/heads/main/Drill.lua",
    -- Voxel Wars
    [10773416193] = "https://raw.githubusercontent.com/Steamy-Hub/Steamy/refs/heads/main/VoxelWar.lua",
    -- Zombie Castle Defense
    [10774948213] = "https://raw.githubusercontent.com/Steamy-Hub/Steamy/refs/heads/main/ZombieCastleDefense.lua",
    -- Blair
    [2239430935] = "https://raw.githubusercontent.com/Steamy-Hub/Steamy/refs/heads/main/blair.lua",
}

-- @section:Helpers
-- @fn:getHttpRequestFunc
local function getHttpRequestFunc()
    local env = getfenv()
    local req = env.request
        or env.http_request
        or (type(env.http) == "table" and env.http.request)
        or (type(env.syn) == "table" and env.syn.request)
        or (type(env.fluxus) == "table" and env.fluxus.request)
    return type(req) == "function" and req or nil
end

-- @fn:getExecutorName
local function getExecutorName()
    local env = getfenv()
    if type(env.identifyexecutor) == "function" then
        local ok, name, ver = pcall(env.identifyexecutor)
        if ok and type(name) == "string" and name ~= "" then
            if type(ver) == "string" and ver ~= "" and not name:find(ver, 1, true) then
                return name .. " " .. ver
            end
            return name
        end
    end
    if type(env.getexecutorname) == "function" then
        local ok, name = pcall(env.getexecutorname)
        if ok and type(name) == "string" and name ~= "" then
            return name
        end
    end
    return "Unknown"
end

-- @fn:getClientHwid
local function getClientHwid(lp)
    local env = getfenv()
    if type(env.gethwid) == "function" then
        local ok, id = pcall(env.gethwid)
        if ok and id and tostring(id) ~= "" then
            local trimmed = tostring(id):match("^%s*(.-)%s*$")
            if #trimmed >= 8 then
                return trimmed
            end
        end
    end

    local okClient, clientId = pcall(function()
        return game:GetService("RbxAnalyticsService"):GetClientId()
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

    local Players = game:GetService("Players")
    local lp = Players.LocalPlayer or Players.PlayerAdded:Wait()
    if not lp then return end

    local hwid = getClientHwid(lp)
    if type(hwid) ~= "string" or #hwid < 8 then return end

    local HttpService = game:GetService("HttpService")
    local okEncode, body = pcall(HttpService.JSONEncode, HttpService, {
        hwid = hwid,
        robloxId = lp.UserId,
        robloxName = lp.Name,
        executor = getExecutorName(),
    })
    if not okEncode or type(body) ~= "string" then return end

    pcall(httpReq, {
        Url = TELEMETRY_LOAD_URL,
        Method = "POST",
        Headers = { ["Content-Type"] = "application/json" },
        Body = body,
    })
end

-- @section:LoadingUI
-- @fn:createLoadingUI
local function createLoadingUI()
    local TweenService = game:GetService("TweenService")
    local CoreGui = game:GetService("CoreGui")
    local Players = game:GetService("Players")
    local env = getfenv()

    local parent = nil
    if type(env.gethui) == "function" then
        local ok, hui = pcall(env.gethui)
        if ok and typeof(hui) == "Instance" then
            parent = hui
        end
    end
    if not parent then
        local okCore = pcall(function() return CoreGui.Name end)
        if okCore then
            parent = CoreGui
        end
    end
    if not parent then
        local lp = Players.LocalPlayer
        parent = lp and lp:FindFirstChildOfClass("PlayerGui")
    end
    if not parent then
        return {
            setStatus = function() end,
            finish = function() end,
        }
    end

    local old = parent:FindFirstChild("SteamyLoaderUI")
    if old then
        old:Destroy()
    end

    local gui = Instance.new("ScreenGui")
    gui.Name = "SteamyLoaderUI"
    gui.ResetOnSpawn = false
    gui.IgnoreGuiInset = true
    gui.DisplayOrder = 999
    gui.Parent = parent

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
local scriptUrl = GAMES[game.GameId]
if type(scriptUrl) ~= "string" or scriptUrl == "" then
    return
end

task.spawn(sendLoadTelemetry)

local ui = createLoadingUI()
task.wait()

local ok, content = pcall(game.HttpGet, game, scriptUrl)
if not ok or type(content) ~= "string" or content == "" then
    ui.finish(false, "Download failed")
    return
end

ui.setStatus("Compiling script...")
local fn = loadstring(content)
if type(fn) ~= "function" then
    ui.finish(false, "Compile failed")
    return
end

ui.finish(true, "Loaded!")
fn()
