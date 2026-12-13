local NeverloseUI = loadstring(game:HttpGet("https://script.roscripts.io/Ci0HsqM"))()

local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Lighting = game:GetService("Lighting")
local CollectionService = game:GetService("CollectionService")

local LocalPlayer = Players.LocalPlayer

local Window = NeverloseUI:Window({
	Name = "Scripting 404",
	Content = "Menara Slap Anime",
	Logo = "lucide:terminal",
	ToggleIcon = "lucide:terminal",
	Size = NeverloseUI.Scales.Mobile,
	Theme = "Midnight",
	ConfigFolder = "Scripting404",
	Config = {
		AutoSave = true,
		AutoLoad = true,
		AutoSaveKey = "S404_MenaraSlapAnime",
		ConfigFolder = "Scripting404",
	},
	NotifyOnCallbackError = true,
	Keybind = "RightControl",
})

Window:CreateHomeTab({
	Name = "Dashboard",
	Icon = "lucide:layout-dashboard",
	Website = "https://script-hub-by.scripting0404.workers.dev",
	CompatibilityScan = true,
	ScriptChangelog = {
		{ Title = "v1.0 - Scripting 404 release for [UPD] Menara Slap Anime" },
		{ Title = "Added Player physics override, Anti-Ragdoll, Checkpoints, Tower & Obby tools" },
		{ Title = "Added Character/Glove abilities, Auto Claims, SpinWheel & ESP" },
	},
})

local State = {
	SpeedBoost = false,
	WalkSpeedVal = 16,
	JumpBoost = false,
	JumpHeightVal = 7.2,
	GravityEnabled = false,
	GravityVal = 196.2,
	InfJump = false,
	Noclip = false,
	AntiRagdoll = false,
	AntiAFK = false,
	AutoFallSave = false,
	SelectedCheckpoint = "",
	TowerTarget = "",
	NoObbyDamage = false,
	StabilizeFade = false,
	NoPushWall = false,
	SelectedChar = "Esper",
	AutoGloveAbility = false,
	GloveDelay = 1,
	AutoCharAbility = false,
	CharAbilityDelay = 3,
	TargetPlayer = "",
	OrbitTarget = false,
	AutoClaimTime = false,
	AutoSpinWheel = false,
	SelectedDropper = "",
	SelectedTrollBtn = "",
	PlayerESP = false,
	PlayerESPColor = Color3.fromRGB(3, 169, 244),
	NPCESP = false,
	NPCESPColor = Color3.fromRGB(255, 170, 0),
	InteractableESP = false,
	CustomFOV = false,
	FOVValue = 70,
	Fullbright = false,
	NoCamFX = false,
}

local Connections = {}
local PhysicsBound = false
local LastSafeCFrame = nil
local SavedLighting = nil
local ObbyCanTouchCache = {}
local FadeCache = {}
local PushWallCache = {}
local ESPStore = {
	Players = {},
	NPCs = {},
	Interactables = {},
}

local function Notify(title, content, nType, duration)
	Window:Notify({
		Title = title,
		Content = content,
		Type = nType or "Info",
		Duration = duration or 4,
	})
end

local function SafeResolve(root, pathParts, timeout)
	local current = root
	for _, partName in ipairs(pathParts) do
		if not current then
			return nil
		end
		if timeout and timeout > 0 then
			local ok, child = pcall(function()
				return current:WaitForChild(partName, timeout)
			end)
			current = ok and child or nil
		else
			current = current:FindFirstChild(partName)
		end
	end
	return current
end

local function GetCharacter()
	if LocalPlayer.Character and LocalPlayer.Character.Parent then
		return LocalPlayer.Character
	end
	local folder = Workspace:FindFirstChild("PlayerFolder")
	if folder then
		return folder:FindFirstChild(LocalPlayer.Name)
	end
	return nil
end

local function GetHRP(char)
	local c = char or GetCharacter()
	if not c then
		return nil
	end
	return c:FindFirstChild("HumanoidRootPart")
end

local function GetHumanoid(char)
	local c = char or GetCharacter()
	if not c then
		return nil
	end
	return c:FindFirstChildOfClass("Humanoid")
end

local function TeleportToCFrame(cf)
	local hrp = GetHRP()
	if not hrp then
		Notify("Teleport Failed", "HumanoidRootPart not found.", "Error")
		return false
	end
	local ok, err = pcall(function()
		hrp.AssemblyLinearVelocity = Vector3.zero
		hrp.CFrame = cf
	end)
	if not ok then
		Notify("Teleport Failed", tostring(err), "Error")
		return false
	end
	return true
end

local function GetObjectCFrame(obj)
	if not obj then
		return nil
	end
	if obj:IsA("BasePart") then
		return obj.CFrame
	elseif obj:IsA("Attachment") then
		return obj.WorldCFrame
	elseif obj:IsA("Model") then
		if obj.PrimaryPart then
			return obj.PrimaryPart.CFrame
		end
		local ok, pivot = pcall(function()
			return obj:GetPivot()
		end)
		if ok and pivot then
			return pivot
		end
		local part = obj:FindFirstChildWhichIsA("BasePart", true)
		if part then
			return part.CFrame
		end
	else
		local part = obj:FindFirstChildWhichIsA("BasePart", true)
		if part then
			return part.CFrame
		end
	end
	return nil
end

local function DisconnectKey(key)
	if Connections[key] then
		pcall(function()
			Connections[key]:Disconnect()
		end)
		Connections[key] = nil
	end
end

local function UpdatePhysicsBinding()
	local needBind = State.SpeedBoost or State.JumpBoost or State.GravityEnabled or State.CustomFOV or State.NoCamFX
	if needBind and not PhysicsBound then
		PhysicsBound = true
		RunService:BindToRenderStep("S404_PhysicsOverride", Enum.RenderPriority.Last.Value + 10, function()
			local hum = GetHumanoid()
			if hum and hum.Health > 0 then
				if State.SpeedBoost then
					hum.WalkSpeed = State.WalkSpeedVal
				end
				if State.JumpBoost then
					hum.JumpHeight = State.JumpHeightVal
				end
			end
			if State.GravityEnabled then
				Workspace.Gravity = State.GravityVal
			end
			if State.CustomFOV then
				local cam = Workspace.CurrentCamera
				if cam then
					cam.FieldOfView = State.FOVValue
				end
			end
			if State.NoCamFX then
				local blur = Lighting:FindFirstChild("Blur")
				if blur and blur:IsA("BlurEffect") then
					blur.Size = 0
				end
				if type(_G.camShaker) == "table" and type(_G.camShaker.shakeCFrs) == "table" then
					table.clear(_G.camShaker.shakeCFrs)
				end
			end
		end)
	elseif not needBind and PhysicsBound then
		PhysicsBound = false
		pcall(function()
			RunService:UnbindFromRenderStep("S404_PhysicsOverride")
		end)
	end
