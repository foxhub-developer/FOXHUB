--[[ FOXHUB v2.1 — single-file universal loader (direct execution, no wait timeout)
     key = FH-60216202
]]

local Players = game:GetService("Players")
local SG      = game:GetService("StarterGui")
local UIS     = game:GetService("UserInputService")
local LP      = Players.LocalPlayer

local CONFIG = {
    HUB_NAME      = "FOXHUB",
    HUB_KEY       = "FH-60216202",
    DEFAULT_TAB   = "Universal",
    LOGO_URL      = "https://avatars.mds.yandex.net/i?id=aca41f66115e03b82344cdebd67ce67e_l-5294162-images-thumbs&n=13",
    ACCENT        = Color3.fromRGB(255, 120, 0),
    ACCENT_BRIGHT = Color3.fromRGB(255, 145, 45),
    BG_MAIN       = Color3.fromRGB(16, 16, 21),
    BG_PANEL      = Color3.fromRGB(23, 23, 30),
    BG_ITEM       = Color3.fromRGB(36, 36, 46),
    TEXT_MAIN     = Color3.fromRGB(235, 235, 242),
    TEXT_MUTED    = Color3.fromRGB(155, 155, 168),
}

local function now()
    return (os and os.clock and os.clock()) or tick()
end

local waitFn = (type(task) == "table" and task.wait) or wait
local spawnFn = (type(task) == "table" and task.spawn) or function(fn, ...)
    local co = coroutine.create(fn)
    return coroutine.resume(co, ...)
end

local function compile(src, chunkName)
    local fn = loadstring or load
    if not fn then return nil, "no loadstring/load" end
    local ok, chunk, err = pcall(fn, src, chunkName or "=foxhub")
    if not ok then return nil, tostring(chunk) end
    if type(chunk) == "function" then return chunk end
    return nil, tostring(err or "compile failed")
end

local function uiParent()
    if type(gethui) == "function" then
        local ok, hui = pcall(gethui)
        if ok and typeof(hui) == "Instance" then return hui end
    end
    local ok, cg = pcall(function()
        local s = game:GetService("CoreGui")
        local _ = s.Name
        return s
    end)
    if ok and cg then return cg end
    return LP:WaitForChild("PlayerGui")
end

local function notify(title, text, dur)
    pcall(function()
        SG:SetCore("SendNotification", {
            Title = CONFIG.HUB_NAME .. " · " .. tostring(title),
            Text  = tostring(text),
            Duration = dur or 4,
        })
    end)
    print(("[%s] %s — %s"):format(CONFIG.HUB_NAME, tostring(title), tostring(text)))
end

local function make(class, props, parent)
    local o = Instance.new(class)
    for k, v in pairs(props or {}) do pcall(function() o[k] = v end) end
    if parent then pcall(function() o.Parent = parent end) end
    return o
end

local function makeDraggable(dragHandle, targetFrame, connSink)
    local dragging = false
    local dragInput = nil
    local dragStart = Vector2.zero
    local startPos = targetFrame.Position

    local c1 = dragHandle.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            dragStart = Vector2.new(input.Position.X, input.Position.Y)
            startPos = targetFrame.Position
            input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End then
                    dragging = false
                end
            end)
        end
    end)

    local c2 = dragHandle.InputChanged:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
            dragInput = input
        end
    end)

    local c3 = UIS.InputChanged:Connect(function(input)
        if dragging and input == dragInput then
            local delta = Vector2.new(input.Position.X, input.Position.Y) - dragStart
            targetFrame.Position = UDim2.new(
                startPos.X.Scale,
                startPos.X.Offset + delta.X,
                startPos.Y.Scale,
                startPos.Y.Offset + delta.Y
            )
        end
    end)

    if connSink then
        table.insert(connSink, c1)
        table.insert(connSink, c2)
        table.insert(connSink, c3)
    end
end

local function safeHttpGet(url)
    local headers = {
        ["User-Agent"] = "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36"
    }
    local reqFuncs = {
        syn and syn.request,
        http and http.request,
        fluxus and fluxus.request,
        request,
    }
    for _, req in ipairs(reqFuncs) do
        if type(req) == "function" then
            local ok, res = pcall(req, { Url = url, Method = "GET", Headers = headers })
            if ok and type(res) == "table" and type(res.Body) == "string" and #res.Body > 0 then
                return res.Body
            end
        end
    end
    local ok, res = pcall(function() return game:HttpGet(url, true) end)
    if ok and type(res) == "string" and #res > 0 then return res end
    ok, res = pcall(function() return game:HttpGet(url) end)
    if ok and type(res) == "string" and #res > 0 then return res end
    return nil
