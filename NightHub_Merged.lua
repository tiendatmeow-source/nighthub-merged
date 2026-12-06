--[[
================================================================================
  NIGHT HUB — UNIFIED SINGLE-FILE LUAU BUNDLE (NightHub_Merged.lua)
================================================================================
  Nguồn         : nighthub_source_complete.zip (nighthub_project/)
  Ngôn ngữ      : Luau (Roblox) — chuẩn hóa line ending LF (\n)
  Cấu trúc      : Mỗi script gốc được đóng gói trong closure `function(...)`
                  riêng biệt và nạp lười (lazy-load) để:
                    1. Tránh lỗi cú pháp `return` giữa file (như ở NightHub_Combined.lua).
                    2. Tránh vượt giới hạn 200 biến local/scope của Luau
                       (gộp phẳng 5 file = 242 biến local top-level).
                    3. Tránh xung đột tên biến/hàm trùng nhau giữa 02 và 02b.
                    4. Tránh tự động chạy `HttpGet`, `error(...)` hoặc vòng lặp
                       vô hạn ngay khi nạp file.
                    5. Hỗ trợ vararg `...` ở top-level của các file dump.

  Mục lục các module đã gộp (theo thứ tự phụ thuộc hợp lý):
    [1] UILibrary              <- 03_uilibrary.lua                 (L00085-L02717,  2625 dòng)  [OK - Đầy đủ]
    [2] AuthStub               <- 04_auth_stub.lua                 (L02719-L02736,     9 dòng)  [OK - Stub]
    [3] Loader                 <- 01_loader.lua                    (L02738-L02784,    32 dòng)  [OK - Tách auto-run]
    [4] BloxFruitsDeobf        <- 02_BloxFruits_deobfuscated.lua   (L02786-L07171,  4376 dòng)  [CHƯA HOÀN CHỈNH - Luraph v15.2 partial devirt]
    [5] BloxFruitsPartialTrace <- 02b_BloxFruits_partial_trace.lua (L07173-L12786,  5603 dòng)  [CHƯA HOÀN CHỈNH - Luraph v15.2 partial trace]
    [6] Runtime / Bootstrap    <- API xuất ra & Adapter tương thích (L12788-L12971)

  File KHÔNG gộp trùng:
    - NightHub_Combined.lua : Đã kiểm tra khớp 100% nguyên văn 5 file trên,
                              bỏ qua để không nhân đôi dung lượng.
    - 05_WeaponData.json    : File dữ liệu JSON (không phải script Lua).

  LƯU Ý QUAN TRỌNG VỀ FILE 02 & 02b:
    Cả `02_BloxFruits_deobfuscated.lua` và `02b_BloxFruits_partial_trace.lua`
    đều là bản dump giải mã dở dang (Luraph v15.2), chỉ chứa mã kiểm tra môi
    trường/giải mã VM bị thiếu `luraph_runtime*`, thiếu upvalue (`upv1..upv21`),
    chứa nhiều lệnh `error("devirt: ...")`, `(nil)()` và không có logic gameplay
    Blox Fruits hoàn chỉnh. Hai module này được giữ nguyên văn ở dạng lazy closure
    để lưu trữ/tham khảo và KHÔNG tự động thực thi khi chạy file.
================================================================================
--]]

-- ============================================================================
-- CẤU HÌNH KHỞI CHẠY & MODULE REGISTRY
-- ============================================================================
local BUNDLE_CONFIG = {
	-- Chọn chế độ mặc định khi thực thi trực tiếp file:
	--   "library" : Chỉ trả về bảng `NightHub` (mặc định an toàn, không side-effect)
	--   "ui"      : Khởi tạo giao diện NightZ qua AuthStub + Interface Adapter
	--   "loader"  : Chạy `LoaderUtility.Run()` nguyên bản từ 01_loader.lua
	Mode = "library",

	-- Cấu hình mặc định khi khởi tạo UI (Mode = "ui" hoặc NightHub.StartUI())
	Title = "NIGHT HUB",
	SubTitle = "BLOX FRUITS",
	Version = "1.0.0",
	Owner = "Night",
	Discord = "",
	Language = nil, -- nil | "English" | "Tiếng Việt"
	NoGethui = false,
}

local pack = table.pack or function(...)
	return { n = select("#", ...), ... }
end

local unpackValues = table.unpack or unpack

local Modules: { [string]: (...any) -> ...any } = {}
local Cache: { [string]: any } = {}

local function loadModule(name: string, ...: any): ...any
	local cached = Cache[name]
	if cached then
		return unpackValues(cached, 1, cached.n)
	end

	local factory = Modules[name]
	if not factory then
		error("[NightHub] Module không tồn tại: " .. tostring(name), 2)
	end

	local results = pack(factory(...))
	Cache[name] = results
	return unpackValues(results, 1, results.n)
end

-- ============================================================================
-- SECTION 1: UI LIBRARY (nguồn: 03_uilibrary.lua — NightZ)
-- Trạng thái: Hoàn chỉnh, không phụ thuộc module nội bộ khác
-- ============================================================================
Modules.UILibrary = function(...)
-- [BEGIN 03_uilibrary.lua]
local Players: Players = game:GetService("Players")
local TweenService: TweenService = game:GetService("TweenService")
local RunService: RunService = game:GetService("RunService")
local UserInputService: UserInputService = game:GetService("UserInputService")
local CoreGui: CoreGui = game:GetService("CoreGui")
local InsertService: InsertService = game:GetService("InsertService")
local HttpService: HttpService = game:GetService("HttpService")

local NightZSettings = {
    Logo = "rbxassetid://93076575693709",
    Glow = "rbxassetid://127417757716538",
    Topo = "rbxassetid://131358528667987",
    DevicePath = "NightZ/Device.json",
    Size = Vector2.new(960, 660),
    Accent = Color3.fromRGB(235, 40, 40),
    AccentDeep = Color3.fromRGB(95, 9, 11),
    Surface = Color3.fromRGB(17, 17, 20),
    Black = Color3.fromRGB(6, 6, 7),
    White = Color3.fromRGB(250, 250, 250),
    Muted = Color3.fromRGB(165, 165, 172),
    FrontSign = -1,
    SideSign = 1,
    NoGethui = false,
    Folder = "NightZ",
    ToggleKey = Enum.KeyCode.RightControl,
    Icons = {
        ["swords"] = "rbxassetid://121269994906309",
        ["zap"] = "rbxassetid://92903770725027",
        ["eye"] = "rbxassetid://127610307163102",
        ["server"] = "rbxassetid://76014017390530",
        ["save"] = "rbxassetid://85647365869803",
        ["settings"] = "rbxassetid://137160583372151",
        ["message-circle"] = "rbxassetid://140396679292419",
        ["sliders-horizontal"] = "rbxassetid://106956847098135",
        ["crosshair"] = "rbxassetid://96540695322546",
        ["crown"] = "rbxassetid://115037727318634",
        ["globe"] = "rbxassetid://71756905856178",
        ["tag"] = "rbxassetid://92979743806353",
        ["arrow-left"] = "rbxassetid://107407814139868",
        ["chevron-right"] = "rbxassetid://122935920580153",
        ["user"] = "rbxassetid://111882894665866",
    },
    Fonts = {
        Heavy = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Heavy),
        Bold = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Bold),
        Medium = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Medium),
    },
    Poses = {
        Home = { Yaw = 28, Pitch = 4, Distance = 3.05, Fov = 17, Lift = 0.07, Shift = 0 },
        Page = { Yaw = 28, Pitch = 10, Distance = 3, Fov = 17, Lift = 0, Shift = 0 },
        About = { Yaw = 84, Pitch = 3, Distance = 2.4, Fov = 17, Lift = 0, Shift = -130 },
        Intro = { Yaw = 90, Pitch = 2, Distance = 2.5, Fov = 17, Lift = 0.02, Shift = 0 },
        IntroNear = { Yaw = 90, Pitch = 3, Distance = 2.2, Fov = 17, Lift = 0.02, Shift = 0 },
    },
    IntroWipe = 2.8,
    IntroHold = 0.9,
    IntroReveal = 2,
    Dim = { Home = 1, Page = 0.72, Tab = 0.36, About = 0.86 },
    Scale = 0.8,
    GhostY = 186,
    BadgeTilt = 29,
    BadgeSpin = 90,
    CarParts = {
        { Name = "Carbon1", Mesh = "rbxassetid://96885118544362", Size = Vector3.new(5.1137, 1.0817, 2.0712), Position = Vector3.new(0.0452, 0.5830, -0.0000) },
        { Name = "Cover1", Mesh = "rbxassetid://128815395666130", Size = Vector3.new(3.6145, 0.5400, 2.0300), Position = Vector3.new(0.0000, 0.3700, 0.0000) },
        { Name = "Dash1", Mesh = "rbxassetid://111741507523362", Size = Vector3.new(0.0120, 0.0420, 1.0013), Position = Vector3.new(-0.9500, 0.8150, 0.0000) },
        { Name = "Glass1", Mesh = "rbxassetid://116142228796539", Size = Vector3.new(3.7597, 0.6063, 1.5593), Position = Vector3.new(-0.0500, 0.7912, 0.0000) },
        { Name = "GlossBlack1", Mesh = "rbxassetid://82937876311316", Size = Vector3.new(4.3215, 0.9579, 2.0071), Position = Vector3.new(0.3758, 0.5739, 0.0000) },
        { Name = "Glow1", Mesh = "rbxassetid://76291700910901", Size = Vector3.new(0.7128, 0.5886, 1.8855), Position = Vector3.new(-1.9336, 0.5589, -0.0000) },
        { Name = "Gun1", Mesh = "rbxassetid://78144924814802", Size = Vector3.new(3.6207, 0.6007, 1.9900), Position = Vector3.new(0.0000, 0.3700, 0.0000) },
        { Name = "Light1", Mesh = "rbxassetid://94558931971558", Size = Vector3.new(0.6913, 0.5621, 1.8365), Position = Vector3.new(-1.9250, 0.5478, -0.0000) },
        { Name = "Logo1", Mesh = "rbxassetid://85676145000940", Size = Vector3.new(0.1310, 0.0731, 0.1500), Position = Vector3.new(-2.2019, 0.6127, 0.0000) },
        { Name = "Paint1", Mesh = "rbxassetid://72456424034231", Size = Vector3.new(1.8256, 0.7764, 2.0420), Position = Vector3.new(1.5063, 0.5218, 0.0000) },
        { Name = "Paint2", Mesh = "rbxassetid://108194475163777", Size = Vector3.new(1.3975, 0.7281, 2.0420), Position = Vector3.new(-1.6946, 0.4548, 0.0000) },
        { Name = "Paint3", Mesh = "rbxassetid://70715501449707", Size = Vector3.new(1.6095, 0.7205, 2.0219), Position = Vector3.new(-0.1985, 0.4863, -0.0000) },
        { Name = "Tail1", Mesh = "rbxassetid://87090353621085", Size = Vector3.new(0.4425, 0.5206, 1.7966), Position = Vector3.new(2.2994, 0.6160, 0.0000) },
        { Name = "TailGlow1", Mesh = "rbxassetid://97875385361027", Size = Vector3.new(0.5050, 0.5831, 1.8586), Position = Vector3.new(2.2992, 0.6162, 0.0000) },
        { Name = "Text1", Mesh = "rbxassetid://123692243246315", Size = Vector3.new(0.0040, 0.0456, 0.1971), Position = Vector3.new(2.5040, 0.5263, -0.0015) },
        { Name = "Tire1", Mesh = "rbxassetid://75032771680899", Size = Vector3.new(3.7600, 0.7400, 2.0080), Position = Vector3.new(0.0000, 0.3700, 0.0000) },
        { Name = "Trim1", Mesh = "rbxassetid://104420356737513", Size = Vector3.new(4.6220, 1.0530, 2.0414), Position = Vector3.new(0.2910, 0.5235, 0.0000) },
    },
    TabTurn = 14,
    SlideTime = 1.05,
    SlideDrop = 34,
    Looks = {
        { Prefix = "TailGlow", Color = Color3.fromRGB(255, 30, 24), Transparency = 0.8 },
        { Prefix = "Glow", Color = Color3.fromRGB(255, 255, 255), Transparency = 0.82 },
        { Prefix = "Tail", Color = Color3.fromRGB(255, 46, 38), Transparency = 0 },
        { Prefix = "Light", Color = Color3.fromRGB(255, 255, 255), Transparency = 0 },
        { Prefix = "Dash", Color = Color3.fromRGB(255, 255, 255), Transparency = 0 },
        { Prefix = "Text", Color = Color3.fromRGB(255, 255, 255), Transparency = 0 },
    },
}

local NightZ = {}
local InstanceUtility = {}
local CardUtility = {}
local CarUtility = {}
local CameraUtility = {}
local PageUtility = {}
local TabUtility = {}
local ControlUtility = {}
local SectionUtility = {}
local WindowUtility = {}
local IntroUtility = {}
local DeviceUtility = {}
local LanguageUtility = { Dropdowns = setmetatable({}, { __mode = "k" }) }
local ConfigUtility = {}
local SearchUtility = {}

InstanceUtility.Junk = function()
    local Chars = {}

    for index = 1, math.random(8, 14) do
        Chars[index] = string.char(if math.random() < 0.5 then math.random(65, 90) else math.random(97, 122))
    end

    return table.concat(Chars)
end

InstanceUtility.Create = function(ClassName: string, Properties: { [string]: any }, Parent: Instance?)
    local Object = Instance.new(ClassName)

    for Name, Value in pairs(Properties) do
        Object[Name] = Value
    end

    if not Properties.Name or ClassName == "ScreenGui" then
        Object.Name = InstanceUtility.Junk()
    end

    Object.Parent = Parent

    return Object
end

InstanceUtility.Tween = function(Object: Instance, Time: number, Goal: { [string]: any })
    TweenService:Create(Object, TweenInfo.new(Time, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), Goal):Play()
end

InstanceUtility.Slide = function(Object: Instance, Goal: { [string]: any })
    TweenService:Create(Object, TweenInfo.new(NightZSettings.SlideTime, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out), Goal):Play()
end

InstanceUtility.Text = function(Parent: Instance, Text: string, Size: number, FontFace: Font, Color: Color3, Position: UDim2)
    return InstanceUtility.Create("TextLabel", {
        BackgroundTransparency = 1,
        AutomaticSize = Enum.AutomaticSize.XY,
        Position = Position,
        FontFace = FontFace,
        Text = Text,
        TextSize = Size,
        TextColor3 = Color,
        TextXAlignment = Enum.TextXAlignment.Left,
        RichText = true,
    }, Parent)
end

InstanceUtility.Icon = function(Parent: Instance, Name: string, Size: number, Position: UDim2, Color: Color3)
    return InstanceUtility.Create("ImageLabel", {
        BackgroundTransparency = 1,
        Size = UDim2.fromOffset(Size, Size),
        Position = Position,
        Image = NightZSettings.Icons[Name] or "",
        ImageColor3 = Color,
    }, Parent)
end

InstanceUtility.GetHost = function(NoGethui: boolean?)
    if not NoGethui and not NightZSettings.NoGethui and typeof(gethui) == "function" then
        local ok, Host = pcall(gethui)
        if ok and Host then return Host end
    end

    local ok = pcall(function()
        return CoreGui.Name
    end)
    if ok then return CoreGui end

    return Players.LocalPlayer:WaitForChild("PlayerGui")
end

CardUtility.Create = function(Parent: Instance, Size: UDim2, Position: UDim2)
    local Card = InstanceUtility.Create("TextButton", {
        Size = Size,
        Position = Position,
        BackgroundColor3 = Color3.new(1, 1, 1),
        BackgroundTransparency = 0.07,
        AutoButtonColor = false,
        Text = "",
    }, Parent)

    InstanceUtility.Create("UICorner", { CornerRadius = UDim.new(0, 22) }, Card)

    InstanceUtility.Create("UIGradient", {
        Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0, NightZSettings.AccentDeep),
            ColorSequenceKeypoint.new(0.8, NightZSettings.Surface),
            ColorSequenceKeypoint.new(1, NightZSettings.Surface),
        }),
    }, Card)

    local Stroke = InstanceUtility.Create("UIStroke", {
        Color = Color3.new(1, 1, 1),
        Thickness = 1.5,
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
    }, Card)

    InstanceUtility.Create("UIGradient", {
        Color = ColorSequence.new(Color3.fromRGB(255, 52, 46)),
        Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0, 0.15),
            NumberSequenceKeypoint.new(0.82, 1),
            NumberSequenceKeypoint.new(1, 1),
        }),
    }, Stroke)

    Card.MouseEnter:Connect(function()
        InstanceUtility.Tween(Stroke, 0.25, { Thickness = 2.4 })
    end)

    Card.MouseLeave:Connect(function()
        InstanceUtility.Tween(Stroke, 0.25, { Thickness = 1.5 })
    end)

    return Card
end

CardUtility.Tile = function(Card: Instance, Icon: string, Position: UDim2)
    local Tile = InstanceUtility.Create("Frame", {
        Size = UDim2.fromOffset(50, 50),
        Position = Position,
        BackgroundColor3 = NightZSettings.Accent,
        BackgroundTransparency = 0.82,
    }, Card)

    InstanceUtility.Create("UICorner", { CornerRadius = UDim.new(0, 16) }, Tile)
    InstanceUtility.Create("UIStroke", { Color = Color3.fromRGB(255, 70, 62), Transparency = 0.55 }, Tile)
    InstanceUtility.Icon(Tile, Icon, 26, UDim2.fromOffset(12, 12), NightZSettings.White)

    return Tile
end

CarUtility.GetLook = function(Part: BasePart)
    for _, Look in ipairs(NightZSettings.Looks) do
        if string.sub(Part.Name, 1, #Look.Prefix) == Look.Prefix then return Look end
    end
end

CarUtility.Paint = function(Part: BasePart)
    local Look = CarUtility.GetLook(Part)

    Part.Color = Look and Look.Color or Color3.new(1, 1, 1)
    Part.Material = Look and Enum.Material.Neon or Enum.Material.SmoothPlastic
    Part.Transparency = Look and Look.Transparency or 0
    Part.Anchored = true
    Part.CastShadow = false
end

CarUtility.AddBadge = function(Model: Model, Info: { [string]: any })
    local Plate = InstanceUtility.Create("Part", {
        Name = "Badge",
        Size = Vector3.new(0.125, 0.002, 0.125),
        CFrame = CFrame.new(Info.Position + Vector3.new(0, 0.006, 0)) * CFrame.Angles(0, 0, math.rad(NightZSettings.BadgeTilt)) * CFrame.Angles(0, math.rad(NightZSettings.BadgeSpin), 0),
        Transparency = 1,
        Anchored = true,
        CastShadow = false,
    }, Model)

    InstanceUtility.Create("Decal", { Face = Enum.NormalId.Top, Texture = NightZSettings.Logo }, Plate)
end

CarUtility.Build = function(Model: Model, Info: { [string]: any })
    local ok, Part = pcall(function()
        return InsertService:CreateMeshPartAsync(Info.Mesh, Enum.CollisionFidelity.Box, Enum.RenderFidelity.Performance)
    end)
    if not ok then return end

    Part.Name = Info.Name
    Part.Size = Info.Size
    Part.CFrame = CFrame.new(Info.Position)
    CarUtility.Paint(Part)
    Part.Parent = Model

    if string.sub(Info.Name, 1, 4) ~= "Logo" then return end

    CarUtility.AddBadge(Model, Info)
end

CarUtility.Load = function(Window: { [string]: any })
    local Model = Instance.new("Model")
    local left = #NightZSettings.CarParts
    local start = os.clock()

    for _, Info in ipairs(NightZSettings.CarParts) do
        task.spawn(function()
            CarUtility.Build(Model, Info)
            left -= 1
        end)
    end

    while left > 0 and os.clock() - start < 25 do
        task.wait(0.1)
    end

    if #Model:GetChildren() == 0 then return end

    Model.Parent = Window.Viewport

    local cf, size = Model:GetBoundingBox()
    local front = size.X > size.Z and cf.XVector or cf.ZVector

    Window.Car = {
        Model = Model,
        Center = cf.Position,
        Length = math.max(size.X, size.Z),
        Front = front * NightZSettings.FrontSign,
        Up = cf.YVector,
        Side = front:Cross(cf.YVector) * NightZSettings.SideSign * NightZSettings.FrontSign,
    }
end

CameraUtility.Copy = function(Pose: { [string]: number })
    local out = {}

    for Name, Value in pairs(Pose) do
        out[Name] = Value
    end

    return out
end

CameraUtility.Go = function(Window: { [string]: any }, Queue: { { [string]: number } })
    Window.Queue = Queue
    Window.Goal = table.remove(Queue, 1)
    Window.Speed = 1.5
end

CameraUtility.GetGap = function(Window: { [string]: any })
    local Pose = Window.Pose
    local Goal = Window.Goal

    return math.abs(Pose.Yaw - Goal.Yaw) / 60 + math.abs(Pose.Pitch - Goal.Pitch) / 40 + math.abs(Pose.Distance - Goal.Distance)
end

CameraUtility.Step = function(Window: { [string]: any }, dt: number)
    local Car = Window.Car
    if not Car then return end

    local Pose = Window.Pose
    local Goal = Window.Goal
    local moving = #Window.Queue > 0

    for Name, Value in pairs(Goal) do
        moving = moving or math.abs(Pose[Name] - Value) > 0.01
    end

    Window.Viewport.Visible = not Window.Lite and Window.Open ~= false and not Window.Sliding
    if Window.Lite then return end
    if not moving and Window.Settled == Goal then return end

    Window.Settled = if moving then nil else Goal
    Window.Speed = math.min(7, Window.Speed + dt * 9)

    local k = 1 - math.exp(-dt * Window.Speed)

    for Name, Value in pairs(Goal) do
        Pose[Name] = Pose[Name] + (Value - Pose[Name]) * k
    end

    if #Window.Queue > 0 and CameraUtility.GetGap(Window) < 0.12 then
        Window.Goal = table.remove(Window.Queue, 1)
        Window.Speed = 1.5
    end

    local yaw = math.rad(Pose.Yaw)
    local pitch = math.rad(Pose.Pitch)
    local dir = Car.Front * math.sin(yaw) * math.cos(pitch) + Car.Side * math.cos(yaw) * math.cos(pitch) + Car.Up * math.sin(pitch)
    local target = Car.Center + Car.Up * Pose.Lift * Car.Length
    local up = Pose.Pitch > 75 and Car.Front or Car.Up

    Window.Camera.FieldOfView = Pose.Fov
    Window.Camera.CFrame = CFrame.lookAt(target + dir * Pose.Distance * Car.Length, target, up)
    Window.Viewport.Position = UDim2.fromOffset(Pose.Shift, 0)
end

PageUtility.GetSlot = function(Name: string)
    if Name == "Home" then return 0 end
    if Name == "Page" then return 1 end
    if Name == "About" then return 3 end

    return 2
end

PageUtility.Create = function(Window: { [string]: any }, Name: string)
    local Page = InstanceUtility.Create("Frame", {
        Name = Name,
        Size = UDim2.fromScale(1, 1),
        Position = UDim2.fromScale(PageUtility.GetSlot(Name), 0),
        BackgroundTransparency = 1,
    }, Window.Layout)

    Window.Pages[Name] = Page

    return Page
end



PageUtility.GetPose = function(Window: { [string]: any }, Name: string)
    local Poses = NightZSettings.Poses
    local Tab = Window.TabByPage[Name]
    if not Tab and Name ~= "Page" then return Poses[Name] end

    local Pose = CameraUtility.Copy(Poses.Page)
    local step = 180 / math.max(1, #Window.Tabs)

    Pose.Yaw = Poses.Page.Yaw + step * ((Tab and Tab.Index or Window.Hover) - 1) + (Tab and NightZSettings.TabTurn or 0)

    return Pose
end

PageUtility.Show = function(Window: { [string]: any }, Name: string)
    if Window.Current == Name then return end

    local New = Window.Pages[Name]
    local Section = Window.TabByPage[Name] and "Page" or Name

    for _, Tab in ipairs(Window.Tabs) do
        Tab.Page.Visible = Tab.Page == New or Tab.PageName == Window.Current
    end

    local Old = Window.Pages[Window.Current]

    CameraUtility.Go(Window, { PageUtility.GetPose(Window, Name) })
    Window.Current = Name

    New.Position = UDim2.new(PageUtility.GetSlot(Name), 0, 0, NightZSettings.SlideDrop)
    InstanceUtility.Slide(New, { Position = UDim2.fromScale(PageUtility.GetSlot(Name), 0) })
    InstanceUtility.Slide(Old, { Position = UDim2.new(PageUtility.GetSlot(Old.Name), 0, 0, NightZSettings.SlideDrop) })
    InstanceUtility.Slide(Window.Layout, { Position = UDim2.fromScale(-PageUtility.GetSlot(Name), 0) })

    if Window.TabByPage[Old.Name] and PageUtility.GetSlot(Old.Name) == PageUtility.GetSlot(Name) then
        Old.Visible = false
    end

    task.delay(0.6, function()
        if Window.TabByPage[Old.Name] and Window.Current ~= Old.Name then
            Old.Visible = false
        end
    end)
    InstanceUtility.Tween(Window.Dim, 0.45, { BackgroundTransparency = NightZSettings.Dim[Name] or NightZSettings.Dim.Tab })
    InstanceUtility.Tween(Window.Ghost, 0.45, { TextTransparency = Name == "Home" and 0.74 or 1 })
    InstanceUtility.Tween(Window.GlowImage, 0.45, { ImageTransparency = Name == "Home" and 0.35 or 0.6 })

    for Key, Button in pairs(Window.NavButtons) do
        InstanceUtility.Tween(Button, 0.3, { TextColor3 = Key == Section and Color3.new(1, 1, 1) or NightZSettings.Muted })
    end

    WindowUtility.MovePill(Window, Section)
end

PageUtility.BuildHome = function(Window: { [string]: any })
    local Page = PageUtility.Create(Window, "Home")
    local Fonts = NightZSettings.Fonts

    InstanceUtility.Text(Page, "W E L C O M E   T O", 13, Fonts.Bold, NightZSettings.Muted, UDim2.fromOffset(46, 114))

    local Row = InstanceUtility.Create("Frame", {
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(40, 132),
        AutomaticSize = Enum.AutomaticSize.XY,
    }, Page)

    InstanceUtility.Create("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 16), SortOrder = Enum.SortOrder.LayoutOrder }, Row)
    InstanceUtility.Text(Row, "NIGHT", 68, Fonts.Heavy, NightZSettings.White, UDim2.new()).LayoutOrder = 1
    InstanceUtility.Text(Row, "Z", 68, Fonts.Heavy, NightZSettings.Accent, UDim2.new()).LayoutOrder = 2
    InstanceUtility.Text(Row, "SERIES", 68, Fonts.Heavy, NightZSettings.White, UDim2.new()).LayoutOrder = 3

    InstanceUtility.Create("Frame", {
        Size = UDim2.fromOffset(50, 3),
        Position = UDim2.fromOffset(46, 238),
        BackgroundColor3 = NightZSettings.Accent,
        BorderSizePixel = 0,
    }, Page)

    InstanceUtility.Text(Page, '<font color="#EB2828">BEST</font>  ROBLOX SCRIPT IN  <font color="#EB2828">2026</font>', 15, Fonts.Bold, Color3.fromRGB(205, 205, 210), UDim2.fromOffset(110, 230))
    InstanceUtility.Text(Page, "Q U I C K   T A B S", 11, Fonts.Bold, NightZSettings.Muted, UDim2.fromOffset(44, 494))

    Window.Quick = InstanceUtility.Create("ScrollingFrame", {
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Position = UDim2.fromOffset(36, 514),
        Size = UDim2.fromOffset(888, 104),
        CanvasSize = UDim2.new(),
        AutomaticCanvasSize = Enum.AutomaticSize.X,
        ScrollingDirection = Enum.ScrollingDirection.X,
        ScrollBarThickness = 0,
        ScrollBarImageTransparency = 1,
    }, Page)

    InstanceUtility.Create("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 12), SortOrder = Enum.SortOrder.LayoutOrder }, Window.Quick)
    InstanceUtility.Create("UIPadding", { PaddingLeft = UDim.new(0, 4), PaddingTop = UDim.new(0, 4), PaddingRight = UDim.new(0, 4) }, Window.Quick)

    PageUtility.BuildBanner(Window, Page)
end

PageUtility.BuildBanner = function(Window: { [string]: any }, Page: Instance)
    local Fonts = NightZSettings.Fonts

    local Banner = InstanceUtility.Create("Frame", {
        Position = UDim2.fromOffset(40, 278),
        Size = UDim2.fromOffset(880, 196),
        BackgroundColor3 = NightZSettings.Surface,
        BackgroundTransparency = 0.25,
        ClipsDescendants = true,
        Visible = false,
    }, Page)

    InstanceUtility.Create("UICorner", { CornerRadius = UDim.new(0, 30) }, Banner)

    local Stroke = InstanceUtility.Create("UIStroke", { Color = Color3.new(1, 1, 1), Thickness = 1.5 }, Banner)
    InstanceUtility.Create("UIGradient", {
        Color = ColorSequence.new(NightZSettings.Accent),
        Rotation = 20,
        Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0, 0.2),
            NumberSequenceKeypoint.new(0.6, 0.95),
            NumberSequenceKeypoint.new(1, 0.6),
        }),
    }, Stroke)

    local Glyph = InstanceUtility.Text(Banner, "Z", 300, Fonts.Heavy, NightZSettings.Accent, UDim2.fromOffset(640, -70))
    Glyph.TextTransparency = 0.86

    InstanceUtility.Text(Banner, "B L O X   F R U I T S", 12, Fonts.Bold, NightZSettings.Accent, UDim2.fromOffset(34, 30))
    InstanceUtility.Text(Banner, "Everything. One Hub.", 38, Fonts.Heavy, NightZSettings.White, UDim2.fromOffset(32, 50))
    InstanceUtility.Text(Banner, "Farm  ·  Raid  ·  Sea Events  ·  Race V4  ·  Fruits", 15, Fonts.Medium, NightZSettings.Muted, UDim2.fromOffset(34, 100))

    local Chips = InstanceUtility.Create("Frame", {
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(32, 134),
        AutomaticSize = Enum.AutomaticSize.XY,
    }, Banner)

    InstanceUtility.Create("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder }, Chips)

    for Order, Label in ipairs({ "SEA 1 - 3", "AUTO SAVE", "LITE MODE" }) do
        local Chip = InstanceUtility.Create("TextLabel", {
            AutomaticSize = Enum.AutomaticSize.X,
            Size = UDim2.fromOffset(0, 32),
            BackgroundColor3 = if Order == 3 then NightZSettings.Accent else Color3.new(1, 1, 1),
            BackgroundTransparency = if Order == 3 then 0.15 else 0.92,
            FontFace = Fonts.Bold,
            Text = Label,
            TextSize = 12,
            TextColor3 = NightZSettings.White,
            LayoutOrder = Order,
        }, Chips)

        InstanceUtility.Create("UICorner", { CornerRadius = UDim.new(1, 0) }, Chip)
        InstanceUtility.Create("UIPadding", { PaddingLeft = UDim.new(0, 16), PaddingRight = UDim.new(0, 16) }, Chip)
    end

    Window.Banner = Banner
end

SearchUtility.GetPath = function(Holder: { [string]: any })
    local Path = {}
    local Node = Holder

    while Node do
        local Label = Node.Title or (Node.Pill and Node.Pill.Text) or (Node.PageName and Node.Name)

        if Label then
            table.insert(Path, 1, Label)
        end

        Node = Node.Parent
    end

    return table.concat(Path, "  >  ")
end

SearchUtility.Go = function(Window: { [string]: any }, Entry: { [string]: any })
    local Node = Entry.Holder
    local SubTab = nil

    while Node and not Node.PageName do
        if Node.Pill then
            SubTab = Node
        end

        Node = Node.Parent
    end

    if not Node then return end

    PageUtility.Show(Window, Node.PageName)

    if SubTab then
        TabUtility.Select(Node, SubTab)
    end

    task.delay(NightZSettings.SlideTime, function()
        local Container = SubTab and SubTab.Container or Node.Container
        local y = (Entry.Row.AbsolutePosition.Y - Container.AbsolutePosition.Y) / Window.Scale.Scale

        Container.CanvasPosition = Vector2.new(0, math.max(0, Container.CanvasPosition.Y + y - 130))
        Entry.Row.BackgroundColor3 = NightZSettings.Accent
        Entry.Row.BackgroundTransparency = 0.55
        InstanceUtility.Tween(Entry.Row, 1.6, { BackgroundTransparency = 1 })
    end)
end

SearchUtility.Match = function(Entry: { [string]: any }, Query: string)
    local Title = Entry.Row:FindFirstChild("Title")
    local Text = string.lower((Title and Title.Text or "") .. " " .. Entry.Name .. " " .. Entry.Desc .. " " .. SearchUtility.GetPath(Entry.Holder))

    return string.find(Text, Query, 1, true) ~= nil
end

SearchUtility.AddResult = function(Window: { [string]: any }, Entry: { [string]: any }, Order: number)
    local Title = Entry.Row:FindFirstChild("Title")

    local Result = InstanceUtility.Create("TextButton", {
        Size = UDim2.new(1, -8, 0, 58),
        BackgroundColor3 = NightZSettings.Surface,
        BackgroundTransparency = 0.1,
        AutoButtonColor = false,
        Text = "",
        LayoutOrder = Order,
    }, Window.Results)

    InstanceUtility.Create("UICorner", { CornerRadius = UDim.new(0, 16) }, Result)
    InstanceUtility.Create("UIStroke", { Color = NightZSettings.Accent, Transparency = 0.7 }, Result)
    InstanceUtility.Text(Result, Title and Title.Text or "", 16, NightZSettings.Fonts.Bold, NightZSettings.White, UDim2.fromOffset(20, 10))
    InstanceUtility.Text(Result, SearchUtility.GetPath(Entry.Holder), 12, NightZSettings.Fonts.Medium, NightZSettings.Accent, UDim2.fromOffset(20, 33))
    InstanceUtility.Icon(Result, "chevron-right", 18, UDim2.new(1, -40, 0.5, -9), NightZSettings.Accent)

    Result.MouseButton1Click:Connect(function()
        SearchUtility.Go(Window, Entry)
    end)
end

SearchUtility.Refresh = function(Window: { [string]: any })
    local Query = string.lower(Window.SearchBox.Text)

    for _, Child in ipairs(Window.Results:GetChildren()) do
        if Child:IsA("GuiObject") then
            Child:Destroy()
        end
    end

    Window.Results.Visible = Query ~= ""
    Window.Grid.Visible = Query == ""

    if Query == "" then return end

    local found = 0

    for _, Entry in ipairs(Window.Index) do
        if found < 40 and Entry.Row.Parent and SearchUtility.Match(Entry, Query) then
            found += 1
            SearchUtility.AddResult(Window, Entry, found)
        end
    end
end

SearchUtility.Build = function(Window: { [string]: any }, Page: Instance)
    Window.SearchBox = InstanceUtility.Create("TextBox", {
        Position = UDim2.fromOffset(548, 150),
        Size = UDim2.fromOffset(380, 46),
        BackgroundColor3 = Color3.new(1, 1, 1),
        BackgroundTransparency = 0.93,
        FontFace = NightZSettings.Fonts.Medium,
        PlaceholderText = "Search any feature...",
        PlaceholderColor3 = Color3.fromRGB(120, 120, 128),
        Text = "",
        TextSize = 15,
        TextColor3 = NightZSettings.White,
        TextXAlignment = Enum.TextXAlignment.Left,
        ClearTextOnFocus = false,
    }, Page)

    InstanceUtility.Create("UICorner", { CornerRadius = UDim.new(1, 0) }, Window.SearchBox)
    InstanceUtility.Create("UIPadding", { PaddingLeft = UDim.new(0, 46), PaddingRight = UDim.new(0, 18) }, Window.SearchBox)
    InstanceUtility.Create("UIStroke", { Color = NightZSettings.Accent, Transparency = 0.6, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, Window.SearchBox)
    InstanceUtility.Icon(Window.SearchBox, "eye", 18, UDim2.new(0, -30, 0.5, -9), NightZSettings.Accent)

    Window.Results = InstanceUtility.Create("ScrollingFrame", {
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Position = UDim2.fromOffset(36, 216),
        Size = UDim2.fromOffset(892, 420),
        CanvasSize = UDim2.new(),
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
        ScrollBarThickness = 2,
        ScrollBarImageColor3 = NightZSettings.Accent,
        Visible = false,
    }, Page)

    InstanceUtility.Create("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, Window.Results)
    InstanceUtility.Create("UIPadding", { PaddingLeft = UDim.new(0, 4), PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 12) }, Window.Results)

    Window.SearchBox:GetPropertyChangedSignal("Text"):Connect(function()
        SearchUtility.Refresh(Window)
    end)
end

PageUtility.BuildPage = function(Window: { [string]: any })
    local Page = PageUtility.Create(Window, "Page")
    local Fonts = NightZSettings.Fonts

    InstanceUtility.Text(Page, "A L L   T A B S", 12, Fonts.Bold, NightZSettings.Accent, UDim2.fromOffset(46, 128))
    InstanceUtility.Text(Page, "Page", 40, Fonts.Heavy, NightZSettings.White, UDim2.fromOffset(42, 146))

    Window.Grid = InstanceUtility.Create("ScrollingFrame", {
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Position = UDim2.fromOffset(36, 216),
        Size = UDim2.fromOffset(892, 420),
        CanvasSize = UDim2.new(),
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
        ScrollBarThickness = 0,
        ScrollBarImageTransparency = 1,
    }, Page)

    InstanceUtility.Create("UIGridLayout", { CellSize = UDim2.fromOffset(284, 102), CellPadding = UDim2.fromOffset(14, 16), SortOrder = Enum.SortOrder.LayoutOrder }, Window.Grid)
    InstanceUtility.Create("UIPadding", { PaddingLeft = UDim.new(0, 4), PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 12) }, Window.Grid)

    SearchUtility.Build(Window, Page)
end

PageUtility.AddInfo = function(Parent: Instance, y: number, Icon: string, Label: string, Value: string)
    local Card = CardUtility.Create(Parent, UDim2.fromOffset(362, 90), UDim2.fromOffset(558, y))

    CardUtility.Tile(Card, Icon, UDim2.fromOffset(18, 20))
    InstanceUtility.Text(Card, Label, 11, NightZSettings.Fonts.Bold, Color3.fromRGB(235, 70, 66), UDim2.fromOffset(86, 22))
    InstanceUtility.Text(Card, Value, 18, NightZSettings.Fonts.Bold, NightZSettings.White, UDim2.fromOffset(86, 42))

    return Card
end

PageUtility.BuildAbout = function(Window: { [string]: any }, Config: { [string]: any })
    local Page = PageUtility.Create(Window, "About")
    local Fonts = NightZSettings.Fonts
    local Subscription = Config.Subscription or {}
    local now = os.time()
    local started = Subscription.Started or now
    local expires = Subscription.Expires or now
    local left = math.max(0, math.ceil((expires - now) / 86400))
    local used = math.clamp((now - started) / math.max(1, expires - started), 0, 1)

    InstanceUtility.Text(Page, "O W N E R", 12, Fonts.Bold, NightZSettings.Accent, UDim2.fromOffset(562, 140))
    local Head = InstanceUtility.Create("Frame", {
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(558, 156),
        AutomaticSize = Enum.AutomaticSize.XY,
    }, Page)

    InstanceUtility.Create("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 14), VerticalAlignment = Enum.VerticalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder }, Head)
    local OwnerLabel = InstanceUtility.Text(Head, Config.Owner or "Night", 54, Fonts.Heavy, NightZSettings.White, UDim2.new())
    OwnerLabel.LayoutOrder = 1

    local Version = InstanceUtility.Create("TextLabel", {
        AutomaticSize = Enum.AutomaticSize.X,
        Size = UDim2.fromOffset(0, 26),
        BackgroundColor3 = Color3.new(1, 1, 1),
        BackgroundTransparency = 0.9,
        FontFace = Fonts.Bold,
        Text = Config.Version or "",
        TextSize = 13,
        TextColor3 = Color3.fromRGB(220, 220, 226),
        LayoutOrder = 2,
    }, Head)

    InstanceUtility.Create("UICorner", { CornerRadius = UDim.new(1, 0) }, Version)
    InstanceUtility.Create("UIPadding", { PaddingLeft = UDim.new(0, 13), PaddingRight = UDim.new(0, 13) }, Version)

    local FitOwner = function()
        local Params = Instance.new("GetTextBoundsParams")
        Params.Text = OwnerLabel.Text
        Params.Font = Fonts.Heavy
        Params.Size = 54
        Params.Width = math.huge

        local ok, Bounds = pcall(game:GetService("TextService").GetTextBoundsAsync, game:GetService("TextService"), Params)
        local room = 362 - (if Version.Text ~= "" then #Version.Text * 8 + 40 else 0)
        if not ok then return end

        OwnerLabel.TextSize = if Bounds.X <= room then 54 else math.max(22, math.floor(54 * room / Bounds.X))
    end

    task.spawn(FitOwner)
    OwnerLabel:GetPropertyChangedSignal("Text"):Connect(function()
        task.spawn(FitOwner)
    end)

    InstanceUtility.Text(Page, Config.About or "", 15, Fonts.Medium, Color3.fromRGB(170, 170, 178), UDim2.fromOffset(562, 226))

    local Card = CardUtility.Create(Page, UDim2.fromOffset(362, 128), UDim2.fromOffset(558, 270))

    CardUtility.Tile(Card, "crown", UDim2.fromOffset(18, 20))
    InstanceUtility.Text(Card, "S U B S C R I P T I O N", 11, Fonts.Bold, Color3.fromRGB(235, 70, 66), UDim2.fromOffset(86, 20))
    InstanceUtility.Text(Card, Subscription.Plan or "Free", 21, Fonts.Bold, NightZSettings.White, UDim2.fromOffset(86, 40))
    InstanceUtility.Text(Card, "Expires in " .. left .. " days", 13, Fonts.Medium, Color3.fromRGB(175, 175, 182), UDim2.fromOffset(20, 84))

    local Date = InstanceUtility.Text(Card, os.date("%d %b %Y", expires), 13, Fonts.Bold, Color3.fromRGB(225, 225, 230), UDim2.new(1, -20, 0, 84))
    Date.AnchorPoint = Vector2.new(1, 0)

    local Badge = InstanceUtility.Create("TextLabel", {
        Size = UDim2.fromOffset(72, 26),
        Position = UDim2.new(1, -92, 0, 22),
        BackgroundColor3 = NightZSettings.Accent,
        FontFace = Fonts.Bold,
        Text = Subscription.Status or "ACTIVE",
        TextSize = 12,
        TextColor3 = Color3.new(1, 1, 1),
    }, Card)

    InstanceUtility.Create("UICorner", { CornerRadius = UDim.new(1, 0) }, Badge)

    local Track = InstanceUtility.Create("Frame", {
        Size = UDim2.new(1, -40, 0, 5),
        Position = UDim2.fromOffset(20, 108),
        BackgroundColor3 = Color3.new(1, 1, 1),
        BackgroundTransparency = 0.9,
        BorderSizePixel = 0,
    }, Card)

    InstanceUtility.Create("UICorner", { CornerRadius = UDim.new(1, 0) }, Track)

    local Fill = InstanceUtility.Create("Frame", {
        Size = UDim2.fromScale(used, 1),
        BackgroundColor3 = NightZSettings.Accent,
        BorderSizePixel = 0,
    }, Track)

    InstanceUtility.Create("UICorner", { CornerRadius = UDim.new(1, 0) }, Fill)

    PageUtility.AddInfo(Page, 412, "message-circle", "D I S C O R D", Config.Discord or "")
    PageUtility.AddInfo(Page, 516, "globe", "W E B S I T E", Config.Website or "")
end

SectionUtility.GetColumns = function(Tab: { [string]: any })
    if Tab.Columns then return Tab.Columns end

    local Holder = InstanceUtility.Create("Frame", {
        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1,
    }, Tab.Container)

    Tab.Columns = {}

    for Index = 0, 1 do
        local Column = InstanceUtility.Create("Frame", {
            Size = UDim2.new(0.5, -7, 0, 0),
            Position = UDim2.new(Index * 0.5, Index * 7, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
        }, Holder)

        InstanceUtility.Create("UIListLayout", { Padding = UDim.new(0, 14), SortOrder = Enum.SortOrder.LayoutOrder }, Column)
        table.insert(Tab.Columns, Column)
    end

    return Tab.Columns
end

SectionUtility.AddSection = function(Tab: { [string]: any }, Config: { [string]: any })
    local Columns = SectionUtility.GetColumns(Tab)
    local Fonts = NightZSettings.Fonts

    Tab.SectionCount = (Tab.SectionCount or 0) + 1

    local Card = InstanceUtility.Create("Frame", {
        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundColor3 = NightZSettings.Surface,
        BackgroundTransparency = 0.12,
        LayoutOrder = Tab.SectionCount,
    }, Columns[(Tab.SectionCount - 1) % 2 + 1])

    InstanceUtility.Create("UICorner", { CornerRadius = UDim.new(0, 22) }, Card)
    InstanceUtility.Create("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder }, Card)
    InstanceUtility.Create("UIPadding", { PaddingBottom = UDim.new(0, 10) }, Card)

    local Stroke = InstanceUtility.Create("UIStroke", {
        Color = Color3.new(1, 1, 1),
        Thickness = 1.2,
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
    }, Card)

    InstanceUtility.Create("UIGradient", {
        Color = ColorSequence.new(Color3.fromRGB(255, 52, 46)),
        Rotation = 35,
        Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0, 0.3),
            NumberSequenceKeypoint.new(0.7, 1),
            NumberSequenceKeypoint.new(1, 1),
        }),
    }, Stroke)

    local Head = InstanceUtility.Create("Frame", {
        Size = UDim2.new(1, 0, 0, 80),
        BackgroundTransparency = 1,
    }, Card)

    InstanceUtility.Text(Head, string.upper(Config.Name), 18, Fonts.Heavy, NightZSettings.White, UDim2.fromOffset(22, 20))

    local Desc = InstanceUtility.Text(Head, Config.Desc or "", 13, Fonts.Medium, Color3.fromRGB(160, 160, 168), UDim2.fromOffset(22, 45))
    Desc.AutomaticSize = Enum.AutomaticSize.None
    Desc.Size = UDim2.new(1, -110, 0, 30)
    Desc.TextWrapped = true
    Desc.TextYAlignment = Enum.TextYAlignment.Top

    CardUtility.Tile(Head, Config.Icon or "settings", UDim2.new(1, -72, 0, 15))

    local Body = InstanceUtility.Create("Frame", {
        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1,
        LayoutOrder = 1,
    }, Card)

    InstanceUtility.Create("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder }, Body)

    return {
        Window = Tab.Window,
        Parent = Tab,
        Title = Config.Name,
        Container = Body,
        Compact = true,
        AddToggle = ControlUtility.AddToggle,
        AddButton = ControlUtility.AddButton,
        AddSlider = ControlUtility.AddSlider,
        AddDropdown = ControlUtility.AddDropdown,
        AddInput = ControlUtility.AddInput,
        AddColor = ControlUtility.AddColor,
        AddKeybind = ControlUtility.AddKeybind,
        AddLabel = ControlUtility.AddLabel,
    }
end

ControlUtility.Row = function(Tab: { [string]: any }, Name: string, Desc: string?)
    local h = (Tab.Compact and 46 or 64) + (Desc and 16 or 0)
    local y = Tab.Compact and 15 or 22

    local Row = InstanceUtility.Create("TextButton", {
        Size = UDim2.new(1, 0, 0, h),
        BackgroundColor3 = NightZSettings.Surface,
        BackgroundTransparency = Tab.Compact and 1 or 0.12,
        AutoButtonColor = false,
        Text = "",
    }, Tab.Container)

    InstanceUtility.Create("UICorner", { CornerRadius = UDim.new(0, 20) }, Row)
    InstanceUtility.Create("UIStroke", { Color = Color3.new(1, 1, 1), Transparency = Tab.Compact and 1 or 0.9, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, Row)
    InstanceUtility.Text(Row, Name, Tab.Compact and 15 or 17, Tab.Compact and NightZSettings.Fonts.Medium or NightZSettings.Fonts.Bold, NightZSettings.White, UDim2.fromOffset(22, y)).Name = "Title"

    if Desc then
        InstanceUtility.Text(Row, Desc, 12, NightZSettings.Fonts.Medium, Color3.fromRGB(130, 130, 138), UDim2.fromOffset(22, y + 21))
    end

    if Tab.Window then
        table.insert(Tab.Window.Index, { Row = Row, Name = Name, Desc = Desc or "", Holder = Tab })
    end

    return Row
end

ControlUtility.Register = function(Tab: { [string]: any }, Config: { [string]: any }, Control: { [string]: any })
    Control.SetName = function(Text: string)
        Control.Row.Title.Text = Text
    end

    if not Config.Flag then return end

    Control.Default = Config.Default
    Tab.Window.Flags[Config.Flag] = Control
end

ControlUtility.AddToggle = function(Tab: { [string]: any }, Config: { [string]: any })
    local Row = ControlUtility.Row(Tab, Config.Name, Config.Desc)
    local Toggle = { Value = Config.Default == true }

    local Track = InstanceUtility.Create("Frame", {
        Size = UDim2.fromOffset(52, 28),
        Position = UDim2.new(1, -74, 0.5, -14),
        BackgroundColor3 = Color3.fromRGB(58, 58, 64),
    }, Row)

    InstanceUtility.Create("UICorner", { CornerRadius = UDim.new(1, 0) }, Track)

    local Knob = InstanceUtility.Create("Frame", {
        Size = UDim2.fromOffset(22, 22),
        Position = UDim2.fromOffset(3, 3),
        BackgroundColor3 = Color3.new(1, 1, 1),
    }, Track)

    InstanceUtility.Create("UICorner", { CornerRadius = UDim.new(1, 0) }, Knob)

    Toggle.Set = function(Value: boolean)
        Toggle.Value = Value

        InstanceUtility.Tween(Track, 0.25, { BackgroundColor3 = Value and NightZSettings.Accent or Color3.fromRGB(58, 58, 64) })
        InstanceUtility.Tween(Knob, 0.25, { Position = UDim2.fromOffset(Value and 27 or 3, 3) })

        if Config.Callback then
            task.spawn(Config.Callback, Value)
        end
    end

    Row.MouseButton1Click:Connect(function()
        Toggle.Set(not Toggle.Value)
    end)

    if Toggle.Value then
        Toggle.Set(true)
    end

    Toggle.Row = Row
    ControlUtility.Register(Tab, Config, Toggle)

    return Toggle
end

ControlUtility.AddButton = function(Tab: { [string]: any }, Config: { [string]: any })
    local Row = ControlUtility.Row(Tab, Config.Name, Config.Desc)

    InstanceUtility.Icon(Row, "chevron-right", 20, UDim2.new(1, -44, 0.5, -10), NightZSettings.Accent)

    Row.MouseButton1Click:Connect(function()
        if not Config.Callback then return end

        task.spawn(Config.Callback)
    end)

    return Row
end

ControlUtility.GetAlpha = function(Target: GuiObject, Position: Vector3)
    local x = (Position.X - Target.AbsolutePosition.X) / Target.AbsoluteSize.X
    local y = (Position.Y - Target.AbsolutePosition.Y) / Target.AbsoluteSize.Y

    return math.clamp(x, 0, 1), math.clamp(y, 0, 1)
end

ControlUtility.IsPress = function(Input: InputObject)
    if Input.UserInputType == Enum.UserInputType.MouseButton1 then return true end
    if Input.UserInputType == Enum.UserInputType.Touch then return true end
end

ControlUtility.IsMove = function(Input: InputObject)
    if Input.UserInputType == Enum.UserInputType.MouseMovement then return true end
    if Input.UserInputType == Enum.UserInputType.Touch then return true end
end

ControlUtility.Drag = function(Target: GuiObject, Move: (number, number) -> ())
    Target.Active = true

    Target.InputBegan:Connect(function(Input: InputObject)
        if not ControlUtility.IsPress(Input) then return end

        local Changed
        local Ended

        Move(ControlUtility.GetAlpha(Target, Input.Position))

        Changed = UserInputService.InputChanged:Connect(function(Other: InputObject)
            if not ControlUtility.IsMove(Other) then return end

            Move(ControlUtility.GetAlpha(Target, Other.Position))
        end)

        Ended = UserInputService.InputEnded:Connect(function(Other: InputObject)
            if not ControlUtility.IsPress(Other) then return end

            Changed:Disconnect()
            Ended:Disconnect()
        end)
    end)
end

ControlUtility.Head = function(Row: Instance, Height: number)
    return InstanceUtility.Create("TextButton", {
        Size = UDim2.new(1, 0, 0, Height),
        BackgroundTransparency = 1,
        AutoButtonColor = false,
        Text = "",
    }, Row)
end

ControlUtility.AddSlider = function(Tab: { [string]: any }, Config: { [string]: any })
    local Row = ControlUtility.Row(Tab, Config.Name, Config.Desc)
    local Min = Config.Min or 0
    local Max = Config.Max or 100
    local Step = Config.Step or 1
    local Slider = { Value = Min }
    local top = Row.Size.Y.Offset

    Row.Size = UDim2.new(1, 0, 0, top + 20)

    local Label = InstanceUtility.Text(Row, "", 14, NightZSettings.Fonts.Bold, NightZSettings.Accent, UDim2.new(1, -22, 0, top / 2 - 8))
    Label.AnchorPoint = Vector2.new(1, 0)

    local Bar = InstanceUtility.Create("Frame", {
        Size = UDim2.new(1, -44, 0, 22),
        Position = UDim2.fromOffset(22, top - 10),
        BackgroundTransparency = 1,
    }, Row)

    local Track = InstanceUtility.Create("Frame", {
        Size = UDim2.new(1, 0, 0, 6),
        Position = UDim2.new(0, 0, 0.5, -3),
        BackgroundColor3 = Color3.fromRGB(58, 58, 64),
        BorderSizePixel = 0,
    }, Bar)

    InstanceUtility.Create("UICorner", { CornerRadius = UDim.new(1, 0) }, Track)

    local Fill = InstanceUtility.Create("Frame", {
        Size = UDim2.fromScale(0, 1),
        BackgroundColor3 = NightZSettings.Accent,
        BorderSizePixel = 0,
    }, Track)

    InstanceUtility.Create("UICorner", { CornerRadius = UDim.new(1, 0) }, Fill)

    local Knob = InstanceUtility.Create("Frame", {
        Size = UDim2.fromOffset(16, 16),
        Position = UDim2.new(0, -8, 0.5, -8),
        BackgroundColor3 = Color3.new(1, 1, 1),
    }, Track)

    InstanceUtility.Create("UICorner", { CornerRadius = UDim.new(1, 0) }, Knob)

    Slider.Set = function(Value: number)
        local v = math.clamp(Min + math.floor((Value - Min) / Step + 0.5) * Step, Min, Max)
        local alpha = (v - Min) / (Max - Min)

        Label.Text = string.format("%." .. (Config.Decimals or 0) .. "f", v) .. (Config.Suffix or "")
        InstanceUtility.Tween(Fill, 0.15, { Size = UDim2.fromScale(alpha, 1) })
        InstanceUtility.Tween(Knob, 0.15, { Position = UDim2.new(alpha, -8, 0.5, -8) })

        if v == Slider.Value then return end

        Slider.Value = v

        if Config.Callback then
            task.spawn(Config.Callback, v)
        end
    end

    ControlUtility.Drag(Bar, function(x: number)
        Slider.Set(Min + (Max - Min) * x)
    end)

    Slider.Set(Config.Default or Min)

    Slider.Row = Row
    ControlUtility.Register(Tab, Config, Slider)

    return Slider
end

ControlUtility.GetChoice = function(Dropdown: { [string]: any }, Values: { string })
    if not Dropdown.Multi then return Dropdown.Value or "None" end

    local out = {}

    for _, Name in ipairs(Values) do
        if Dropdown.Picked[Name] then
            table.insert(out, Name)
        end
    end

    if #out == 0 then return "None" end

    return table.concat(out, ", ")
end

ControlUtility.AddDropdown = function(Tab: { [string]: any }, Config: { [string]: any })
    local Row = ControlUtility.Row(Tab, Config.Name, Config.Desc)
    local Values = Config.Values or {}
    local Dropdown = { Value = Config.Default, Multi = Config.Multi == true, Open = false, Options = {} }
    local top = Row.Size.Y.Offset

    if Dropdown.Multi then
        Dropdown.Value = {}
    end

    Row.ClipsDescendants = true

    local Label = InstanceUtility.Text(Row, "", 14, NightZSettings.Fonts.Medium, NightZSettings.Muted, UDim2.new(1, -50, 0, top / 2 - 8))
    Label.AnchorPoint = Vector2.new(1, 0)
    Label.AutomaticSize = Enum.AutomaticSize.None
    Label.Size = UDim2.fromOffset(170, 16)
    Label.TextXAlignment = Enum.TextXAlignment.Right
    Label.TextTruncate = Enum.TextTruncate.AtEnd

    local Arrow = InstanceUtility.Icon(Row, "chevron-right", 18, UDim2.new(1, -40, 0, top / 2 - 9), NightZSettings.Accent)
    Arrow.Rotation = 90

    local List = InstanceUtility.Create("ScrollingFrame", {
        Size = UDim2.new(1, -24, 0, math.min(#Values, 6) * 36),
        CanvasSize = UDim2.fromOffset(0, #Values * 36),
        BorderSizePixel = 0,
        ScrollBarThickness = 2,
        ScrollBarImageColor3 = NightZSettings.Accent,
        Position = UDim2.fromOffset(12, top),
        BackgroundTransparency = 1,
    }, Row)

    InstanceUtility.Create("UIListLayout", { Padding = UDim.new(0, 2), SortOrder = Enum.SortOrder.LayoutOrder }, List)

    Dropdown.Refresh = function()
        Label:SetAttribute("En", nil)
        Label.Text = LanguageUtility.Say(ControlUtility.GetChoice(Dropdown, Values))
        LanguageUtility.Dropdowns[Dropdown] = true

        for Name, Option in pairs(Dropdown.Options) do
            local on = Dropdown.Multi and Dropdown.Picked[Name] or Dropdown.Value == Name

            InstanceUtility.Tween(Option, 0.2, { BackgroundTransparency = on and 0.84 or 1, TextColor3 = on and NightZSettings.White or NightZSettings.Muted })
        end
    end

    Dropdown.Toggle = function(Open: boolean)
        Dropdown.Open = Open

        InstanceUtility.Tween(Row, 0.4, { Size = UDim2.new(1, 0, 0, Open and top + math.min(#Values, 6) * 36 + 8 or top) })
        InstanceUtility.Tween(Arrow, 0.4, { Rotation = Open and 270 or 90 })
    end

    Dropdown.Set = function(Value: any)
        if Dropdown.Multi then
            local picked, list = {}, {}

            for Key, On in pairs(type(Value) == "table" and Value or {}) do
                picked[if type(Key) == "number" then On else Key] = true
            end

            for _, Name in ipairs(Values) do
                if picked[Name] then
                    table.insert(list, Name)
                end
            end

            for Name in pairs(picked) do
                if not table.find(list, Name) then
                    table.insert(list, Name)
                end
            end

            Dropdown.Picked, Value = picked, list
        end

        Dropdown.Value = Value
        Dropdown.Refresh()

        if Config.Callback then
            task.spawn(Config.Callback, Value)
        end
    end

    Dropdown.Pick = function(Name: string)
        if not Dropdown.Multi then
            Dropdown.Toggle(false)
            Dropdown.Set(Name)

            return
        end

        Dropdown.Picked[Name] = not Dropdown.Picked[Name] or nil
        Dropdown.Set(Dropdown.Picked)
    end

    Dropdown.AddOption = function(Order: number, Name: string)
        local Option = InstanceUtility.Create("TextButton", {
            Size = UDim2.new(1, 0, 0, 34),
            BackgroundColor3 = NightZSettings.Accent,
            BackgroundTransparency = 1,
            AutoButtonColor = false,
            FontFace = NightZSettings.Fonts.Medium,
            Text = Name,
            TextSize = 14,
            TextColor3 = NightZSettings.Muted,
            TextXAlignment = Enum.TextXAlignment.Left,
            LayoutOrder = Order,
        }, List)

        InstanceUtility.Create("UICorner", { CornerRadius = UDim.new(0, 10) }, Option)
        InstanceUtility.Create("UIPadding", { PaddingLeft = UDim.new(0, 12) }, Option)

        Option.MouseButton1Click:Connect(function()
            Dropdown.Pick(Name)
        end)

        Dropdown.Options[Name] = Option
    end

    Dropdown.SetValues = function(New: { string })
        for _, Option in pairs(Dropdown.Options) do
            Option:Destroy()
        end

        Values = New
        Dropdown.Options = {}
        List.Size = UDim2.new(1, -24, 0, math.min(#Values, 6) * 36)
        List.CanvasSize = UDim2.fromOffset(0, #Values * 36)

        for Order, Name in ipairs(Values) do
            Dropdown.AddOption(Order, Name)
        end

        Dropdown.Toggle(Dropdown.Open)
        Dropdown.Refresh()
    end

    for Order, Name in ipairs(Values) do
        Dropdown.AddOption(Order, Name)
    end

    ControlUtility.Head(Row, top).MouseButton1Click:Connect(function()
        Dropdown.Toggle(not Dropdown.Open)
    end)

    if Dropdown.Multi then
        Dropdown.Picked = {}
        Dropdown.Value = {}

        for _, Name in ipairs(Config.Default or {}) do
            Dropdown.Picked[Name] = true
            table.insert(Dropdown.Value, Name)
        end
    end

    Dropdown.Refresh()

    Dropdown.Row = Row
    ControlUtility.Register(Tab, Config, Dropdown)

    return Dropdown
end

ControlUtility.AddInput = function(Tab: { [string]: any }, Config: { [string]: any })
    local Row = ControlUtility.Row(Tab, Config.Name, Config.Desc)
    local Input = { Value = Config.Default or "" }

    local Box = InstanceUtility.Create("TextBox", {
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, -22, 0.5, 0),
        Size = UDim2.fromOffset(170, 32),
        BackgroundColor3 = Color3.new(1, 1, 1),
        BackgroundTransparency = 0.93,
        FontFace = NightZSettings.Fonts.Medium,
        Text = Input.Value,
        PlaceholderText = Config.Placeholder or "Type here",
        PlaceholderColor3 = Color3.fromRGB(110, 110, 118),
        TextSize = 14,
        TextColor3 = NightZSettings.White,
        ClearTextOnFocus = false,
        ClipsDescendants = true,
    }, Row)

    InstanceUtility.Create("UICorner", { CornerRadius = UDim.new(0, 10) }, Box)
    InstanceUtility.Create("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10) }, Box)

    local Stroke = InstanceUtility.Create("UIStroke", {
        Color = Color3.new(1, 1, 1),
        Transparency = 0.88,
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
    }, Box)

    Input.Set = function(Value: string)
        Input.Value = Value
        Box.Text = Value

        if Config.Callback then
            task.spawn(Config.Callback, Config.Numeric and tonumber(Value) or Value)
        end
    end

    Input.SetPlaceholder = function(Text: string)
        Box.PlaceholderText = Text
    end

    Box.Focused:Connect(function()
        InstanceUtility.Tween(Stroke, 0.2, { Color = NightZSettings.Accent, Transparency = 0.2 })
    end)

    Box.FocusLost:Connect(function()
        InstanceUtility.Tween(Stroke, 0.2, { Color = Color3.new(1, 1, 1), Transparency = 0.88 })

        if Config.Numeric and not tonumber(Box.Text) then
            Box.Text = Input.Value

            return
        end

        Input.Set(Box.Text)
    end)

    Row.MouseButton1Click:Connect(function()
        Box:CaptureFocus()
    end)

    Input.Row = Row
    ControlUtility.Register(Tab, Config, Input)

    return Input
end

ControlUtility.AddColor = function(Tab: { [string]: any }, Config: { [string]: any })
    local Row = ControlUtility.Row(Tab, Config.Name, Config.Desc)
    local Picker = { Value = Config.Default or NightZSettings.Accent, Open = false }
    local top = Row.Size.Y.Offset
    local h, s, v = Picker.Value:ToHSV()

    Row.ClipsDescendants = true

    local Swatch = InstanceUtility.Create("Frame", {
        Size = UDim2.fromOffset(44, 24),
        Position = UDim2.new(1, -66, 0, top / 2 - 12),
        BackgroundColor3 = Picker.Value,
    }, Row)

    InstanceUtility.Create("UICorner", { CornerRadius = UDim.new(0, 8) }, Swatch)
    InstanceUtility.Create("UIStroke", { Color = Color3.new(1, 1, 1), Transparency = 0.7 }, Swatch)

    local Square = InstanceUtility.Create("Frame", {
        Size = UDim2.new(1, -84, 0, 120),
        Position = UDim2.fromOffset(22, top + 10),
        BackgroundColor3 = Color3.fromHSV(h, 1, 1),
    }, Row)

    InstanceUtility.Create("UICorner", { CornerRadius = UDim.new(0, 10) }, Square)

    local Light = InstanceUtility.Create("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1) }, Square)

    InstanceUtility.Create("UICorner", { CornerRadius = UDim.new(0, 10) }, Light)
    InstanceUtility.Create("UIGradient", { Transparency = NumberSequence.new(0, 1) }, Light)

    local Dark = InstanceUtility.Create("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0) }, Square)

    InstanceUtility.Create("UICorner", { CornerRadius = UDim.new(0, 10) }, Dark)
    InstanceUtility.Create("UIGradient", { Transparency = NumberSequence.new(1, 0), Rotation = 90 }, Dark)

    local Dot = InstanceUtility.Create("Frame", {
        Size = UDim2.fromOffset(12, 12),
        AnchorPoint = Vector2.new(0.5, 0.5),
        BackgroundTransparency = 1,
        ZIndex = 2,
    }, Square)

    InstanceUtility.Create("UICorner", { CornerRadius = UDim.new(1, 0) }, Dot)
    InstanceUtility.Create("UIStroke", { Color = Color3.new(1, 1, 1), Thickness = 2 }, Dot)

    local Hue = InstanceUtility.Create("Frame", {
        Size = UDim2.fromOffset(18, 120),
        Position = UDim2.new(1, -40, 0, top + 10),
        BackgroundColor3 = Color3.new(1, 1, 1),
    }, Row)

    InstanceUtility.Create("UICorner", { CornerRadius = UDim.new(0, 9) }, Hue)

    local Keys = {}

    for Index = 0, 6 do
        table.insert(Keys, ColorSequenceKeypoint.new(Index / 6, Color3.fromHSV(Index / 6, 1, 1)))
    end

    InstanceUtility.Create("UIGradient", { Color = ColorSequence.new(Keys), Rotation = 90 }, Hue)

    local Mark = InstanceUtility.Create("Frame", {
        Size = UDim2.new(1, 6, 0, 4),
        AnchorPoint = Vector2.new(0.5, 0.5),
        BackgroundColor3 = Color3.new(1, 1, 1),
        BorderSizePixel = 0,
    }, Hue)

    InstanceUtility.Create("UICorner", { CornerRadius = UDim.new(1, 0) }, Mark)

    Picker.Refresh = function()
        Picker.Value = Color3.fromHSV(h, s, v)
        Swatch.BackgroundColor3 = Picker.Value
        Square.BackgroundColor3 = Color3.fromHSV(h, 1, 1)
        Dot.Position = UDim2.fromScale(s, 1 - v)
        Mark.Position = UDim2.fromScale(0.5, h)

        if Config.Callback then
            task.spawn(Config.Callback, Picker.Value)
        end
    end

    Picker.Set = function(Value: Color3)
        h, s, v = Value:ToHSV()
        Picker.Refresh()
    end

    ControlUtility.Drag(Square, function(x: number, y: number)
        s = x
        v = 1 - y
        Picker.Refresh()
    end)

    ControlUtility.Drag(Hue, function(x: number, y: number)
        h = y
        Picker.Refresh()
    end)

    Picker.Toggle = function(Open: boolean)
        Picker.Open = Open
        InstanceUtility.Tween(Row, 0.4, { Size = UDim2.new(1, 0, 0, Open and top + 144 or top) })
    end

    ControlUtility.Head(Row, top).MouseButton1Click:Connect(function()
        Picker.Toggle(not Picker.Open)
    end)

    Dot.Position = UDim2.fromScale(s, 1 - v)
    Mark.Position = UDim2.fromScale(0.5, h)

    Picker.Row = Row
    ControlUtility.Register(Tab, Config, Picker)

    return Picker
end

ControlUtility.AddLabel = function(Tab: { [string]: any }, Text: string)
    local Label = InstanceUtility.Text(Tab.Container, Text, 13, NightZSettings.Fonts.Medium, NightZSettings.Muted, UDim2.new())

    Label.AutomaticSize = Enum.AutomaticSize.Y
    Label.Size = UDim2.new(1, 0, 0, 0)
    Label.TextWrapped = true

    InstanceUtility.Create("UIPadding", { PaddingLeft = UDim.new(0, 22), PaddingRight = UDim.new(0, 22), PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8) }, Label)

    return Label
end

ControlUtility.AddKeybind = function(Tab: { [string]: any }, Config: { [string]: any })
    local Row = ControlUtility.Row(Tab, Config.Name, Config.Desc)
    local Keybind = { Value = Config.Default, Listening = false }

    local Pill = InstanceUtility.Create("TextLabel", {
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, -22, 0.5, 0),
        Size = UDim2.fromOffset(0, 28),
        AutomaticSize = Enum.AutomaticSize.X,
        BackgroundColor3 = Color3.new(1, 1, 1),
        BackgroundTransparency = 0.9,
        FontFace = NightZSettings.Fonts.Bold,
        Text = "",
        TextSize = 13,
        TextColor3 = NightZSettings.White,
    }, Row)

    InstanceUtility.Create("UICorner", { CornerRadius = UDim.new(0, 8) }, Pill)
    InstanceUtility.Create("UIPadding", { PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12) }, Pill)

    Keybind.Set = function(Value: Enum.KeyCode?)
        Keybind.Value = Value
        Keybind.Listening = false
        Pill.Text = Value and Value.Name or "None"
    end

    Keybind.Press = function(Input: InputObject, Processed: boolean)
        if Input.UserInputType ~= Enum.UserInputType.Keyboard then return end

        if Keybind.Listening then
            Keybind.Set(Input.KeyCode ~= Enum.KeyCode.Escape and Input.KeyCode or nil)

            return
        end

        if Processed then return end
        if Input.KeyCode ~= Keybind.Value then return end
        if not Config.Callback then return end

        task.spawn(Config.Callback)
    end

    Row.MouseButton1Click:Connect(function()
        Keybind.Listening = true
        Pill.Text = "..."
    end)

    table.insert(Tab.Window.Connections, UserInputService.InputBegan:Connect(Keybind.Press))

    Keybind.Set(Config.Default)
    Keybind.Row = Row
    ControlUtility.Register(Tab, Config, Keybind)

    return Keybind
end

TabUtility.CreateContainer = function(Parent: Instance, Slot: number)
    local Container = InstanceUtility.Create("ScrollingFrame", {
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Position = UDim2.fromScale(Slot, 0),
        Size = UDim2.fromScale(1, 1),
        CanvasSize = UDim2.new(),
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
        ScrollBarThickness = 0,
        ScrollBarImageTransparency = 1,
    }, Parent)

    InstanceUtility.Create("UIListLayout", { Padding = UDim.new(0, 12), SortOrder = Enum.SortOrder.LayoutOrder }, Container)
    InstanceUtility.Create("UIPadding", { PaddingLeft = UDim.new(0, 2), PaddingRight = UDim.new(0, 2), PaddingTop = UDim.new(0, 2), PaddingBottom = UDim.new(0, 12) }, Container)

    return Container
end

TabUtility.Select = function(Tab: { [string]: any }, SubTab: { [string]: any })
    InstanceUtility.Slide(Tab.Slides, { Position = UDim2.fromScale(-SubTab.Slot, 0) })

    for _, Other in ipairs(Tab.SubTabs) do
        InstanceUtility.Slide(Other.Container, { Position = UDim2.new(Other.Slot, 0, 0, Other == SubTab and 0 or NightZSettings.SlideDrop) })
    end

    for _, Other in ipairs(Tab.SubTabs) do
        InstanceUtility.Tween(Other.Pill, 0.25, { BackgroundTransparency = Other == SubTab and 0 or 0.9, BackgroundColor3 = Other == SubTab and NightZSettings.Accent or Color3.new(1, 1, 1) })
    end
end

TabUtility.AddSubTab = function(Tab: { [string]: any }, Name: string)
    local Pill = InstanceUtility.Create("TextButton", {
        AutomaticSize = Enum.AutomaticSize.X,
        Size = UDim2.fromOffset(0, 40),
        BackgroundColor3 = Color3.new(1, 1, 1),
        BackgroundTransparency = 0.9,
        AutoButtonColor = false,
        FontFace = NightZSettings.Fonts.Bold,
        Text = Name,
        TextSize = 15,
        TextColor3 = Color3.new(1, 1, 1),
    }, Tab.Pills)

    InstanceUtility.Create("UICorner", { CornerRadius = UDim.new(1, 0) }, Pill)
    InstanceUtility.Create("UIPadding", { PaddingLeft = UDim.new(0, 22), PaddingRight = UDim.new(0, 22) }, Pill)

    local SubTab = {
        Window = Tab.Window,
        Parent = Tab,
        Pill = Pill,
        Slot = #Tab.SubTabs,
        Container = TabUtility.CreateContainer(Tab.Slides, #Tab.SubTabs),
        AddSection = SectionUtility.AddSection,
        AddToggle = ControlUtility.AddToggle,
        AddButton = ControlUtility.AddButton,
        AddSlider = ControlUtility.AddSlider,
        AddDropdown = ControlUtility.AddDropdown,
        AddInput = ControlUtility.AddInput,
        AddColor = ControlUtility.AddColor,
        AddKeybind = ControlUtility.AddKeybind,
        AddLabel = ControlUtility.AddLabel,
    }

    table.insert(Tab.SubTabs, SubTab)
    Tab.HasSubTabs = true
    Tab.Container.Visible = false
    Tab.Clip.Visible = true

    Pill.MouseButton1Click:Connect(function()
        TabUtility.Select(Tab, SubTab)
    end)

    if #Tab.SubTabs == 1 then
        TabUtility.Select(Tab, SubTab)
    end

    return SubTab
end

TabUtility.AddCard = function(Window: { [string]: any }, Tab: { [string]: any }, Parent: Instance, Wide: boolean)
    local Card = CardUtility.Create(Parent, Wide and UDim2.fromOffset(284, 102) or UDim2.fromOffset(211, 96), UDim2.new())
    local Fonts = NightZSettings.Fonts

    Card.LayoutOrder = Tab.Index

    if Wide then
        CardUtility.Tile(Card, Tab.Icon, UDim2.fromOffset(18, 26))
        InstanceUtility.Text(Card, Tab.Name, 19, Fonts.Bold, NightZSettings.White, UDim2.fromOffset(84, 27))
        InstanceUtility.Text(Card, Tab.Desc, 13, Fonts.Medium, Color3.fromRGB(160, 160, 168), UDim2.fromOffset(84, 56))
        InstanceUtility.Text(Card, string.format("%02d", Tab.Index), 10, Fonts.Bold, Color3.fromRGB(120, 120, 128), UDim2.new(1, -36, 0, 14))
    else
        InstanceUtility.Text(Card, Tab.Name, 23, Fonts.Heavy, NightZSettings.White, UDim2.fromOffset(20, 15))

        local Desc = InstanceUtility.Text(Card, Tab.Desc, 13, Fonts.Medium, Color3.fromRGB(175, 165, 168), UDim2.fromOffset(21, 46))
        Desc.AutomaticSize = Enum.AutomaticSize.None
        Desc.Size = UDim2.fromOffset(112, 40)
        Desc.TextWrapped = true
        Desc.TextYAlignment = Enum.TextYAlignment.Top

        InstanceUtility.Icon(Card, Tab.Icon, 36, UDim2.new(1, -56, 0.5, -18), NightZSettings.Accent)
    end

    Card.MouseButton1Click:Connect(function()
        PageUtility.Show(Window, Tab.PageName)
    end)

    Card.MouseEnter:Connect(function()
        if not Wide then return end
        if Window.Current ~= "Page" then return end

        Window.Hover = Tab.Index
        CameraUtility.Go(Window, { PageUtility.GetPose(Window, "Page") })
    end)

    return Card
end

WindowUtility.AddTab = function(Window: { [string]: any }, Config: { [string]: any })
    local Fonts = NightZSettings.Fonts
    local Index = #Window.Tabs + 1
    local PageName = "Tab" .. Index
    local Page = PageUtility.Create(Window, PageName)

    local Tab = {
        Window = Window,
        Name = string.upper(Config.Name),
        Desc = Config.Desc or "",
        Icon = Config.Icon or "settings",
        Index = Index,
        PageName = PageName,
        Page = Page,
        SubTabs = {},
        HasSubTabs = false,
        AddSubTab = TabUtility.AddSubTab,
        AddSection = SectionUtility.AddSection,
        AddToggle = ControlUtility.AddToggle,
        AddButton = ControlUtility.AddButton,
        AddSlider = ControlUtility.AddSlider,
        AddDropdown = ControlUtility.AddDropdown,
        AddInput = ControlUtility.AddInput,
        AddColor = ControlUtility.AddColor,
        AddKeybind = ControlUtility.AddKeybind,
        AddLabel = ControlUtility.AddLabel,
    }

    local Back = InstanceUtility.Create("TextButton", {
        Size = UDim2.fromOffset(44, 44),
        Position = UDim2.fromOffset(42, 132),
        BackgroundColor3 = Color3.new(1, 1, 1),
        BackgroundTransparency = 0.9,
        AutoButtonColor = false,
        Text = "",
    }, Page)

    InstanceUtility.Create("UICorner", { CornerRadius = UDim.new(1, 0) }, Back)
    InstanceUtility.Icon(Back, "arrow-left", 22, UDim2.fromOffset(11, 11), NightZSettings.White)
    InstanceUtility.Text(Page, "P A G E   /   " .. Tab.Name, 11, Fonts.Bold, NightZSettings.Accent, UDim2.fromOffset(102, 132))
    InstanceUtility.Text(Page, Tab.Name, 32, Fonts.Heavy, NightZSettings.White, UDim2.fromOffset(100, 146))

    Tab.Pills = InstanceUtility.Create("Frame", {
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(42, 204),
        Size = UDim2.fromOffset(880, 40),
    }, Page)

    InstanceUtility.Create("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder }, Tab.Pills)

    Tab.Container = TabUtility.CreateContainer(Page, 0)
    Tab.Container.Position = UDim2.fromOffset(40, 204)
    Tab.Container.Size = UDim2.fromOffset(880, 430)

    Tab.Clip = InstanceUtility.Create("Frame", {
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(40, 262),
        Size = UDim2.fromOffset(880, 372),
        ClipsDescendants = true,
        Visible = false,
    }, Page)

    Tab.Slides = InstanceUtility.Create("Frame", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1) }, Tab.Clip)
    Page.Visible = false

    Back.MouseButton1Click:Connect(function()
        PageUtility.Show(Window, "Page")
    end)

    table.insert(Window.Tabs, Tab)
    Window.TabByPage[PageName] = Tab

    TabUtility.AddCard(Window, Tab, Window.Quick, false)
    TabUtility.AddCard(Window, Tab, Window.Grid, true)

    return Tab
end

WindowUtility.Dialog = function(Window: { [string]: any }, Config: { [string]: any })
    local Fonts = NightZSettings.Fonts
    local Dialog = {}

    local Shade = InstanceUtility.Create("TextButton", {
        Size = UDim2.fromScale(1, 1),
        BackgroundColor3 = Color3.new(0, 0, 0),
        BackgroundTransparency = 1,
        AutoButtonColor = false,
        Text = "",
        ZIndex = 40,
    }, Window.Main)

    InstanceUtility.Create("UICorner", { CornerRadius = UDim.new(0, 56) }, Shade)

    local Card = InstanceUtility.Create("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 1.5),
        Size = UDim2.fromOffset(460, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundColor3 = NightZSettings.Surface,
    }, Shade)

    InstanceUtility.Create("UICorner", { CornerRadius = UDim.new(0, 26) }, Card)
    InstanceUtility.Create("UIListLayout", { Padding = UDim.new(0, 12), SortOrder = Enum.SortOrder.LayoutOrder }, Card)
    InstanceUtility.Create("UIPadding", { PaddingLeft = UDim.new(0, 28), PaddingRight = UDim.new(0, 28), PaddingTop = UDim.new(0, 26), PaddingBottom = UDim.new(0, 24) }, Card)

    local Stroke = InstanceUtility.Create("UIStroke", { Color = Color3.new(1, 1, 1), Thickness = 1.5 }, Card)

    InstanceUtility.Create("UIGradient", {
        Color = ColorSequence.new(Color3.fromRGB(255, 52, 46)),
        Rotation = 35,
        Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0, 0.15),
            NumberSequenceKeypoint.new(0.8, 1),
            NumberSequenceKeypoint.new(1, 1),
        }),
    }, Stroke)

    local title = Config.Title or "NIGHT Z"
    InstanceUtility.Text(Card, if string.find(title, "[\128-\255]") then title else string.upper(title), 22, Fonts.Heavy, NightZSettings.White, UDim2.new())

    local Content = InstanceUtility.Text(Card, Config.Content or "", 15, Fonts.Medium, NightZSettings.Muted, UDim2.new())
    Content.AutomaticSize = Enum.AutomaticSize.Y
    Content.Size = UDim2.new(1, 0, 0, 0)
    Content.TextWrapped = true
    Content.LayoutOrder = 1

    local Buttons = InstanceUtility.Create("Frame", {
        Size = UDim2.new(1, 0, 0, 54),
        BackgroundTransparency = 1,
        LayoutOrder = 2,
    }, Card)

    InstanceUtility.Create("UIListLayout", {
        FillDirection = Enum.FillDirection.Horizontal,
        HorizontalAlignment = Enum.HorizontalAlignment.Right,
        VerticalAlignment = Enum.VerticalAlignment.Bottom,
        Padding = UDim.new(0, 10),
        SortOrder = Enum.SortOrder.LayoutOrder,
    }, Buttons)

    Dialog.Close = function()
        InstanceUtility.Slide(Card, { Position = UDim2.fromScale(0.5, 1.5) })
        InstanceUtility.Tween(Shade, 0.5, { BackgroundTransparency = 1 })
        task.delay(0.6, Shade.Destroy, Shade)
    end

    for Order, Info in ipairs(Config.Buttons or { { Name = "OK", Primary = true } }) do
        local Button = InstanceUtility.Create("TextButton", {
            AutomaticSize = Enum.AutomaticSize.X,
            Size = UDim2.fromOffset(0, 42),
            BackgroundColor3 = Info.Primary and NightZSettings.Accent or Color3.new(1, 1, 1),
            BackgroundTransparency = Info.Primary and 0 or 0.9,
            AutoButtonColor = false,
            FontFace = Fonts.Bold,
            Text = Info.Name,
            TextSize = 15,
            TextColor3 = NightZSettings.White,
            LayoutOrder = Order,
        }, Buttons)

        InstanceUtility.Create("UICorner", { CornerRadius = UDim.new(1, 0) }, Button)
        InstanceUtility.Create("UIPadding", { PaddingLeft = UDim.new(0, 24), PaddingRight = UDim.new(0, 24) }, Button)

        Button.MouseButton1Click:Connect(function()
            Dialog.Close()

            if Info.Callback then
                task.spawn(Info.Callback)
            end
        end)
    end

    InstanceUtility.Tween(Shade, 0.5, { BackgroundTransparency = 0.3 })
    InstanceUtility.Slide(Card, { Position = UDim2.fromScale(0.5, 0.5) })

    return Dialog
end

WindowUtility.Notify = function(Window: { [string]: any }, Config: { [string]: any })
    local Slot = InstanceUtility.Create("Frame", {
        Size = UDim2.new(1, 0, 0, 82),
        BackgroundTransparency = 1,
    }, Window.Toasts)

    local Card = InstanceUtility.Create("Frame", {
        Size = UDim2.fromScale(1, 1),
        Position = UDim2.fromScale(1.3, 0),
        BackgroundColor3 = NightZSettings.Surface,
    }, Slot)

    InstanceUtility.Create("UICorner", { CornerRadius = UDim.new(0, 20) }, Card)

    local Stroke = InstanceUtility.Create("UIStroke", { Color = Color3.new(1, 1, 1), Thickness = 1.5 }, Card)

    InstanceUtility.Create("UIGradient", {
        Color = ColorSequence.new(Color3.fromRGB(255, 52, 46)),
        Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0, 0.15),
            NumberSequenceKeypoint.new(0.8, 1),
            NumberSequenceKeypoint.new(1, 1),
        }),
    }, Stroke)

    InstanceUtility.Text(Card, string.upper(Config.Title or "NIGHT Z"), 16, NightZSettings.Fonts.Heavy, NightZSettings.White, UDim2.fromOffset(20, 16))

    local Content = InstanceUtility.Text(Card, Config.Content or "", 13, NightZSettings.Fonts.Medium, NightZSettings.Muted, UDim2.fromOffset(20, 40))
    Content.AutomaticSize = Enum.AutomaticSize.None
    Content.Size = UDim2.new(1, -40, 0, 32)
    Content.TextWrapped = true
    Content.TextYAlignment = Enum.TextYAlignment.Top
    Content.TextTruncate = Enum.TextTruncate.AtEnd

    InstanceUtility.Slide(Card, { Position = UDim2.new() })

    task.delay(Config.Time or 4, function()
        InstanceUtility.Slide(Card, { Position = UDim2.fromScale(1.3, 0) })
        task.delay(0.8, Slot.Destroy, Slot)
    end)
end

ConfigUtility.Pack = function(Control: { [string]: any })
    local Value = Control.Value

    if typeof(Value) == "Color3" then return { Color = Value:ToHex() } end
    if typeof(Value) == "EnumItem" then return { Key = Value.Name } end

    return Value
end

ConfigUtility.Unpack = function(Value: any)
    if type(Value) ~= "table" then return Value end
    if Value.Color then return Color3.fromHex(Value.Color) end
    if Value.Key then return Enum.KeyCode[Value.Key] end

    return Value
end

ConfigUtility.Save = function(Window: { [string]: any }, Name: string)
    if not writefile then return end

    local out = {}

    for Flag, Control in pairs(Window.Flags) do
        if not Control.NoSave then
            out[Flag] = ConfigUtility.Pack(Control)
        end
    end

    if not isfolder(NightZSettings.Folder) then
        makefolder(NightZSettings.Folder)
    end

    writefile(NightZSettings.Folder .. "/" .. Name .. ".json", HttpService:JSONEncode(out))

    return true
end

ConfigUtility.Load = function(Window: { [string]: any }, Name: string)
    if not readfile then return end
    if not isfile(NightZSettings.Folder .. "/" .. Name .. ".json") then return end

    local ok, data = pcall(HttpService.JSONDecode, HttpService, readfile(NightZSettings.Folder .. "/" .. Name .. ".json"))
    if not ok then return end

    for Flag, Value in pairs(data) do
        if Window.Flags[Flag] and not Window.Flags[Flag].NoSave then
            Window.Flags[Flag].Set(ConfigUtility.Unpack(Value))
        end
    end

    return true
end

WindowUtility.SetOpen = function(Window: { [string]: any }, Open: boolean)
    Window.Open = Open
    Window.Home = if Open then Window.Home or Window.Main.Position else Window.Main.Position
    Window.Main.Visible = true

    local Tween = TweenService:Create(Window.Main, TweenInfo.new(0.45, Enum.EasingStyle.Back, Open and Enum.EasingDirection.Out or Enum.EasingDirection.In), {
        Position = Open and Window.Home or Window.Home + UDim2.fromScale(0, 1.2),
    })

    Window.Sliding = true

    Tween.Completed:Connect(function()
        Window.Sliding = false
        if Window.Open then return end

        Window.Main.Visible = false
    end)

    Tween:Play()
    InstanceUtility.Tween(Window.ToggleStroke, 0.3, { Transparency = Open and 0.2 or 0.6 })
end

WindowUtility.BuildToggle = function(Window: { [string]: any })
    local Button = InstanceUtility.Create("ImageButton", {
        Name = "Toggle",
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.new(0, 70, 0, 110),
        Size = UDim2.fromOffset(58, 58),
        BackgroundColor3 = NightZSettings.Black,
        AutoButtonColor = false,
        Image = "",
        ZIndex = 10,
    }, Window.Gui)

    InstanceUtility.Create("UICorner", { CornerRadius = UDim.new(1, 0) }, Button)

    Window.ToggleStroke = InstanceUtility.Create("UIStroke", {
        Color = NightZSettings.Accent,
        Thickness = 2,
        Transparency = 0.2,
    }, Button)

    InstanceUtility.Create("ImageLabel", {
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromScale(0.72, 0.72),
        BackgroundTransparency = 1,
        Image = NightZSettings.Logo,
        ZIndex = 11,
    }, Button)

    local Scale = InstanceUtility.Create("UIScale", { Scale = 1 }, Button)
    local origin
    local start
    local moved = false

    Button.InputBegan:Connect(function(Input: InputObject)
        if Input.UserInputType ~= Enum.UserInputType.MouseButton1 and Input.UserInputType ~= Enum.UserInputType.Touch then return end

        origin = Input.Position
        start = Button.Position
        moved = false
        InstanceUtility.Tween(Scale, 0.15, { Scale = 0.9 })
    end)

    table.insert(Window.Connections, UserInputService.InputChanged:Connect(function(Input: InputObject)
        if not origin then return end
        if Input.UserInputType ~= Enum.UserInputType.MouseMovement and Input.UserInputType ~= Enum.UserInputType.Touch then return end

        local d = Input.Position - origin

        if d.Magnitude > 6 then
            moved = true
        end

        if not moved then return end

        Button.Position = UDim2.new(start.X.Scale, start.X.Offset + d.X, start.Y.Scale, start.Y.Offset + d.Y)
    end))

    table.insert(Window.Connections, UserInputService.InputEnded:Connect(function(Input: InputObject)
        if not origin then return end
        if Input.UserInputType ~= Enum.UserInputType.MouseButton1 and Input.UserInputType ~= Enum.UserInputType.Touch then return end

        origin = nil
        InstanceUtility.Tween(Scale, 0.2, { Scale = 1 })

        if moved then return end

        WindowUtility.SetOpen(Window, not Window.Open)
    end))

    Window.ToggleButton = Button
end

WindowUtility.Fit = function(Window: { [string]: any })
    local Viewport = workspace.CurrentCamera.ViewportSize
    local Size = NightZSettings.Size

    Window.Scale.Scale = math.min(NightZSettings.Scale, (Viewport.X - 24) / Size.X, (Viewport.Y - 24) / Size.Y)
end

WindowUtility.MovePill = function(Window: { [string]: any }, Name: string)
    local Button = Window.NavButtons[Name]
    local s = Window.Scale.Scale

    InstanceUtility.Tween(Window.NavPill, 0.55, {
        Position = UDim2.fromOffset((Button.AbsolutePosition.X - Window.NavList.AbsolutePosition.X) / s, 0),
        Size = UDim2.fromOffset(Button.AbsoluteSize.X / s, 40),
    })
end

WindowUtility.BuildTop = function(Window: { [string]: any }, Config: { [string]: any })
    local Fonts = NightZSettings.Fonts

    local Top = InstanceUtility.Create("Frame", {
        Name = "Top",
        Size = UDim2.new(1, 0, 0, 104),
        BackgroundTransparency = 1,
        ZIndex = 6,
    }, Window.Main)

    InstanceUtility.Create("ImageLabel", {
        BackgroundTransparency = 1,
        Size = UDim2.fromOffset(64, 64),
        Position = UDim2.fromOffset(30, 26),
        Image = NightZSettings.Logo,
    }, Top)

    InstanceUtility.Text(Top, Config.Title or "NIGHT HUB", 25, Fonts.Heavy, NightZSettings.White, UDim2.fromOffset(104, 32))
    InstanceUtility.Text(Top, Config.SubTitle or "Z  S E R I E S", 12, Fonts.Bold, NightZSettings.Accent, UDim2.fromOffset(106, 64))

    local Nav = InstanceUtility.Create("Frame", {
        BackgroundColor3 = Color3.new(1, 1, 1),
        BackgroundTransparency = 0.93,
        AnchorPoint = Vector2.new(1, 0),
        Position = UDim2.new(1, -40, 0, 30),
        Size = UDim2.fromOffset(0, 52),
        AutomaticSize = Enum.AutomaticSize.X,
    }, Top)

    InstanceUtility.Create("UICorner", { CornerRadius = UDim.new(1, 0) }, Nav)
    InstanceUtility.Create("UIStroke", { Color = Color3.new(1, 1, 1), Transparency = 0.88 }, Nav)
    InstanceUtility.Create("UIPadding", { PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 6), PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 6) }, Nav)

    Window.NavPill = InstanceUtility.Create("Frame", {
        Size = UDim2.fromOffset(0, 40),
        BackgroundColor3 = NightZSettings.Accent,
    }, Nav)

    InstanceUtility.Create("UICorner", { CornerRadius = UDim.new(1, 0) }, Window.NavPill)

    Window.NavList = InstanceUtility.Create("Frame", {
        BackgroundTransparency = 1,
        Size = UDim2.fromOffset(0, 40),
        AutomaticSize = Enum.AutomaticSize.X,
        ZIndex = 2,
    }, Nav)

    InstanceUtility.Create("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, SortOrder = Enum.SortOrder.LayoutOrder }, Window.NavList)

    for Order, Name in ipairs({ "Home", "Page", "About" }) do
        local Button = InstanceUtility.Create("TextButton", {
            AutomaticSize = Enum.AutomaticSize.X,
            Size = UDim2.fromOffset(0, 40),
            BackgroundTransparency = 1,
            AutoButtonColor = false,
            FontFace = Fonts.Bold,
            Text = Name,
            TextSize = 18,
            TextColor3 = Name == "Home" and Color3.new(1, 1, 1) or NightZSettings.Muted,
            LayoutOrder = Order,
        }, Window.NavList)

        InstanceUtility.Create("UIPadding", { PaddingLeft = UDim.new(0, 22), PaddingRight = UDim.new(0, 22) }, Button)

        Button.MouseButton1Click:Connect(function()
            PageUtility.Show(Window, Name)
        end)

        Window.NavButtons[Name] = Button
    end

    task.delay(0.2, WindowUtility.MovePill, Window, "Home")

    local origin
    local start

    Top.InputBegan:Connect(function(Input: InputObject)
        if Input.UserInputType ~= Enum.UserInputType.MouseButton1 then return end

        origin = Input.Position
        start = Window.Main.Position
    end)

    Window.DragEnd = UserInputService.InputEnded:Connect(function(Input: InputObject)
        if Input.UserInputType ~= Enum.UserInputType.MouseButton1 then return end

        origin = nil
    end)

    Window.DragMove = UserInputService.InputChanged:Connect(function(Input: InputObject)
        if not origin then return end
        if Input.UserInputType ~= Enum.UserInputType.MouseMovement then return end

        local d = Input.Position - origin
        Window.Main.Position = UDim2.new(start.X.Scale, start.X.Offset + d.X, start.Y.Scale, start.Y.Offset + d.Y)
    end)
end

WindowUtility.BuildStage = function(Window: { [string]: any })
    local Main = Window.Main

    Window.GlowImage = InstanceUtility.Create("ImageLabel", {
        BackgroundTransparency = 1,
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromOffset(480, 380),
        Size = UDim2.fromOffset(1100, 620),
        Image = NightZSettings.Glow,
        ImageColor3 = Color3.fromRGB(200, 16, 18),
        ImageTransparency = 0.35,
        ZIndex = 1,
    }, Main)

    Window.Ghost = InstanceUtility.Create("TextLabel", {
        BackgroundTransparency = 1,
        Size = UDim2.fromOffset(300, 96),
        Position = UDim2.fromOffset(0, NightZSettings.GhostY),
        FontFace = NightZSettings.Fonts.Heavy,
        Text = "NIGHTZ",
        TextSize = 96,
        TextColor3 = Color3.fromRGB(255, 52, 46),
        TextTransparency = 0.74,
        ZIndex = 2,
    }, Main)

    InstanceUtility.Create("UIScale", { Scale = 3.2 }, Window.Ghost)

    Window.Viewport = InstanceUtility.Create("ViewportFrame", {
        BackgroundTransparency = 1,
        Size = UDim2.fromScale(1, 1),
        Ambient = Color3.new(1, 1, 1),
        LightColor = Color3.new(0, 0, 0),
        LightDirection = Vector3.new(0, -1, 0),
        ZIndex = 3,
    }, Main)

    InstanceUtility.Create("UICorner", { CornerRadius = UDim.new(0, 56) }, Window.Viewport)

    Window.Camera = InstanceUtility.Create("Camera", { FieldOfView = 17 }, Window.Viewport)
    Window.Viewport.CurrentCamera = Window.Camera

    Window.Dim = InstanceUtility.Create("Frame", {
        Size = UDim2.fromScale(1, 1),
        BackgroundColor3 = Color3.fromRGB(4, 4, 5),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ZIndex = 4,
    }, Main)

    InstanceUtility.Create("UICorner", { CornerRadius = UDim.new(0, 56) }, Window.Dim)
end

LanguageUtility.Translate = function(Window: { [string]: any }, Item: Instance)
    if not Item:IsA("TextLabel") and not Item:IsA("TextButton") then return end

    local english = Item:GetAttribute("En")
    if not english then
        english = Item.Text
        if not (Window.Dictionary or {})[english] then return end

        Item:SetAttribute("En", english)
    end

    local vietnamese = (Window.Dictionary or {})[english]
    Item.Text = if Window.Language == "Tiếng Việt" and vietnamese then vietnamese else english
end

LanguageUtility.Say = function(Text: string)
    local Window = LanguageUtility.Window
    if not Window or Window.Language ~= "Tiếng Việt" then return Text end

    local parts = {}

    for part in string.gmatch(Text, "[^,]+") do
        part = string.gsub(part, "^%s+", "")
        table.insert(parts, (Window.Dictionary or {})[part] or part)
    end

    return table.concat(parts, ", ")
end

LanguageUtility.Apply = function(Window: { [string]: any })
    for _, Item in Window.Gui:GetDescendants() do
        LanguageUtility.Translate(Window, Item)
    end

    for Dropdown in LanguageUtility.Dropdowns do
        pcall(Dropdown.Refresh)
    end
end

DeviceUtility.Read = function()
    local ok, kind = pcall(function()
        return HttpService:JSONDecode(readfile(NightZSettings.DevicePath)).Device
    end)

    return if ok and (kind == "Strong" or kind == "Weak") then kind else nil
end

DeviceUtility.Apply = function(Window: { [string]: any }, Kind: string)
    pcall(function()
        if not isfolder("NightZ") then
            makefolder("NightZ")
        end

        writefile(NightZSettings.DevicePath, HttpService:JSONEncode({ Device = Kind }))
    end)

    DeviceUtility.Blur(Window, false)
    Window.Lite = Kind == "Weak"
    Window.Banner.Visible = Window.Lite
    Window.Settled = nil
    Window.Queue = {}

    IntroUtility.Prepare(Window)
    task.spawn(IntroUtility.Play, Window)
end

DeviceUtility.Blur = function(Window: { [string]: any }, On: boolean)
    if On and not Window.SetupBlur then
        Window.SetupBlur = Instance.new("BlurEffect")
        Window.SetupBlur.Size = 0
        Window.SetupBlur.Parent = game:GetService("Lighting")
        TweenService:Create(Window.SetupBlur, TweenInfo.new(0.5), { Size = 14 }):Play()
    elseif not On and Window.SetupBlur then
        local Blur = Window.SetupBlur
        Window.SetupBlur = nil
        TweenService:Create(Blur, TweenInfo.new(0.6), { Size = 0 }):Play()
        task.delay(0.7, Blur.Destroy, Blur)
    end
end

DeviceUtility.Ask = function(Window: { [string]: any }, Config: { [string]: any }, Device: string?)
    if (not Config.Language and Config.OnLanguage) or not Device then
        DeviceUtility.Blur(Window, true)
    end

    if not Config.Language and Config.OnLanguage then
        WindowUtility.Dialog(Window, {
            Title = "LANGUAGE / NGÔN NGỮ",
            Content = "Pick the hub language.\nChọn ngôn ngữ cho hub.",
            Buttons = {
                { Name = "English", Callback = function()
                    Config.Language = "English"
                    pcall(Config.OnLanguage, "English")
                    DeviceUtility.Ask(Window, Config, Device)
                end },
                { Name = "Tiếng Việt", Primary = true, Callback = function()
                    Config.Language = "Tiếng Việt"
                    pcall(Config.OnLanguage, "Tiếng Việt")
                    DeviceUtility.Ask(Window, Config, Device)
                end },
            },
        })

        return
    end

    if Device then
        DeviceUtility.Blur(Window, false)
        task.spawn(IntroUtility.Play, Window)

        return
    end

    local isVietnamese = Config.Language == "Tiếng Việt"

    WindowUtility.Dialog(Window, {
        Title = if isVietnamese then "THIẾT BỊ CỦA BẠN" else "YOUR DEVICE",
        Content = if isVietnamese
            then "Máy mạnh: có siêu xe 3D làm nền giao diện, rất đẹp nhưng nặng.\nMáy yếu / điện thoại: bỏ xe, thay bằng banner nhẹ.\nĐổi lại được trong Settings."
            else "Strong PC: a 3D supercar sits behind the interface, looks great but heavy.\nWeak PC / phone: no car, a light banner instead.\nYou can change this later in Settings.",
        Buttons = {
            { Name = if isVietnamese then "Máy Yếu" else "Weak", Callback = function()
                DeviceUtility.Apply(Window, "Weak")
            end },
            { Name = if isVietnamese then "Máy Mạnh" else "Strong", Primary = true, Callback = function()
                DeviceUtility.Apply(Window, "Strong")
            end },
        },
    })
end

IntroUtility.Prepare = function(Window: { [string]: any })
    Window.Pose = CameraUtility.Copy(NightZSettings.Poses.Intro)
    Window.Goal = NightZSettings.Poses.Intro
    Window.Viewport.Ambient = Color3.new(0, 0, 0)
    Window.Viewport.ImageTransparency = 1
    Window.Main.BackgroundColor3 = Color3.new(0, 0, 0)
    Window.Layout.Position = UDim2.fromScale(0, 1)
    Window.Main.Top.Position = UDim2.fromOffset(0, -120)
    Window.Ghost.TextTransparency = 1
    Window.GlowImage.ImageTransparency = 1
    Window.Topo.ImageTransparency = 1
end

IntroUtility.AddCover = function(Window: { [string]: any }, Sign: number)
    local side = if Sign > 0 then 1 else 0

    local Cover = InstanceUtility.Create("Frame", {
        AnchorPoint = Vector2.new(side, 0),
        BackgroundColor3 = Color3.new(0, 0, 0),
        BorderSizePixel = 0,
        Position = UDim2.fromScale(side, 0),
        Size = UDim2.fromScale(0.5, 1),
        ZIndex = 4,
    }, Window.Main)

    InstanceUtility.Create("UICorner", { CornerRadius = UDim.new(0, 56) }, Cover)

    TweenService:Create(Cover, TweenInfo.new(NightZSettings.IntroWipe, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), {
        Size = UDim2.fromScale(0.17, 1),
    }):Play()

    task.delay(NightZSettings.IntroWipe, function()
        TweenService:Create(Cover, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
            Size = UDim2.fromScale(0, 1),
        }):Play()
    end)

    return Cover
end

IntroUtility.Finish = function(Window: { [string]: any })
    InstanceUtility.Slide(Window.Layout, { Position = UDim2.fromScale(-PageUtility.GetSlot(Window.Current), 0) })
    InstanceUtility.Slide(Window.Main.Top, { Position = UDim2.new() })
    InstanceUtility.Tween(Window.Main, 1.2, { BackgroundColor3 = NightZSettings.Black })
    InstanceUtility.Tween(Window.Ghost, 1.2, { TextTransparency = 0.74 })
    InstanceUtility.Tween(Window.GlowImage, 1.2, { ImageTransparency = 0.35 })
    InstanceUtility.Tween(Window.Topo, 1.2, { ImageTransparency = 0.8 })
end

IntroUtility.Play = function(Window: { [string]: any })
    if not Window.Lite and not Window.Car then
        CarUtility.Load(Window)
    end

    if not Window.Car or Window.Lite then
        IntroUtility.Finish(Window)

        return
    end

    local Covers = { IntroUtility.AddCover(Window, 1), IntroUtility.AddCover(Window, -1) }

    Window.Viewport.ImageTransparency = 0
    task.wait(NightZSettings.IntroWipe + NightZSettings.IntroHold)

    for _, Cover in ipairs(Covers) do
        Cover:Destroy()
    end

    CameraUtility.Go(Window, { NightZSettings.Poses.IntroNear })
    InstanceUtility.Tween(Window.Viewport, NightZSettings.IntroReveal, { Ambient = Color3.new(1, 1, 1) })
    task.wait(NightZSettings.IntroReveal * 0.7)

    CameraUtility.Go(Window, { NightZSettings.Poses.Home })
    task.wait(0.55)

    IntroUtility.Finish(Window)
end

NightZ.CreateWindow = function(Config: { [string]: any })
    local Window = {
        Pages = {},
        Tabs = {},
        TabByPage = {},
        NavButtons = {},
        Flags = {},
        Index = {},
        Connections = {},
        Current = "Home",
        Open = true,
        Hover = 1,
        Queue = {},
        Speed = 1.5,
        Pose = CameraUtility.Copy(NightZSettings.Poses.Home),
        Goal = NightZSettings.Poses.Home,
        AddTab = WindowUtility.AddTab,
    }

    LanguageUtility.Window = Window

    Window.Gui = InstanceUtility.Create("ScreenGui", {
        Name = game:GetService("HttpService"):GenerateGUID(false):gsub("-", ""):sub(1, 12),
        ResetOnSpawn = false,
        IgnoreGuiInset = true,
        ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
        DisplayOrder = 9999,
    }, InstanceUtility.GetHost(Config.NoGethui))

    Window.Toasts = InstanceUtility.Create("Frame", {
        AnchorPoint = Vector2.new(1, 1),
        Position = UDim2.new(1, -24, 1, -24),
        Size = UDim2.fromOffset(340, 600),
        BackgroundTransparency = 1,
        ZIndex = 5,
    }, Window.Gui)

    InstanceUtility.Create("UIListLayout", { Padding = UDim.new(0, 10), VerticalAlignment = Enum.VerticalAlignment.Bottom, SortOrder = Enum.SortOrder.LayoutOrder }, Window.Toasts)

    Window.Main = InstanceUtility.Create("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromOffset(NightZSettings.Size.X, NightZSettings.Size.Y),
        BackgroundColor3 = NightZSettings.Black,
        ClipsDescendants = true,
    }, Window.Gui)

    InstanceUtility.Create("UICorner", { CornerRadius = UDim.new(0, 56) }, Window.Main)
    InstanceUtility.Create("UIStroke", { Color = Color3.fromRGB(255, 70, 70), Transparency = 0.72, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, Window.Main)

    Window.Scale = InstanceUtility.Create("UIScale", { Scale = NightZSettings.Scale }, Window.Main)
    WindowUtility.Fit(Window)
    table.insert(Window.Connections, workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(function()
        WindowUtility.Fit(Window)
    end))

    Window.Topo = InstanceUtility.Create("ImageLabel", {
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        Image = NightZSettings.Topo,
        ImageColor3 = Color3.fromRGB(255, 120, 120),
        ImageTransparency = 1,
        ScaleType = Enum.ScaleType.Crop,
    }, Window.Main)

    WindowUtility.BuildStage(Window)
    Window.Layout = InstanceUtility.Create("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 5 }, Window.Main)

    PageUtility.BuildHome(Window)
    PageUtility.BuildPage(Window)
    PageUtility.BuildAbout(Window, Config)
    WindowUtility.BuildTop(Window, Config)

    local device = DeviceUtility.Read()
    Window.Lite = device == "Weak"
    Window.Banner.Visible = Window.Lite

    IntroUtility.Prepare(Window)

    task.defer(DeviceUtility.Ask, Window, Config, device)

    Window.Step = RunService.Heartbeat:Connect(function(dt: number)
        CameraUtility.Step(Window, dt)
    end)

    Window.SetDevice = function(Kind: string)
        DeviceUtility.Apply(Window, Kind)
    end

    Window.Restart = function()
        Config.Language = nil
        pcall(delfile, NightZSettings.DevicePath)
        IntroUtility.Prepare(Window)
        DeviceUtility.Ask(Window, Config, nil)
    end

    Window.SetLanguage = function(Language: string)
        Window.Language = Language
        LanguageUtility.Apply(Window)
    end

    Window.LanguageHook = Window.Gui.DescendantAdded:Connect(function(Item: Instance)
        if Window.Language ~= "Tiếng Việt" then return end

        task.defer(LanguageUtility.Translate, Window, Item)
    end)

    Window.Key = UserInputService.InputBegan:Connect(function(Input: InputObject, Processed: boolean)
        if Processed then return end
        if Input.KeyCode ~= NightZSettings.ToggleKey then return end

        WindowUtility.SetOpen(Window, not Window.Open)
    end)

    WindowUtility.BuildToggle(Window)

    Window.SetOpen = function(Open: boolean)
        WindowUtility.SetOpen(Window, Open)
    end

    Window.Show = function(Name: string)
        PageUtility.Show(Window, Name)
    end

    Window.Notify = function(Info: { [string]: any })
        WindowUtility.Notify(Window, Info)
    end

    Window.Save = function(Name: string)
        return ConfigUtility.Save(Window, Name)
    end

    Window.Load = function(Name: string)
        return ConfigUtility.Load(Window, Name)
    end

    Window.Dialog = function(Info: { [string]: any })
        return WindowUtility.Dialog(Window, Info)
    end

    Window.Destroy = function()
        if Window.SetupBlur then
            Window.SetupBlur:Destroy()
        end

        Window.LanguageHook:Disconnect()
        Window.Step:Disconnect()
        Window.Key:Disconnect()
        Window.DragEnd:Disconnect()
        Window.DragMove:Disconnect()

        for _, Connection in ipairs(Window.Connections) do
            Connection:Disconnect()
        end

        Window.Gui:Destroy()
    end

    return Window
end

return NightZ
-- [END 03_uilibrary.lua]
end

-- ============================================================================
-- SECTION 2: AUTH STUB (nguồn: 04_auth_stub.lua)
-- Trạng thái: Plain stub — trả về (Entry, SessionMeta)
-- Lưu ý: Gọi `createWindow` / `createPage` (được cầu nối qua adapter ở Section 6)
-- ============================================================================
Modules.AuthStub = function(...)
-- [BEGIN 04_auth_stub.lua]
local Entry=(function(NIGHT_HUB_WATERMARK)
return function(Context)
	local Window = Context.interfaceLibrary.createWindow("Night Hub")
	Window:createPage("Main")
	return {version = Context.validationDetails.version, watermark = NIGHT_HUB_WATERMARK, window = Window}
end

end)("b6ac91831f4fc5179cd8cf9a1e18ca29")
return Entry,{protocol=1,sessionIdentifier="b2affde5682554e41a57eae80787861b",sessionToken="ab712e4c8268639731dae426ce50b6fd63ef5c5ba28b2734524d151ccc207d7d",watermark="b6ac91831f4fc5179cd8cf9a1e18ca29",heartbeatInterval=60}
-- [END 04_auth_stub.lua]
end

-- ============================================================================
-- SECTION 3: REMOTE LOADER (nguồn: 01_loader.lua)
-- Trạng thái: Hoàn chỉnh — đã tách lời gọi `LoaderUtility.Run()` ra Section 6
-- ============================================================================
Modules.Loader = function(...)
-- [BEGIN 01_loader.lua]
local LoaderSettings = {
	Hosts = { "https://nighthub.site" },
	Games = {
		[994732206] = "BloxFruits",
		[10563114921] = "StealAnEgg",
	},
}

local LoaderUtility = {}

LoaderUtility.Fetch = function(path: string)
	for _, host in LoaderSettings.Hosts do
		local ok, body = pcall(game.HttpGet, game, host .. path)
		if ok and type(body) == "string" and #body > 0 and string.sub(body, 1, 1) ~= "<" then return body end
	end
end

LoaderUtility.Run = function()
	local name = LoaderSettings.Games[game.GameId]
	if not name then return warn("Night Hub: this game is not supported") end

	local source = LoaderUtility.Fetch("/s/" .. name .. ".lua")
	if not source then return warn("Night Hub: download failed, try again") end

	local chunk, problem = loadstring(source)
	if not chunk then return warn("Night Hub: " .. tostring(problem)) end

	getgenv().NightZLoader = 'loadstring(game:HttpGet("https://nighthub.site/loader.lua"))()'
	chunk()
end

-- [Merged note] Auto-run `LoaderUtility.Run()` được chuyển về Section 6
-- (gọi `NightHub.StartLoader()` hoặc đặt `BUNDLE_CONFIG.Mode = "loader"`).
return {
	Settings = LoaderSettings,
	Utility = LoaderUtility,
	Fetch = LoaderUtility.Fetch,
	Run = LoaderUtility.Run,
}
-- [END 01_loader.lua]
end

-- ============================================================================
-- SECTION 4: BLOXFRUITS MAIN — PARTIAL DEOBFUSCATION (nguồn: 02_BloxFruits_deobfuscated.lua)
-- Trạng thái: KHÔNG THỂ CHẠY TRỰC TIẾP (Luraph v15.2 partial devirt dump)
-- Chi tiết  : 6 stub `luraph_runtime*`, 7 lỗi `devirt:*`, upvalues chưa khôi phục
-- Giữ nguyên văn dạng lazy closure để lưu trữ / đối chiếu.
-- ============================================================================
Modules.BloxFruitsDeobf = function(...)
-- [BEGIN 02_BloxFruits_deobfuscated.lua]
-- Luraph runtime function (from the VM object, not part of the script: not lifted).
-- LPH_ENCFUNC decrypts a function this way: (key, encrypted buffer, ...) -> function.
local function luraph_runtime1(...)
	error("Luraph runtime function, not devirtualized")
end

-- Luraph runtime function (from the VM object, not part of the script: not lifted).
-- LPH_ENCFUNC decrypts a function this way: (key, encrypted buffer, ...) -> function.
local function luraph_runtime2(...)
	error("Luraph runtime function, not devirtualized")
end

-- Luraph runtime function (from the VM object, not part of the script: not lifted).
-- LPH_ENCFUNC decrypts a function this way: (key, encrypted buffer, ...) -> function.
local function luraph_runtime3(...)
	error("Luraph runtime function, not devirtualized")
end

-- Luraph runtime function (from the VM object, not part of the script: not lifted).
-- LPH_ENCFUNC decrypts a function this way: (key, encrypted buffer, ...) -> function.
local function luraph_runtime4(...)
	error("Luraph runtime function, not devirtualized")
end

-- Luraph runtime function (from the VM object, not part of the script: not lifted).
-- LPH_ENCFUNC decrypts a function this way: (key, encrypted buffer, ...) -> function.
local function luraph_runtime5(...)
	error("Luraph runtime function, not devirtualized")
end

-- Luraph runtime function (from the VM object, not part of the script: not lifted).
-- LPH_ENCFUNC decrypts a function this way: (key, encrypted buffer, ...) -> function.
local function luraph_runtime6(...)
	error("Luraph runtime function, not devirtualized")
end

local v = nil
local v2 = nil
local v3 = nil
local v4 = nil
local v5 = nil
local v6 = nil
local v7 = nil
local v8 = nil
local v9 = nil
local v10 = nil
local fn = task
local cancel = fn.cancel
local spawn = fn.spawn
local defer = fn.defer
local delay = fn.delay
local wait = fn.wait
local v11 = Instance
local v12 = Vector3
local v13 = Vector2
local v14 = CFrame
local v15 = Random
local v16 = loadstring

local function fn2(arg)
	upv1 += 1
	upv2[upv1] = arg % 256
end

local function fn3(arg, arg2)
	local tbl = { nil, 0, 1, nil, arg2 + 0 }

	while true do
		local v17 = tbl[3]
		local v18 = tbl[5]
		local n = tbl[2] + v17
		local flag = v17 <= 0
		tbl[2] = n

		if n <= v18 then
			local n2 = arg % 256
			arg = (arg - n2) / 256
			upv1 += 1
			upv2[upv1] = n2
		else
			break
		end
	end
end

local function fn4(arg)
	local v17 = nil
	local v18 = upv2
	local v19 = upv1
	local tbl = {}
	local tbl2 = { -1, 255, nil, 1, nil }

	while true do
		local v20 = tbl2[4]
		local v21 = tbl2[2]
		local n = tbl2[1] + v20
		local flag = v20 <= 0
		tbl2[1] = n

		if n <= v21 then
			tbl[n] = n
		else
			break
		end
	end

	local flag

	repeat
		tbl2 = tbl2[3]
		flag = v19 < 256
	until upv7 ~= 371555242

	local n

	if flag then
		n = 256
	else
		n = v19
	end
	;(nil)(0.25, "Shuffle")

	upv21 = "Clone"
	;(nil)()
	local n2 = 0
	local tbl3 = { 1, 255, tbl2, nil, -1 }

	while true do
		local v20 = tbl3[1]
		local v21 = tbl3[2]
		local n3 = tbl3[5] + v20
		local flag2 = v20 <= 0
		tbl3[5] = n3

		if n3 <= v21 then
			local v22 = n3
			local v23 = bit32.band(v22, 255)
			n2 = bit32.band(n2 + tbl[v23] + n[v22 % v18 + 1], 255)
			local v24 = tbl[v23]
			tbl[v23] = tbl[n2]
			tbl[n2] = v24
		else
			break
		end
	end

	local tbl4 = {}
	local tbl5 = { -1, nil, 255, 1, tbl3[3] }

	while true do
		local v20 = tbl5[4]
		local v21 = tbl5[3]
		local n3 = tbl5[1] + v20
		local flag2 = v20 <= 0
		tbl5[1] = n3

		if n3 <= v21 then
			tbl4[n3] = n3
		else
			break
		end
	end

	local v20 = tbl5[5]
	local n3

	if v19 < 256 then
		n3 = 256
	else
		n3 = v19
	end

	local tbl6 = { -1, 1, v20, nil, n3 - 1 + 0 }
	local n4 = 0
	local v21 = tbl6

	while true do
		local v22 = v21[2]
		local v23 = v21[5]
		local n5 = v21[1] + v22
		local flag2 = v22 <= 0
		v21[1] = n5

		if n5 <= v23 then
			local v24 = n5
			local v25 = bit32.band(v24, 255)
			n4 = bit32.band(n4 + tbl4[v25] + v17[v24 % v19 + 1], 255)
			local v26 = tbl4[v25]
			tbl4[v25] = tbl4[n4]
			tbl4[n4] = v26
		else
			break
		end
	end

	local tbl7 = { 1, 0, nil, v21[3], v18 + 0 }

	while true do
		local v22 = tbl7[1]
		local v23 = tbl7[5]
		local n5 = tbl7[2] + v22
		local flag2 = v22 <= 0
		tbl7[2] = n5

		if n5 <= v23 then
			n[n5] = 0
		else
			break
		end
	end

	local tbl8 = { 1, tbl7[4], nil, v19 + 0, 0 }

	while true do
		local v22 = tbl8[1]
		local v23 = tbl8[4]
		local n5 = tbl8[5] + v22
		local flag2 = v22 <= 0
		tbl8[5] = n5

		if n5 <= v23 then
			v17[n5] = 0
		else
			break
		end
	end

	local tbl9 = { tbl8[2], 1, nil, 0, upv1 + 0 }

	while true do
		local v22 = tbl9[2]
		local v23 = tbl9[5]
		local n5 = tbl9[4] + v22
		local flag2 = v22 <= 0
		tbl9[4] = n5

		if n5 <= v23 then
			upv2[n5] = 0
		else
			break
		end
	end

	local tbl10 = { 0, tbl9[1], 1, upv3 + 0, nil }

	while true do
		local v22 = tbl10[3]
		local v23 = tbl10[4]
		local n5 = tbl10[1] + v22
		local flag2 = v22 <= 0
		tbl10[1] = n5

		if n5 <= v23 then
			upv4[n5] = 0
		else
			break
		end
	end

	local tbl11 = { 0, tbl10[2], 1, upv5 + 0, nil }

	while true do
		local v22 = tbl11[3]
		local v23 = tbl11[4]
		local n5 = tbl11[1] + v22
		local flag2 = v22 <= 0
		tbl11[1] = n5

		if n5 <= v23 then
			upv6[n5] = 0
		else
			break
		end
	end

	upv1 = 0
	upv3 = 0
	upv5 = 0
	return tbl, 4375600630, tbl4
end

local function fn5()
	local v17, v18, v19 = upv1(384556496)

	if nil then
		bit32.bxor(v18, 3555212257)
	end

	local v20 = luraph_runtime5(297179275, nil)()
	local tbl = { nil, 255, nil, -1, 1 }

	while true do
		local v21 = tbl[5]
		local v22 = tbl[2]
		local n = tbl[4] + v21
		local flag = v21 <= 0
		tbl[4] = n

		if n <= v22 then
			v17[n] = 0
		else
			break
		end
	end

	local v21 = tbl[1]
	local n = buffer.len(v20) - 189 - 112
	local v22

	if upv2 < n then
		v22 = upv2
	else
		v22 = n
	end

	local v23 = buffer.create(v22)
	local n2 = v22 - v22 % 4
	local n3 = 0
	local n4 = 0
	local n5 = 189
	local tbl2 = { v21, n2 - 1 + 0, nil, 4, -4 }

	while true do
		local v24 = tbl2[4]
		local v25 = tbl2[2]
		local n6 = tbl2[5] + v24
		local flag = v24 <= 0
		tbl2[5] = n6

		if n6 <= v25 then
			local v26 = n6
			local v27 = bit32.band(n3 + 1, 255)
			local v28 = bit32.band(n4 + v19[v27], 255)
			local v29 = v19[v27]
			v19[v27] = v19[v28]
			v19[v28] = v29
			local v30 = bit32.lshift(v19[bit32.band(v19[v27] + v19[v28], 255)], 0)
			local v31 = bit32.bor(0, v30)
			local v32 = bit32.band(v27 + 1, 255)
			local v33 = bit32.band(v28 + v19[v32], 255)
			local v34 = v19[v32]
			v19[v32] = v19[v33]
			v19[v33] = v34
			local v35 = bit32.lshift(v19[bit32.band(v19[v32] + v19[v33], 255)], 8)
			local v36 = bit32.bor(v31, v35)
			local v37 = bit32.band(v32 + 1, 255)
			local v38 = bit32.band(v33 + v19[v37], 255)
			local v39 = v19[v37]
			v19[v37] = v19[v38]
			v19[v38] = v39
			local v40 = bit32.lshift(v19[bit32.band(v19[v37] + v19[v38], 255)], 16)
			local v41 = bit32.bor(v36, v40)
			local v42 = bit32.band(v37 + 1, 255)
			local v43 = bit32.band(v38 + v19[v42], 255)
			local v44 = v19[v42]
			v19[v42] = v19[v43]
			v19[v43] = v44
			local v45 = bit32.lshift(v19[bit32.band(v19[v42] + v19[v43], 255)], 24)
			local v46 = bit32.bor(v41, v45)
			local v47 = bit32.bxor(buffer.readu32(v20, n5 + v26), v46)
			buffer.writeu32(v23, v26, v47)
			n3 = v42
			n4 = v43
		else
			break
		end
	end

	local tbl3 = { n2 - 1, v22 - 1 + 0, nil, 1, tbl2[1] }

	while true do
		local v24 = tbl3[4]
		local v25 = tbl3[2]
		local n6 = tbl3[1] + v24
		local flag = v24 <= 0
		tbl3[1] = n6

		if n6 <= v25 then
			n3 = bit32.band(n3 + 1, 255)
			n4 = bit32.band(n4 + v19[n3], 255)
			local v26 = v19[n3]
			v19[n3] = v19[n4]
			v19[n4] = v26
			local v27 = v19[bit32.band(v19[n3] + v19[n4], 255)]
			local v28 = bit32.bxor(buffer.readu8(v20, n5 + n6), v27)
			buffer.writeu8(v23, n6, v28)
		else
			break
		end
	end

	buffer.copy(v20, n5, v23, 0, v22)
	error("devirt: symbolic value store into proto array (at 178:697)")
end

local result = assert(debug, "The debug library is required on Luau platforms. Please open a support ticket.")
local info = result.info
local traceback = result.traceback
local n = 337519358

local function fn6()
	local function fn7(arg, arg2, arg3, arg4, arg5, arg6)
		local tbl = { arg3, arg4, arg5, arg6 }
		local n2 = 196064110
		local tbl2 = { nil, nil, 0, 4, 1 }
		local v17 = tbl
		local v18 = tbl2[4]
		local flag = tbl2[5] <= 0
		local flag2 = not flag
		local flag3 = nil >= v18
		local flag4 = v18 >= nil

		if flag then
			if flag2 then
				flag3 = flag3 or flag4
			else
				flag4 = flag2
				flag3 = flag3 or flag4
			end
		else
			flag3 = flag

			if flag2 then
				flag3 = flag3 or flag4
			else
				flag3 = flag3 or flag2
			end
		end

		tbl2[3] = nil

		if flag3 then
			bit32.band(nil, 16383)
			error("devirt: symbolic next pc/mode: (r1 Add 1) / 178 (at 178:519)")
		end

		local n3 = 27 + 451245803 % (buffer.len(nil) - 27 - 30)
		local n4 = 27
		local v19 = nil

		while true do
			bit32.band(n2, 255)

			local n5 = n4 + nil
			;(nil)(v19, n3)
			local v20 = buffer.readu32(v19, n5)
			local v21 = bit32.band(bit32.bxor(bit32.bxor(196064110, nil) + bit32.lshift(bit32.band(v20, 255), 3) + 85093081, n3), 2147483647)
			local v22 = v20
			bit32.bxor(bit32.bxor(nil, v20), v21)
			bit32.band(nil, 2147483647)

			local v23 = bit32.bor(nil, 1506905344)
			;(nil)(v19, n3, v23)
			local writei16 = buffer.writei16
			bit32.rshift(v21, 8)
			bit32.bxor(v22, nil)
			bit32.bxor(nil, n3)
			bit32.band(nil, 2147483647)
			local v24 = bit32.bor(nil, 1241189888)
			writei16(v19, n5, v24)
			bit32.band(v21, 63)
			n3 = n4 + nil
			n2 = v21
		end
	end

	local v17 = fn7(486292217, nil, nil, nil, nil, nil)

	if nil then
		bit32.bxor(v17, 3237997031)
	end

	local n2 = 255463475

	while true do
		n2 += nil
	end
end

local function fn7()
	local v17 = upv1

	if nil then
		upv4 = bit32.bxor(upv4, 759648505)
	end

	v17(96056015, 4)
	upv2 = 339587350
	upv3()
end

local tbl = { [false] = true, [true] = false }

local function fn8(arg, arg2)
	if not nil then
		if nil then
			if nil then
				return false
			end

			if nil then
				return true
			end
			return false
		end
	end

	upv1[arg] = true
	local v17 = upv1[arg2]
	upv1[arg] = nil
	return v17
end

local function fn9(arg, arg2)
	if not nil then
		upv2(96056015, 4)
		upv3 = 339587350
		upv4()
	end

	while true do
		local kind = type(arg2)
		local v17 = upv5
		upv5("table", kind)

		if not nil then
			upv2(96056015, 4)
			upv3 = 339587350
			upv4()
		end

		local v18 = getmetatable(arg2)
		upv5(nil, v18)

		if not nil then
			upv2(96056015, 4)
			upv3 = 339587350
			upv4()
			if type(v17) == "boolean" then
				continue
			end
		end

		break
	end

	pcall(setmetatable, arg2, nil)
end

local function fn10(arg, arg2, ...)
	local v17 = table.pack(string.byte(arg2, 1, -1))
	local tbl2 = { 1, nil, select("#", table.unpack(t160_20_1, 1, t160_20_1.n)) + 0, 0, nil }

	while true do
		local v18 = tbl2[1]
		local v19 = tbl2[3]
		local n2 = tbl2[4] + v18
		local flag = v18 <= 0
		tbl2[4] = n2

		if n2 <= v19 then
			local v20 = bit32.bxor(2166136261, v17[n2])

			if not nil then
				local n3 = v20 % 65536
			end
		else
			break
		end
	end

	return 19995778, 2949505107
end

local function fn11(arg, arg2)
	local v17 = table.pack(K_1())

	if v17[1] then
		local v18 = v17[2]

		while true do
			local v19, v20 = upv1(321734894, v18)

			if bit32.bxor(v19, 469163606) == 254597042 then
				bit32.bxor(v19, 2812248869)
			end

			arg2[v20] = nil
			local v21 = table.pack(K_1())
			if v21[1] then
				v18 = v21[2]
				continue
			end
			break
		end
	end

	local v18 = table.pack(K_1())

	if v18[1] then
		repeat
			upv2(96056015, 4)
			upv3 = 339587350
			upv4()
			local v19 = table.pack(K_1())
		until not v19[1]
	end
end

fn9(148924084, v11)
fn9(148924084, v12)
fn9(148924084, v13)
fn9(148924084, v14)
fn9(148924084, v15)
local new = v11.new
local new2 = v12.new
local new3 = v13.new
local color = Color3.new
local v17 = fn9
local v18 = fn11
local rect = Rect.new
local udim2 = UDim2.new
local udim = UDim.new
local new4 = Path2DControlPoint.new

local function fn12(arg, arg2, arg3)
	local state = 1
	local v19, v20, v21, result2, str, v22, v23, v24, n2, n3, n4, n5

	while true do
		if state == 1 then
			v19 = arg
			v20 = arg2
			v21 = arg3
			state = 2
		elseif state == 2 then
			if nil then
				state = 3
			else
				state = 62
			end
		elseif state == 3 then
			local kind = type(v19)
			upv7("function", kind)

			if nil then
				state = 4
			else
				state = 26
			end
		elseif state == 4 then
			local ok
			ok, result2 = pcall(setfenv, v19, upv1)

			if nil then
				state = 6
			else
				state = 5
			end
		elseif state == 5 then
			str = "'setfenv' cannot change environment of given object"
			state = 8
		elseif state == 6 then
			str = "'setfenv' cannot change environment of given object"
			state = 7
		elseif state == 7 then
			upv8(96056015, 4)
			upv9 = 339587350
			upv10()
			state = 8
		elseif state == 8 then
			upv7(str, result2)

			if nil then
				state = 9
			else
				state = 31
			end
		elseif state == 9 then
			local v25
			v25, str, result2, v22, v23, v24 = upv2(v19, "slnaf")
			upv7("[C]", v25)

			if nil then
				state = 10
			else
				state = 42
			end
		elseif state == 10 then
			upv7(-1, str)

			if nil then
				state = 11
			else
				state = 39
			end
		elseif state == 11 then
			upv7(0, v22)

			if nil then
				state = 12
			else
				state = 34
			end
		elseif state == 12 then
			upv7(true, v23)

			if nil then
				state = 13
			else
				state = 32
			end
		elseif state == 13 then
			upv7(v19, v24)

			if nil then
				state = 14
			else
				state = 25
			end
		elseif state == 14 then
			if v21 then
				state = 15
			else
				state = 18
			end
		elseif state == 15 then
			local v25 = upv7
			local v26 = table.pack(bit32.band(n2, 4294967295))
			local v27 = table.pack(bit32.band(v20, 4294967295))
			local v28 = table.pack(bit32.band(v26[1], 65535))
			local v29 = table.pack(bit32.rshift(v26[1], 16))
			local v30 = table.pack(bit32.band(v27[1], 65535))
			n2 = bit32.band(v28[1] * v30[1] + bit32.lshift(bit32.band(v28[1] * bit32.rshift(v27[1], 16) + v29[1] * v30[1], 65535), 16), 4294967295)
			v25(v21, result2)

			if nil then
				state = 16
			else
				state = 28
			end
		elseif state == 16 then
			n3 = 2523226152
			state = 17
		elseif state == 17 then
			n2 = n3
			state = 18
		elseif state == 18 then
			if upv3 then
				state = 57
			else
				state = 19
			end
		elseif state == 19 then
			if nil then
				state = 20
			else
				state = 62
			end
		elseif state == 20 then
			if nil <= 13 then
				state = 43
			else
				state = 21
			end
		elseif state == 21 then
			if nil <= 20 then
				state = 35
			else
				state = 22
			end
		elseif state == 22 then
			if nil <= 24 then
				state = 29
			else
				state = 23
			end
		elseif state == 23 then
			if nil <= 26 then
				state = 27
			else
				state = 24
			end
		elseif state == 24 then
			if nil <= 27 then
				state = 26
			else
				state = 25
			end
		elseif state == 25 then
			upv8(96056015, 4)
			upv9 = 339587350
			upv10()
			state = 14
		elseif state == 26 then
			upv8(96056015, 4)
			upv9 = 339587350
			upv10()
			state = 4
		elseif state == 27 then
			if nil <= 25 then
				state = 28
			else
				state = 2
			end
		elseif state == 28 then
			upv8(96056015, 4)
			upv9 = 339587350
			upv10()
			state = 16
		elseif state == 29 then
			if nil <= 22 then
				state = 33
			else
				state = 30
			end
		elseif state == 30 then
			if nil <= 23 then
				state = 32
			else
				state = 31
			end
		elseif state == 31 then
			upv8(96056015, 4)
			local v25 = table.pack(bit32.band(n4, 4294967295))
			local v26 = table.pack(bit32.band(v20, 4294967295))
			local v27 = table.pack(bit32.band(v25[1], 65535))
			local v28 = table.pack(bit32.rshift(v25[1], 16))
			local v29 = table.pack(bit32.band(v26[1], 65535))
			local v30 = bit32.band(v27[1] * v29[1] + bit32.lshift(bit32.band(v27[1] * bit32.rshift(v26[1], 16) + v28[1] * v29[1], 65535), 16), 4294967295)
			upv9 = 339587350
			upv10()
			n4 = v30 + 1109715740
			state = 9
		elseif state == 32 then
			upv8(96056015, 4)
			local v25 = bit32.band(n2, v20)
			upv9 = 339587350
			upv10()
			n2 = 2523226152
			state = 13
		elseif state == 33 then
			if nil <= 21 then
				state = 34
			else
				state = 61
			end
		elseif state == 34 then
			upv8(96056015, 4)
			upv9 = 339587350
			upv10()
			state = 12
		elseif state == 35 then
			if nil <= 16 then
				state = 40
			else
				state = 36
			end
		elseif state == 36 then
			if nil <= 18 then
				state = 38
			else
				state = 37
			end
		elseif state == 37 then
			if nil <= 19 then
				state = 63
			else
				state = 13
			end
		elseif state == 38 then
			if nil <= 17 then
				state = 18
			else
				state = 39
			end
		elseif state == 39 then
			upv8(96056015, 4)
			upv9 = 339587350
			upv10()
			state = 11
		elseif state == 40 then
			if nil <= 14 then
				state = 10
			else
				state = 41
			end
		elseif state == 41 then
			if nil <= 15 then
				state = 42
			else
				state = 8
			end
		elseif state == 42 then
			upv8(96056015, 4)
			upv9 = 339587350
			upv10()
			state = 10
		elseif state == 43 then
			if nil <= 6 then
				state = 50
			else
				state = 44
			end
		elseif state == 44 then
			if nil <= 9 then
				state = 48
			else
				state = 45
			end
		elseif state == 45 then
			if nil <= 11 then
				state = 47
			else
				state = 46
			end
		elseif state == 46 then
			if nil <= 12 then
				state = 7
			else
				state = 11
			end
		elseif state == 47 then
			if nil <= 10 then
				state = 60
			else
				state = 58
			end
		elseif state == 48 then
			if nil <= 7 then
				state = 4
			else
				state = 49
			end
		elseif state == 49 then
			if nil <= 8 then
				state = 15
			else
				state = 9
			end
		elseif state == 50 then
			if nil <= 2 then
				state = 55
			else
				state = 51
			end
		elseif state == 51 then
			if nil <= 4 then
				state = 53
			else
				state = 52
			end
		elseif state == 52 then
			if nil <= 5 then
				state = 12
			else
				state = 59
			end
		elseif state == 53 then
			if nil <= 3 then
				state = 54
			else
				state = 3
			end
		elseif state == 54 then
			n3 = 3732732168
			state = 17
		elseif state == 55 then
			if nil <= 0 then
				state = 14
			else
				state = 56
			end
		elseif state == 56 then
			if nil <= 1 then
				state = 57
			else
				state = 62
			end
		elseif state == 57 then
			local v25 = upv4(v19)
			upv7(true, v25)

			if nil then
				state = 59
			else
				state = 58
			end
		elseif state == 58 then
			upv8(96056015, 4)
			upv9 = 339587350
			upv10()
			state = 59
		elseif state == 59 then
			state = 60
		elseif state == 60 then
			local v25 = upv5(v19)
			upv7(false, v25)

			if nil then
				state = 62
			else
				state = 61
			end
		elseif state == 61 then
			upv8(96056015, 4)
			upv9 = 339587350
			upv10()
			state = 62
		elseif state == 62 then
			n5 = 78072598
			state = 63
		elseif state == 63 then
			return n5
		end
	end
end

fn12(getmetatable, 397389165, "getmetatable")
fn12(setmetatable, 397389165, "setmetatable")
local v19 = tonumber
local v20 = bit32.bor(nil - 2759323533, 1570347463)
fn12(v19, 397389165, "tonumber")
fn12(tostring, 397389165, "tostring")
fn12(rawset, 397389165, "rawset")
fn12(rawget, 397389165, "rawget")
fn12(select, 397389165, "select")
fn12(xpcall, 397389165, "xpcall")
fn12(assert, 397389165, "assert")
fn12(error, 397389165, "error")
fn12(pcall, 397389165, "pcall")
fn12(type, 397389165, "type")
fn12(next, 397389165, "next")
fn12(getfenv, 397389165, "getfenv")
fn12(setfenv, 397389165, "setfenv")
fn12(typeof, 397389165, "typeof")
fn12(string.gmatch, 397389165, "gmatch")
fn12(string.format, 397389165, "format")
fn12(string.match, 397389165, "match")
fn12(string.find, 397389165, "find")
fn12(string.char, 397389165, "char")
fn12(string.byte, 397389165, "byte")
fn12(string.gsub, 397389165, "gsub")
fn12(string.sub, 397389165, "sub")
fn12(string.rep, 397389165, "rep")
fn12(string.unpack, 397389165, "unpack")
fn12(string.pack, 397389165, "pack")
fn12(table.concat, 397389165, "concat")
fn12(table.insert, 397389165, "insert")
fn12(table.pack, 397389165, "pack")
fn12(table.clear, 397389165, "clear")
fn12(table.create, 397389165, "create")
fn12(table.move, 397389165, "move")
fn12(bit32.bor, 397389165, "bor")
fn12(bit32.bnot, 397389165, "bnot")
fn12(bit32.bxor, 397389165, "bxor")
fn12(bit32.band, 397389165, "band")
fn12(bit32.lshift, 397389165, "lshift")
fn12(bit32.rshift, 397389165, "rshift")
fn12(bit32.rrotate, 397389165, "rrotate")
fn12(bit32.lrotate, 397389165, "lrotate")
fn12(bit32.countlz, 397389165, "countlz")
fn12(bit32.countrz, 397389165, "countrz")
fn12(buffer.len, 397389165, "len")
fn12(buffer.fill, 397389165, "fill")
fn12(buffer.copy, 397389165, "copy")
fn12(buffer.create, 397389165, "create")
fn12(buffer.tostring, 397389165, "tostring")
fn12(buffer.fromstring, 397389165, "fromstring")
fn12(buffer.readstring, 397389165, "readstring")
fn12(buffer.writestring, 397389165, "writestring")
fn12(buffer.readi8, 397389165, "readi8")
fn12(buffer.readu8, 397389165, "readu8")
fn12(buffer.readi16, 397389165, "readi16")
fn12(buffer.readu16, 397389165, "readu16")
fn12(buffer.readi32, 397389165, "readi32")
fn12(buffer.readu32, 397389165, "readu32")
fn12(buffer.readf32, 397389165, "readf32")
fn12(buffer.readf64, 397389165, "readf64")
fn12(buffer.writei8, 397389165, "writei8")
fn12(buffer.writeu8, 397389165, "writeu8")
fn12(buffer.writei16, 397389165, "writei16")
fn12(buffer.writeu16, 397389165, "writeu16")
fn12(buffer.writei32, 397389165, "writei32")
fn12(buffer.writeu32, 397389165, "writeu32")
fn12(buffer.writef32, 397389165, "writef32")
fn12(buffer.writef64, 397389165, "writef64")
fn12(buffer.readbits, 397389165, "readbits")
fn12(buffer.writebits, 397389165, "writebits")
fn12(coroutine.isyieldable, 397389165, "isyieldable")
fn12(coroutine.running, 397389165, "running")
local n2 = 538977281
fn12(coroutine.create, 397389165, "create")
fn12(coroutine.status, 397389165, "status")
fn12(coroutine.yield, 397389165, "yield")
local v21 = n2
fn12(coroutine.close, 397389165, "close")
fn12(coroutine.resume, 397389165, "resume")
fn12(coroutine.wrap, 397389165, "wrap")
fn12(cancel, 397389165, "cancel")
fn12(spawn, 397389165, "spawn")
fn12(defer, 397389165, "defer")
fn12(delay, 397389165, "delay")
fn12(wait, 397389165, "wait")
fn12(unpack, 397389165, "unpack")
local n3 = fn12(info, 397389165, "info")
fn12(traceback, 397389165, "traceback")
fn12(v16, 397389165)
local n4 = 192397693
local n5 = 150211586
new3(0.43298278032708193, 0.87809390414509725, 0.90248315621259989)
new("Folder")
local ScreenGui = new("ScreenGui")
local Frame = new("Frame")
local v22 = bit32.band(2164982684, n2)
local Path2D = new("Path2D")
Frame.Parent = ScreenGui
Path2D.Parent = Frame
vector.create(0.061213154158309524, 0.89776098905723845, 0.52343398460131274)

coroutine.wrap(function()
	assert(0.68688924044550792)
	getfenv(0)
	select("#", 0.067263951858857363, 0.37250221305683473, 0.040498287559528778)
	tonumber(0.81669071194828724)
	tostring(0.77884366545163297)
	rawequal(scratch, scratch)
	local tbl2 = {}
	next(tbl2)
	pairs(tbl2)(tbl2)
	ipairs(tbl2)(tbl2, 1)
	rawlen(tbl2)
	rawget(tbl2, 0.65957477942069698)
	rawset(tbl2, 0.003728648288782388, 0.92270959839332456)
	getmetatable(tbl2)
	setmetatable(tbl2, tbl2)
	setmetatable(tbl2, nil)
	upv1(9855, "slnaf")
	local v23 = buffer.create(159)
	buffer.len(v23)
	buffer.fromstring("")
	buffer.tostring(v23)
	buffer.readi8(v23, 16)
	buffer.readu8(v23, 5)
	buffer.readi16(v23, 18)
	buffer.readu16(v23, 5)
	buffer.readi32(v23, 22)
	buffer.readu32(v23, 1)
	buffer.readf32(v23, 22)
	buffer.readf64(v23, 17)
	buffer.writei8(v23, 29, -51)
	buffer.writeu8(v23, 19, 117)
	buffer.writei16(v23, 19, -24261)
	buffer.writeu16(v23, 25, 29549)
	buffer.writei32(v23, 25, -2145968312)
	buffer.writeu32(v23, 10, 1193089092)
	buffer.writef32(v23, 4, 7915)
	buffer.writef64(v23, 8, 61571)
	buffer.readstring(v23, 29, 20)
	buffer.writestring(v23, 20, "Luraph", 5)
	buffer.readbits(v23, 135, 18)
	buffer.writebits(v23, 21, 16, 1020394332)
	buffer.copy(v23, 32, v23, 0, 16)
	buffer.fill(v23, 0, 139, 27)
	local v24 = upv2.new()
	v24:NextInteger(58, 315)
	v24:NextNumber(52, 800)
	v24:NextUnitVector()
	v24:NextNumber()
	v24:Shuffle({})
	v24:Clone()
	local n6 = Vector3.new(0.93455344, 0.3394577, 0.43190187) + Vector3.new(0.36615327, 0.21704745, 0.45336372)
	local vector_ = Vector3.new(0.93455344, 0.3394577, 0.43190187)
	local vector_2 = Vector3.new(0.36615327, 0.21704745, 0.45336372)
	local vector_3 = Vector3.new(1, 0, 0)
	local vector_4 = Vector3.new(0, 1, 0)
	local v25 = upv3.new()
	local v26 = upv3.new(vector_)
	upv3.Angles(0.1414331501596191, 0.55699654872034787, 0.16582928257219076)
	local xyz = Enum.RotationOrder.XYZ
	upv3.new(vector_, n6)
	upv3.new(vector_.X, vector_.Y, vector_.Z)
	upv3.new(vector_.X, vector_.Y, vector_.Z, 0, 0, 0, 1)
	upv3.new(vector_.X, vector_.Y, vector_.Z, 1, 0, 0, 0, 1, 0, 0, 0, 1)
	upv3.lookAt(vector_, n6, vector_4)
	upv3.lookAlong(vector_, vector_2, vector_4)
	upv3.fromEulerAnglesXYZ(0.1414331501596191, 0.55699654872034787, 0.16582928257219076)
	upv3.fromEulerAnglesYXZ(0.1414331501596191, 0.55699654872034787, 0.16582928257219076)
	upv3.fromOrientation(0.1414331501596191, 0.55699654872034787, 0.16582928257219076)
	upv3.fromAxisAngle(vector_2.Unit, 0.1414331501596191)
	upv3.fromRotationBetweenVectors(vector_3, vector_4)
	upv3.fromMatrix(vector_, vector_3, vector_4, Vector3.new(0, 0, 1))
	upv3.fromEulerAngles(0.1414331501596191, 0.55699654872034787, 0.16582928257219076, xyz)
	v25:Inverse()
	v25:Orthonormalize()
	v25:Lerp(v26, 0.26199750759141771)
	v25:ToWorldSpace(v26)
	v25:ToObjectSpace(v26)
	v25:ToEulerAnglesXYZ()
	v25:ToEulerAnglesYXZ()
	v25:PointToWorldSpace(vector_)
	v25:PointToObjectSpace(vector_)
	v25:VectorToWorldSpace(vector_2)
	v25:VectorToObjectSpace(vector_2)
	v25:ToEulerAngles(xyz)
	v25:GetComponents()
	v25:ToOrientation()
	v25:ToAxisAngle()
	v25:FuzzyEq(v26)
	v25:AngleBetween(v26)
	upv4.FromAxis(Enum.Axis.X)
	local vector_5 = Vector3.new(0.81845194, 0.5405329, 0.42051384)
	local vector_6 = Vector3.new(0.18723801, 0.91280097, 0.95595384)
	upv4.FromNormalId(Enum.NormalId.Top)
	vector_5:Abs()
	vector_5:Ceil()
	vector_5:Floor()
	vector_5:Sign()
	vector_5:Dot(vector_6)
	vector_5:Cross(vector_6)
	vector_5:Angle(vector_6)
	vector_5:FuzzyEq(vector_6)
	vector_5:Lerp(vector_6, 0.86517705824430491)
	vector_5:Max(vector_6)

	vector_5:Min(vector_6)
	;(Vector2.new(0.66875886917114258, 0.87355762720108032)):Abs()
	;(Vector2.new(0.66875886917114258, 0.87355762720108032)):Ceil()
	;(Vector2.new(0.66875886917114258, 0.87355762720108032)):Floor()
	local vector2 = Vector2.new(0.66875886917114258, 0.87355762720108032)
	local vector22 = Vector2.new(0.90024775266647339, 0.70699566602706909)
	vector2:Sign()
	vector2:Dot(vector22)
	vector2:Cross(vector22)
	vector2:Angle(vector22)
	vector2:FuzzyEq(vector22)
	vector2:Lerp(vector22, 0.17684801323694899)
	vector2:Max(vector22)
	vector2:Min(vector22)
	local v27 = upv5(-0.49932213599994957, -40)
	local v28 = upv5(0.53331175633793748, 10)
	upv6(0.84845850573373438, 34, -0.60667893532487605, 92):Lerp(upv6(0.30962980530807638, 101, -0.51509620060357286, 58), 0.9367463212429934)
	local outerBox = Enum.HumanoidCollisionType:FromValue(0).EnumType.OuterBox
	local enumType = outerBox.EnumType
	enumType:GetEnumItems()
	enumType:FromName(outerBox.Name)
	enumType:FromValue(outerBox.Value)
	local v29 = upv6(0.10569032555086985, 10, 0.016108896009277562, 52)
	local v30 = upv6(0.079999397064162869, 15, 0.012976383507463177, 8)
	local v31 = upv6(0.50087593872031611, 138, 0.85693881433553987, 169)
	local v32 = upv7(v29, v30, v30)
	local v33 = upv7(v29:Lerp(v31, 0.74378735110213168))
	local tbl3 = {}
	local v34 = upv7(v31)
	tbl3[1] = v32
	tbl3[2] = v34
	upv8.Size = upv6(0, 342, 0, 439)
	upv9:GetControlPoints()
	upv9:SetControlPoints(tbl3)
	upv9:GetControlPoint(1)
	upv9:GetLength()
	upv9:GetBoundingRect()
	upv9:GetMaxControlPoints()
	upv9:GetPositionOnCurve(0.75857306461668828)
	upv9:GetPositionOnCurveArcLength(0.5221064697311929)
	upv9:GetTangentOnCurve(0.28236655411154843)
	upv9:GetTangentOnCurveArcLength(0.56132303684719)
	upv9:UpdateControlPoint(2, tbl3[2])
	upv9:InsertControlPoint(3, v33)
	upv9:RemoveControlPoint(3)
	local v35 = utf8.char(47, 980, 921939)
	utf8.codepoint(v35, 1, #v35)
	utf8.len(v35)
	utf8.offset(v35, 2)
	utf8.offset(v35, -1)
	local v36, v37, v38 = utf8.codes(v35)
	v36(v37, v38)
	v36(v37, utf8.offset(v35, 2))
	local v39 = utf8.char(107, 879)
	utf8.nfcnormalize(v39)
	utf8.nfdnormalize(v35)
	utf8.graphemes(v39, 1, #v39)()
	upv10 = (649811 * upv10 + 103901539) % 268435456
	upv11 = (1 * upv11 + 31099020) % 268435456
end)

local function fn13()
	local v23 = nil
	upv1 += 1

	if nil then
		setmetatable({}, { __index = upv2 })
		local v24 = luraph_runtime6(nil, 732076563, 2785731427)
		upv3(v24)
		upv8(96056015, 4)
		upv9 = 339587350
		upv10()
		return
	end

	if nil then
		upv6()
	end

	upv4 = (1 * upv4 + 133657860) % 268435456
	upv5 = (209987 * upv5 + 168342547) % 268435456
end

setmetatable({}, { __index = fn13, __newindex = fn13 })
local ok, result2 = pcall(fn13)

if tbl[not ok] then
	fn2(215, v22 - 4276775415)
else
	fn3(96056015, 4)
	n = 339587350
	fn6()
end

if tbl[not result2] then
	fn3(96056015, 4)
	n = 339587350
	fn6()
else
	fn2(171, v21 + 3774181896)
end

luraph_runtime1(nil, 1450028100, 3269440723, 3731616581)
luraph_runtime2(918436175, 2737024519, 789444717, nil)
luraph_runtime3(nil)

local function fn14()
	upv1 = (1 * upv1 + 189556788) % 268435456
	upv2 = (214193 * upv2 + 252678501) % 268435456
end

local function fn15()
	upv1 = upv1 - upv1 % 2 + 1
	upv2 = (551265 * upv2 + 152161235) % 268435456
	upv2 = (423661 * upv2 + 171693035) % 268435456
end

local n6 = 0

local function fn16()
	upv1 += 1

	if upv1 ~= 2499 then
		if upv1 == 2498 then
			upv5()
		end

		upv3 = (61167 * upv3 + 112479269) % 268435456
		upv4 = (1 * upv4 + 14429774) % 268435456
		upv6()
		return
	end

	upv2()
	upv3 = (978969 * upv3 + 228205143) % 268435456
	upv4 = (1 * upv4 + 139035506) % 268435456
end

coroutine.resume(coroutine.create(function(arg)
	if arg ~= 19998 then
		if arg ~= 19997 then
			if arg == 10469 then
				upv4(arg)
			end
		else
			upv4(arg)
		end

		upv5(arg + 1)

		if arg == 19997 then
			if not upv6(upv1, upv7) then
				upv3 = upv3 - upv3 % 2 + 1
				upv2 = (419069 * upv2 + 202290425) % 268435456
				upv2 = (83061 * upv2 + 28393089) % 268435456
				return
			end

			upv8()

			if not upv9(upv1) then
				upv3 = upv3 - upv3 % 2 + 1
				upv2 = (489607 * upv2 + 113352581) % 268435456
				upv2 = (184903 * upv2 + 18867299) % 268435456
				return
			end

			if upv6(upv10, upv11) then
				upv3 = upv3 - upv3 % 2 + 1
				upv2 = (24259 * upv2 + 28577467) % 268435456
				return
			end

			upv12()

			if upv13 then
				upv3 = upv3 - upv3 % 2 + 1
				upv2 = (1044943 * upv2 + 67923717) % 268435456
				upv2 = (631579 * upv2 + 82473223) % 268435456
				return
			end

			upv2 = (569227 * upv2 + 217662791) % 268435456
			upv3 = (1 * upv3 + 17124288) % 268435456
		end

		upv2 = (621599 * upv2 + 245032975) % 268435456
		upv3 = (1 * upv3 + 140540400) % 268435456
		return
	end

	upv1()
	upv2 = (183621 * upv2 + 64837723) % 268435456
	upv3 = (1 * upv3 + 50976324) % 268435456
end), 1)

ScreenGui:Destroy()
fn3(n4, 4)
fn3(n5, 4)
local tbl2 = n
local n7 = 1611391605

local function fn17()
	local yield = coroutine.yield

	if nil then
		upv6 = bit32.bxor(upv6, 1083115513)
	end

	yield(upv1)
	coroutine.yield(upv2)
	upv3(96056015, 4)
	upv4 = 339587350
	upv5()
end

local v23 = coroutine.wrap(fn17)

if fn8(v23(), 1966488855) then
	fn2(159, 18191881)
else
	fn3(96056015, 4)
	fn6()
end

if fn8(v23(), n7) then
	fn2(137, v22 + 18191881)
else
	fn3(96056015, 4)
	fn6()
end

local thread = coroutine.create(wait)
coroutine.resume(thread, 0)
local v24 = coroutine.status(thread)
fn8("suspended", v24)

if not nil then
	fn3(96056015, 4)
	fn6()
end

pcall(coroutine.close, thread)

local function fn18()
	upv1 = coroutine.running()
	upv2(0)
	upv3 = true
	upv4(96056015, 4)
	bit32.bxor(upv7, 442843218)

	if nil then
		upv7 = bit32.bxor(upv7, 2738134607)
	end

	upv5 = 339587350
	upv6()
end

spawn(fn18)
local flag = not pcall(coroutine.close, nil)

if not nil then
	fn3(96056015, 4)
	fn6()
	n2 = 538977281
end

local close = coroutine.close

local function fn19()
	local n8, n9

	while true do
		(nil)()
		;(nil)(96056015, 4)
		bit32.bxor(nil, 351123233)
		n8 = nil == 317955568 and 1
		n9 = 339587350

		if n8 then
			if n8 <= 1 then
				if n8 <= 0 then
					continue
				else
					bit32.bxor(nil, 4202532803)
					upv4 = nil
					n8 = 2
					break
				end
			end
		else
			n8 = 2
			break
		end

		break
	end

	while n8 <= 2 do
		upv2 = n9
		;(nil)()
		n8 = 3
	end
end

local v25 = spawn(fn19)
close(v25)
local close2 = coroutine.close
local v26 = defer(fn7)
close2(v26)
local close3 = coroutine.close
local v27 = delay(102, fn7)
close3(v27)

local function fn20(arg)
	return (upv1(arg + 1, "f"))
end

local function fn21(arg, ...)
	if upv7[not arg] then
		local ok2, result3 = xpcall(arg, function(...)
			local v28 = upv2
			local v29 = upv5

			if not v29(upv1(1), upv2) then
				upv6(96056015, 4)
				upv7 = 339587350
				upv8()
			end

			if not v29(upv1(2), upv3) then
				upv6(96056015, 4)
				upv7 = 339587350
				upv8()
			end

			local v30 = xpcall

			if not upv5(upv1(3), v30) then
				upv6(96056015, 4)
				upv7 = 339587350
				upv8()
			end

			if upv5(upv1(4), upv4) then
				return ...
			end
			upv6(96056015, 4)
			upv7 = 339587350
			upv8()
			return ...
		end, ...)

		if upv7[not ok2] then
			upv4(96056015, 4)
			upv5 = 339587350
			upv6()
		end

		if upv3(result3, "error in error handling") then
			upv4(96056015, 4)
			upv5 = 339587350
			upv6()
		end

		if upv7[not string.find(result3, "%:[^%u%U]*(%d%d*)[^%w%W]?[\n\r%:]")] then
			local v28 = upv4
			upv4(96056015, 4)
			local flag2 = not v28

			if not flag2 then
				upv5 = 339587350
				flag2 = upv6
			end

			flag2()
		end

		if upv7[not string.match(result3, "[:][^%d%D]*(%d+)[\r:\n]")] then
			upv4(96056015, 4)
			upv5 = 339587350
			upv6()
		end

		return
	end
end

fn21(getfenv, -7331)
fn21(setfenv, -11761)
fn21(getmetatable)
fn21(setmetatable)
fn21(tonumber)
fn21(tostring)
fn21(rawset)
fn21(rawget)
fn21(assert)
fn21(type)
fn21(next)
fn21(typeof)
fn21(string.gmatch)
fn21(string.format)
fn21(string.match)
fn21(string.find)
fn21(string.byte)
fn21(string.gsub)
fn21(string.sub)
fn21(string.rep)
fn21(string.char, nil)
fn21(string.unpack)
fn21(string.pack)
fn21(table.concat)
fn21(table.insert)
fn21(table.clear)
fn21(table.create, nil)
fn21(table.move)
fn21(bit32.bor, nil)
fn21(bit32.bxor, nil)
fn21(bit32.band, nil)
fn21(bit32.bnot)
fn21(bit32.lshift)
local rshift = bit32.rshift
local v28 = bit32.lshift(n6, 23)
fn21(rshift)
fn21(bit32.rrotate)
fn21(bit32.lrotate)
fn21(bit32.countlz)
fn21(bit32.countrz)
fn21(buffer.len)
fn21(buffer.fill)
fn21(buffer.copy)
fn21(buffer.create, nil)
fn21(buffer.tostring)
fn21(buffer.fromstring)
fn21(buffer.readstring)
fn21(buffer.writestring)
fn21(buffer.readi8)
fn21(buffer.readu8)
fn21(buffer.readi16)
fn21(buffer.readu16)
fn21(buffer.readi32)
fn21(buffer.readu32)
fn21(buffer.readf32)
fn21(buffer.readf64)
fn21(buffer.writei8)
fn21(buffer.writeu8)
fn21(buffer.writei16)
fn21(buffer.writeu16)
fn21(buffer.writei32)
fn21(buffer.writeu32)
fn21(buffer.writef32)
fn21(buffer.writef64)
local n8 = v28
fn21(buffer.readbits)
fn21(buffer.writebits)
fn21(coroutine.create)
fn21(coroutine.status)
fn21(coroutine.close)
fn21(coroutine.resume)
fn21(coroutine.wrap)
fn21(cancel)
fn21(spawn)
fn21(defer)
fn21(delay)
fn21(wait, {})
fn21(unpack)
fn21(info)
fn21(v16)
fn12(new, 397389165, "new")
local n9 = bit32.bor(v28, n8)
fn21(new, nil)
fn12(new2, 397389165, "new")
fn12(new3, 397389165, "new")
fn12(color, 397389165, "new")
fn12(rect, 397389165, "new")
local fromAxis = v12.FromAxis
fn12(fromAxis, 397389165, "FromAxis")
fn21(fromAxis, nil)
local v29 = fromAxis(Enum.Axis.Y)
local v30 = v12.FromNormalId(Enum.NormalId.Right)
local kind = type(v29)
local kind2 = type(v30)
fn2(kind == "vector" and 53 or 171, 18191881)
fn2(kind2 == "vector" and 174 or 97, 18191881)
local x = v30.X
fn3(v29.Y * 573042748, 4)
fn3(x * 1 * 3105284476, 4)

if fn8("vector", kind) then
	fn2(55, 18191881)
else
	fn3(96056015, 4)
	fn6()
end

if fn8("vector", kind2) then
	fn2(81, 18191881)
else
	fn3(96056015, 4)
	fn6()
end

fn2(v29.X == 0 and 228 or 211, 18191881)
fn2(v29.Y == 1 and 232 or 245, n8 + 18191881)
local n10 = v29.Z == 0 and 133 or 26
local v31, v32, exitTo2, n11

while true do
	fn2(n10, n9 - 4276775415)
	fn2(v30.X == 1 and 242 or 230, 18191881)
	local n12
	local flag2 = v30.Y == 0
	n12 = n8 // n2
	fn2(flag2 and 5 or 226, n12 + 18191881)
	fn2(v30.Z == 0 and 242 or 134, 18191881)
	fn12(udim2, 397389165, "new")
	fn12(udim, 397389165, "new")
	v18(utf8, { [2901997759] = 1159475667, [3333382008] = 1185093797, [866198155] = 27234587 }, 206232396)
	local tbl3
	tbl3 = { utf8.nfcnormalize("뢱뢢읏큩ẕ픫띻"):byte(1, -1) }
	local tbl4
	tbl4 = { utf8.nfdnormalize("쟶갬뵂뽥훢홆캈첨딷"):byte(1, -1) }
	local n13
	n13 = n9 + 2600342525
	fn2(tbl4[1], 18191881)
	local v33
	v33 = tbl4[42]
	fn2(v33, n12 - 4276775415)
	fn2(tbl3[8], 18191881)
	local v34
	v34 = tbl3[9]
	fn2(v34, 18191881)
	local v35
	v35 = tbl4[31]
	fn2(v35, n12 - 4276775415)
	fn2(tbl4[8], 18191881)
	local v36
	v36 = tbl4[54]
	fn2(v36, 18191881)
	local v37
	v37 = tbl4[34]
	fn2(v37, 18191881)
	local v38
	v38 = tbl4[41]
	fn2(v38, n13 + 1712816652)
	fn2(tbl4[19], 18191881)
	local v39
	v39 = tbl4[33]
	fn2(v39, n12 - 4276775415)
	fn2(tbl4[39], n13 - 2582150644)
	fn2(tbl4[78], 18191881)
	local v40
	v40 = tbl4[81]
	fn2(v40, 18191881)
	local v41
	v41 = tbl4[2]
	fn2(v41, 18191881)
	fn2(tbl3[7], 18191881)
	local v42, v43

	do
		local v44 = tbl3[12]
		fn2(v44, n12 + 18191881)
		v42 = tbl3[10]
		fn2(v42, n13 - 2582150644)
		fn2(tbl3[4], 18191881)
		local v45 = tbl4[72]
		v43 = v44
		fn2(v45, 18191881)
	end

	local n14, v44

	do
		local v45 = tbl3[11]
		fn2(v45, 18191881)
		n14 = n12 - v33
		fn2(tbl4[5], 18191881)
		v44 = tbl4[18]
		fn2(v44, n14 + 18192056)
		local v46 = tbl4[75]
		local v47 = v45
		fn2(v46, n13 - 2582150644)
	end

	local v45, v46, v47

	do
		local v48 = tbl4[77]
		fn2(v48, 18191881)
		local v49 = tbl4[51]
		fn2(v49, 18191881)
		v45 = tbl3[2]
		fn2(v45, 18191881)
		v46 = bit32.bor(n13, v34)
		v47 = v48
		local v50 = v49
	end

	local v48
	v48 = tbl4[46]
	fn2(v48, 18191881)
	fn2(tbl4[4], n14 - 4276775240)
	fn2(tbl4[60], v46 - 2582150646)
	fn2(tbl4[69], 18191881)
	local v49
	v49 = tbl4[23]
	fn2(v49, n14 + 18192056)
	local v50
	v50 = tbl3[21]
	fn2(v50, 18191881)
	fn2(tbl4[14], 18191881)
	local v51
	v51 = tbl4[30]
	fn2(v51, 18191881)
	fn2(tbl3[17], 18191881)
	fn2(tbl4[25], 18191881)
	local v52
	v52 = tbl4[20]
	fn2(v52, 18191881)
	v31 = tbl4[17]
	fn2(v31, 18191881)
	fn2(tbl4[28], 18191881)
	v32 = tbl4[59]
	fn2(v32, 18191881)
	fn2(tbl3[5], 18191881)
	fn2(tbl4[66], 18191881)
	fn2(tbl3[6], 18191881)
	fn2(tbl4[43], 18191881)
	fn2(tbl4[55], 18191881)
	fn2(tbl4[16], 18191881)
	fn2(tbl4[7], 18191881)
	fn2(tbl4[57], 18191881)
	fn2(tbl4[52], 18191881)
	fn2(tbl4[27], 18191881)
	fn2(tbl3[13], 18191881)
	fn2(tbl3[20], 18191881)
	fn2(tbl3[14], 18191881)
	fn2(tbl3[18], 18191881)
	local v53 = table.pack(bit32.band(v46, 4294967295))
	local v54 = table.pack(bit32.band(v35, 4294967295))
	local v55 = table.pack(bit32.band(v53[1], 65535))
	local v56 = table.pack(bit32.rshift(v53[1], 16))
	local v57 = table.pack(bit32.band(v54[1], 65535))
	local v58
	v58 = bit32.band(v55[1] * v57[1] + bit32.lshift(bit32.band(v55[1] * bit32.rshift(v54[1], 16) + v56[1] * v57[1], 65535), 16), 4294967295)
	fn2(tbl3[15], 18191881)
	fn2(tbl4[35], 18191881)
	fn2(tbl4[56], 18191881)
	fn2(tbl4[26], 18191881)
	fn2(tbl4[9], 18191881)
	fn2(tbl4[44], 18191881)
	fn2(tbl4[71], 18191881)
	fn2(tbl4[47], 18191881)
	fn2(tbl4[74], 18191881)
	local v59
	v59 = v36
	fn2(tbl4[58], 18191881)
	fn2(tbl3[19], 18191881)
	fn2(tbl4[45], 18191881)
	fn2(tbl4[11], 18191881)
	fn2(tbl4[61], 18191881)
	fn2(tbl4[24], 18191881)
	fn2(tbl4[70], 18191881)
	fn2(tbl4[15], 18191881)
	fn2(tbl4[76], 18191881)
	fn2(tbl4[62], 18191881)
	fn2(tbl4[32], 18191881)
	fn2(tbl4[13], 18191881)
	fn2(tbl4[3], 18191881)
	fn2(tbl4[49], 18191881)
	fn2(tbl4[37], 18191881)
	fn2(tbl4[29], 18191881)
	fn2(tbl4[53], 18191881)
	fn2(tbl4[21], 18191881)
	fn2(tbl4[79], 18191881)
	fn2(tbl3[1], 18191881)
	fn2(tbl4[65], 18191881)
	local v60 = tbl4[48]
	bit32.bor(v59, v37)
	fn2(v60, 18191881)
	fn2(tbl4[64], 18191881)
	fn2(tbl4[73], 18191881)
	fn2(tbl4[22], 18191881)
	fn2(tbl4[36], 18191881)
	fn2(tbl3[3], 18191881)
	fn2(tbl4[10], 18191881)
	fn2(tbl3[16], 18191881)
	fn2(tbl4[68], 18191881)
	fn2(tbl4[40], 18191881)
	fn2(tbl4[67], 18191881)
	fn2(tbl4[80], 18191881)
	local v61
	v61 = bit32.band(v58, v38)
	fn2(tbl4[50], 18191881)
	fn2(tbl4[38], 18191881)
	fn2(tbl4[63], 18191881)
	fn2(tbl4[12], 18191881)
	fn2(tbl4[6], 18191881)
	fn12(new4, 397389165, "new")
	fn21(new4, nil)
	local ScreenGui2
	ScreenGui2 = new("ScreenGui")
	local Path2D2
	local Frame2 = new("Frame")
	Frame2.Position = udim2(0, 0, 0, 0)
	Frame2.Size = udim2(0, 258, 0, 210)
	Frame2.Parent = ScreenGui2
	Path2D2 = new("Path2D")
	Path2D2.Parent = Frame2

	do
		local setControlPoints = Path2D2.SetControlPoints
		local tbl5 = {}
		local v62 = new4(udim2(0, 3, 0, -6), udim2(0, 4, 0, -6), udim2(0, -8, -0.125, 4))
		local v63 = new4(udim2(0.25, -3, 0.5, 8), udim2(0, 7, 0, 5), udim2(0, -8, 0, -3))
		local v64 = udim2(0, 5, 0.5, -10)
		local v65 = udim2(-0.0625, -7, 0, 6)
		tbl5[1] = v62
		tbl5[2] = v63

		do
			local values = table.pack(new4(v64, v65, udim2(0, 0, 0, 0)))
			table.move(values, 1, values.n, 3, tbl5)
		end

		setControlPoints(Path2D2, tbl5)
	end

	do
		local length = Path2D2:GetLength()
		local unpack_ = string.unpack
		local pack = string.pack
		bit32.band(length - length % 1, 536870911)
		fn3(unpack_("<I4", pack(">f", length)), 4)
	end

	do
		local positionOnCurve = Path2D2:GetPositionOnCurve(0.57142859697341919)
		local unpack_ = string.unpack
		local pack = string.pack
		local scale = positionOnCurve.X.Scale
		bit32.band(scale - scale % 1, 536870911)
		fn3(unpack_("<I4", pack(">f", scale)), 4)
		local unpack_2 = string.unpack
		local pack2 = string.pack
		local scale2 = positionOnCurve.Y.Scale
		bit32.band(scale2 - scale2 % 1, 536870911)
		fn3(unpack_2(">I4", pack2(">f", scale2)), 4)
	end

	do
		local positionOnCurve = Path2D2:GetPositionOnCurve(0.625)
		local unpack_ = string.unpack
		local pack = string.pack
		local scale = positionOnCurve.X.Scale
		bit32.band(scale - scale % 1, 536870911)
		fn3(unpack_("<I4", pack(">f", scale)), 4)
		local unpack_2 = string.unpack
		local pack2 = string.pack
		local scale2 = positionOnCurve.Y.Scale
		bit32.band(scale2 - scale2 % 1, 536870911)
		fn3(unpack_2("<I4", pack2("<f", scale2)), 4)
	end

	do
		local positionOnCurve = Path2D2:GetPositionOnCurve(0.25)
		local unpack_ = string.unpack
		local pack = string.pack
		local scale = positionOnCurve.X.Scale
		bit32.band(scale - scale % 1, 536870911)
		fn3(unpack_(">I4", pack("<f", scale)), 4)
		local unpack_2 = string.unpack
		local pack2 = string.pack
		local scale2 = positionOnCurve.Y.Scale
		bit32.band(scale2 - scale2 % 1, 536870911)
		fn3(unpack_2("<I4", pack2("<f", scale2)), 4)
	end

	do
		local positionOnCurve = Path2D2:GetPositionOnCurve(0.1666666716337204)
		local unpack_ = string.unpack
		local pack = string.pack
		local scale = positionOnCurve.X.Scale
		bit32.band(scale - scale % 1, 536870911)
		fn3(unpack_("<I4", pack("<f", scale)), 4)
		local unpack_2 = string.unpack
		local pack2 = string.pack
		local scale2 = positionOnCurve.Y.Scale
		bit32.band(scale2 - scale2 % 1, 536870911)
		fn3(unpack_2("<I4", pack2(">f", scale2)), 4)
	end

	do
		local tangentOnCurve = Path2D2:GetTangentOnCurve(0.18181818723678589)
		local unpack_ = string.unpack
		local pack = string.pack
		local x2 = tangentOnCurve.X
		bit32.band(x2 - x2 % 1, 536870911)
		fn3(unpack_("<I4", pack("<f", x2)), 4)
		local unpack_2 = string.unpack
		local pack2 = string.pack
		local y = tangentOnCurve.Y
		bit32.band(y - y % 1, 536870911)
		fn3(unpack_2(">I4", pack2("<f", y)), 4)
	end

	do
		local tangentOnCurve = Path2D2:GetTangentOnCurve(0.3333333432674408)
		fn3(string.unpack(">I4", string.pack("<f", tangentOnCurve.X)), 4)
		local unpack_ = string.unpack
		local pack = string.pack
		local y = tangentOnCurve.Y
		bit32.band(y - y % 1, 536870911)
		fn3(unpack_("<I4", pack(">f", y)), 4)
	end

	do
		local positionOnCurveArcLength = Path2D2:GetPositionOnCurveArcLength(0.28571429848670959)
		local unpack_ = string.unpack
		local pack = string.pack
		local scale = positionOnCurveArcLength.X.Scale
		bit32.band(scale - scale % 1, 536870911)
		fn3(unpack_(">I4", pack("<f", scale)), 4)
		local unpack_2 = string.unpack
		local pack2 = string.pack
		local scale2 = positionOnCurveArcLength.Y.Scale
		bit32.band(scale2 - scale2 % 1, 536870911)
		fn3(unpack_2("<I4", pack2("<f", scale2)), 4)
	end

	do
		local positionOnCurveArcLength = Path2D2:GetPositionOnCurveArcLength(0.55555558204650879)
		local unpack_ = string.unpack
		local pack = string.pack
		local scale = positionOnCurveArcLength.X.Scale
		bit32.band(scale - scale % 1, 536870911)
		fn3(unpack_("<I4", pack(">f", scale)), 4)
		local unpack_2 = string.unpack
		local pack2 = string.pack
		local scale2 = positionOnCurveArcLength.Y.Scale
		bit32.band(scale2 - scale2 % 1, 536870911)
		fn3(unpack_2("<I4", pack2(">f", scale2)), 4)
	end

	do
		local positionOnCurveArcLength = Path2D2:GetPositionOnCurveArcLength(0.5)
		local unpack_ = string.unpack
		local pack = string.pack
		local scale = positionOnCurveArcLength.X.Scale
		bit32.band(scale - scale % 1, 536870911)
		fn3(unpack_(">I4", pack("<f", scale)), 4)
		local unpack_2 = string.unpack
		local pack2 = string.pack
		local scale2 = positionOnCurveArcLength.Y.Scale
		bit32.band(scale2 - scale2 % 1, 536870911)
		fn3(unpack_2("<I4", pack2(">f", scale2)), 4)
	end

	do
		local tangentOnCurveArcLength = Path2D2:GetTangentOnCurveArcLength(0.5625)
		local unpack_ = string.unpack
		local pack = string.pack
		local x2 = tangentOnCurveArcLength.X
		bit32.band(x2 - x2 % 1, 536870911)
		fn3(unpack_("<I4", pack("<f", x2)), 4)
		local unpack_2 = string.unpack
		local pack2 = string.pack
		local y = tangentOnCurveArcLength.Y
		bit32.band(y - y % 1, 536870911)
		fn3(unpack_2(">I4", pack2("<f", y)), 4)
	end

	do
		local tangentOnCurveArcLength = Path2D2:GetTangentOnCurveArcLength(0.4375)
		local unpack_ = string.unpack
		local pack = string.pack
		local x2 = tangentOnCurveArcLength.X
		bit32.band(x2 - x2 % 1, 536870911)
		fn3(unpack_(">I4", pack("<f", x2)), 4)
		local unpack_2 = string.unpack
		local pack2 = string.pack
		local y = tangentOnCurveArcLength.Y
		bit32.band(y - y % 1, 536870911)
		local v62 = table.pack(pack2(">f", y))
		local v63 = bit32.band(v61 // v39 // v40, v43)
		fn3(unpack_2(">I4", table.unpack(v62, 1, v62.n)), 4)
	end

	ScreenGui2:Destroy()
	v18(math, { [142437454] = 35239998, [147054816] = 323702456, [2674048508] = 2030386870 }, 206232396)

	v18(result, {
		[292350334] = 1524781111,
		[632299938] = 499442671,
		[3135410641] = 1093683638,
		[3144691397] = 483643124,
		[1314743805] = 160605469,
	}, 206232396)

	local n15 = v41 // v42
	v18(fn, { [1358304171] = 1063205201, [3787031486] = 690518607 }, 206232396)
	local v62
	v62 = game
	local fn22, Folder, n16, v63, v64, lockCenter

	do
		local v65 = workspace

		fn22 = function(arg, arg2, arg3)
			local v66 = nil
			local v67 = nil
			local v68 = nil
			local v69 = nil
			local kind3 = type(arg2)
			upv3("userdata", kind3)

			if not nil then
				upv4(96056015, 4)
				upv5 = 339587350
				upv6()
			end

			local kind4 = typeof(arg2)
			upv3("Instance", kind4)

			if not nil then
				upv4(96056015, 4)
				upv5 = 339587350
				upv6()
			end

			local parent = arg2.Parent
			local parent2 = arg2.Parent

			if upv7[not parent] then
				upv3(parent, parent2)

				if not nil then
					upv4(96056015, 4)
					upv5 = 339587350
					upv6()
				end
			end

			local name = arg2.Name
			local name2 = arg2.Name
			local n17 = nil - arg
			local kind5 = type(name)
			upv3("string", kind5)

			if not nil then
				upv4(96056015, 4)
				upv5 = 339587350
				upv6()
			end

			upv3(name, name2)

			if not nil then
				upv4(96056015, 4)
				upv5 = 339587350
				upv6()
			end

			local v70 = upv3

			if not upv3(#name, #name2) then
				local v71 = upv4

				if v70 then
					v71(96056015, 4)
					upv5 = 339587350
					upv6()
				else
					if nil then
						upv4(96056015, 4)
						upv5 = 339587350
						upv6()
					end

					if not nil then
						upv4(96056015, 4)
						upv5 = 339587350
						upv6()
					end

					local disconnect = arg3.Disconnect
					upv1(disconnect, 397389165, "Disconnect")
					upv2(disconnect, nil)
					disconnect(arg3)

					if not nil then
						local v72 = upv1((nil).Wait, 397389165, "Wait")
						local v73 = table.pack(bit32.band(nil, 4294967295))
						local v74 = table.pack(bit32.band(v66, 4294967295))
						local v75 = table.pack(bit32.band(v73[1], 65535))
						local v76 = table.pack(bit32.rshift(v73[1], 16))
						local v77 = table.pack(bit32.band(v74[1], 65535))
						bit32.band(v75[1] * v77[1] + bit32.lshift(bit32.band(v75[1] * bit32.rshift(v74[1], 16) + v76[1] * v77[1], 65535), 16), 4294967295)
						bit32.bxor(v72, 352707423)

						local function fn23()
							local v78 = upv1
							bit32.bxor(upv3, 17160662)

							if nil then
								upv3 = bit32.bxor(upv3, 459676393)
							end

							return (v78(upv2))
						end

						if v67 + 447949202 ~= 209904687 then
							error("devirt: symbolic value store into proto array (at 178:205)")
						end

						error("devirt: symbolic value store into proto array (at 178:208)")
					end

					while true do
						upv4(96056015, 4)
						upv5 = 339587350
					end
				end
			end

			local v71 = upv3
			upv3(tostring(arg2), name)
			local v72

			if nil then
				v72 = v71
			else
				v72 = v71
				upv4(96056015, 4)
				upv5 = 339587350
				upv6()
			end

			upv3(arg3, arg2.ClassName)
			local n18 = arg + n17

			if not nil then
				upv4(96056015, 4)
				upv5 = 339587350
				upv6()
			end

			upv3(arg2.AncestryChanged, arg2.AncestryChanged)

			if nil then
				upv4(96056015, 4)
				upv5 = 339587350
				upv6()
			end

			if not nil then
				upv4(96056015, 4)
				upv5 = 339587350
				upv6()
			end

			error("devirt: buffer.readu8 failed: offset 405674089..405674090 out of range 144907 (at 178:98)")
		end

		fn22(438361808, v62, "DataModel")
		fn22(438361808, v65, "Workspace")
		local n17

		if fn8(v62, v65.Parent) then
			fn2(35, 18191881)
			n17 = tbl2
		else
			fn3(96056015, 4)
			n17 = 339587350
			fn6()
		end

		local Folder2 = new("Folder")
		fn22(438361808, Folder2, "Folder")
		local ok2, result3 = pcall(Folder2.IsAncestorOf, UDim2.new(-1.6358191967010498, -406, -1.0159623622894287, 438), 2065053611)
		local flag3 = not ok2

		if not tbl[flag3] then
			local v66, v67 = fn10(321734894, result3)
			fn3(v67, 4)
		end

		local v66 = n17
		local n18

		if tbl[flag3] then
			fn3(96056015, 4)
			n18 = 339587350
			fn6()
		else
			fn2(234, 18191881)
			n18 = v66
		end

		local children, v67, v68 = Folder2:GetChildren()
		local v69 = table.pack(K_1())

		if v69[1] then
			repeat
				fn3(96056015, 4)
				n18 = 339587350
				fn6()
				local v70 = table.pack(K_1())
			until not v70[1]
		end

		Folder2:Destroy()
		local v70 = n18
		local v71 = Folder2
		Folder = new("Folder", v71)
		fn22(438361808, Folder, "Folder")
		local v72

		if fn8(v71, Folder.Parent) then
			v72 = v70
			fn2(50, 18191881)
		else
			v72 = v70
			fn3(96056015, 4)
			fn6()
		end

		if fn8(Folder.Parent, Folder.Parent) then
			fn2(38, 18191881)
		else
			fn3(96056015, 4)
			fn6()
		end

		local waitForChild = v71.WaitForChild
		fn12(waitForChild, 397389165, "WaitForChild")
		fn21(waitForChild, nil)
		n16 = 183
		local name = tostring(1364005574)
		Folder.Name = name
		local v73 = waitForChild(v71, name)

		if fn8(Folder, v73) then
			fn2(146, 18191881)
		else
			fn3(96056015, 4)
			fn6()
		end

		v71:Destroy()
		Folder:Destroy()

		if tbl[not Folder.Parent] then
			fn3(96056015, 4)
			fn6()
		else
			fn2(218, 18191881)
		end

		if tbl[not pcall(function()
			upv1.Parent = upv2
		end)] then
			fn3(96056015, 4)
			fn6()
		else
			fn2(73, 18191881)
		end

		local v74 = v72
		local HttpService = v62:GetService("HttpService")
		fn22(438361808, HttpService, "HttpService")
		local v75 = v74
		local v76

		if fn8(v62, HttpService.Parent) then
			fn2(157, 18191881)
			v76 = v75
		else
			v76 = v75
			fn3(96056015, 4)
			fn6()
		end

		v63 = v44

		if nil then
			fn12(HttpService.GetAsync, 397389165, "GetAsync")
			fn12(HttpService.PostAsync, 397389165, "PostAsync")
			fn12(HttpService.RequestAsync, 397389165, "RequestAsync")
		end

		local RunService = v62:GetService("RunService")
		fn22(438361808, RunService, "RunService")

		if fn8(v62, RunService.Parent) then
			fn2(107, 18191881)
		else
			fn3(96056015, 4)
			fn6()
		end

		fn12(RunService.IsStudio, 397389165, "IsStudio")
		fn12(RunService.IsClient, 397389165, "IsClient")
		fn12(RunService.IsServer, 397389165, "IsServer")
		fn21(RunService.IsStudio)
		fn21(RunService.IsClient)
		fn21(RunService.IsServer)
		RunService:IsServer()

		if nil then
			local StarterPlayer = v62:GetService("StarterPlayer")
			fn22(438361808, StarterPlayer, "StarterPlayer")
			fn8(v62, StarterPlayer.Parent)
			local v77

			if nil then
				v77 = StarterPlayer
			else
				v77 = StarterPlayer
				fn3(96056015, 4)
				fn6()
			end

			local children2, v78, v79 = v77:GetChildren()
			local n19 = 0
			local v80 = table.pack(K_1())

			if v80[1] then
				repeat
					n19 += 1
					local v81 = table.pack(K_1())
				until not v81[1]
			end

			if nil then
				fn3(96056015, 4)
				fn6()
			end
		end

		local n19

		if tbl[not pcall(v62.GetChildren)] then
			fn3(96056015, 4)
			n19 = 339587350
			fn6()
		else
			fn2(249, 18191881)
			n19 = v76
		end

		local v77 = Enum
		local v78 = n19
		local v79

		if fn8(type(v77), "userdata") then
			fn2(144, 18191881)
			v79 = v78
		else
			v79 = v78
			fn3(96056015, 4)
			fn6()
		end

		if fn8(typeof(v77), "Enums") then
			fn2(188, 18191881)
		else
			fn3(96056015, 4)
			fn6()
		end

		local v80 = getmetatable(v77)

		if fn8("The metatable is locked", v80) then
			fn2(162, 18191881)
		else
			fn3(96056015, 4)
			fn6()
		end

		v64 = bit32.bor(v63, v47)
		lockCenter = v77.MouseBehavior.LockCurrentPosition.EnumType.LockCenter
	end

	if fn8(type(lockCenter), "userdata") then
		fn2(46, 18191881)
	else
		fn3(96056015, 4)
		fn6()
	end

	if fn8(typeof(lockCenter), "EnumItem") then
		fn2(77, 18191881)
	else
		fn3(96056015, 4)
		fn6()
	end

	local v65 = getmetatable(lockCenter)

	if fn8("The metatable is locked", v65) then
		fn2(240, 18191881)
	else
		fn3(96056015, 4)
		fn6()
	end

	fn12(lockCenter.IsA, 397389165, "IsA")
	fn21(lockCenter.IsA)
	local v66

	do
		local name = lockCenter.Name
		local value = lockCenter.Value

		if fn8(type(name), "string") then
			fn2(25, 18191881)
		else
			local v67 = bit32.band(n16, v45)
			fn3(96056015, 4)
			fn6()
			n16 = v67 - 4294967275
		end

		if fn8(type(value), "number") then
			fn2(25, 18191881)
		else
			fn3(96056015, 4)
			fn6()
		end

		local enumType = lockCenter.EnumType

		if fn8(lockCenter, enumType[name]) then
			fn2(206, 18191881)
		else
			fn3(96056015, 4)
			fn6()
		end

		if fn8(type(enumType), "userdata") then
			fn2(223, 18191881)
		else
			fn3(96056015, 4)
			fn6()
		end

		if fn8(typeof(enumType), "Enum") then
			fn2(251, 18191881)
		else
			fn3(96056015, 4)
			fn6()
		end

		local v67 = getmetatable(enumType)

		if fn8("The metatable is locked", v67) then
			fn2(94, 18191881)
		else
			fn3(96056015, 4)
			fn6()
		end

		local fromName = enumType.FromName
		v66 = bit32.band(v64, v48)
		fn12(fromName, 397389165, "FromName")
		fn12(enumType.FromValue, 397389165, "FromValue")
		fn21(enumType.FromName)
		fn21(enumType.FromValue)
		local v68 = enumType:FromName(name)

		if fn8(lockCenter, v68) then
			fn2(46, 18191881)
		else
			fn3(96056015, 4)
			fn6()
		end

		local v69 = enumType:FromValue(value)

		if fn8(lockCenter, v69) then
			fn2(34, 18191881)
		else
			fn3(96056015, 4)
			fn6()
		end
	end

	local v67

	do
		local new5 = v15.new
		fn12(new5, 397389165, "new")
		fn21(new5, {})
		local v68 = new5(1470032781)

		if fn8(type(v68), "userdata") then
			fn2(161, 18191881)
		else
			fn3(96056015, 4)
			fn6()
		end

		if fn8(typeof(v68), "Random") then
			fn2(233, 18191881)
		else
			fn3(96056015, 4)
			fn6()
		end

		fn12(v68.NextUnitVector, 397389165, "NextUnitVector")
		fn12(v68.NextInteger, 397389165, "NextInteger")
		fn12(v68.NextNumber, 397389165, "NextNumber")
		fn12(v68.Shuffle, 397389165, "Shuffle")
		fn12(v68.Clone, 397389165, "Clone")
		v67 = new5(332846741)
	end

	fn3(v67:NextInteger(123, 996), 4)
	v30 = v67:NextInteger(5, 338)
	fn3(v30, 4)

	do
		local unpack_ = string.unpack
		local pack = string.pack
		n2 = 538977466
		local v68 = v67:NextNumber()
		bit32.band(v68 - v68 % 1, 536870911)
		fn3(unpack_(">I4", pack(">f", v68)), 4)
	end

	local clone
	clone = v67:Clone()

	do
		local unpack_ = string.unpack
		local pack = string.pack
		local v68 = clone:NextNumber()
		bit32.band(v68 - v68 % 1, 536870911)
		fn3(unpack_("<I4", pack(">f", v68)), 4)
	end

	do
		local unpack_ = string.unpack
		local pack = string.pack
		local v68 = clone:NextNumber()
		bit32.band(v68 - v68 % 1, 536870911)
		fn3(unpack_(">I4", pack(">f", v68)), 4)
	end

	local clone2
	clone2 = v67:Clone()

	do
		local unpack_ = string.unpack
		local pack = string.pack
		local v68 = clone:NextNumber()
		bit32.band(v68 - v68 % 1, 536870911)
		fn3(unpack_(">I4", pack(">f", v68)), 4)
	end

	fn3(clone2:NextInteger(238, 891), 4)
	local clone3
	clone3 = v67:Clone()
	fn3(clone3:NextInteger(404, 1044), 4)
	n8 = v66 // v49
	clone3:Clone()

	do
		local unpack_ = string.unpack
		local pack = string.pack
		local v68 = v67:NextNumber()
		bit32.band(v68 - v68 % 1, 536870911)
		fn3(unpack_("<I4", pack(">f", v68)), 4)
	end

	fn3(clone2:NextInteger(998, 1453), 4)

	do
		local unpack_ = string.unpack
		local pack = string.pack
		local v68 = clone3:NextNumber()
		bit32.band(v68 - v68 % 1, 536870911)
		fn3(unpack_("<I4", pack("<f", v68)), 4)
	end

	local n17
	local v68 = clone:NextInteger(441, 526)
	n17 = bit32.band(22, v50)
	fn3(v68, 4)
	fn3(v67:NextInteger(3, 386), 4)

	do
		local unpack_ = string.unpack
		local pack = string.pack
		local v69 = clone3:NextNumber()
		bit32.band(v69 - v69 % 1, 536870911)
		fn3(unpack_("<I4", pack("<f", v69)), 4)
	end

	local v69

	do
		local n18 = 276

		local tbl5 = {
			[2619984380] = 276,
			[2645067530] = 276,
			[94693686] = 276,
			[3432770794] = 276,
			[2760364569] = 276,
			[1329269806] = 138,
			[791386267] = 69,
			[3136265349] = 69,
			[1674005545] = 69,
			[662861002] = n18,
			[2549100088] = n18,
			[3429878659] = n18,
			[777216372] = n18,
			[1814338330] = n18,
			[374733718] = 69,
			[3266910230] = n18,
			[869993001] = 69,
			[1700162999] = n18,
			[2126314892] = n18,
			[26637526] = 138,
			[3371519040] = 69,
			[2665336154] = 69,
			[3982782158] = 69,
			[2914040392] = n18,
			[3626251726] = 69,
			[983771856] = n18,
			[1992822588] = n18,
			[2451368650] = n18,
			[3911210258] = 69,
			[3542363851] = 69,
			[3726918512] = 69,
			[741398998] = n18,
		}

		local env = getfenv()
		local tbl6 = {}
		tbl2 = {}
		local n19 = 0
		local tbl7 = { 3, 0, 1, nil, v }

		while true do
			local v70 = tbl7[3]
			local v71 = tbl7[1]
			local n20 = tbl7[2] + v70
			local flag3 = v70 <= 0
			tbl7[2] = n20

			if n20 <= v71 then
				new = n20
				type(env)

				if not nil then
					if not nil then
						tbl6[env] = true
						local n21 = 0

						for k in env, nil, nil do
							n21 += 1
							local kind3 = type(k)

							if fn8("string", kind3) then
								if #k < 20 then
									local v72, v73 = fn10(321734894, k)

									if not tbl2[v73] then
										n19 += tbl5[v73] or 0
										tbl2[v73] = true
										if n21 > 50 then
											break
										end
										continue
									end
								end
							end

							if n21 > 50 then
								break
							end
						end

						local v72 = n19
						local v73 = getmetatable(env)
						local flag4 = type(v73) == "table"
						local v74, value

						if flag4 then
							v74 = v72
							value = rawget(v73, "__index")
						else
							v74 = v72
							value = flag4
						end

						if value then
							local v75 = v74
							env = value
							n19 = v75
						else
							n19 = v74
							env = nil
						end

						continue
					end
				end

				break
			else
				break
			end
		end

		v69 = tbl7[5]
		fn2(n19 < n18 and 28 or 29, 18191881)
	end

	if nil then
		fn3(96056015, 4)
		local v70 = table.pack(bit32.band(n3, 4294967295))
		local v71 = table.pack(bit32.band(v70[1], 65535))
		local v72 = bit32.band(18819 * v71[1] + bit32.lshift(bit32.band(18819 * bit32.rshift(v70[1], 16) + 60723 * v71[1], 65535), 16), 4294967295)
		local v73 = table.pack(bit32.band(bit32.bnot(n3), 4294967295))
		local v74 = table.pack(bit32.band(v73[1], 65535))
		n3 = 4518538690 + v72 + bit32.band(18819 * v74[1] + bit32.lshift(bit32.band(18819 * bit32.rshift(v73[1], 16) + 60723 * v74[1], 65535), 16), 4294967295)
		fn6()
		n2 = bit32.bxor(n3, 133)
		n17 = n17 * v51 + 4294964866
	end

	do
		local ok2, result3 = pcall(assert, false)
		local flag3 = ok2 or not result3

		if not flag3 then
			flag3 = type(result3) ~= "string"
			n8 = 1
		end

		if flag3 then
			fn3(96056015, 4)
			fn6()
		end
	end

	do
		local ok2, result3 = pcall(function(O,...)(...)[...]=nil;end)
		local ok3, result4 = pcall(function(O,...)return(...)[...];end)
		local ok4
		ok4, result = pcall(function(O,...)return(...)();end)

		if ok2 or ok3 or ok4 then
			fn3(96056015, 4)
			fn6()
		end

		local function fn23(arg, arg2, arg3)
			local state = 1
			local v70, v71, v72, n18, gsub, str, flag3, flag4, v73, fn24, n19, v74, v75, v76, n20, flag5, flag6, flag7, flag8, v77, v78, n21, v79

			while true do
				if state == 1 then
					v70 = arg
					v71 = arg2
					v72 = arg3
					state = 2
				elseif state == 2 then
					n18, gsub, str = string.find(v71, "[%:](%d%d*)[%:\r\n][^%a%A]-")
					flag3 = not n18

					if n18 then
						state = 4
					else
						state = 3
					end
				elseif state == 3 then
					flag4 = flag3
					state = 5
				elseif state == 4 then
					flag4 = not gsub
					state = 5
				elseif state == 5 then
					if flag4 then
						state = 6
					else
						state = 7
					end
				elseif state == 6 then
					upv1(96056015, 4)
					upv3 = 339587350
					upv4()
					state = 7
				elseif state == 7 then
					upv1(n18, 2)
					upv1(gsub, 2)
					v73 = string.match(v71, "%:[^%x%X]*([%d]+)[\r:\n][^%l%L]-")
					fn24 = upv1

					if str then
						state = 9
					else
						state = 8
					end
				elseif state == 8 then
					str = v73
					state = 52
				elseif state == 9 then
					n19 = v73
					state = 10
				elseif state == 10 then
					fn24(str + 0, 2)
					str = upv1

					if n19 then
						state = 11
					else
						state = 36
					end
				elseif state == 11 then
					str(n19 + 0, 2)
					local v80 = string.gmatch(v71, "[%:][^%u%U]-([0-9]+)[^%p%P]?[\n%:\r]")
					str = v80()
					upv5(v80(), nil)

					if nil then
						state = 12
					else
						state = 45
					end
				elseif state == 12 then
					v74 = upv1

					if str then
						state = 14
					else
						state = 13
					end
				elseif state == 13 then
					str = v74
					state = 43
				elseif state == 14 then
					fn24 = v74
					state = 15
				elseif state == 15 then
					fn24(str + 0, 2)
					v75 += v70
					str = string.sub(v71, n18 + 1, gsub - 1)
					fn24 = string.char(string.byte(v71, n18 + 1, gsub - 1))
					n19 = string.byte(v71, n18 + 1, n18 + 1)
					state = 16
				elseif state == 16 then
					upv1(str + 0, 2)
					upv1(fn24 + 0, 2)
					upv2(n19, 18191881)
					local tbl5 = { n18 + 1 - 1, v76, gsub - 1 + 0, nil, 1 }
					n18 = 0
					v76 = tbl5
					state = 17
				elseif state == 17 then
					local v80 = v76[5]
					local v81 = v76[3]
					n20 = v76[1] + v80
					flag5 = v80 <= 0
					flag6 = not flag5
					flag7 = n20 >= v81
					flag8 = n20 <= v81

					if flag5 then
						state = 19
					else
						state = 18
					end
				elseif state == 18 then
					flag7 = flag5

					if flag6 then
						state = 21
					else
						state = 20
					end
				elseif state == 19 then
					if flag6 then
						state = 21
					else
						state = 20
					end
				elseif state == 20 then
					flag8 = flag6

					if flag7 then
						state = 23
					else
						state = 22
					end
				elseif state == 21 then
					if flag7 then
						state = 23
					else
						state = 22
					end
				elseif state == 22 then
					flag7 = flag8
					state = 23
				elseif state == 23 then
					v76[1] = n20

					if flag7 then
						state = 75
					else
						state = 24
					end
				elseif state == 24 then
					v76 = v76[2]
					state = 25
				else
					local n22

					if state == 25 then
						v77 = upv1
						upv1(n18, 2)
						v78 = nil
						n21 = 0
						gsub = string.gsub

						fn24 = function(arg4)
							upv1 = arg4

							if nil then
								upv3 = bit32.bxor(upv3, 140369415)
							end

							upv2 += 1
						end

						n22 = 323399456
						state = 26
					elseif state == 26 then
						str = "[:][^%l%L]*([%d]+)[\r\n%:][^%a%A]*"
						n18 = v77
						state = 27
					elseif state == 27 then
						v75 //= v70
						local v80
						v80, v79 = gsub(v71, str, fn24, 1)
						upv5(n21, 1)

						if nil then
							state = 65
						else
							state = 28
						end
					elseif state == 28 then
						gsub = v79
						state = 29
					elseif state == 29 then
						upv1(96056015, 4)
						upv3 = 339587350
						upv4()

						if n18 then
							state = 66
						else
							state = 30
						end
					elseif state == 30 then
						if nil then
							state = 31
						else
							state = 25
						end
					elseif state == 31 then
						if nil <= 13 then
							state = 48
						else
							state = 32
						end
					elseif state == 32 then
						if nil <= 20 then
							state = 40
						else
							state = 33
						end
					elseif state == 33 then
						if nil <= 23 then
							state = 38
						else
							state = 34
						end
					elseif state == 34 then
						if nil <= 25 then
							state = 37
						else
							state = 35
						end
					elseif state == 35 then
						if nil <= 26 then
							state = 67
						else
							state = 36
						end
					elseif state == 36 then
						n19 = 0
						state = 11
					elseif state == 37 then
						if nil <= 24 then
							state = 74
						else
							state = 17
						end
					elseif state == 38 then
						if nil <= 21 then
							state = 72
						else
							state = 39
						end
					elseif state == 39 then
						if nil <= 22 then
							state = 68
						else
							state = 6
						end
					elseif state == 40 then
						if nil <= 16 then
							state = 46
						else
							state = 41
						end
					elseif state == 41 then
						if nil <= 18 then
							state = 44
						else
							state = 42
						end
					elseif state == 42 then
						if nil <= 19 then
							state = 16
						else
							state = 43
						end
					elseif state == 43 then
						fn24 = str
						str = 0
						state = 15
					elseif state == 44 then
						if nil <= 17 then
							state = 45
						else
							state = 4
						end
					elseif state == 45 then
						upv1(96056015, 4)
						upv3 = 339587350
						upv4()
						state = 12
					elseif state == 46 then
						if nil <= 14 then
							state = 71
						else
							state = 47
						end
					elseif state == 47 then
						if nil <= 15 then
							state = 15
						else
							state = 69
						end
					elseif state == 48 then
						if nil <= 6 then
							state = 56
						else
							state = 49
						end
					elseif state == 49 then
						if nil <= 9 then
							state = 54
						else
							state = 50
						end
					elseif state == 50 then
						if nil <= 11 then
							state = 53
						else
							state = 51
						end
					elseif state == 51 then
						if nil <= 12 then
							state = 52
						else
							state = 66
						end
					elseif state == 52 then
						n19 = str
						str = 0
						state = 10
					elseif state == 53 then
						if nil <= 10 then
							state = 24
						else
							state = 29
						end
					elseif state == 54 then
						if nil <= 7 then
							state = 10
						else
							state = 55
						end
					elseif state == 55 then
						if nil <= 8 then
							state = 2
						else
							state = 11
						end
					elseif state == 56 then
						if nil <= 2 then
							state = 61
						else
							state = 57
						end
					elseif state == 57 then
						if nil <= 4 then
							state = 59
						else
							state = 58
						end
					elseif state == 58 then
						if nil <= 5 then
							state = 6
						else
							state = 73
						end
					elseif state == 59 then
						if nil <= 3 then
							state = 60
						else
							state = 76
						end
					elseif state == 60 then
						upv1(n18, 2)
						upv1(gsub, 2)
						v73 = string.match(v71, "%:[^%x%X]*([%d]+)[\r:\n][^%l%L]-")
						fn24 = upv1
						state = 9
					elseif state == 61 then
						if nil <= 0 then
							state = 64
						else
							state = 62
						end
					elseif state == 62 then
						if nil <= 1 then
							state = 63
						else
							state = 27
						end
					elseif state == 63 then
						v74 = upv1
						state = 14
					elseif state == 64 then
						v77 = upv1
						upv1(n18, 2)
						v78 = nil
						gsub = string.gsub

						fn24 = function(arg4)
							upv1 = arg4

							if nil then
								upv3 = bit32.bxor(upv3, 140369415)
							end

							upv2 += 1
						end

						n22 = 3444585955
						state = 26
					elseif state == 65 then
						gsub = v79
						state = 66
					elseif state == 66 then
						upv5(gsub, 1)

						if nil then
							state = 68
						else
							state = 67
						end
					elseif state == 67 then
						upv1(96056015, 4)
						upv3 = 339587350
						upv4()
						state = 68
					elseif state == 68 then
						n18 = upv1

						if v78 then
							state = 70
						else
							state = 69
						end
					elseif state == 69 then
						gsub = 0
						state = 71
					elseif state == 70 then
						gsub = v78
						state = 71
					elseif state == 71 then
						n18(gsub + 0, 2)
						upv5(string.sub(v71, 2, 2), v72)

						if nil then
							state = 73
						else
							state = 72
						end
					elseif state == 72 then
						upv1(96056015, 4)
						upv3 = 339587350
						upv4()
						state = 73
					elseif state == 73 then
						upv2(string.byte(v71, 2, 2), 18191881)
						state = 74
					elseif state == 74 then
						return
					elseif state == 75 then
						gsub = n20
						state = 76
					elseif state == 76 then
						n18 = n18 * 10 + string.byte(v71, gsub, gsub) - 48
						state = 17
					end
				end
			end
		end

		fn23(293783831, "LocalScript:199: attempt to index nil with thread", "o")
		fn23(293783831, "Script:26: attempt to call a nil value", "c")

		local function fn24(arg)
			local v70 = string.match(arg, "%:[^%p%P]-([%d]+)[^%s%S]*[\n%:\r]")
			local v71 = string.gmatch(arg, "%:[^%x%X]?(%d%d*)[\r\n:][^%d%D]*")()
			local v72, v73 = string.find(arg, ":[^%p%P]-([0-9][0-9]*)[^%p%P]?[\n\r:]")
			local flag3 = not v72
			local flag4

			if v72 then
				flag4 = not v73
			else
				flag4 = flag3
			end

			if flag4 then
				local v74

				repeat
					upv4(96056015, 4)
					upv5 = 339587350
					v74 = upv6
				until upv7 == 350857908

				v74()
			end

			local str = string.sub(arg, v72 + 1, v73 - 1)
			local char = string.char
			local v74 = table.pack(string.byte(arg, v72 + 1, v73 - 1))
			local v75 = bit32.bor(nil, upv7)
			local v76 = char(table.unpack(v74, 1, v74.n))
			local v77 = nil
			local n18 = 0
			local v78 = str
			local fn25

			repeat
				fn25 = function(arg2)
					upv6(upv1(1, "f"), upv2)
					local gsub, v79

					if nil then
						gsub = string.gsub
						upv6(upv1(2, "f"), gsub)

						if nil then
							while true do
								v79 = upv1(3, "f")

								if nil then
									upv10 = bit32.bxor(upv10, 3568671297)
								end

								upv6(v79, upv3)

								if not nil then
									upv7(96056015, 4)
									upv8 = 339587350
									upv9()
								end

								upv4 = arg2
								upv5 += 1

								if upv10 + 52097788 ~= 519120458 then
									upv7(96056015, 4)
									upv8 = 339587350
									upv9()
									continue
								end

								break
							end
						else
							upv7(96056015, 4)
							upv8 = 339587350
							upv9()

							while true do
								v79 = upv1(3, "f")

								if nil then
									upv10 = bit32.bxor(upv10, 3568671297)
								end

								upv6(v79, upv3)

								if not nil then
									upv7(96056015, 4)
									upv8 = 339587350
									upv9()
								end

								upv4 = arg2
								upv5 += 1

								if upv10 + 52097788 ~= 519120458 then
									upv7(96056015, 4)
									upv8 = 339587350
									upv9()
									continue
								end

								break
							end
						end
					else
						local v80 = upv7

						if upv10 ~= 467022670 then
							upv4 = arg2
							upv5 += 1

							if upv10 + 52097788 ~= 519120458 then
								upv7(96056015, 4)
								upv8 = 339587350
								upv9()

								while true do
									v79 = upv1(3, "f")

									if nil then
										upv10 = bit32.bxor(upv10, 3568671297)
										upv6(v79, upv3)

										if not nil then
											upv7(96056015, 4)
											upv8 = 339587350
											upv9()
										end
									else
										upv6(v79, upv3)

										if not nil then
											upv7(96056015, 4)
											upv8 = 339587350
											upv9()
										end
									end

									upv4 = arg2
									upv5 += 1

									if upv10 + 52097788 ~= 519120458 then
										upv7(96056015, 4)
										upv8 = 339587350
										upv9()
										continue
									end

									break
								end
							end
						else
							v80(96056015, 4)
							upv8 = 339587350
							upv9()
							gsub = string.gsub
							upv6(upv1(2, "f"), gsub)

							if nil then
								while true do
									v79 = upv1(3, "f")

									if nil then
										upv10 = bit32.bxor(upv10, 3568671297)
										upv6(v79, upv3)

										if not nil then
											upv7(96056015, 4)
											upv8 = 339587350
											upv9()
										end
									else
										upv6(v79, upv3)

										if not nil then
											upv7(96056015, 4)
											upv8 = 339587350
											upv9()
										end
									end

									upv4 = arg2
									upv5 += 1

									if upv10 + 52097788 ~= 519120458 then
										upv7(96056015, 4)
										upv8 = 339587350
										upv9()
										continue
									end

									break
								end
							else
								upv7(96056015, 4)
								upv8 = 339587350
								upv9()

								while true do
									v79 = upv1(3, "f")

									if nil then
										upv10 = bit32.bxor(upv10, 3568671297)
										upv6(v79, upv3)

										if not nil then
											upv7(96056015, 4)
											upv8 = 339587350
											upv9()
										end
									else
										upv6(v79, upv3)

										if not nil then
											upv7(96056015, 4)
											upv8 = 339587350
											upv9()
										end
									end

									upv4 = arg2
									upv5 += 1

									if upv10 + 52097788 ~= 519120458 then
										upv7(96056015, 4)
										upv8 = 339587350
										upv9()
										continue
									end

									break
								end
							end
						end
					end
				end
			until upv7 == 350857908

			local gsub = string.gsub
			local v79 = bit32.bxor(v75, 4179761538)
			bit32.bxor(386781552, v79)
			local v80, v81 = gsub(arg, ":[^%x%X]*(%d+)[^%w%W]-[:\n\r]", fn25, 1)
			upv3(n18, 1)

			if not nil then
				upv4(96056015, 4)
				upv5 = 339587350
				upv6()
			end

			upv3(v81, 1)

			if not nil then
				upv4(96056015, 4)
				upv5 = 339587350
				upv6()
			end

			local flag5 = not v70
			local flag6

			if v70 then
				flag6 = not v71
			else
				flag6 = flag5
			end

			if not (flag6 or not v78 or not v76 or not v77) then
				local n19, n20, n21, n22

				while true do
					n19 = v70 + 0
					local n23 = v71 + 0
					n20 = v78 + 0
					n21 = v76 + 0
					n22 = v77 + 0
					upv3(v70, v71)

					if nil then
						v70 = n23
					else
						v70 = n23
						upv4(96056015, 4)
						upv5 = 339587350
						upv6()
					end

					upv3(v71, v78)

					if not nil then
						upv4(96056015, 4)
						upv5 = 339587350
						upv6()
					end

					upv3(v78, v76)

					if not nil then
						upv4(96056015, 4)
						upv5 = 339587350
						upv6()
					end

					upv3(v76, v77)

					if not nil then
						upv4(96056015, 4)
						upv5 = 339587350
						upv6()
					end

					upv3(n19, v70)

					if not nil then
						upv4(96056015, 4)
						upv5 = 339587350
						local v82 = upv7
						upv6()
					end

					upv3(v70, n20)

					if not nil then
						upv4(96056015, 4)
						upv5 = 339587350
						upv6()
						if bit32.bxor(upv7, 334618920) ~= 119032732 then
							continue
						end
					end

					break
				end

				upv3(n20, n21)

				if not nil then
					upv4(96056015, 4)
					upv5 = 339587350
					upv6()
				end

				upv3(n21, n22)

				if not nil then
					upv4(96056015, 4)
					upv5 = 339587350
					upv6()
				end

				return n19
			end

			while true do
				upv4(96056015, 4)
				upv5 = 339587350
				upv6()

				repeat
					local v82 = table.pack(bit32.band(nil, 4294967295))
					local v83 = table.pack(bit32.band(nil, 4294967295))
					local v84 = table.pack(bit32.band(v82[1], 65535))
					local v85 = table.pack(bit32.rshift(v82[1], 16))
					local v86 = table.pack(bit32.band(v83[1], 65535))
					bit32.band(v84[1] * v86[1] + bit32.lshift(bit32.band(v84[1] * bit32.rshift(v83[1], 16) + v85[1] * v86[1], 65535), 16), 4294967295)
				until not (nil < 31)
			end
		end

		local v70 = fn24(result3)
		local v71 = fn24(result4)
		v18 = fn24(result)

		if fn8(v70, v71) then
			fn2(67, 18191881)
		else
			fn3(96056015, 4)
			fn6()
		end

		if fn8(v71, v18) then
			fn2(84, 18191881)
		else
			fn3(96056015, 4)
			fn6()
		end

		if fn8(v18, v70) then
			fn2(118, 18191881)
		else
			local v72 = bit32.bxor(n2, 225)
			fn3(96056015, 4)
			fn6()
			n2 = bit32.bxor(v72, 225)
		end

		local v72 = table.pack(K_1())

		if v72[1] then
			local v73 = v72[3]
			local exitTo = nil
			local kind3, v74, v75

			while true do
				kind3 = type(v73)

				if fn8("function", kind3) then
					v74, v75 = info(v73, "sl")

					if fn8("[C]", v74) then
						exitTo = 1
						break
					elseif fn8(v70, v75) then
						exitTo = 2
						break
					else
						fn3(96056015, 4)
						fn6()
						local v76 = table.pack(K_1())
						if v76[1] then
							v73 = v76[3]
							continue
						end
					end

					break
				else
					local v76 = table.pack(K_1())
					if v76[1] then
						v73 = v76[3]
						continue
					end
					break
				end
			end

			local exitTo3, exitTo5, exitTo4

			if exitTo == 1 then
				exitTo3 = nil

				while true do
					local v76 = table.pack(K_1())

					if v76[1] then
						v73 = v76[3]
						exitTo2 = nil

						while true do
							kind3 = type(v73)

							if fn8("function", kind3) then
								v74, v75 = info(v73, "sl")

								if fn8("[C]", v74) then
									exitTo2 = 1
									break
								elseif fn8(v70, v75) then
									exitTo2 = 2
									break
								else
									fn3(96056015, 4)
									fn6()
									local v77 = table.pack(K_1())
									if v77[1] then
										v73 = v77[3]
										continue
									end
								end

								break
							else
								local v77 = table.pack(K_1())
								if v77[1] then
									v73 = v77[3]
									continue
								end
								break
							end
						end

						if exitTo2 ~= 1 then
							exitTo3 = 1
							break
						end
					else
						break
					end
				end

				if exitTo3 == 1 then
					if exitTo2 == 2 then
						exitTo5 = nil

						while true do
							local v76 = table.pack(K_1())

							if v76[1] then
								v73 = v76[3]
								exitTo4 = nil

								while true do
									kind3 = type(v73)

									if fn8("function", kind3) then
										v74, v75 = info(v73, "sl")

										if fn8("[C]", v74) then
											exitTo4 = 1
											break
										elseif fn8(v70, v75) then
											exitTo4 = 2
											break
										else
											fn3(96056015, 4)
											fn6()
											local v77 = table.pack(K_1())
											if v77[1] then
												v73 = v77[3]
												continue
											end
										end

										break
									else
										local v77 = table.pack(K_1())
										if v77[1] then
											v73 = v77[3]
											continue
										end
										break
									end
								end

								if exitTo4 == 1 then
									exitTo5 = 1
									break
								elseif exitTo4 == 2 then
									continue
								end

								break
							else
								break
							end
						end

						if exitTo5 == 1 then
							while true do
								exitTo3 = nil

								while true do
									local v76 = table.pack(K_1())

									if v76[1] then
										v73 = v76[3]
										exitTo2 = nil

										while true do
											kind3 = type(v73)

											if fn8("function", kind3) then
												v74, v75 = info(v73, "sl")

												if fn8("[C]", v74) then
													exitTo2 = 1
													break
												elseif fn8(v70, v75) then
													exitTo2 = 2
													break
												else
													fn3(96056015, 4)
													fn6()
													local v77 = table.pack(K_1())
													if v77[1] then
														v73 = v77[3]
														continue
													end
												end

												break
											else
												local v77 = table.pack(K_1())
												if v77[1] then
													v73 = v77[3]
													continue
												end
												break
											end
										end

										if exitTo2 ~= 1 then
											exitTo3 = 1
											break
										end
									else
										break
									end
								end

								if exitTo3 == 1 then
									if exitTo2 == 2 then
										exitTo5 = nil

										while true do
											local v76 = table.pack(K_1())

											if v76[1] then
												v73 = v76[3]
												exitTo4 = nil

												while true do
													kind3 = type(v73)

													if fn8("function", kind3) then
														v74, v75 = info(v73, "sl")

														if fn8("[C]", v74) then
															exitTo4 = 1
															break
														elseif fn8(v70, v75) then
															exitTo4 = 2
															break
														else
															fn3(96056015, 4)
															fn6()
															local v77 = table.pack(K_1())
															if v77[1] then
																v73 = v77[3]
																continue
															end
														end

														break
													else
														local v77 = table.pack(K_1())
														if v77[1] then
															v73 = v77[3]
															continue
														end
														break
													end
												end

												if exitTo4 == 1 then
													exitTo5 = 1
													break
												elseif exitTo4 == 2 then
													continue
												end

												break
											else
												break
											end
										end

										if exitTo5 == 1 then
											continue
										end
									end
								end

								break
							end
						end
					end
				end
			elseif exitTo == 2 then
				exitTo5 = nil

				while true do
					local v76 = table.pack(K_1())

					if v76[1] then
						v73 = v76[3]
						exitTo4 = nil

						while true do
							kind3 = type(v73)

							if fn8("function", kind3) then
								v74, v75 = info(v73, "sl")

								if fn8("[C]", v74) then
									exitTo4 = 1
									break
								elseif fn8(v70, v75) then
									exitTo4 = 2
									break
								else
									fn3(96056015, 4)
									fn6()
									local v77 = table.pack(K_1())
									if v77[1] then
										v73 = v77[3]
										continue
									end
								end

								break
							else
								local v77 = table.pack(K_1())
								if v77[1] then
									v73 = v77[3]
									continue
								end
								break
							end
						end

						if exitTo4 == 1 then
							exitTo5 = 1
							break
						elseif exitTo4 == 2 then
							continue
						end

						break
					else
						break
					end
				end

				if exitTo5 == 1 then
					while true do
						exitTo3 = nil
						local exitTo6 = nil

						while true do
							local v76 = table.pack(K_1())

							if v76[1] then
								v73 = v76[3]
								exitTo2 = nil

								while true do
									kind3 = type(v73)

									if fn8("function", kind3) then
										v74, v75 = info(v73, "sl")

										if fn8("[C]", v74) then
											exitTo2 = 1
											break
										elseif fn8(v70, v75) then
											exitTo2 = 2
											break
										else
											fn3(96056015, 4)
											fn6()
											local v77 = table.pack(K_1())
											if v77[1] then
												v73 = v77[3]
												continue
											end
										end

										break
									else
										local v77 = table.pack(K_1())
										if v77[1] then
											v73 = v77[3]
											continue
										end
										break
									end
								end

								if exitTo2 ~= 1 then
									exitTo6 = 1
									break
								end
							else
								break
							end
						end

						if exitTo6 == 1 then
							exitTo3 = 1

							if exitTo3 == 1 then
								if exitTo2 == 2 then
									exitTo5 = nil

									while true do
										local v76 = table.pack(K_1())

										if v76[1] then
											v73 = v76[3]
											exitTo4 = nil

											while true do
												kind3 = type(v73)

												if fn8("function", kind3) then
													v74, v75 = info(v73, "sl")

													if fn8("[C]", v74) then
														exitTo4 = 1
														break
													elseif fn8(v70, v75) then
														exitTo4 = 2
														break
													else
														fn3(96056015, 4)
														fn6()
														local v77 = table.pack(K_1())
														if v77[1] then
															v73 = v77[3]
															continue
														end
													end

													break
												else
													local v77 = table.pack(K_1())
													if v77[1] then
														v73 = v77[3]
														continue
													end
													break
												end
											end

											if exitTo4 == 1 then
												exitTo5 = 1
												break
											elseif exitTo4 == 2 then
												continue
											end

											break
										else
											break
										end
									end

									if exitTo5 == 1 then
										continue
									end
								end
							end
						elseif exitTo3 == 1 then
							if exitTo2 == 2 then
								exitTo5 = nil

								while true do
									local v76 = table.pack(K_1())

									if v76[1] then
										v73 = v76[3]
										exitTo4 = nil

										while true do
											kind3 = type(v73)

											if fn8("function", kind3) then
												v74, v75 = info(v73, "sl")

												if fn8("[C]", v74) then
													exitTo4 = 1
													break
												elseif fn8(v70, v75) then
													exitTo4 = 2
													break
												else
													fn3(96056015, 4)
													fn6()
													local v77 = table.pack(K_1())
													if v77[1] then
														v73 = v77[3]
														continue
													end
												end

												break
											else
												local v77 = table.pack(K_1())
												if v77[1] then
													v73 = v77[3]
													continue
												end
												break
											end
										end

										if exitTo4 == 1 then
											exitTo5 = 1
											break
										elseif exitTo4 == 2 then
											continue
										end

										break
									else
										break
									end
								end

								if exitTo5 == 1 then
									continue
								end
							end
						end

						break
					end
				end
			end
		end
	end

	v17(148924084, nil --[[ the caller's registers ]])
	setmetatable(nil --[[ the caller's registers ]], nil)

	do
		local tbl5 = {}
		local tbl6 = {}
		local n18 = 137
		local n19 = 109
		local tbl7 = { v69, 255, 1, -1, nil }

		while true do
			local v70 = tbl7[3]
			local v71 = tbl7[2]
			local n20 = tbl7[4] + v70
			local flag3 = v70 <= 0
			tbl7[4] = n20

			if n20 <= v71 then
				local v72 = n20
				local n21 = (n18 * v72 + n19) % 256
				local n22 = (n18 * n21 + n19) % 256
				local n23 = (n18 * n22 + n19) % 256
				local n24 = (n18 * n23 + n19) % 256
				tbl5[v72] = n21 + n22 * 256 + n23 * 65536 + n24 * 16777216
				tbl6[v72] = n24
			else
				break
			end
		end

		v = tbl7[1]
	end

	buffer.create(16)
	luraph_runtime4(nil, 523307031, 1155738109)
	bit32.bxor(n2, 948047922)

	fn = function(arg, arg2, arg3)
		buffer.readu8(arg2, arg3)
		error("devirt: symbolic value store into proto array (at 178:1180)")
	end

	game:GetService("RunService"):IsClient()

	if nil then
		n10 = 1515870810
	else
		n10 = 0
	end

	fn3(n10, 8)
	n9 = n17 // v52
	if nil then
		n11 = 0
		break
	end

	if v30 ~= 120.00000000001441 then
		n11 = 2023406814
		break
	end
end

fn3(n11, 8)

if tbl[false] then
	fn2(128, 18191881)
else
	fn3(96056015, 4)
	fn6()
end

local kind3 = type(table.pack(15290, 2612698527, 4294750238, 2337982359, 2771164581, 1857068712, 526886010, 3620309978, 1846152411))

if fn8("table", kind3) then
	fn2(192, 18191881)
else
	fn3(96056015, 4)
	fn6()
end

if fn8(9, 9) then
	fn2(204, 18191881)
else
	fn3(96056015, 4)
	fn6()
end

bit32.bxor(n8, v31)
bit32.bxor(n2, v32)
error("devirt: symbolic value store into proto array (at 178:541)")
-- [END 02_BloxFruits_deobfuscated.lua]
end

-- ============================================================================
-- SECTION 5: BLOXFRUITS PARTIAL TRACE (nguồn: 02b_BloxFruits_partial_trace.lua)
-- Trạng thái: KHÔNG THỂ CHẠY TRỰC TIẾP (Luraph v15.2 partial trace dump)
-- Chi tiết  : 8 stub `luraph_runtime*`, 14 lỗi `devirt:*`, 1,077 thao tác
--             trên `nil` và vòng lặp `while true do` ở cuối file.
-- Giữ nguyên văn dạng lazy closure để lưu trữ / đối chiếu.
-- ============================================================================
Modules.BloxFruitsPartialTrace = function(...)
-- [BEGIN 02b_BloxFruits_partial_trace.lua]
-- Luraph runtime function (from the VM object, not part of the script: not lifted).
-- LPH_ENCFUNC decrypts a function this way: (key, encrypted buffer, ...) -> function.
local function luraph_runtime1(...)
	error("Luraph runtime function, not devirtualized")
end

-- Luraph runtime function (from the VM object, not part of the script: not lifted).
-- LPH_ENCFUNC decrypts a function this way: (key, encrypted buffer, ...) -> function.
local function luraph_runtime2(...)
	error("Luraph runtime function, not devirtualized")
end

-- Luraph runtime function (from the VM object, not part of the script: not lifted).
-- LPH_ENCFUNC decrypts a function this way: (key, encrypted buffer, ...) -> function.
local function luraph_runtime3(...)
	error("Luraph runtime function, not devirtualized")
end

-- Luraph runtime function (from the VM object, not part of the script: not lifted).
-- LPH_ENCFUNC decrypts a function this way: (key, encrypted buffer, ...) -> function.
local function luraph_runtime4(...)
	error("Luraph runtime function, not devirtualized")
end

-- Luraph runtime function (from the VM object, not part of the script: not lifted).
-- LPH_ENCFUNC decrypts a function this way: (key, encrypted buffer, ...) -> function.
local function luraph_runtime5(...)
	error("Luraph runtime function, not devirtualized")
end

-- Luraph runtime function (from the VM object, not part of the script: not lifted).
-- LPH_ENCFUNC decrypts a function this way: (key, encrypted buffer, ...) -> function.
local function luraph_runtime6(...)
	error("Luraph runtime function, not devirtualized")
end

-- Luraph runtime function (from the VM object, not part of the script: not lifted).
-- LPH_ENCFUNC decrypts a function this way: (key, encrypted buffer, ...) -> function.
local function luraph_runtime7(...)
	error("Luraph runtime function, not devirtualized")
end

-- Luraph runtime function (from the VM object, not part of the script: not lifted).
-- LPH_ENCFUNC decrypts a function this way: (key, encrypted buffer, ...) -> function.
local function luraph_runtime8(...)
	error("Luraph runtime function, not devirtualized")
end

local v = nil
local v2 = nil
local v3 = nil
local v4 = nil
local v5 = nil
local v6 = nil
local v7 = nil
local v8 = nil
local v9 = nil
local fn = task
local cancel = fn.cancel
local spawn = fn.spawn
local defer = fn.defer
local delay = fn.delay
local wait = fn.wait
local v10 = Instance
local v11 = Vector3
local v12 = Vector2
local v13 = CFrame
local v14 = Random
local v15 = loadstring
local n = nil - 243065913

local function fn2(arg, arg2)
	upv1 += 1
	local v16 = upv2
	local v17 = upv1
	local n2 = arg2 % 256
	local v18

	if nil then
		v18 = v16
		upv3 = bit32.bxor(upv3, 2548771657)
	else
		v18 = v16
	end

	v18[v17] = n2
	return 39734048
end

local function fn3(arg, arg2)
	local tbl = { nil, 1, arg2 + 0, 0, nil }

	while true do
		local v16 = tbl[2]
		local v17 = tbl[3]
		local n2 = tbl[4] + v16
		local flag = v16 <= 0
		tbl[4] = n2

		if n2 <= v17 then
			local n3 = arg % 256
			arg = (arg - n3) / 256
			upv1 += 1
			upv2[upv1] = n3
		else
			break
		end
	end
end

local function fn4(arg)
	local v16 = nil
	local v17 = upv2
	local v18 = upv1
	local tbl = {}
	local tbl2 = { -1, nil, 255, nil, 1 }

	while true do
		local v19 = tbl2[5]
		local v20 = tbl2[3]
		local n2 = tbl2[1] + v19
		local flag = v19 <= 0
		tbl2[1] = n2

		if n2 <= v20 then
			tbl[n2] = n2
		else
			break
		end
	end

	local v19 = tbl2[2]
	local n2

	if v18 < 256 then
		n2 = 256
	else
		n2 = v18
	end

	local tbl3 = { nil, -1, v19, 1, n2 - 1 + 0 }
	local n3 = 0
	local v20 = tbl3

	while true do
		local v21 = v20[4]
		local v22 = v20[5]
		local n4 = v20[2] + v21
		local flag = v21 <= 0
		v20[2] = n4

		if n4 <= v22 then
			local v23 = n4
			local v24 = bit32.band(v23, 255)
			n3 = bit32.band(n3 + tbl[v24] + v17[v23 % v18 + 1], 255)
			local v25 = tbl[v24]
			tbl[v24] = tbl[n3]
			tbl[n3] = v25
		else
			break
		end
	end

	local tbl4 = {}
	local tbl5 = { 1, nil, 32, v20[3], 0 }
	local n4 = 0
	local v21 = tbl5[1]
	local v22 = tbl5[3]
	local n5 = tbl5[5] + v21
	local flag = v21 <= 0
	tbl5[5] = n5

	if n5 <= v22 then
		local v23 = bit32.band(n5 // 128, 16383)
		error("devirt: symbolic next pc/mode: (r3 Add 1) / 204 (at 204:1748)")
	end

	local v23

	repeat
		v23 = tbl5[4]
		upv1 += 1
		upv2[upv1] = 21
	until arg ~= 453402924

	local v24 = upv2
	local v25 = upv1
	local tbl6 = {}
	local tbl7 = { nil, -1, 1, 255, v23 }
	local n6 = 32

	while true do
		local v26 = tbl7[3]
		local v27 = tbl7[4]
		local n7 = tbl7[2] + v26
		local flag2 = v26 <= 0
		tbl7[2] = n7

		if n7 <= v27 then
			tbl6[n7] = n7
		else
			break
		end
	end

	local v26 = tbl7[5]
	local n7

	if v25 < 256 then
		n7 = 256
	else
		n7 = v25
	end

	local tbl8 = { nil, 1, -1, v26, n7 - 1 + 0 }
	local n8 = 0
	local v27 = tbl8
	local flag2, flag3

	while true do
		local v28 = v27[2]
		local v29 = v27[5]
		local n9 = v27[3] + v28
		flag2 = v28 <= 0
		flag3 = n9 <= v29
		v27[3] = n9

		if flag3 then
			v16 = n9
			local v30 = bit32.band(v16, 255)
			n8 = bit32.band(n8 + tbl6[v30] + v24[v16 % v25 + 1], 255)
			local v31 = tbl6[v30]
			tbl6[v30] = tbl6[n8]
			tbl6[n8] = v31
		else
			break
		end
	end

	local v28 = v27[4]
	local tbl9 = {}
	local flag4 = upv7 + 151318667 == 318840237

	if flag4 then
		while true do
			tbl6[flag4] = flag2
			tbl6[v16] = flag3
			local v29 = v27[1]
			local v30 = v27[3]
			local n9 = v27[5] + v29
			local flag5 = v29 <= 0
			local flag6 = not flag5
			local flag7 = n9 >= v30
			local flag8 = n9 <= v30

			if flag5 then
				if flag6 then
					flag7 = flag7 or flag8
				else
					flag8 = flag6
					flag7 = flag7 or flag8
				end
			else
				flag7 = flag5

				if flag6 then
					flag7 = flag7 or flag8
				else
					flag7 = flag7 or flag6
				end
			end

			v27[5] = n9

			if flag7 then
				local v31 = n9
				flag4 = bit32.band(v31, 255)
				v16 = bit32.band(v16 + tbl6[flag4] + tbl9[v31 % v24 + 1], 255)
				flag2 = tbl6[v16]
				flag3 = tbl6[flag4]
				continue
			end

			break
		end

		local tbl10 = { 0, n6 + 0, v27[2], nil, 1 }

		while true do
			local v29 = tbl10[5]
			local v30 = tbl10[2]
			local n9 = tbl10[1] + v29
			local flag5 = v29 <= 0
			tbl10[1] = n9

			if n9 <= v30 then
				tbl4[n9] = 0
			else
				break
			end
		end

		local tbl11 = { 0, v24 + 0, 1, tbl10[3], nil }

		while true do
			local v29 = tbl11[3]
			local v30 = tbl11[2]
			local n9 = tbl11[1] + v29
			local flag5 = v29 <= 0
			tbl11[1] = n9

			if n9 <= v30 then
				tbl9[n9] = 0
			else
				break
			end
		end

		local tbl12 = { tbl11[4], nil, upv1 + 0, 1, 0 }

		while true do
			local v29 = tbl12[4]
			local v30 = tbl12[3]
			local n9 = tbl12[5] + v29
			local flag5 = v29 <= 0
			tbl12[5] = n9

			if n9 <= v30 then
				upv2[n9] = 0
			else
				break
			end
		end

		local tbl13 = { 1, tbl12[1], upv3 + 0, nil, 0 }

		while true do
			local v29 = tbl13[1]
			local v30 = tbl13[3]
			local n9 = tbl13[5] + v29
			local flag5 = v29 <= 0
			tbl13[5] = n9

			if n9 <= v30 then
				upv4[n9] = 0
			else
				break
			end
		end

		local tbl14 = { tbl13[2], upv5 + 0, 0, 1, nil }

		while true do
			local v29 = tbl14[4]
			local v30 = tbl14[2]
			local n9 = tbl14[3] + v29
			local flag5 = v29 <= 0
			tbl14[3] = n9

			if n9 <= v30 then
				upv6[n9] = 0
			else
				break
			end
		end

		upv1 = 0
		upv3 = 0
		upv5 = 0
		return v25, tbl6
	end

	local v29 = arg
	local tbl10 = { 0, nil, 32, 1, v28 }
	local n9 = 0
	local v30 = tbl10[4]
	local v31 = tbl10[3]
	local n10 = tbl10[1] + v30
	local flag5 = v30 <= 0
	tbl10[1] = n10

	if n10 <= v31 then
		local v32 = bit32.band(n10 // 64, 16383)
		error("devirt: symbolic next pc/mode: (r3 Add 1) / 204 (at 204:280)")
	end

	local v32 = tbl10[5]
	upv2[upv1] = 0
	upv1 -= 1
	local n11 = upv3 + 0
	local tbl11 = { v32, n11, 1, nil, 0 }
	local n12 = 32

	while true do
		local v33 = tbl11[3]
		local v34 = tbl11[2]
		local n13 = tbl11[5] + v33
		local flag6 = v33 <= 0
		tbl11[5] = n13

		if n13 <= v34 then
			n6 += 1
			tbl4[n6] = upv4[n13]
		else
			break
		end
	end

	local v33 = tbl11[1]
	local v34 = upv5
	upv7 = nil
	local tbl12 = { 1 - n11, v33, nil, n11, v34 + 0 }

	while true do
		local v35 = tbl12[4]
		local v36 = tbl12[5]
		local n13 = tbl12[1] + v35
		local flag6 = v35 <= 0
		local flag7 = not flag6
		local flag8 = n13 >= v36
		local flag9 = n13 <= v36

		if flag6 then
			if flag7 then
				flag8 = flag8 or flag9
			else
				flag9 = flag7
				flag8 = flag8 or flag9
			end
		else
			flag8 = flag6

			if flag7 then
				flag8 = flag8 or flag9
			else
				flag8 = flag8 or flag7
			end
		end

		tbl12[1] = n13

		if flag8 then
			n12 += 1
			tbl9[n12] = upv6[n13]
			continue
		end

		break
	end

	local tbl13 = {}
	local v35 = nil
	local tbl14 = { 255, -1, tbl12[2], 1, v35 }

	while true do
		local v36 = tbl14[4]
		local v37 = tbl14[1]
		local n13 = tbl14[2] + v36
		local flag6 = v36 <= 0
		tbl14[2] = n13

		if n13 <= v37 then
			tbl13[n13] = n13
		else
			break
		end
	end

	local v36 = tbl14[3]
	local n13

	if n6 < 256 then
		n13 = 256
	else
		n13 = n6
	end

	local tbl15 = { n13 - 1 + 0, nil, -1, v36, 1 }
	local n14 = 0
	local v37 = tbl15

	while true do
		local v38 = v37[5]
		local v39 = v37[1]
		local n15 = v37[3] + v38
		local flag6 = v38 <= 0
		v37[3] = n15

		if n15 <= v39 then
			local v40 = n15
			local v41 = bit32.band(v40, 255)
			n14 = bit32.band(n14 + tbl13[v41] + tbl4[v40 % n6 + 1], 255)
			local v42 = tbl13[v41]
			tbl13[v41] = tbl13[n14]
			tbl13[n14] = v42
		else
			break
		end
	end

	repeat
		upv8 = nil
	until v35 > nil

	error("devirt: symbolic value store into proto array (at 204:671)")
end

local function fn5(arg, arg2, arg3)
	local v16, v17 = upv1(114193658)
	local v18 = luraph_runtime6(nil, 1417782013, 1938099707)()
	local tbl = { -1, nil, 1, nil, 255 }

	while true do
		local v19 = tbl[3]
		local v20 = tbl[5]
		local n2 = tbl[1] + v19
		local flag = v19 <= 0
		tbl[1] = n2

		if n2 <= v20 then
			v16[n2] = 0
		else
			break
		end
	end

	local v19 = tbl[4]
	local n2 = buffer.len(v18) - 163 - 157
	local v20

	if upv2 < n2 then
		v20 = upv2
	else
		v20 = n2
	end

	local v21 = bit32.bor(nil, arg3)
	local v22 = buffer.create(v20)
	local v23 = nil
	local v24 = v19
	local tbl2 = { v20 - v20 % 4 - 1 + 0, v23, 4, -4, v24 }
	local n3 = 0
	local n4 = 0
	local n5 = 163
	local v25 = tbl2

	while true do
		local v26 = v25[3]
		local v27 = v25[1]
		local n6 = v25[4] + v26
		local flag = v26 <= 0
		v25[4] = n6

		if n6 <= v27 then
			local v28 = n6
			local v29 = bit32.band(n3 + 1, 255)
			local v30 = bit32.band(n4 + v17[v29], 255)
			local v31 = v17[v29]
			v17[v29] = v17[v30]
			v17[v30] = v31
			local v32 = bit32.lshift(v17[bit32.band(v17[v29] + v17[v30], 255)], 0)
			local v33 = bit32.bor(0, v32)
			local v34 = bit32.band(v29 + 1, 255)
			local v35 = bit32.band(v30 + v17[v34], 255)
			local v36 = v17[v34]
			v17[v34] = v17[v35]
			v17[v35] = v36
			local v37 = bit32.lshift(v17[bit32.band(v17[v34] + v17[v35], 255)], 8)
			local v38 = bit32.bor(v33, v37)
			local v39 = bit32.band(v34 + 1, 255)
			local v40 = bit32.band(v35 + v17[v39], 255)
			local v41 = v17[v39]
			v17[v39] = v17[v40]
			v17[v40] = v41
			local v42 = bit32.lshift(v17[bit32.band(v17[v39] + v17[v40], 255)], 16)
			local v43 = bit32.bor(v38, v42)
			local v44 = bit32.band(v39 + 1, 255)
			local v45 = bit32.band(v40 + v17[v44], 255)
			local v46 = v17[v44]
			v17[v44] = v17[v45]
			v17[v45] = v46
			local v47 = bit32.lshift(v17[bit32.band(v17[v44] + v17[v45], 255)], 24)
			local v48 = bit32.bor(v43, v47)
			local v49 = bit32.bxor(buffer.readu32(v18, n5 + v28), v48)
			tbl2 = v28
			buffer.writeu32(v22, tbl2, v49)
			n3 = v44
			n4 = v45
		else
			break
		end
	end

	local v26 = v25[5]
	;(nil)[20] = nil
	;(nil)[21] = nil
	;(nil)[22] = nil
	;(nil)[23] = nil
	;(nil)[24] = nil
	;(nil)[25] = nil
	;(nil)[26] = nil
	;(nil)[27] = nil
	;(nil)[28] = nil
	;(nil)[29] = nil
	;(nil)[30] = nil
	;(nil)[31] = nil
	;(nil)[32] = nil
	;(nil)[33] = nil
	;(nil)[34] = nil
	;(nil)[35] = nil
	;(nil)[36] = nil
	;(nil)[37] = nil
	;(nil)[38] = nil
	;(nil)[39] = nil
	;(nil)[40] = nil
	;(nil)[41] = nil
	;(nil)[42] = nil
	;(nil)[43] = nil
	;(nil)[44] = nil
	;(nil)[45] = nil
	table.move(nil, 1, (nil).n, 46, nil)
	tbl2[1] = nil - 742044560
	tbl2[2] = v23
	tbl2[3] = v26
	tbl2[4] = nil
	tbl2[5] = v24
	local v27 = tbl2

	while true do
		local v28 = v27[5]
		local v29 = v27[1]
		local n6 = v27[2] + v28
		local flag = v28 <= 0
		local flag2 = not flag
		local flag3 = n6 >= v29
		local flag4 = n6 <= v29

		if flag then
			if flag2 then
				flag3 = flag3 or flag4
			else
				flag4 = flag2
				flag3 = flag3 or flag4
			end
		else
			flag3 = flag

			if flag2 then
				flag3 = flag3 or flag4
			else
				flag3 = flag3 or flag2
			end
		end

		v27[2] = n6

		if flag3 then
			n3 = bit32.band(n3 + 1, 255)
			n4 = bit32.band(n4 + v17[n3], 255)
			local v30 = v17[n3]
			v17[n3] = v17[n4]
			v17[n4] = v30
			local v31 = v17[bit32.band(v17[n3] + v17[n4], 255)]
			local v32 = bit32.bxor(buffer.readu8(v18, n5 + n6), v31)
			buffer.writeu8(v22, n6, v32)
			continue
		end

		break
	end

	local v28 = v27[3]
	buffer.copy(v18, n5, v22, 0, v20)
	local tbl3 = { v28, nil, 1, -1, 255 }

	while true do
		local v29 = tbl3[3]
		local v30 = tbl3[5]
		local n6 = tbl3[4] + v29
		local flag = v29 <= 0
		tbl3[4] = n6

		if n6 <= v30 then
			v17[n6] = 0
		else
			break
		end
	end

	upv3 = bit32.bxor(v21, 3184305469)
	return v18
end

local result = assert(debug, "The debug library is required on Luau platforms. Please open a support ticket.")
local info = result.info
local traceback = result.traceback
local n2 = 319989984

local function fn6()
	local function fn7(arg, arg2, arg3, arg4, arg5)
		local tbl = {}
		tbl[1] = arg2
		tbl[2] = arg3
		tbl[3] = arg4
		tbl[4] = arg5
		local n3 = 480106659
		local tbl2 = { 1, nil, 4, nil, 0 }
		local v16 = tbl
		local v17 = tbl2[3]
		local flag = tbl2[1] <= 0
		local flag2 = not flag
		local flag3 = nil >= v17
		local flag4 = v17 >= nil

		if flag then
			if flag2 then
				flag3 = flag3 or flag4
			else
				flag4 = flag2
				flag3 = flag3 or flag4
			end
		else
			flag3 = flag

			if flag2 then
				flag3 = flag3 or flag4
			else
				flag3 = flag3 or flag2
			end
		end

		tbl2[5] = nil

		if flag3 then
			bit32.band(nil, 16383)
			error("devirt: symbolic next pc/mode: (r3 Add 1) / 204 (at 204:626)")
		end

		local v18 = arg[6]
		;(nil)(v18)
		local n4 = 32 + nil
		local n5 = 32

		while true do
			bit32.band(n3, 255)
			local n6 = n5 + nil
			local v19 = (nil)(v18, n4)
			local v20 = (nil)(v18, n6)
			bit32.bxor(480106659, v19)
			bit32.lshift(bit32.band(v20, 255), 3)
			bit32.bxor(nil, n4)
			local v21 = bit32.band(nil, 2147483647)
			local writei16 = buffer.writei16
			local v22 = v20
			bit32.bxor(bit32.bxor(v19, v20), v21)
			bit32.band(nil, 2147483647)
			local v23 = bit32.bor(nil, 652262400)
			writei16(nil, n4, v23)
			local writeu32 = buffer.writeu32
			bit32.rshift(v21, 8)
			bit32.bxor(v22, nil)
			bit32.bxor(nil, n4)
			bit32.band(nil, 2147483647)
			local v24 = bit32.bor(nil, 1633140480)
			writeu32(v18, n6, v24)
			bit32.band(v21, 63)
			n4 = n5 + nil
			n3 = v21
		end
	end

	local v16 = fn7(nil, nil, nil, nil, nil)

	if nil then
		bit32.bxor(v16, 640713719)
	end

	while true do
	end
end

local function fn7()
	local n3 = 3
	local exitTo = nil
	local n4

	while true do
		if n3 <= 2 then
			exitTo = 1
			break
		else
			upv1(182988734, 4)
			n3 = upv4 == 113170629 and 2
			n4 = 487094721

			if n3 then
				if n3 <= 1 then
					exitTo = 3
					break
				end
				continue
			end

			exitTo = 2
			break
		end
	end

	if exitTo == 1 then
		upv4 = bit32.bxor(upv4, 609522423)
		upv2 = n4
		upv3()
	elseif exitTo == 2 then
		upv2 = n4
		upv3()
		return
	elseif exitTo == 3 then
		if not (n3 <= 0) then
			upv2 = n4
			upv3()
			return
		end
	else
		upv2 = n4
		upv3()
		return
	end
end

local tbl = { [false] = true, [true] = false }

local function fn8(arg, arg2)
	if not nil then
		if nil then
			if nil then
				return false
			end

			if nil then
				return true
			end
			return false
		end
	end

	upv1[arg] = true
	local v16 = upv1[arg2]
	upv1[arg] = nil
	return v16
end

local function fn9(arg, arg2)
	local v16 = arg

	if not nil then
		upv2(182988734, 4)
		upv3 = 487094721
		upv4()
	end

	local kind = type(arg2)
	upv5("table", kind)

	if not nil then
		upv2(182988734, 4)
		upv3 = 487094721
		upv4()
	end

	local v17 = getmetatable(arg2)
	upv5(nil, v17)

	if not nil then
		upv2(182988734, 4)
		upv3 = 487094721
		upv4()
	end

	pcall(setmetatable, arg2, nil)
end

local function fn10(arg, arg2, ...)
	local v16 = table.pack(string.byte(arg2, 1, -1))
	local tbl2 = { select("#", table.unpack(t27_24_1, 1, t27_24_1.n)) + 0, 0, nil, nil, 1 }

	while true do
		local v17 = tbl2[5]
		local v18 = tbl2[1]
		local n3 = tbl2[2] + v17
		local flag = v17 <= 0
		tbl2[2] = n3

		if n3 <= v18 then
			local v19 = bit32.bxor(2166136261, v16[n3])

			if not nil then
				local n4 = v19 % 65536
			end
		else
			break
		end
	end

	return 2369338974, 317537450
end

local function fn11(arg, arg2)
	if nil then
		upv5 = bit32.bxor(upv5, 3248082673)
	end

	local v16 = table.pack(b_1())

	if v16[1] then
		local v17 = v16[2]

		while true do
			local v18, v19 = upv1(8182300, v17)

			if v19 ~= 317537450 then
				bit32.bxor(v19, 2940310749)
			end

			arg2[v18] = nil
			local v20 = table.pack(b_1())
			if v20[1] then
				v17 = v20[2]
				continue
			end
			break
		end
	end

	local v17 = table.pack(b_1())

	if v17[1] then
		repeat
			upv2(182988734, 4)
			upv3 = 487094721
			upv4()
			local v18 = table.pack(b_1())
		until not v18[1]
	end
end

fn9(58585670, v10)
fn9(58585670, v11)
fn9(58585670, v12)
fn9(58585670, v13)
fn9(58585670, v14)
local n3 = 243065913 + nil
local new = v10.new
local new2 = v11.new
local new3 = v12.new
local color = Color3.new
local rect = Rect.new
local udim2 = UDim2.new
local udim = UDim.new
local new4 = Path2DControlPoint.new
local tbl2 = { short_src = "[C]", nparams = 0, currentline = -1, source = "=[C]" }
local v16 = table.pack(bit32.band(nil, 4294967295))
local v17 = table.pack(bit32.band(n3, 4294967295))
local v18 = table.pack(bit32.band(v16[1], 65535))
local v19 = table.pack(bit32.rshift(v16[1], 16))
local v20 = table.pack(bit32.band(v17[1], 65535))
local v21 = bit32.band(v18[1] * v20[1] + bit32.lshift(bit32.band(v18[1] * bit32.rshift(v17[1], 16) + v19[1] * v20[1], 65535), 16), 4294967295)
tbl2.lastlinedefined = -1
tbl2.linedefined = -1
tbl2.namewhat = ""
tbl2.isvararg = true
tbl2.what = "C"

local function fn12(arg, arg2, arg3)
	local state = 1
	local v22, v23, v24, n4, result2, str, v25, v26, v27, n5, n6

	while true do
		if state == 1 then
			v22 = arg
			v23 = arg2
			v24 = arg3
			n4 = nil
			state = 2
		elseif state == 2 then
			if nil then
				state = 3
			else
				state = 57
			end
		elseif state == 3 then
			local kind = type(v23)
			upv7("function", kind)

			if nil then
				state = 4
			else
				state = 42
			end
		elseif state == 4 then
			local ok
			ok, result2 = pcall(setfenv, v23, upv1)

			if nil then
				state = 6
			else
				state = 5
			end
		elseif state == 5 then
			str = "'setfenv' cannot change environment of given object"
			state = 8
		elseif state == 6 then
			str = "'setfenv' cannot change environment of given object"
			state = 7
		elseif state == 7 then
			upv8(182988734, 4)
			upv9 = 487094721
			upv10()
			state = 8
		elseif state == 8 then
			upv7(str, result2)

			if nil then
				state = 9
			else
				state = 48
			end
		elseif state == 9 then
			local v28
			v28, str, result2, v25, v26, v27 = upv2(v23, "slnaf")
			upv7("[C]", v28)

			if nil then
				state = 10
			else
				state = 35
			end
		elseif state == 10 then
			upv7(-1, str)

			if nil then
				state = 11
			else
				state = 23
			end
		elseif state == 11 then
			upv7(0, v25)

			if nil then
				state = 12
			else
				state = 26
			end
		elseif state == 12 then
			upv7(true, v26)

			if nil then
				state = 13
			else
				state = 24
			end
		elseif state == 13 then
			upv7(v23, v27)

			if nil then
				state = 14
			else
				state = 40
			end
		elseif state == 14 then
			if v24 then
				state = 15
			else
				state = 16
			end
		elseif state == 15 then
			upv7(v24, result2)

			if nil then
				state = 16
			else
				state = 52
			end
		elseif state == 16 then
			if upv3 then
				state = 53
			else
				state = 17
			end
		elseif state == 17 then
			if nil then
				state = 18
			else
				state = 57
			end
		elseif state == 18 then
			if nil <= 13 then
				state = 36
			else
				state = 19
			end
		elseif state == 19 then
			if nil <= 20 then
				state = 29
			else
				state = 20
			end
		elseif state == 20 then
			if nil <= 23 then
				state = 27
			else
				state = 21
			end
		elseif state == 21 then
			if nil <= 25 then
				state = 25
			else
				state = 22
			end
		elseif state == 22 then
			if nil <= 26 then
				state = 24
			else
				state = 23
			end
		elseif state == 23 then
			upv8(182988734, 4)
			upv9 = 487094721
			upv10()
			state = 11
		elseif state == 24 then
			upv8(182988734, 4)
			upv9 = 487094721
			local v28 = bit32.band(n5, v22)
			upv10()
			n5 = v28 - 2663380735
			state = 13
		elseif state == 25 then
			if nil <= 24 then
				state = 58
			else
				state = 26
			end
		elseif state == 26 then
			upv8(182988734, 4)
			upv9 = 487094721
			upv10()
			state = 12
		elseif state == 27 then
			if nil <= 21 then
				state = 10
			else
				state = 28
			end
		elseif state == 28 then
			if nil <= 22 then
				state = 53
			else
				state = 11
			end
		elseif state == 29 then
			if nil <= 16 then
				state = 33
			else
				state = 30
			end
		elseif state == 30 then
			if nil <= 18 then
				state = 32
			else
				state = 31
			end
		elseif state == 31 then
			if nil <= 19 then
				state = 54
			else
				state = 12
			end
		elseif state == 32 then
			if nil <= 17 then
				state = 9
			else
				state = 13
			end
		elseif state == 33 then
			if nil <= 14 then
				state = 35
			else
				state = 34
			end
		elseif state == 34 then
			if nil <= 15 then
				state = 8
			else
				state = 57
			end
		elseif state == 35 then
			upv8(182988734, 4)
			upv9 = 487094721
			upv10()
			state = 10
		elseif state == 36 then
			if nil <= 6 then
				state = 45
			else
				state = 37
			end
		elseif state == 37 then
			if nil <= 9 then
				state = 43
			else
				state = 38
			end
		elseif state == 38 then
			if nil <= 11 then
				state = 41
			else
				state = 39
			end
		elseif state == 39 then
			if nil <= 12 then
				state = 40
			else
				state = 56
			end
		elseif state == 40 then
			local v28 = upv8
			local v29 = bit32.band(n6, v22)
			v28(182988734, 4)
			upv9 = 487094721
			upv10()
			n6 = 3666765739
			state = 14
		elseif state == 41 then
			if nil <= 10 then
				state = 42
			else
				state = 7
			end
		elseif state == 42 then
			upv8(182988734, 4)
			upv9 = 487094721
			upv10()
			n6 = bit32.band(n6, v22) + 3355969291
			state = 4
		elseif state == 43 then
			if nil <= 7 then
				state = 15
			else
				state = 44
			end
		elseif state == 44 then
			if nil <= 8 then
				state = 16
			else
				state = 55
			end
		elseif state == 45 then
			if nil <= 2 then
				state = 50
			else
				state = 46
			end
		elseif state == 46 then
			if nil <= 4 then
				state = 49
			else
				state = 47
			end
		elseif state == 47 then
			if nil <= 5 then
				state = 59
			else
				state = 48
			end
		elseif state == 48 then
			upv8(182988734, 4)
			upv9 = 487094721
			upv10()
			state = 9
		elseif state == 49 then
			if nil <= 3 then
				state = 14
			else
				state = 2
			end
		elseif state == 50 then
			if nil <= 0 then
				state = 3
			else
				state = 51
			end
		elseif state == 51 then
			if nil <= 1 then
				state = 52
			else
				state = 4
			end
		elseif state == 52 then
			upv8(182988734, 4)
			upv9 = 487094721
			upv10()
			state = 16
		elseif state == 53 then
			local v28 = upv4(v23)
			upv7(true, v28)

			if nil then
				state = 55
			else
				state = 54
			end
		elseif state == 54 then
			upv8(182988734, 4)
			upv9 = 487094721
			upv10()
			state = 55
		elseif state == 55 then
			local v28 = upv5(v23)
			upv7(false, v28)

			if nil then
				state = 57
			else
				state = 56
			end
		elseif state == 56 then
			upv8(182988734, 4)
			upv9 = 487094721
			upv10()
			state = 57
		elseif state == 57 then
			state = 58
		elseif state == 58 then
			n4 = 526294355
			state = 59
		elseif state == 59 then
			return n4
		end
	end
end

fn12(379056372, getmetatable, "getmetatable")
fn12(379056372, setmetatable, "setmetatable")
fn12(379056372, tonumber, "tonumber")
fn12(379056372, tostring, "tostring")
fn12(379056372, rawset, "rawset")
fn12(379056372, rawget, "rawget")
fn12(379056372, select, "select")
fn12(379056372, xpcall, "xpcall")
fn12(379056372, assert, "assert")
fn12(379056372, error, "error")
local n4 = n3 + n
fn12(379056372, pcall, "pcall")
fn12(379056372, type, "type")
fn12(379056372, next, "next")
fn12(379056372, getfenv, "getfenv")
fn12(379056372, setfenv, "setfenv")
fn12(379056372, typeof, "typeof")
fn12(379056372, string.gmatch, "gmatch")
fn12(379056372, string.format, "format")
fn12(379056372, string.match, "match")
fn12(379056372, string.find, "find")
fn12(379056372, string.char, "char")
fn12(379056372, string.byte, "byte")
fn12(379056372, string.gsub, "gsub")
fn12(379056372, string.sub, "sub")
fn12(379056372, string.rep, "rep")
fn12(379056372, string.unpack, "unpack")
fn12(379056372, string.pack, "pack")
fn12(379056372, table.concat, "concat")
fn12(379056372, table.insert, "insert")
fn12(379056372, table.pack, "pack")
fn12(379056372, table.clear, "clear")
fn12(379056372, table.create, "create")
fn12(379056372, table.move, "move")
fn12(379056372, bit32.bor, "bor")
fn12(379056372, bit32.bnot, "bnot")
fn12(379056372, bit32.bxor, "bxor")
local v22 = bit32.rshift(v21, 26)
fn12(379056372, bit32.band, "band")
fn12(379056372, bit32.lshift, "lshift")
fn12(379056372, bit32.rshift, "rshift")
fn12(379056372, bit32.rrotate, "rrotate")
fn12(379056372, bit32.lrotate, "lrotate")
fn12(379056372, bit32.countlz, "countlz")
fn12(379056372, bit32.countrz, "countrz")
fn12(379056372, buffer.len, "len")
fn12(379056372, buffer.fill, "fill")
fn12(379056372, buffer.copy, "copy")
fn12(379056372, buffer.create, "create")
fn12(379056372, buffer.tostring, "tostring")
fn12(379056372, buffer.fromstring, "fromstring")
fn12(379056372, buffer.readstring, "readstring")
fn12(379056372, buffer.writestring, "writestring")
local n5 = 1670906009
fn12(379056372, buffer.readi8, "readi8")
fn12(379056372, buffer.readu8, "readu8")
fn12(379056372, buffer.readi16, "readi16")
fn12(379056372, buffer.readu16, "readu16")
fn12(379056372, buffer.readi32, "readi32")
fn12(379056372, buffer.readu32, "readu32")
fn12(379056372, buffer.readf32, "readf32")
fn12(379056372, buffer.readf64, "readf64")
fn12(379056372, buffer.writei8, "writei8")
fn12(379056372, buffer.writeu8, "writeu8")
fn12(379056372, buffer.writei16, "writei16")
fn12(379056372, buffer.writeu16, "writeu16")
fn12(379056372, buffer.writei32, "writei32")
fn12(379056372, buffer.writeu32, "writeu32")
fn12(379056372, buffer.writef32, "writef32")
local n6 = v22 - n5
fn12(379056372, buffer.writef64, "writef64")
fn12(379056372, buffer.readbits, "readbits")
fn12(379056372, buffer.writebits, "writebits")
fn12(379056372, coroutine.isyieldable, "isyieldable")
fn12(379056372, coroutine.running, "running")
local n7 = n4 + n6
fn12(379056372, coroutine.create, "create")
fn12(379056372, coroutine.status, "status")
fn12(379056372, coroutine.yield, "yield")
fn12(379056372, coroutine.close, "close")
fn12(379056372, coroutine.resume, "resume")
fn12(379056372, coroutine.wrap, "wrap")
fn12(379056372, cancel, "cancel")
fn12(379056372, spawn, "spawn")
fn12(379056372, defer, "defer")
fn12(379056372, delay, "delay")
fn12(379056372, wait, "wait")
fn12(379056372, unpack, "unpack")
fn12(379056372, info, "info")
fn12(379056372, traceback, "traceback")
fn12(379056372, v15)
local n8 = 38990060
local n9 = 152140020
new3(0.40723062808387656, 0.45601078708967013, 0.48898348411068027)
new("Folder")
local ScreenGui = new("ScreenGui")
local Frame = new("Frame")
local Path2D = new("Path2D")
Frame.Parent = ScreenGui
Path2D.Parent = Frame
vector.create(0.62151265477034889, 0.63797672989284981, 0.028910654955170423)

coroutine.wrap(function()
	assert(0.96800941070452839)
	getfenv(0)
	select("#", 0.93208764595354165, 0.45010977194217716, 0.63541433975454586)
	tonumber(0.26234003427153119)
	tostring(0.93113191973923715)
	rawequal(scratch, scratch)
	local tbl3 = {}
	next(tbl3)
	pairs(tbl3)(tbl3)
	ipairs(tbl3)(tbl3, 1)
	rawlen(tbl3)
	rawget(tbl3, 0.43530851853907226)
	rawset(tbl3, 0.67521866643127337, 0.3131882354955271)
	getmetatable(tbl3)
	setmetatable(tbl3, tbl3)
	setmetatable(tbl3, nil)
	upv1(1539, "slnaf")
	local v23 = buffer.create(167)
	buffer.len(v23)
	buffer.fromstring("")
	buffer.tostring(v23)
	buffer.readi8(v23, 4)
	buffer.readu8(v23, 18)
	buffer.readi16(v23, 26)
	buffer.readu16(v23, 31)
	buffer.readi32(v23, 19)
	buffer.readu32(v23, 24)
	buffer.readf32(v23, 28)
	buffer.readf64(v23, 30)
	buffer.writei8(v23, 12, -85)
	buffer.writeu8(v23, 29, 137)
	buffer.writei16(v23, 23, -26229)
	buffer.writeu16(v23, 20, 24)
	buffer.writei32(v23, 24, -2040693666)
	buffer.writeu32(v23, 14, 46025922)
	buffer.writef32(v23, 11, 27945)
	buffer.writef64(v23, 24, 32133)
	buffer.readstring(v23, 19, 28)
	buffer.writestring(v23, 26, "Luraph", 0)
	buffer.readbits(v23, 144, 12)
	buffer.writebits(v23, 223, 14, 1906508369)
	buffer.copy(v23, 32, v23, 0, 16)
	buffer.fill(v23, 31, 251, 16)
	local v24 = upv2.new()
	v24:NextInteger(19, 283)
	v24:NextNumber(60, 310)
	v24:NextUnitVector()
	v24:NextNumber()
	v24:Shuffle({})
	v24:Clone()
	local n10 = Vector3.new(0.5247697, 0.8894673, 0.398364) + Vector3.new(0.37580234, 0.20037548, 0.54752094)
	local vector_ = Vector3.new(0.5247697, 0.8894673, 0.398364)
	local vector_2 = Vector3.new(0.37580234, 0.20037548, 0.54752094)
	local vector_3 = Vector3.new(1, 0, 0)
	local vector_4 = Vector3.new(0, 1, 0)
	local v25 = upv3.new()
	local v26 = upv3.new(vector_)
	upv3.Angles(0.3057246900556575, 0.20004195422958815, 0.30400961509209712)
	local xyz = Enum.RotationOrder.XYZ
	upv3.new(vector_, n10)
	upv3.new(vector_.X, vector_.Y, vector_.Z)
	upv3.new(vector_.X, vector_.Y, vector_.Z, 0, 0, 0, 1)
	upv3.new(vector_.X, vector_.Y, vector_.Z, 1, 0, 0, 0, 1, 0, 0, 0, 1)
	upv3.lookAt(vector_, n10, vector_4)
	upv3.lookAlong(vector_, vector_2, vector_4)
	upv3.fromEulerAnglesXYZ(0.3057246900556575, 0.20004195422958815, 0.30400961509209712)
	upv3.fromEulerAnglesYXZ(0.3057246900556575, 0.20004195422958815, 0.30400961509209712)
	upv3.fromOrientation(0.3057246900556575, 0.20004195422958815, 0.30400961509209712)
	upv3.fromAxisAngle(vector_2.Unit, 0.3057246900556575)
	upv3.fromRotationBetweenVectors(vector_3, vector_4)
	upv3.fromMatrix(vector_, vector_3, vector_4, Vector3.new(0, 0, 1))
	upv3.fromEulerAngles(0.3057246900556575, 0.20004195422958815, 0.30400961509209712, xyz)
	v25:Inverse()
	v25:Orthonormalize()
	v25:Lerp(v26, 0.33002021124338832)
	v25:ToWorldSpace(v26)
	v25:ToObjectSpace(v26)
	v25:ToEulerAnglesXYZ()
	v25:ToEulerAnglesYXZ()
	v25:PointToWorldSpace(vector_)
	v25:PointToObjectSpace(vector_)
	v25:VectorToWorldSpace(vector_2)
	v25:VectorToObjectSpace(vector_2)
	v25:ToEulerAngles(xyz)
	v25:GetComponents()
	v25:ToOrientation()
	v25:ToAxisAngle()
	v25:FuzzyEq(v26)
	v25:AngleBetween(v26)
	upv4.FromAxis(Enum.Axis.X)
	local vector_5 = Vector3.new(0.77690357, 0.3049027, 0.6163953)
	local vector_6 = Vector3.new(0.34614855, 0.97611237, 0.64723736)
	upv4.FromNormalId(Enum.NormalId.Top)
	vector_5:Abs()
	vector_5:Ceil()
	vector_5:Floor()
	vector_5:Sign()
	vector_5:Dot(vector_6)
	vector_5:Cross(vector_6)
	vector_5:Angle(vector_6)
	vector_5:FuzzyEq(vector_6)
	vector_5:Lerp(vector_6, 0.15202711563398597)
	vector_5:Max(vector_6)

	vector_5:Min(vector_6)
	;(Vector2.new(0.26642608642578125, 0.88735198974609375)):Abs()
	;(Vector2.new(0.26642608642578125, 0.88735198974609375)):Ceil()
	local vector2 = Vector2.new(0.26642608642578125, 0.88735198974609375)
	local vector22 = Vector2.new(0.95111095905303955, 0.6223873496055603)
	vector2:Floor()
	vector2:Sign()
	vector2:Dot(vector22)
	vector2:Cross(vector22)
	vector2:Angle(vector22)
	vector2:FuzzyEq(vector22)
	vector2:Lerp(vector22, 0.23142371644145332)
	vector2:Max(vector22)
	vector2:Min(vector22)
	local v27 = upv5(0.94926671849649691, 34)
	local v28 = upv5(-0.023031369541154367, 19)
	upv6(-0.32460250961842352, -93, -0.48536290724830655, -79):Lerp(upv6(-0.25235550239968951, -7, 0.05861541580497609, -1), 0.29384561781417862)
	local x = Enum.Axis.X
	local enumType = x.EnumType
	enumType:GetEnumItems()
	enumType:FromName(x.Name)
	enumType:FromValue(x.Value)
	local v29 = upv6(0.18815584209293029, 19, 0.15320180502481776, 3)
	local v30 = upv6(0.068126932472088841, 20, 0.012614609388783851, 25)
	local v31 = upv6(0.88151662266498665, 149, 0.65805417901133834, 134)
	local v32 = upv7(v29, v30, v30)
	local v33 = upv7(v29:Lerp(v31, 0.37081171975994559))
	local tbl4 = {}
	local v34 = upv7(v31)
	tbl4[1] = v32
	tbl4[2] = v34
	upv8.Size = upv6(0, 279, 0, 313)
	upv9:GetControlPoints()
	upv9:SetControlPoints(tbl4)
	upv9:GetControlPoint(2)
	upv9:GetLength()
	upv9:GetBoundingRect()
	upv9:GetMaxControlPoints()
	upv9:GetPositionOnCurve(0.99634414290252338)
	upv9:GetPositionOnCurveArcLength(0.23205625885315317)
	upv9:GetTangentOnCurve(0.48710841425005869)
	upv9:GetTangentOnCurveArcLength(0.61330610893700199)
	upv9:UpdateControlPoint(2, tbl4[2])
	upv9:InsertControlPoint(1, v33)
	upv9:RemoveControlPoint(1)
	local v35 = utf8.char(68, 1576, 91696)
	utf8.codepoint(v35, 1, #v35)
	utf8.len(v35)
	utf8.offset(v35, 3)
	utf8.offset(v35, -1)
	local v36, v37, v38 = utf8.codes(v35)
	v36(v37, v38)
	v36(v37, utf8.offset(v35, 2))
	local v39 = utf8.char(101, 797)
	utf8.nfcnormalize(v39)
	utf8.nfdnormalize(v35)
	utf8.graphemes(v39, 1, #v39)()
	upv10 = (1 * upv10 + 23468620) % 268435456
	upv11 = (55743 * upv11 + 234643355) % 268435456
end)

local function fn13()
	upv1 += 1

	if nil then
		setmetatable({}, { __index = upv2 })
		local v23 = luraph_runtime7(2741451957, 1577570509, nil)
		upv3(v23)
		upv8(182988734, 4)
		upv9 = 487094721
		upv10()
		return
	end

	if nil then
		upv6()
	end

	upv5 = (340075 * upv5 + 170976117) % 268435456
	upv4 = (1 * upv4 + 21334958) % 268435456
end

setmetatable({}, { __index = fn13, __newindex = fn13 })
local ok, result2 = pcall(fn13)
local v23 = result2

if tbl[not ok] then
	fn2(403207354, 157)
else
	fn3(182988734, 4)
	n2 = 487094721
	fn6()
end

if tbl[not v23] then
	fn3(182988734, 4)
	n2 = 487094721
	fn6()
else
	fn2(n5 + 3027268641, 183)
end

luraph_runtime1(nil, 2449551069, 2533163092, 3463588838)
luraph_runtime2(108994641, 98491788, 3118820424, nil)
luraph_runtime3(nil)
local v24 = bit32.lshift(n5, 24)

local function fn14()
	upv1 = (1 * upv1 + 224031602) % 268435456
	upv2 = (271451 * upv2 + 217353701) % 268435456
end

luraph_runtime4(1336914751, 363230633, nil, 3238225213)

local function fn15()
	upv1 = upv1 - upv1 % 2 + 1
	upv2 = (749549 * upv2 + 134658653) % 268435456
end

local function fn16()
	upv1 += 1

	if upv1 ~= 2499 then
		if upv1 == 2498 then
			upv5()
		end

		upv3 = (17897 * upv3 + 205648243) % 268435456
		upv4 = (1 * upv4 + 165122586) % 268435456
		upv6()
		return
	end

	upv2()
	upv3 = (20417 * upv3 + 91390465) % 268435456
	upv4 = (1 * upv4 + 200793592) % 268435456
end

coroutine.resume(coroutine.create(function(arg)
	if arg ~= 19998 then
		if arg ~= 19997 then
			if arg == 6771 then
				upv4(arg)
			end
		else
			upv4(arg)
		end

		upv5(arg + 1)

		if arg == 19997 then
			if not upv6(upv1, upv7) then
				upv2 = upv2 - upv2 % 2 + 1
				upv3 = (559447 * upv3 + 21457903) % 268435456
				upv3 = (1008491 * upv3 + 86708341) % 268435456
				return
			end

			upv8()

			if not upv9(upv1) then
				upv2 = upv2 - upv2 % 2 + 1
				upv3 = (270517 * upv3 + 168486091) % 268435456
				upv3 = (414389 * upv3 + 267844563) % 268435456
				return
			end

			if upv6(upv10, upv11) then
				upv2 = upv2 - upv2 % 2 + 1
				upv3 = (573663 * upv3 + 79320421) % 268435456
				upv3 = (975739 * upv3 + 33848307) % 268435456
				return
			end

			upv12()

			if upv13 then
				upv2 = upv2 - upv2 % 2 + 1
				upv3 = (199587 * upv3 + 32249235) % 268435456
				return
			end

			upv3 = (473001 * upv3 + 98343969) % 268435456
			upv2 = (1 * upv2 + 70006136) % 268435456
		end

		upv3 = (41879 * upv3 + 148099645) % 268435456
		upv2 = (1 * upv2 + 219918018) % 268435456
		return
	end

	upv1()
	upv2 = (1 * upv2 + 115668996) % 268435456
	upv3 = (905471 * upv3 + 44846665) % 268435456
end), 1)

ScreenGui:Destroy()
fn3(n8, 4)
fn3(n9, 4)
local ok2 = n2
local n10 = 419537001

local v25 = coroutine.wrap(function()
	coroutine.yield(upv1)
	coroutine.yield(upv2)
	upv3(182988734, 4)
	upv4 = 487094721
	upv5()
end)

if fn8(v25(), 1428596642) then
	fn2(n6 - 2220853979, 209)
else
	fn3(182988734, 4)
	fn6()
end

if fn8(v25(), n10) then
	fn2(403207354, 121)
else
	fn3(182988734, 4)
	fn6()
	bit32.bor(n6, n7)
	n6 = 2624061333
end

local thread = coroutine.create(wait)
coroutine.resume(thread, 0)
local v26 = coroutine.status(thread)
fn8("suspended", v26)

if not nil then
	fn3(182988734, 4)
	fn6()
end

pcall(coroutine.close, thread)

spawn(function()
	upv1 = coroutine.running()
	upv2(0)
	upv3 = true
	upv4(182988734, 4)
	upv5 = 487094721
	upv6()
end)

local flag = not pcall(coroutine.close, nil)

if not nil then
	fn3(182988734, 4)
	fn6()
end

local close = coroutine.close

local v27 = spawn(function()
	coroutine.yield()
	upv1(182988734, 4)
	upv2 = 487094721
	upv3()
end)

close(v27)
local close2 = coroutine.close
local v28 = defer(fn7)
close2(v28)
local n11 = n7 + v24
local n12 = bit32.band(v24, n11)
local close3 = coroutine.close
local v29 = delay(122, fn7)
close3(v29)

local function fn17(arg)
	return (upv1(arg + 1, "f"))
end

local function fn18(arg, ...)
	local v30 = upv7

	if upv8 + 392552474 == 285922069 then
		upv8 = bit32.bxor(upv8, 634343207)
	end

	if v30[not arg] then
		local ok3, result3 = xpcall(arg, function()
			if not upv5(upv1(1), upv2) then
				upv6(182988734, 4)
				upv7 = 487094721
				upv8()
			end

			local v31 = upv5

			if not upv5(upv1(2), upv3) then
				upv6(182988734, 4)
				upv7 = 487094721
				upv8()
			end

			error("devirt: buffer.readu8 failed: offset 349078845..349078846 out of range 155434 (at 205:1)")
		end, ...)

		if upv7[not ok3] then
			upv4(182988734, 4)
			upv5 = 487094721
			upv6()
		end

		if upv3(result3, "error in error handling") then
			upv4(182988734, 4)
			upv5 = 487094721
			upv6()
		end

		if upv7[not string.find(result3, ":(%d%d*)[^%w%W]*[\r\n:][^%a%A]?")] then
			error("devirt: kstack depth 9 exceeds limit (at 204:38)")
		end

		if upv7[not string.match(result3, "[%:]([0-9]+)[\r%:\n]")] then
			upv4(182988734, 4)
			upv5 = 487094721
			upv6()
		end

		return
	end
end

fn18(getfenv, -21869)
fn18(setfenv, -4106)
fn18(getmetatable)
fn18(setmetatable)
fn18(tonumber)
fn18(tostring)
fn18(rawset)
fn18(rawget)
fn18(assert)
fn18(type)
fn18(next)
fn18(typeof)
fn18(string.gmatch)
fn18(string.format)
fn18(string.match)
fn18(string.find)
fn18(string.byte)
fn18(string.gsub)
fn18(string.sub)
fn18(string.rep)
fn18(string.char, nil)
fn18(string.unpack)
fn18(string.pack)
fn18(table.concat)
fn18(table.insert)
fn18(table.clear)
fn18(table.create, nil)
fn18(table.move)
fn18(bit32.bor, nil)
fn18(bit32.bxor, nil)
fn18(bit32.band, nil)
fn18(bit32.bnot)
fn18(bit32.lshift)
fn18(bit32.rshift)
local n13 = n11 + 1608808978
fn18(bit32.rrotate)
fn18(bit32.lrotate)
local v30 = bit32.lshift(n6, 11)
fn18(bit32.countlz)
fn18(bit32.countrz)
fn18(buffer.len)
fn18(buffer.fill)
fn18(buffer.copy)
fn18(buffer.create, nil)
fn18(buffer.tostring)
fn18(buffer.fromstring)
fn18(buffer.readstring)
fn18(buffer.writestring)
fn18(buffer.readi8)
fn18(buffer.readu8)
fn18(buffer.readi16)
fn18(buffer.readu16)
fn18(buffer.readi32)
fn18(buffer.readu32)
fn18(buffer.readf32)
fn18(buffer.readf64)
fn18(buffer.writei8)
fn18(buffer.writeu8)
fn18(buffer.writei16)
fn18(buffer.writeu16)
fn18(buffer.writei32)
fn18(buffer.writeu32)
fn18(buffer.writef32)
fn18(buffer.writef64)
fn18(buffer.readbits)
fn18(buffer.writebits)
fn18(coroutine.create)
fn18(coroutine.status)
fn18(coroutine.close)
fn18(coroutine.resume)
fn18(coroutine.wrap)
fn18(cancel)
fn18(spawn)
fn18(defer)
fn18(delay)
fn18(wait, {})
fn18(unpack)
local n14 = bit32.band(v30, n13)
fn18(info)
fn18(v15)
fn12(379056372, new, "new")
fn18(new, nil)
fn12(379056372, new2, "new")
fn12(379056372, new3, "new")
fn12(379056372, color, "new")
fn12(379056372, rect, "new")
local fromAxis = v11.FromAxis
fn12(379056372, fromAxis, "FromAxis")
fn18(fromAxis, nil)
local v31 = fromAxis(Enum.Axis.Z)
local n15 = v11.FromNormalId(Enum.NormalId.Back)
local kind = type(v31)
local kind2 = type(n15)
fn2(n12 - 2012711750, kind == "vector" and 149 or 254)
local n16 = n13 + n12
fn2(403207354, kind2 == "vector" and 127 or 190)
local z = n15.Z
fn3(v31.Z * 2101097201, 4)
fn3(z * 1 * 2512866526, 4)

if fn8("vector", kind) then
	fn2(403207354, 88)
else
	local v32 = bit32.rshift(n12, 29)
	fn3(182988734, 4)
	fn6()
	n12 = v32 + 2415919100
end

if fn8("vector", kind2) then
	fn2(n12 - 2012711750, 111)
else
	fn3(182988734, 4)
	fn6()
end

fn2(403207354, v31.X == 0 and 255 or 66)
fn2(403207354, v31.Y == 0 and 68 or 143)
local n17 = v31.Z == 1 and 109

if not n17 then
	n14 = n14 - 2474232537 - 1820734759
	n17 = 88
end

local exitTo = nil
local v32, v33

repeat
	local v34, v35, v36, v37, v38, v39, v40, v41, v42, v43
	local v44, v45, v46, v47, v48, v49, v50, v51, ScreenGui2, v52
	local n18, n19

	do
		fn2(n12 - 2012711750, n17)
		fn2(n14 + 64484538, n15.X == 0 and 4 or 8)
		fn2(403207354, n15.Y == 0 and 166 or 157)
		fn2(403207354, n15.Z == 1 and 88 or 101)
		fn12(379056372, udim2, "new")
		fn12(379056372, udim, "new")
		fn11(utf8, { [3831202165] = 1430860292, [290847878] = 378324704, [2383161010] = 1218046366 }, 297281973)
		local n20
		n20 = n16 + n12
		local tbl3
		tbl3 = { utf8.nfcnormalize("쫯턤꿮싅트퓎"):byte(1, -1) }
		local tbl4
		tbl4 = { utf8.nfdnormalize("큂섂턵겍훋쥗낝"):byte(1, -1) }
		local v53, v54, v55, v56, v57, v58, v59, v60, v61, v62

		do
			local v63 = tbl3[10]
			fn2(403207354, v63)
			local v64 = tbl4[27]
			fn2(403207354, v64)
			fn2(n12 + 2282255546, tbl3[1])
			fn2(n14 + 64484538, tbl4[54])
			v53 = tbl4[7]
			fn2(403207354, v53)
			v54 = tbl4[51]
			fn2(n12 + 2282255546, v54)
			v55 = tbl4[61]
			fn2(n14 - 4230482758, v55)
			v56 = tbl4[11]
			fn2(403207354, v56)
			v57 = tbl4[15]
			fn2(n12 + 2282255546, v57)
			v58 = tbl3[2]
			fn2(n14 + 64484538, v58)
			v59 = tbl4[4]
			fn2(403207354, v59)
			local v65 = tbl4[43]
			v60 = bit32.bor(n12, v63)
			fn2(403207354, v65)
			fn2(n14 + 64484538, tbl4[39])
			fn2(403207354, tbl3[12])
			fn2(v60 - 2012711986, tbl4[9])
			v61 = v65
			local v66 = tbl4[34]
			fn2(n14 + 64484538, v66)
			v34 = tbl4[28]
			fn2(403207354, v34)
			v35 = tbl4[2]
			local v67 = table.pack(bit32.band(n14, 4294967295))
			local v68 = table.pack(bit32.band(v64, 4294967295))
			local v69 = table.pack(bit32.band(v67[1], 65535))
			local v70 = table.pack(bit32.rshift(v67[1], 16))
			local v71 = table.pack(bit32.band(v68[1], 65535))
			v62 = bit32.band(v69[1] * v71[1] + bit32.lshift(bit32.band(v69[1] * bit32.rshift(v68[1], 16) + v70[1] * v71[1], 65535), 16), 4294967295)
			fn2(v60 - 2012711986, v35)
			fn2(v62 - 2022542150, tbl4[22])
			v36 = v66
		end

		fn2(403207354, tbl4[16])
		v37 = tbl3[4]
		fn2(v60 - 2012711986, v37)
		v38 = tbl4[38]
		fn2(v62 - 2022542150, v38)
		v39 = tbl3[7]
		fn2(403207354, v39)
		v40 = tbl4[29]
		fn2(v60 - 2012711986, v40)
		v41 = tbl4[53]
		fn2(v62 + 2272425146, v41)
		v42 = tbl4[52]
		fn2(403207354, v42)
		v43 = tbl4[48]
		fn2(v60 - 2012711986, v43)
		v44 = tbl3[11]
		fn2(v62 - 2022542150, v44)
		fn2(403207354, tbl4[31])
		v45 = tbl3[9]
		fn2(v60 + 2282255310, v45)
		fn2(403207354, tbl4[49])
		v46 = tbl3[3]
		fn2(403207354, v46)
		v47 = tbl4[13]
		fn2(403207354, v47)
		fn2(403207354, tbl4[35])
		v48 = tbl4[63]
		fn2(403207354, v48)
		v49 = tbl4[30]
		fn2(403207354, v49)
		v50 = tbl4[17]
		fn2(403207354, v50)
		v51 = tbl4[50]
		fn2(403207354, v51)
		fn2(403207354, tbl4[6])
		fn2(403207354, tbl4[42])
		fn2(403207354, tbl3[17])
		fn2(403207354, tbl4[62])
		fn2(403207354, tbl4[3])
		fn2(403207354, tbl4[57])
		fn2(403207354, tbl3[15])
		fn2(403207354, tbl4[47])
		local v63
		v63 = v53
		fn2(403207354, tbl4[1])
		fn2(403207354, tbl3[14])
		fn2(403207354, tbl3[5])
		fn2(403207354, tbl4[23])
		fn2(403207354, tbl4[25])
		fn2(403207354, tbl4[60])
		fn2(403207354, tbl4[18])
		local n21
		n21 = n20 + v54
		fn2(403207354, tbl4[24])
		fn2(403207354, tbl4[45])
		fn2(403207354, tbl4[12])
		fn2(403207354, tbl3[16])
		fn2(403207354, tbl4[5])
		fn2(403207354, tbl4[41])
		fn2(403207354, tbl4[14])
		fn2(403207354, tbl4[37])
		fn2(403207354, tbl4[56])
		fn2(403207354, tbl4[58])
		fn2(403207354, tbl3[6])
		fn2(403207354, tbl4[33])
		fn2(403207354, tbl4[26])
		fn2(403207354, tbl4[8])
		fn2(403207354, tbl4[55])
		fn2(403207354, tbl4[44])
		fn2(403207354, tbl3[8])
		local n22

		do
			local v64 = tbl4[20]
			fn2(403207354, v64)
			n22 = v62 - v55
			fn2(403207354, tbl4[40])
			local v65 = v64
		end

		fn2(403207354, tbl3[13])
		fn2(403207354, tbl4[10])
		fn2(403207354, tbl3[18])
		fn2(403207354, tbl4[59])
		fn2(403207354, tbl4[36])
		fn2(403207354, tbl4[21])
		fn2(403207354, tbl4[19])
		fn2(403207354, tbl4[46])
		fn2(403207354, tbl4[32])
		fn12(379056372, new4, "new")
		fn18(new4, nil)
		ScreenGui2 = new("ScreenGui")
		local n23

		do
			local Frame2 = new("Frame")
			n23 = n21 + v56
			Frame2.Position = udim2(0, 0, 0, 0)
			Frame2.Size = udim2(0, 224, 0, 268)
			Frame2.Parent = ScreenGui2
			local Path2D2 = new("Path2D")
			Path2D2.Parent = Frame2
			v52 = Path2D2
		end

		do
			local setControlPoints = v52.SetControlPoints
			local tbl5 = {}
			local v64 = new4(udim2(0, 6, 0.375, -1), udim2(0, 0, 0, 0), udim2(-0.125, 6, 0, -2))
			local v65 = new4(udim2(0.5, -9, 0.5, -2), udim2(0, -4, -0.0625, -7), udim2(0, -1, 0, -7))
			local v66 = new4(udim2(0, 9, 0, 0), udim2(0, 3, -0.125, 5), udim2(0, 6, 0, 1))
			local v67 = udim2(0, 0, 0, 9)
			local v68 = udim2(-0.0625, -4, 0, -8)
			tbl5[1] = v64
			tbl5[2] = v65
			tbl5[3] = v66

			do
				local values = table.pack(new4(v67, v68, udim2(0, 2, 0, 0)))
				table.move(values, 1, values.n, 4, tbl5)
			end

			setControlPoints(v52, tbl5)
		end

		do
			local length = v52:GetLength()
			local unpack_ = string.unpack
			local pack = string.pack
			bit32.band(length - length % 1, 536870911)
			local v64 = unpack_("<I4", pack(">f", length))
			local v65 = bit32.bor(n22, v57)
			fn3(v64, 4)
		end

		local n24

		do
			local positionOnCurve = v52:GetPositionOnCurve(0.76923078298568726)
			local unpack_ = string.unpack
			local pack = string.pack
			local scale = positionOnCurve.X.Scale
			bit32.band(scale - scale % 1, 536870911)
			n24 = v63 * v58
			fn3(unpack_("<I4", pack(">f", scale)), 4)
			local unpack_2 = string.unpack
			local pack2 = string.pack
			local scale2 = positionOnCurve.Y.Scale
			bit32.band(scale2 - scale2 % 1, 536870911)
			fn3(unpack_2(">I4", pack2("<f", scale2)), 4)
		end

		do
			local positionOnCurve = v52:GetPositionOnCurve(0.55555558204650879)
			local unpack_ = string.unpack
			local pack = string.pack
			local scale = positionOnCurve.X.Scale
			bit32.band(scale - scale % 1, 536870911)
			fn3(unpack_(">I4", pack(">f", scale)), 4)
			local unpack_2 = string.unpack
			local pack2 = string.pack
			local scale2 = positionOnCurve.Y.Scale
			bit32.band(scale2 - scale2 % 1, 536870911)
			fn3(unpack_2(">I4", pack2("<f", scale2)), 4)
		end

		do
			local positionOnCurve = v52:GetPositionOnCurve(0.40000000596046448)
			local unpack_ = string.unpack
			local pack = string.pack
			local scale = positionOnCurve.X.Scale
			bit32.band(scale - scale % 1, 536870911)
			fn3(unpack_("<I4", pack("<f", scale)), 4)
			local unpack_2 = string.unpack
			local pack2 = string.pack
			local scale2 = positionOnCurve.Y.Scale
			bit32.band(scale2 - scale2 % 1, 536870911)
			fn3(unpack_2("<I4", pack2("<f", scale2)), 4)
		end

		do
			local tangentOnCurve = v52:GetTangentOnCurve(0.1111111119389534)
			local unpack_ = string.unpack
			local pack = string.pack
			local v64 = bit32.bor(n24, v59)
			local x = tangentOnCurve.X
			bit32.band(x - x % 1, 536870911)
			fn3(unpack_("<I4", pack("<f", x)), 4)
			local unpack_2 = string.unpack
			local pack2 = string.pack
			local y = tangentOnCurve.Y
			bit32.band(y - y % 1, 536870911)
			fn3(unpack_2("<I4", pack2("<f", y)), 4)
		end

		do
			local tangentOnCurve = v52:GetTangentOnCurve(0.625)
			local unpack_ = string.unpack
			local pack = string.pack
			local x = tangentOnCurve.X
			bit32.band(x - x % 1, 536870911)
			fn3(unpack_("<I4", pack("<f", x)), 4)
			local unpack_2 = string.unpack
			local pack2 = string.pack
			local y = tangentOnCurve.Y
			n18 = n23 + v61
			bit32.band(y - y % 1, 536870911)
			fn3(unpack_2("<I4", pack2(">f", y)), 4)
		end

		do
			local tangentOnCurve = v52:GetTangentOnCurve(0.40000000596046448)
			local unpack_ = string.unpack
			local pack = string.pack
			local x = tangentOnCurve.X
			bit32.band(x - x % 1, 536870911)
			fn3(unpack_(">I4", pack(">f", x)), 4)
			local unpack_2 = string.unpack
			local pack2 = string.pack
			local y = tangentOnCurve.Y
			bit32.band(y - y % 1, 536870911)
			fn3(unpack_2(">I4", pack2("<f", y)), 4)
		end

		do
			local positionOnCurveArcLength = v52:GetPositionOnCurveArcLength(0.80000001192092896)
			local unpack_ = string.unpack
			local pack = string.pack
			local scale = positionOnCurveArcLength.X.Scale
			bit32.band(scale - scale % 1, 536870911)
			fn3(unpack_("<I4", pack(">f", scale)), 4)
			local unpack_2 = string.unpack
			local pack2 = string.pack
			local scale2 = positionOnCurveArcLength.Y.Scale
			bit32.band(scale2 - scale2 % 1, 536870911)
			fn3(unpack_2("<I4", pack2("<f", scale2)), 4)
		end

		do
			local positionOnCurveArcLength = v52:GetPositionOnCurveArcLength(0.076923079788684845)
			local unpack_ = string.unpack
			local pack = string.pack
			local scale = positionOnCurveArcLength.X.Scale
			bit32.band(scale - scale % 1, 536870911)
			fn3(unpack_(">I4", pack(">f", scale)), 4)
			local unpack_2 = string.unpack
			local pack2 = string.pack
			local scale2 = positionOnCurveArcLength.Y.Scale
			bit32.band(scale2 - scale2 % 1, 536870911)
			fn3(unpack_2("<I4", pack2(">f", scale2)), 4)
		end

		do
			local positionOnCurveArcLength = v52:GetPositionOnCurveArcLength(0.66666668653488159)
			local unpack_ = string.unpack
			local pack = string.pack
			local scale = positionOnCurveArcLength.X.Scale
			bit32.band(scale - scale % 1, 536870911)
			fn3(unpack_("<I4", pack("<f", scale)), 4)
			local unpack_2 = string.unpack
			local pack2 = string.pack
			local scale2 = positionOnCurveArcLength.Y.Scale
			bit32.band(scale2 - scale2 % 1, 536870911)
			fn3(unpack_2("<I4", pack2(">f", scale2)), 4)
		end

		do
			local tangentOnCurveArcLength = v52:GetTangentOnCurveArcLength(0.066666670143604279)
			local unpack_ = string.unpack
			local pack = string.pack
			n19 = 2425749416
			local x = tangentOnCurveArcLength.X
			bit32.band(x - x % 1, 536870911)
			fn3(unpack_("<I4", pack("<f", x)), 4)
			local unpack_2 = string.unpack
			local pack2 = string.pack
			local y = tangentOnCurveArcLength.Y
			bit32.band(y - y % 1, 536870911)
			fn3(unpack_2("<I4", pack2("<f", y)), 4)
		end
	end

	do
		local tangentOnCurveArcLength = v52:GetTangentOnCurveArcLength(0.25)
		local unpack_ = string.unpack
		local pack = string.pack
		local x = tangentOnCurveArcLength.X
		bit32.band(x - x % 1, 536870911)
		fn3(unpack_(">I4", pack("<f", x)), 4)
		local unpack_2 = string.unpack
		local pack2 = string.pack
		local y = tangentOnCurveArcLength.Y
		bit32.band(y - y % 1, 536870911)
		fn3(unpack_2(">I4", pack2(">f", y)), 4)
	end

	local n20

	do
		local tangentOnCurveArcLength = v52:GetTangentOnCurveArcLength(0.81818181276321411)
		local unpack_ = string.unpack
		local pack = string.pack
		local x = tangentOnCurveArcLength.X
		bit32.band(x - x % 1, 536870911)
		n20 = n18 + v36
		fn3(unpack_("<I4", pack("<f", x)), 4)
		local unpack_2 = string.unpack
		local pack2 = string.pack
		local y = tangentOnCurveArcLength.Y
		bit32.band(y - y % 1, 536870911)
		fn3(unpack_2("<I4", pack2("<f", y)), 4)
	end

	ScreenGui2:Destroy()
	fn11(math, { [713667139] = 178503667, [3180749809] = 1705094475, [708263661] = 1364906980 }, 297281973)

	fn11(result, {
		[2551599068] = 31878052,
		[865613683] = 1511824326,
		[2575626440] = 2009430848,
		[121962415] = 1430517162,
		[1823063024] = 461134189,
	}, 297281973)

	local v53
	v53 = v34
	fn11(fn, { [1912786342] = 1473614797, [3276627379] = 1050415593 }, 297281973)
	local v54
	v54 = game
	local fn19, n21, v55

	do
		local v56 = workspace

		fn19 = function(arg, arg2, arg3)
			local v57 = nil
			local kind3 = type(arg)
			upv3("userdata", kind3)

			if not nil then
				upv4(182988734, 4)
				upv5 = 487094721
				upv6()
			end

			local kind4 = typeof(arg)
			upv3("Instance", kind4)

			if not nil then
				upv4(182988734, 4)
				upv5 = 487094721
				upv6()
			end

			local parent = arg.Parent
			local parent2 = arg.Parent

			if upv7[not parent] then
				upv3(parent, parent2)

				if not nil then
					upv4(182988734, 4)
					upv5 = 487094721
					upv6()
				end
			end

			local name = arg.Name
			local name2 = arg.Name
			local kind5 = type(name)
			upv3("string", kind5)
			local n22

			if not nil then
				upv4(182988734, 4)
				upv5 = 487094721
				upv6()
				n22 = 132295411
			end

			upv3(name, name2)

			if not nil then
				upv4(182988734, 4)
				upv5 = 487094721
				upv6()
			end

			upv3(#name, #name2)

			if not nil then
				upv4(182988734, 4)
				upv5 = 487094721
				upv6()
			end

			upv3(tostring(arg), name)
			local n23

			if not nil then
				local v58 = upv4
				local v59 = bit32.bor(nil, arg3)
				v58(182988734, 4)
				upv5 = 487094721
				upv6()
				n23 = v59 - 205619218
			end

			upv3(arg2, arg.ClassName)

			if not nil then
				upv4(182988734, 4)
				upv5 = 487094721
				upv6()
				arg3 = arg3 + n22 - 132295411
			end

			local childAdded = arg.ChildAdded
			upv3(childAdded, arg.ChildAdded)

			if nil then
				upv4(182988734, 4)
				upv5 = 487094721
				upv6()
			end

			if not nil then
				upv4(182988734, 4)
				upv5 = 487094721
				upv6()
			end

			local connect = childAdded.Connect
			local connect2 = childAdded.Connect
			local v58 = upv1
			local v59 = table.pack(bit32.band(n22, 4294967295))
			local v60 = table.pack(bit32.band(arg3, 4294967295))
			local v61 = table.pack(bit32.band(v59[1], 65535))
			local v62 = table.pack(bit32.rshift(v59[1], 16))
			local v63 = table.pack(bit32.band(v60[1], 65535))
			local v64 = bit32.band(v61[1] * v63[1] + bit32.lshift(bit32.band(v61[1] * bit32.rshift(v60[1], 16) + v62[1] * v63[1], 65535), 16), 4294967295)
			local connect3 = v58(379056372, connect, "Connect")
			local v65 = upv1(379056372, connect2, "Connect")
			upv3(connect, connect2)

			if nil then
				upv4(182988734, 4)
				upv5 = 487094721
				upv6()
				arg3 = arg3 + v65 - 526294355
			end

			local flag2 = false
			local attributeChanged = arg.AttributeChanged
			local v66 = attributeChanged
			local connect4 = attributeChanged.Connect

			local function fn20()
				bit32.bxor(upv2, 186782811)
				local flag3

				if nil then
					flag3 = true
					upv2 = bit32.bxor(upv2, 4172294717)
				else
					flag3 = true
				end

				upv1 = flag3
			end

			local v67 = connect4(v66, fn20)

			if nil then
				upv4(182988734, 4)
				upv5 = 487094721
				upv6()
			end

			if not nil then
				upv4(182988734, 4)
				upv5 = 487094721
				upv6()
			end

			local disconnect = v67.Disconnect
			local v68 = upv1
			v68(n23 + 59472719, disconnect, "Disconnect")
			upv2(disconnect, nil)
			disconnect(v67)

			if nil then
				upv4(182988734, 4)
				upv5 = 487094721
				upv6()
			end

			upv1(379056372, childAdded.Wait, "Wait")
			local create = coroutine.create

			local function fn21()
				local v69 = upv1
				bit32.bxor(upv3, 254982848)

				if nil then
					upv3 = bit32.bxor(upv3, 711113835)
				end

				return (v69(upv2))
			end

			bit32.bxor(bit32.bxor(connect3, 382423981), 352386853)
			local v69 = create(fn21)

			local v70, v71 = coroutine.resume(v69)
			;(nil).n = 113 + (nil).n - 1

			table.move(nil, 1, (nil).n, 113, nil)
			;(nil)[1] = nil
			;(nil)[2] = nil
			;(nil)[3] = nil
			;(nil)[4] = nil
			;(nil)[5] = nil
			;(nil)[6] = nil
			;(nil)[7] = nil
			;(nil)[8] = nil
			;(nil)[9] = nil
			;(nil)[10] = nil
			;(nil)[11] = nil
			;(nil)[12] = nil
			;(nil)[13] = nil
			;(nil)[14] = nil
			;(nil)[15] = nil
			;(nil)[16] = nil
			;(nil)[17] = nil
			;(nil)[18] = nil
			;(nil)[19] = nil
			;(nil)[20] = nil
			;(nil)[21] = nil
			;(nil)[22] = nil
			;(nil)[23] = nil
			;(nil)[24] = nil
			;(nil)[25] = nil
			;(nil)[26] = nil
			;(nil)[27] = nil
			;(nil)[28] = nil
			;(nil)[29] = nil
			;(nil)[30] = "slnaf" + arg
			;(nil)[31] = nil
			;(nil)[32] = nil
			;(nil)[33] = nil
			;(nil)[34] = nil
			;(nil)[35] = nil
			;(nil)[36] = nil
			;(nil)[37] = nil
			;(nil)[38] = nil
			;(nil)[39] = nil
			;(nil)[40] = nil
			;(nil)[41] = nil
			;(nil)[42] = nil
			;(nil)[43] = nil
			;(nil)[44] = nil
			;(nil)[45] = nil
			;(nil)[46] = nil
			;(nil)[47] = nil
			;(nil)[48] = nil
			;(nil)[49] = nil
			;(nil)[50] = nil
			;(nil)[51] = nil
			;(nil)[52] = nil
			;(nil)[53] = nil
			;(nil)[54] = nil
			;(nil)[55] = nil
			;(nil)[56] = nil
			;(nil)[57] = nil
			;(nil)[58] = nil
			;(nil)[59] = nil
			;(nil)[60] = nil
			;(nil)[61] = nil
			;(nil)[62] = nil
			;(nil)[63] = nil
			;(nil)[64] = nil
			;(nil)[65] = nil
			;(nil)[66] = nil
			;(nil)[67] = nil
			;(nil)[68] = nil
			;(nil)[69] = nil
			;(nil)[70] = nil
			;(nil)[71] = nil
			;(nil)[72] = nil
			;(nil)[73] = nil
			;(nil)[74] = nil
			;(nil)[75] = nil
			;(nil)[76] = nil
			;(nil)[77] = nil
			;(nil)[78] = nil
			;(nil)[79] = nil
			;(nil)[80] = nil
			;(nil)[81] = nil
			;(nil)[82] = nil
			;(nil)[83] = nil
			;(nil)[84] = nil
			;(nil)[85] = nil
			;(nil)[86] = nil
			;(nil)[87] = nil
			;(nil)[88] = nil
			;(nil)[89] = nil
			;(nil)[90] = nil
			;(nil)[91] = nil
			;(nil)[92] = nil
			;(nil)[93] = nil
			;(nil)[94] = nil
			;(nil)[95] = nil
			;(nil)[96] = nil
			;(nil)[97] = nil
			;(nil)[98] = nil
			;(nil)[99] = nil
			;(nil)[100] = nil
			;(nil)[101] = nil
			;(nil)[102] = nil
			;(nil)[103] = nil
			;(nil)[104] = nil
			;(nil)[105] = nil
			;(nil)[106] = nil
			;(nil)[107] = nil
			;(nil)[108] = nil
			;(nil)[109] = nil
			;(nil)[110] = nil
			;(nil)[111] = nil
			;(nil)[112] = nil
			local v72 = (nil)(table.unpack(nil, 1, (nil).n))
			local v73 = v68

			if nil then
				upv4(182988734, 4)
				upv5 = 487094721
				upv6()
			end

			if not nil then
				upv4(182988734, 4)
				upv5 = 487094721
				upv6()
			end

			local disconnect2 = v73.Disconnect
			local v74 = upv1
			v74(n23 + 59472719, disconnect2, "Disconnect")
			upv2(disconnect2, nil)
			disconnect2(v73)

			if nil then
				upv4(182988734, 4)
				upv5 = 487094721
				upv6()
			end

			upv1(379056372, childAdded.Wait, "Wait")
			local create2 = coroutine.create

			local function fn22()
				local v75 = upv1
				bit32.bxor(upv3, 254982848)

				if nil then
					upv3 = bit32.bxor(upv3, 711113835)
				end

				return (v75(upv2))
			end

			bit32.bxor(bit32.bxor(connect3, 382423981), 352386853)
			local v75 = create2(fn22)

			local v76, v77 = coroutine.resume(v75)
			;(nil).n = 113 + (nil).n - 1

			table.move(nil, 1, (nil).n, 113, nil)
			;(nil)[1] = nil
			;(nil)[2] = nil
			;(nil)[3] = nil
			;(nil)[4] = nil
			;(nil)[5] = nil
			;(nil)[6] = nil
			;(nil)[7] = nil
			;(nil)[8] = nil
			;(nil)[9] = nil
			;(nil)[10] = nil
			;(nil)[11] = nil
			;(nil)[12] = nil
			;(nil)[13] = nil
			;(nil)[14] = nil
			;(nil)[15] = nil
			;(nil)[16] = nil
			;(nil)[17] = nil
			;(nil)[18] = nil
			;(nil)[19] = nil
			;(nil)[20] = nil
			;(nil)[21] = nil
			;(nil)[22] = nil
			;(nil)[23] = nil
			;(nil)[24] = nil
			;(nil)[25] = nil
			;(nil)[26] = nil
			;(nil)[27] = nil
			;(nil)[28] = nil
			;(nil)[29] = nil
			;(nil)[30] = "slnaf" + arg
			;(nil)[31] = nil
			;(nil)[32] = nil
			;(nil)[33] = nil
			;(nil)[34] = nil
			;(nil)[35] = nil
			;(nil)[36] = nil
			;(nil)[37] = nil
			;(nil)[38] = nil
			;(nil)[39] = nil
			;(nil)[40] = nil
			;(nil)[41] = nil
			;(nil)[42] = nil
			;(nil)[43] = nil
			;(nil)[44] = nil
			;(nil)[45] = nil
			;(nil)[46] = nil
			;(nil)[47] = nil
			;(nil)[48] = nil
			;(nil)[49] = nil
			;(nil)[50] = nil
			;(nil)[51] = nil
			;(nil)[52] = nil
			;(nil)[53] = nil
			;(nil)[54] = nil
			;(nil)[55] = nil
			;(nil)[56] = nil
			;(nil)[57] = nil
			;(nil)[58] = nil
			;(nil)[59] = nil
			;(nil)[60] = nil
			;(nil)[61] = nil
			;(nil)[62] = nil
			;(nil)[63] = nil
			;(nil)[64] = nil
			;(nil)[65] = nil
			;(nil)[66] = nil
			;(nil)[67] = nil
			;(nil)[68] = nil
			;(nil)[69] = nil
			;(nil)[70] = nil
			;(nil)[71] = nil
			;(nil)[72] = nil
			;(nil)[73] = nil
			;(nil)[74] = nil
			;(nil)[75] = nil
			;(nil)[76] = nil
			;(nil)[77] = nil
			;(nil)[78] = nil
			;(nil)[79] = nil
			;(nil)[80] = nil
			;(nil)[81] = nil
			;(nil)[82] = nil
			;(nil)[83] = nil
			;(nil)[84] = nil
			;(nil)[85] = nil
			;(nil)[86] = nil
			;(nil)[87] = nil
			;(nil)[88] = nil
			;(nil)[89] = nil
			;(nil)[90] = nil
			;(nil)[91] = nil
			;(nil)[92] = nil
			;(nil)[93] = nil
			;(nil)[94] = nil
			;(nil)[95] = nil
			;(nil)[96] = nil
			;(nil)[97] = nil
			;(nil)[98] = nil
			;(nil)[99] = nil
			;(nil)[100] = nil
			;(nil)[101] = nil
			;(nil)[102] = nil
			;(nil)[103] = nil
			;(nil)[104] = nil
			;(nil)[105] = nil
			;(nil)[106] = nil
			;(nil)[107] = nil
			;(nil)[108] = nil
			;(nil)[109] = nil
			;(nil)[110] = nil
			;(nil)[111] = nil
			;(nil)[112] = nil
			local v78 = v72(table.unpack(nil, 1, (nil).n))
			local v79 = v74

			if nil then
				upv4(182988734, 4)
				upv5 = 487094721
				upv6()
			end

			if not nil then
				upv4(182988734, 4)
				upv5 = 487094721
				upv6()
			end

			local disconnect3 = v79.Disconnect
			local v80 = upv1
			v80(n23 + 59472719, disconnect3, "Disconnect")
			upv2(disconnect3, nil)
			disconnect3(v79)

			if nil then
				upv4(182988734, 4)
				upv5 = 487094721
				upv6()
			end

			upv1(379056372, childAdded.Wait, "Wait")
			local create3 = coroutine.create

			local function fn23()
				local v81 = upv1
				bit32.bxor(upv3, 254982848)

				if nil then
					upv3 = bit32.bxor(upv3, 711113835)
				end

				return (v81(upv2))
			end

			bit32.bxor(bit32.bxor(connect3, 382423981), 352386853)
			local v81 = create3(fn23)

			local v82, v83 = coroutine.resume(v81)
			;(nil).n = 113 + (nil).n - 1

			table.move(nil, 1, (nil).n, 113, nil)
			;(nil)[1] = nil
			;(nil)[2] = nil
			;(nil)[3] = nil
			;(nil)[4] = nil
			;(nil)[5] = nil
			;(nil)[6] = nil
			;(nil)[7] = nil
			;(nil)[8] = nil
			;(nil)[9] = nil
			;(nil)[10] = nil
			;(nil)[11] = nil
			;(nil)[12] = nil
			;(nil)[13] = nil
			;(nil)[14] = nil
			;(nil)[15] = nil
			;(nil)[16] = nil
			;(nil)[17] = nil
			;(nil)[18] = nil
			;(nil)[19] = nil
			;(nil)[20] = nil
			;(nil)[21] = nil
			;(nil)[22] = nil
			;(nil)[23] = nil
			;(nil)[24] = nil
			;(nil)[25] = nil
			;(nil)[26] = nil
			;(nil)[27] = nil
			;(nil)[28] = nil
			;(nil)[29] = nil
			;(nil)[30] = "slnaf" + arg
			;(nil)[31] = nil
			;(nil)[32] = nil
			;(nil)[33] = nil
			;(nil)[34] = nil
			;(nil)[35] = nil
			;(nil)[36] = nil
			;(nil)[37] = nil
			;(nil)[38] = nil
			;(nil)[39] = nil
			;(nil)[40] = nil
			;(nil)[41] = nil
			;(nil)[42] = nil
			;(nil)[43] = nil
			;(nil)[44] = nil
			;(nil)[45] = nil
			;(nil)[46] = nil
			;(nil)[47] = nil
			;(nil)[48] = nil
			;(nil)[49] = nil
			;(nil)[50] = nil
			;(nil)[51] = nil
			;(nil)[52] = nil
			;(nil)[53] = nil
			;(nil)[54] = nil
			;(nil)[55] = nil
			;(nil)[56] = nil
			;(nil)[57] = nil
			;(nil)[58] = nil
			;(nil)[59] = nil
			;(nil)[60] = nil
			;(nil)[61] = nil
			;(nil)[62] = nil
			;(nil)[63] = nil
			;(nil)[64] = nil
			;(nil)[65] = nil
			;(nil)[66] = nil
			;(nil)[67] = nil
			;(nil)[68] = nil
			;(nil)[69] = nil
			;(nil)[70] = nil
			;(nil)[71] = nil
			;(nil)[72] = nil
			;(nil)[73] = nil
			;(nil)[74] = nil
			;(nil)[75] = nil
			;(nil)[76] = nil
			;(nil)[77] = nil
			;(nil)[78] = nil
			;(nil)[79] = nil
			;(nil)[80] = nil
			;(nil)[81] = nil
			;(nil)[82] = nil
			;(nil)[83] = nil
			;(nil)[84] = nil
			;(nil)[85] = nil
			;(nil)[86] = nil
			;(nil)[87] = nil
			;(nil)[88] = nil
			;(nil)[89] = nil
			;(nil)[90] = nil
			;(nil)[91] = nil
			;(nil)[92] = nil
			;(nil)[93] = nil
			;(nil)[94] = nil
			;(nil)[95] = nil
			;(nil)[96] = nil
			;(nil)[97] = nil
			;(nil)[98] = nil
			;(nil)[99] = nil
			;(nil)[100] = nil
			;(nil)[101] = nil
			;(nil)[102] = nil
			;(nil)[103] = nil
			;(nil)[104] = nil
			;(nil)[105] = nil
			;(nil)[106] = nil
			;(nil)[107] = nil
			;(nil)[108] = nil
			;(nil)[109] = nil
			;(nil)[110] = nil
			;(nil)[111] = nil
			;(nil)[112] = nil
			local v84 = v78(table.unpack(nil, 1, (nil).n))
			local v85 = v80

			if nil then
				upv4(182988734, 4)
				upv5 = 487094721
				upv6()
			end

			if not nil then
				upv4(182988734, 4)
				upv5 = 487094721
				upv6()
			end

			local disconnect4 = v85.Disconnect
			local v86 = upv1
			v86(n23 + 59472719, disconnect4, "Disconnect")
			upv2(disconnect4, nil)
			disconnect4(v85)

			if nil then
				upv4(182988734, 4)
				upv5 = 487094721
				upv6()
			end

			upv1(379056372, childAdded.Wait, "Wait")
			local create4 = coroutine.create

			local function fn24()
				local v87 = upv1
				bit32.bxor(upv3, 254982848)

				if nil then
					upv3 = bit32.bxor(upv3, 711113835)
				end

				return (v87(upv2))
			end

			bit32.bxor(bit32.bxor(connect3, 382423981), 352386853)
			local v87 = create4(fn24)

			local v88, v89 = coroutine.resume(v87)
			;(nil).n = 113 + (nil).n - 1

			table.move(nil, 1, (nil).n, 113, nil)
			;(nil)[1] = nil
			;(nil)[2] = nil
			;(nil)[3] = nil
			;(nil)[4] = nil
			;(nil)[5] = nil
			;(nil)[6] = nil
			;(nil)[7] = nil
			;(nil)[8] = nil
			;(nil)[9] = nil
			;(nil)[10] = nil
			;(nil)[11] = nil
			;(nil)[12] = nil
			;(nil)[13] = nil
			;(nil)[14] = nil
			;(nil)[15] = nil
			;(nil)[16] = nil
			;(nil)[17] = nil
			;(nil)[18] = nil
			;(nil)[19] = nil
			;(nil)[20] = nil
			;(nil)[21] = nil
			;(nil)[22] = nil
			;(nil)[23] = nil
			;(nil)[24] = nil
			;(nil)[25] = nil
			;(nil)[26] = nil
			;(nil)[27] = nil
			;(nil)[28] = nil
			;(nil)[29] = nil
			;(nil)[30] = "slnaf" + arg
			;(nil)[31] = nil
			;(nil)[32] = nil
			;(nil)[33] = nil
			;(nil)[34] = nil
			;(nil)[35] = nil
			;(nil)[36] = nil
			;(nil)[37] = nil
			;(nil)[38] = nil
			;(nil)[39] = nil
			;(nil)[40] = nil
			;(nil)[41] = nil
			;(nil)[42] = nil
			;(nil)[43] = nil
			;(nil)[44] = nil
			;(nil)[45] = nil
			;(nil)[46] = nil
			;(nil)[47] = nil
			;(nil)[48] = nil
			;(nil)[49] = nil
			;(nil)[50] = nil
			;(nil)[51] = nil
			;(nil)[52] = nil
			;(nil)[53] = nil
			;(nil)[54] = nil
			;(nil)[55] = nil
			;(nil)[56] = nil
			;(nil)[57] = nil
			;(nil)[58] = nil
			;(nil)[59] = nil
			;(nil)[60] = nil
			;(nil)[61] = nil
			;(nil)[62] = nil
			;(nil)[63] = nil
			;(nil)[64] = nil
			;(nil)[65] = nil
			;(nil)[66] = nil
			;(nil)[67] = nil
			;(nil)[68] = nil
			;(nil)[69] = nil
			;(nil)[70] = nil
			;(nil)[71] = nil
			;(nil)[72] = nil
			;(nil)[73] = nil
			;(nil)[74] = nil
			;(nil)[75] = nil
			;(nil)[76] = nil
			;(nil)[77] = nil
			;(nil)[78] = nil
			;(nil)[79] = nil
			;(nil)[80] = nil
			;(nil)[81] = nil
			;(nil)[82] = nil
			;(nil)[83] = nil
			;(nil)[84] = nil
			;(nil)[85] = nil
			;(nil)[86] = nil
			;(nil)[87] = nil
			;(nil)[88] = nil
			;(nil)[89] = nil
			;(nil)[90] = nil
			;(nil)[91] = nil
			;(nil)[92] = nil
			;(nil)[93] = nil
			;(nil)[94] = nil
			;(nil)[95] = nil
			;(nil)[96] = nil
			;(nil)[97] = nil
			;(nil)[98] = nil
			;(nil)[99] = nil
			;(nil)[100] = nil
			;(nil)[101] = nil
			;(nil)[102] = nil
			;(nil)[103] = nil
			;(nil)[104] = nil
			;(nil)[105] = nil
			;(nil)[106] = nil
			;(nil)[107] = nil
			;(nil)[108] = nil
			;(nil)[109] = nil
			;(nil)[110] = nil
			;(nil)[111] = nil
			;(nil)[112] = nil
			local v90 = v84(table.unpack(nil, 1, (nil).n))
			local v91 = v86

			if nil then
				upv4(182988734, 4)
				upv5 = 487094721
				upv6()
			end

			if not nil then
				upv4(182988734, 4)
				upv5 = 487094721
				upv6()
			end

			local disconnect5 = v91.Disconnect
			local v92 = upv1
			v92(n23 + 59472719, disconnect5, "Disconnect")
			upv2(disconnect5, nil)
			disconnect5(v91)

			if nil then
				upv4(182988734, 4)
				upv5 = 487094721
				upv6()
			end

			upv1(379056372, childAdded.Wait, "Wait")
			local create5 = coroutine.create

			local function fn25()
				local v93 = upv1
				bit32.bxor(upv3, 254982848)

				if nil then
					upv3 = bit32.bxor(upv3, 711113835)
				end

				return (v93(upv2))
			end

			bit32.bxor(bit32.bxor(connect3, 382423981), 352386853)
			local v93 = create5(fn25)

			local v94, v95 = coroutine.resume(v93)
			;(nil).n = 113 + (nil).n - 1

			table.move(nil, 1, (nil).n, 113, nil)
			;(nil)[1] = nil
			;(nil)[2] = nil
			;(nil)[3] = nil
			;(nil)[4] = nil
			;(nil)[5] = nil
			;(nil)[6] = nil
			;(nil)[7] = nil
			;(nil)[8] = nil
			;(nil)[9] = nil
			;(nil)[10] = nil
			;(nil)[11] = nil
			;(nil)[12] = nil
			;(nil)[13] = nil
			;(nil)[14] = nil
			;(nil)[15] = nil
			;(nil)[16] = nil
			;(nil)[17] = nil
			;(nil)[18] = nil
			;(nil)[19] = nil
			;(nil)[20] = nil
			;(nil)[21] = nil
			;(nil)[22] = nil
			;(nil)[23] = nil
			;(nil)[24] = nil
			;(nil)[25] = nil
			;(nil)[26] = nil
			;(nil)[27] = nil
			;(nil)[28] = nil
			;(nil)[29] = nil
			;(nil)[30] = "slnaf" + arg
			;(nil)[31] = nil
			;(nil)[32] = nil
			;(nil)[33] = nil
			;(nil)[34] = nil
			;(nil)[35] = nil
			;(nil)[36] = nil
			;(nil)[37] = nil
			;(nil)[38] = nil
			;(nil)[39] = nil
			;(nil)[40] = nil
			;(nil)[41] = nil
			;(nil)[42] = nil
			;(nil)[43] = nil
			;(nil)[44] = nil
			;(nil)[45] = nil
			;(nil)[46] = nil
			;(nil)[47] = nil
			;(nil)[48] = nil
			;(nil)[49] = nil
			;(nil)[50] = nil
			;(nil)[51] = nil
			;(nil)[52] = nil
			;(nil)[53] = nil
			;(nil)[54] = nil
			;(nil)[55] = nil
			;(nil)[56] = nil
			;(nil)[57] = nil
			;(nil)[58] = nil
			;(nil)[59] = nil
			;(nil)[60] = nil
			;(nil)[61] = nil
			;(nil)[62] = nil
			;(nil)[63] = nil
			;(nil)[64] = nil
			;(nil)[65] = nil
			;(nil)[66] = nil
			;(nil)[67] = nil
			;(nil)[68] = nil
			;(nil)[69] = nil
			;(nil)[70] = nil
			;(nil)[71] = nil
			;(nil)[72] = nil
			;(nil)[73] = nil
			;(nil)[74] = nil
			;(nil)[75] = nil
			;(nil)[76] = nil
			;(nil)[77] = nil
			;(nil)[78] = nil
			;(nil)[79] = nil
			;(nil)[80] = nil
			;(nil)[81] = nil
			;(nil)[82] = nil
			;(nil)[83] = nil
			;(nil)[84] = nil
			;(nil)[85] = nil
			;(nil)[86] = nil
			;(nil)[87] = nil
			;(nil)[88] = nil
			;(nil)[89] = nil
			;(nil)[90] = nil
			;(nil)[91] = nil
			;(nil)[92] = nil
			;(nil)[93] = nil
			;(nil)[94] = nil
			;(nil)[95] = nil
			;(nil)[96] = nil
			;(nil)[97] = nil
			;(nil)[98] = nil
			;(nil)[99] = nil
			;(nil)[100] = nil
			;(nil)[101] = nil
			;(nil)[102] = nil
			;(nil)[103] = nil
			;(nil)[104] = nil
			;(nil)[105] = nil
			;(nil)[106] = nil
			;(nil)[107] = nil
			;(nil)[108] = nil
			;(nil)[109] = nil
			;(nil)[110] = nil
			;(nil)[111] = nil
			;(nil)[112] = nil
			local v96 = v90(table.unpack(nil, 1, (nil).n))
			local v97 = v92

			if nil then
				upv4(182988734, 4)
				upv5 = 487094721
				upv6()
			end

			if not nil then
				upv4(182988734, 4)
				upv5 = 487094721
				upv6()
			end

			local disconnect6 = v97.Disconnect
			local v98 = upv1
			v98(n23 + 59472719, disconnect6, "Disconnect")
			upv2(disconnect6, nil)
			disconnect6(v97)

			if nil then
				upv4(182988734, 4)
				upv5 = 487094721
				upv6()
			end

			upv1(379056372, childAdded.Wait, "Wait")
			local create6 = coroutine.create

			local function fn26()
				local v99 = upv1
				bit32.bxor(upv3, 254982848)

				if nil then
					upv3 = bit32.bxor(upv3, 711113835)
				end

				return (v99(upv2))
			end

			bit32.bxor(bit32.bxor(connect3, 382423981), 352386853)
			local v99 = create6(fn26)

			local v100, v101 = coroutine.resume(v99)
			;(nil).n = 113 + (nil).n - 1

			table.move(nil, 1, (nil).n, 113, nil)
			;(nil)[1] = nil
			;(nil)[2] = nil
			;(nil)[3] = nil
			;(nil)[4] = nil
			;(nil)[5] = nil
			;(nil)[6] = nil
			;(nil)[7] = nil
			;(nil)[8] = nil
			;(nil)[9] = nil
			;(nil)[10] = nil
			;(nil)[11] = nil
			;(nil)[12] = nil
			;(nil)[13] = nil
			;(nil)[14] = nil
			;(nil)[15] = nil
			;(nil)[16] = nil
			;(nil)[17] = nil
			;(nil)[18] = nil
			;(nil)[19] = nil
			;(nil)[20] = nil
			;(nil)[21] = nil
			;(nil)[22] = nil
			;(nil)[23] = nil
			;(nil)[24] = nil
			;(nil)[25] = nil
			;(nil)[26] = nil
			;(nil)[27] = nil
			;(nil)[28] = nil
			;(nil)[29] = nil
			;(nil)[30] = "slnaf" + arg
			;(nil)[31] = nil
			;(nil)[32] = nil
			;(nil)[33] = nil
			;(nil)[34] = nil
			;(nil)[35] = nil
			;(nil)[36] = nil
			;(nil)[37] = nil
			;(nil)[38] = nil
			;(nil)[39] = nil
			;(nil)[40] = nil
			;(nil)[41] = nil
			;(nil)[42] = nil
			;(nil)[43] = nil
			;(nil)[44] = nil
			;(nil)[45] = nil
			;(nil)[46] = nil
			;(nil)[47] = nil
			;(nil)[48] = nil
			;(nil)[49] = nil
			;(nil)[50] = nil
			;(nil)[51] = nil
			;(nil)[52] = nil
			;(nil)[53] = nil
			;(nil)[54] = nil
			;(nil)[55] = nil
			;(nil)[56] = nil
			;(nil)[57] = nil
			;(nil)[58] = nil
			;(nil)[59] = nil
			;(nil)[60] = nil
			;(nil)[61] = nil
			;(nil)[62] = nil
			;(nil)[63] = nil
			;(nil)[64] = nil
			;(nil)[65] = nil
			;(nil)[66] = nil
			;(nil)[67] = nil
			;(nil)[68] = nil
			;(nil)[69] = nil
			;(nil)[70] = nil
			;(nil)[71] = nil
			;(nil)[72] = nil
			;(nil)[73] = nil
			;(nil)[74] = nil
			;(nil)[75] = nil
			;(nil)[76] = nil
			;(nil)[77] = nil
			;(nil)[78] = nil
			;(nil)[79] = nil
			;(nil)[80] = nil
			;(nil)[81] = nil
			;(nil)[82] = nil
			;(nil)[83] = nil
			;(nil)[84] = nil
			;(nil)[85] = nil
			;(nil)[86] = nil
			;(nil)[87] = nil
			;(nil)[88] = nil
			;(nil)[89] = nil
			;(nil)[90] = nil
			;(nil)[91] = nil
			;(nil)[92] = nil
			;(nil)[93] = nil
			;(nil)[94] = nil
			;(nil)[95] = nil
			;(nil)[96] = nil
			;(nil)[97] = nil
			;(nil)[98] = nil
			;(nil)[99] = nil
			;(nil)[100] = nil
			;(nil)[101] = nil
			;(nil)[102] = nil
			;(nil)[103] = nil
			;(nil)[104] = nil
			;(nil)[105] = nil
			;(nil)[106] = nil
			;(nil)[107] = nil
			;(nil)[108] = nil
			;(nil)[109] = nil
			;(nil)[110] = nil
			;(nil)[111] = nil
			;(nil)[112] = nil
			local v102 = v96(table.unpack(nil, 1, (nil).n))
			local v103 = v98

			if nil then
				upv4(182988734, 4)
				upv5 = 487094721
				upv6()
			end

			if not nil then
				upv4(182988734, 4)
				upv5 = 487094721
				upv6()
			end

			local disconnect7 = v103.Disconnect
			local v104 = upv1
			v104(n23 + 59472719, disconnect7, "Disconnect")
			upv2(disconnect7, nil)
			disconnect7(v103)

			if nil then
				upv4(182988734, 4)
				upv5 = 487094721
				upv6()
			end

			upv1(379056372, childAdded.Wait, "Wait")
			local create7 = coroutine.create

			local function fn27()
				local v105 = upv1
				bit32.bxor(upv3, 254982848)

				if nil then
					upv3 = bit32.bxor(upv3, 711113835)
				end

				return (v105(upv2))
			end

			bit32.bxor(bit32.bxor(connect3, 382423981), 352386853)
			local v105 = create7(fn27)

			local v106, v107 = coroutine.resume(v105)
			;(nil).n = 113 + (nil).n - 1

			table.move(nil, 1, (nil).n, 113, nil)
			;(nil)[1] = nil
			;(nil)[2] = nil
			;(nil)[3] = nil
			;(nil)[4] = nil
			;(nil)[5] = nil
			;(nil)[6] = nil
			;(nil)[7] = nil
			;(nil)[8] = nil
			;(nil)[9] = nil
			;(nil)[10] = nil
			;(nil)[11] = nil
			;(nil)[12] = nil
			;(nil)[13] = nil
			;(nil)[14] = nil
			;(nil)[15] = nil
			;(nil)[16] = nil
			;(nil)[17] = nil
			;(nil)[18] = nil
			;(nil)[19] = nil
			;(nil)[20] = nil
			;(nil)[21] = nil
			;(nil)[22] = nil
			;(nil)[23] = nil
			;(nil)[24] = nil
			;(nil)[25] = nil
			;(nil)[26] = nil
			;(nil)[27] = nil
			;(nil)[28] = nil
			;(nil)[29] = nil
			;(nil)[30] = "slnaf" + arg
			;(nil)[31] = nil
			;(nil)[32] = nil
			;(nil)[33] = nil
			;(nil)[34] = nil
			;(nil)[35] = nil
			;(nil)[36] = nil
			;(nil)[37] = nil
			;(nil)[38] = nil
			;(nil)[39] = nil
			;(nil)[40] = nil
			;(nil)[41] = nil
			;(nil)[42] = nil
			;(nil)[43] = nil
			;(nil)[44] = nil
			;(nil)[45] = nil
			;(nil)[46] = nil
			;(nil)[47] = nil
			;(nil)[48] = nil
			;(nil)[49] = nil
			;(nil)[50] = nil
			;(nil)[51] = nil
			;(nil)[52] = nil
			;(nil)[53] = nil
			;(nil)[54] = nil
			;(nil)[55] = nil
			;(nil)[56] = nil
			;(nil)[57] = nil
			;(nil)[58] = nil
			;(nil)[59] = nil
			;(nil)[60] = nil
			;(nil)[61] = nil
			;(nil)[62] = nil
			;(nil)[63] = nil
			;(nil)[64] = nil
			;(nil)[65] = nil
			;(nil)[66] = nil
			;(nil)[67] = nil
			;(nil)[68] = nil
			;(nil)[69] = nil
			;(nil)[70] = nil
			;(nil)[71] = nil
			;(nil)[72] = nil
			;(nil)[73] = nil
			;(nil)[74] = nil
			;(nil)[75] = nil
			;(nil)[76] = nil
			;(nil)[77] = nil
			;(nil)[78] = nil
			;(nil)[79] = nil
			;(nil)[80] = nil
			;(nil)[81] = nil
			;(nil)[82] = nil
			;(nil)[83] = nil
			;(nil)[84] = nil
			;(nil)[85] = nil
			;(nil)[86] = nil
			;(nil)[87] = nil
			;(nil)[88] = nil
			;(nil)[89] = nil
			;(nil)[90] = nil
			;(nil)[91] = nil
			;(nil)[92] = nil
			;(nil)[93] = nil
			;(nil)[94] = nil
			;(nil)[95] = nil
			;(nil)[96] = nil
			;(nil)[97] = nil
			;(nil)[98] = nil
			;(nil)[99] = nil
			;(nil)[100] = nil
			;(nil)[101] = nil
			;(nil)[102] = nil
			;(nil)[103] = nil
			;(nil)[104] = nil
			;(nil)[105] = nil
			;(nil)[106] = nil
			;(nil)[107] = nil
			;(nil)[108] = nil
			;(nil)[109] = nil
			;(nil)[110] = nil
			;(nil)[111] = nil
			;(nil)[112] = nil
			local v108 = v102(table.unpack(nil, 1, (nil).n))
			local v109 = v104

			if nil then
				upv4(182988734, 4)
				upv5 = 487094721
				upv6()
			end

			if not nil then
				upv4(182988734, 4)
				upv5 = 487094721
				upv6()
			end

			local disconnect8 = v109.Disconnect
			local v110 = upv1
			v110(n23 + 59472719, disconnect8, "Disconnect")
			upv2(disconnect8, nil)
			disconnect8(v109)

			if nil then
				upv4(182988734, 4)
				upv5 = 487094721
				upv6()
			end

			upv1(379056372, childAdded.Wait, "Wait")
			local create8 = coroutine.create

			local function fn28()
				local v111 = upv1
				bit32.bxor(upv3, 254982848)

				if nil then
					upv3 = bit32.bxor(upv3, 711113835)
				end

				return (v111(upv2))
			end

			bit32.bxor(bit32.bxor(connect3, 382423981), 352386853)
			local v111 = create8(fn28)

			local v112, v113 = coroutine.resume(v111)
			;(nil).n = 113 + (nil).n - 1

			table.move(nil, 1, (nil).n, 113, nil)
			;(nil)[1] = nil
			;(nil)[2] = nil
			;(nil)[3] = nil
			;(nil)[4] = nil
			;(nil)[5] = nil
			;(nil)[6] = nil
			;(nil)[7] = nil
			;(nil)[8] = nil
			;(nil)[9] = nil
			;(nil)[10] = nil
			;(nil)[11] = nil
			;(nil)[12] = nil
			;(nil)[13] = nil
			;(nil)[14] = nil
			;(nil)[15] = nil
			;(nil)[16] = nil
			;(nil)[17] = nil
			;(nil)[18] = nil
			;(nil)[19] = nil
			;(nil)[20] = nil
			;(nil)[21] = nil
			;(nil)[22] = nil
			;(nil)[23] = nil
			;(nil)[24] = nil
			;(nil)[25] = nil
			;(nil)[26] = nil
			;(nil)[27] = nil
			;(nil)[28] = nil
			;(nil)[29] = nil
			;(nil)[30] = "slnaf" + arg
			;(nil)[31] = nil
			;(nil)[32] = nil
			;(nil)[33] = nil
			;(nil)[34] = nil
			;(nil)[35] = nil
			;(nil)[36] = nil
			;(nil)[37] = nil
			;(nil)[38] = nil
			;(nil)[39] = nil
			;(nil)[40] = nil
			;(nil)[41] = nil
			;(nil)[42] = nil
			;(nil)[43] = nil
			;(nil)[44] = nil
			;(nil)[45] = nil
			;(nil)[46] = nil
			;(nil)[47] = nil
			;(nil)[48] = nil
			;(nil)[49] = nil
			;(nil)[50] = nil
			;(nil)[51] = nil
			;(nil)[52] = nil
			;(nil)[53] = nil
			;(nil)[54] = nil
			;(nil)[55] = nil
			;(nil)[56] = nil
			;(nil)[57] = nil
			;(nil)[58] = nil
			;(nil)[59] = nil
			;(nil)[60] = nil
			;(nil)[61] = nil
			;(nil)[62] = nil
			;(nil)[63] = nil
			;(nil)[64] = nil
			;(nil)[65] = nil
			;(nil)[66] = nil
			;(nil)[67] = nil
			;(nil)[68] = nil
			;(nil)[69] = nil
			;(nil)[70] = nil
			;(nil)[71] = nil
			;(nil)[72] = nil
			;(nil)[73] = nil
			;(nil)[74] = nil
			;(nil)[75] = nil
			;(nil)[76] = nil
			;(nil)[77] = nil
			;(nil)[78] = nil
			;(nil)[79] = nil
			;(nil)[80] = nil
			;(nil)[81] = nil
			;(nil)[82] = nil
			;(nil)[83] = nil
			;(nil)[84] = nil
			;(nil)[85] = nil
			;(nil)[86] = nil
			;(nil)[87] = nil
			;(nil)[88] = nil
			;(nil)[89] = nil
			;(nil)[90] = nil
			;(nil)[91] = nil
			;(nil)[92] = nil
			;(nil)[93] = nil
			;(nil)[94] = nil
			;(nil)[95] = nil
			;(nil)[96] = nil
			;(nil)[97] = nil
			;(nil)[98] = nil
			;(nil)[99] = nil
			;(nil)[100] = nil
			;(nil)[101] = nil
			;(nil)[102] = nil
			;(nil)[103] = nil
			;(nil)[104] = nil
			;(nil)[105] = nil
			;(nil)[106] = nil
			;(nil)[107] = nil
			;(nil)[108] = nil
			;(nil)[109] = nil
			;(nil)[110] = nil
			;(nil)[111] = nil
			;(nil)[112] = nil
			local v114 = v108(table.unpack(nil, 1, (nil).n))
			local v115 = v110

			if nil then
				upv4(182988734, 4)
				upv5 = 487094721
				upv6()
			end

			if not nil then
				upv4(182988734, 4)
				upv5 = 487094721
				upv6()
			end

			local disconnect9 = v115.Disconnect
			upv1(n23 + 59472719, disconnect9, "Disconnect")
			upv2(disconnect9, nil)
			disconnect9(v115)

			if nil then
				upv4(182988734, 4)
				upv5 = 487094721
				upv6()
			end

			upv1(379056372, childAdded.Wait, "Wait")
			local create9 = coroutine.create

			local function fn29()
				local v116 = upv1
				bit32.bxor(upv3, 254982848)

				if nil then
					upv3 = bit32.bxor(upv3, 711113835)
				end

				return (v116(upv2))
			end

			bit32.bxor(bit32.bxor(connect3, 382423981), 352386853)
			local v116 = create9(fn29)

			local v117, v118 = coroutine.resume(v116)
			;(nil).n = 113 + (nil).n - 1

			table.move(nil, 1, (nil).n, 113, nil)
			;(nil)[1] = nil
			;(nil)[2] = nil
			;(nil)[3] = nil
			;(nil)[4] = nil
			;(nil)[5] = nil
			;(nil)[6] = nil
			;(nil)[7] = nil
			;(nil)[8] = nil
			;(nil)[9] = nil
			;(nil)[10] = nil
			;(nil)[11] = nil
			;(nil)[12] = nil
			;(nil)[13] = nil
			;(nil)[14] = nil
			;(nil)[15] = nil
			;(nil)[16] = nil
			;(nil)[17] = nil
			;(nil)[18] = nil
			;(nil)[19] = nil
			;(nil)[20] = nil
			;(nil)[21] = nil
			;(nil)[22] = nil
			;(nil)[23] = nil
			;(nil)[24] = nil
			;(nil)[25] = nil
			;(nil)[26] = nil
			;(nil)[27] = nil
			;(nil)[28] = nil
			;(nil)[29] = nil
			;(nil)[30] = "slnaf" + arg
			;(nil)[31] = nil
			;(nil)[32] = nil
			;(nil)[33] = nil
			;(nil)[34] = nil
			;(nil)[35] = nil
			;(nil)[36] = nil
			;(nil)[37] = nil
			;(nil)[38] = nil
			;(nil)[39] = nil
			;(nil)[40] = nil
			;(nil)[41] = nil
			;(nil)[42] = nil
			;(nil)[43] = nil
			;(nil)[44] = nil
			;(nil)[45] = nil
			;(nil)[46] = nil
			;(nil)[47] = nil
			;(nil)[48] = nil
			;(nil)[49] = nil
			;(nil)[50] = nil
			;(nil)[51] = nil
			;(nil)[52] = nil
			;(nil)[53] = nil
			;(nil)[54] = nil
			;(nil)[55] = nil
			;(nil)[56] = nil
			;(nil)[57] = nil
			;(nil)[58] = nil
			;(nil)[59] = nil
			;(nil)[60] = nil
			;(nil)[61] = nil
			;(nil)[62] = nil
			;(nil)[63] = nil
			;(nil)[64] = nil
			;(nil)[65] = nil
			;(nil)[66] = nil
			;(nil)[67] = nil
			;(nil)[68] = nil
			;(nil)[69] = nil
			;(nil)[70] = nil
			;(nil)[71] = nil
			;(nil)[72] = nil
			;(nil)[73] = nil
			;(nil)[74] = nil
			;(nil)[75] = nil
			;(nil)[76] = nil
			;(nil)[77] = nil
			;(nil)[78] = nil
			;(nil)[79] = nil
			;(nil)[80] = nil
			;(nil)[81] = nil
			;(nil)[82] = nil
			;(nil)[83] = nil
			;(nil)[84] = nil
			;(nil)[85] = nil
			;(nil)[86] = nil
			;(nil)[87] = nil
			;(nil)[88] = nil
			;(nil)[89] = nil
			;(nil)[90] = nil
			;(nil)[91] = nil
			;(nil)[92] = nil
			;(nil)[93] = nil
			;(nil)[94] = nil
			;(nil)[95] = nil
			;(nil)[96] = nil
			;(nil)[97] = nil
			;(nil)[98] = nil
			;(nil)[99] = nil
			;(nil)[100] = nil
			;(nil)[101] = nil
			;(nil)[102] = nil
			;(nil)[103] = nil
			;(nil)[104] = nil
			;(nil)[105] = nil
			;(nil)[106] = nil
			;(nil)[107] = nil
			;(nil)[108] = nil
			;(nil)[109] = nil
			;(nil)[110] = nil
			;(nil)[111] = nil
			;(nil)[112] = nil
			v114(table.unpack(nil, 1, (nil).n))
			error("devirt: kstack depth 9 exceeds limit (at 204:865)")
		end

		fn19(v54, "DataModel", 222675346)
		fn19(v56, "Workspace", 222675346)
		local n22

		if fn8(v54, v56.Parent) then
			fn2(403207354, 156)
			n22 = ok2
		else
			fn3(182988734, 4)
			n22 = 487094721
			fn6()
		end

		n21 = n20 + v35
		local Folder = new("Folder")
		fn19(Folder, "Folder", 222675346)
		local ok3, result3 = pcall(Folder.IsPropertyModified, Vector2.new(36.7874755859375, -471.44329833984375), 294156871)
		local flag2 = not ok3

		if not tbl[flag2] then
			fn3(fn10(8182300, result3), 4)
		end

		local v57 = n22
		local n23

		if tbl[flag2] then
			fn3(182988734, 4)
			n23 = 487094721
			fn6()
		else
			fn2(403207354, 11)
			n23 = v57
		end

		local children, v58, v59 = Folder:GetChildren()
		local v60 = table.pack(b_1())

		if v60[1] then
			repeat
				fn3(182988734, 4)
				n23 = 487094721
				fn6()
				local v61 = table.pack(b_1())
			until not v61[1]
		end

		Folder:Destroy()
		local v61 = n23
		local v62 = Folder
		local Folder2 = new("Folder", v62)
		fn19(Folder2, "Folder", 222675346)

		if fn8(v62, Folder2.Parent) then
			v55 = v61
			fn2(403207354, 61)
		else
			v55 = v61
			fn3(182988734, 4)
			fn6()
		end

		if fn8(Folder2.Parent, Folder2.Parent) then
			fn2(403207354, 48)
		else
			fn3(182988734, 4)
			fn6()
		end

		local waitForChild = v62.WaitForChild
		fn12(379056372, waitForChild, "WaitForChild")
		fn18(waitForChild, nil)
		local name = tostring(49367817)
		Folder2.Name = name
		local v63 = waitForChild(v62, name)

		if fn8(Folder2, v63) then
			fn2(403207354, 100)
		else
			fn3(182988734, 4)
			fn6()
		end

		v62:Destroy()
		Folder2:Destroy()

		if tbl[not Folder2.Parent] then
			fn3(182988734, 4)
			fn6()
		else
			fn2(403207354, 29)
		end
	end

	local function fn20()
		local v56 = upv1
		local v57 = upv2
		local str

		if nil then
			str = "Parent"
			upv3 = bit32.bxor(upv3, 1045336239)
		else
			str = "Parent"
		end

		v56[str] = v57
	end

	if tbl[not pcall(fn20)] then
		fn3(182988734, 4)
		fn6()
	else
		fn2(403207354, 230)
	end

	local n22, v56

	do
		local v57 = v55
		local HttpService = v54:GetService("HttpService")
		fn19(HttpService, "HttpService", 222675346)
		n22 = v53 + v37
		local v58 = v57

		if fn8(v54, HttpService.Parent) then
			fn2(403207354, 135)
			v56 = v58
		else
			v56 = v58
			fn3(182988734, 4)
			fn6()
		end

		if nil then
			fn12(379056372, HttpService.GetAsync, "GetAsync")
			fn12(379056372, HttpService.PostAsync, "PostAsync")
			fn12(379056372, HttpService.RequestAsync, "RequestAsync")
		end
	end

	local n23, n24
	local RunService = v54:GetService("RunService")
	fn19(RunService, "RunService", 222675346)

	if fn8(v54, RunService.Parent) then
		fn2(403207354, 102)
	else
		fn3(182988734, 4)
		fn6()
	end

	fn12(379056372, RunService.IsStudio, "IsStudio")
	n23 = n21 + v38
	fn12(379056372, RunService.IsClient, "IsClient")
	n24 = n19 // v39
	fn12(379056372, RunService.IsServer, "IsServer")
	fn18(RunService.IsStudio)
	fn18(RunService.IsClient)
	fn18(RunService.IsServer)
	RunService:IsServer()

	if nil then
		local StarterPlayer = v54:GetService("StarterPlayer")
		fn19(StarterPlayer, "StarterPlayer", 222675346)
		fn8(v54, StarterPlayer.Parent)
		local v57

		if nil then
			v57 = StarterPlayer
		else
			v57 = StarterPlayer
			fn3(182988734, 4)
			fn6()
		end

		local children, v58, v59 = v57:GetChildren()
		local n25 = 0
		local v60 = table.pack(b_1())

		if v60[1] then
			repeat
				n25 += 1
				local v61 = table.pack(b_1())
			until not v61[1]
		end

		if nil then
			fn3(182988734, 4)
			fn6()
		end
	end

	local alwaysOff

	do
		local n25

		if tbl[not pcall(v54.GetChildren)] then
			fn3(182988734, 4)
			n25 = 487094721
			fn6()
		else
			fn2(403207354, 86)
			n25 = v56
		end

		local v57 = Enum
		local v58 = n25
		local v59

		if fn8(type(v57), "userdata") then
			fn2(403207354, 52)
			v59 = v58
		else
			v59 = v58
			fn3(182988734, 4)
			fn6()
		end

		if fn8(typeof(v57), "Enums") then
			fn2(403207354, 11)
		else
			fn3(182988734, 4)
			fn6()
		end

		local v60 = getmetatable(v57)

		if fn8("The metatable is locked", v60) then
			fn2(403207354, 171)
		else
			fn3(182988734, 4)
			fn6()
		end

		alwaysOff = v57.HumanoidHealthDisplayType.AlwaysOff
	end

	if fn8(type(alwaysOff), "userdata") then
		fn2(403207354, 21)
	else
		fn3(182988734, 4)
		fn6()
		n22 = n22 + v40 - 132
	end

	if fn8(typeof(alwaysOff), "EnumItem") then
		fn2(403207354, 164)
	else
		fn3(182988734, 4)
		fn6()
	end

	local n25
	n25 = n23 + v41
	local v57 = getmetatable(alwaysOff)

	if fn8("The metatable is locked", v57) then
		fn2(403207354, 36)
	else
		fn3(182988734, 4)
		fn6()
	end

	fn12(379056372, alwaysOff.IsA, "IsA")
	fn18(alwaysOff.IsA)
	local v58
	v58 = bit32.bor(n24, v42)
	local value, n26

	do
		local name = alwaysOff.Name
		value = alwaysOff.Value

		if fn8(type(name), "string") then
			fn2(403207354, 35)
		else
			fn3(182988734, 4)
			fn6()
		end

		if fn8(type(value), "number") then
			fn2(403207354, 224)
		else
			fn3(182988734, 4)
			fn6()
		end

		local enumType = alwaysOff.EnumType

		if fn8(alwaysOff, enumType[name]) then
			fn2(403207354, 93)
		else
			fn3(182988734, 4)
			fn6()
		end

		if fn8(type(enumType), "userdata") then
			fn2(403207354, 163)
		else
			fn3(182988734, 4)
			fn6()
		end

		if fn8(typeof(enumType), "Enum") then
			fn2(403207354, 51)
		else
			fn3(182988734, 4)
			fn6()
			n25 = n25 + v43 - 140
		end

		local v59 = getmetatable(enumType)

		if fn8("The metatable is locked", v59) then
			fn2(403207354, 167)
		else
			fn3(182988734, 4)
			fn6()
			bit32.band(n22, v44)
			n22 = 462
		end

		fn12(379056372, enumType.FromName, "FromName")
		fn12(379056372, enumType.FromValue, "FromValue")
		fn18(enumType.FromName)
		fn18(enumType.FromValue)
		local v60 = enumType:FromName(name)

		if fn8(alwaysOff, v60) then
			fn2(403207354, 30)
		else
			fn3(182988734, 4)
			fn6()
		end

		n26 = v58 - v45
		local v61 = enumType:FromValue(value)

		if fn8(alwaysOff, v61) then
			fn2(403207354, 213)
		else
			fn3(182988734, 4)
			fn6()
		end
	end

	local v59

	do
		local new5 = v14.new
		fn12(379056372, new5, "new")
		fn18(new5, {})
		local v60 = new5(371148362)

		if fn8(type(v60), "userdata") then
			fn2(403207354, 205)
		else
			fn3(182988734, 4)
			fn6()
		end

		if fn8(typeof(v60), "Random") then
			fn2(403207354, 14)
		else
			fn3(182988734, 4)
			fn6()
		end

		fn12(379056372, v60.NextUnitVector, "NextUnitVector")
		fn12(379056372, v60.NextInteger, "NextInteger")
		fn12(379056372, v60.NextNumber, "NextNumber")
		fn12(379056372, v60.Shuffle, "Shuffle")
		fn12(379056372, v60.Clone, "Clone")
		v59 = new5(1823239240)
	end

	fn3(v59:NextInteger(727, 792), 4)
	local clone
	clone = v59:Clone()

	do
		local unpack_ = string.unpack
		local pack = string.pack
		local v60 = clone:NextNumber()
		bit32.band(v60 - v60 % 1, 536870911)
		fn3(unpack_("<I4", pack(">f", v60)), 4)
	end

	fn3(clone:NextInteger(565, 1281), 4)

	do
		local unpack_ = string.unpack
		local pack = string.pack
		local v60 = v59:NextNumber()
		bit32.band(v60 - v60 % 1, 536870911)
		fn3(unpack_("<I4", pack(">f", v60)), 4)
	end

	fn3(v59:NextInteger(602, 705), 4)

	do
		local unpack_ = string.unpack
		local pack = string.pack
		v32 = clone:NextNumber()
		bit32.band(v32 - v32 % 1, 536870911)
		fn3(unpack_(">I4", pack("<f", v32)), 4)
	end

	do
		local unpack_ = string.unpack
		local pack = string.pack
		local v60 = clone:NextNumber()
		bit32.band(v60 - v60 % 1, 536870911)
		fn3(unpack_(">I4", pack(">f", v60)), 4)
	end

	fn3(clone:NextInteger(568, 1159), 4)

	do
		local clone2 = v59:Clone()
		fn3(clone2:NextInteger(405, 1329), 4)
		local n27 = n26 + v46
		local unpack_ = string.unpack
		local pack = string.pack
		local v60 = v59:NextNumber()
		bit32.band(v60 - v60 % 1, 536870911)
		v33 = unpack_(">I4", pack("<f", v60))
		fn3(v33, 4)
		fn3(v59:NextInteger(210, 548), 4)
		fn3(clone2:NextInteger(848, 976), 4)
	end

	local n27, n28, v60

	do
		local n29 = 424
		n27 = n25 + v47
		n28 = 107

		local tbl3 = {
			[3482366147] = 106,
			[3210500359] = 424,
			[593668827] = 212,
			[1842336291] = 212,
			[4000264935] = 424,
			[3202160625] = 424,
			[3419704095] = 106,
			[2255686676] = 424,
			[288347172] = 106,
			[2403624005] = 424,
			[4057002182] = 106,
			[3036999733] = n29,
			[659568443] = n29,
			[3763193371] = n29,
			[1413271857] = n29,
			[1548231553] = n29,
			[4241530237] = 106,
			[408417501] = n29,
			[2551923336] = 106,
			[4003141006] = n29,
			[1093898788] = 106,
			[4207995843] = 106,
			[2968007879] = n29,
			[3156808535] = 106,
			[91663047] = n29,
			[232736406] = 106,
			[1322272023] = n29,
			[1201845178] = n29,
			[3925971533] = 106,
			[882976155] = 106,
			[247728091] = n29,
			[212320121] = n29,
		}

		local env = getfenv()
		local tbl4 = {}
		local tbl5 = {}
		local n30 = 0
		local tbl6 = { 0, nil, 3, 1, v }

		while true do
			local v61 = tbl6[4]
			local v62 = tbl6[3]
			local n31 = tbl6[1] + v61
			local flag2 = v61 <= 0
			tbl6[1] = n31

			if n31 <= v62 then
				fn11 = n31
				type(env)
				if nil then
					break
				end

				if nil then
					break
				end
				tbl4[env] = true
				local n32 = 0

				for k in env, nil, nil do
					n32 += 1
					local kind3 = type(k)

					if fn8("string", kind3) then
						if #k < 20 then
							local v63 = fn10(8182300, k)

							if not tbl5[v63] then
								n30 += tbl3[v63] or 0
								tbl5[v63] = true
								if n32 > 50 then
									break
								end
								continue
							end
						end
					end

					if n32 > 50 then
						break
					end
				end

				local v63 = n30
				local v64 = getmetatable(env)
				local flag3 = type(v64) == "table"
				local v65, value2

				if flag3 then
					v65 = v63
					value2 = rawget(v64, "__index")
				else
					v65 = v63
					value2 = flag3
				end

				if value2 then
					local v66 = v65
					env = value2
					n30 = v66
					continue
				end

				n30 = v65
				env = nil
			else
				break
			end
		end

		v60 = tbl6[5]
		fn2(403207354, n30 < n29 and 34 or 142)
	end

	if nil then
		fn3(182988734, 4)
		fn6()
	end

	do
		local ok3, result3 = pcall(assert, false)

		if ok3 or not result3 or type(result3) ~= "string" then
			fn3(182988734, 4)
			fn6()
		end
	end

	do
		local ok3, result3 = pcall(function(M,...)(...)[...]=nil;end)
		local ok4, result4 = pcall(function(M,...)return(...)[...];end)
		ok2, result = pcall(function(M,...)return(...)();end)

		if ok3 or ok4 or ok2 then
			fn3(182988734, 4)
			fn6()
		end

		local function fn21(arg, arg2, arg3)
			local v61 = nil
			local v62, v63, v64 = string.find(arg, ":[^%u%U]-([%d]+)[^%x%X]?[:\r\n][^%a%A]?")
			local flag2 = not v62
			local flag3

			if v62 then
				flag3 = not v63
			else
				flag3 = flag2
			end

			if flag3 then
				upv1(182988734, 4)
				upv3 = 487094721
				upv4()
			end

			upv1(v62, 2)
			upv1(v63, 2)
			local v65 = string.match(arg, ":(%d+)[^%w%W]*[\r\n:][^%a%A]?")
			local n29 = nil // upv6
			local v66 = upv1

			if v64 then
				local v67 = v65
				v66(v64 + 0, 2)
				upv1((v67 or 0) + 0, 2)
				local v68 = string.gmatch(arg, "[:][^%l%L]-(%d+)[%:\r\n][^%d%D]-")
				local n30 = v68()
				upv5(v68(), nil)

				if not nil then
					upv1(182988734, 4)
					upv3 = 487094721
					upv4()
				end

				local v69 = upv1
				local v70

				if n30 then
					v70 = v69
				else
					v70 = v69
					n30 = 0
				end

				v70(n30 + 0, 2)
				local str = string.sub(arg, v62 + 1, v63 - 1)
				local v71 = string.char(string.byte(arg, v62 + 1, v63 - 1))
				local v72 = string.byte(arg, v62 + 1, v62 + 1)
				local n31 = nil // arg3
				upv1(str + 0, 2)
				upv1(v71 + 0, 2)
				upv2(403207354, v72)
				local tbl3 = { nil, 1, v62 + 1 - 1, nil, v63 - 1 + 0 }
				local n32 = 0
				local v73 = tbl3

				while true do
					local v74 = v73[2]
					local v75 = v73[5]
					local n33 = v73[3] + v74
					local flag4 = v74 <= 0
					v73[3] = n33

					if n33 <= v75 then
						n32 = n32 * 10 + string.byte(arg, n33, n33) - 48
					else
						break
					end
				end

				upv1(n32, 2)
				local v74 = nil
				local gsub = string.gsub

				local function fn22(arg4)
					local exitTo = nil
					local n33, n34

					while true do
						upv1 = arg4
						arg4 = upv2
						n33 = upv3 + 263416009 == 46462865 and 2
						n34 = 1

						if n33 then
							if n33 <= 1 then
								if n33 <= 0 then
									continue
								end
							else
								exitTo = 2
								break
							end
						else
							exitTo = 1
							break
						end

						break
					end

					if exitTo == 1 then
						n33 = 3

						while n33 <= 2 do
							upv3 = bit32.bxor(upv3, 3825030931)
							n33 = 3
						end

						upv2 = arg4 + n34
					elseif exitTo == 2 then
						while n33 <= 2 do
							upv3 = bit32.bxor(upv3, 3825030931)
							n33 = 3
						end

						upv2 = arg4 + n34
						return
					end
				end

				bit32.bxor(374908528, n29 + 14115572)
				local v75, v76 = gsub(arg, ":([0-9][0-9]*)[\r\n:][^%u%U]*", fn22, 1)
				upv5(0, 1)

				if not nil then
					upv1(182988734, 4)
					upv3 = 487094721
					upv4()
				end

				upv5(v76, 1)

				if not nil then
					upv1(182988734, 4)
					upv3 = 487094721
					upv4()
				end

				local v77 = upv1
				v77((v74 or 0) + 0, 2)

				string.sub(arg, 2, 2)
				;(nil)()
				;(nil)[126 * nil] = v77
				error("devirt: symbolic value store into proto array (at 204:190)")
			end

			error("devirt: symbolic value store into proto array (at 204:242)")
		end

		fn21("LocalScript:86: attempt to perform arithmetic (mod) on number and nil", "o", 316745613)
		n14 = v48
		fn21("module.lua:144: attempt to index nil with boolean", "o", 316745613)

		local function fn22(arg)
			local state = 1
			local flag2, v61, v62, v63, v64, flag3, flag4, v65, n29, v66, flag5, n30, n31, n32, v67, v68, v69

			while true do
				if state == 1 then
					flag2 = arg
					local v70 = nil
					state = 2
				elseif state == 2 then
					v61 = string.match(flag2, "[:](%d%d*)[:\n\r]")
					v62 = string.gmatch(flag2, "[%:]([%d]+)[^%c%C]-[\r\n%:]")()
					v63, v64 = string.find(flag2, "[:]([%d]%d*)[\n\r%:][^%l%L]?")
					flag3 = not v63

					if v63 then
						state = 4
					else
						state = 3
					end
				elseif state == 3 then
					flag4 = flag3
					state = 5
				elseif state == 4 then
					flag4 = not v64
					state = 5
				elseif state == 5 then
					if flag4 then
						state = 6
					else
						state = 7
					end
				elseif state == 6 then
					upv4(182988734, 4)
					upv5 = 487094721
					upv6()
					state = 7
				elseif state == 7 then
					local str = string.sub(flag2, v63 + 1, v64 - 1)
					v64 = string.char(string.byte(flag2, v63 + 1, v64 - 1))
					v65 = nil
					n29 = 0
					local v70 = nil
					v63 = str
					state = 8
				elseif state == 8 then
					local function fn23(arg2)
						upv6(upv1(1, "f"), upv2)
						local v70, n33

						if nil then
							local gsub = string.gsub
							upv6(upv1(2, "f"), gsub)

							if not nil then
								upv7(182988734, 4)
								upv8 = 487094721
								upv9()
							end

							v70 = upv1

							if nil then
								n33 = 3
								upv10 = bit32.bxor(upv10, 3112646241)

								while true do
									upv6(v70(n33, "f"), upv3)

									if not nil then
										upv7(182988734, 4)
										upv8 = 487094721
										upv9()
									end

									upv4 = arg2
									upv5 += 1
									if bit32.bxor(upv10, 291040795) == 496105532 then
										continue
									end
									break
								end
							else
								n33 = 3

								while true do
									upv6(v70(n33, "f"), upv3)

									if not nil then
										upv7(182988734, 4)
										upv8 = 487094721
										upv9()
									end

									upv4 = arg2
									upv5 += 1
									if bit32.bxor(upv10, 291040795) == 496105532 then
										continue
									end
									break
								end
							end
						else
							upv7(182988734, 4)
							upv8 = 487094721
							upv4 = arg2
							upv5 += 1

							if bit32.bxor(upv10, 291040795) == 496105532 then
								while true do
									upv6(v70(n33, "f"), upv3)

									if nil then
										upv4 = arg2
										upv5 += 1
										if bit32.bxor(upv10, 291040795) == 496105532 then
											continue
										end
										break
									else
										upv7(182988734, 4)
										upv8 = 487094721
										upv9()
										upv4 = arg2
										upv5 += 1
										if bit32.bxor(upv10, 291040795) == 496105532 then
											continue
										end
										break
									end
								end
							end
						end
					end

					v66 = nil
					local v70
					v70, flag2 = string.gsub(flag2, "[:]([%d]+)[\r\n:]", fn23, 1)
					upv3(n29, 1)

					if nil then
						state = 9
					else
						state = 49
					end
				elseif state == 9 then
					upv3(flag2, 1)

					if nil then
						state = 10
					else
						state = 57
					end
				elseif state == 10 then
					flag5 = not v61

					if v61 then
						state = 12
					else
						state = 11
					end
				elseif state == 11 then
					flag2 = flag5
					state = 13
				elseif state == 12 then
					flag2 = not v62
					state = 13
				elseif state == 13 then
					if flag2 then
						state = 14
					else
						state = 28
					end
				elseif state == 14 then
					if flag2 then
						state = 15
					else
						state = 47
					end
				elseif state == 15 then
					if flag2 then
						state = 16
					else
						state = 37
					end
				elseif state == 16 then
					if flag2 then
						state = 17
					else
						state = 18
					end
				elseif state == 17 then
					upv4(182988734, 4)
					upv5 = 487094721
					upv6()
					state = 18
				elseif state == 18 then
					flag2 = v61 + 0
					n30 = v62 + 0
					flag4 = v63 + 0
					n31 = v64 + 0
					n32 = v65 + 0
					v67 = upv3

					if upv3(v61, v62) then
						state = 62
					else
						state = 19
					end
				elseif state == 19 then
					v61 = n30
					v68 = v67
					state = 20
				elseif state == 20 then
					upv4(182988734, 4)
					upv5 = 487094721
					upv6()

					if v68 then
						state = 63
					else
						state = 21
					end
				elseif state == 21 then
					if nil then
						state = 22
					else
						state = 64
					end
				elseif state == 22 then
					if nil <= 17 then
						state = 42
					else
						state = 23
					end
				elseif state == 23 then
					if nil <= 26 then
						state = 33
					else
						state = 24
					end
				elseif state == 24 then
					if nil <= 30 then
						state = 30
					else
						state = 25
					end
				elseif state == 25 then
					if nil <= 32 then
						state = 29
					else
						state = 26
					end
				elseif state == 26 then
					if nil <= 33 then
						state = 28
					else
						state = 27
					end
				elseif state == 27 then
					if nil <= 34 then
						state = 72
					else
						state = 76
					end
				elseif state == 28 then
					flag2 = not v63
					state = 14
				elseif state == 29 then
					if nil <= 31 then
						state = 66
					else
						state = 6
					end
				elseif state == 30 then
					if nil <= 28 then
						state = 32
					else
						state = 31
					end
				elseif state == 31 then
					if nil <= 29 then
						state = 4
					else
						state = 73
					end
				elseif state == 32 then
					if nil <= 27 then
						state = 16
					else
						state = 71
					end
				elseif state == 33 then
					if nil <= 21 then
						state = 39
					else
						state = 34
					end
				elseif state == 34 then
					if nil <= 23 then
						state = 38
					else
						state = 35
					end
				elseif state == 35 then
					if nil <= 24 then
						state = 77
					else
						state = 36
					end
				elseif state == 36 then
					if nil <= 25 then
						state = 5
					else
						state = 37
					end
				elseif state == 37 then
					flag2 = not v65
					state = 16
				elseif state == 38 then
					if nil <= 22 then
						state = 65
					else
						state = 8
					end
				elseif state == 39 then
					if nil <= 19 then
						state = 41
					else
						state = 40
					end
				elseif state == 40 then
					if nil <= 20 then
						state = 70
					else
						state = 12
					end
				elseif state == 41 then
					if nil <= 18 then
						state = 20
					else
						state = 9
					end
				elseif state == 42 then
					if nil <= 8 then
						state = 53
					else
						state = 43
					end
				elseif state == 43 then
					if nil <= 12 then
						state = 50
					else
						state = 44
					end
				elseif state == 44 then
					if nil <= 14 then
						state = 48
					else
						state = 45
					end
				elseif state == 45 then
					if nil <= 15 then
						state = 64
					else
						state = 46
					end
				elseif state == 46 then
					if nil <= 16 then
						state = 47
					else
						state = 63
					end
				elseif state == 47 then
					flag2 = not v64
					state = 15
				elseif state == 48 then
					if nil <= 13 then
						state = 13
					else
						state = 49
					end
				elseif state == 49 then
					upv4(182988734, 4)
					upv5 = 487094721
					upv6()
					state = 9
				elseif state == 50 then
					if nil <= 10 then
						state = 52
					else
						state = 51
					end
				elseif state == 51 then
					if nil <= 11 then
						state = 14
					else
						state = 10
					end
				elseif state == 52 then
					if nil <= 9 then
						state = 69
					else
						state = 17
					end
				elseif state == 53 then
					if nil <= 3 then
						state = 59
					else
						state = 54
					end
				elseif state == 54 then
					if nil <= 5 then
						state = 58
					else
						state = 55
					end
				elseif state == 55 then
					if nil <= 6 then
						state = 74
					else
						state = 56
					end
				elseif state == 56 then
					if nil <= 7 then
						state = 57
					else
						state = 7
					end
				elseif state == 57 then
					upv4(182988734, 4)
					upv5 = 487094721
					upv6()
					state = 10
				elseif state == 58 then
					if nil <= 4 then
						state = 67
					else
						state = 68
					end
				elseif state == 59 then
					if nil <= 1 then
						state = 61
					else
						state = 60
					end
				elseif state == 60 then
					if nil <= 2 then
						state = 2
					else
						state = 15
					end
				elseif state == 61 then
					if nil <= 0 then
						state = 18
					else
						state = 75
					end
				elseif state == 62 then
					v61 = n30
					state = 63
				elseif state == 63 then
					upv3(v62, v63)

					if nil then
						state = 65
					else
						state = 64
					end
				elseif state == 64 then
					upv4(182988734, 4)
					v69 = bit32.band(nil, v66)
					upv5 = 487094721
					upv6()
					state = 65
				elseif state == 65 then
					upv3(v63, v64)

					if nil then
						state = 67
					else
						state = 66
					end
				elseif state == 66 then
					upv4(182988734, 4)
					upv5 = 487094721
					local v70 = upv6
					bit32.band(v69, v66)
					v70()
					state = 67
				elseif state == 67 then
					upv3(v64, v65)

					if nil then
						state = 69
					else
						state = 68
					end
				elseif state == 68 then
					upv4(182988734, 4)
					upv5 = 487094721
					upv6()
					state = 69
				elseif state == 69 then
					v62 = upv3
					upv3(flag2, v61)

					if nil then
						state = 71
					else
						state = 70
					end
				elseif state == 70 then
					upv4(182988734, 4)
					upv5 = 487094721
					upv6()
					state = 71
				elseif state == 71 then
					upv3(v61, flag4)

					if nil then
						state = 73
					else
						state = 72
					end
				elseif state == 72 then
					upv4(182988734, 4)
					upv5 = 487094721
					upv6()
					state = 73
				elseif state == 73 then
					upv3(flag4, n31)

					if nil then
						state = 75
					else
						state = 74
					end
				elseif state == 74 then
					upv4(182988734, 4)
					upv5 = 487094721
					upv6()
					state = 75
				elseif state == 75 then
					upv3(n31, n32)

					if nil then
						state = 77
					else
						state = 76
					end
				elseif state == 76 then
					error("devirt: bit32.band failed: invalid literal for int() with base 10: b'Lerp' (at 204:336)")
				elseif state == 77 then
					return flag2
				end
			end
		end

		local v61 = fn22(result3)
		n15 = fn22(result4)
		new = fn22(result)

		if fn8(v61, n15) then
			ok2 = 192
			fn2(403207354, ok2)
		else
			fn3(182988734, 4)
			fn6()
		end

		if fn8(n15, new) then
			n15 = 227
			fn2(403207354, n15)
		else
			fn3(182988734, 4)
			fn6()
			n27 = n27 + v49 - 128
		end

		if fn8(new, v61) then
			n15 = 139
			fn2(403207354, n15)
		else
			fn3(182988734, 4)
			fn6()
		end

		n16 = n27 + v50
		local v62 = table.pack(b_1())

		if v62[1] then
			local v63 = v62[3]

			while true do
				local kind3 = type(v63)

				if fn8("function", kind3) then
					local v64, v65 = info(v63, "sl")

					if not fn8("[C]", v64) then
						if not fn8(v61, v65) then
							fn3(182988734, 4)
							fn6()
							local v66 = table.pack(b_1())
							if v66[1] then
								v63 = v66[3]
								continue
							end
							break
						end
					end
				end

				local v64 = table.pack(b_1())
				if v64[1] then
					v63 = v64[3]
					continue
				end
				break
			end
		end
	end

	fn9(58585670, nil --[[ the caller's registers ]])
	setmetatable(nil --[[ the caller's registers ]], nil)

	do
		local tbl3 = {}
		local tbl4 = {}
		local n29 = 237
		local n30 = 135
		local tbl5 = { -1, 255, v60, nil, 1 }

		while true do
			local v61 = tbl5[5]
			local v62 = tbl5[2]
			local n31 = tbl5[1] + v61
			local flag2 = v61 <= 0
			tbl5[1] = n31

			if n31 <= v62 then
				n15 = n31
				local n32 = (n29 * n15 + n30) % 256
				local n33 = (n29 * n32 + n30) % 256
				local n34 = (n29 * n33 + n30) % 256
				local n35 = (n29 * n34 + n30) % 256
				tbl3[n15] = n32 + n33 * 256 + n34 * 65536 + n35 * 16777216
				tbl4[n15] = n35
			else
				break
			end
		end

		v = tbl5[3]
	end

	buffer.create(16)
	luraph_runtime5(nil)
	bit32.bxor(n16, 904887170)

	fn = function(arg, arg2, arg3)
		local tbl3 = {}
		local n29 = buffer.readu8(arg, arg3)
		local n30

		if nil then
			n30 = arg3 + 1
		else
			local v61 = buffer.readu8(arg, arg3 + 1)

			if not nil then
				buffer.readu8(arg, arg3 + 2)
				bit32.bor(nil, arg2)
				error("devirt: symbolic value store into proto array (at 204:210)")
			end

			local n31

			repeat
				n31 = (n29 - 128) * 128
			until arg2 ~= 173184837

			n29 = n31 + v61

			if bit32.bxor(arg2, 376376463) ~= 73194092 then
				n30 = arg3 + 2
			else
				n30 = arg3 + 1
			end
		end

		local n31 = n29 - 36070
		local n32 = buffer.readu8(arg, n30)
		local n33, n34

		if nil then
			n33 = n30 + 1
			n34 = nil - arg2 + 94738114
		else
			local v61 = buffer.readu8(arg, n30 + 1)
			if not nil then
				return nil
			end
			n32 = (n32 - 128) * 128 + v61
			n33 = n30 + 2
		end

		local v61 = buffer.readu8(arg, n33)
		local n35 = n33 + 1
		tbl3[5] = v61 ~= 0
		local v62 = table.create(n31)
		local v63 = bit32.bxor(arg2, 3002056982)
		tbl3[7] = v62
		local tbl4 = { nil, nil, 1, n31 + 0, 0 }
		local v64 = v62

		while true do
			local v65 = tbl4[3]
			local v66 = tbl4[4]
			local n36 = tbl4[5] + v65
			local flag2 = v65 <= 0
			tbl4[5] = n36

			if n36 <= v66 then
				local v67 = n36
				local n37 = buffer.readu8(arg, n35)

				if nil then
					n35 += 1
				else
					local v68 = buffer.readu8(arg, n35 + 1)

					if nil then
						n37 = (n37 - 128) * 128 + v68
						n35 += 2
					else
						local v69 = buffer.readu8(arg, n35 + 2)

						if nil then
							n37 = n37 - 128 + (v68 - 128) * 16384 + v69 * 128
							n35 += 3
						else
							local n38 = n37 - 128 + (v68 - 128) * 2097152
							local v70 = buffer.readu8(arg, n35 + 3)
							n37 = n38 + (v69 - 128) * 16384 + v70 % 128 * 128 + (v70 - v70 % 128) * 2097152
							n35 += 4
							v63 = bit32.bxor(bit32.bxor(v63, 3198379909), 3198379909)
						end
					end
				end

				v64[v67] = n37
			else
				break
			end
		end

		local n36 = n34 + v63
		local n37 = buffer.readu8(arg, n35)
		local n38, n39, v65, v66

		if nil then
			n38 = 6
			n39 = n35 + 1
		else
			n38 = 6

			while true do
				local v67 = buffer.readu8(arg, n35 + 1)

				if nil then
					n37 = (n37 - 128) * 128 + v67

					if bit32.bxor(v63, 305401064) ~= 69927836 then
						n39 = n35 + 2
						v65 = buffer.create(n37)
						buffer.copy(v65, 0, arg, n39, n37)
						tbl3[n38] = v65
						v66 = luraph_runtime8(tbl3, n32, 19)
						upv2 = bit32.bxor(v63, 2914410743)
						return v66
					end
				end

				local v68 = buffer.readu8(arg, n35 + 2)

				if nil then
					if nil - upv1 == 68850651 then
						error("devirt: symbolic value store into proto array (at 204:713)")
					end

					error("devirt: symbolic value store into proto array (at 204:708)")
				end

				local v69 = buffer.readu8(arg, n35 + 3)
				local v70 = bit32.bxor(v63, upv1)
				n36 = bit32.bor(n36, upv1)
				n37 = n37 - 128 + (v67 - 128) * 2097152 + (v68 - 128) * 16384 + v69 % 128 * 128 + (v69 - v69 % 128) * 2097152
				n35 += 4
				v63 = bit32.bxor(v70, 62104569)
				if v63 == 501921500 then
					continue
				end
				break
			end

			error("devirt: symbolic value store into proto array (at 204:1124)")
		end

		v65 = buffer.create(n37)
		buffer.copy(v65, 0, arg, n39, n37)
		tbl3[n38] = v65
		v66 = luraph_runtime8(tbl3, n32, 19)
		upv2 = bit32.bxor(v63, 2914410743)
		return v66
	end

	n12 = n28 // v51
	game:GetService("Players"):IsA("Players")
	local n29

	if nil then
		game:GetService("RunService"):IsClient()

		if nil then
			if nil then
				n29 = 0
			else
				n29 = 1515870810
			end
		else
			n29 = 0
		end
	else
		n29 = 0
	end

	fn3(n29, 8)
	local n30

	if nil then
		n30 = 0
	else
		game:FindFirstChildOfClass("Workspace")

		if nil then
			n30 = 2023406814
		else
			n30 = 0
		end
	end

	fn3(n30, 8)
	n17 = type(getgenv) ~= "function" or type(getgenv()) ~= "table"
	if n17 then
		exitTo = 1
		break
	end
until v32 == 0.79444100198076284

local n18

if exitTo == 1 then
	n18 = 0
else
	game:GetService("Players")

	if nil then
		n18 = 878082192
	else
		n18 = 0
	end
end

while true do
	fn3(n18, 8)
	;(table.pack(...))(wait)
	v33.IsServer = "Magnitude"
end
-- [END 02b_BloxFruits_partial_trace.lua]
end

-- ============================================================================
-- SECTION 6: INTERFACE ADAPTER, PUBLIC API & BOOTSTRAP
-- ============================================================================
local function buildWindowConfig(overrides: { [string]: any }?): { [string]: any }
	local merged: { [string]: any } = {
		Title = BUNDLE_CONFIG.Title,
		SubTitle = BUNDLE_CONFIG.SubTitle,
		Version = BUNDLE_CONFIG.Version,
		Owner = BUNDLE_CONFIG.Owner,
		Discord = BUNDLE_CONFIG.Discord,
		Language = BUNDLE_CONFIG.Language,
		NoGethui = BUNDLE_CONFIG.NoGethui,
	}

	if overrides then
		for key, value in pairs(overrides) do
			merged[key] = value
		end
	end

	return merged
end

local function createInterfaceAdapter(uiLibrary: any, defaultConfig: { [string]: any }?)
	local baseConfig = defaultConfig or {}

	return {
		createWindow = function(titleOrConfig: string | { [string]: any })
			local config: { [string]: any } = {}
			for key, value in pairs(baseConfig) do
				config[key] = value
			end

			if type(titleOrConfig) == "table" then
				for key, value in pairs(titleOrConfig) do
					config[key] = value
				end
			elseif type(titleOrConfig) == "string" then
				config.Title = titleOrConfig
			end

			local window = uiLibrary.CreateWindow(config)

			-- Cầu nối tương thích API giữa 04_auth_stub.lua (`createPage`) và 03_uilibrary.lua (`AddTab`)
			if window.createPage == nil then
				window.createPage = function(self: any, name: string | { [string]: any }, desc: string?, icon: string?)
					if type(name) == "table" then
						return self:AddTab(name)
					end
					return self:AddTab({
						Name = name,
						Desc = desc or "",
						Icon = icon or "settings",
					})
				end
			end

			return window
		end,
	}
end

local NightHub = {
	Config = BUNDLE_CONFIG,
	Modules = Modules,
	Require = loadModule,
	Manifest = {
		{
			Name = "UILibrary",
			Source = "03_uilibrary.lua",
			Lines = 2625,
			Range = { 85, 2717 },
			Runnable = true,
			Note = "NightZ UI Library (hoàn chỉnh)",
		},
		{
			Name = "AuthStub",
			Source = "04_auth_stub.lua",
			Lines = 9,
			Range = { 2719, 2736 },
			Runnable = true,
			Note = "Auth entry stub (trả về Entry, SessionMeta)",
		},
		{
			Name = "Loader",
			Source = "01_loader.lua",
			Lines = 32,
			Range = { 2738, 2784 },
			Runnable = true,
			Note = "Remote loader (đã tách auto-run khỏi top-level)",
		},
		{
			Name = "BloxFruitsDeobf",
			Source = "02_BloxFruits_deobfuscated.lua",
			Lines = 4376,
			Range = { 2786, 7171 },
			Runnable = false,
			Note = "Luraph v15.2 partial devirt dump (không thể chạy trực tiếp)",
		},
		{
			Name = "BloxFruitsPartialTrace",
			Source = "02b_BloxFruits_partial_trace.lua",
			Lines = 5603,
			Range = { 7173, 12786 },
			Runnable = false,
			Note = "Luraph v15.2 partial trace dump (không thể chạy trực tiếp)",
		},
	},
}

NightHub.GetUILibrary = function()
	return loadModule("UILibrary")
end

NightHub.GetAuthStub = function()
	return loadModule("AuthStub")
end

NightHub.GetLoader = function()
	return loadModule("Loader")
end

NightHub.CreateInterfaceAdapter = function(configOverrides: { [string]: any }?)
	local uiLibrary = loadModule("UILibrary")
	return createInterfaceAdapter(uiLibrary, buildWindowConfig(configOverrides))
end

NightHub.StartUI = function(configOverrides: { [string]: any }?)
	local uiLibrary = loadModule("UILibrary")
	local entry, session = loadModule("AuthStub")
	local merged = buildWindowConfig(configOverrides)
	local adapter = createInterfaceAdapter(uiLibrary, merged)

	local entryResult = entry({
		interfaceLibrary = adapter,
		validationDetails = {
			version = merged.Version or BUNDLE_CONFIG.Version,
			session = session,
		},
	})

	return {
		UILibrary = uiLibrary,
		Window = entryResult.window,
		EntryResult = entryResult,
		Session = session,
	}
end

NightHub.StartLoader = function()
	local loader = loadModule("Loader")
	return loader.Run()
end

NightHub.RunDeobfDump = function(variant: string?, allowUnsafe: boolean?, ...: any)
	if allowUnsafe ~= true then
		return false, "[NightHub] Module dump Luraph v15.2 chưa hoàn chỉnh (sẽ báo lỗi runtime). Truyền allowUnsafe = true nếu bạn thực sự muốn chạy thử trong pcall."
	end

	local target = if variant == "trace" then "BloxFruitsPartialTrace" else "BloxFruitsDeobf"
	local args = pack(...)
	return pcall(function()
		return Modules[target](unpackValues(args, 1, args.n))
	end)
end

NightHub.ClearCache = function(name: string?)
	if name then
		Cache[name] = nil
	else
		for key in pairs(Cache) do
			Cache[key] = nil
		end
	end
end

-- Khởi chạy theo `BUNDLE_CONFIG.Mode`
if BUNDLE_CONFIG.Mode == "ui" then
	NightHub.Instance = NightHub.StartUI()
elseif BUNDLE_CONFIG.Mode == "loader" then
	NightHub.StartLoader()
end

return NightHub
