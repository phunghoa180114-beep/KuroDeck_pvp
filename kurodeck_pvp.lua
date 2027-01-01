local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer or Players.PlayerAdded:Wait()
local playerGui = player:WaitForChild("PlayerGui")

local GUI_NAME = "kurodeck/phungminhhoa"
local MENU_BG_IMAGE_ID = "rbxassetid://95162088913233"
local MINI_ICON_ID = "rbxassetid://95610511215680"

-- Tùy chọn: điền URL API đếm active users của riêng bạn (trả JSON {"active": 25} hoặc {"count": 25}).
-- Để trống "" nếu chỉ muốn đếm người chơi hiện tại trong server.
local PRESENCE_ENDPOINT = ""
local PRESENCE_POLL_INTERVAL = 20

local oldGui = playerGui:FindFirstChild(GUI_NAME)
if oldGui then oldGui:Destroy() end

local DEFAULT_CONFIG_TEXT = [[{"GrassDetailStrands":0,"GrayCharactersOnFixLag":true,"KeepDivePortalOnFixLag":true,"VfxFolders":["PortalFX","DivePortal","Effects"]}]]

local JSON_PROFILE = {
	GrassDetailStrands = 0,
	DebugSkyGray = true,
	KeepDivePortalOnFixLag = true,
	GrayCharactersOnFixLag = true,
}

local CONFIG = {
	LockTtl = 12.0, MaxLocks = 2048, QueueBudget = 220, RaceInterval = 1.5, WaterOffsetY = -2.5,
	MinSpeed = 16, MaxSpeed = 120, DefaultSpeed = 48,
	MinJump = 50, MaxJump = 180, DefaultJump = 105,
}

local VFX_CONTAINER_HINTS = {
	effect = true, effects = true, vfx = true, fx = true,
	clienteffects = true, visuals = true, fxfolder = true,
	debris = true, aura = true, skill = true, skills = true,
	abilities = true, attacks = true, combat = true,
	hitbox = true, projectile = true, projectiles = true,
	beam = true, beams = true, rays = true, orbs = true,
	chunks = true, shockwaves = true, portal = true, portals = true,
	diveportal = true, portalfx = true,
}

local VFX_NAME_HINTS = {
	"vfx", "fx", "effect", "aura", "slash", "wave", "ring", "orb",
	"bolt", "lightning", "beam", "trail", "portal", "dome", "sphere",
	"spike", "burst", "impact", "flare", "glow", "energy", "blast", "dive",
}

local MAP_NAME_HINTS = {
	"wall", "floor", "ceiling", "roof", "door", "window", "pillar",
	"column", "arch", "stair", "stairs", "terrain", "ground", "building",
	"house", "castle", "tree", "leaf", "leaves", "crate", "barrel", "box",
}

local customVfxFolders: { [string]: boolean } = {}

local lockedColors = {
	{ Color = Color3.fromRGB(255, 255, 255), Label = "W", DarkText = true },
	{ Color = Color3.fromRGB(16, 16, 20),     Label = "B", DarkText = false },
	{ Color = Color3.fromRGB(255, 55, 65) },
	{ Color = Color3.fromRGB(255, 130, 35) },
	{ Color = Color3.fromRGB(255, 215, 50),  DarkText = true },
	{ Color = Color3.fromRGB(55, 215, 95),   DarkText = true },
	{ Color = Color3.fromRGB(45, 215, 235),  DarkText = true },
	{ Color = Color3.fromRGB(55, 125, 255) },
	{ Color = Color3.fromRGB(165, 80, 255) },
	{ Color = Color3.fromRGB(255, 80, 185) },
}

local colorPresets = {
	{ Name = "Dive Portal (BLF)", Desc = "Bright Gold",   Accent = Color3.fromRGB(255,235,30),  Particle = Color3.fromRGB(255,250,75), Beam = Color3.fromRGB(255,225,20), Part = Color3.fromRGB(255,255,145) },
	{ Name = "Neon Violet",         Desc = "Electric",      Accent = Color3.fromRGB(178,70,255),  Particle = Color3.fromRGB(200,75,255), Beam = Color3.fromRGB(142,36,255), Part = Color3.fromRGB(224,102,255) },
	{ Name = "Crimson Surge",       Desc = "Lightning Red", Accent = Color3.fromRGB(255,50,65),   Particle = Color3.fromRGB(255,40,60),  Beam = Color3.fromRGB(255,75,43),  Part = Color3.fromRGB(217,20,42) },
	{ Name = "Toxic Emerald",       Desc = "Neon Green",    Accent = Color3.fromRGB(35,225,110),  Particle = Color3.fromRGB(43,255,120), Beam = Color3.fromRGB(0,214,92),   Part = Color3.fromRGB(105,255,158) },
	{ Name = "Rainbow",             Desc = "Split Parts",   Accent = Color3.fromRGB(120,210,255), Particle = Color3.fromRGB(255,65,95),  Beam = Color3.fromRGB(45,235,255), Part = Color3.fromRGB(185,85,255) },
}

local state = {
	applied = false, fixLag = false, walkOnWater = false, speedBoost = false, highJump = false,
	speedValue = CONFIG.DefaultSpeed, jumpValue = CONFIG.DefaultJump,
	autoV3 = false, autoV4 = false, activeGroup = "ParticleTrail",
	hue = 0.15, sat = 0.75, val = 1.0, selected = colorPresets[1].Particle,
	fixLagConfigRaw = DEFAULT_CONFIG_TEXT,
	lang = "en", -- "en" | "vi"
	activeUsers = #Players:GetPlayers(),
	activeSource = "server", -- "server" | "api"
}

local I18N = {
	en = {
		Tab_Combat = "Combat", Tab_ESP = "ESP", Tab_Movement = "Movement",
		Tab_Color = "Color", Tab_Template = "Template", Tab_Misc = "Misc",
		ActiveLabel = "%d active", ActiveRefreshed = "Active updated: %d (%s)",
		ReadyStatus = "Ready - FixLag Config + 2-pass VFX",
		AssignGroup = "Assign Group", AddColor = "+ Add Color", ApplyVFX = "Apply VFX",
		ClearVFX = "Clear VFX", ClearAll = "Clear All",
		Assigned = "Assigned ", VfxEnabled = "VFX color enabled", VfxCleared = "VFX color cleared",
		AllCleared = "All cleared", Preset = "Preset: ",
		WalkSpeed = "WalkSpeed", JumpPower = "JumpPower / Height",
		SpeedBoost = "Speed Boost", HighJump = "High Jump", WalkOnWater = "Walk on Water",
		WaterPlane = "WaterBase Plane",
		AutoRaceV3 = "Auto Race V3", AutoRaceV4 = "Auto Race V4",
		FixLag = "Fix Lag (Grey Chars + Keep VFX)", FixLagOn = "Fix Lag ON", FixLagOff = "Fix Lag OFF",
		CfgTitle = "FixLag Config (JSON / key=value / VFX folder name)",
		CfgPlaceholder = "Paste FixLag Config here...",
		Apply = "Apply", Reset = "Reset", Idle = "Idle", DefaultRestored = "Default restored",
		CfgEmpty = "FixLag Config is empty", CfgJson = "JSON FixLag Config applied", CfgApplied = "Config applied",
		CombatReady = "Combat Ready (Target: %s)", TargetBtn = "Target: %s", TargetSwitched = "Target switched to %s",
		Silent = "Silent Aim (FOV)", Silent360 = "Silent Aim 360°", SoruAim = "Soru Aim",
		Aimbot = "Aimbot (Camera)", Fast = "Fast Attack", Far = "Far Attack", Attack = "Auto Attack",
		SilentRange = "Silent Range", FovRadius = "Silent FOV", SoruRange = "Soru Range",
		FarRadius = "Far Radius", AimbotFov = "Aimbot FOV",
		HookCheck = "Hook: checking...", HookMouse = "Hook: Mouse OK", HookBoth = "Hook: Mouse + Remote OK",
		HookUnsup = "Hook: Unsupported", HookErr = "Hook: Error",
		LogSkills = "Log Skills (15s)", Recording = "Recording...", Logged = "%d lines (%s)",
		V3Key = "Keybind V3 (T)", V4Key = "Keybind V4 (Y)", AutoKen = "Auto Ken", AutoHaki = "Auto Haki (Buso)",
		FloatOn = "ON", FloatOff = "OFF",
		Chest = "Chest",
		ESP_Name = "Player Name", ESP_Health = "Health (Number)", ESP_HealthBar = "Health Bar",
		ESP_Distance = "Distance", ESP_Level = "Level", ESP_Team = "Team",
		ESP_Bounty = "Bounty / Honor", ESP_Fruit = "Devil Fruit", ESP_Pvp = "PvP Status",
		ESP_Weapon = "Equipped Weapon", ESP_Box = "Bounding Box", ESP_Tracer = "Tracer Line",
		ESP_Chams = "Chams (Wallhack)", ESP_TeamColor = "Team Color",
		ESP_MobEsp = "Mob ESP", ESP_FruitDrop = "Fruit Drop ESP", ESP_ChestEsp = "Chest ESP",
	},
	vi = {
		Tab_Combat = "Chiến đấu", Tab_ESP = "ESP", Tab_Movement = "Di chuyển",
		Tab_Color = "Màu", Tab_Template = "Mẫu", Tab_Misc = "Khác",
		ActiveLabel = "%d đang hoạt động", ActiveRefreshed = "Đã cập nhật active: %d (%s)",
		ReadyStatus = "Sẵn sàng - Cấu hình FixLag + VFX 2 lượt",
		AssignGroup = "Gán nhóm", AddColor = "+ Thêm màu", ApplyVFX = "Áp dụng VFX",
		ClearVFX = "Xóa VFX", ClearAll = "Xóa hết",
		Assigned = "Đã gán ", VfxEnabled = "Đã bật màu VFX", VfxCleared = "Đã xóa màu VFX",
		AllCleared = "Đã xóa tất cả", Preset = "Mẫu: ",
		WalkSpeed = "Tốc chạy", JumpPower = "Lực nhảy / Cao",
		SpeedBoost = "Tăng tốc", HighJump = "Nhảy cao", WalkOnWater = "Đi trên nước",
		WaterPlane = "Mặt nước WaterBase",
		AutoRaceV3 = "Tự tộc V3", AutoRaceV4 = "Tự tộc V4",
		FixLag = "Giảm lag (Xám + Giữ VFX)", FixLagOn = "Giảm lag: BẬT", FixLagOff = "Giảm lag: TẮT",
		CfgTitle = "Cấu hình FixLag (JSON / key=value / tên thư mục VFX)",
		CfgPlaceholder = "Dán cấu hình FixLag vào đây...",
		Apply = "Áp dụng", Reset = "Đặt lại", Idle = "Chờ", DefaultRestored = "Đã khôi phục mặc định",
		CfgEmpty = "Cấu hình FixLag trống", CfgJson = "Đã áp dụng JSON FixLag", CfgApplied = "Đã áp dụng cấu hình",
		CombatReady = "Combat sẵn sàng (Mục tiêu: %s)", TargetBtn = "Mục tiêu: %s", TargetSwitched = "Đã đổi mục tiêu: %s",
		Silent = "Silent Aim (FOV)", Silent360 = "Silent Aim 360°", SoruAim = "Soru Aim",
		Aimbot = "Aimbot (Camera)", Fast = "Đánh nhanh", Far = "Đánh xa", Attack = "Tự đánh",
		SilentRange = "Tầm Silent", FovRadius = "FOV Silent", SoruRange = "Tầm Soru",
		FarRadius = "Bán kính xa", AimbotFov = "FOV Aimbot",
		HookCheck = "Hook: đang kiểm tra...", HookMouse = "Hook: Mouse OK", HookBoth = "Hook: Mouse + Remote OK",
		HookUnsup = "Hook: Không hỗ trợ", HookErr = "Hook: Lỗi",
		LogSkills = "Ghi skill (15s)", Recording = "Đang ghi...", Logged = "%d dòng (%s)",
		V3Key = "Phím V3 (T)", V4Key = "Phím V4 (Y)", AutoKen = "Tự Ken", AutoHaki = "Tự Haki (Buso)",
		FloatOn = "BẬT", FloatOff = "TẮT",
		Chest = "Rương",
		ESP_Name = "Tên người chơi", ESP_Health = "Máu (số)", ESP_HealthBar = "Thanh máu",
		ESP_Distance = "Khoảng cách", ESP_Level = "Level", ESP_Team = "Phe",
		ESP_Bounty = "Bounty / Honor", ESP_Fruit = "Trái ác quỷ đang dùng", ESP_Pvp = "Trạng thái PvP",
		ESP_Weapon = "Vũ khí đang cầm", ESP_Box = "Khung quanh người", ESP_Tracer = "Đường chỉ tới người",
		ESP_Chams = "Tô sáng xuyên tường", ESP_TeamColor = "Màu theo phe",
		ESP_MobEsp = "ESP quái", ESP_FruitDrop = "ESP trái rơi trên map", ESP_ChestEsp = "ESP rương",
	},
}

local function tr(key: string): string
	local dict = I18N[state.lang] or I18N.en
	return dict[key] or I18N.en[key] or key
end

local langListeners: { () -> () } = {}
local function onLangChanged(fn: () -> ())
	table.insert(langListeners, fn)
end

local addedColors: { Color3 } = {}
local confirmedColors: { Color3 } = {}
local groupAssignments = {
	ParticleTrail = colorPresets[1].Particle,
	BeamLight = colorPresets[1].Beam,
	PartMesh = colorPresets[1].Part,
}

type LockEntry = { conn: RBXScriptConnection?, expiresAt: number }
local originalProps: { [Instance]: any } = {}
local activeLocks: { [Instance]: LockEntry } = {}
local lockCount = 0
local queue: { Instance } = {}
local queuedSet: { [Instance]: boolean } = {}
local lagBackup: { [any]: any } = {}
local savedHumanoid: { WalkSpeed: number?, JumpPower: number?, JumpHeight: number?, UseJumpPower: boolean? } = {}
local connections: { RBXScriptConnection } = {}

