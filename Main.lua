local CoreGui   = game:GetService("CoreGui")
local Tween     = game:GetService("TweenService")
local UIS       = game:GetService("UserInputService")
local Players   = game:GetService("Players")
local Http      = game:GetService("HttpService")
local player    = Players.LocalPlayer

-- â”€â”€ Files â”€â”€
local F_SET = "CoreXhub_Settings.txt"
local F_FR  = "CoreXhub_Friends.txt"
local F_ID  = "CoreXhub_ID.txt"
local F_MSG = "CoreXhub_Messages.txt"  -- NOT persisted between sessions (in-memory only)

local function GenerateID()
    local c = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789"
    local s = ""
    for _ = 1, 20 do local r = math.random(1,#c); s = s..c:sub(r,r) end
    return s
end
local function LoadID()
    local ok,r = pcall(function() if isfile(F_ID) then return readfile(F_ID) end end)
    if ok and r and r ~= "" then return r end
    local id = GenerateID()
    pcall(function() writefile(F_ID, id) end)
    return id
end
local PersonalID = LoadID()
local AccountName = player.Name

-- In-memory chat messages: { [friendID] = { {sender=..., text=...}, ... } }
local ChatMessages = {}

local function DefCfg() return {lang="en", activity="online", autoVerify=false, scale=1.3, theme="dark", dndChat=false, lockFriendRequests=false} end
local function LoadCfg()
    local ok,r = pcall(function()
        if isfile(F_SET) then return Http:JSONDecode(readfile(F_SET)) end
    end)
    if ok and r then
        if not r.lang then r.lang = "en" end
        if not r.scale then r.scale = 1.3 end
        if r.theme == nil then r.theme = "dark" end
        if r.dndChat == nil then r.dndChat = false end
        if r.lockFriendRequests == nil then r.lockFriendRequests = false end
        return r
    end
    return DefCfg()
end
local function SaveCfg(s) pcall(function() writefile(F_SET, Http:JSONEncode(s)) end) end
local Cfg = LoadCfg()

local function LoadFr()
    local ok,r = pcall(function()
        if isfile(F_FR) then return Http:JSONDecode(readfile(F_FR)) end
    end)
    if ok and r then return r end
    return {}
end
local function SaveFr(f) pcall(function() writefile(F_FR, Http:JSONEncode(f)) end) end
local Friends = LoadFr()

-- Pending friend requests (in-memory): { [id] = true }
local PendingRequests = {}

local Langs = {
    ar = {
        run="طھط´ط؛ظٹظ„", copy="ظ†ط³ط® ط§ظ„ط³ظƒط±ط¨طھ", settings="ط§ظ„ط¥ط¹ط¯ط§ط¯ط§طھ",
        friends="ط§ظ„ط£طµط¯ظ‚ط§ط،", language="ط§ظ„ظ„ط؛ط©", activity="ط§ظ„ظ†ط´ط§ط·",
        online="ظ…طھطµظ„", dnd="ط¹ط¯ظ… ط§ظ„ط¥ط²ط¹ط§ط¬", away="ط؛ط§ط¦ط¨",
        autoVerify="ط§ظ„طھط­ظ‚ظ‚ ط§ظ„طھظ„ظ‚ط§ط¦ظٹ", menuScale="ط­ط¬ظ… ط§ظ„ظ‚ط§ط¦ظ…ط©",
        unload="ط¥ط؛ظ„ط§ظ‚ ط§ظ„ظ‡ط¨", personalID="ط§ظ„ظ…ط¹ط±ظپ ط§ظ„ط´ط®طµظٹ",
        show="ط¥ط¸ظ‡ط§ط±", hide="ط¥ط®ظپط§ط،", copyID="ظ†ط³ط®",
        addFriend="ط¥ط¶ط§ظپط© طµط¯ظٹظ‚", send="ط¥ط±ط³ط§ظ„", cancel="ط¥ظ„ط؛ط§ط،",
        enterID="ط§ظƒطھط¨ ط§ظ„ظ…ط¹ط±ظپ ط§ظ„ط´ط®طµظٹ...", noFriends="ظ„ط§ ظٹظˆط¬ط¯ ط£طµط¯ظ‚ط§ط،",
        notifs="ط§ظ„ط¥ط´ط¹ط§ط±ط§طھ", playing="ظٹظ„ط¹ط¨:", offline="ط؛ظٹط± ظ…طھطµظ„",
        copied="طھظ… ط§ظ„ظ†ط³ط®!", running="ط¬ط§ط±ظٹ ط§ظ„طھط´ط؛ظٹظ„...", back="â†گ ط±ط¬ظˆط¹",
        noHub="ظ…ط¹ط±ظپ ط؛ظٹط± طµط­ظٹط­ ط£ظˆ ط؛ظٹط± ظ…ظˆط¬ظˆط¯!", remove="ط­ط°ظپ",
        refresh="â†؛ طھط­ط¯ظٹط«", chat="ًں’¬ ظ…ط­ط§ط¯ط«ط©",
        typeMsg="ط§ظƒطھط¨ ط±ط³ط§ظ„ط©...", pending="ط·ظ„ط¨ ظ…ط¹ظ„ظ‚...", cancelReq="ط¥ظ„ط؛ط§ط، ط§ظ„ط·ظ„ط¨",
        theme="ط§ظ„ظ…ط¸ظ‡ط±", dark="ط¯ط§ظƒظ†", light="ظپط§طھط­",
        dndChat="ط¹ط¯ظ… ط§ظ„ط¥ط²ط¹ط§ط¬ (ط§ظ„ظ…ط­ط§ط¯ط«ط§طھ)", lockFR="ظ‚ظپظ„ ط·ظ„ط¨ط§طھ ط§ظ„طµط¯ط§ظ‚ط©",
    },
    en = {
        run="Run", copy="Copy Script", settings="Settings",
        friends="Friends", language="Language", activity="Activity",
        online="Online", dnd="Do Not Disturb", away="Away",
        autoVerify="Auto Verify", menuScale="Menu Scale",
        unload="Unload Script", personalID="Personal ID",
        show="Show", hide="Hide", copyID="Copy",
        addFriend="Add Friend", send="Send", cancel="Cancel",
        enterID="Enter Personal ID...", noFriends="No friends yet",
        notifs="Notifications", playing="Playing:", offline="Offline",
        copied="Copied!", running="Running...", back="â†گ Back",
        noHub="Invalid or not found ID!", remove="Remove",
        refresh="â†؛ Refresh", chat="ًں’¬ Chat",
        typeMsg="Type a message...", pending="Pending...", cancelReq="Cancel Request",
        theme="Theme", dark="Dark", light="Light",
        dndChat="Do Not Disturb (Chats)", lockFR="Lock Friend Requests",
    },
}
local T = Langs[Cfg.lang or "en"]

-- â”€â”€ Theme Colors â”€â”€
local function GetColors(theme)
    if theme == "light" then
        return {
            bg    = Color3.fromRGB(240,240,245),  panel = Color3.fromRGB(225,225,232),
            p2    = Color3.fromRGB(210,210,218),   bord  = Color3.fromRGB(190,190,200),
            red   = Color3.fromRGB(200,40,40),     green = Color3.fromRGB(30,160,70),
            yel   = Color3.fromRGB(180,140,0),     blue  = Color3.fromRGB(60,80,200),
            gray  = Color3.fromRGB(130,130,140),   text  = Color3.fromRGB(30,30,40),
            sub   = Color3.fromRGB(100,100,115),   white = Color3.fromRGB(255,255,255),
        }
    else
        return {
            bg    = Color3.fromRGB(0,0,0),        panel = Color3.fromRGB(10,10,10),
            p2    = Color3.fromRGB(16,16,16),      bord  = Color3.fromRGB(30,30,30),
            red   = Color3.fromRGB(255,60,60),     green = Color3.fromRGB(80,255,120),
            yel   = Color3.fromRGB(255,215,0),     blue  = Color3.fromRGB(88,101,242),
            gray  = Color3.fromRGB(120,120,120),   text  = Color3.fromRGB(220,220,220),
            sub   = Color3.fromRGB(90,90,90),      white = Color3.fromRGB(255,255,255),
        }
    end
end
local C = GetColors(Cfg.theme or "dark")
local AcCol = {online=C.green, dnd=C.red, away=C.yel, offline=C.gray}
local TQ  = TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local TBk = TweenInfo.new(0.55, Enum.EasingStyle.Back, Enum.EasingDirection.Out)

-- â”€â”€ Helpers â”€â”€
local function Corner(r,p)
    local o = Instance.new("UICorner"); o.CornerRadius = UDim.new(0,r); o.Parent = p; return o
end
local function MkStroke(col,th,tr,p)
    local o = Instance.new("UIStroke"); o.Color=col; o.Thickness=th; o.Transparency=tr or 0
    o.ApplyStrokeMode = Enum.ApplyStrokeMode.Border; o.Parent = p; return o
end
local function Hover(btn,tc1,bg1,tc2,bg2)
    btn.MouseEnter:Connect(function() Tween:Create(btn,TQ,{TextColor3=tc1,BackgroundColor3=bg1}):Play() end)
    btn.MouseLeave:Connect(function() Tween:Create(btn,TQ,{TextColor3=tc2,BackgroundColor3=bg2}):Play() end)
end

if CoreGui:FindFirstChild("CoreXhubMain") then CoreGui.CoreXhubMain:Destroy() end
local Gui = Instance.new("ScreenGui"); Gui.Name = "CoreXhubMain"; Gui.Parent = CoreGui

local BASE_W, BASE_H = 600, 420
local curScale = math.clamp(Cfg.scale or 1.3, 1.0, 1.5)

local Win = Instance.new("Frame")
Win.Size             = UDim2.new(0, BASE_W*curScale, 0, BASE_H*curScale)
Win.Position         = UDim2.new(0.5,-(BASE_W*curScale)/2, 1.5, 0)
Win.BackgroundColor3 = C.bg
Win.BorderSizePixel  = 0
Win.ClipsDescendants = true
Win.Parent = Gui
Corner(8, Win)

-- Snow effect
task.spawn(function()
    while Win and Win.Parent do
        task.wait(0.1)
        local s = Instance.new("Frame")
        local sz = math.random(2,4)
        s.Size = UDim2.new(0,sz,0,sz)
        s.Position = UDim2.new(math.random(),0,0,-10)
        s.BackgroundColor3 = C.white
        s.BackgroundTransparency = math.random(40,80)/100
        s.BorderSizePixel = 0; s.Parent = Win
        Corner(100, s)
        local t = Tween:Create(s, TweenInfo.new(math.random(4,7), Enum.EasingStyle.Linear), {
            Position = UDim2.new(s.Position.X.Scale,0,1,10),
            BackgroundTransparency = 1
        })
        t:Play(); t.Completed:Connect(function() s:Destroy() end)
    end
end)

local sliderDragging = false
do
    local dg, dIn, dSt, dPs
    Win.InputBegan:Connect(function(i)
        if sliderDragging then return end
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
            dg = true; dSt = i.Position; dPs = Win.Position
            i.Changed:Connect(function()
                if i.UserInputState == Enum.UserInputState.End then dg = false end
            end)
        end
    end)
    Win.InputChanged:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch then
            dIn = i
        end
    end)
    UIS.InputChanged:Connect(function(i)
        if i == dIn and dg and not sliderDragging then
            local d = i.Position - dSt
            Win.Position = UDim2.new(dPs.X.Scale, dPs.X.Offset+d.X, dPs.Y.Scale, dPs.Y.Offset+d.Y)
        end
    end)
    UIS.InputEnded:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 then dg = false end
    end)
