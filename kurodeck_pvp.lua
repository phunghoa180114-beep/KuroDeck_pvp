-- KURODECK | Visual Launcher
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local GUI_NAME = "KuroDeckLauncher"
local old = playerGui:FindFirstChild(GUI_NAME)
if old then old:Destroy() end

local SCRIPTS = {
	farm = "https://raw.githubusercontent.com/phunghoa180114-beep/KuroDeck_farm/refs/heads/main/kurodeck_farm.lua",
	pvp = "https://raw.githubusercontent.com/phunghoa180114-beep/KuroDeck_pvp/refs/heads/main/kurodeck_pvp.lua",
}

local gui = Instance.new("ScreenGui")
gui.Name = GUI_NAME
gui.IgnoreGuiInset = true
gui.ResetOnSpawn = false
gui.DisplayOrder = 2500
gui.Parent = playerGui

local root = Instance.new("Frame")
root.Size = UDim2.fromScale(1, 1)
root.BackgroundColor3 = Color3.fromRGB(12, 7, 25)
root.BackgroundTransparency = 0.08
root.Parent = gui

local busy = false

local function launchScript(name: string, url: string, button: TextButton)
	if busy then return end
	busy = true

	button.Text = "LOADING..."
	TweenService:Create(button, TweenInfo.new(0.2), {
		BackgroundColor3 = Color3.fromRGB(145, 65, 210),
	}):Play()

	task.spawn(function()
		local ok, err = pcall(function()
			local src = game:HttpGet(url)
			local fn = loadstring(src)
			assert(type(fn) == "function", "loadstring failed")
			fn()
		end)

		if ok then
			button.Text = "LOADED"
			TweenService:Create(button, TweenInfo.new(0.2), {
				BackgroundColor3 = Color3.fromRGB(38, 175, 108),
			}):Play()
			task.wait(0.35)
			if gui and gui.Parent then
				gui:Destroy()
			end
		else
			busy = false
			button.Text = "FAILED"
			TweenService:Create(button, TweenInfo.new(0.2), {
				BackgroundColor3 = Color3.fromRGB(214, 58, 86),
			}):Play()
			warn("[KuroDeckLauncher] " .. name .. " error:", err)
			task.wait(1.5)
			if button and button.Parent then
				button.Text = "OPEN " .. string.upper(name)
				TweenService:Create(button, TweenInfo.new(0.2), {
					BackgroundColor3 = Color3.fromRGB(91, 35, 145),
				}):Play()
			end
		end
	end)
end

local function createPanel(name: string, text: string, position: UDim2, url: string)
	local panel = Instance.new("Frame")
	panel.Name = name
	panel.Size = UDim2.fromOffset(300, 190)
	panel.Position = position
	panel.BackgroundColor3 = Color3.fromRGB(27, 13, 48)
	panel.Parent = root

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 14)
	corner.Parent = panel

	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(173, 75, 255)
	stroke.Thickness = 2
	stroke.Parent = panel

	local title = Instance.new("TextLabel")
	title.Size = UDim2.new(1, 0, 0, 55)
	title.BackgroundTransparency = 1
	title.Text = text
	title.TextColor3 = Color3.fromRGB(235, 205, 255)
	title.TextSize = 32
	title.Font = Enum.Font.GothamBlack
	title.Parent = panel

	local button = Instance.new("TextButton")
	button.Size = UDim2.new(0.7, 0, 0, 42)
	button.Position = UDim2.new(0.15, 0, 0.62, 0)
	button.BackgroundColor3 = Color3.fromRGB(91, 35, 145)
	button.Text = "OPEN " .. string.upper(name)
	button.TextColor3 = Color3.new(1, 1, 1)
	button.TextSize = 15
	button.Font = Enum.Font.GothamBold
	button.AutoButtonColor = false
	button.Parent = panel

	local buttonCorner = Instance.new("UICorner")
	buttonCorner.CornerRadius = UDim.new(0, 8)
	buttonCorner.Parent = button

	local scale = Instance.new("UIScale")
	scale.Parent = panel

	panel.MouseEnter:Connect(function()
		TweenService:Create(scale, TweenInfo.new(0.2), { Scale = 1.06 }):Play()
		TweenService:Create(stroke, TweenInfo.new(0.2), {
			Thickness = 4,
			Color = Color3.fromRGB(255, 170, 255),
		}):Play()
	end)

	panel.MouseLeave:Connect(function()
		TweenService:Create(scale, TweenInfo.new(0.2), { Scale = 1 }):Play()
		TweenService:Create(stroke, TweenInfo.new(0.2), {
			Thickness = 2,
			Color = Color3.fromRGB(173, 75, 255),
		}):Play()
	end)

	button.MouseButton1Click:Connect(function()
		launchScript(name, url, button)
	end)

	return panel
end

local farm = createPanel("farm", "FARM", UDim2.new(0.5, -330, 0.5, -95), SCRIPTS.farm)
local pvp = createPanel("pvp", "PVP", UDim2.new(0.5, 30, 0.5, -95), SCRIPTS.pvp)

-- Entrance animation
local farmTarget = farm.Position
local pvpTarget = pvp.Position

farm.Position = UDim2.new(-0.5, 0, 0.5, -95)
pvp.Position = UDim2.new(1.5, 0, 0.5, -95)

local info = TweenInfo.new(0.8, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
TweenService:Create(farm, info, { Position = farmTarget }):Play()
TweenService:Create(pvp, info, { Position = pvpTarget }):Play()

-- Diagonal golden divider
local divider = Instance.new("Frame")
divider.Size = UDim2.fromOffset(5, 280)
divider.Position = UDim2.new(0.5, -2, 0.5, -140)
divider.Rotation = 12
divider.BackgroundColor3 = Color3.fromRGB(255, 205, 95)
divider.BorderSizePixel = 0
divider.Parent = root

local glow = Instance.new("UIStroke")
glow.Color = Color3.fromRGB(255, 170, 65)
glow.Thickness = 5
glow.Transparency = 0.35
glow.Parent = divider
