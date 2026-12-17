--!strict
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")

local Participants = {}

Participants.Tag = "Participant"

local function isActive(model: Instance): boolean
	return model:IsA("Model") and model:IsDescendantOf(workspace)
end

function Participants.bots(): { Model }
	local list = {}
	for _, model in CollectionService:GetTagged(Participants.Tag) do
		if isActive(model) then
			table.insert(list, model :: Model)
		end
	end
	table.sort(list, function(a, b)
		local ao = a:GetAttribute("JoinOrder")
		local bo = b:GetAttribute("JoinOrder")
		if typeof(ao) == "number" and typeof(bo) == "number" and ao ~= bo then
			return ao < bo
		end
		return a.Name < b.Name
	end)
	return list
end

function Participants.list(): { Instance }
	local list: { Instance } = {}
	for _, player in Players:GetPlayers() do
		table.insert(list, player)
	end
	for _, bot in Participants.bots() do
		table.insert(list, bot)
	end
	return list
end

function Participants.isBot(subject: Instance): boolean
	return not subject:IsA("Player")
end

function Participants.character(subject: Instance): Model?
	if subject:IsA("Player") then
		return subject.Character
	end
	return if subject:IsA("Model") then subject else nil
end

function Participants.root(subject: Instance): BasePart?
	local character = Participants.character(subject)
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if humanoid and humanoid.Health > 0 and root and root:IsA("BasePart") then
		return root
	end
	return nil
end

function Participants.displayName(subject: Instance): string
	if subject:IsA("Player") then
		return subject.DisplayName
	end
	local name = subject:GetAttribute("DisplayName")
	return if typeof(name) == "string" then name else subject.Name
end

function Participants.userId(subject: Instance): number
	if subject:IsA("Player") then
		return subject.UserId
	end
	local id = subject:GetAttribute("UserId")
	return if typeof(id) == "number" then id else 0
end

function Participants.watch(added: (Instance) -> (), removed: ((Instance) -> ())?): ()
	Players.PlayerAdded:Connect(added)
	for _, player in Players:GetPlayers() do
		task.spawn(added, player)
	end
	local seen: { [Instance]: boolean } = {}
	local function botAdded(model: Instance)
		if seen[model] or not isActive(model) then
			return
		end
		seen[model] = true
		added(model)
	end
	CollectionService:GetInstanceAddedSignal(Participants.Tag):Connect(botAdded)
	for _, model in CollectionService:GetTagged(Participants.Tag) do
		task.spawn(botAdded, model)
	end
	CollectionService:GetInstanceRemovedSignal(Participants.Tag):Connect(function(model: Instance)
		if seen[model] then
			seen[model] = nil
			if removed then
				removed(model)
			end
		end
	end)
	if removed then
		Players.PlayerRemoving:Connect(removed)
	end
end

return Participants