end

local Side = Instance.new("Frame")
Side.Size = UDim2.new(0,160,1,0); Side.BackgroundColor3 = C.panel
Side.BorderSizePixel = 0; Side.Parent = Win
MkStroke(C.bord,1,0,Side)

-- Core-Xhub label: centered horizontally to match tabs area
local HubLbl = Instance.new("TextLabel")
HubLbl.Size = UDim2.new(1,-16,0,26); HubLbl.Position = UDim2.new(0,8,0,10)
HubLbl.BackgroundTransparency = 1; HubLbl.Text = "Core-Xhub"
HubLbl.TextColor3 = C.red; HubLbl.Font = Enum.Font.Code; HubLbl.TextSize = 13
HubLbl.TextXAlignment = Enum.TextXAlignment.Center; HubLbl.Parent = Side

local HubSep = Instance.new("Frame"); HubSep.Size = UDim2.new(1,-16,0,1)
HubSep.Position = UDim2.new(0,8,0,38); HubSep.BackgroundColor3 = C.bord
HubSep.BorderSizePixel = 0; HubSep.Parent = Side

local TabScroll = Instance.new("ScrollingFrame")
TabScroll.Size = UDim2.new(1,0,1,-110); TabScroll.Position = UDim2.new(0,0,0,44)
TabScroll.BackgroundTransparency = 1; TabScroll.ScrollBarThickness = 2
TabScroll.ScrollBarImageColor3 = C.red; TabScroll.BorderSizePixel = 0; TabScroll.Parent = Side
local TSL = Instance.new("UIListLayout"); TSL.SortOrder = Enum.SortOrder.LayoutOrder
TSL.Padding = UDim.new(0,4); TSL.Parent = TabScroll
local TSP = Instance.new("UIPadding"); TSP.PaddingLeft = UDim.new(0,8)
TSP.PaddingRight = UDim.new(0,8); TSP.PaddingTop = UDim.new(0,6); TSP.Parent = TabScroll
TSL:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
    TabScroll.CanvasSize = UDim2.new(0,0,0,TSL.AbsoluteContentSize.Y+12)
end)

local Bot = Instance.new("Frame")
Bot.Size = UDim2.new(0,160,0,110); Bot.Position = UDim2.new(0,0,1,-110)
Bot.BackgroundColor3 = C.panel; Bot.BorderSizePixel = 0; Bot.Parent = Win
local BotSep = Instance.new("Frame"); BotSep.Size = UDim2.new(1,-16,0,1)
BotSep.Position = UDim2.new(0,8,0,0); BotSep.BackgroundColor3 = C.bord
BotSep.BorderSizePixel = 0; BotSep.Parent = Bot

local FrTabBtn = Instance.new("TextButton")
FrTabBtn.Size = UDim2.new(1,-16,0,24); FrTabBtn.Position = UDim2.new(0,8,0,6)
FrTabBtn.BackgroundColor3 = C.p2; FrTabBtn.Text = "ًں‘¥ "..T.friends
FrTabBtn.TextColor3 = C.sub; FrTabBtn.Font = Enum.Font.Code
FrTabBtn.TextSize = 11; FrTabBtn.AutoButtonColor = false; FrTabBtn.Parent = Bot
Corner(4,FrTabBtn); Hover(FrTabBtn, C.text,C.bord, C.sub,C.p2)

local AvFr = Instance.new("Frame"); AvFr.Size = UDim2.new(0,40,0,40)
AvFr.Position = UDim2.new(0,10,0,36); AvFr.BackgroundColor3 = C.bord
AvFr.BorderSizePixel = 0; AvFr.Parent = Bot; Corner(100,AvFr)
local AvImg = Instance.new("ImageLabel"); AvImg.Size = UDim2.new(1,0,1,0)
AvImg.BackgroundTransparency = 1; AvImg.Parent = AvFr; Corner(100,AvImg)

local ActDot = Instance.new("TextButton")
ActDot.Size = UDim2.new(0,14,0,14)
ActDot.Position = UDim2.new(1,-4,1,-4)
ActDot.BackgroundColor3 = AcCol[Cfg.activity or "online"]
ActDot.BorderSizePixel = 0; ActDot.Text = ""; ActDot.AutoButtonColor = false
ActDot.ZIndex = 5; ActDot.Parent = AvFr
Corner(100,ActDot)
MkStroke(Color3.fromRGB(0,0,0),2,0,ActDot)

task.spawn(function()
    while ActDot and ActDot.Parent do
        if Cfg.activity == "online" then
            Tween:Create(ActDot,TweenInfo.new(1,Enum.EasingStyle.Sine,Enum.EasingDirection.InOut),
                {BackgroundColor3=Color3.fromRGB(40,200,80)}):Play()
            task.wait(1)
            Tween:Create(ActDot,TweenInfo.new(1,Enum.EasingStyle.Sine,Enum.EasingDirection.InOut),
                {BackgroundColor3=C.green}):Play()
        end
        task.wait(1)
    end
end)

local ActPopup = Instance.new("Frame")
ActPopup.Size = UDim2.new(0,140,0,100)
ActPopup.Position = UDim2.new(0,56,1,-118)
ActPopup.BackgroundColor3 = C.panel
ActPopup.BorderSizePixel = 0; ActPopup.Visible = false; ActPopup.ZIndex = 50
ActPopup.Parent = Win
Corner(6,ActPopup); MkStroke(C.bord,1,0,ActPopup)

local AcOpts = {
    {key="online", col=C.green},
    {key="dnd",    col=C.red},
    {key="away",   col=C.yel},
}
local AcPopBtns = {}
for i, opt in ipairs(AcOpts) do
    local b = Instance.new("TextButton")
    b.Size = UDim2.new(1,-10,0,28)
    b.Position = UDim2.new(0,5,0,4+(i-1)*31)
    b.BackgroundColor3 = Cfg.activity==opt.key and Color3.fromRGB(24,24,24) or C.p2
    b.AutoButtonColor = false; b.ZIndex = 51; b.Parent = ActPopup
    Corner(4,b)
    local dot2 = Instance.new("Frame"); dot2.Size = UDim2.new(0,9,0,9)
    dot2.Position = UDim2.new(0,9,0.5,-4); dot2.BackgroundColor3 = opt.col
    dot2.BorderSizePixel = 0; dot2.ZIndex = 52; dot2.Parent = b; Corner(100,dot2)
    local lbl2 = Instance.new("TextLabel"); lbl2.Size = UDim2.new(1,-26,1,0)
    lbl2.Position = UDim2.new(0,24,0,0); lbl2.BackgroundTransparency = 1
    lbl2.TextColor3 = Cfg.activity==opt.key and C.text or C.sub
    lbl2.Font = Enum.Font.Code; lbl2.TextSize = 11; lbl2.ZIndex = 52
    lbl2.TextXAlignment = Enum.TextXAlignment.Left; lbl2.Parent = b
    AcPopBtns[i] = {b=b, l=lbl2, key=opt.key, col=opt.col}
    local oKey, oCol = opt.key, opt.col
    b.MouseButton1Click:Connect(function()
        Cfg.activity = oKey
        -- Update dot color immediately based on new activity
        local newCol = AcCol[oKey]
        if newCol then ActDot.BackgroundColor3 = newCol end
        SaveCfg(Cfg)
        ActPopup.Visible = false
        for j, ab in ipairs(AcPopBtns) do
            local isAc = AcOpts[j].key == oKey
            Tween:Create(ab.b,TQ,{BackgroundColor3=isAc and Color3.fromRGB(24,24,24) or C.p2}):Play()
            Tween:Create(ab.l,TQ,{TextColor3=isAc and C.text or C.sub}):Play()
        end
    end)
end

ActDot.MouseButton1Click:Connect(function()
    ActPopup.Visible = not ActPopup.Visible
end)

local function UpdateActPopupLabels()
    local labels = {T.online, T.dnd, T.away}
    for i, ab in ipairs(AcPopBtns) do
        ab.l.Text = labels[i]
    end
end
UpdateActPopupLabels()