end

-- ============================================================
-- KEY GATE
-- ============================================================
_G.__FOXHUB_KEY = _G.__FOXHUB_KEY or {}
local sessionUnlocked = (_G.__FOXHUB_KEY[CONFIG.HUB_NAME] == true)

local function askKey()
    local parent = uiParent()
    pcall(function()
        local old = parent:FindFirstChild("FOXKEY")
        if old then old:Destroy() end
    end)

    local gui = make("ScreenGui", {
        Name = "FOXKEY",
        ResetOnSpawn = false,
        ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
    }, parent)

    local frame = make("Frame", {
        Size = UDim2.fromOffset(350, 168),
        Position = UDim2.new(0.5, -175, 0.5, -84),
        BackgroundColor3 = CONFIG.BG_MAIN,
        BorderSizePixel = 0,
    }, gui)
    make("UICorner", { CornerRadius = UDim.new(0, 10) }, frame)
    make("UIStroke", { Color = CONFIG.ACCENT, Thickness = 1.5 }, frame)

    local hdr = make("Frame", {
        Size = UDim2.new(1, 0, 0, 36),
        BackgroundTransparency = 1,
    }, frame)
    makeDraggable(hdr, frame, nil)

    make("TextLabel", {
        Size = UDim2.new(1, -20, 0, 28),
        Position = UDim2.fromOffset(12, 6),
        BackgroundTransparency = 1,
        Font = Enum.Font.GothamBold,
        TextSize = 16,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextColor3 = CONFIG.ACCENT_BRIGHT,
        Text = CONFIG.HUB_NAME .. " v2.1 · key required",
    }, hdr)

    local input = make("TextBox", {
        Size = UDim2.new(1, -24, 0, 34),
        Position = UDim2.fromOffset(12, 46),
        BackgroundColor3 = CONFIG.BG_ITEM,
        BorderSizePixel = 0,
        Font = Enum.Font.Code,
        TextSize = 16,
        PlaceholderText = "FH-XXXXXXXX",
        Text = "",
        ClearTextOnFocus = false,
        TextColor3 = CONFIG.TEXT_MAIN,
    }, frame)
    make("UICorner", { CornerRadius = UDim.new(0, 6) }, input)

    local btn = make("TextButton", {
        Size = UDim2.new(1, -24, 0, 34),
        Position = UDim2.fromOffset(12, 90),
        BackgroundColor3 = CONFIG.ACCENT,
        BorderSizePixel = 0,
        Font = Enum.Font.GothamBold,
        TextSize = 15,
        TextColor3 = Color3.fromRGB(20, 20, 22),
        Text = "UNLOCK",
    }, frame)
    make("UICorner", { CornerRadius = UDim.new(0, 6) }, btn)

    local status = make("TextLabel", {
        Size = UDim2.new(1, -24, 0, 18),
        Position = UDim2.fromOffset(12, 134),
        BackgroundTransparency = 1,
        Font = Enum.Font.Gotham,
        TextSize = 12,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextColor3 = Color3.fromRGB(220, 90, 90),
        Text = "",
    }, frame)

    local result, done = false, false
    local function finish(v)
        if done then return end
        done = true
        result = v
        pcall(function() gui:Destroy() end)
    end

    btn.MouseButton1Click:Connect(function()
        if input.Text == CONFIG.HUB_KEY then
            status.TextColor3 = Color3.fromRGB(90, 220, 110)
            status.Text = "OK"
            _G.__FOXHUB_KEY[CONFIG.HUB_NAME] = true
            finish(true)
        else
            status.Text = "invalid key"
            input.Text = ""
        end
    end)

    local start = now()
    while not done and (now() - start) < 120 do
        waitFn(0.1)
        if not gui.Parent then break end
    end
    if not done then finish(false) end
    return result
end

if not sessionUnlocked then
    if not askKey() then
        print("[FOXHUB] locked — key not provided")
        return
    end
end