local function trackConn(conn: RBXScriptConnection)
	table.insert(connections, conn)
	return conn
end

local function isPointer(input)
	return input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch
end
local function isPointerMove(input)
	return input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType.Touch
end

local function styleCheck(button, labelOrFn)
	button.TextXAlignment = Enum.TextXAlignment.Left
	local box = Instance.new("TextLabel", button)
	box.Size, box.Position = UDim2.fromOffset(20, 20), UDim2.new(1, -30, 0.5, -10)
	box.BorderSizePixel, box.ZIndex = 0, button.ZIndex + 1
	box.Font, box.TextSize, box.TextColor3 = Enum.Font.GothamBold, 15, Color3.new(1, 1, 1)
	Instance.new("UICorner", box).CornerRadius = UDim.new(0, 5)
	local stroke = Instance.new("UIStroke", box)
	stroke.Color, stroke.Thickness = Color3.fromRGB(120, 130, 175), 1.2
	local currentLabel = type(labelOrFn) == "function" and labelOrFn() or labelOrFn
	local function setLabel(txt)
		currentLabel = txt
		button.Text = "   " .. txt
	end
	local function set(on)
		box.BackgroundColor3 = on and Color3.fromRGB(45, 125, 255) or Color3.fromRGB(12, 10, 22)
		box.Text = on and "✓" or ""
		button.Text = "   " .. currentLabel
	end
	set(false)
	return set, setLabel
end

-- ==================== MOVEMENT ====================
local waterPart = Instance.new("Part")
waterPart.Name = "KuroDeckWaterFloor"
waterPart.Size = Vector3.new(28, 1, 28)
waterPart.Anchored = true
waterPart.CanCollide = false
waterPart.Transparency = 1
waterPart.Parent = workspace

local function jumpPowerToHeight(jp: number): number
	local g = workspace.Gravity > 0 and workspace.Gravity or 196.2
	return (jp * jp) / (2 * g)
end

local function applyMovementStats(_dt: number?)
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not hum then return end

	if savedHumanoid.WalkSpeed == nil then
		savedHumanoid.WalkSpeed = hum.WalkSpeed
		savedHumanoid.UseJumpPower = hum.UseJumpPower
		savedHumanoid.JumpPower = hum.JumpPower
		savedHumanoid.JumpHeight = hum.JumpHeight
	end

	if state.speedBoost then
		if hum.WalkSpeed ~= state.speedValue then hum.WalkSpeed = state.speedValue end
		local root = char:FindFirstChild("HumanoidRootPart") :: BasePart?
		if root and hum.MoveDirection.Magnitude > 0.05 then
			local currentHoriz = Vector3.new(root.AssemblyLinearVelocity.X, 0, root.AssemblyLinearVelocity.Z).Magnitude
			if currentHoriz < (state.speedValue * 0.72) then
				local dir = hum.MoveDirection.Unit
				local targetVel = dir * state.speedValue
				root.AssemblyLinearVelocity = Vector3.new(targetVel.X, root.AssemblyLinearVelocity.Y, targetVel.Z)
			end
		end
	elseif savedHumanoid.WalkSpeed and hum.WalkSpeed ~= savedHumanoid.WalkSpeed then
		hum.WalkSpeed = savedHumanoid.WalkSpeed
	end

	if state.highJump then
		pcall(function() hum.UseJumpPower = true end)
		if hum.JumpPower ~= state.jumpValue then hum.JumpPower = state.jumpValue end
		pcall(function() hum.JumpHeight = jumpPowerToHeight(state.jumpValue) end)
	else
		if savedHumanoid.UseJumpPower ~= nil then pcall(function() hum.UseJumpPower = savedHumanoid.UseJumpPower end) end
		if savedHumanoid.JumpPower and hum.JumpPower ~= savedHumanoid.JumpPower then hum.JumpPower = savedHumanoid.JumpPower end
		if savedHumanoid.JumpHeight and hum.JumpHeight ~= savedHumanoid.JumpHeight then hum.JumpHeight = savedHumanoid.JumpHeight end
	end
end

trackConn(player.CharacterAdded:Connect(function()
	task.wait(0.35)
	table.clear(savedHumanoid)
	applyMovementStats()
end))

-- ==================== VFX FILTER ====================
local function isCharacterPart(obj: Instance): boolean
	for _, plr in ipairs(Players:GetPlayers()) do
		local c = plr.Character
		if c and obj:IsDescendantOf(c) then return true end
	end
	return false
end

local function isVfxInstance(obj: Instance): boolean
	return obj:IsA("ParticleEmitter") or obj:IsA("Trail") or obj:IsA("Beam") or obj:IsA("Light") or obj:IsA("Highlight")
end

local function isToolVfx(obj: Instance): boolean
	local char = player.Character
	local backpack = player:FindFirstChild("Backpack")
	if char and obj:IsDescendantOf(char) and obj:FindFirstAncestorOfClass("Tool") then return true end
	if backpack and obj:IsDescendantOf(backpack) and obj:FindFirstAncestorOfClass("Tool") then return true end
	return false
end

local function hasVfxAncestor(obj: Instance): boolean
	local cur = obj.Parent
	for _ = 1, 8 do
		if not cur or cur == workspace then break end
		local n = string.lower(cur.Name)
		if VFX_CONTAINER_HINTS[n] or customVfxFolders[n] then return true end
		for _, hint in ipairs(VFX_NAME_HINTS) do
			if string.find(n, hint, 1, true) then return true end
		end
		cur = cur.Parent
	end
	return false
end

local function looksLikeMapPropName(obj: Instance): boolean
	local n = string.lower(obj.Name)
	for _, hint in ipairs(MAP_NAME_HINTS) do
		if string.find(n, hint, 1, true) then return true end
	end
	return false
end

local function hasVfxChildren(obj: Instance): boolean
	for _, ch in ipairs(obj:GetChildren()) do
		if isVfxInstance(ch) or ch:IsA("Attachment") then return true end
	end
	return false
end

local function isSkillMeshOrPart(obj: Instance): boolean
	if not (obj:IsA("BasePart") or obj:IsA("MeshPart")) then return false end
	if obj == waterPart or looksLikeMapPropName(obj) then return false end
	if hasVfxAncestor(obj) or isToolVfx(obj) or hasVfxChildren(obj) then return true end
	if obj.Material == Enum.Material.Neon or obj.Material == Enum.Material.ForceField then
		if obj.Anchored and obj.Transparency == 0 and obj.Size.Magnitude > 140 then return false end
		return true
	end
	if obj:IsA("MeshPart") and (not obj.Anchored or obj.Transparency >= 0.15) then return true end
	if (not obj.Anchored) and obj.Transparency >= 0.1 then return true end
	return false
end