end

local function ClearESPGroup(groupName)
	local bucket = ESPStore[groupName]
	if not bucket then
		return
	end
	for target, entries in pairs(bucket) do
		for _, inst in ipairs(entries) do
			pcall(function()
				inst:Destroy()
			end)
		end
		bucket[target] = nil
	end
end

local function CreateESPForTarget(bucket, target, labelText, color)
	if not target or not target.Parent then
		return
	end
	local adornee = target
	if target:IsA("Model") then
		adornee = target:FindFirstChild("Head") or target:FindFirstChild("HumanoidRootPart") or target.PrimaryPart or target:FindFirstChildWhichIsA("BasePart", true)
	end
	if not adornee then
		return
	end

	local existing = bucket[target]
	if existing then
		for _, inst in ipairs(existing) do
			if inst:IsA("Highlight") then
				inst.FillColor = color
				inst.OutlineColor = color
			elseif inst:IsA("BillboardGui") then
				local lbl = inst:FindFirstChildOfClass("TextLabel")
				if lbl then
					lbl.TextColor3 = color
					local hrp = GetHRP()
					local pos = adornee:IsA("BasePart") and adornee.Position or nil
					if hrp and pos then
						lbl.Text = string.format("%s [%dm]", labelText, math.floor((hrp.Position - pos).Magnitude))
					else
						lbl.Text = labelText
					end
				end
			end
		end
		return
	end

	local highlight = Instance.new("Highlight")
	highlight.Name = "S404_ESP"
	highlight.FillColor = color
	highlight.OutlineColor = color
	highlight.FillTransparency = 0.65
	highlight.OutlineTransparency = 0.1
	highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
	highlight.Adornee = target
	highlight.Parent = target

	local bb = Instance.new("BillboardGui")
	bb.Name = "S404_ESP_Tag"
	bb.Adornee = adornee
	bb.Size = UDim2.fromOffset(140, 32)
	bb.StudsOffset = Vector3.new(0, 3, 0)
	bb.AlwaysOnTop = true
	bb.Parent = adornee

	local textLbl = Instance.new("TextLabel")
	textLbl.BackgroundTransparency = 1
	textLbl.Size = UDim2.fromScale(1, 1)
	textLbl.Font = Enum.Font.GothamBold
	textLbl.TextSize = 12
	textLbl.TextStrokeTransparency = 0.35
	textLbl.TextColor3 = color
	textLbl.Text = labelText
	textLbl.Parent = bb

	bucket[target] = { highlight, bb }
end

local function CleanupStaleESP(bucket)
	for target, entries in pairs(bucket) do
		if not target or not target.Parent then
			for _, inst in ipairs(entries) do
				pcall(function()
					inst:Destroy()
				end)
			end
			bucket[target] = nil
		end
	end
end

local function GetCheckpointList()
	local list = {}
	local root = nil
	if type(_G.WorldHandler) == "table" and typeof(_G.WorldHandler.CheckpointRoot) == "Instance" then
		root = _G.WorldHandler.CheckpointRoot
	else
		root = SafeResolve(Workspace, { "World", "Debug1", "Checkpoints" })
	end
	if not root then
		return list, nil
	end
	for _, child in ipairs(root:GetChildren()) do
		table.insert(list, child.Name)
	end
	table.sort(list, function(a, b)
		local na, nb = tonumber(a), tonumber(b)
		if na and nb then
			return na < nb
		end
		return a < b
	end)
	return list, root
end

local function GetTowerList()
	local list = {}
	local root = SafeResolve(Workspace, { "World", "Debug1", "Tower" })
	if not root then
		return list, nil
	end
	for _, child in ipairs(root:GetChildren()) do
		table.insert(list, child.Name)
	end
	table.sort(list, function(a, b)
		local na, nb = tonumber(a), tonumber(b)
		if na and nb then
			return na < nb
		end
		return a < b
	end)
	return list, root
end

local function GetPlayerList()
	local list = {}
	for _, plr in ipairs(Players:GetPlayers()) do
		if plr ~= LocalPlayer then
			table.insert(list, plr.Name)
		end
	end
	table.sort(list)
	return list
end

local function GetDropperList()
	local list = {}
	local dropper = Workspace:FindFirstChild("Dropper")
	if not dropper then
		return list, nil
	end
	for _, child in ipairs(dropper:GetChildren()) do
		table.insert(list, child.Name)
	end
	table.sort(list)
	return list, dropper
end

local function GetTrollButtonList()
	local list = {}
	local buttons = SafeResolve(Workspace, { "Server Troll", "TrollButtons" })
	if not buttons then
		return list, nil
	end
	for _, child in ipairs(buttons:GetChildren()) do
		table.insert(list, child.Name)
	end
	table.sort(list)
	return list, buttons
end

local function GetNearestTargetModel(maxDist)
	local hrp = GetHRP()
	if not hrp then
		return nil
	end
	local bestModel = nil
	local bestDist = maxDist or 86
	local playerFolder = Workspace:FindFirstChild("PlayerFolder")
	if playerFolder then
		for _, model in ipairs(playerFolder:GetChildren()) do
			if model:IsA("Model") and model.Name ~= LocalPlayer.Name then
				local thrp = model:FindFirstChild("HumanoidRootPart")
				local thum = model:FindFirstChildOfClass("Humanoid")
				if thrp and thum and thum.Health > 0 then
					local d = (thrp.Position - hrp.Position).Magnitude
					if d < bestDist then
						bestDist = d
						bestModel = model
					end
				end
			end
		end
	end
	local npcs = Workspace:FindFirstChild("NPCs")
	if npcs then
		for _, model in ipairs(npcs:GetChildren()) do
			if model:IsA("Model") then
				local thrp = model:FindFirstChild("HumanoidRootPart")
				local thum = model:FindFirstChildOfClass("Humanoid")
				if thrp and thum and thum.Health > 0 then
					local d = (thrp.Position - hrp.Position).Magnitude
					if d < bestDist then
						bestDist = d
						bestModel = model
					end
				end
			end
		end
	end
	return bestModel
end

