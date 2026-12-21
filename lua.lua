local Rayfield = loadstring(game:HttpGet("https://sirius.menu/rayfield"))()
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local localPlayer = Players.LocalPlayer

local Window = Rayfield:CreateWindow({
   Name = "DDDD",
   LoadingTitle = "",
   LoadingSubtitle = "",
   ConfigurationSaving = {
      Enabled = false
   }
})

local MainTab = Window:CreateTab("Main", 4483362458)

local showStudsEnabled = false
local fillColor = Color3.fromRGB(255, 215, 0)
local outlineColor = Color3.fromRGB(255, 255, 255)

local state = {
	Loot = {
		enabled = false,
		connections = {},
		activeItems = {}
	},
	Residents = {
		enabled = false,
		connections = {},
		activeItems = {}
	}
}

local updateConnection = nil

local function getTargetFolder(folderName)
	local nightshift = workspace:FindFirstChild("Nightshift")
	if not nightshift then return nil end
	return nightshift:FindFirstChild(folderName)
end

local function isTargetItem(item, rootFolder)
	if not (item:IsA("Model") or item:IsA("BasePart")) then
		return false
	end

	local parent = item.Parent
	while parent and parent ~= rootFolder do
		if parent:IsA("Model") then
			return false
		end
		parent = parent.Parent
	end

	return true
end

local function getAnchorPart(item)
	if item:IsA("BasePart") then
		return item
	elseif item:IsA("Model") then
		return item.PrimaryPart or item:FindFirstChildWhichIsA("BasePart", true)
	end
	return nil
end

local function removeItemVisuals(categoryName, item)
	local catState = state[categoryName]
	if not catState then return end

	local entry = catState.activeItems[item]
	if entry then
		if entry.highlight and entry.highlight.Parent then
			entry.highlight:Destroy()
		end
		if entry.billboard and entry.billboard.Parent then
			entry.billboard:Destroy()
		end
		catState.activeItems[item] = nil
	end

	local hlName = categoryName .. "Highlight"
	local guiName = categoryName .. "InfoGui"

	if item and item.Parent then
		for _, child in ipairs(item:GetChildren()) do
			if child.Name == hlName or child.Name == guiName then
				child:Destroy()
			end
		end
	end
end

local function clearCategoryVisuals(categoryName)
	local catState = state[categoryName]
	if catState then
		for item in pairs(catState.activeItems) do
			removeItemVisuals(categoryName, item)
		end
		table.clear(catState.activeItems)
	end

	local folder = getTargetFolder(categoryName)
	if not folder then return end

	local hlName = categoryName .. "Highlight"
	local guiName = categoryName .. "InfoGui"

	for _, desc in ipairs(folder:GetDescendants()) do
		if desc.Name == hlName or desc.Name == guiName then
			desc:Destroy()
		end
	end
end

local function createStudsGui(item, anchorPart, guiName)
	local billboard = Instance.new("BillboardGui")
	billboard.Name = guiName
	billboard.Adornee = anchorPart
	billboard.Size = UDim2.new(0, 140, 0, 20)
	billboard.StudsOffset = Vector3.new(0, 1.5, 0)
	billboard.AlwaysOnTop = true
	billboard.MaxDistance = 250
	billboard.Enabled = showStudsEnabled

	local label = Instance.new("TextLabel")
	label.Name = "InfoLabel"
	label.Size = UDim2.new(1, 0, 1, 0)
	label.BackgroundTransparency = 1
	label.TextColor3 = Color3.fromRGB(255, 255, 255)
	label.TextStrokeTransparency = 0.3
	label.TextScaled = false
	label.TextSize = 12
	label.Font = Enum.Font.GothamSemibold
	label.Text = item.Name .. " [0 studs]"
	label.Parent = billboard

	billboard.Parent = item
	return billboard
end

local function applyCategoryVisuals(item, categoryName)
	local catState = state[categoryName]
	if not catState or not catState.enabled then return end

	local folder = getTargetFolder(categoryName)
	if not folder or not isTargetItem(item, folder) then return end

	local anchorPart = getAnchorPart(item)
	if not anchorPart then return end

	local hlName = categoryName .. "Highlight"
	local guiName = categoryName .. "InfoGui"

	local hl = item:FindFirstChild(hlName)
	if not hl then
		hl = Instance.new("Highlight")
		hl.Name = hlName
		hl.FillTransparency = 0.5
		hl.OutlineTransparency = 0
		hl.Parent = item
	end
	hl.FillColor = fillColor
	hl.OutlineColor = outlineColor

	local gui = item:FindFirstChild(guiName)
	if not gui then
		gui = createStudsGui(item, anchorPart, guiName)
	else
		gui.Adornee = anchorPart
		gui.Enabled = showStudsEnabled
	end

	catState.activeItems[item] = {
		highlight = hl,
		billboard = gui
	}
end