local PnLbl = Instance.new("TextLabel"); PnLbl.Size = UDim2.new(0,80,0,16)
PnLbl.Position = UDim2.new(0,58,0,38); PnLbl.BackgroundTransparency = 1
PnLbl.Text = player.DisplayName; PnLbl.TextColor3 = C.text
PnLbl.Font = Enum.Font.GothamBold; PnLbl.TextSize = 11
PnLbl.TextXAlignment = Enum.TextXAlignment.Left
PnLbl.TextTruncate = Enum.TextTruncate.AtEnd; PnLbl.Parent = Bot

local UnLbl = Instance.new("TextLabel"); UnLbl.Size = UDim2.new(0,80,0,14)
UnLbl.Position = UDim2.new(0,58,0,55); UnLbl.BackgroundTransparency = 1
UnLbl.Text = "@"..AccountName; UnLbl.TextColor3 = C.sub
UnLbl.Font = Enum.Font.Code; UnLbl.TextSize = 10
UnLbl.TextXAlignment = Enum.TextXAlignment.Left
UnLbl.TextTruncate = Enum.TextTruncate.AtEnd; UnLbl.Parent = Bot

-- Icon buttons: Settings on the RIGHT of Notifications
local function MakeIconBtn(x,txt)
    local b = Instance.new("TextButton"); b.Size = UDim2.new(0,26,0,26)
    b.Position = UDim2.new(0,x,0,76); b.BackgroundColor3 = C.p2; b.Text = txt
    b.TextColor3 = C.sub; b.Font = Enum.Font.GothamBold; b.TextSize = 14
    b.AutoButtonColor = false; b.Parent = Bot; Corner(5,b)
    Hover(b,C.text,C.bord,C.sub,C.p2); return b
end
-- Notifications first (left), Settings second (right)
local NotBtn = MakeIconBtn(58,"ًں””")
local SetBtn = MakeIconBtn(88,"âڑ™")

local NBdg = Instance.new("Frame"); NBdg.Size = UDim2.new(0,13,0,13)
NBdg.Position = UDim2.new(1,-5,0,-5); NBdg.BackgroundColor3 = C.red
NBdg.BorderSizePixel = 0; NBdg.Visible = false; NBdg.Parent = NotBtn; Corner(100,NBdg)
local NBdgL = Instance.new("TextLabel"); NBdgL.Size = UDim2.new(1,0,1,0)
NBdgL.BackgroundTransparency = 1; NBdgL.Text = "0"; NBdgL.TextColor3 = C.white
NBdgL.Font = Enum.Font.GothamBold; NBdgL.TextSize = 8; NBdgL.Parent = NBdg
local notifCnt = 0
local function UpdateBadge() NBdg.Visible = notifCnt>0; NBdgL.Text = tostring(notifCnt) end

task.spawn(function()
    local ok,id = pcall(function() return Players:GetUserIdFromNameAsync(AccountName) end)
    if ok and id then
        local ok2,url = pcall(function()
            return Players:GetUserThumbnailAsync(id,Enum.ThumbnailType.HeadShot,Enum.ThumbnailSize.Size100x100)
        end)
        if ok2 then AvImg.Image = url end
    end
end)

local Cont = Instance.new("Frame")
Cont.Size = UDim2.new(1,-160,1,0); Cont.Position = UDim2.new(0,160,0,0)
Cont.BackgroundTransparency = 1; Cont.ClipsDescendants = true; Cont.Parent = Win

local Pages = {}; local curPage = nil
local function MkPage(name)
    local p = Instance.new("Frame"); p.Size = UDim2.new(1,0,1,0)
    p.BackgroundTransparency = 1; p.Visible = false
    p.ClipsDescendants = true; p.Parent = Cont
    Pages[name] = p; return p
end
local function ShowPage(name)
    for n,p in pairs(Pages) do p.Visible = (n==name) end
    curPage = name
    ActPopup.Visible = false
end

local PageHeaders = {}
local function PageHeader(page, icon, titleKey)
    local lbl = Instance.new("TextLabel"); lbl.Size = UDim2.new(1,-20,0,36)
    lbl.Position = UDim2.new(0,10,0,8); lbl.BackgroundTransparency = 1
    lbl.Text = icon.."  "..T[titleKey]; lbl.TextColor3 = C.red
    lbl.Font = Enum.Font.Code; lbl.TextSize = 17
    lbl.TextXAlignment = Enum.TextXAlignment.Left; lbl.Parent = page
    local bk = Instance.new("TextButton"); bk.Size = UDim2.new(0,70,0,24)
    bk.Position = UDim2.new(1,-80,0,14); bk.BackgroundColor3 = C.p2
    bk.Text = T.back; bk.TextColor3 = C.sub; bk.Font = Enum.Font.Code
    bk.TextSize = 11; bk.AutoButtonColor = false; bk.Parent = page; Corner(4,bk)
    Hover(bk,C.text,C.bord,C.sub,C.p2)
    bk.MouseButton1Click:Connect(function() ShowPage("main") end)
    local sep = Instance.new("Frame"); sep.Size = UDim2.new(1,-20,0,1)
    sep.Position = UDim2.new(0,10,0,46); sep.BackgroundColor3 = C.bord
    sep.BorderSizePixel = 0; sep.Parent = page
    PageHeaders[titleKey] = {lbl=lbl, bk=bk, icon=icon}
end

local MainPg = MkPage("main")

local GameNL = Instance.new("TextLabel"); GameNL.Size = UDim2.new(1,-20,0,36)
GameNL.Position = UDim2.new(0,10,0,10); GameNL.BackgroundTransparency = 1; GameNL.Text = ""
GameNL.TextColor3 = C.red; GameNL.Font = Enum.Font.Code; GameNL.TextSize = 16
GameNL.TextXAlignment = Enum.TextXAlignment.Left; GameNL.Parent = MainPg

local GSep = Instance.new("Frame"); GSep.Size = UDim2.new(1,-20,0,1)
GSep.Position = UDim2.new(0,10,0,48); GSep.BackgroundColor3 = C.red
GSep.BorderSizePixel = 0; GSep.Parent = MainPg

local GameDL = Instance.new("TextLabel"); GameDL.Size = UDim2.new(1,-20,0,68)
GameDL.Position = UDim2.new(0,10,0,56); GameDL.BackgroundTransparency = 1; GameDL.Text = ""
GameDL.TextColor3 = C.sub; GameDL.Font = Enum.Font.Code; GameDL.TextSize = 12
GameDL.TextXAlignment = Enum.TextXAlignment.Left; GameDL.TextWrapped = true; GameDL.Parent = MainPg

local RunBtn = Instance.new("TextButton"); RunBtn.Size = UDim2.new(1,-20,0,44)
RunBtn.Position = UDim2.new(0,10,0,140); RunBtn.BackgroundColor3 = Color3.fromRGB(34,28,0)
RunBtn.Text = T.run; RunBtn.TextColor3 = C.yel; RunBtn.Font = Enum.Font.Code
RunBtn.TextSize = 15; RunBtn.AutoButtonColor = false; RunBtn.Parent = MainPg; Corner(6,RunBtn)
local RunStr = MkStroke(C.yel,1,0.4,RunBtn)
RunBtn.MouseEnter:Connect(function()
    Tween:Create(RunStr,TQ,{Transparency=0}):Play()
    Tween:Create(RunBtn,TQ,{BackgroundColor3=Color3.fromRGB(52,42,0)}):Play()
end)
RunBtn.MouseLeave:Connect(function()
    Tween:Create(RunStr,TQ,{Transparency=0.4}):Play()
    Tween:Create(RunBtn,TQ,{BackgroundColor3=Color3.fromRGB(34,28,0)}):Play()
end)

local CopyBtn = Instance.new("TextButton"); CopyBtn.Size = UDim2.new(1,-20,0,44)
CopyBtn.Position = UDim2.new(0,10,0,194); CopyBtn.BackgroundColor3 = Color3.fromRGB(16,16,34)
CopyBtn.Text = T.copy; CopyBtn.TextColor3 = C.blue; CopyBtn.Font = Enum.Font.Code
CopyBtn.TextSize = 15; CopyBtn.AutoButtonColor = false; CopyBtn.Parent = MainPg; Corner(6,CopyBtn)
local CopyStr = MkStroke(C.blue,1,0.4,CopyBtn)
CopyBtn.MouseEnter:Connect(function()
    Tween:Create(CopyStr,TQ,{Transparency=0}):Play()
    Tween:Create(CopyBtn,TQ,{BackgroundColor3=Color3.fromRGB(24,24,52)}):Play()
end)
CopyBtn.MouseLeave:Connect(function()
    Tween:Create(CopyStr,TQ,{Transparency=0.4}):Play()
    Tween:Create(CopyBtn,TQ,{BackgroundColor3=Color3.fromRGB(16,16,34)}):Play()
end)

local TabsData = {
    {
        name = "100 Waves Later",
        desc = "Script for 100 Waves Later\nAdds features and tools for the game",
        link = "https://yoursite.com/script1",
        run  = function() print("Running 100 Waves Later!") end,
    },
    {
        name = "Slime RNG",
        desc = "Script for Slime RNG\nAdds features and tools for the game",
        link = "https://yoursite.com/script2",
        run  = function() print("Running Slime RNG!") end,
    },
}
local activeTab = nil; local tabBtns = {}; local curRun = nil; local curLink = nil

