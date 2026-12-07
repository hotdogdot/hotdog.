-- ==================== unlockgamepass (CLIENT) - RayVinzUI ==================== --
-- UI Library: https://github.com/RayVinz/library
-- Supported: PC, Delta Mobile, Fluxus, Hydrogen, Codex, Arceus X, Solara
if not game:IsLoaded() then
	game.Loaded:Wait()
end

local Players = game:GetService("Players")
local CoreGui = game:GetService("CoreGui")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MarketplaceService = game:GetService("MarketplaceService")
local UserInputService = game:GetService("UserInputService")

local LocalPlayer = Players.LocalPlayer or Players.PlayerAdded:Wait()

local env = (type(getgenv) == "function" and getgenv()) or _G
env._UnlockedPasses = env._UnlockedPasses or {}

-- Clean up previous UI instances
if type(env._PassUnlockerUnload) == "function" then
	pcall(env._PassUnlockerUnload)
	env._PassUnlockerUnload = nil
end

pcall(function()
	local targetParent = (type(gethui) == "function" and gethui()) or CoreGui
	local existing = targetParent:FindFirstChild("PassUnlockerUI") or CoreGui:FindFirstChild("PassUnlockerUI")
	if existing then
		existing:Destroy()
	end
end)

local ok, defs = pcall(function()
	local sharedFolder = ReplicatedStorage:WaitForChild("Shared", 5)
	if not sharedFolder then return nil end
	local defsModule = sharedFolder:WaitForChild("Defs", 5)
	if not defsModule then return nil end
	return require(defsModule)
end)

local idToKey = {}
local passList = {}

if ok and type(defs) == "table" and type(defs.GamePasses) == "table" then
	for _, p in ipairs(defs.GamePasses) do
		table.insert(passList, {
			key = p.key,
			name = p.name,
			id = p.id,
		})
		if p.id and p.id ~= 0 then
			idToKey[p.id] = p.key
		end
	end

	if type(defs.HasPass) == "function" then
		if not env._OrigHasPass then
			env._OrigHasPass = defs.HasPass
		end
		local origHasPass = env._OrigHasPass
		defs.HasPass = function(selfOrKey, maybeKey)
			local key = maybeKey ~= nil and maybeKey or selfOrKey
			if env._UnlockAll and env._UnlockedPasses[key] then
				return true
			end
			return origHasPass(selfOrKey, maybeKey)
		end
	end
else
	passList = {
		{ key = "vip", name = "VIP", id = 2075926651 },
		{ key = "speed", name = "3x SPEED", id = 2075380687 },
		{ key = "bag", name = "BIGGER BAG", id = 2075980738 },
		{ key = "petbag", name = "MORE PET STORAGE", id = 2075542770 },
		{ key = "autoskip", name = "SKIP SUMMON ANIMATION", id = 2074504677 },
		{ key = "drops", name = "2x DROPS", id = 2094393419 },
		{ key = "instantcrest", name = "INSTANT CREST ROLL", id = 2100116130 },
	}
	for _, p in ipairs(passList) do
		idToKey[p.id] = p.key
	end
end

env._IdToKey = idToKey

local function isAllPassesUnlocked()
	if #passList == 0 then
		return false
	end
	for _, pass in ipairs(passList) do
		if not env._UnlockedPasses[pass.key] then
			return false
		end
	end
	return true
end

local function setUnlockAll(enabled)
	env._UnlockAll = enabled and true or false
	for k in pairs(env._UnlockedPasses) do
		env._UnlockedPasses[k] = nil
	end
	if env._UnlockAll then
		for _, pass in ipairs(passList) do
			env._UnlockedPasses[pass.key] = true
		end
	end
end

-- Enforce Unlock-All-only state (clear any partial single-pass unlocks)
setUnlockAll(env._UnlockAll == true or isAllPassesUnlocked())

if type(hookfunction) == "function" and not env._OrigUserOwnsGP then
	pcall(function()
		local origUserOwnsGP
		local wrapper = function(self, userId, passId)
			local map = env._IdToKey
			local key = map and map[passId]
			if env._UnlockAll and key and env._UnlockedPasses[key] then
				return true
			end
			return origUserOwnsGP(self, userId, passId)
		end
		if type(newcclosure) == "function" then
			wrapper = newcclosure(wrapper)
		end
		origUserOwnsGP = hookfunction(MarketplaceService.UserOwnsGamePassAsync, wrapper)
		env._OrigUserOwnsGP = origUserOwnsGP
	end)
end

