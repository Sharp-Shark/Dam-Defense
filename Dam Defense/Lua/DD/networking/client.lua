if SERVER or Game.IsSingleplayer then return end

DD.receivedJobBans = false

Networking.Receive("updateJobBans", function (message, client)
	DD.jobBans = json.parse(message.ReadString())
	DD.receivedJobBans = true
end)

Networking.Receive("syncEntityRotation", function (message, client)
	local id = message.ReadUInt16()
	local rotation = message.ReadSingle()
	local entity = Entity.FindEntityByID(id)
	if entity == nil then return end
	entity.Rotation = rotation
	local component = entity.GetComponentString('Holdable')
	if component == nil then return end
	component.AttachToWall()
end)

Networking.Receive("syncEntityAttached", function (message, client)
	local id = message.ReadUInt16()
	local entity = Entity.FindEntityByID(id)
	if entity == nil then return end
	entity.GetComponentString('Holdable').AttachToWall()
end)

Networking.Receive("syncItemVelocitiy", function (message, client)
	local id = message.ReadUInt16()
	local velX = message.ReadSingle()
	local velY = message.ReadSingle()
	local forceX = message.ReadSingle()
	local forceY = message.ReadSingle()
	
	local item = Entity.FindEntityByID(id)
	if item == nil or item.body == nil then return end
	
	item.body.LinearVelocity = Vector2(velX, velY)
	item.body.ApplyForce(Vector2(forceX, forceY))
end)

Networking.Receive("syncCharacterVelocity", function (message, client)
	local id = message.ReadUInt16()
	local velX = message.ReadSingle()
	local velY = message.ReadSingle()
	local forceX = message.ReadSingle()
	local forceY = message.ReadSingle()
	
	local character = Entity.FindEntityByID(id)
	if character == nil then return end
	
	character.AnimController.Collider.LinearVelocity = Vector2(velX, velY)
	character.AnimController.Collider.ApplyForce(Vector2(forceX, forceY))
	for limb in character.AnimController.Limbs do
		limb.body.LinearVelocity = Vector2(velX, velY)
		limb.body.ApplyForce(Vector2(forceX, forceY))
	end
end)

Networking.Receive("updateGUICharacterRole", function (message, client)
	DD.gui.characterRole = json.parse(message.ReadString())
end)

local pingCooldown = 60
local pingDone = false
DD.thinkFunctions.ping = function ()
	if pingDone then return end
	if pingCooldown > 0 then
		pingCooldown = pingCooldown - 1
		return
	end
	pingCooldown = 60
	
	local message = Networking.Start("pingServer")
	Networking.Send(message)
end
Networking.Receive("pingReset", function (message, client)
	pingDone = false
end)
Networking.Receive("pingClient", function (message, client)
	pingDone = true
end)