local function syncStudsVisibility()
	for categoryName, catState in pairs(state) do
		local shouldShow = catState.enabled and showStudsEnabled
		for item, entry in pairs(catState.activeItems) do
			if not item or not item.Parent then
				catState.activeItems[item] = nil
			elseif entry.billboard and entry.billboard.Parent then
				entry.billboard.Enabled = shouldShow
			end
		end
	end
end

local function updateDistances()
	if not showStudsEnabled then return end
	if not state.Loot.enabled and not state.Residents.enabled then return end

	local character = localPlayer.Character
	local rootPart = character and character:FindFirstChild("HumanoidRootPart")
	if not rootPart then return end

	for categoryName, catState in pairs(state) do
		if catState.enabled then
			for item, entry in pairs(catState.activeItems) do
				local gui = entry.billboard
				if item and item.Parent and gui and gui.Parent and gui.Enabled then
					local label = gui:FindFirstChild("InfoLabel")
					local anchor = gui.Adornee
					if label and anchor and anchor:IsA("BasePart") and anchor.Parent then
						local dist = math.floor((rootPart.Position - anchor.Position).Magnitude)
						label.Text = string.format("%s [%d studs]", item.Name, dist)
					end
				end
			end
		end
	end
end

local function syncDistanceLoop()
	local anyActive = showStudsEnabled and (state.Loot.enabled or state.Residents.enabled)
	if anyActive and not updateConnection then
		updateConnection = RunService.RenderStepped:Connect(updateDistances)
	elseif not anyActive and updateConnection then
		updateConnection:Disconnect()
		updateConnection = nil
	end
end

local function bindCategoryListeners(categoryName)
	local catState = state[categoryName]
	for _, conn in ipairs(catState.connections) do
		conn:Disconnect()
	end
	table.clear(catState.connections)

	if not catState.enabled then return end

	local folder = getTargetFolder(categoryName)
	if not folder then return end

	local function handleAdded(obj)
		if obj:IsA("Model") and not getAnchorPart(obj) then
			task.defer(function()
				if catState.enabled then
					applyCategoryVisuals(obj, categoryName)
				end
			end)
		end

		applyCategoryVisuals(obj, categoryName)

		local current = obj.Parent
		while current and current ~= folder do
			if catState.activeItems[current] then
				applyCategoryVisuals(current, categoryName)
				break
			end
			current = current.Parent
		end
	end

	local function handleRemoved(obj)
		removeItemVisuals(categoryName, obj)

		local current = obj.Parent
		while current and current ~= folder do
			if catState.activeItems[current] then
				if getAnchorPart(current) then
					applyCategoryVisuals(current, categoryName)
				else
					removeItemVisuals(categoryName, current)
				end
				break
			end
			current = current.Parent
		end
	end

	table.insert(catState.connections, folder.ChildAdded:Connect(handleAdded))
	table.insert(catState.connections, folder.DescendantAdded:Connect(handleAdded))
	table.insert(catState.connections, folder.ChildRemoved:Connect(handleRemoved))
	table.insert(catState.connections, folder.DescendantRemoving:Connect(handleRemoved))
end

local function refreshCategory(categoryName)
	clearCategoryVisuals(categoryName)
	bindCategoryListeners(categoryName)

	local catState = state[categoryName]
	if catState.enabled then
		local folder = getTargetFolder(categoryName)
		if folder then
			for _, desc in ipairs(folder:GetDescendants()) do
				applyCategoryVisuals(desc, categoryName)
			end
		end
	end

	syncStudsVisibility()
	syncDistanceLoop()
end

local function refreshAllActive()
	for categoryName, catState in pairs(state) do
		if catState.enabled then
			refreshCategory(categoryName)
		end
	end
end

MainTab:CreateToggle({
   Name = "ESP LOOT",
   CurrentValue = false,
   Flag = "HighlightLootToggle",
   Callback = function(Value)
      state.Loot.enabled = Value
      refreshCategory("Loot")
   end,
})

MainTab:CreateToggle({
   Name = "ESP NPC",
   CurrentValue = false,
   Flag = "HighlightResidentsToggle",
   Callback = function(Value)
      state.Residents.enabled = Value
      refreshCategory("Residents")
   end,
})

MainTab:CreateToggle({
   Name = "Show Studs",
   CurrentValue = false,
   Flag = "ShowStudsToggle",
   Callback = function(Value)
      showStudsEnabled = Value
      syncStudsVisibility()
      syncDistanceLoop()
   end,
})

MainTab:CreateColorPicker({
   Name = "Fill Color",
   Color = fillColor,
   Flag = "FillColorPicker",
   Callback = function(Value)
      fillColor = Value
      refreshAllActive()
   end,
})

MainTab:CreateColorPicker({
   Name = "Outline Color",
   Color = outlineColor,
   Flag = "OutlineColorPicker",
   Callback = function(Value)
      outlineColor = Value
      refreshAllActive()
   end,
})