local function SelectTab(i)
    if activeTab == i then return end
    if activeTab and tabBtns[activeTab] then
        local b = tabBtns[activeTab]
        Tween:Create(b,TQ,{BackgroundColor3=C.p2,TextColor3=C.sub}):Play()
        local s = b:FindFirstChildWhichIsA("UIStroke")
        if s then Tween:Create(s,TQ,{Transparency=1}):Play() end
    end
    activeTab = i; local tab = TabsData[i]; local btn = tabBtns[i]
    Tween:Create(btn,TQ,{BackgroundColor3=Color3.fromRGB(30,6,6),TextColor3=C.red}):Play()
    local s = btn:FindFirstChildWhichIsA("UIStroke")
    if s then Tween:Create(s,TQ,{Transparency=0}):Play() end
    GameNL.Text = tab.name; GameDL.Text = tab.desc; curRun = tab.run; curLink = tab.link
    RunBtn.Text = T.run; RunBtn.TextColor3 = C.yel
    Tween:Create(RunBtn,TQ,{BackgroundColor3=Color3.fromRGB(34,28,0)}):Play()
    Tween:Create(RunStr,TQ,{Color=C.yel}):Play()
    CopyBtn.Text = T.copy; CopyBtn.TextColor3 = C.blue
    Tween:Create(CopyBtn,TQ,{BackgroundColor3=Color3.fromRGB(16,16,34)}):Play()
    Tween:Create(CopyStr,TQ,{Color=C.blue}):Play()
    -- Only go to main page if we're not already on a different page
    if curPage == "main" or curPage == nil then
        ShowPage("main")
    end
end

for i,tab in ipairs(TabsData) do
    local b = Instance.new("TextButton"); b.Size = UDim2.new(1,0,0,36)
    b.BackgroundColor3 = C.p2; b.Text = tab.name; b.TextColor3 = C.sub
    b.Font = Enum.Font.Code; b.TextSize = 12; b.AutoButtonColor = false
    b.TextTruncate = Enum.TextTruncate.AtEnd; b.LayoutOrder = i; b.Parent = TabScroll
    Corner(6,b); local str = MkStroke(C.red,1,1,b)
    b.MouseEnter:Connect(function()
        if activeTab ~= i then
            Tween:Create(b,TQ,{BackgroundColor3=C.bord,TextColor3=C.text}):Play()
            Tween:Create(str,TQ,{Transparency=0.3}):Play()
        end
    end)
    b.MouseLeave:Connect(function()
        if activeTab ~= i then
            Tween:Create(b,TQ,{BackgroundColor3=C.p2,TextColor3=C.sub}):Play()
            Tween:Create(str,TQ,{Transparency=1}):Play()
        end
    end)
    b.MouseButton1Click:Connect(function() SelectTab(i) end)
    tabBtns[i] = b
end
SelectTab(1)

local isRunning = false
RunBtn.MouseButton1Click:Connect(function()
    if isRunning or not curRun then return end
    isRunning = true
    RunBtn.Text = T.running; RunBtn.TextColor3 = C.green
    Tween:Create(RunBtn,TQ,{BackgroundColor3=Color3.fromRGB(8,32,8)}):Play()
    Tween:Create(RunStr,TQ,{Color=C.green}):Play()
    task.spawn(curRun); task.wait(2.5); isRunning = false
    RunBtn.Text = T.run; RunBtn.TextColor3 = C.yel
    Tween:Create(RunBtn,TQ,{BackgroundColor3=Color3.fromRGB(34,28,0)}):Play()
    Tween:Create(RunStr,TQ,{Color=C.yel}):Play()
end)
CopyBtn.MouseButton1Click:Connect(function()
    if not curLink then return end
    pcall(function() setclipboard(curLink) end)
    CopyBtn.Text = T.copied; CopyBtn.TextColor3 = C.green
    Tween:Create(CopyBtn,TQ,{BackgroundColor3=Color3.fromRGB(8,32,8)}):Play()
    Tween:Create(CopyStr,TQ,{Color=C.green}):Play()
    task.wait(2)
    CopyBtn.Text = T.copy; CopyBtn.TextColor3 = C.blue
    Tween:Create(CopyBtn,TQ,{BackgroundColor3=Color3.fromRGB(16,16,34)}):Play()
    Tween:Create(CopyStr,TQ,{Color=C.blue}):Play()
end)

-- â•گâ•گâ•گâ•گâ•گâ•گâ•گâ•گâ•گâ•گâ•گâ•گâ•گâ•گâ•گâ•گâ•گâ•گ SETTINGS PAGE â•گâ•گâ•گâ•گâ•گâ•گâ•گâ•گâ•گâ•گâ•گâ•گâ•گâ•گâ•گâ•گâ•گâ•گ
local SetPg = MkPage("settings")
PageHeader(SetPg,"âڑ™","settings")

local SetSc = Instance.new("ScrollingFrame"); SetSc.Size = UDim2.new(1,0,1,-52)
SetSc.Position = UDim2.new(0,0,0,52); SetSc.BackgroundTransparency = 1
SetSc.ScrollBarThickness = 3; SetSc.ScrollBarImageColor3 = C.red
SetSc.BorderSizePixel = 0; SetSc.CanvasSize = UDim2.new(0,0,0,560); SetSc.Parent = SetPg

local function STitle(y, txt)
    local l = Instance.new("TextLabel"); l.Size = UDim2.new(1,-20,0,26)
    l.Position = UDim2.new(0,10,0,y); l.BackgroundTransparency = 1
    l.Text = txt; l.TextColor3 = C.red; l.Font = Enum.Font.Code
    l.TextSize = 12; l.TextXAlignment = Enum.TextXAlignment.Left; l.Parent = SetSc
    return l
end
local function SSep(y)
    local f = Instance.new("Frame"); f.Size = UDim2.new(1,-20,0,1)
    f.Position = UDim2.new(0,10,0,y); f.BackgroundColor3 = C.bord
    f.BorderSizePixel = 0; f.Parent = SetSc
end

-- [ Language ]
local LangTitle = STitle(6,"")
local function MkLB(x,code,lbl)
    local active = Cfg.lang == code
    local b = Instance.new("TextButton"); b.Size = UDim2.new(0,126,0,34)
    b.Position = UDim2.new(0,x,0,34)
    b.BackgroundColor3 = active and Color3.fromRGB(34,6,6) or C.p2
    b.Text = lbl; b.TextColor3 = active and C.red or C.sub
    b.Font = Enum.Font.Code; b.TextSize = 12; b.AutoButtonColor = false
    b.Parent = SetSc; Corner(6,b); return b
end
local LbAR = MkLB(10, "ar","ًں‡¸ًں‡¦  ط§ظ„ط¹ط±ط¨ظٹط©")
local LbEN = MkLB(142,"en","ًں‡؛ًں‡¸  English")
local function RefLangBtns()
    Tween:Create(LbAR,TQ,{BackgroundColor3=Cfg.lang=="ar" and Color3.fromRGB(34,6,6) or C.p2,
        TextColor3=Cfg.lang=="ar" and C.red or C.sub}):Play()
    Tween:Create(LbEN,TQ,{BackgroundColor3=Cfg.lang=="en" and Color3.fromRGB(34,6,6) or C.p2,
        TextColor3=Cfg.lang=="en" and C.red or C.sub}):Play()
end
SSep(76)

-- [ Auto Verify ]
local AVTitle = STitle(82,"")
local avState = Cfg.autoVerify == true
local AVBtn = Instance.new("TextButton"); AVBtn.Size = UDim2.new(1,-20,0,34)
AVBtn.Position = UDim2.new(0,10,0,110)
AVBtn.BackgroundColor3 = avState and Color3.fromRGB(6,28,6) or C.p2
AVBtn.Text = (avState and "âœ“  " or "âœ—  ")..T.autoVerify
AVBtn.TextColor3 = avState and C.green or C.sub; AVBtn.Font = Enum.Font.Code
AVBtn.TextSize = 13; AVBtn.AutoButtonColor = false; AVBtn.Parent = SetSc; Corner(6,AVBtn)
AVBtn.MouseButton1Click:Connect(function()
    avState = not avState; Cfg.autoVerify = avState; SaveCfg(Cfg)
    AVBtn.Text = (avState and "âœ“  " or "âœ—  ")..T.autoVerify
    Tween:Create(AVBtn,TQ,{
        BackgroundColor3 = avState and Color3.fromRGB(6,28,6) or C.p2,
        TextColor3 = avState and C.green or C.sub
    }):Play()
end)
SSep(152)

-- [ Menu Scale ]  range: 1.0x to 1.5x
local ScaleTitle = STitle(158,"")
local ScValL = Instance.new("TextLabel"); ScValL.Size = UDim2.new(0,50,0,22)
ScValL.Position = UDim2.new(1,-60,0,158); ScValL.BackgroundTransparency = 1
ScValL.Text = string.format("%.1f",curScale).."x"; ScValL.TextColor3 = C.green
ScValL.Font = Enum.Font.Code; ScValL.TextSize = 12
ScValL.TextXAlignment = Enum.TextXAlignment.Right; ScValL.Parent = SetSc

local SlTr = Instance.new("Frame"); SlTr.Size = UDim2.new(1,-20,0,8)
SlTr.Position = UDim2.new(0,10,0,190); SlTr.BackgroundColor3 = C.p2
SlTr.BorderSizePixel = 0; SlTr.Parent = SetSc; Corner(8,SlTr); MkStroke(C.bord,1,0,SlTr)
-- Scale range: 1.0 to 1.5 (so offset=1.0, range=0.5)
local rel0 = (curScale-1.0)/0.5
local SlFl = Instance.new("Frame"); SlFl.Size = UDim2.new(rel0,0,1,0)
SlFl.BackgroundColor3 = C.red; SlFl.BorderSizePixel = 0; SlFl.Parent = SlTr; Corner(8,SlFl)
local SlKn = Instance.new("Frame"); SlKn.Size = UDim2.new(0,16,0,16)
SlKn.AnchorPoint = Vector2.new(0.5,0.5); SlKn.Position = UDim2.new(rel0,0,0.5,0)
SlKn.BackgroundColor3 = C.white; SlKn.BorderSizePixel = 0; SlKn.Parent = SlTr
Corner(100,SlKn); MkStroke(C.red,1,0,SlKn)

local function ApplyScale(r)
    r = math.clamp(r,0,1); curScale = 1.0+r*0.5; Cfg.scale = curScale; SaveCfg(Cfg)
    ScValL.Text = string.format("%.1f",curScale).."x"
    SlFl.Size = UDim2.new(r,0,1,0); SlKn.Position = UDim2.new(r,0,0.5,0)
    Win.Size = UDim2.new(0,BASE_W*curScale,0,BASE_H*curScale)