local function FireCurrentCharAbility()
	local abilityEv = SafeResolve(ReplicatedStorage, { "Remotes", "AbilityEv" })
	if not abilityEv or not abilityEv:IsA("RemoteEvent") then
		Notify("Ability Unavailable", "ReplicatedStorage.Remotes.AbilityEv not found.", "Warning")
		return
	end
	local hrp = GetHRP()
	local char = GetCharacter()
	if not hrp or not char then
		return
	end
	local currChar = _G.temp_currChar or State.SelectedChar
	local targetModel = GetNearestTargetModel(86)

	if currChar == "The Weakest" then
		if targetModel then
			abilityEv:FireServer(targetModel)
		else
			Notify("Ability", "No target within 86 studs for Weakest Teleport.", "Warning")
		end
	elseif currChar == "Esper" then
		if targetModel then
			abilityEv:FireServer(targetModel, 0)
		else
			Notify("Ability", "No target within 86 studs for Pull.", "Warning")
		end
	elseif currChar == "The Ashen Ghost" then
		if targetModel and targetModel:FindFirstChild("HumanoidRootPart") then
			abilityEv:FireServer({
				Target = targetModel,
				User = char,
				TargetCF = targetModel.HumanoidRootPart.CFrame,
			})
		else
			Notify("Ability", "No target within 86 studs for Phantom Trade.", "Warning")
		end
	elseif currChar == "Demon Cyborg" then
		abilityEv:FireServer({ OwnerRootCFrame = hrp.CFrame })
	elseif currChar == "Don F" then
		abilityEv:FireServer({
			rootCF = hrp.CFrame,
			GroundPos = hrp.Position + Vector3.new(0, -2.99, 0),
		})
	elseif currChar == "Thunder God" then
		abilityEv:FireServer({ cfr = hrp.CFrame })
	elseif currChar == "Sleepy Samurai" then
		abilityEv:FireServer({
			cfr = hrp.CFrame,
			cfr2 = hrp.CFrame * CFrame.new(0, 0, -45),
		})
	elseif currChar == "Instinct Master" then
		abilityEv:FireServer({ cfr = CFrame.new(hrp.Position) })
	elseif currChar == "World Ender" then
		abilityEv:FireServer({
			id = math.random(100000, 999999),
			cfr = hrp.CFrame,
		})
	elseif currChar == "Fox Tamer" then
		abilityEv:FireServer({ cfr = hrp.CFrame })
	elseif currChar == "Admiral" then
		abilityEv:FireServer({
			rootCF = hrp.CFrame,
			SP = hrp.Position,
			hitPositions = {},
			Normals = {},
		})
	elseif currChar == "The One" or currChar == "Maid" then
		abilityEv:FireServer({})
	else
		abilityEv:FireServer()
	end
end

local function FireGloveAbility()
	local char = GetCharacter()
	if not char then
		return
	end
	local tool = char:FindFirstChildOfClass("Tool")
	if not tool then
		return
	end
	local ev = tool:FindFirstChild("AbilityEvent")
	if ev and ev:IsA("RemoteEvent") then
		pcall(function()
			ev:FireServer()
		end)
	end
end

-- PLAYER TAB
local PlayerTab = Window:AddTab({ Name = "Player", Icon = "lucide:user" })
local MovementSec = PlayerTab:AddSection({ Name = "Movement", Position = "left", Icon = "lucide:footprints" })
local ProtectionSec = PlayerTab:AddSection({ Name = "Protections & Info", Position = "right", Icon = "lucide:shield" })

MovementSec:AddToggle({
	Name = "Speed Boost",
	Default = false,
	Flag = "SpeedBoost",
	Callback = function(Value)
		if State.SpeedBoost == Value then
			return
		end
		State.SpeedBoost = Value
		UpdatePhysicsBinding()
		if not Value then
			local hum = GetHumanoid()
			if hum then
				hum.WalkSpeed = 16
			end
		end
	end,
})

MovementSec:AddSlider({
	Name = "Walk Speed",
	Min = 16,
	Max = 150,
	Default = 16,
	Rounding = 0,
	Type = " sps",
	Flag = "WalkSpeedVal",
	Callback = function(Value)
		if State.WalkSpeedVal == Value then
			return
		end
		State.WalkSpeedVal = Value
	end,
})

MovementSec:AddToggle({
	Name = "Jump Boost",
	Default = false,
	Flag = "JumpBoost",
	Callback = function(Value)
		if State.JumpBoost == Value then
			return
		end
		State.JumpBoost = Value
		UpdatePhysicsBinding()
		if not Value then
			local hum = GetHumanoid()
			if hum then
				hum.JumpHeight = 7.2
			end
		end
	end,
})

MovementSec:AddSlider({
	Name = "Jump Height",
	Min = 7.2,
	Max = 80,
	Default = 7.2,
	Rounding = 1,
	Type = " st",
	Flag = "JumpHeightVal",
	Callback = function(Value)
		if State.JumpHeightVal == Value then
			return
		end
		State.JumpHeightVal = Value
	end,
})

MovementSec:AddToggle({
	Name = "Custom Gravity",
	Default = false,
	Flag = "GravityEnabled",
	Callback = function(Value)
		if State.GravityEnabled == Value then
			return
		end
		State.GravityEnabled = Value
		UpdatePhysicsBinding()
		if not Value then
			Workspace.Gravity = 196.2
		end
	end,
})

MovementSec:AddSlider({
	Name = "Gravity",
	Min = 20,
	Max = 300,
	Default = 196.2,
	Rounding = 1,
	Flag = "GravityVal",
	Callback = function(Value)
		if State.GravityVal == Value then
			return
		end
		State.GravityVal = Value
	end,
})

MovementSec:AddToggle({
	Name = "Infinite Jump",
	Default = false,
	Flag = "InfJump",
	Callback = function(Value)
		if State.InfJump == Value then
			return
		end
		State.InfJump = Value
		DisconnectKey("InfJump")
		if Value then
			Connections.InfJump = UserInputService.JumpRequest:Connect(function()
				if not State.InfJump then
					return
				end
				local hum = GetHumanoid()
				if hum and hum.Health > 0 then
					hum:ChangeState(Enum.HumanoidStateType.Jumping)
				end
			end)
		end
	end,
})

MovementSec:AddToggle({
	Name = "Noclip",
	Default = false,
	Flag = "Noclip",
	Callback = function(Value)
		if State.Noclip == Value then
			return
		end
		State.Noclip = Value
		DisconnectKey("Noclip")
		if Value then
			Connections.Noclip = RunService.Stepped:Connect(function()
				if not State.Noclip then
					return
				end
				local char = GetCharacter()
				if not char then
					return
				end
				for _, part in ipairs(char:GetDescendants()) do
					if part:IsA("BasePart") and part.CanCollide then
						part.CanCollide = false
					end
				end
			end)
		else
			local char = GetCharacter()
			if char then
				for _, part in ipairs(char:GetChildren()) do
					if part:IsA("BasePart") and part.Name ~= "HumanoidRootPart" then
						part.CanCollide = true
					end
				end
			end
		end
	end,
})