-- ============================================================
-- DIRECT EXECUTION (NO WAIT LIMIT, NO MEMORY ERROR MASKING)
-- ============================================================
local function setThreadIdentitySafe(id)
    if type(syn) == "table" and type(syn.set_thread_identity) == "function" then
        pcall(syn.set_thread_identity, id)
        return true
    elseif type(setthreadidentity) == "function" then
        pcall(setthreadidentity, id)
        return true
    end
    return false
end

local function getThreadIdentitySafe()
    if type(syn) == "table" and type(syn.get_thread_identity) == "function" then
        local ok, id = pcall(syn.get_thread_identity)
        if ok then return id end
    elseif type(getthreadidentity) == "function" then
        local ok, id = pcall(getthreadidentity)
        if ok then return id end
    end
    return nil
end

local function execRemote(url, name, onDone)
    local src = safeHttpGet(url)
    if not src then
        return false, "fetch failed"
    end
    local trimmed = src:match("^%s*(.-)%s*$") or src
    if trimmed:sub(1, 1) == "<" then
        return false, "HTML response"
    end

    local chunk, lerr = compile(src, "=" .. tostring(name or "remote"))
    if not chunk then
        return false, "compile: " .. tostring(lerr)
    end

    spawnFn(function()
        local oldIdentity = getThreadIdentitySafe()
        if oldIdentity ~= nil then
            setThreadIdentitySafe(8)
        end

        local ok2, err2 = xpcall(chunk, function(e) return tostring(e) end)

        if oldIdentity ~= nil then
            setThreadIdentitySafe(oldIdentity)
        end

        if type(onDone) == "function" then
            pcall(onDone, ok2, err2)
        end
    end)

    return true, "dispatched"
end

-- ============================================================
-- GUI v2.1 & LIFECYCLE
-- ============================================================
_G.__FOXHUB_CLEANUP = _G.__FOXHUB_CLEANUP or {}
if type(_G.__FOXHUB_CLEANUP.unload) == "function" then
    pcall(_G.__FOXHUB_CLEANUP.unload)
end

local activeConnections = {}
local function trackConn(conn)
    if conn then table.insert(activeConnections, conn) end
    return conn
end

local parent = uiParent()
pcall(function()
    local old = parent:FindFirstChild(CONFIG.HUB_NAME)
    if old then old:Destroy() end
    local oldMini = parent:FindFirstChild(CONFIG.HUB_NAME .. "_MINI")
    if oldMini then oldMini:Destroy() end
end)

local gui = make("ScreenGui", {
    Name = CONFIG.HUB_NAME,
    ResetOnSpawn = false,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
}, parent)

local main = make("Frame", {
    Name = "Main",
    Size = UDim2.fromOffset(560, 400),
    Position = UDim2.new(0.5, -280, 0.5, -200),
    BackgroundColor3 = CONFIG.BG_MAIN,
    BorderSizePixel = 0,
}, gui)
make("UICorner", { CornerRadius = UDim.new(0, 10) }, main)
make("UIStroke", { Color = CONFIG.ACCENT, Thickness = 1.5 }, main)

local miniBtn = make("TextButton", {
    Name = CONFIG.HUB_NAME .. "_MINI",
    Size = UDim2.fromOffset(146, 34),
    Position = UDim2.new(0, 18, 0.5, -17),
    BackgroundColor3 = CONFIG.BG_MAIN,
    Text = CONFIG.HUB_NAME .. " v2.1",
    Font = Enum.Font.GothamBold,
    TextSize = 14,
    TextColor3 = CONFIG.ACCENT_BRIGHT,
    BorderSizePixel = 0,
    Visible = false,
}, gui)
make("UICorner", { CornerRadius = UDim.new(0, 8) }, miniBtn)
make("UIStroke", { Color = CONFIG.ACCENT, Thickness = 1.5 }, miniBtn)
makeDraggable(miniBtn, miniBtn, activeConnections)

local function unloadHub()
    for _, conn in ipairs(activeConnections) do
        pcall(function() conn:Disconnect() end)
    end
    table.clear(activeConnections)
    pcall(function()
        local f1 = parent:FindFirstChild("FoxVoxelESP")
        if f1 then f1:Destroy() end
        gui:Destroy()
    end)
end
_G.__FOXHUB_CLEANUP.unload = unloadHub

local function resolveLogo()
    if type(getcustomasset) == "function" then
        local ok, path = pcall(getcustomasset, CONFIG.LOGO_URL)
        if ok and type(path) == "string" and #path > 0 then return path end
    end
    return CONFIG.LOGO_URL
end

local logoImg = resolveLogo()