end

SlKn.InputBegan:Connect(function(i)
    if i.UserInputType == Enum.UserInputType.MouseButton1 then sliderDragging = true end
end)
SlTr.InputBegan:Connect(function(i)
    if i.UserInputType == Enum.UserInputType.MouseButton1 then
        sliderDragging = true
        ApplyScale((i.Position.X - SlTr.AbsolutePosition.X) / SlTr.AbsoluteSize.X)
    end
end)
UIS.InputEnded:Connect(function(i)
    if i.UserInputType == Enum.UserInputType.MouseButton1 then sliderDragging = false end
end)
UIS.InputChanged:Connect(function(i)
    if sliderDragging and i.UserInputType == Enum.UserInputType.MouseMovement then
        ApplyScale((i.Position.X - SlTr.AbsolutePosition.X) / SlTr.AbsoluteSize.X)
    end
end)
SSep(207)

-- [ Personal ID ]
local IDTitle = STitle(213,"")
local IDRow = Instance.new("Frame"); IDRow.Size = UDim2.new(1,-20,0,42)
IDRow.Position = UDim2.new(0,10,0,241); IDRow.BackgroundColor3 = C.p2
IDRow.BorderSizePixel = 0; IDRow.Parent = SetSc; Corner(6,IDRow)

local IDL = Instance.new("TextLabel"); IDL.Size = UDim2.new(1,-148,1,0)
IDL.Position = UDim2.new(0,12,0,0); IDL.BackgroundTransparency = 1
IDL.Text = string.rep("â€¢",20); IDL.TextColor3 = C.sub
IDL.Font = Enum.Font.Code; IDL.TextSize = 11
IDL.TextXAlignment = Enum.TextXAlignment.Left; IDL.Parent = IDRow

local IDSBtn = Instance.new("TextButton"); IDSBtn.Size = UDim2.new(0,52,0,28)
IDSBtn.Position = UDim2.new(1,-132,0.5,-14)
IDSBtn.BackgroundColor3 = Color3.fromRGB(34,6,6)
IDSBtn.Text = T.show; IDSBtn.TextColor3 = C.red
IDSBtn.Font = Enum.Font.Code; IDSBtn.TextSize = 11
IDSBtn.AutoButtonColor = false; IDSBtn.Parent = IDRow; Corner(4,IDSBtn)

local IDCBtn = Instance.new("TextButton"); IDCBtn.Size = UDim2.new(0,52,0,28)
IDCBtn.Position = UDim2.new(1,-70,0.5,-14)
IDCBtn.BackgroundColor3 = Color3.fromRGB(10,16,34)
IDCBtn.Text = T.copyID; IDCBtn.TextColor3 = C.blue
IDCBtn.Font = Enum.Font.Code; IDCBtn.TextSize = 11
IDCBtn.AutoButtonColor = false; IDCBtn.Parent = IDRow; Corner(4,IDCBtn)

local idVis = false
IDSBtn.MouseButton1Click:Connect(function()
    idVis = not idVis
    IDL.Text = idVis and PersonalID or string.rep("â€¢",20)
    IDL.TextColor3 = idVis and C.green or C.sub
    IDSBtn.Text = idVis and T.hide or T.show
end)
IDCBtn.MouseButton1Click:Connect(function()
    pcall(function() setclipboard(PersonalID) end)
    IDCBtn.Text = "âœ“"; IDCBtn.TextColor3 = C.green
    task.wait(1.5)
    IDCBtn.Text = T.copyID; IDCBtn.TextColor3 = C.blue
end)
SSep(293)

-- [ Theme Toggle ]
local ThemeTitle = STitle(299,"")
local themeState = (Cfg.theme or "dark") == "dark"
local ThemeBtn = Instance.new("TextButton"); ThemeBtn.Size = UDim2.new(1,-20,0,34)
ThemeBtn.Position = UDim2.new(0,10,0,327)
ThemeBtn.BackgroundColor3 = themeState and C.p2 or Color3.fromRGB(200,200,210)
ThemeBtn.Font = Enum.Font.Code; ThemeBtn.TextSize = 13; ThemeBtn.AutoButtonColor = false
ThemeBtn.Parent = SetSc; Corner(6,ThemeBtn)
local function UpdateThemeBtn()
    local isDark = (Cfg.theme == "dark")
    ThemeBtn.Text = (isDark and "ًںŒ™  " or "âک€  ")..(isDark and T.dark or T.light)
    ThemeBtn.TextColor3 = isDark and C.sub or Color3.fromRGB(80,80,100)
    ThemeBtn.BackgroundColor3 = isDark and C.p2 or Color3.fromRGB(200,200,215)
end
UpdateThemeBtn()
ThemeBtn.MouseButton1Click:Connect(function()
    Cfg.theme = (Cfg.theme == "dark") and "light" or "dark"
    SaveCfg(Cfg)
    UpdateThemeBtn()
    -- Reload script to apply theme
    task.wait(0.3)
    Gui:Destroy()
    -- Re-execute (user must re-run script for full theme change)
end)
SSep(369)

-- [ DND Chats ]
local DndChatTitle = STitle(375,"")
local dndChatState = Cfg.dndChat == true
local DndChatBtn = Instance.new("TextButton"); DndChatBtn.Size = UDim2.new(1,-20,0,34)
DndChatBtn.Position = UDim2.new(0,10,0,403)
DndChatBtn.BackgroundColor3 = dndChatState and Color3.fromRGB(28,6,6) or C.p2
DndChatBtn.Text = (dndChatState and "âœ“  " or "âœ—  ")..T.dndChat
DndChatBtn.TextColor3 = dndChatState and C.red or C.sub
DndChatBtn.Font = Enum.Font.Code; DndChatBtn.TextSize = 12; DndChatBtn.AutoButtonColor = false
DndChatBtn.Parent = SetSc; Corner(6,DndChatBtn)
DndChatBtn.MouseButton1Click:Connect(function()
    dndChatState = not dndChatState; Cfg.dndChat = dndChatState; SaveCfg(Cfg)
    DndChatBtn.Text = (dndChatState and "âœ“  " or "âœ—  ")..T.dndChat
    Tween:Create(DndChatBtn,TQ,{
        BackgroundColor3 = dndChatState and Color3.fromRGB(28,6,6) or C.p2,
        TextColor3 = dndChatState and C.red or C.sub
    }):Play()
end)
SSep(445)

-- [ Lock Friend Requests ]
local LockFRTitle = STitle(451,"")
local lockFRState = Cfg.lockFriendRequests == true
local LockFRBtn = Instance.new("TextButton"); LockFRBtn.Size = UDim2.new(1,-20,0,34)
LockFRBtn.Position = UDim2.new(0,10,0,479)
LockFRBtn.BackgroundColor3 = lockFRState and Color3.fromRGB(28,6,6) or C.p2
LockFRBtn.Text = (lockFRState and "ًں”’  " or "ًں”“  ")..T.lockFR
LockFRBtn.TextColor3 = lockFRState and C.red or C.sub
LockFRBtn.Font = Enum.Font.Code; LockFRBtn.TextSize = 12; LockFRBtn.AutoButtonColor = false
LockFRBtn.Parent = SetSc; Corner(6,LockFRBtn)
LockFRBtn.MouseButton1Click:Connect(function()
    lockFRState = not lockFRState; Cfg.lockFriendRequests = lockFRState; SaveCfg(Cfg)
    LockFRBtn.Text = (lockFRState and "ًں”’  " or "ًں”“  ")..T.lockFR
    Tween:Create(LockFRBtn,TQ,{
        BackgroundColor3 = lockFRState and Color3.fromRGB(28,6,6) or C.p2,
        TextColor3 = lockFRState and C.red or C.sub
    }):Play()
end)
SSep(521)

-- [ Unload ]
local ULBtn = Instance.new("TextButton"); ULBtn.Size = UDim2.new(1,-20,0,40)
ULBtn.Position = UDim2.new(0,10,0,531)
ULBtn.BackgroundColor3 = Color3.fromRGB(28,6,6)
ULBtn.Text = "âڈڈ  "..T.unload; ULBtn.TextColor3 = C.red
ULBtn.Font = Enum.Font.Code; ULBtn.TextSize = 14
ULBtn.AutoButtonColor = false; ULBtn.Parent = SetSc; Corner(6,ULBtn)
local ULStr = MkStroke(C.red,1,0.5,ULBtn)
ULBtn.MouseEnter:Connect(function()
    Tween:Create(ULStr,TQ,{Transparency=0}):Play()
    Tween:Create(ULBtn,TQ,{BackgroundColor3=Color3.fromRGB(46,6,6)}):Play()
end)
ULBtn.MouseLeave:Connect(function()
    Tween:Create(ULStr,TQ,{Transparency=0.5}):Play()
    Tween:Create(ULBtn,TQ,{BackgroundColor3=Color3.fromRGB(28,6,6)}):Play()
end)
ULBtn.MouseButton1Click:Connect(function()
    Gui:Destroy()
end)

-- â•گâ•گâ•گâ•گâ•گâ•گâ•گâ•گâ•گâ•گâ•گâ•گâ•گâ•گâ•گâ•گâ•گâ•گ FRIENDS PAGE â•گâ•گâ•گâ•گâ•گâ•گâ•گâ•گâ•گâ•گâ•گâ•گâ•گâ•گâ•گâ•گâ•گâ•گ
local FrPg = MkPage("friends")
PageHeader(FrPg,"ًں‘¥","friends")