-- Load RayVinzUI
local UI = loadstring(game:HttpGet("https://raw.githubusercontent.com/RayVinz/library/main/RayVinzUI.lua"))()
if UI and UI.LoadLucide then
	pcall(function()
		UI:LoadLucide()
	end)
end

local Window = UI:CreateWindow({
	Title = "unlockgamepass",
	Version = "v1.0.0",
	Logo = "crown",
	Folder = "unlockgamepass",
	ToggleKey = Enum.KeyCode.LeftControl,
	Width = 560,
	Height = 430,
})

local ctrlConn = UserInputService.InputBegan:Connect(function(input, gameProcessed)
	if not gameProcessed and input.KeyCode == Enum.KeyCode.RightControl then
		Window:Toggle()
	end
end)

if type(Window._track) == "function" then
	Window._track(ctrlConn)
end

env._PassUnlockerUnload = function()
	if ctrlConn then
		pcall(function()
			ctrlConn:Disconnect()
		end)
		ctrlConn = nil
	end
	pcall(function()
		Window:Unload()
	end)
end

local function escapeRichText(str)
	return tostring(str)
		:gsub("&", "&amp;")
		:gsub("<", "&lt;")
		:gsub(">", "&gt;")
end

local MainTab = Window:Tab({ Title = "GamePasses", Icon = "crown", Default = true })
local SettingsTab = Window:Tab({ Title = "Settings", Icon = "settings" })

local UnlockSection = MainTab:Section({
	Title = "Unlock All",
	Icon = "lock-open",
})

local statusGrid = UnlockSection:StatGrid({
	{
		Label = "Status",
		Value = env._UnlockAll and "Unlocked" or "Locked",
		Icon = "shield",
	},
	{
		Label = "Passes",
		Value = (env._UnlockAll and tostring(#passList) or "0") .. " / " .. tostring(#passList),
		Icon = "crown",
	},
})

local function updateStatus()
	statusGrid.Set("Status", env._UnlockAll and "Unlocked" or "Locked")
	statusGrid.Set("Passes", (env._UnlockAll and tostring(#passList) or "0") .. " / " .. tostring(#passList))
end

UnlockSection:Toggle({
	Title = "Unlock All",
	Description = "Unlock or lock all " .. tostring(#passList) .. " gamepasses at once",
	Default = env._UnlockAll,
	Flag = "unlock_all",
	Callback = function(enabled)
		setUnlockAll(enabled)
		updateStatus()
		Window:Notify({
			Title = "unlockgamepass",
			Content = enabled
				and ("Unlocked all " .. tostring(#passList) .. " gamepasses.")
				or "Locked all gamepasses.",
			Type = enabled and "Success" or "Info",
		})
	end,
})

local ListSection = MainTab:Section({
	Title = "Included GamePasses",
	Icon = "list",
})

local passLines = {}
for _, pass in ipairs(passList) do
	table.insert(passLines, "• " .. escapeRichText(pass.name) .. " (ID: " .. tostring(pass.id) .. ")")
end

ListSection:Paragraph({
	Title = "Included Passes (" .. tostring(#passList) .. ")",
	Content = table.concat(passLines, "\n") .. "\n\nIndividual toggles are disabled. Use Unlock All above.",
})

local ThemeSection = SettingsTab:Section({
	Title = "Appearance",
	Icon = "palette",
})

ThemeSection:Dropdown({
	Title = "Theme",
	Options = { "Dark", "Midnight", "Light" },
	Default = "Dark",
	Flag = "ui_theme",
	Callback = function(val)
		Window:SetTheme(val)
	end,
})

ThemeSection:Dropdown({
	Title = "Accent",
	Options = { "Pink", "Purple", "Blue", "Green", "Red", "Orange" },
	Default = "Pink",
	Flag = "ui_accent",
	Callback = function(val)
		Window:SetAccent(val)
	end,
})

ThemeSection:Toggle({
	Title = "Rainbow Accent",
	Description = "Animate the UI accent color",
	Default = false,
	Flag = "ui_rainbow",
	Callback = function(enabled)
		Window:RainbowAccent(enabled)
	end,
})

local WindowSection = SettingsTab:Section({
	Title = "Window",
	Icon = "sliders-horizontal",
})

WindowSection:Label("Toggle UI with Left Ctrl or Right Ctrl.")

WindowSection:Button({
	Title = "Close UI",
	Description = "Unload the unlockgamepass interface",
	Icon = "power",
	Callback = function()
		if type(env._PassUnlockerUnload) == "function" then
			env._PassUnlockerUnload()
		else
			Window:Unload()
		end
	end,
})