local CloudStatus = ProtectionSec:AddStatus({ Name = "Wins / CP", Text = "Loading...", Type = "Neutral" })
local CharStatus = ProtectionSec:AddStatus({ Name = "Character", Text = "None", Type = "Info" })

ProtectionSec:AddToggle({
	Name = "Anti-Ragdoll",
	Default = false,
	Flag = "AntiRagdoll",
	Callback = function(Value)
		if State.AntiRagdoll == Value then
			return
		end
		State.AntiRagdoll = Value
		DisconnectKey("AntiRagdoll")
		if Value then
			Connections.AntiRagdoll = RunService.Heartbeat:Connect(function()
				if not State.AntiRagdoll then
					return
				end
				local char = GetCharacter()
				local hum = GetHumanoid(char)
				if not char or not hum then
					return
				end
				local isRag = char:FindFirstChild("IsRagdolled")
				local ragTag = CollectionService:HasTag(char, "Ragdoll")
				if (isRag and isRag:IsA("BoolValue") and isRag.Value) or ragTag or hum.PlatformStand then
					local onRag = SafeResolve(ReplicatedStorage, { "Ragdoll", "onRagdolled" })
					if onRag and onRag:IsA("RemoteEvent") then
						pcall(function()
							onRag:FireServer(char, true)
						end)
					end
					if isRag and isRag:IsA("BoolValue") then
						isRag.Value = false
					end
					hum.PlatformStand = false
					hum:ChangeState(Enum.HumanoidStateType.GettingUp)
					local cam = Workspace.CurrentCamera
					if cam and cam.CameraSubject ~= hum then
						cam.CameraSubject = hum
					end
				end
			end)
		end
	end,
})

ProtectionSec:AddToggle({
	Name = "Auto Return on Fall",
	Default = false,
	Flag = "AutoFallSave",
	Callback = function(Value)
		if State.AutoFallSave == Value then
			return
		end
		State.AutoFallSave = Value
		DisconnectKey("AutoFallSave")
		if Value then
			Connections.AutoFallSave = RunService.Heartbeat:Connect(function()
				if not State.AutoFallSave then
					return
				end
				local hrp = GetHRP()
				local hum = GetHumanoid()
				if not hrp or not hum or hum.Health <= 0 then
					return
				end
				if hum.FloorMaterial ~= Enum.Material.Air then
					LastSafeCFrame = hrp.CFrame
				elseif LastSafeCFrame and (LastSafeCFrame.Position.Y - hrp.Position.Y) > 32 then
					hrp.AssemblyLinearVelocity = Vector3.zero
					hrp.CFrame = LastSafeCFrame * CFrame.new(0, 3, 0)
				end
			end)
		end
	end,
})

ProtectionSec:AddToggle({
	Name = "Anti-AFK",
	Default = false,
	Flag = "AntiAFK",
	Callback = function(Value)
		if State.AntiAFK == Value then
			return
		end
		State.AntiAFK = Value
		DisconnectKey("AntiAFK")
		if Value then
			local ok, vu = pcall(function()
				return game:GetService("VirtualUser")
			end)
			if ok and vu then
				Connections.AntiAFK = LocalPlayer.Idled:Connect(function()
					pcall(function()
						vu:CaptureController()
						vu:ClickButton2(Vector2.new())
					end)
				end)
			else
				Notify("Anti-AFK", "VirtualUser unavailable.", "Warning")
			end
		end
	end,
})

ProtectionSec:AddButton({
	Name = "Teleport to Last Safe Spot",
	Icon = "lucide:corner-up-left",
	Callback = function()
		if LastSafeCFrame then
			TeleportToCFrame(LastSafeCFrame * CFrame.new(0, 3, 0))
		else
			Notify("Safe Spot", "No grounded position recorded yet.", "Warning")
		end
	end,
})

ProtectionSec:AddButton({
	Name = "Reset Character",
	Icon = "lucide:rotate-ccw",
	Callback = function()
		local hum = GetHumanoid()
		if hum then
			hum.Health = 0
		end
	end,
})

-- WORLD TAB
local WorldTab = Window:AddTab({ Name = "World", Icon = "lucide:map" })
local CheckpointSec = WorldTab:AddSection({ Name = "Checkpoints & Tower", Position = "left", Icon = "lucide:flag" })
local ObbySec = WorldTab:AddSection({ Name = "Obby & Landmarks", Position = "right", Icon = "lucide:compass" })

local initialCheckpoints = GetCheckpointList()
local CheckpointDropdown = CheckpointSec:AddDropdown({
	Name = "Checkpoint",
	Values = initialCheckpoints,
	Default = initialCheckpoints[1] or "",
	Search = true,
	Flag = "SelectedCheckpoint",
	Callback = function(Value)
		if State.SelectedCheckpoint == Value then
			return
		end
		State.SelectedCheckpoint = Value
	end,
})

CheckpointSec:AddButton({
	Name = "Teleport to Checkpoint",
	Icon = "lucide:navigation",
	Callback = function()
		local _, root = GetCheckpointList()
		if not root then
			Notify("Checkpoints", "Checkpoint folder not found.", "Error")
			return
		end
		local targetName = CheckpointDropdown:GetValue()
		local target = targetName and root:FindFirstChild(tostring(targetName))
		local cf = GetObjectCFrame(target)
		if cf then
			TeleportToCFrame(cf * CFrame.new(0, 4, 0))
		else
			Notify("Checkpoints", "Selected checkpoint not found.", "Warning")
		end
	end,
})

CheckpointSec:AddButton({
	Name = "Next Checkpoint",
	Icon = "lucide:arrow-right",
	Callback = function()
		local _, root = GetCheckpointList()
		if not root then
			Notify("Checkpoints", "Checkpoint folder not found.", "Error")
			return
		end
		local currCp = 0
		if type(_G.DataSync) == "table" and type(_G.DataSync.LocalData) == "table" and type(_G.DataSync.LocalData.Cloud) == "table" then
			currCp = tonumber(_G.DataSync.LocalData.Cloud.Checkpoint) or 0
		end
		local nextTarget = root:FindFirstChild(tostring(currCp + 1))
		local cf = GetObjectCFrame(nextTarget)
		if cf then
			TeleportToCFrame(cf * CFrame.new(0, 4, 0))
		else
			Notify("Checkpoints", "Next checkpoint (" .. tostring(currCp + 1) .. ") not found.", "Warning")
		end
	end,
})