-- Top bar with Add + Refresh buttons
local AddFrBtn = Instance.new("TextButton"); AddFrBtn.Size = UDim2.new(0.55,-15,0,34)
AddFrBtn.Position = UDim2.new(0,10,0,54)
AddFrBtn.BackgroundColor3 = Color3.fromRGB(10,10,28)
AddFrBtn.Text = "ï¼‹  "..T.addFriend; AddFrBtn.TextColor3 = C.blue
AddFrBtn.Font = Enum.Font.Code; AddFrBtn.TextSize = 12
AddFrBtn.AutoButtonColor = false; AddFrBtn.Parent = FrPg; Corner(6,AddFrBtn)
local AFS = MkStroke(C.blue,1,0.5,AddFrBtn)
AddFrBtn.MouseEnter:Connect(function() Tween:Create(AFS,TQ,{Transparency=0}):Play() end)
AddFrBtn.MouseLeave:Connect(function() Tween:Create(AFS,TQ,{Transparency=0.5}):Play() end)

local FrRefBtn = Instance.new("TextButton"); FrRefBtn.Size = UDim2.new(0.45,-15,0,34)
FrRefBtn.Position = UDim2.new(0.55,5,0,54)
FrRefBtn.BackgroundColor3 = Color3.fromRGB(10,20,10)
FrRefBtn.Text = T.refresh; FrRefBtn.TextColor3 = C.green
FrRefBtn.Font = Enum.Font.Code; FrRefBtn.TextSize = 12
FrRefBtn.AutoButtonColor = false; FrRefBtn.Parent = FrPg; Corner(6,FrRefBtn)
local FRRS = MkStroke(C.green,1,0.5,FrRefBtn)
FrRefBtn.MouseEnter:Connect(function() Tween:Create(FRRS,TQ,{Transparency=0}):Play() end)
FrRefBtn.MouseLeave:Connect(function() Tween:Create(FRRS,TQ,{Transparency=0.5}):Play() end)

local FrSc = Instance.new("ScrollingFrame"); FrSc.Size = UDim2.new(1,0,1,-94)
FrSc.Position = UDim2.new(0,0,0,94); FrSc.BackgroundTransparency = 1
FrSc.ScrollBarThickness = 3; FrSc.ScrollBarImageColor3 = C.red
FrSc.BorderSizePixel = 0; FrSc.Parent = FrPg
local FrL = Instance.new("UIListLayout"); FrL.SortOrder = Enum.SortOrder.LayoutOrder
FrL.Padding = UDim.new(0,6); FrL.Parent = FrSc
do
    local p = Instance.new("UIPadding"); p.PaddingLeft = UDim.new(0,10)
    p.PaddingRight = UDim.new(0,10); p.PaddingTop = UDim.new(0,6); p.Parent = FrSc
end
FrL:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
    FrSc.CanvasSize = UDim2.new(0,0,0,FrL.AbsoluteContentSize.Y+12)
end)
local NoFrL = Instance.new("TextLabel"); NoFrL.Size = UDim2.new(1,0,0,34)
NoFrL.BackgroundTransparency = 1; NoFrL.Text = T.noFriends; NoFrL.TextColor3 = C.sub
NoFrL.Font = Enum.Font.Code; NoFrL.TextSize = 13; NoFrL.Parent = FrSc

-- Add Friend Overlay (by Personal ID only)
local AddOv = Instance.new("Frame"); AddOv.Size = UDim2.new(1,0,1,0)
AddOv.BackgroundColor3 = Color3.fromRGB(0,0,0); AddOv.BackgroundTransparency = 0.35
AddOv.Visible = false; AddOv.ZIndex = 20; AddOv.Parent = FrPg
local AddBox = Instance.new("Frame"); AddBox.Size = UDim2.new(0,288,0,148)
AddBox.Position = UDim2.new(0.5,-144,0.5,-74); AddBox.BackgroundColor3 = C.panel
AddBox.BorderSizePixel = 0; AddBox.ZIndex = 21; AddBox.Parent = AddOv
Corner(8,AddBox); MkStroke(C.bord,1,0,AddBox)

local function ZLbl(txt,y,size,col)
    local l = Instance.new("TextLabel"); l.Size = UDim2.new(1,-20,0,26)
    l.Position = UDim2.new(0,10,0,y); l.BackgroundTransparency = 1; l.Text = txt
    l.TextColor3 = col; l.Font = Enum.Font.Code; l.TextSize = size
    l.TextXAlignment = Enum.TextXAlignment.Left; l.ZIndex = 22; l.Parent = AddBox
    return l
end
local AddTitle = ZLbl("ï¼‹ "..T.addFriend,8,14,C.red)
local AddInp = Instance.new("TextBox"); AddInp.Size = UDim2.new(1,-20,0,36)
AddInp.Position = UDim2.new(0,10,0,40); AddInp.BackgroundColor3 = Color3.fromRGB(16,16,16)
AddInp.TextColor3 = C.text; AddInp.Font = Enum.Font.Code; AddInp.TextSize = 13
AddInp.PlaceholderText = T.enterID; AddInp.Text = ""; AddInp.ClearTextOnFocus = false
AddInp.ZIndex = 22; AddInp.Parent = AddBox; Corner(4,AddInp)
local AddInStr = MkStroke(C.bord,1,0,AddInp)
local AddStatusL = ZLbl("",82,10,C.red)

local function MkZBtn(x,w,txt,bg,tc)
    local b = Instance.new("TextButton"); b.Size = UDim2.new(0,w,0,32)
    b.Position = UDim2.new(0,x,0,104)
    b.BackgroundColor3 = bg; b.Text = txt; b.TextColor3 = tc
    b.Font = Enum.Font.Code; b.TextSize = 13; b.AutoButtonColor = false
    b.ZIndex = 22; b.Parent = AddBox; Corner(5,b); return b
end
local SendBtn2 = MkZBtn(10, 128, T.send,   Color3.fromRGB(6,28,6),  C.green)
local CnclBtn2 = MkZBtn(148,128, T.cancel, Color3.fromRGB(28,6,6),  C.red)

CnclBtn2.MouseButton1Click:Connect(function()
    AddOv.Visible = false; AddInp.Text = ""; AddStatusL.Text = ""
end)
AddFrBtn.MouseButton1Click:Connect(function()
    AddOv.Visible = true; AddInp:CaptureFocus()
end)

local RebuildFr

-- â•گâ•گâ•گâ•گâ•گâ•گâ•گâ•گâ•گâ•گâ•گâ•گâ•گâ•گâ•گâ•گâ•گâ•گ CHAT PAGE â•گâ•گâ•گâ•گâ•گâ•گâ•گâ•گâ•گâ•گâ•گâ•گâ•گâ•گâ•گâ•گâ•گâ•گ
local ChatPg = MkPage("chat")
local chatFriendID = nil  -- the friend ID we're currently chatting with
local chatFriendName = nil

local ChatHeader = Instance.new("TextLabel"); ChatHeader.Size = UDim2.new(1,-80,0,36)
ChatHeader.Position = UDim2.new(0,10,0,8); ChatHeader.BackgroundTransparency = 1
ChatHeader.Text = "ًں’¬  Chat"; ChatHeader.TextColor3 = C.red
ChatHeader.Font = Enum.Font.Code; ChatHeader.TextSize = 17
ChatHeader.TextXAlignment = Enum.TextXAlignment.Left; ChatHeader.Parent = ChatPg

local ChatBk = Instance.new("TextButton"); ChatBk.Size = UDim2.new(0,70,0,24)
ChatBk.Position = UDim2.new(1,-80,0,14); ChatBk.BackgroundColor3 = C.p2
ChatBk.Text = T.back; ChatBk.TextColor3 = C.sub; ChatBk.Font = Enum.Font.Code
ChatBk.TextSize = 11; ChatBk.AutoButtonColor = false; ChatBk.Parent = ChatPg; Corner(4,ChatBk)
Hover(ChatBk,C.text,C.bord,C.sub,C.p2)
ChatBk.MouseButton1Click:Connect(function() ShowPage("friends") end)

local ChatSep = Instance.new("Frame"); ChatSep.Size = UDim2.new(1,-20,0,1)
ChatSep.Position = UDim2.new(0,10,0,46); ChatSep.BackgroundColor3 = C.bord
ChatSep.BorderSizePixel = 0; ChatSep.Parent = ChatPg

local ChatMsgSc = Instance.new("ScrollingFrame"); ChatMsgSc.Size = UDim2.new(1,0,1,-100)
ChatMsgSc.Position = UDim2.new(0,0,0,52); ChatMsgSc.BackgroundTransparency = 1
ChatMsgSc.ScrollBarThickness = 3; ChatMsgSc.ScrollBarImageColor3 = C.red
ChatMsgSc.BorderSizePixel = 0; ChatMsgSc.Parent = ChatPg
local ChatML = Instance.new("UIListLayout"); ChatML.SortOrder = Enum.SortOrder.LayoutOrder
ChatML.Padding = UDim.new(0,4); ChatML.VerticalAlignment = Enum.VerticalAlignment.Bottom
ChatML.Parent = ChatMsgSc
do
    local p = Instance.new("UIPadding"); p.PaddingLeft = UDim.new(0,8)
    p.PaddingRight = UDim.new(0,8); p.PaddingBottom = UDim.new(0,6); p.Parent = ChatMsgSc
end
ChatML:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
    ChatMsgSc.CanvasSize = UDim2.new(0,0,0,ChatML.AbsoluteContentSize.Y+12)
    ChatMsgSc.CanvasPosition = Vector2.new(0,9999)
end)

local ChatInputRow = Instance.new("Frame"); ChatInputRow.Size = UDim2.new(1,-16,0,40)
ChatInputRow.Position = UDim2.new(0,8,1,-48); ChatInputRow.BackgroundColor3 = C.p2
ChatInputRow.BorderSizePixel = 0; ChatInputRow.Parent = ChatPg; Corner(8,ChatInputRow)
MkStroke(C.bord,1,0,ChatInputRow)

local ChatInp = Instance.new("TextBox"); ChatInp.Size = UDim2.new(1,-50,1,-8)
ChatInp.Position = UDim2.new(0,8,0,4); ChatInp.BackgroundTransparency = 1
ChatInp.TextColor3 = C.text; ChatInp.Font = Enum.Font.Code; ChatInp.TextSize = 12
ChatInp.PlaceholderText = T.typeMsg; ChatInp.Text = ""; ChatInp.ClearTextOnFocus = false
ChatInp.TextXAlignment = Enum.TextXAlignment.Left; ChatInp.Parent = ChatInputRow