local header = make("Frame", {
    Name = "Header",
    Size = UDim2.new(1, -20, 0, 44),
    Position = UDim2.fromOffset(10, 6),
    BackgroundColor3 = CONFIG.BG_PANEL,
    BorderSizePixel = 0,
}, main)
make("UICorner", { CornerRadius = UDim.new(0, 8) }, header)
makeDraggable(header, main, activeConnections)

if logoImg then
    local logo = make("ImageLabel", {
        Name = "Logo",
        Size = UDim2.fromOffset(32, 32),
        Position = UDim2.fromOffset(6, 6),
        BackgroundTransparency = 1,
        Image = logoImg,
        ScaleType = Enum.ScaleType.Fit,
    }, header)
    make("UICorner", { CornerRadius = UDim.new(0, 6) }, logo)
end

make("TextLabel", {
    Name = "Title",
    Size = UDim2.new(1, -130, 1, 0),
    Position = UDim2.fromOffset(logoImg and 46 or 12, 0),
    BackgroundTransparency = 1,
    Font = Enum.Font.GothamBold,
    TextSize = 18,
    TextXAlignment = Enum.TextXAlignment.Left,
    TextColor3 = CONFIG.ACCENT_BRIGHT,
    Text = CONFIG.HUB_NAME .. " v2.1",
}, header)

local minimize = make("TextButton", {
    Name = "Minimize",
    Size = UDim2.fromOffset(28, 28),
    Position = UDim2.new(1, -68, 0.5, -14),
    BackgroundColor3 = CONFIG.BG_ITEM,
    Text = "−",
    Font = Enum.Font.GothamBold,
    TextSize = 18,
    TextColor3 = CONFIG.TEXT_MAIN,
    BorderSizePixel = 0,
}, header)
make("UICorner", { CornerRadius = UDim.new(0, 6) }, minimize)

local close = make("TextButton", {
    Name = "Close",
    Size = UDim2.fromOffset(28, 28),
    Position = UDim2.new(1, -35, 0.5, -14),
    BackgroundColor3 = Color3.fromRGB(195, 52, 52),
    Text = "×",
    Font = Enum.Font.GothamBold,
    TextSize = 18,
    TextColor3 = Color3.fromRGB(255, 255, 255),
    BorderSizePixel = 0,
}, header)
make("UICorner", { CornerRadius = UDim.new(0, 6) }, close)

trackConn(minimize.MouseButton1Click:Connect(function()
    main.Visible = false
    miniBtn.Visible = true
end))

trackConn(miniBtn.MouseButton1Click:Connect(function()
    main.Visible = true
    miniBtn.Visible = false
end))

trackConn(close.MouseButton1Click:Connect(unloadHub))