local function remapSequence(seq: ColorSequence, target: Color3): ColorSequence
	local kps = seq.Keypoints
	if #kps == 0 then return ColorSequence.new(target) end
	local out = table.create(#kps)
	for i, kp in ipairs(kps) do
		local lum = (kp.Value.R + kp.Value.G + kp.Value.B) / 3
		local factor = math.clamp(0.58 + lum * 0.85, 0.35, 1.35)
		out[i] = ColorSequenceKeypoint.new(kp.Time, Color3.new(
			math.clamp(target.R * factor, 0, 1),
			math.clamp(target.G * factor, 0, 1),
			math.clamp(target.B * factor, 0, 1)
		))
	end
	return ColorSequence.new(out)
end

local function isProtected(obj: Instance): boolean
	if obj == waterPart or obj:IsA("Terrain") or obj:IsDescendantOf(playerGui) then return true end
	local char = player.Character
	if char and obj:IsDescendantOf(char) then
		if obj:FindFirstAncestorOfClass("Tool") then return false end
		return not isVfxInstance(obj)
	end
	local cur = obj.Parent
	for _ = 1, 5 do
		if not cur then break end
		if cur:IsA("Model") and cur:FindFirstChildOfClass("Humanoid") then return true end
		cur = cur.Parent
	end
	if (obj:IsA("BasePart") or obj:IsA("MeshPart")) and not isSkillMeshOrPart(obj) then return true end
	return false
end

local function getTargetProp(obj: Instance): string?
	if obj:IsA("ParticleEmitter") or obj:IsA("Trail") or obj:IsA("Beam") or obj:IsA("Light") then return "Color" end
	if obj:IsA("Highlight") then return "FillColor" end
	if obj:IsA("SpecialMesh") and hasVfxAncestor(obj.Parent or obj) then return "VertexColor" end
	if (obj:IsA("ImageLabel") or obj:IsA("ImageButton")) and (obj:FindFirstAncestorOfClass("BillboardGui") or obj:FindFirstAncestorOfClass("SurfaceGui")) then
		return "ImageColor3"
	end
	if isSkillMeshOrPart(obj) then return "Color" end
	return nil
end

local function backupOnce(obj: Instance)
	if originalProps[obj] then return end
	if obj:IsA("ParticleEmitter") or obj:IsA("Trail") or obj:IsA("Beam") then
		originalProps[obj] = { Kind = "Seq", Color = obj.Color, LightEmission = obj.LightEmission }
	elseif obj:IsA("Light") then
		originalProps[obj] = { Kind = "Light", Color = obj.Color, Brightness = obj.Brightness }
	elseif obj:IsA("Highlight") then
		originalProps[obj] = { Kind = "HL", Fill = obj.FillColor, Outline = obj.OutlineColor }
	elseif obj:IsA("SpecialMesh") then
		originalProps[obj] = { Kind = "Mesh", VertexColor = obj.VertexColor }
	elseif obj:IsA("ImageLabel") or obj:IsA("ImageButton") then
		originalProps[obj] = { Kind = "Img", ImageColor3 = obj.ImageColor3 }
	elseif isSkillMeshOrPart(obj) then
		originalProps[obj] = { Kind = "SkillPart", Color = obj.Color }
	end
end

local function paintObject(obj: Instance)
	if not state.applied or isProtected(obj) then return end
	local colP = groupAssignments.ParticleTrail or state.selected
	local colB = groupAssignments.BeamLight or state.selected
	local colM = groupAssignments.PartMesh or state.selected
	backupOnce(obj)
	if obj:IsA("ParticleEmitter") or obj:IsA("Trail") then
		obj.Color = remapSequence(obj.Color, colP)
		obj.LightEmission = math.max(obj.LightEmission, 0.72)
	elseif obj:IsA("Beam") then
		obj.Color = remapSequence(obj.Color, colB)
		obj.LightEmission = math.max(obj.LightEmission, 0.72)
	elseif obj:IsA("Light") then
		obj.Color, obj.Brightness = colB, math.max(obj.Brightness, 2)
	elseif obj:IsA("Highlight") then
		obj.FillColor, obj.OutlineColor = colP, colB
	elseif obj:IsA("SpecialMesh") then
		obj.VertexColor = Vector3.new(colM.R, colM.G, colM.B)
	elseif (obj:IsA("ImageLabel") or obj:IsA("ImageButton")) and (obj:FindFirstAncestorOfClass("BillboardGui") or obj:FindFirstAncestorOfClass("SurfaceGui")) then
		obj.ImageColor3 = colP
	elseif isSkillMeshOrPart(obj) then
		obj.Color = colM
	end
end

local function releaseLock(obj: Instance)
	local e = activeLocks[obj]
	if not e then return end
	if e.conn then e.conn:Disconnect() end
	activeLocks[obj] = nil
	lockCount = math.max(0, lockCount - 1)
end

local function attachLock(obj: Instance)
	if activeLocks[obj] or isProtected(obj) then return end
	local prop = getTargetProp(obj)
	if not prop then return end
	local ok, sig = pcall(function() return obj:GetPropertyChangedSignal(prop) end)
	if not ok or not sig then return end
	if lockCount >= CONFIG.MaxLocks then
		for k in pairs(activeLocks) do releaseLock(k); break end
	end
	local e: LockEntry = { conn = nil, expiresAt = os.clock() + CONFIG.LockTtl }
	activeLocks[obj] = e
	lockCount += 1
	local busy = false
	e.conn = sig:Connect(function()
		if busy or not state.applied or os.clock() > e.expiresAt then return end
		busy = true; paintObject(obj); busy = false
	end)
	obj.Destroying:Once(function() releaseLock(obj) end)
end

local function enqueue(obj: Instance)
	if state.fixLag and not isCharacterPart(obj) and not isVfxInstance(obj) then
		if obj:IsA("Decal") or obj:IsA("Texture") then obj.Transparency = 1 end
	end
	if not state.applied or queuedSet[obj] or isProtected(obj) or not getTargetProp(obj) then return end
	queuedSet[obj] = true
	table.insert(queue, obj)
	for _, delaySec in ipairs({ 0.06, 0.22 }) do
		task.delay(delaySec, function()
			if state.applied and obj.Parent and not queuedSet[obj] and not isProtected(obj) then
				queuedSet[obj] = true
				table.insert(queue, obj)
			end
		end)
	end
end

local function resetColors()
	for obj in pairs(activeLocks) do releaseLock(obj) end
	table.clear(queue); table.clear(queuedSet)
	for obj, d in pairs(originalProps) do
		if obj and obj.Parent then
			if d.Kind == "Seq" then obj.Color, obj.LightEmission = d.Color, d.LightEmission
			elseif d.Kind == "Light" then obj.Color, obj.Brightness = d.Color, d.Brightness
			elseif d.Kind == "HL" then obj.FillColor, obj.OutlineColor = d.Fill, d.Outline
			elseif d.Kind == "Mesh" then obj.VertexColor = d.VertexColor
			elseif d.Kind == "Img" then obj.ImageColor3 = d.ImageColor3
			elseif d.Kind == "SkillPart" then obj.Color = d.Color end
		end
	end
	table.clear(originalProps)
end

local function sweepSeedTargets()
	local n = 0
	for _, root in ipairs({ player.Character, player:FindFirstChild("Backpack"), workspace.CurrentCamera }) do
		if root then
			for _, d in ipairs(root:GetDescendants()) do
				enqueue(d); n += 1
				if n >= 700 then return end
			end
		end
	end
	for folderName in pairs(customVfxFolders) do
		local found = workspace:FindFirstChild(folderName, true)
		if found then
			for _, d in ipairs(found:GetDescendants()) do
				enqueue(d); n += 1
				if n >= 1000 then return end
			end
		end
	end
end

-- ==================== FIX LAG & CONFIG ====================
local function tintCharacterGrey(char: Model)
	for _, d in ipairs(char:GetDescendants()) do
		if d:IsA("BasePart") and not lagBackup[d] then
			lagBackup[d] = { Kind = "CharPart", Color = d.Color, Material = d.Material, CastShadow = d.CastShadow }
			local lum = (d.Color.R * 0.299 + d.Color.G * 0.587 + d.Color.B * 0.114)
			local g = math.clamp(lum * 0.75 + 0.18, 0.28, 0.72)
			d.Color = Color3.new(g, g, g)
			d.Material = Enum.Material.SmoothPlastic
			d.CastShadow = false
		elseif (d:IsA("Shirt") or d:IsA("Pants")) and not lagBackup[d] then
			lagBackup[d] = { Kind = "Cloth", Color3 = d.Color3 }
			d.Color3 = Color3.fromRGB(140, 140, 140)
		end
	end
end

local function applyLuaFixLag(enable: boolean)
	state.fixLag = enable
	local terrain = workspace:FindFirstChildOfClass("Terrain")
	if enable then
		if lagBackup.GlobalShadows == nil then
			lagBackup.GlobalShadows, lagBackup.FogEnd = Lighting.GlobalShadows, Lighting.FogEnd
		end
		Lighting.GlobalShadows, Lighting.FogEnd = false, 1e6
		if terrain and JSON_PROFILE.GrassDetailStrands == 0 then
			pcall(function()
				local old = terrain.Decoration
				terrain.Decoration = false
				lagBackup.Decoration = old
			end)
		end
		if JSON_PROFILE.GrayCharactersOnFixLag then
			for _, plr in ipairs(Players:GetPlayers()) do
				if plr.Character then tintCharacterGrey(plr.Character) end
			end
		end
		local budget = 0
		for _, d in ipairs(workspace:GetDescendants()) do
			if budget >= 700 then break end
			if isCharacterPart(d) or isVfxInstance(d) or lagBackup[d] then continue end
			if d:IsA("BasePart") and d ~= waterPart and not d:IsA("Terrain") then
				lagBackup[d] = { Kind = "Part", Material = d.Material, CastShadow = d.CastShadow }
				d.CastShadow = false
				if d.Material ~= Enum.Material.Neon then d.Material = Enum.Material.Plastic end
				budget += 1
			elseif d:IsA("Decal") then
				lagBackup[d] = { Kind = "Decal", Transparency = d.Transparency }
				d.Transparency = 1
				budget += 1
			end
		end
		if JSON_PROFILE.KeepDivePortalOnFixLag and state.applied then sweepSeedTargets() end
	else
		if lagBackup.GlobalShadows ~= nil then Lighting.GlobalShadows = lagBackup.GlobalShadows end
		if lagBackup.FogEnd ~= nil then Lighting.FogEnd = lagBackup.FogEnd end
		if terrain and lagBackup.Decoration ~= nil then
			pcall(function() terrain.Decoration = lagBackup.Decoration end)
		end
		for obj, data in pairs(lagBackup) do
			if typeof(obj) == "Instance" and type(data) == "table" and obj.Parent then
				local o = obj :: any
				if data.Kind == "CharPart" then o.Color, o.Material, o.CastShadow = data.Color, data.Material, data.CastShadow
				elseif data.Kind == "Cloth" then o.Color3 = data.Color3
				elseif data.Kind == "Part" then o.Material, o.CastShadow = data.Material, data.CastShadow
				elseif data.Kind == "Decal" then o.Transparency = data.Transparency end
			end
		end
		table.clear(lagBackup)
	end
end

local function applyFixLagConfigCode(rawText: string): (boolean, string)
	local trimmed = string.match(rawText or "", "^%s*(.-)%s*$") or ""
	if trimmed == "" then return false, tr("CfgEmpty") end
	table.clear(customVfxFolders)
	local parsedJson = false
	local okDecode, decoded = pcall(function() return HttpService:JSONDecode(trimmed) end)
	if okDecode and type(decoded) == "table" then
		parsedJson = true
		if type(decoded.GrassDetailStrands) == "number" then JSON_PROFILE.GrassDetailStrands = decoded.GrassDetailStrands end
		if type(decoded.GrayCharactersOnFixLag) == "boolean" then JSON_PROFILE.GrayCharactersOnFixLag = decoded.GrayCharactersOnFixLag end
		if type(decoded.KeepDivePortalOnFixLag) == "boolean" then JSON_PROFILE.KeepDivePortalOnFixLag = decoded.KeepDivePortalOnFixLag end
		if type(decoded.VfxFolders) == "table" then
			for _, name in ipairs(decoded.VfxFolders) do
				if type(name) == "string" and name ~= "" then customVfxFolders[string.lower(name)] = true end
			end
		end
	else
		for line in string.gmatch(trimmed, "[^\r\n,]+") do
			local clean = string.match(line, "^%s*(.-)%s*$") or ""
			local k, v = string.match(clean, "^([%w_]+)%s*[:=]%s*(.+)$")
			if k and v then
				local kl = string.lower(k)
				local vl = string.lower(string.match(v, "^%s*(.-)%s*$") or "")
				if kl == "grassdetailstrands" then JSON_PROFILE.GrassDetailStrands = tonumber(vl) or 0
				elseif kl == "graycharacters" or kl == "graycharactersonfixlag" then JSON_PROFILE.GrayCharactersOnFixLag = (vl == "true" or vl == "1")
				elseif kl == "keepdiveportal" or kl == "keepdiveportalonfixlag" then JSON_PROFILE.KeepDivePortalOnFixLag = (vl == "true" or vl == "1") end
			elseif clean ~= "" then
				customVfxFolders[string.lower(clean)] = true
			end
		end
	end
	state.fixLagConfigRaw = trimmed
	if state.fixLag then applyLuaFixLag(false); applyLuaFixLag(true) end
	if state.applied then sweepSeedTargets() end
	return true, parsedJson and tr("CfgJson") or tr("CfgApplied")
end

-- ==================== AUTO RACE V3 / V4 ====================
local function triggerRaceSkill(tier: string)
	local remotes = ReplicatedStorage:FindFirstChild("Remotes")
	local comm = remotes and remotes:FindFirstChild("CommE")
	if comm and comm:IsA("RemoteEvent") then
		pcall(function()
			if tier == "V3" then comm:FireServer("ActivateAbility")
			elseif tier == "V4" then comm:FireServer("Awakening", "Check") end
		end)
	end
end

task.spawn(function()
	while playerGui.Parent do
		if state.autoV3 then triggerRaceSkill("V3") end
		if state.autoV4 then triggerRaceSkill("V4") end
		task.wait(CONFIG.RaceInterval)
	end
end)

-- ==================== MAIN UI ====================
local screenGui = Instance.new("ScreenGui")
screenGui.Name, screenGui.ResetOnSpawn, screenGui.IgnoreGuiInset, screenGui.DisplayOrder = GUI_NAME, false, true, 999
screenGui.Parent = playerGui

local mainFrame = Instance.new("Frame", screenGui)
mainFrame.Size, mainFrame.Position, mainFrame.BackgroundTransparency, mainFrame.ClipsDescendants, mainFrame.Active =
	UDim2.fromOffset(720,356), UDim2.new(0.5,-360,0.5,-178), 1, true, true
Instance.new("UICorner", mainFrame).CornerRadius = UDim.new(0, 18)

local bgImg = Instance.new("ImageLabel", mainFrame)
bgImg.Size, bgImg.BackgroundTransparency, bgImg.Image, bgImg.ScaleType, bgImg.ZIndex =
	UDim2.fromScale(1,1), 0, MENU_BG_IMAGE_ID, Enum.ScaleType.Crop, 1
Instance.new("UICorner", bgImg).CornerRadius = UDim.new(0, 18)

local overlay = Instance.new("Frame", mainFrame)
overlay.Size, overlay.BackgroundColor3, overlay.BackgroundTransparency, overlay.ZIndex =
	UDim2.fromScale(1,1), Color3.fromRGB(14,12,26), 0.85, 2
Instance.new("UICorner", overlay).CornerRadius = UDim.new(0, 18)

local mainStroke = Instance.new("UIStroke", mainFrame); mainStroke.Thickness = 2.8
local rgbGrad = Instance.new("UIGradient", mainStroke)
rgbGrad.Color = ColorSequence.new({
	ColorSequenceKeypoint.new(0.00, Color3.fromRGB(255,65,155)),
	ColorSequenceKeypoint.new(0.50, Color3.fromRGB(65,195,255)),
	ColorSequenceKeypoint.new(1.00, Color3.fromRGB(255,235,30)),
})

local header = Instance.new("Frame", mainFrame)
header.Size, header.Position, header.BackgroundColor3, header.BackgroundTransparency, header.ZIndex =
	UDim2.new(1,-24,0,42), UDim2.fromOffset(12,10), Color3.fromRGB(26,20,46), 0.65, 4
Instance.new("UICorner", header).CornerRadius = UDim.new(0, 12)

local title = Instance.new("TextLabel", header)
title.Size, title.Position, title.BackgroundTransparency, title.Text, title.TextXAlignment =
	UDim2.new(0,86,1,0), UDim2.fromOffset(10,0), 1, "KuroDeck", Enum.TextXAlignment.Left
title.TextColor3, title.Font, title.TextSize, title.ZIndex = Color3.new(1,1,1), Enum.Font.GothamBold, 12, 5

local tabOrder = {
	{ Key = "Combat",   I18n = "Tab_Combat",   X = 98,  W = 72 },
	{ Key = "ESP",      I18n = "Tab_ESP",      X = 174, W = 50 },
	{ Key = "Movement", I18n = "Tab_Movement", X = 228, W = 78 },
	{ Key = "Color",    I18n = "Tab_Color",    X = 310, W = 58 },
	{ Key = "Template", I18n = "Tab_Template", X = 372, W = 72 },
	{ Key = "Misc",     I18n = "Tab_Misc",     X = 448, W = 58 },
}

local pages, tabBtns = {}, {}
local function switchTab(key: string)
	for k, p in pairs(pages) do p.Visible = (k == key) end
	for k, b in pairs(tabBtns) do b.BackgroundTransparency = (k == key) and 0.12 or 0.52 end
end

for _, t in ipairs(tabOrder) do
	local b = Instance.new("TextButton", header)
	b.Size, b.Position, b.BackgroundColor3 = UDim2.fromOffset(t.W,26), UDim2.new(0,t.X,0.5,-13), Color3.fromRGB(122,74,245)
	b.Text, b.TextColor3, b.Font, b.TextSize, b.ZIndex = tr(t.I18n), Color3.new(1,1,1), Enum.Font.GothamBold, 10.5, 5
	Instance.new("UICorner", b).CornerRadius = UDim.new(0, 8)
	tabBtns[t.Key] = b
	onLangChanged(function() b.Text = tr(t.I18n) end)

	local p = Instance.new("ScrollingFrame", mainFrame)
	p.Size, p.Position, p.BackgroundTransparency, p.Visible, p.ZIndex = UDim2.new(1,0,1,-56), UDim2.fromOffset(0,56), 1, (t.Key == "Combat"), 3
	p.ScrollBarThickness, p.CanvasSize = 4, UDim2.fromOffset(0, 440)
	pages[t.Key] = p
	b.MouseButton1Click:Connect(function() switchTab(t.Key) end)
end

-- ==================== NEON PURPLE VI / EN SWITCH ====================
local NEON_PURPLE = Color3.fromRGB(185, 65, 255)
local NEON_GLOW = Color3.fromRGB(215, 130, 255)

local langPill = Instance.new("Frame", header)
langPill.Name = "LangSwitch"
langPill.Size, langPill.Position = UDim2.fromOffset(88, 28), UDim2.new(1, -126, 0.5, -14)
langPill.BackgroundColor3, langPill.BackgroundTransparency, langPill.ZIndex = Color3.fromRGB(18, 10, 32), 0.15, 6
Instance.new("UICorner", langPill).CornerRadius = UDim.new(1, 0)
local langPillStroke = Instance.new("UIStroke", langPill)
langPillStroke.Color, langPillStroke.Thickness = NEON_PURPLE, 1.6

local langThumb = Instance.new("Frame", langPill)
langThumb.Size, langThumb.Position = UDim2.new(0.5, -2, 1, -4), UDim2.fromOffset(2, 2)
langThumb.BackgroundColor3, langThumb.ZIndex = NEON_PURPLE, 7
Instance.new("UICorner", langThumb).CornerRadius = UDim.new(1, 0)
local langThumbStroke = Instance.new("UIStroke", langThumb)
langThumbStroke.Color, langThumbStroke.Thickness = NEON_GLOW, 1.2

local langBar = Instance.new("Frame", langThumb)
langBar.Size, langBar.Position = UDim2.new(0.55, 0, 0, 2), UDim2.new(0.225, 0, 1, -5)
langBar.BackgroundColor3, langBar.BorderSizePixel, langBar.ZIndex = Color3.fromRGB(245, 210, 255), 0, 8
Instance.new("UICorner", langBar).CornerRadius = UDim.new(1, 0)

local viBtn = Instance.new("TextButton", langPill)
viBtn.Size, viBtn.Position, viBtn.BackgroundTransparency = UDim2.fromScale(0.5, 1), UDim2.fromScale(0, 0), 1
viBtn.Text, viBtn.Font, viBtn.TextSize, viBtn.ZIndex = "VI", Enum.Font.GothamBold, 10.5, 9

local enBtn = Instance.new("TextButton", langPill)
enBtn.Size, enBtn.Position, enBtn.BackgroundTransparency = UDim2.fromScale(0.5, 1), UDim2.fromScale(0.5, 0), 1
enBtn.Text, enBtn.Font, enBtn.TextSize, enBtn.ZIndex = "EN", Enum.Font.GothamBold, 10.5, 9

local function setLanguage(lang: string)
	if lang ~= "vi" and lang ~= "en" then return end
	state.lang = lang
	local isVi = (lang == "vi")
	TweenService:Create(langThumb, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Position = isVi and UDim2.fromOffset(2, 2) or UDim2.new(0.5, 0, 0, 2),
	}):Play()
	viBtn.TextColor3 = isVi and Color3.new(1, 1, 1) or Color3.fromRGB(195, 165, 235)
	enBtn.TextColor3 = (not isVi) and Color3.new(1, 1, 1) or Color3.fromRGB(195, 165, 235)
	for _, fn in ipairs(langListeners) do fn() end