CheckpointSec:AddButton({
	Name = "Highest Checkpoint",
	Icon = "lucide:trophy",
	Callback = function()
		local list, root = GetCheckpointList()
		if not root or #list == 0 then
			Notify("Checkpoints", "No checkpoints available.", "Warning")
			return
		end
		local top = root:FindFirstChild(list[#list])
		local cf = GetObjectCFrame(top)
		if cf then
			TeleportToCFrame(cf * CFrame.new(0, 4, 0))
		else
			Notify("Checkpoints", "Highest checkpoint part missing.", "Warning")
		end
	end,
})

local initialTowers = GetTowerList()
local TowerDropdown = CheckpointSec:AddDropdown({
	Name = "Tower Section",
	Values = initialTowers,
	Default = initialTowers[1] or "",
	Search = true,
	Flag = "TowerTarget",
	Callback = function(Value)
		if State.TowerTarget == Value then
			return
		end
		State.TowerTarget = Value
	end,
})

CheckpointSec:AddButton({
	Name = "Teleport to Tower Section",
	Icon = "lucide:building",
	Callback = function()
		local _, root = GetTowerList()
		if not root then
			Notify("Tower", "Tower folder not found.", "Error")
			return
		end
		local targetName = TowerDropdown:GetValue()
		local target = targetName and root:FindFirstChild(tostring(targetName))
		local cf = GetObjectCFrame(target)
		if cf then
			TeleportToCFrame(cf * CFrame.new(0, 5, 0))
		else
			Notify("Tower", "No valid part in selected Tower section.", "Warning")
		end
	end,
})

CheckpointSec:AddButton({
	Name = "Refresh World Lists",
	Icon = "lucide:refresh-cw",
	Callback = function()
		local cps = GetCheckpointList()
		CheckpointDropdown:SetValues(cps)
		local tws = GetTowerList()
		TowerDropdown:SetValues(tws)
		Notify("World", "Refreshed checkpoints and tower sections.", "Success")
	end,
})

ObbySec:AddToggle({
	Name = "Disable Obstacle Hazards",
	Default = false,
	Flag = "NoObbyDamage",
	Callback = function(Value)
		if State.NoObbyDamage == Value then
			return
		end
		State.NoObbyDamage = Value
		local obstacles = SafeResolve(Workspace, { "World", "Debug1", "obstacles" })
		if not obstacles then
			if Value then
				Notify("Obstacles", "Obstacles folder not found.", "Warning")
			end
			return
		end
		if Value then
			for _, desc in ipairs(obstacles:GetDescendants()) do
				if desc:IsA("BasePart") then
					local fn = desc:GetAttribute("Function")
					local hasDmg = desc:FindFirstChild("DoDamage") or fn == "HealthZero" or fn == "DoDamage" or fn == "TrainHit" or desc:GetAttribute("Touch")
					if hasDmg and ObbyCanTouchCache[desc] == nil then
						ObbyCanTouchCache[desc] = desc.CanTouch
						desc.CanTouch = false
					end
				end
			end
		else
			for part, orig in pairs(ObbyCanTouchCache) do
				if part and part.Parent then
					part.CanTouch = orig
				end
			end
			table.clear(ObbyCanTouchCache)
		end
	end,
})

ObbySec:AddToggle({
	Name = "Stabilize Fading Platforms",
	Default = false,
	Flag = "StabilizeFade",
	Callback = function(Value)
		if State.StabilizeFade == Value then
			return
		end
		State.StabilizeFade = Value
		local obstacles = SafeResolve(Workspace, { "World", "Debug1", "obstacles" })
		if not obstacles then
			return
		end
		if Value then
			for _, desc in ipairs(obstacles:GetDescendants()) do
				if desc:IsA("BasePart") then
					local fn = desc:GetAttribute("Function")
					if fn == "ObjectFadeAway" or fn == "SinkFadeServer" or fn == "SinkFade" then
						if FadeCache[desc] == nil then
							FadeCache[desc] = { CanTouch = desc.CanTouch, CanCollide = desc.CanCollide, Transparency = desc.Transparency }
						end
						desc.CanTouch = false
						desc.CanCollide = true
						desc.Transparency = 0
					end
				end
			end
		else
			for part, orig in pairs(FadeCache) do
				if part and part.Parent then
					part.CanTouch = orig.CanTouch
					part.CanCollide = orig.CanCollide
					part.Transparency = orig.Transparency
				end
			end
			table.clear(FadeCache)
		end
	end,
})

ObbySec:AddToggle({
	Name = "Disable PushWalls",
	Default = false,
	Flag = "NoPushWall",
	Callback = function(Value)
		if State.NoPushWall == Value then
			return
		end
		State.NoPushWall = Value
		local tower6 = SafeResolve(Workspace, { "World", "Debug1", "Tower", "6" })
		if not tower6 then
			return
		end
		if Value then
			for _, desc in ipairs(tower6:GetDescendants()) do
				if desc:IsA("BasePart") and (string.find(desc.Name:lower(), "push") or string.find(desc.Name:lower(), "wall")) then
					if PushWallCache[desc] == nil then
						PushWallCache[desc] = desc.CanCollide
					end
					desc.CanCollide = false
				end
			end
		else
			for part, orig in pairs(PushWallCache) do
				if part and part.Parent then
					part.CanCollide = orig
				end
			end
			table.clear(PushWallCache)
		end
	end,
})

ObbySec:AddButton({
	Name = "TP to SpawnLocation",
	Icon = "lucide:home",
	Callback = function()
		local sp = Workspace:FindFirstChild("SpawnLocation")
		local cf = GetObjectCFrame(sp)
		if cf then
			TeleportToCFrame(cf * CFrame.new(0, 4, 0))
		else
			Notify("Teleport", "SpawnLocation not found.", "Warning")
		end
	end,
})

ObbySec:AddButton({
	Name = "TP to SpinWheel",
	Icon = "lucide:disc",
	Callback = function()
		local wheel = SafeResolve(Workspace, { "SpinWheel1", "BaseRoot" }) or Workspace:FindFirstChild("SpinWheel1")
		local cf = GetObjectCFrame(wheel)
		if cf then
			TeleportToCFrame(cf * CFrame.new(0, 4, 0))
		else
			Notify("Teleport", "SpinWheel1 not found.", "Warning")
		end
	end,
})

ObbySec:AddButton({
	Name = "TP to Wait Characters",
	Icon = "lucide:clock",
	Callback = function()
		local target = SafeResolve(Workspace, { "World", "Debug1", "Tower", "1", "Wait Characters" })
		local cf = GetObjectCFrame(target)
		if cf then
			TeleportToCFrame(cf * CFrame.new(0, 4, 0))
		else
			Notify("Teleport", "Wait Characters not found.", "Warning")
		end
	end,
})

ObbySec:AddButton({
	Name = "TP to Like Starterpack",
	Icon = "lucide:gift",
	Callback = function()
		local target = SafeResolve(Workspace, { "World", "Debug1", "Tower", "1", "Like Starterpack" })
		local cf = GetObjectCFrame(target)
		if cf then
			TeleportToCFrame(cf * CFrame.new(0, 4, 0))
		else
			Notify("Teleport", "Like Starterpack not found.", "Warning")
		end
	end,
})

-- COMBAT TAB
local CombatTab = Window:AddTab({ Name = "Combat", Icon = "lucide:swords" })
local CharAbilitySec = CombatTab:AddSection({ Name = "Character & Gloves", Position = "left", Icon = "lucide:sparkles" })
local TargetSec = CombatTab:AddSection({ Name = "Players & Targets", Position = "right", Icon = "lucide:crosshair" })

local CharacterList = {
	"Esper",
	"Ninja",
	"Sand Guy",
	"Volleyball Scrub",
	"Pirate King",
	"The Weakest",
	"Mr. Harmon",
	"Sorcerer",
	"Maid",
	"The Ashen Ghost",
	"Thunder God",
	"World Ender",
	"Don F",
	"Admiral",
	"Sleepy Samurai",
	"The Cursed One",
	"Fallen Prince",
	"Instinct Master",
	"Demon Cyborg",
	"Fox Tamer",
	"The One",
}

CharAbilitySec:AddDropdown({
	Name = "Character",
	Values = CharacterList,
	Default = "Esper",
	Search = true,
	Flag = "SelectedChar",
	Callback = function(Value)
		if State.SelectedChar == Value then
			return
		end
		State.SelectedChar = Value
	end,
})

CharAbilitySec:AddButton({
	Name = "Select Character",
	Icon = "lucide:user-check",
	Callback = function()
		local selEv = SafeResolve(ReplicatedStorage, { "Remotes", "CharacterSelect" })
		if selEv and selEv:IsA("RemoteEvent") then
			selEv:FireServer(State.SelectedChar)
			Notify("Character Select", "Requested: " .. tostring(State.SelectedChar), "Success")
		else
			Notify("Character Select", "CharacterSelect remote not found.", "Error")
		end
	end,
})

CharAbilitySec:AddButton({
	Name = "Trigger Character Ability",
	Icon = "lucide:zap",
	Callback = function()
		FireCurrentCharAbility()
	end,
})

CharAbilitySec:AddToggle({
	Name = "Auto Character Ability",
	Default = false,
	Flag = "AutoCharAbility",
	Callback = function(Value)
		if State.AutoCharAbility == Value then
			return
		end
		State.AutoCharAbility = Value
		if Value then
			task.spawn(function()
				while State.AutoCharAbility do
					pcall(FireCurrentCharAbility)
					task.wait(math.max(0.5, State.CharAbilityDelay))
				end
			end)
		end
	end,
})

CharAbilitySec:AddSlider({
	Name = "Ability Interval",
	Min = 0.5,
	Max = 30,
	Default = 3,
	Rounding = 1,
	Type = " s",
	Flag = "CharAbilityDelay",
	Callback = function(Value)
		if State.CharAbilityDelay == Value then
			return
		end
		State.CharAbilityDelay = Value
	end,
})

CharAbilitySec:AddButton({
	Name = "Trigger Equipped Glove Ability",
	Icon = "lucide:hand",
	Callback = function()
		FireGloveAbility()
	end,
})

CharAbilitySec:AddToggle({
	Name = "Auto Glove Ability",
	Default = false,
	Flag = "AutoGloveAbility",
	Callback = function(Value)
		if State.AutoGloveAbility == Value then
			return
		end
		State.AutoGloveAbility = Value
		if Value then
			task.spawn(function()
				while State.AutoGloveAbility do
					pcall(FireGloveAbility)
					task.wait(math.max(0.2, State.GloveDelay))
				end
			end)
		end
	end,
})

CharAbilitySec:AddSlider({
	Name = "Glove Interval",
	Min = 0.2,
	Max = 10,
	Default = 1,
	Rounding = 1,
	Type = " s",
	Flag = "GloveDelay",
	Callback = function(Value)
		if State.GloveDelay == Value then
			return
		end
		State.GloveDelay = Value
	end,
})

local initialPlayers = GetPlayerList()
local TargetDropdown = TargetSec:AddDropdown({
	Name = "Target Player",
	Values = initialPlayers,
	Default = initialPlayers[1] or "",
	Search = true,
	Flag = "TargetPlayer",
	Callback = function(Value)
		if State.TargetPlayer == Value then
			return
		end
		State.TargetPlayer = Value
	end,
})

TargetSec:AddButton({
	Name = "Refresh Player List",
	Icon = "lucide:users",
	Callback = function()
		TargetDropdown:SetValues(GetPlayerList())
	end,
})

TargetSec:AddButton({
	Name = "Teleport to Target",
	Icon = "lucide:locate",
	Callback = function()
		local name = TargetDropdown:GetValue()
		local targetPlr = name and Players:FindFirstChild(name)
		local thrp = targetPlr and targetPlr.Character and targetPlr.Character:FindFirstChild("HumanoidRootPart")
		if not thrp then
			local pf = Workspace:FindFirstChild("PlayerFolder")
			local m = pf and name and pf:FindFirstChild(name)
			thrp = m and m:FindFirstChild("HumanoidRootPart")
		end
		if thrp then
			TeleportToCFrame(thrp.CFrame * CFrame.new(0, 2, 3))
		else
			Notify("Target", "Target player character not found.", "Warning")
		end
	end,
})

TargetSec:AddToggle({
	Name = "Orbit Target",
	Default = false,
	Flag = "OrbitTarget",
	Callback = function(Value)
		if State.OrbitTarget == Value then
			return
		end
		State.OrbitTarget = Value
		DisconnectKey("OrbitTarget")
		if Value then
			local angle = 0
			Connections.OrbitTarget = RunService.Heartbeat:Connect(function(dt)
				if not State.OrbitTarget then
					return
				end
				local name = TargetDropdown:GetValue()
				local targetPlr = name and Players:FindFirstChild(name)
				local thrp = targetPlr and targetPlr.Character and targetPlr.Character:FindFirstChild("HumanoidRootPart")
				local myHrp = GetHRP()
				if thrp and myHrp then
					angle = angle + dt * 4
					local offset = Vector3.new(math.cos(angle) * 6, 1, math.sin(angle) * 6)
					myHrp.AssemblyLinearVelocity = Vector3.zero
					myHrp.CFrame = CFrame.lookAt(thrp.Position + offset, thrp.Position)
				end
			end)
		end
	end,
})

TargetSec:AddButton({
	Name = "Fire KillNote on Target",
	Icon = "lucide:skull",
	Callback = function()
		local name = TargetDropdown:GetValue()
		local ev = SafeResolve(ReplicatedStorage, { "Remotes", "KillNoteEv" })
		if not name or name == "" then
			Notify("KillNote", "Select a target player first.", "Warning")
			return
		end
		if ev and ev:IsA("RemoteEvent") then
			ev:FireServer(name)
			Notify("KillNote", "Sent KillNote request for " .. name, "Info")
		else
			Notify("KillNote", "KillNoteEv remote not found.", "Error")
		end
	end,
})

-- AUTOMATION & VISUALS TAB
local AutoVisTab = Window:AddTab({ Name = "Auto & Visuals", Icon = "lucide:eye" })
local AutoSec = AutoVisTab:AddSection({ Name = "Automation & Interactables", Position = "left", Icon = "lucide:bot" })
local VisualSec = AutoVisTab:AddSection({ Name = "ESP & Camera", Position = "right", Icon = "lucide:scan" })

AutoSec:AddButton({
	Name = "Claim Time Character",
	Icon = "lucide:clock",
	Callback = function()
		local ev = SafeResolve(ReplicatedStorage, { "Remotes", "claimTimeCharacter" })
		if ev and ev:IsA("RemoteEvent") then
			ev:FireServer()
			Notify("Claim", "Fired claimTimeCharacter.", "Success")
		else
			Notify("Claim", "claimTimeCharacter remote not found.", "Warning")
		end
	end,
})

AutoSec:AddToggle({
	Name = "Auto Claim Time Character",
	Default = false,
	Flag = "AutoClaimTime",
	Callback = function(Value)
		if State.AutoClaimTime == Value then
			return
		end
		State.AutoClaimTime = Value
		if Value then
			task.spawn(function()
				while State.AutoClaimTime do
					local ev = SafeResolve(ReplicatedStorage, { "Remotes", "claimTimeCharacter" })
					if ev and ev:IsA("RemoteEvent") then
						pcall(function()
							ev:FireServer()
						end)
					end
					task.wait(10)
				end
			end)
		end
	end,
})

AutoSec:AddButton({
	Name = "Claim Pirate King (Group)",
	Icon = "lucide:crown",
	Callback = function()
		local ev = SafeResolve(ReplicatedStorage, { "Remotes", "ClaimCharacter" })
		if ev and ev:IsA("RemoteEvent") then
			ev:FireServer("Pirate King")
			Notify("Claim", "Requested Pirate King unlock.", "Info")
		else
			Notify("Claim", "ClaimCharacter remote not found.", "Warning")
		end
	end,
})

AutoSec:AddButton({
	Name = "Spin Wheel Now",
	Icon = "lucide:disc-3",
	Callback = function()
		local rollEv = SafeResolve(ReplicatedStorage, { "Rolls", "assets", "Events", "Roll" })
		if rollEv and rollEv:IsA("RemoteEvent") then
			rollEv:FireServer("SpinWheel1")
			Notify("SpinWheel", "Fired SpinWheel1.", "Success")
		else
			Notify("SpinWheel", "Roll remote not found.", "Warning")
		end
	end,
})

AutoSec:AddToggle({
	Name = "Auto Spin Wheel",
	Default = false,
	Flag = "AutoSpinWheel",
	Callback = function(Value)
		if State.AutoSpinWheel == Value then
			return
		end
		State.AutoSpinWheel = Value
		if Value then
			task.spawn(function()
				while State.AutoSpinWheel do
					local rollEv = SafeResolve(ReplicatedStorage, { "Rolls", "assets", "Events", "Roll" })
					if rollEv and rollEv:IsA("RemoteEvent") then
						pcall(function()
							rollEv:FireServer("SpinWheel1")
						end)
					end
					task.wait(3)
				end
			end)
		end
	end,
})

local initialDroppers = GetDropperList()
local DropperDropdown = AutoSec:AddDropdown({
	Name = "Dropper Item",
	Values = initialDroppers,
	Default = initialDroppers[1] or "",
	Search = true,
	Flag = "SelectedDropper",
	Callback = function(Value)
		if State.SelectedDropper == Value then
			return
		end
		State.SelectedDropper = Value
	end,
})

AutoSec:AddButton({
	Name = "Teleport to Dropper Item",
	Icon = "lucide:package",
	Callback = function()
		local _, dropper = GetDropperList()
		local name = DropperDropdown:GetValue()
		local item = dropper and name and dropper:FindFirstChild(name)
		local cf = GetObjectCFrame(item)
		if cf then
			TeleportToCFrame(cf * CFrame.new(0, 3, 0))
		else
			Notify("Dropper", "Dropper item not found.", "Warning")
		end
	end,
})

local initialTrollBtns = GetTrollButtonList()
local TrollDropdown = AutoSec:AddDropdown({
	Name = "Troll Button",
	Values = initialTrollBtns,
	Default = initialTrollBtns[1] or "",
	Search = true,
	Flag = "SelectedTrollBtn",
	Callback = function(Value)
		if State.SelectedTrollBtn == Value then
			return
		end
		State.SelectedTrollBtn = Value
	end,
})

AutoSec:AddButton({
	Name = "Teleport to Troll Button",
	Icon = "lucide:mouse-pointer-click",
	Callback = function()
		local _, btns = GetTrollButtonList()
		local name = TrollDropdown:GetValue()
		local btn = btns and name and btns:FindFirstChild(name)
		local cf = GetObjectCFrame(btn)
		if cf then
			TeleportToCFrame(cf * CFrame.new(0, 3, 0))
		else
			Notify("Troll Buttons", "Button not found.", "Warning")
		end
	end,
})

VisualSec:AddToggle({
	Name = "Player ESP",
	Default = false,
	Flag = "PlayerESP",
	Callback = function(Value)
		if State.PlayerESP == Value then
			return
		end
		State.PlayerESP = Value
		if not Value then
			ClearESPGroup("Players")
		end
	end,
})

VisualSec:AddColorPicker({
	Name = "Player ESP Color",
	Default = Color3.fromRGB(3, 169, 244),
	Flag = "PlayerESPColor",
	Callback = function(Color)
		State.PlayerESPColor = Color
	end,
})

VisualSec:AddToggle({
	Name = "NPC ESP",
	Default = false,
	Flag = "NPCESP",
	Callback = function(Value)
		if State.NPCESP == Value then
			return
		end
		State.NPCESP = Value
		if not Value then
			ClearESPGroup("NPCs")
		end
	end,
})

VisualSec:AddColorPicker({
	Name = "NPC ESP Color",
	Default = Color3.fromRGB(255, 170, 0),
	Flag = "NPCESPColor",
	Callback = function(Color)
		State.NPCESPColor = Color
	end,
})

VisualSec:AddToggle({
	Name = "Interactable ESP",
	Default = false,
	Flag = "InteractableESP",
	Callback = function(Value)
		if State.InteractableESP == Value then
			return
		end
		State.InteractableESP = Value
		if not Value then
			ClearESPGroup("Interactables")
		end
	end,
})

VisualSec:AddToggle({
	Name = "Custom FOV",
	Default = false,
	Flag = "CustomFOV",
	Callback = function(Value)
		if State.CustomFOV == Value then
			return
		end
		State.CustomFOV = Value
		UpdatePhysicsBinding()
		if not Value then
			local cam = Workspace.CurrentCamera
			if cam then
				cam.FieldOfView = 70
			end
		end
	end,
})

VisualSec:AddSlider({
	Name = "Field of View",
	Min = 50,
	Max = 120,
	Default = 70,
	Rounding = 0,
	Flag = "FOVValue",
	Callback = function(Value)
		if State.FOVValue == Value then
			return
		end
		State.FOVValue = Value
	end,
})

VisualSec:AddToggle({
	Name = "Fullbright",
	Default = false,
	Flag = "Fullbright",
	Callback = function(Value)
		if State.Fullbright == Value then
			return
		end
		State.Fullbright = Value
		if Value then
			if not SavedLighting then
				SavedLighting = {
					Brightness = Lighting.Brightness,
					ClockTime = Lighting.ClockTime,
					FogEnd = Lighting.FogEnd,
					GlobalShadows = Lighting.GlobalShadows,
					Ambient = Lighting.Ambient,
				}
			end
			Lighting.Brightness = 2
			Lighting.ClockTime = 14
			Lighting.FogEnd = 100000
			Lighting.GlobalShadows = false
			Lighting.Ambient = Color3.fromRGB(200, 200, 200)
		elseif SavedLighting then
			Lighting.Brightness = SavedLighting.Brightness
			Lighting.ClockTime = SavedLighting.ClockTime
			Lighting.FogEnd = SavedLighting.FogEnd
			Lighting.GlobalShadows = SavedLighting.GlobalShadows
			Lighting.Ambient = SavedLighting.Ambient
		end
	end,
})

VisualSec:AddToggle({
	Name = "Disable Camera Blur & Shake",
	Default = false,
	Flag = "NoCamFX",
	Callback = function(Value)
		if State.NoCamFX == Value then
			return
		end
		State.NoCamFX = Value
		UpdatePhysicsBinding()
	end,
})

-- BACKGROUND LOOPS (ESP & STATUS)
task.spawn(function()
	while task.wait(0.4) do
		if State.PlayerESP then
			CleanupStaleESP(ESPStore.Players)
			local pf = Workspace:FindFirstChild("PlayerFolder")
			if pf then
				for _, model in ipairs(pf:GetChildren()) do
					if model:IsA("Model") and model.Name ~= LocalPlayer.Name then
						CreateESPForTarget(ESPStore.Players, model, model.Name, State.PlayerESPColor)
					end
				end
			end
		end

		if State.NPCESP then
			CleanupStaleESP(ESPStore.NPCs)
			local npcs = Workspace:FindFirstChild("NPCs")
			if npcs then
				for _, model in ipairs(npcs:GetChildren()) do
					if model:IsA("Model") then
						CreateESPForTarget(ESPStore.NPCs, model, model.Name, State.NPCESPColor)
					end
				end
			end
		end

		if State.InteractableESP then
			CleanupStaleESP(ESPStore.Interactables)
			local targets = {
				{ Inst = SafeResolve(Workspace, { "SpinWheel1", "BaseRoot" }), Name = "SpinWheel1", Color = Color3.fromRGB(0, 255, 170) },
				{ Inst = SafeResolve(Workspace, { "World", "Debug1", "Tower", "1", "Wait Characters" }), Name = "Wait Characters", Color = Color3.fromRGB(255, 215, 0) },
				{ Inst = SafeResolve(Workspace, { "World", "Debug1", "Tower", "1", "Like Starterpack" }), Name = "Like Starterpack", Color = Color3.fromRGB(255, 100, 200) },
			}
			for _, item in ipairs(targets) do
				if item.Inst then
					CreateESPForTarget(ESPStore.Interactables, item.Inst, item.Name, item.Color)
				end
			end
		end

		pcall(function()
			if type(_G.DataSync) == "table" and type(_G.DataSync.LocalData) == "table" and type(_G.DataSync.LocalData.Cloud) == "table" then
				local cloud = _G.DataSync.LocalData.Cloud
				CloudStatus:SetStatus(string.format("%s Wins | CP %s", tostring(cloud.Wins or 0), tostring(cloud.Checkpoint or 0)), "Success")
			end
			if _G.temp_currChar then
				CharStatus:SetStatus(tostring(_G.temp_currChar), "Info")
			end
		end)
	end
end)

Connections.PlayerAdded = Players.PlayerAdded:Connect(function()
	TargetDropdown:SetValues(GetPlayerList())
end)

Connections.PlayerRemoving = Players.PlayerRemoving:Connect(function()
	TargetDropdown:SetValues(GetPlayerList())
end)

Window:OnDestroy(function()
	for k in pairs(Connections) do
		DisconnectKey(k)
	end
	if PhysicsBound then
		PhysicsBound = false
		pcall(function()
			RunService:UnbindFromRenderStep("S404_PhysicsOverride")
		end)
	end
	ClearESPGroup("Players")
	ClearESPGroup("NPCs")
	ClearESPGroup("Interactables")
	State.AutoCharAbility = false
	State.AutoGloveAbility = false
	State.AutoClaimTime = false
	State.AutoSpinWheel = false
end)

Window:OnReady(function(Win)
	Win:Notify({
		Title = "Scripting 404",
		Content = "Menara Slap Anime loaded successfully.",
		Type = "Success",
		Duration = 4,
	})
end)