local ChatSendBtn = Instance.new("TextButton"); ChatSendBtn.Size = UDim2.new(0,38,1,-8)
ChatSendBtn.Position = UDim2.new(1,-44,0,4); ChatSendBtn.BackgroundColor3 = Color3.fromRGB(6,28,6)
ChatSendBtn.Text = "â‍¤"; ChatSendBtn.TextColor3 = C.green
ChatSendBtn.Font = Enum.Font.GothamBold; ChatSendBtn.TextSize = 14
ChatSendBtn.AutoButtonColor = false; ChatSendBtn.Parent = ChatInputRow; Corner(6,ChatSendBtn)
Hover(ChatSendBtn,C.white,Color3.fromRGB(10,42,10),C.green,Color3.fromRGB(6,28,6))

local function AddChatBubble(sender, text, isSelf)
    local bubble = Instance.new("Frame")
    bubble.BackgroundColor3 = isSelf and Color3.fromRGB(6,28,6) or C.p2
    bubble.BorderSizePixel = 0; bubble.AutomaticSize = Enum.AutomaticSize.Y
    bubble.Size = UDim2.new(0.75,0,0,0)
    bubble.AnchorPoint = isSelf and Vector2.new(1,0) or Vector2.new(0,0)
    bubble.Position = isSelf and UDim2.new(1,0,0,0) or UDim2.new(0,0,0,0)
    bubble.LayoutOrder = #ChatMsgSc:GetChildren(); bubble.Parent = ChatMsgSc
    Corner(8,bubble)
    local nameL = Instance.new("TextLabel"); nameL.Size = UDim2.new(1,-16,0,16)
    nameL.Position = UDim2.new(0,8,0,4); nameL.BackgroundTransparency = 1
    nameL.Text = sender; nameL.TextColor3 = isSelf and C.green or C.blue
    nameL.Font = Enum.Font.GothamBold; nameL.TextSize = 10
    nameL.TextXAlignment = isSelf and Enum.TextXAlignment.Right or Enum.TextXAlignment.Left
    nameL.Parent = bubble
    local msgL = Instance.new("TextLabel"); msgL.Size = UDim2.new(1,-16,0,0)
    msgL.AutomaticSize = Enum.AutomaticSize.Y
    msgL.Position = UDim2.new(0,8,0,20); msgL.BackgroundTransparency = 1
    msgL.Text = text; msgL.TextColor3 = C.text; msgL.Font = Enum.Font.Code
    msgL.TextSize = 12; msgL.TextWrapped = true
    msgL.TextXAlignment = isSelf and Enum.TextXAlignment.Right or Enum.TextXAlignment.Left
    msgL.Parent = bubble
    local pad = Instance.new("UIPadding"); pad.PaddingBottom = UDim.new(0,8); pad.Parent = bubble
end

local function RebuildChat()
    for _,c in ipairs(ChatMsgSc:GetChildren()) do
        if c:IsA("Frame") then c:Destroy() end
    end
    if not chatFriendID then return end
    local msgs = ChatMessages[chatFriendID] or {}
    for _, m in ipairs(msgs) do
        AddChatBubble(m.sender, m.text, m.sender == AccountName)
    end
end

local function OpenChat(friendID, friendName)
    if Cfg.dndChat then return end  -- DND: block opening chat
    chatFriendID = friendID
    chatFriendName = friendName
    ChatHeader.Text = "ًں’¬  "..friendName
    RebuildChat()
    ShowPage("chat")
end

ChatSendBtn.MouseButton1Click:Connect(function()
    local txt = ChatInp.Text:match("^%s*(.-)%s*$")
    if txt == "" or not chatFriendID then return end
    if not ChatMessages[chatFriendID] then ChatMessages[chatFriendID] = {} end
    table.insert(ChatMessages[chatFriendID], {sender=AccountName, text=txt})
    AddChatBubble(AccountName, txt, true)
    ChatInp.Text = ""
end)
ChatInp.FocusLost:Connect(function(enter)
    if enter then
        local txt = ChatInp.Text:match("^%s*(.-)%s*$")
        if txt == "" or not chatFriendID then return end
        if not ChatMessages[chatFriendID] then ChatMessages[chatFriendID] = {} end
        table.insert(ChatMessages[chatFriendID], {sender=AccountName, text=txt})
        AddChatBubble(AccountName, txt, true)
        ChatInp.Text = ""
    end
end)

-- â•گâ•گâ•گâ•گâ•گâ•گâ•گâ•گâ•گâ•گâ•گâ•گâ•گâ•گâ•گâ•گâ•گâ•گ FRIEND CARDS â•گâ•گâ•گâ•گâ•گâ•گâ•گâ•گâ•گâ•گâ•گâ•گâ•گâ•گâ•گâ•گâ•گâ•گ
local function MkFrCard(fr, idx)
    local card = Instance.new("Frame"); card.Size = UDim2.new(1,0,0,62)
    card.BackgroundColor3 = C.p2; card.BorderSizePixel = 0
    card.LayoutOrder = idx; card.Parent = FrSc
    Corner(6,card); MkStroke(C.bord,1,0,card)

    local fAv = Instance.new("Frame"); fAv.Size = UDim2.new(0,38,0,38)
    fAv.Position = UDim2.new(0,10,0.5,-19); fAv.BackgroundColor3 = C.bord
    fAv.BorderSizePixel = 0; fAv.Parent = card; Corner(100,fAv)
    local fImg = Instance.new("ImageLabel"); fImg.Size = UDim2.new(1,0,1,0)
    fImg.BackgroundTransparency = 1; fImg.Parent = fAv; Corner(100,fImg)
    local fDot = Instance.new("Frame"); fDot.Size = UDim2.new(0,10,0,10)
    fDot.Position = UDim2.new(1,-3,1,-3); fDot.BackgroundColor3 = C.gray
    fDot.BorderSizePixel = 0; fDot.Parent = fAv; Corner(100,fDot)

    local fNL = Instance.new("TextLabel"); fNL.Size = UDim2.new(0,100,0,20)
    fNL.Position = UDim2.new(0,56,0,8); fNL.BackgroundTransparency = 1
    fNL.Text = fr.name; fNL.TextColor3 = C.text
    fNL.Font = Enum.Font.GothamBold; fNL.TextSize = 13
    fNL.TextXAlignment = Enum.TextXAlignment.Left; fNL.Parent = card

    local fGL = Instance.new("TextLabel"); fGL.Size = UDim2.new(0,100,0,15)
    fGL.Position = UDim2.new(0,56,0,30); fGL.BackgroundTransparency = 1
    fGL.Text = T.offline; fGL.TextColor3 = C.sub
    fGL.Font = Enum.Font.Code; fGL.TextSize = 10
    fGL.TextXAlignment = Enum.TextXAlignment.Left; fGL.Parent = card

    -- Pending request UI
    if PendingRequests[fr.id] then
        local pendL = Instance.new("TextLabel"); pendL.Size = UDim2.new(0,90,0,18)
        pendL.Position = UDim2.new(1,-152,0.5,-22); pendL.BackgroundTransparency = 1
        pendL.Text = T.pending; pendL.TextColor3 = C.yel
        pendL.Font = Enum.Font.Code; pendL.TextSize = 10; pendL.Parent = card

        local CancelBtn = Instance.new("TextButton"); CancelBtn.Size = UDim2.new(0,80,0,24)
        CancelBtn.Position = UDim2.new(1,-88,0.5,2)
        CancelBtn.BackgroundColor3 = Color3.fromRGB(28,20,0)
        CancelBtn.Text = T.cancelReq; CancelBtn.TextColor3 = C.yel
        CancelBtn.Font = Enum.Font.Code; CancelBtn.TextSize = 10
        CancelBtn.AutoButtonColor = false; CancelBtn.Parent = card; Corner(4,CancelBtn)
        MkStroke(C.yel,1,0.5,CancelBtn)
        CancelBtn.MouseButton1Click:Connect(function()
            PendingRequests[fr.id] = nil
            RebuildFr()
        end)
        return
    end

    -- Chat button
    local ChatBtn = Instance.new("TextButton"); ChatBtn.Size = UDim2.new(0,36,0,28)
    ChatBtn.Position = UDim2.new(1,-120,0.5,-14)
    ChatBtn.BackgroundColor3 = Color3.fromRGB(6,16,28)
    ChatBtn.Text = "ًں’¬"; ChatBtn.TextColor3 = C.blue
    ChatBtn.Font = Enum.Font.Code; ChatBtn.TextSize = 13
    ChatBtn.AutoButtonColor = false; ChatBtn.Parent = card; Corner(4,ChatBtn)
    MkStroke(C.blue,1,0.5,ChatBtn)
    ChatBtn.MouseButton1Click:Connect(function()
        OpenChat(fr.id or fr.name, fr.name)
    end)

    local DelBtn = Instance.new("TextButton"); DelBtn.Size = UDim2.new(0,54,0,28)
    DelBtn.Position = UDim2.new(1,-60,0.5,-14)
    DelBtn.BackgroundColor3 = Color3.fromRGB(28,6,6)
    DelBtn.Text = T.remove; DelBtn.TextColor3 = C.red
    DelBtn.Font = Enum.Font.Code; DelBtn.TextSize = 11
    DelBtn.AutoButtonColor = false; DelBtn.Parent = card; Corner(4,DelBtn)
    local DelStr = MkStroke(C.red,1,0.6,DelBtn)
    DelBtn.MouseEnter:Connect(function()
        Tween:Create(DelBtn,TQ,{BackgroundColor3=Color3.fromRGB(46,8,8)}):Play()
        Tween:Create(DelStr,TQ,{Transparency=0}):Play()
    end)
    DelBtn.MouseLeave:Connect(function()
        Tween:Create(DelBtn,TQ,{BackgroundColor3=Color3.fromRGB(28,6,6)}):Play()
        Tween:Create(DelStr,TQ,{Transparency=0.6}):Play()
    end)
    DelBtn.MouseButton1Click:Connect(function()
        for i,f in ipairs(Friends) do
            if (f.id and f.id == fr.id) or f.name == fr.name then
                table.remove(Friends,i); break
            end
        end
        SaveFr(Friends); RebuildFr()
    end)

    task.spawn(function()
        if fr.name:lower() == AccountName:lower() then
            -- Local player: show their current activity color
            fDot.BackgroundColor3 = AcCol[Cfg.activity or "online"]
            fGL.Text = T.playing.." Roblox"
            fGL.TextColor3 = AcCol[Cfg.activity or "online"]
            local ok2,url = pcall(function()
                return Players:GetUserThumbnailAsync(player.UserId,
                    Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size100x100)
            end)
            if ok2 then fImg.Image = url end
            return
        end
        local ok,id = pcall(function() return Players:GetUserIdFromNameAsync(fr.name) end)
        if ok and id then
            local ok2,url = pcall(function()
                return Players:GetUserThumbnailAsync(id,
                    Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size100x100)
            end)
            if ok2 then fImg.Image = url end
            local ok3,res = pcall(function()
                return game:HttpGet("https://presence.roblox.com/v1/presence/users?userIds="..id)
            end)
            if ok3 and res then
                local ok4,data = pcall(function() return Http:JSONDecode(res) end)
                if ok4 and data and data.userPresences and data.userPresences[1] then
                    local p = data.userPresences[1]
                    if p.userPresenceType == 2 then
                        fDot.BackgroundColor3 = C.green
                        fGL.Text = T.playing.." "..(p.lastLocation or "Roblox")
                        fGL.TextColor3 = C.green
                    elseif p.userPresenceType == 1 then
                        fDot.BackgroundColor3 = C.yel
                        fGL.Text = "Online"; fGL.TextColor3 = C.yel
                    else
                        fDot.BackgroundColor3 = C.gray
                        fGL.Text = T.offline; fGL.TextColor3 = C.sub
                    end
                end
            end
        end
    end)