end

viBtn.MouseButton1Click:Connect(function() setLanguage("vi") end)
enBtn.MouseButton1Click:Connect(function() setLanguage("en") end)

-- ==================== ACTIVE USERS PILL ====================
local activePill = Instance.new("TextButton", screenGui)
activePill.Name = "KuroDeckActivePill"
activePill.Size, activePill.Position = UDim2.fromOffset(224, 46), UDim2.fromOffset(78, 20)
activePill.BackgroundColor3, activePill.BackgroundTransparency = Color3.fromRGB(14, 15, 18), 0.08
activePill.Text, activePill.AutoButtonColor, activePill.Active, activePill.ZIndex = "", false, true, 55
Instance.new("UICorner", activePill).CornerRadius = UDim.new(1, 0)
local activeStroke = Instance.new("UIStroke", activePill)
activeStroke.Color, activeStroke.Thickness = Color3.fromRGB(58, 62, 74), 1.2

local activeAvatar = Instance.new("ImageLabel", activePill)
activeAvatar.Size, activeAvatar.Position = UDim2.fromOffset(34, 34), UDim2.fromOffset(6, 6)
activeAvatar.BackgroundColor3, activeAvatar.Image, activeAvatar.ScaleType, activeAvatar.ZIndex =
	Color3.fromRGB(24, 20, 38), MINI_ICON_ID, Enum.ScaleType.Crop, 56
Instance.new("UICorner", activeAvatar).CornerRadius = UDim.new(1, 0)

local onlineDot = Instance.new("Frame", activePill)
onlineDot.Size, onlineDot.Position = UDim2.fromOffset(10, 10), UDim2.fromOffset(31, 4)
onlineDot.BackgroundColor3, onlineDot.BorderSizePixel, onlineDot.ZIndex = Color3.fromRGB(130, 235, 160), 0, 58
Instance.new("UICorner", onlineDot).CornerRadius = UDim.new(1, 0)
local dotStroke = Instance.new("UIStroke", onlineDot)
dotStroke.Color, dotStroke.Thickness = Color3.fromRGB(14, 15, 18), 1.6

local activeTitle = Instance.new("TextLabel", activePill)
activeTitle.Size, activeTitle.Position = UDim2.new(0, 106, 0, 18), UDim2.fromOffset(48, 6)
activeTitle.BackgroundTransparency, activeTitle.Text = 1, "KuroDeck"
activeTitle.TextXAlignment, activeTitle.Font, activeTitle.TextSize, activeTitle.ZIndex =
	Enum.TextXAlignment.Left, Enum.Font.GothamBold, 13, 57
activeTitle.TextColor3 = Color3.new(1, 1, 1)

local activeSub = Instance.new("TextLabel", activePill)
activeSub.Size, activeSub.Position = UDim2.new(0, 114, 0, 15), UDim2.fromOffset(48, 23)
activeSub.BackgroundTransparency, activeSub.TextXAlignment = 1, Enum.TextXAlignment.Left
activeSub.Font, activeSub.TextSize, activeSub.ZIndex = Enum.Font.GothamMedium, 10.5, 57
activeSub.TextColor3 = Color3.fromRGB(148, 154, 168)

local waveHeights = { 0.35, 0.85, 0.55, 1.0, 0.35 }
local waveBars = {}
local waveHolder = Instance.new("Frame", activePill)
waveHolder.Size, waveHolder.Position = UDim2.fromOffset(26, 20), UDim2.new(1, -74, 0.5, -10)
waveHolder.BackgroundTransparency, waveHolder.ZIndex = 1, 57
for i, h in ipairs(waveHeights) do
	local bar = Instance.new("Frame", waveHolder)
	bar.Size = UDim2.fromOffset(3, math.max(3, math.floor(16 * h)))
	bar.Position = UDim2.fromOffset((i - 1) * 5, math.floor((20 - 16 * h) / 2))
	bar.BackgroundColor3, bar.BorderSizePixel, bar.ZIndex = Color3.fromRGB(235, 240, 250), 0, 58
	Instance.new("UICorner", bar).CornerRadius = UDim.new(1, 0)
	waveBars[i] = bar
end

local activeBadge = Instance.new("TextLabel", activePill)
activeBadge.Size, activeBadge.Position = UDim2.fromOffset(34, 34), UDim2.new(1, -40, 0.5, -17)
activeBadge.BackgroundColor3, activeBadge.Font, activeBadge.TextSize, activeBadge.ZIndex =
	Color3.fromRGB(36, 38, 44), Enum.Font.GothamBold, 12.5, 57
activeBadge.TextColor3 = Color3.fromRGB(235, 238, 245)
Instance.new("UICorner", activeBadge).CornerRadius = UDim.new(1, 0)

local statusLbl: TextLabel

local function syncActivePill()
	local n = math.max(0, math.floor(state.activeUsers))
	activeSub.Text = string.format(tr("ActiveLabel"), n)
	activeBadge.Text = tostring(n)
	onlineDot.BackgroundColor3 = (state.activeSource == "api") and Color3.fromRGB(130, 235, 160) or Color3.fromRGB(190, 140, 255)
end
onLangChanged(syncActivePill)

local function refreshActiveUsers()
	local fallbackCount = #Players:GetPlayers()
	if PRESENCE_ENDPOINT ~= "" then
		local ok, res = pcall(function()
			local req = (syn and syn.request) or (http and http.request) or request
			if req then
				local r = req({ Url = PRESENCE_ENDPOINT, Method = "GET" })
				return r and r.Body
			end
			return game:HttpGet(PRESENCE_ENDPOINT)
		end)
		if ok and type(res) == "string" and res ~= "" then
			local decodedOk, decoded = pcall(function() return HttpService:JSONDecode(res) end)
			local val = decodedOk and type(decoded) == "table" and (decoded.active or decoded.count or decoded.users)
			if type(val) == "number" then
				state.activeUsers = val
				state.activeSource = "api"
				syncActivePill()
				return
			end
		end
	end
	state.activeUsers = fallbackCount
	state.activeSource = "server"
	syncActivePill()
end

activePill.MouseButton1Click:Connect(function()
	refreshActiveUsers()
	if statusLbl then
		local src = (state.activeSource == "api") and "API" or "Server"
		statusLbl.Text = string.format(tr("ActiveRefreshed"), state.activeUsers, src)
	end
end)

trackConn(Players.PlayerAdded:Connect(function()
	if state.activeSource == "server" then refreshActiveUsers() end
end))
trackConn(Players.PlayerRemoving:Connect(function()
	if state.activeSource == "server" then task.defer(refreshActiveUsers) end
end))

task.spawn(function()
	refreshActiveUsers()
	while playerGui.Parent do
		task.wait(PRESENCE_POLL_INTERVAL)
		refreshActiveUsers()
	end
end)

-- ==================== COLOR TAB ====================
local wheelSize = 132
local wheel = Instance.new("Frame", pages.Color)
wheel.Size, wheel.Position, wheel.BackgroundColor3, wheel.ZIndex = UDim2.fromOffset(wheelSize,wheelSize), UDim2.fromOffset(18,10), Color3.new(1,1,1), 4
Instance.new("UICorner", wheel).CornerRadius = UDim.new(1, 0)
local wheelGrad = Instance.new("UIGradient", wheel)
wheelGrad.Color = ColorSequence.new({
	ColorSequenceKeypoint.new(0.00, Color3.fromHSV(0,1,1)), ColorSequenceKeypoint.new(0.25, Color3.fromHSV(0.25,1,1)),
	ColorSequenceKeypoint.new(0.50, Color3.fromHSV(0.5,1,1)),  ColorSequenceKeypoint.new(0.75, Color3.fromHSV(0.75,1,1)),
	ColorSequenceKeypoint.new(1.00, Color3.fromHSV(1,1,1)),
})
local pickerDot = Instance.new("Frame", wheel)
pickerDot.Size, pickerDot.Position, pickerDot.AnchorPoint, pickerDot.BackgroundColor3, pickerDot.ZIndex =
	UDim2.fromOffset(16,16), UDim2.fromScale(0.5,0.5), Vector2.new(0.5,0.5), state.selected, 6
Instance.new("UICorner", pickerDot).CornerRadius = UDim.new(1, 0)

local swatch = Instance.new("Frame", pages.Color)
swatch.Size, swatch.Position, swatch.BackgroundColor3, swatch.ZIndex = UDim2.fromOffset(36,36), UDim2.fromOffset(166,10), state.selected, 4
Instance.new("UICorner", swatch).CornerRadius = UDim.new(0, 8)

local function syncColorUI()
	state.selected = Color3.fromHSV(state.hue, state.sat, state.val)
	swatch.BackgroundColor3, pickerDot.BackgroundColor3 = state.selected, state.selected
	local a = (state.hue * math.pi * 2) - math.pi
	local r = math.clamp(state.sat, 0.15, 1) * (wheelSize / 2)
	pickerDot.Position = UDim2.fromOffset(wheelSize/2 + math.cos(a)*r, wheelSize/2 + math.sin(a)*r)
end

local pickingWheel = false
local function pickAt(position)
	local rad = wheel.AbsoluteSize.X / 2
	if rad <= 0 then return end
	local d = Vector2.new(position.X, position.Y) - (wheel.AbsolutePosition + Vector2.new(rad, rad))
	state.sat = math.clamp(math.min(d.Magnitude, rad) / rad, 0.15, 1)
	state.hue = ((math.atan2(d.Y, d.X) + math.pi) / (math.pi * 2)) % 1
	syncColorUI()
end
wheel.InputBegan:Connect(function(i)
	if isPointer(i) then pickingWheel = true; pickAt(i.Position) end
end)
trackConn(UserInputService.InputChanged:Connect(function(i)
	if pickingWheel and isPointerMove(i) then pickAt(i.Position) end
end))
trackConn(UserInputService.InputEnded:Connect(function(i)
	if isPointer(i) then pickingWheel = false end
end))

local paletteFrame = Instance.new("Frame", pages.Color)
paletteFrame.Size, paletteFrame.Position, paletteFrame.BackgroundColor3, paletteFrame.BackgroundTransparency, paletteFrame.ZIndex =
	UDim2.fromOffset(230,94), UDim2.fromOffset(214,10), Color3.fromRGB(24,19,44), 0.65, 4
Instance.new("UICorner", paletteFrame).CornerRadius = UDim.new(0, 12)
local gridLayout = Instance.new("UIGridLayout", paletteFrame); gridLayout.CellSize, gridLayout.CellPadding = UDim2.fromOffset(26,26), UDim2.fromOffset(7,7)
local gridPad = Instance.new("UIPadding", paletteFrame); gridPad.PaddingTop, gridPad.PaddingLeft = UDim.new(0,8), UDim.new(0,8)

local function renderPalette()
	for _, c in ipairs(paletteFrame:GetChildren()) do if c:IsA("TextButton") then c:Destroy() end end
	for _, item in ipairs(lockedColors) do
		local d = Instance.new("TextButton", paletteFrame)
		d.BackgroundColor3, d.Text, d.ZIndex = item.Color, item.Label or "", 5
		d.TextColor3 = item.DarkText and Color3.fromRGB(20,20,20) or Color3.new(1,1,1)
		d.Font, d.TextSize = Enum.Font.GothamBold, 10
		Instance.new("UICorner", d).CornerRadius = UDim.new(1, 0)
		d.MouseButton1Click:Connect(function() state.hue, state.sat, state.val = item.Color:ToHSV(); syncColorUI() end)
	end
	for _, col in ipairs(addedColors) do
		local d = Instance.new("TextButton", paletteFrame)
		d.BackgroundColor3, d.Text, d.ZIndex = col, "", 5
		Instance.new("UICorner", d).CornerRadius = UDim.new(1, 0)
		d.MouseButton1Click:Connect(function() state.hue, state.sat, state.val = col:ToHSV(); syncColorUI() end)
	end
end
renderPalette()

statusLbl = Instance.new("TextLabel", pages.Color)
statusLbl.Size, statusLbl.Position, statusLbl.BackgroundTransparency, statusLbl.TextXAlignment =
	UDim2.new(1,-36,0,24), UDim2.fromOffset(18,162), 1, Enum.TextXAlignment.Left
statusLbl.TextColor3, statusLbl.Font, statusLbl.TextSize, statusLbl.ZIndex, statusLbl.Text =
	Color3.new(1,1,1), Enum.Font.GothamBold, 12, 4, tr("ReadyStatus")

local function makeAction(i18nKey, x, w, bg)
	local b = Instance.new("TextButton", pages.Color)
	b.Size, b.Position, b.BackgroundColor3 = UDim2.fromOffset(w,44), UDim2.fromOffset(x,240), bg
	b.Text, b.TextColor3, b.Font, b.TextSize, b.ZIndex = tr(i18nKey), Color3.new(1,1,1), Enum.Font.GothamBold, 12, 4
	Instance.new("UICorner", b).CornerRadius = UDim.new(0, 9)
	onLangChanged(function() b.Text = tr(i18nKey) end)
	return b
end