local searchBox = make("TextBox", {
    Name = "Search",
    Size = UDim2.new(1, -20, 0, 30),
    Position = UDim2.fromOffset(10, 56),
    BackgroundColor3 = CONFIG.BG_PANEL,
    BorderSizePixel = 0,
    Font = Enum.Font.Gotham,
    TextSize = 13,
    PlaceholderText = "Search tab or feature...",
    Text = "",
    ClearTextOnFocus = false,
    TextColor3 = CONFIG.TEXT_MAIN,
}, main)
make("UICorner", { CornerRadius = UDim.new(0, 7) }, searchBox)
make("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10) }, searchBox)

local tabBar = make("ScrollingFrame", {
    Name = "TabBar",
    Size = UDim2.new(0, 152, 1, -124),
    Position = UDim2.fromOffset(10, 92),
    BackgroundColor3 = CONFIG.BG_PANEL,
    BorderSizePixel = 0,
    ScrollBarThickness = 3,
    CanvasSize = UDim2.fromOffset(0, 0),
    AutomaticCanvasSize = Enum.AutomaticSize.Y,
}, main)
make("UICorner", { CornerRadius = UDim.new(0, 8) }, tabBar)
make("UIListLayout", {
    Padding = UDim.new(0, 4),
    SortOrder = Enum.SortOrder.LayoutOrder,
}, tabBar)
make("UIPadding", {
    PaddingTop = UDim.new(0, 6),
    PaddingLeft = UDim.new(0, 6),
    PaddingRight = UDim.new(0, 6),
    PaddingBottom = UDim.new(0, 6),
}, tabBar)

local content = make("ScrollingFrame", {
    Name = "Content",
    Size = UDim2.new(1, -178, 1, -124),
    Position = UDim2.fromOffset(168, 92),
    BackgroundColor3 = CONFIG.BG_PANEL,
    BorderSizePixel = 0,
    ScrollBarThickness = 4,
    CanvasSize = UDim2.fromOffset(0, 0),
    AutomaticCanvasSize = Enum.AutomaticSize.Y,
}, main)
make("UICorner", { CornerRadius = UDim.new(0, 8) }, content)
make("UIPadding", {
    PaddingTop = UDim.new(0, 8),
    PaddingLeft = UDim.new(0, 8),
    PaddingRight = UDim.new(0, 8),
    PaddingBottom = UDim.new(0, 8),
}, content)

local statusBar = make("TextLabel", {
    Name = "StatusBar",
    Size = UDim2.new(1, -20, 0, 22),
    Position = UDim2.new(0, 10, 1, -28),
    BackgroundColor3 = CONFIG.BG_PANEL,
    BorderSizePixel = 0,
    Font = Enum.Font.Code,
    TextSize = 11,
    TextXAlignment = Enum.TextXAlignment.Left,
    TextColor3 = CONFIG.TEXT_MUTED,
    Text = " ready",
}, main)
make("UICorner", { CornerRadius = UDim.new(0, 6) }, statusBar)

local function setStatus(msg, isError)
    statusBar.TextColor3 = isError and Color3.fromRGB(235, 95, 95) or CONFIG.TEXT_MUTED
    statusBar.Text = " " .. tostring(msg)
end

local tabs = {}
local pages = {}
local pageEntries = {}
local tabCount = 0
local activeTabName = nil

local function selectTab(name)
    if not pages[name] then return end
    activeTabName = name
    for pname, p in pairs(pages) do
        p.Visible = (pname == name)
    end
    for tname, btn in pairs(tabs) do
        btn.BackgroundColor3 = (tname == name) and CONFIG.ACCENT or CONFIG.BG_ITEM
        btn.TextColor3 = (tname == name) and Color3.fromRGB(18, 18, 22) or CONFIG.TEXT_MAIN
    end
end

local function applyFilter(query)
    local q = string.lower((query or ""):match("^%s*(.-)%s*$") or "")
    if q == "" then
        for tname, btn in pairs(tabs) do
            btn.Visible = true
            for _, item in ipairs(pageEntries[tname] or {}) do
                item.gui.Visible = true
            end
        end
        if activeTabName then selectTab(activeTabName) end
        return
    end

    local firstMatchTab = nil
    for tname, btn in pairs(tabs) do
        local tabHit = string.find(string.lower(tname), q, 1, true) ~= nil
        local anyItemHit = false
        for _, item in ipairs(pageEntries[tname] or {}) do
            local hit = tabHit or (string.find(string.lower(item.label), q, 1, true) ~= nil)
            item.gui.Visible = hit
            if hit then anyItemHit = true end
        end
        local showTab = tabHit or anyItemHit
        btn.Visible = showTab
        if pages[tname] then
            pages[tname].Visible = showTab and (firstMatchTab == nil or tname == firstMatchTab)
        end
        if showTab and not firstMatchTab then
            firstMatchTab = tname
        end
    end
end

trackConn(searchBox:GetPropertyChangedSignal("Text"):Connect(function()
    applyFilter(searchBox.Text)
end))

local function addTab(name)
    tabCount += 1
    local btn = make("TextButton", {
        Name = name,
        Size = UDim2.new(1, 0, 0, 30),
        BackgroundColor3 = CONFIG.BG_ITEM,
        Text = name,
        Font = Enum.Font.GothamBold,
        TextSize = 13,
        TextColor3 = CONFIG.TEXT_MAIN,
        BorderSizePixel = 0,
        AutoButtonColor = false,
        LayoutOrder = tabCount,
    }, tabBar)
    make("UICorner", { CornerRadius = UDim.new(0, 6) }, btn)
    tabs[name] = btn

    local page = make("Frame", {
        Name = name,
        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1,
        Visible = false,
    }, content)
    make("UIListLayout", {
        Padding = UDim.new(0, 6),
        SortOrder = Enum.SortOrder.LayoutOrder,
    }, page)
    pages[name] = page
    pageEntries[name] = {}

    trackConn(btn.MouseButton1Click:Connect(function()
        searchBox.Text = ""
        selectTab(name)
    end))
    return page
end

local function addButton(page, label, cb)
    local b = make("TextButton", {
        Size = UDim2.new(1, 0, 0, 34),
        BackgroundColor3 = CONFIG.BG_ITEM,
        Text = label,
        Font = Enum.Font.Gotham,
        TextSize = 13,
        TextColor3 = CONFIG.TEXT_MAIN,
        BorderSizePixel = 0,
        AutoButtonColor = true,
    }, page)
    make("UICorner", { CornerRadius = UDim.new(0, 6) }, b)
    if pageEntries[page.Name] then
        table.insert(pageEntries[page.Name], { gui = b, label = label })
    end
    trackConn(b.MouseButton1Click:Connect(function()
        setStatus("running: " .. label, false)
        local ok, err = pcall(cb)
        if not ok then
            setStatus("error: " .. tostring(err), true)
            notify("Error", tostring(err))
        end
    end))
    return b
end

local function addLabel(page, text)
    local lbl = make("TextLabel", {
        Size = UDim2.new(1, 0, 0, 22),
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1,
        Font = Enum.Font.Gotham,
        TextSize = 12,
        TextWrapped = true,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextColor3 = CONFIG.TEXT_MUTED,
        Text = text,
    }, page)
    if pageEntries[page.Name] then
        table.insert(pageEntries[page.Name], { gui = lbl, label = text })
    end
    return lbl
end

local function runAction(tag, url)
    setStatus(tag .. " — running (no timeout)...", false)
    local started, info = execRemote(url, tag, function(ok, err)
        if ok then
            setStatus(tag .. " — finished", false)
            notify(tag, "finished")
        else
            setStatus(tag .. " — " .. tostring(err), true)
            notify(tag .. " error", tostring(err))
        end
    end)
    if not started then
        setStatus(tag .. " — " .. tostring(info), true)
        notify(tag .. " fail", tostring(info))
    end
end

-- ============================================================
-- TABS CONTENT (FROM ATTACHED FILES)
-- ============================================================
local pUniversal = addTab("Universal")
addButton(pUniversal, "ESP", function()
    runAction("ESP", "https://pastebin.com/raw/Mvx5sVbA") --[cite: 2]
end)
addButton(pUniversal, "fly", function()
    runAction("fly", "https://raw.githubusercontent.com/XNEOFF/FlyGuiV3/main/FlyGuiV3.txt") --[cite: 2]
end)

local pXeno = addTab("Xeno lost front")
addButton(pXeno, "Xeno lost front", function()
    runAction("Xeno lost front", "https://pastebin.com/raw/E8EV6d2c") --[cite: 1]
end)

local pVoxel = addTab("voxel-wars")
addLabel(pVoxel, "chams · box · heal") --[cite: 3]
addButton(pVoxel, "ESP (chams + box + heal)", function() --[cite: 3]
    local src = [[
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local LP = Players.LocalPlayer

local function parent()
    if type(gethui) == "function" then
        local ok, hui = pcall(gethui)
        if ok and typeof(hui) == "Instance" then return hui end
    end
    local ok, cg = pcall(function()
        local s = game:GetService("CoreGui")
        local _ = s.Name
        return s
    end)
    if ok and cg then return cg end
    return LP:WaitForChild("PlayerGui")
end

local root = parent()
local existing = root:FindFirstChild("FoxVoxelESP")
if existing then existing:Destroy() end

local espFolder = Instance.new("Folder")
espFolder.Name = "FoxVoxelESP"
espFolder.Parent = root
local entries = {}

local function clearPlayer(plr)
    if entries[plr] then
        if entries[plr].conn then pcall(function() entries[plr].conn:Disconnect() end) end
        pcall(function() entries[plr].bb:Destroy() end)
        pcall(function() entries[plr].hl:Destroy() end)
        entries[plr] = nil
    end
end

local function newBox(plr)
    if not plr or plr == LP then return end
    clearPlayer(plr)
    local char = plr.Character
    if not char then return end

    local bb = Instance.new("BillboardGui")
    bb.Name = plr.Name
    bb.Adornee = char
    bb.Size = UDim2.fromOffset(72, 96)
    bb.AlwaysOnTop = true
    bb.Parent = espFolder

    local box = Instance.new("Frame", bb)
    box.Size = UDim2.fromScale(1, 1)
    box.BackgroundTransparency = 1
    box.BorderSizePixel = 0

    local stroke = Instance.new("UIStroke", box)
    stroke.Color = Color3.fromRGB(255, 60, 60)
    stroke.Thickness = 1.5

    local hpBg = Instance.new("Frame", box)
    hpBg.Size = UDim2.new(1, 0, 0, 5)
    hpBg.Position = UDim2.new(0, 0, 1, 2)
    hpBg.BackgroundColor3 = Color3.fromRGB(25, 25, 30)
    hpBg.BorderSizePixel = 0

    local hpFill = Instance.new("Frame", hpBg)
    hpFill.Size = UDim2.fromScale(1, 1)
    hpFill.BackgroundColor3 = Color3.fromRGB(70, 220, 100)
    hpFill.BorderSizePixel = 0

    local hpText = Instance.new("TextLabel", bb)
    hpText.Size = UDim2.new(1, 0, 0, 14)
    hpText.Position = UDim2.new(0, 0, 0, -16)
    hpText.BackgroundTransparency = 1
    hpText.Font = Enum.Font.GothamBold
    hpText.TextSize = 11
    hpText.TextColor3 = Color3.fromRGB(255, 255, 255)
    hpText.Text = ""

    local hl = Instance.new("Highlight")
    hl.Adornee = char
    hl.FillColor = Color3.fromRGB(255, 60, 60)
    hl.OutlineColor = Color3.fromRGB(255, 255, 255)
    hl.FillTransparency = 0.6
    hl.Parent = espFolder

    local conn = RunService.RenderStepped:Connect(function()
        local hum = char:FindFirstChildOfClass("Humanoid")
        if hum and hum.MaxHealth > 0 then
            local ratio = math.clamp(hum.Health / hum.MaxHealth, 0, 1)
            hpFill.Size = UDim2.fromScale(ratio, 1)
            hpFill.BackgroundColor3 = Color3.fromRGB(255, 60, 60):Lerp(Color3.fromRGB(70, 220, 100), ratio)
            hpText.Text = ("%s · %dHP"):format(plr.Name, math.floor(hum.Health))
        end
    end)

    entries[plr] = { bb = bb, hl = hl, conn = conn }
end

for _, plr in ipairs(Players:GetPlayers()) do
    if plr ~= LP then
        newBox(plr)
        plr.CharacterAdded:Connect(function() task.wait(0.3); newBox(plr) end)
    end
end
Players.PlayerAdded:Connect(function(p)
    if p ~= LP then
        p.CharacterAdded:Connect(function() task.wait(0.3); newBox(p) end)
    end
end)
Players.PlayerRemoving:Connect(clearPlayer)
]]
    local chunk, lerr = compile(src, "=voxel")
    if not chunk then
        setStatus("Voxel fail: " .. tostring(lerr), true)
        notify("Voxel fail", tostring(lerr))
        return
    end
    spawnFn(function()
        local ok, rerr = xpcall(chunk, function(e) return tostring(e) end)
        if ok then
            setStatus("voxel-wars ESP loaded", false)
            notify("voxel-wars", "ESP loaded")
        else
            setStatus("Voxel fail: " .. tostring(rerr), true)
            notify("Voxel fail", tostring(rerr))
        end
    end)
    setStatus("voxel-wars ESP — running", false)
end)

local pMM2 = addTab("MM2")
addButton(pMM2, "Thunderx Hub", function()
    runAction("Thunderx Hub", "https://raw.githubusercontent.com/thunderXhub/ThunderXHUB/refs/heads/main/loader") --[cite: 4]
end)
addButton(pMM2, "vertex", function()
    runAction("vertex", "https://raw.smokingscripts.org/vertex.lua") --[cite: 4]
end)
addButton(pMM2, "foxname", function()
    runAction("foxname", "https://raw.githubusercontent.com/xv3gasx/Murder-Mystery-2/refs/heads/main/Release.lua") --[cite: 4]
end)

local pRespect = addTab("respect PVP")
addButton(pRespect, "Zynex Hub", function()
    runAction("Zynex Hub", "https://raw.githubusercontent.com/myheisenberg/Respect-PVP/main/loader.luau") --[cite: 5]
end)

selectTab(CONFIG.DEFAULT_TAB)
setStatus("unlocked · " .. tostring(tabCount) .. " tabs", false)
notify(CONFIG.HUB_NAME .. " v2.1", "unlocked · " .. tostring(tabCount) .. " tabs")