end

RebuildFr = function()
    for _,c in ipairs(FrSc:GetChildren()) do if c:IsA("Frame") then c:Destroy() end end
    NoFrL.Visible = #Friends == 0
    for i,f in ipairs(Friends) do MkFrCard(f,i) end
end
RebuildFr()

-- Refresh friends button
FrRefBtn.MouseButton1Click:Connect(function()
    FrRefBtn.Text = "â†» ..."
    FrRefBtn.TextColor3 = C.yel
    RebuildFr()
    task.wait(1)
    FrRefBtn.Text = T.refresh
    FrRefBtn.TextColor3 = C.green
end)

-- Add friend by Personal ID only
SendBtn2.MouseButton1Click:Connect(function()
    local inputID = AddInp.Text:match("^%s*(.-)%s*$")
    if inputID == "" then return end
    -- Check if ID is our own
    if inputID == PersonalID then
        AddStatusL.Text = "Cannot add yourself!"; AddStatusL.TextColor3 = C.red
        task.wait(2); AddStatusL.Text = ""; return
    end
    -- Check if lockFR is enabled (can't receive requests, but this person is sending)
    -- Check duplicate
    for _,f in ipairs(Friends) do
        if f.id == inputID then
            AddOv.Visible = false; AddInp.Text = ""; return
        end
    end
    -- Check already pending
    if PendingRequests[inputID] then
        AddStatusL.Text = T.pending; AddStatusL.TextColor3 = C.yel
        task.wait(2); AddStatusL.Text = ""; return
    end
    AddStatusL.Text = "Checking..."; AddStatusL.TextColor3 = C.yel
    task.spawn(function()
        -- For demo: we store by ID. In real CoreXhub network, lookup name by ID via your backend.
        -- Here we simulate: find a matching friend name if already known, else store as ID-only
        local resolvedName = inputID  -- fallback: show ID as name until resolved
        -- Mark as pending request
        PendingRequests[inputID] = true
        table.insert(Friends, {name=resolvedName, id=inputID, pending=true})
        SaveFr(Friends); RebuildFr()
        AddInp.Text = ""; AddOv.Visible = false; AddStatusL.Text = ""
        notifCnt = notifCnt + 1; UpdateBadge()
    end)
end)

-- â•گâ•گâ•گâ•گâ•گâ•گâ•گâ•گâ•گâ•گâ•گâ•گâ•گâ•گâ•گâ•گâ•گâ•گ NOTIFICATIONS PAGE â•گâ•گâ•گâ•گâ•گâ•گâ•گâ•گâ•گâ•گâ•گâ•گâ•گâ•گâ•گâ•گâ•گâ•گ
local NotifPg = MkPage("notifs")
PageHeader(NotifPg,"ًں””","notifs")

-- Refresh notifications button
local NotifRefBtn = Instance.new("TextButton"); NotifRefBtn.Size = UDim2.new(1,-20,0,32)
NotifRefBtn.Position = UDim2.new(0,10,0,54)
NotifRefBtn.BackgroundColor3 = Color3.fromRGB(10,20,10)
NotifRefBtn.Text = T.refresh; NotifRefBtn.TextColor3 = C.green
NotifRefBtn.Font = Enum.Font.Code; NotifRefBtn.TextSize = 12
NotifRefBtn.AutoButtonColor = false; NotifRefBtn.Parent = NotifPg; Corner(6,NotifRefBtn)
local NRS = MkStroke(C.green,1,0.5,NotifRefBtn)
NotifRefBtn.MouseEnter:Connect(function() Tween:Create(NRS,TQ,{Transparency=0}):Play() end)
NotifRefBtn.MouseLeave:Connect(function() Tween:Create(NRS,TQ,{Transparency=0.5}):Play() end)
NotifRefBtn.MouseButton1Click:Connect(function()
    NotifRefBtn.Text = "â†» ..."
    NotifRefBtn.TextColor3 = C.yel
    task.wait(1)
    NotifRefBtn.Text = T.refresh
    NotifRefBtn.TextColor3 = C.green
end)

do
    local l = Instance.new("TextLabel"); l.Size = UDim2.new(1,-20,0,34)
    l.Position = UDim2.new(0,10,0,94); l.BackgroundTransparency = 1
    l.Text = "No new notifications"; l.TextColor3 = C.sub
    l.Font = Enum.Font.Code; l.TextSize = 13; l.Parent = NotifPg
end

-- â•گâ•گâ•گâ•گâ•گâ•گâ•گâ•گâ•گâ•گâ•گâ•گâ•گâ•گâ•گâ•گâ•گâ•گ APPLY LANG / WIRING â•گâ•گâ•گâ•گâ•گâ•گâ•گâ•گâ•گâ•گâ•گâ•گâ•گâ•گâ•گâ•گâ•گâ•گ
local function ApplyLang()
    T = Langs[Cfg.lang or "en"]
    RunBtn.Text   = T.run
    CopyBtn.Text  = T.copy
    FrTabBtn.Text = "ًں‘¥ "..T.friends
    for key,h in pairs(PageHeaders) do
        h.lbl.Text = h.icon.."  "..T[key]
        h.bk.Text  = T.back
    end
    ChatBk.Text = T.back
    LangTitle.Text  = "[ "..T.language.." ]"
    AVTitle.Text    = "[ "..T.autoVerify.." ]"
    ScaleTitle.Text = "[ "..T.menuScale.." ]"
    IDTitle.Text    = "[ "..T.personalID.." ]"
    ThemeTitle.Text = "[ "..T.theme.." ]"
    DndChatTitle.Text = "[ "..T.dndChat.." ]"
    LockFRTitle.Text  = "[ "..T.lockFR.." ]"
    AVBtn.Text  = (avState and "âœ“  " or "âœ—  ")..T.autoVerify
    ULBtn.Text  = "âڈڈ  "..T.unload
    IDSBtn.Text = idVis and T.hide or T.show
    IDCBtn.Text = T.copyID
    AddFrBtn.Text = "ï¼‹  "..T.addFriend
    FrRefBtn.Text = T.refresh
    NotifRefBtn.Text = T.refresh
    NoFrL.Text    = T.noFriends
    AddTitle.Text = "ï¼‹ "..T.addFriend
    AddInp.PlaceholderText = T.enterID
    SendBtn2.Text = T.send
    CnclBtn2.Text = T.cancel
    DndChatBtn.Text = (dndChatState and "âœ“  " or "âœ—  ")..T.dndChat
    LockFRBtn.Text  = (lockFRState and "ًں”’  " or "ًں”“  ")..T.lockFR
    ChatInp.PlaceholderText = T.typeMsg
    UpdateActPopupLabels()
    RebuildFr()
end

LbAR.MouseButton1Click:Connect(function()
    Cfg.lang = "ar"; SaveCfg(Cfg); RefLangBtns(); ApplyLang()
end)
LbEN.MouseButton1Click:Connect(function()
    Cfg.lang = "en"; SaveCfg(Cfg); RefLangBtns(); ApplyLang()
end)

SetBtn.MouseButton1Click:Connect(function() ShowPage("settings") end)
NotBtn.MouseButton1Click:Connect(function()
    ShowPage("notifs"); notifCnt = 0; UpdateBadge()
end)
FrTabBtn.MouseButton1Click:Connect(function() ShowPage("friends") end)

UIS.InputBegan:Connect(function(i, gpe)
    if gpe then return end
    if i.UserInputType == Enum.UserInputType.MouseButton1 then
        if ActPopup.Visible then ActPopup.Visible = false end
    end
end)

ApplyLang()
ShowPage("main")

Tween:Create(Win, TBk, {
    Position = UDim2.new(0.5,-(BASE_W*curScale)/2, 0.5,-(BASE_H*curScale)/2)
}):Play()