local assignBtn = makeAction("AssignGroup", 18, 118, Color3.fromRGB(132,68,255))
local addBtn = makeAction("AddColor", 144, 118, Color3.fromRGB(78,92,245))
local confirmBtn = makeAction("ApplyVFX", 270, 156, Color3.fromRGB(38,175,108))
local clearBtn = makeAction("ClearVFX", 434, 132, Color3.fromRGB(224,118,34))
local clearAllBtn = makeAction("ClearAll", 574, 128, Color3.fromRGB(214,58,86))

assignBtn.MouseButton1Click:Connect(function() groupAssignments[state.activeGroup] = state.selected; statusLbl.Text = tr("Assigned") .. state.activeGroup end)
addBtn.MouseButton1Click:Connect(function() table.insert(addedColors, state.selected); renderPalette() end)
confirmBtn.MouseButton1Click:Connect(function() state.applied = true; table.insert(confirmedColors, state.selected); resetColors(); sweepSeedTargets(); statusLbl.Text = tr("VfxEnabled") end)
clearBtn.MouseButton1Click:Connect(function() state.applied = false; table.clear(confirmedColors); resetColors(); statusLbl.Text = tr("VfxCleared") end)
clearAllBtn.MouseButton1Click:Connect(function() state.applied = false; table.clear(addedColors); table.clear(confirmedColors); renderPalette(); resetColors(); statusLbl.Text = tr("AllCleared") end)

-- ==================== TEMPLATE TAB ====================
local tplGrid = Instance.new("Frame", pages.Template)
tplGrid.Size, tplGrid.Position, tplGrid.BackgroundTransparency, tplGrid.ZIndex = UDim2.new(1,-36,0,220), UDim2.fromOffset(18,18), 1, 4
local tplLayout = Instance.new("UIGridLayout", tplGrid); tplLayout.CellSize, tplLayout.CellPadding = UDim2.new(0.49,0,0,64), UDim2.new(0.02,0,0,10)
for _, preset in ipairs(colorPresets) do
	local card = Instance.new("TextButton", tplGrid)
	card.BackgroundColor3, card.BackgroundTransparency = Color3.fromRGB(22,18,40), 0.52
	card.Text, card.TextColor3, card.Font, card.TextSize, card.ZIndex =
		preset.Name .. " • " .. preset.Desc, Color3.new(1,1,1), Enum.Font.GothamBold, 11.5, 5
	Instance.new("UICorner", card).CornerRadius = UDim.new(0, 12)
	Instance.new("UIStroke", card).Color = preset.Accent
	card.MouseButton1Click:Connect(function()
		groupAssignments.ParticleTrail, groupAssignments.BeamLight, groupAssignments.PartMesh = preset.Particle, preset.Beam, preset.Part
		state.hue, state.sat, state.val = preset.Particle:ToHSV(); syncColorUI()
		state.applied = true; resetColors(); sweepSeedTargets()
		statusLbl.Text = tr("Preset") .. preset.Name
	end)
end

-- ==================== MOVEMENT TAB ====================
local activeSliderDrag: ((number) -> ())? = nil

local function makeSliderBox(parent, y, labelKey, minVal, maxVal, initVal, onChanged)
	local box = Instance.new("Frame", parent)
	box.Size, box.Position, box.BackgroundColor3, box.BackgroundTransparency, box.Visible, box.ZIndex =
		UDim2.new(1,-36,0,46), UDim2.fromOffset(18,y), Color3.fromRGB(18,14,34), 0.35, false, 5
	Instance.new("UICorner", box).CornerRadius = UDim.new(0, 10)
	local lbl = Instance.new("TextLabel", box)
	lbl.Size, lbl.Position, lbl.BackgroundTransparency, lbl.TextXAlignment =
		UDim2.new(1,-20,0,18), UDim2.fromOffset(10,4), 1, Enum.TextXAlignment.Left
	lbl.TextColor3, lbl.Font, lbl.TextSize, lbl.ZIndex = Color3.new(1,1,1), Enum.Font.GothamBold, 11.5, 6
	local track = Instance.new("Frame", box)
	track.Size, track.Position, track.BackgroundColor3, track.ZIndex =
		UDim2.new(1,-20,0,8), UDim2.fromOffset(10,28), Color3.fromRGB(58,48,92), 6
	Instance.new("UICorner", track).CornerRadius = UDim.new(1, 0)
	local fill = Instance.new("Frame", track)
	fill.BackgroundColor3, fill.ZIndex = Color3.fromRGB(122,74,245), 7
	Instance.new("UICorner", fill).CornerRadius = UDim.new(1, 0)
	local knob = Instance.new("Frame", track)
	knob.Size, knob.AnchorPoint, knob.BackgroundColor3, knob.ZIndex =
		UDim2.fromOffset(18,18), Vector2.new(0.5,0.5), Color3.new(1,1,1), 8
	Instance.new("UICorner", knob).CornerRadius = UDim.new(1, 0)
	local currentVal = initVal
	local function show(val)
		currentVal = val
		local alpha = math.clamp((val - minVal) / (maxVal - minVal), 0, 1)
		fill.Size = UDim2.fromScale(alpha, 1)
		knob.Position = UDim2.new(alpha, 0, 0.5, 0)
		lbl.Text = string.format("%s: %d", tr(labelKey), val)
	end
	local function setFromX(absX: number)
		local alpha = math.clamp((absX - track.AbsolutePosition.X) / math.max(track.AbsoluteSize.X, 1), 0, 1)
		local val = math.floor(minVal + alpha * (maxVal - minVal) + 0.5)
		show(val)
		onChanged(val)
	end
	show(initVal)
	onLangChanged(function() show(currentVal) end)
	local hit = Instance.new("TextButton", box)
	hit.Size, hit.Position, hit.BackgroundTransparency, hit.Text, hit.ZIndex =
		UDim2.new(1,-12,0,34), UDim2.fromOffset(6,12), 1, "", 9
	hit.InputBegan:Connect(function(inp)
		if isPointer(inp) then activeSliderDrag = setFromX; setFromX(inp.Position.X) end
	end)
	return box
end

local function makeToggle(parent, y, titleKey, callback)
	local btn = Instance.new("TextButton", parent)
	btn.Size, btn.Position, btn.BackgroundColor3, btn.BackgroundTransparency =
		UDim2.new(1,-36,0,46), UDim2.fromOffset(18,y), Color3.fromRGB(26,20,46), 0.35
	btn.TextColor3, btn.Font, btn.TextSize, btn.ZIndex = Color3.new(1,1,1), Enum.Font.GothamBold, 13, 5
	Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 10)
	local setCheck, setLabel = styleCheck(btn, tr(titleKey))
	local enabled = false
	onLangChanged(function() setLabel(tr(titleKey)); setCheck(enabled) end)
	btn.MouseButton1Click:Connect(function()
		enabled = not enabled
		setCheck(enabled)
		callback(enabled)
	end)
	return btn
end

local speedSliderBox = makeSliderBox(pages.Movement, 68, "WalkSpeed", CONFIG.MinSpeed, CONFIG.MaxSpeed, state.speedValue, function(v)
	state.speedValue = v; if state.speedBoost then applyMovementStats() end
end)
local jumpSliderBox = makeSliderBox(pages.Movement, 180, "JumpPower", CONFIG.MinJump, CONFIG.MaxJump, state.jumpValue, function(v)
	state.jumpValue = v; if state.highJump then applyMovementStats() end
end)

local speedBtn, jumpBtn, waterBtn
local function layoutMovementTab()
	local y = 14
	speedBtn.Position = UDim2.fromOffset(18, y); y += 52
	speedSliderBox.Visible = state.speedBoost
	if state.speedBoost then speedSliderBox.Position = UDim2.fromOffset(18, y); y += 54 end
	jumpBtn.Position = UDim2.fromOffset(18, y); y += 52
	jumpSliderBox.Visible = state.highJump
	if state.highJump then jumpSliderBox.Position = UDim2.fromOffset(18, y); y += 54 end
	waterBtn.Position = UDim2.fromOffset(18, y)
end

speedBtn = makeToggle(pages.Movement, 14, "SpeedBoost", function(v) state.speedBoost = v; applyMovementStats(); layoutMovementTab() end)
jumpBtn = makeToggle(pages.Movement, 120, "HighJump", function(v) state.highJump = v; applyMovementStats(); layoutMovementTab() end)
waterBtn = makeToggle(pages.Movement, 226, "WalkOnWater", function(v) state.walkOnWater = v; waterPart.CanCollide = v end)
layoutMovementTab()

-- ==================== MISC TAB ====================
makeToggle(pages.Misc, 14, "AutoRaceV3", function(v) state.autoV3 = v end)
makeToggle(pages.Misc, 68, "AutoRaceV4", function(v) state.autoV4 = v end)
makeToggle(pages.Misc, 122, "FixLag", function(v)
	applyLuaFixLag(v); statusLbl.Text = v and tr("FixLagOn") or tr("FixLagOff")
end)

local cfgBox = Instance.new("Frame", pages.Misc)
cfgBox.Size, cfgBox.Position, cfgBox.BackgroundColor3, cfgBox.BackgroundTransparency, cfgBox.ZIndex =
	UDim2.new(1,-36,0,152), UDim2.fromOffset(18,178), Color3.fromRGB(18,14,34), 0.35, 5
Instance.new("UICorner", cfgBox).CornerRadius = UDim.new(0, 12)
Instance.new("UIStroke", cfgBox).Color = Color3.fromRGB(122,74,245)

local cfgTitle = Instance.new("TextLabel", cfgBox)
cfgTitle.Size, cfgTitle.Position, cfgTitle.BackgroundTransparency, cfgTitle.TextXAlignment =
	UDim2.new(1,-20,0,22), UDim2.fromOffset(10,6), 1, Enum.TextXAlignment.Left
cfgTitle.TextColor3, cfgTitle.Font, cfgTitle.TextSize, cfgTitle.ZIndex = Color3.new(1,1,1), Enum.Font.GothamBold, 12, 6
cfgTitle.Text = tr("CfgTitle")

local cfgInput = Instance.new("TextBox", cfgBox)
cfgInput.Size, cfgInput.Position, cfgInput.BackgroundColor3, cfgInput.BackgroundTransparency =
	UDim2.new(1,-20,0,66), UDim2.fromOffset(10,32), Color3.fromRGB(10,8,20), 0.2
cfgInput.Text, cfgInput.PlaceholderText, cfgInput.ClearTextOnFocus = DEFAULT_CONFIG_TEXT, tr("CfgPlaceholder"), false
cfgInput.TextColor3, cfgInput.PlaceholderColor3, cfgInput.Font, cfgInput.TextSize =
	Color3.fromRGB(235,240,255), Color3.fromRGB(140,145,175), Enum.Font.Code, 11
cfgInput.TextXAlignment, cfgInput.TextYAlignment, cfgInput.TextWrapped, cfgInput.MultiLine, cfgInput.ZIndex =
	Enum.TextXAlignment.Left, Enum.TextYAlignment.Top, true, true, 6
Instance.new("UICorner", cfgInput).CornerRadius = UDim.new(0, 8)

local function makeCfgButton(i18nKey, x, w, color)
	local b = Instance.new("TextButton", cfgBox)
	b.Size, b.Position, b.BackgroundColor3 = UDim2.fromOffset(w,36), UDim2.fromOffset(x,106), color
	b.Text, b.TextColor3, b.Font, b.TextSize, b.ZIndex = tr(i18nKey), Color3.new(1,1,1), Enum.Font.GothamBold, 12, 6
	Instance.new("UICorner", b).CornerRadius = UDim.new(0, 8)
	onLangChanged(function() b.Text = tr(i18nKey) end)
	return b
end
local applyCfgBtn = makeCfgButton("Apply", 10, 140, Color3.fromRGB(38,175,108))
local resetCfgBtn = makeCfgButton("Reset", 158, 132, Color3.fromRGB(78,92,245))

local cfgStatus = Instance.new("TextLabel", cfgBox)
cfgStatus.Size, cfgStatus.Position, cfgStatus.BackgroundTransparency, cfgStatus.TextXAlignment =
	UDim2.new(1,-306,0,36), UDim2.fromOffset(298,106), 1, Enum.TextXAlignment.Left
cfgStatus.TextColor3, cfgStatus.Font, cfgStatus.TextSize, cfgStatus.ZIndex, cfgStatus.TextWrapped =
	Color3.fromRGB(190,255,215), Enum.Font.GothamBold, 11, 6, true
cfgStatus.Text = tr("Idle")

onLangChanged(function()
	cfgTitle.Text = tr("CfgTitle")
	cfgInput.PlaceholderText = tr("CfgPlaceholder")
	if cfgStatus.Text == I18N.en.Idle or cfgStatus.Text == I18N.vi.Idle then
		cfgStatus.Text = tr("Idle")
	end
end)

applyCfgBtn.MouseButton1Click:Connect(function()
	local ok, msg = applyFixLagConfigCode(cfgInput.Text)
	cfgStatus.TextColor3 = ok and Color3.fromRGB(130,255,175) or Color3.fromRGB(255,125,125)
	cfgStatus.Text = msg
	statusLbl.Text = msg
end)
resetCfgBtn.MouseButton1Click:Connect(function()
	cfgInput.Text = DEFAULT_CONFIG_TEXT
	local ok, msg = applyFixLagConfigCode(cfgInput.Text)
	cfgStatus.TextColor3 = ok and Color3.fromRGB(130,255,175) or Color3.fromRGB(255,125,125)
	cfgStatus.Text = tr("DefaultRestored")
	statusLbl.Text = msg
end)
applyFixLagConfigCode(DEFAULT_CONFIG_TEXT)

-- ==================== MINI CIRCLE ====================
local miniCircle = Instance.new("ImageButton", screenGui)
miniCircle.Name = "KuroDeckMiniButton"
miniCircle.Size, miniCircle.Position = UDim2.fromOffset(54, 54), UDim2.fromOffset(16, 16)
miniCircle.BackgroundColor3 = Color3.fromRGB(22, 16, 40)
miniCircle.Image, miniCircle.ScaleType = MINI_ICON_ID, Enum.ScaleType.Crop
miniCircle.AutoButtonColor, miniCircle.Active, miniCircle.ZIndex = true, true, 50
Instance.new("UICorner", miniCircle).CornerRadius = UDim.new(1, 0)
local miniStroke = Instance.new("UIStroke", miniCircle)
miniStroke.Color, miniStroke.Thickness = Color3.fromRGB(122, 74, 245), 2

local minBtn = Instance.new("TextButton", header)
minBtn.Size, minBtn.Position, minBtn.BackgroundTransparency, minBtn.Text =
	UDim2.fromOffset(30, 24), UDim2.new(1, -34, 0.5, -12), 1, "—"
minBtn.TextColor3, minBtn.Font, minBtn.ZIndex = Color3.new(1, 1, 1), Enum.Font.GothamBold, 5

local function toggleMenu()
	mainFrame.Visible = not mainFrame.Visible
	miniCircle.Visible = true
end

local function makeDraggable(button)
	local dragging, dragged = false, false
	local dragStart, startPos = Vector2.zero, button.Position
	button.InputBegan:Connect(function(inp)
		if isPointer(inp) then
			dragging, dragged = true, false
			dragStart, startPos = Vector2.new(inp.Position.X, inp.Position.Y), button.Position
		end
	end)
	trackConn(UserInputService.InputChanged:Connect(function(inp)
		if dragging and isPointerMove(inp) then
			local delta = Vector2.new(inp.Position.X, inp.Position.Y) - dragStart
			if delta.Magnitude > 4 then dragged = true end
			button.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
		end
	end))
	trackConn(UserInputService.InputEnded:Connect(function(inp)
		if isPointer(inp) then dragging = false end
	end))
	return function() return dragged end
end

local miniDragged = makeDraggable(miniCircle)
makeDraggable(activePill)
minBtn.MouseButton1Click:Connect(toggleMenu)
miniCircle.MouseButton1Click:Connect(function()
	if not miniDragged() then toggleMenu() end
end)

trackConn(UserInputService.InputChanged:Connect(function(inp)
	if activeSliderDrag and isPointerMove(inp) then activeSliderDrag(inp.Position.X) end
end))
trackConn(UserInputService.InputEnded:Connect(function(inp)
	if isPointer(inp) then activeSliderDrag = nil end
end))
trackConn(UserInputService.InputBegan:Connect(function(i, processed)
	if not processed and i.KeyCode == Enum.KeyCode.RightShift then toggleMenu() end
end))

trackConn(workspace.DescendantAdded:Connect(enqueue))
if workspace.CurrentCamera then trackConn(workspace.CurrentCamera.DescendantAdded:Connect(enqueue)) end

trackConn(RunService.RenderStepped:Connect(function(dt)
	if state.speedBoost or state.highJump then applyMovementStats(dt) end
end))

trackConn(RunService.Heartbeat:Connect(function()
	rgbGrad.Rotation = (rgbGrad.Rotation + 1.2) % 360
	local t = os.clock() * 4.5
	for i, bar in ipairs(waveBars) do
		local amp = 0.35 + 0.65 * math.abs(math.sin(t + i * 0.9))
		local h = math.max(3, math.floor(16 * amp))
		bar.Size = UDim2.fromOffset(3, h)
		bar.Position = UDim2.fromOffset((i - 1) * 5, math.floor((20 - h) / 2))
	end
	if state.walkOnWater and player.Character then
		local root = player.Character:FindFirstChild("HumanoidRootPart")
		if root then waterPart.Position = Vector3.new(root.Position.X, CONFIG.WaterOffsetY, root.Position.Z) end
	end
	local now = os.clock()
	for obj, e in pairs(activeLocks) do
		if (not obj.Parent) or now > e.expiresAt then releaseLock(obj) end
	end
	if not state.applied then return end
	local n = 0
	while #queue > 0 and n < CONFIG.QueueBudget do
		local obj = table.remove(queue, 1)
		queuedSet[obj] = nil
		if obj and obj.Parent then paintObject(obj); attachLock(obj) end
		n += 1
	end
end))

screenGui.Destroying:Once(function()
	state.applied = false; state.speedBoost = false; state.highJump = false; state.autoV3 = false; state.autoV4 = false
	applyMovementStats()
	if state.fixLag then applyLuaFixLag(false) end
	resetColors()
	for _, c in ipairs(connections) do c:Disconnect() end
	waterPart:Destroy()
end)

-- ==================== COMBAT & ESP MODULE ====================
local function buildCombatAndEsp()
	local CollectionService = game:GetService("CollectionService")
	local addonConns: { RBXScriptConnection } = {}
	local function bindAddon(sig, fn)
		table.insert(addonConns, sig:Connect(fn))
	end

	local Config = {
		NormalInterval = 0.4, FastInterval = 0.12, NearRadius = 12, FarRadius = 55,
		SilentRange = 300, FovRadius = 150, AimbotFov = 180, AimSmooth = 0.22,
		SoruRange = 180,
		V3Key = Enum.KeyCode.T, V4Key = Enum.KeyCode.Y, AbilityInterval = 2, AbilityRange = 100,
		WaterHeight = 112,
		AttackRemote = "RE/RegisterAttack", HitRemote = "RE/RegisterHit",
		ProjectileSpeed = 200,
		MaxLead = 0.5,
		HakiInterval = 1.5,
	}

	local State = {
		TargetMode = "Player",
		Silent = false, Silent360 = false, SoruAim = false, Aimbot = false, Fast = false, Far = false, Attack = false,
		V3 = false, V4 = false, WaterPlane = false, AutoKen = false, AutoHaki = false,
	}

	local function makeAddonBtn(parent, text, x, y, w)
		local btn = Instance.new("TextButton", parent)
		btn.Size, btn.Position, btn.BackgroundColor3 = UDim2.fromOffset(w, 34), UDim2.fromOffset(x, y), Color3.fromRGB(26, 20, 46)
		btn.Text, btn.TextColor3, btn.Font, btn.TextSize, btn.ZIndex = text, Color3.new(1, 1, 1), Enum.Font.GothamBold, 11.5, 5
		Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 9)
		return btn
	end

	local refreshers = {}
	local function makeAddonToggle(parent, key, labelKey, y, onChange, x, w)
		local btn = makeAddonBtn(parent, "", x or 18, y, w or 320)
		local setCheck, setLabel = styleCheck(btn, tr(labelKey))
		local function refresh() setCheck(State[key]) end
		refresh()
		refreshers[key] = refresh
		onLangChanged(function() setLabel(tr(labelKey)); refresh() end)
		btn.MouseButton1Click:Connect(function()
			State[key] = not State[key]
			refresh()
			if onChange then onChange(State[key]) end
		end)
		return btn
	end

	local function makeAddonStepper(parent, key, labelKey, x, y, w, step, low, high)
		local minus = makeAddonBtn(parent, "-", x, y, 34)
		local valBtn = makeAddonBtn(parent, "", x + 40, y, w - 80)
		local plus = makeAddonBtn(parent, "+", x + w - 34, y, 34)
		local function sync()
			Config[key] = math.clamp(Config[key], low, high)
			valBtn.Text = tr(labelKey) .. ": " .. string.format("%g", Config[key])
		end
		sync()
		onLangChanged(sync)
		minus.MouseButton1Click:Connect(function() Config[key] -= step; sync() end)
		plus.MouseButton1Click:Connect(function() Config[key] += step; sync() end)
	end

	local combatStatus = Instance.new("TextLabel", pages.Combat)
	combatStatus.Size, combatStatus.Position, combatStatus.BackgroundTransparency, combatStatus.TextXAlignment =
		UDim2.new(1, -36, 0, 24), UDim2.fromOffset(18, 6), 1, Enum.TextXAlignment.Left
	combatStatus.TextColor3, combatStatus.Font, combatStatus.TextSize, combatStatus.ZIndex =
		Color3.fromRGB(190, 255, 215), Enum.Font.GothamBold, 11.5, 5

	local lockedTarget: Model? = nil

	local modeBtn = makeAddonBtn(pages.Combat, "", 18, 34, 320)
	modeBtn.BackgroundColor3 = Color3.fromRGB(122, 74, 245)

	local function syncCombatLabels()
		combatStatus.Text = string.format(tr("CombatReady"), State.TargetMode)
		modeBtn.Text = string.format(tr("TargetBtn"), string.upper(State.TargetMode))
	end
	syncCombatLabels()
	onLangChanged(syncCombatLabels)

	modeBtn.MouseButton1Click:Connect(function()
		State.TargetMode = (State.TargetMode == "Player") and "Mob" or "Player"
		lockedTarget = nil
		syncCombatLabels()
		combatStatus.Text = string.format(tr("TargetSwitched"), State.TargetMode)
	end)

	local floatMode: string? = nil
	local floatBtn = Instance.new("TextButton", screenGui)
	floatBtn.Size, floatBtn.Position = UDim2.fromOffset(62, 62), UDim2.new(1, -90, 0.5, -31)
	floatBtn.Font, floatBtn.TextSize, floatBtn.TextColor3 = Enum.Font.GothamBold, 12, Color3.new(1, 1, 1)
	floatBtn.Visible, floatBtn.Active, floatBtn.ZIndex = false, true, 60
	Instance.new("UICorner", floatBtn).CornerRadius = UDim.new(0, 16)
	local floatStroke = Instance.new("UIStroke", floatBtn)
	floatStroke.Color, floatStroke.Thickness, floatStroke.ApplyStrokeMode = Color3.new(1, 1, 1), 1.5, Enum.ApplyStrokeMode.Border
	local floatDragged = makeDraggable(floatBtn)

	local function refreshFloat()
		floatBtn.Visible = floatMode ~= nil
		if floatMode then
			local on = State[floatMode]
			local tag = (floatMode == "Silent360") and "AIM 360" or (floatMode == "SoruAim" and "SORU" or "AIM")
			floatBtn.Text = tag .. "\n" .. (on and ("✓ " .. tr("FloatOn")) or tr("FloatOff"))
			floatBtn.BackgroundColor3 = on and Color3.fromRGB(45, 125, 255) or Color3.fromRGB(26, 20, 46)
		end
	end
	onLangChanged(refreshFloat)

	local function onSilentMenu(changed, other)
		if State[changed] then
			State[other] = false
			refreshers[other]()
			floatMode = changed
		elseif floatMode == changed then
			floatMode = nil
		end
		lockedTarget = nil
		refreshFloat()
	end

	floatBtn.MouseButton1Click:Connect(function()
		if floatDragged() or not floatMode then return end
		State[floatMode] = not State[floatMode]
		refreshers[floatMode]()
		lockedTarget = nil
		refreshFloat()
	end)

	makeAddonToggle(pages.Combat, "Silent", "Silent", 74, function() onSilentMenu("Silent", "Silent360") end)
	makeAddonToggle(pages.Combat, "Silent360", "Silent360", 114, function() onSilentMenu("Silent360", "Silent") end)
	makeAddonToggle(pages.Combat, "SoruAim", "SoruAim", 154, function(on)
		if on then floatMode = "SoruAim" elseif floatMode == "SoruAim" then floatMode = nil end
		refreshFloat()
	end)
	makeAddonToggle(pages.Combat, "Aimbot", "Aimbot", 194)
	makeAddonToggle(pages.Combat, "Fast", "Fast", 234)
	makeAddonToggle(pages.Combat, "Far", "Far", 274)
	makeAddonToggle(pages.Combat, "Attack", "Attack", 314)
	pages.Combat.CanvasSize = UDim2.fromOffset(0, 368)

	makeAddonStepper(pages.Combat, "SilentRange", "SilentRange", 350, 34, 340, 25, 50, 1000)
	makeAddonStepper(pages.Combat, "FovRadius", "FovRadius", 350, 74, 340, 25, 50, 600)
	makeAddonStepper(pages.Combat, "SoruRange", "SoruRange", 350, 114, 340, 20, 40, 500)
	makeAddonStepper(pages.Combat, "FarRadius", "FarRadius", 350, 154, 340, 5, 15, 95)
	makeAddonStepper(pages.Combat, "AimbotFov", "AimbotFov", 350, 194, 340, 20, 50, 500)
	local hookStatusBtn = makeAddonBtn(pages.Combat, tr("HookCheck"), 350, 234, 340)

	local recording, records, seen = false, {}, {}
	local logBtn = makeAddonBtn(pages.Combat, tr("LogSkills"), 350, 274, 340)
	onLangChanged(function()
		if not recording then logBtn.Text = tr("LogSkills") end
	end)

	local function isTargetValid(model: Model?): (boolean, BasePart?)
		if not model or not model.Parent then return false, nil end
		local hum = model:FindFirstChildOfClass("Humanoid")
		local root = model:FindFirstChild("HumanoidRootPart") :: BasePart?
		if not hum or not root or hum.Health <= 0 then return false, nil end
		local plr = Players:GetPlayerFromCharacter(model)
		if State.TargetMode == "Player" then
			if not plr or plr == player then return false, nil end
		else
			local enemies = workspace:FindFirstChild("Enemies")
			if not enemies or model.Parent ~= enemies or plr ~= nil then return false, nil end
		end
		return true, root
	end

	local function targetModels()
		local models = {}
		if State.TargetMode == "Player" then
			for _, plr in ipairs(Players:GetPlayers()) do
				if plr ~= player and plr.Character then table.insert(models, plr.Character) end
			end
		else
			local enemies = workspace:FindFirstChild("Enemies")
			if enemies then
				for _, mob in ipairs(enemies:GetChildren()) do
					if Players:GetPlayerFromCharacter(mob) == nil then table.insert(models, mob) end
				end
			end
		end
		return models
	end

	local function getCombatTargets(origin: Vector3, maxDist: number)
		local out = {}
		for _, model in ipairs(targetModels()) do
			local hum = model:FindFirstChildOfClass("Humanoid")
			local root = model:FindFirstChild("HumanoidRootPart") :: BasePart?
			if hum and root and hum.Health > 0 then
				local dist = (root.Position - origin).Magnitude
				if dist <= maxDist then table.insert(out, { model = model, root = root, distance = dist }) end
			end
		end
		table.sort(out, function(a, b) return a.distance < b.distance end)
		return out
	end

	local function predict(target: BasePart, origin: Vector3): Vector3
		local lead = math.clamp((target.Position - origin).Magnitude / Config.ProjectileSpeed, 0, Config.MaxLead)
		return target.Position + target.AssemblyLinearVelocity * lead
	end

	local mouse = player:GetMouse()
	local silentPart: BasePart? = nil
	local silentHit: CFrame? = nil

	local aimGui = Instance.new("ScreenGui")
	aimGui.Name = "kurodeckCombatOverlay"
	aimGui.ResetOnSpawn, aimGui.IgnoreGuiInset, aimGui.DisplayOrder = false, true, 1000
	aimGui.Parent = playerGui

	local fovCircle = Instance.new("Frame", aimGui)
	fovCircle.AnchorPoint, fovCircle.BackgroundTransparency, fovCircle.Visible = Vector2.new(0.5, 0.5), 1, false
	Instance.new("UICorner", fovCircle).CornerRadius = UDim.new(1, 0)
	local fovStroke = Instance.new("UIStroke", fovCircle)
	fovStroke.Color, fovStroke.Thickness = Color3.fromRGB(255, 55, 75), 1.5

	local function newLine(color)
		local f = Instance.new("Frame", aimGui)
		f.AnchorPoint, f.BackgroundColor3, f.BorderSizePixel, f.Visible = Vector2.new(0.5, 0.5), color, 0, false
		return f
	end
	local function drawLine(f, fromX, fromY, toX, toY, thickness)
		local dx, dy = toX - fromX, toY - fromY
		f.Position = UDim2.fromOffset((fromX + toX) / 2, (fromY + toY) / 2)
		f.Size = UDim2.fromOffset(math.sqrt(dx * dx + dy * dy), thickness)
		f.Rotation = math.deg(math.atan2(dy, dx))
		f.Visible = true
	end
	local tracerLine = newLine(Color3.fromRGB(255, 55, 75))
	local soruLine = newLine(NEON_GLOW)

	local function getFovCenter(cam: Camera)
		if UserInputService.MouseEnabled then
			local loc = UserInputService:GetMouseLocation()
			return loc.X, loc.Y
		end
		return cam.ViewportSize.X / 2, cam.ViewportSize.Y / 2
	end

	local function screenDirection(x: number, y: number)
		local len = math.sqrt(x * x + y * y)
		if len < 0.001 then return 0, 1 end
		return x / len, -y / len
	end

	local function setSilent(target: BasePart, origin: Vector3)
		silentPart = target
		silentHit = CFrame.new(predict(target, origin))
	end

	local function updateSilentAndAimbot(root: BasePart, dt: number)
		silentPart, silentHit = nil, nil
		tracerLine.Visible = false
		soruLine.Visible = false
		fovCircle.Visible = false
		local cam = workspace.CurrentCamera
		if not cam then return end
		local cx, cy = getFovCenter(cam)
		local candidates = getCombatTargets(root.Position, Config.SilentRange)

		if State.Silent360 then
			local targetRoot: BasePart? = nil
			local ok, validRoot = isTargetValid(lockedTarget)
			if ok and validRoot and (validRoot.Position - root.Position).Magnitude <= Config.SilentRange then
				targetRoot = validRoot
			else
				local nearest = candidates[1]
				lockedTarget = nearest and nearest.model or nil
				targetRoot = nearest and nearest.root or nil
			end
			if targetRoot then
				setSilent(targetRoot, root.Position)
				local pt, onScreen = cam:WorldToViewportPoint(targetRoot.Position)
				if onScreen then
					drawLine(tracerLine, cx, cy, pt.X, pt.Y, 2)
				else
					local rel = cam.CFrame:PointToObjectSpace(targetRoot.Position)
					local dirX, dirY = screenDirection(rel.X, rel.Y)
					local reach = math.min(cam.ViewportSize.X, cam.ViewportSize.Y) * 0.4
					drawLine(tracerLine, cx, cy, cx + dirX * reach, cy + dirY * reach, 2)
				end
			end
		else
			lockedTarget = nil
			if State.Silent or State.Aimbot then
				local activeFov = State.Silent and Config.FovRadius or Config.AimbotFov
				fovCircle.Visible = true
				fovCircle.Position = UDim2.fromOffset(cx, cy)
				fovCircle.Size = UDim2.fromOffset(activeFov * 2, activeFov * 2)
			end
			if State.Silent then
				local best = Config.FovRadius
				local bestRoot, bestX, bestY = nil, 0, 0
				for _, entry in ipairs(candidates) do
					local pt, onScreen = cam:WorldToViewportPoint(entry.root.Position)
					if onScreen then
						local dx, dy = pt.X - cx, pt.Y - cy
						local d = math.sqrt(dx * dx + dy * dy)
						if d <= best then best, bestRoot, bestX, bestY = d, entry.root, pt.X, pt.Y end
					end
				end
				if bestRoot then
					setSilent(bestRoot, root.Position)
					drawLine(tracerLine, cx, cy, bestX, bestY, 2)
				end
			end
		end

		if State.SoruAim then
			local soruTargets = getCombatTargets(root.Position, Config.SoruRange)
			local bestSoru = soruTargets[1]
			if bestSoru then
				local predicted = predict(bestSoru.root, root.Position)
				if not silentPart then
					silentPart = bestSoru.root
					silentHit = CFrame.new(predicted)
				end
				local pt, onScreen = cam:WorldToViewportPoint(predicted)
				if onScreen then
					drawLine(soruLine, cx, cy, pt.X, pt.Y, 2.2)
				end
			end
		end

		if State.Aimbot then
			local best = Config.AimbotFov
			local bestRoot: BasePart? = nil
			for _, entry in ipairs(candidates) do
				local pt, onScreen = cam:WorldToViewportPoint(entry.root.Position)
				if onScreen then
					local dx, dy = pt.X - cx, pt.Y - cy
					local d = math.sqrt(dx * dx + dy * dy)
					if d <= best then best, bestRoot = d, entry.root end
				end
			end
			if bestRoot then
				local desired = CFrame.lookAt(cam.CFrame.Position, predict(bestRoot, root.Position))
				cam.CFrame = cam.CFrame:Lerp(desired, math.clamp(Config.AimSmooth * (dt * 60), 0.05, 1))
			end
		end
	end

	local function describeArg(value, depth)
		local kind = typeof(value)
		if kind == "table" and depth < 2 then
			local items = {}
			for k, v in pairs(value) do
				table.insert(items, tostring(k) .. "=" .. describeArg(v, depth + 1))
				if #items >= 8 then break end
			end
			return "{" .. table.concat(items, ", ") .. "}"
		end
		if kind == "Instance" then return "Instance(" .. value.Name .. ")" end
		return kind .. "(" .. tostring(value) .. ")"
	end

	local function recordRemote(remote, method, ...)
		local path, cur = remote.Name, remote.Parent
		while cur and cur ~= game do path = cur.Name .. "." .. path; cur = cur.Parent end
		local args = table.pack(...)
		local desc = {}
		for i = 1, args.n do desc[i] = describeArg(args[i], 0) end
		local id = path .. "|" .. tostring(desc[1])
		if not seen[id] and #records < 60 then
			seen[id] = true
			table.insert(records, path .. ":" .. method .. "(" .. table.concat(desc, ", ") .. ")")
		end
	end

	logBtn.MouseButton1Click:Connect(function()
		if recording then return end
		table.clear(records); table.clear(seen); recording = true
		logBtn.Text = tr("Recording")
		task.delay(15, function()
			recording = false
			local txt = table.concat(records, "\n")
			print("[kurodeck combat log]\n" .. txt)
			local copied = setclipboard ~= nil and pcall(setclipboard, txt)
			logBtn.Text = string.format(tr("Logged"), #records, copied and "copied" or "F9")
		end)
	end)

	local function isCharacterRemote(remote)
		local char = player.Character
		local cur = remote.Parent
		while cur do
			if cur == char then return true end
			cur = cur.Parent
		end
		return false
	end

	local hookLogged = {}
	local hookOk, hookErr = pcall(function()
		if hookmetamethod and checkcaller then
			local wrap = newcclosure or function(f) return f end
			local oldIndex
			oldIndex = hookmetamethod(game, "__index", wrap(function(self, key)
				if silentPart and self == mouse and not checkcaller() then
					if key == "Hit" then return silentHit
					elseif key == "Target" then return silentPart end
				end
				return oldIndex(self, key)
			end))
			hookStatusBtn.Text = tr("HookMouse")
			if getnamecallmethod then
				local oldNamecall
				oldNamecall = hookmetamethod(game, "__namecall", wrap(function(self, ...)
					local method = getnamecallmethod()
					if recording and (method == "FireServer" or method == "InvokeServer") and not checkcaller() then
						pcall(recordRemote, self, method, ...)
					end
					if not silentPart or not silentHit or checkcaller() or (method ~= "FireServer" and method ~= "InvokeServer") then
						return oldNamecall(self, ...)
					end
					local args = table.pack(...)
					local rewrite = isCharacterRemote(self)
					local hasPos = false
					for i = 1, args.n do
						local kind = typeof(args[i])
						if kind == "Vector3" then
							hasPos = true
							if rewrite then args[i] = silentHit.Position end
						elseif kind == "CFrame" then
							hasPos = true
							if rewrite then args[i] = silentHit end
						end
					end
					if hasPos then
						local id = tostring(self.Parent) .. "." .. self.Name
						if not hookLogged[id] then
							hookLogged[id] = true
							print("[kurodeck] coord remote:", id, method, rewrite and "REWRITTEN" or "skipped")
						end
					end
					return oldNamecall(self, table.unpack(args, 1, args.n))
				end))
				hookStatusBtn.Text = tr("HookBoth")
			end
		else
			hookStatusBtn.Text = tr("HookUnsup")
		end
	end)
	if not hookOk then
		hookStatusBtn.Text = tr("HookErr")
		warn("[kurodeck] hook error:", hookErr)
	end

	-- ==================== ESP ====================
	local espItems = {
		{ "Name", "ESP_Name" }, { "Health", "ESP_Health" }, { "HealthBar", "ESP_HealthBar" },
		{ "Distance", "ESP_Distance" }, { "Level", "ESP_Level" }, { "Team", "ESP_Team" },
		{ "Bounty", "ESP_Bounty" }, { "Fruit", "ESP_Fruit" }, { "Pvp", "ESP_Pvp" },
		{ "Weapon", "ESP_Weapon" }, { "Box", "ESP_Box" }, { "Tracer", "ESP_Tracer" },
		{ "Chams", "ESP_Chams" }, { "TeamColor", "ESP_TeamColor" },
		{ "MobEsp", "ESP_MobEsp" }, { "FruitDrop", "ESP_FruitDrop" }, { "ChestEsp", "ESP_ChestEsp" },
	}
	pages.ESP.CanvasSize = UDim2.fromOffset(0, #espItems * 38 + 24)
	local espFolder = Instance.new("Folder", playerGui)
	espFolder.Name = "kurodeckEspGuis"
	local espMap = {}
	local worldMap = {}

	for index, item in ipairs(espItems) do
		State[item[1]] = false
		local btn = makeAddonToggle(pages.ESP, item[1], item[2], 12 + (index - 1) * 38)
		btn.Size = UDim2.new(1, -36, 0, 34)
	end

	local function newBillboard(width, height, offset)
		local bill = Instance.new("BillboardGui", espFolder)
		bill.Size, bill.StudsOffset, bill.AlwaysOnTop = UDim2.fromOffset(width, height), offset, true
		return bill
	end
	local function newText(parent, height)
		local lbl = Instance.new("TextLabel", parent)
		lbl.Size, lbl.BackgroundTransparency = UDim2.new(1, 0, 0, height), 1
		lbl.Font, lbl.TextSize, lbl.TextColor3 = Enum.Font.GothamBold, 11, Color3.new(1, 1, 1)
		lbl.TextStrokeTransparency, lbl.TextYAlignment = 0.3, Enum.TextYAlignment.Bottom
		return lbl
	end

	local function clearEsp(plr)
		local e = espMap[plr]
		if e then
			e.info:Destroy(); e.box:Destroy(); e.chams:Destroy(); e.tracer:Destroy()
			espMap[plr] = nil
		end
	end

	local function createEsp()
		local info = newBillboard(240, 110, Vector3.new(0, 5, 0))
		local label = newText(info, 100)
		local bar = Instance.new("Frame", info)
		bar.Size, bar.Position, bar.BorderSizePixel = UDim2.fromOffset(80, 5), UDim2.new(0.5, -40, 0, 102), 0
		bar.BackgroundColor3 = Color3.fromRGB(40, 20, 20)
		local fill = Instance.new("Frame", bar)
		fill.BorderSizePixel = 0
		local box = Instance.new("BillboardGui", espFolder)
		box.Size, box.AlwaysOnTop = UDim2.fromScale(4.5, 6), true
		local frame = Instance.new("Frame", box)
		frame.Size, frame.BackgroundTransparency = UDim2.fromScale(1, 1), 1
		local stroke = Instance.new("UIStroke", frame)
		stroke.Thickness = 1.5
		local chams = Instance.new("Highlight", espFolder)
		chams.FillTransparency, chams.DepthMode = 0.65, Enum.HighlightDepthMode.AlwaysOnTop
		return { info = info, label = label, bar = bar, fill = fill, box = box, stroke = stroke,
			chams = chams, tracer = newLine(Color3.new(1, 1, 1)) }
	end

	local function statValue(plr, folderName, name)
		local folder = plr:FindFirstChild(folderName)
		local value = folder and folder:FindFirstChild(name)
		return value and tostring(value.Value) or "?"
	end

	local function getPvpText(plr)
		local attr = plr:GetAttribute("PvP")
		if attr == nil then attr = plr:GetAttribute("PVP") end
		if type(attr) == "boolean" then return attr and "PvP: ON" or "PvP: OFF" end
		return "PvP: ?"
	end

	local function anyPlayerEsp()
		for i = 1, 13 do
			if State[espItems[i][1]] then return true end
		end
		return false
	end

	local function updateEsp(plr, myRoot, cam)
		local char = plr.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		local root = char and char:FindFirstChild("HumanoidRootPart")
		if not (hum and root) or hum.Health <= 0 or not anyPlayerEsp() then
			clearEsp(plr)
			return
		end
		local e = espMap[plr]
		if not e then
			e = createEsp()
			espMap[plr] = e
		end
		local color = State.TeamColor and plr.TeamColor.Color or Color3.new(1, 1, 1)
		local lines = {}
		if State.Name then table.insert(lines, plr.DisplayName) end
		if State.Level then table.insert(lines, "Lv " .. statValue(plr, "Data", "Level")) end
		if State.Health then table.insert(lines, string.format("HP %d/%d", hum.Health, hum.MaxHealth)) end
		if State.Team then table.insert(lines, plr.Team and plr.Team.Name or "No Team") end
		if State.Bounty then table.insert(lines, "Bounty " .. statValue(plr, "leaderstats", "Bounty/Honor")) end
		if State.Fruit then table.insert(lines, "Fruit " .. statValue(plr, "Data", "DevilFruit")) end
		if State.Pvp then table.insert(lines, getPvpText(plr)) end
		if State.Weapon then
			local tool = char:FindFirstChildOfClass("Tool")
			table.insert(lines, "[" .. (tool and tool.Name or "-") .. "]")
		end
		if State.Distance then table.insert(lines, string.format("%d studs", (root.Position - myRoot.Position).Magnitude)) end

		e.info.Adornee, e.box.Adornee, e.chams.Adornee = root, root, char
		e.info.Enabled = #lines > 0 or State.HealthBar
		e.label.Text, e.label.TextColor3 = table.concat(lines, "\n"), color
		local ratio = math.clamp(hum.Health / math.max(hum.MaxHealth, 1), 0, 1)
		e.bar.Visible = State.HealthBar
		e.fill.Size = UDim2.fromScale(ratio, 1)
		e.fill.BackgroundColor3 = Color3.fromRGB(255 * (1 - ratio), 220 * ratio, 60)
		e.box.Enabled, e.stroke.Color = State.Box, color
		e.chams.Enabled, e.chams.FillColor, e.chams.OutlineColor = State.Chams, color, color

		e.tracer.Visible = false
		if State.Tracer and cam then
			local point, onScreen = cam:WorldToViewportPoint(root.Position)
			if onScreen then
				e.tracer.BackgroundColor3 = color
				drawLine(e.tracer, cam.ViewportSize.X / 2, cam.ViewportSize.Y, point.X, point.Y, 1)
			end
		end
	end

	local function updateWorldEsp(myRoot)
		local wanted, count = {}, 0
		local function mark(object, text, color)
			if count >= 80 then return end
			local position = object:GetPivot().Position
			local bill = worldMap[object]
			if not bill then
				bill = newBillboard(200, 30, Vector3.new(0, 3, 0))
				newText(bill, 30)
				worldMap[object] = bill
			end
			bill.Adornee = object
			local label = bill:FindFirstChildOfClass("TextLabel")
			label.Text = string.format("%s [%d]", text, (position - myRoot.Position).Magnitude)
			label.TextColor3 = color
			wanted[object] = true
			count += 1
		end
		if State.FruitDrop then
			for _, object in ipairs(workspace:GetChildren()) do
				if (object:IsA("Tool") or object:IsA("Model")) and string.find(object.Name, "Fruit", 1, true) then
					mark(object, object.Name, Color3.fromRGB(255, 120, 220))
				end
			end
		end
		if State.ChestEsp then
			for _, chest in ipairs(CollectionService:GetTagged("_ChestTagged")) do
				if chest:IsDescendantOf(workspace) and not chest:GetAttribute("IsDisabled") then
					mark(chest, tr("Chest"), Color3.fromRGB(255, 215, 60))
				end
			end
		end
		local enemies = workspace:FindFirstChild("Enemies")
		if State.MobEsp and enemies then
			for _, mob in ipairs(enemies:GetChildren()) do
				local hum = mob:FindFirstChildOfClass("Humanoid")
				if hum and hum.Health > 0 then mark(mob, mob.Name, Color3.fromRGB(255, 110, 100)) end
			end
		end
		for object, bill in pairs(worldMap) do
			if not wanted[object] then
				bill:Destroy()
				worldMap[object] = nil
			end
		end
	end
	bindAddon(Players.PlayerRemoving, clearEsp)

	-- ==================== MOVEMENT / MISC BỔ SUNG ====================
	local waterPlane, waterSize = nil, nil
	local function setWaterPlane(enable: boolean)
		if waterPlane then waterPlane.Size = waterSize; waterPlane = nil end
		if not enable then return end
		local map = workspace:FindFirstChild("Map")
		local plane = map and map:FindFirstChild("WaterBase-Plane")
		if plane then
			waterPlane, waterSize = plane, plane.Size
			plane.Size = Vector3.new(waterSize.X, Config.WaterHeight, waterSize.Z)
		end
	end
	makeAddonToggle(pages.Movement, "WaterPlane", "WaterPlane", 282, setWaterPlane, 18, 220)

	makeAddonToggle(pages.Misc, "V3", "V3Key", 338, nil, 18, 220)
	makeAddonToggle(pages.Misc, "V4", "V4Key", 378, nil, 18, 220)
	makeAddonToggle(pages.Misc, "AutoKen", "AutoKen", 338, nil, 250, 220)
	makeAddonToggle(pages.Misc, "AutoHaki", "AutoHaki", 378, nil, 250, 220)

	local lastHaki, hakiBusy = 0, false
	local function updateHaki(char)
		if os.clock() - lastHaki < Config.HakiInterval then return end
		lastHaki = os.clock()
		local remotes = ReplicatedStorage:FindFirstChild("Remotes")
		if not remotes then return end
		local commE = remotes:FindFirstChild("CommE")
		if State.AutoKen and commE and not CollectionService:HasTag(char, "Ken") then
			commE:FireServer("Ken", true)
		end
		local commF = remotes:FindFirstChild("CommF_")
		if State.AutoHaki and commF and not hakiBusy and not char:FindFirstChild("HasBuso") then
			hakiBusy = true
			task.spawn(function()
				pcall(function() commF:InvokeServer("Buso") end)
				hakiBusy = false
			end)
		end
	end

	local lastAbility, lastAttack = 0, 0
	local function pressAddonKey(key: Enum.KeyCode)
		pcall(function()
			local vim = game:GetService("VirtualInputManager")
			vim:SendKeyEvent(true, key, false, game)
			task.delay(0.05, function() vim:SendKeyEvent(false, key, false, game) end)
		end)
	end

	local function combatNetHit(origin: Vector3, radius: number)
		local modules = ReplicatedStorage:FindFirstChild("Modules")
		local net = modules and modules:FindFirstChild("Net")
		local attack = net and net:FindFirstChild(Config.AttackRemote)
		local hit = net and net:FindFirstChild(Config.HitRemote)
		if not (attack and hit) then return end
		local targets = getCombatTargets(origin, radius)
		if #targets == 0 then return end
		local list = {}
		for _, t in ipairs(targets) do table.insert(list, { t.model, t.root }) end
		attack:FireServer(Config.FastInterval)
		hit:FireServer(targets[1].root, list)
	end

	local espTick, worldTick = 0, 0
	bindAddon(RunService.Heartbeat, function(dt)
		local char = player.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
		if not hum or not root or hum.Health <= 0 then
			silentPart, silentHit, tracerLine.Visible, soruLine.Visible, fovCircle.Visible = nil, nil, false, false, false
			return
		end

		updateSilentAndAimbot(root, dt)
		if State.AutoKen or State.AutoHaki then updateHaki(char) end

		if (State.V3 or State.V4) and (os.clock() - lastAbility >= Config.AbilityInterval) then
			if not UserInputService:GetFocusedTextBox() and #getCombatTargets(root.Position, Config.AbilityRange) > 0 then
				lastAbility = os.clock()
				if State.V3 then pressAddonKey(Config.V3Key) end
				if State.V4 then pressAddonKey(Config.V4Key) end
			end
		end

		local interval = State.Fast and Config.FastInterval or Config.NormalInterval
		if State.Attack and (os.clock() - lastAttack >= interval) then
			lastAttack = os.clock()
			local tool = char:FindFirstChildOfClass("Tool")
			if not tool then
				local backpack = player:FindFirstChild("Backpack")
				if backpack then
					for _, item in ipairs(backpack:GetChildren()) do
						if item:IsA("Tool") and (item.ToolTip == "Melee" or item.ToolTip == "Sword") then
							hum:EquipTool(item); tool = item; break
						end
					end
				end
			end
			if tool then
				if State.Fast or State.Far then
					combatNetHit(root.Position, State.Far and Config.FarRadius or Config.NearRadius)
				else
					tool:Activate()
				end
			end
		end

		if os.clock() - espTick >= 0.05 then
			espTick = os.clock()
			for _, plr in ipairs(Players:GetPlayers()) do
				if plr ~= player then updateEsp(plr, root, workspace.CurrentCamera) end
			end
		end
		if os.clock() - worldTick >= 0.5 then
			worldTick = os.clock()
			updateWorldEsp(root)
		end
	end)

	screenGui.Destroying:Once(function()
		State.Silent = false; State.Silent360 = false; State.SoruAim = false; State.Aimbot = false; State.Attack = false
		for _, c in ipairs(addonConns) do c:Disconnect() end
		silentPart, silentHit = nil, nil
		for plr in pairs(espMap) do clearEsp(plr) end
		setWaterPlane(false)
		espFolder:Destroy()
		aimGui:Destroy()
	end)

	switchTab("Combat")
	setLanguage(state.lang)
end
buildCombatAndEsp()

-- ==================== MỞ ĐẦU: GIỌT NƯỚC ====================
local function playIntro()
	local oldIntro = playerGui:FindFirstChild("KuroDeckIntro")
	if oldIntro then oldIntro:Destroy() end
	mainFrame.Visible, miniCircle.Visible = false, false

	local intro = Instance.new("ScreenGui")
	intro.Name, intro.IgnoreGuiInset, intro.ResetOnSpawn, intro.DisplayOrder = "KuroDeckIntro", true, false, 2000
	intro.Parent = playerGui
	local WATER = Color3.fromRGB(65, 195, 255)

	local function shape(width, height, x, y, radius, z)
		local f = Instance.new("Frame")
		f.AnchorPoint = Vector2.new(0.5, 0.5)
		f.Size, f.Position = UDim2.fromOffset(width, height), UDim2.new(0.5, x, 0.5, y)
		f.BackgroundColor3, f.BorderSizePixel, f.ZIndex = WATER, 0, z
		f.Parent = intro
		local corner = Instance.new("UICorner")
		corner.CornerRadius, corner.Parent = radius, f
		return f, corner
	end
	local function tween(object, seconds, goal, style, direction)
		local t = TweenService:Create(object,
			TweenInfo.new(seconds, style or Enum.EasingStyle.Quad, direction or Enum.EasingDirection.Out), goal)
		t:Play()
		return t
	end
	local function ripple(delaySeconds, size)
		task.delay(delaySeconds, function()
			if not intro.Parent then return end
			local ring = shape(20, 6, 0, 24, UDim.new(1, 0), 1)
			ring.BackgroundTransparency = 1
			local stroke = Instance.new("UIStroke")
			stroke.Color, stroke.Thickness, stroke.Parent = WATER, 3, ring
			tween(ring, 0.7, { Size = UDim2.fromOffset(size, size * 0.28) })
			tween(stroke, 0.7, { Transparency = 1, Thickness = 0.5 })
		end)
	end
	local function play()
		local startY = -workspace.CurrentCamera.ViewportSize.Y / 2 - 60
		local tip = shape(25, 25, 0, startY - 18, UDim.new(0, 3), 2)
		tip.Rotation = 45
		local drop, dropCorner = shape(36, 36, 0, startY, UDim.new(1, 0), 3)
		tween(tip, 0.7, { Position = UDim2.new(0.5, 0, 0.5, -18) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		tween(drop, 0.7, { Position = UDim2.new(0.5, 0, 0.5, 0) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In).Completed:Wait()
		tip:Destroy()
		tween(drop, 0.12, { Size = UDim2.fromOffset(74, 18), Position = UDim2.new(0.5, 0, 0.5, 12) })
		for i = 1, 6 do
			local angle = math.rad(-165 + (i - 1) * 30)
			local bead = shape(9, 9, 0, 12, UDim.new(1, 0), 4)
			tween(bead, 0.45, {
				Position = UDim2.new(0.5, math.cos(angle) * 90, 0.5, 12 + math.sin(angle) * 70),
				BackgroundTransparency = 1,
			})
		end
		ripple(0, 220); ripple(0.12, 340); ripple(0.24, 460)
		task.wait(0.3)
		tween(dropCorner, 0.5, { CornerRadius = UDim.new(0, 18) })
		tween(drop, 0.5, {
			Size = UDim2.fromOffset(720, 356), Position = UDim2.new(0.5, 0, 0.5, 0),
			BackgroundColor3 = Color3.fromRGB(26, 20, 46),
		}, Enum.EasingStyle.Back).Completed:Wait()
		if not screenGui.Parent then return end
		mainFrame.Visible, miniCircle.Visible = true, true
		tween(drop, 0.35, { BackgroundTransparency = 1 }).Completed:Wait()
	end
	task.spawn(function()
		local ok, err = pcall(play)
		if not ok then warn("[kurodeck] intro lỗi:", err) end
		if screenGui.Parent then mainFrame.Visible, miniCircle.Visible = true, true end
		intro:Destroy()
	end)
end
playIntro()
