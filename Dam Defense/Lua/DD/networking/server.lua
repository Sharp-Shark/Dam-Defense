if CLIENT then return end

-- Networking utilities

DD.syncItemVelocitiy = function (item, force, client)
	if item.body == nil then return end
	
	local velocity = item.body.LinearVelocity
	local force = force or Vector2()
	
	local message = Networking.Start("syncItemVelocitiy")
	message.WriteUInt16(item.ID)
	message.WriteSingle(velocity.x)
	message.WriteSingle(velocity.y)
	message.WriteSingle(force.x)
	message.WriteSingle(force.y)
	
	if client ~= nil then
		Networking.Send(message, client.Connection)
	else
		Networking.Send(message)
	end
end
DD.syncCharacterVelocity = function (character, force, client)
	local velocity = character.AnimController.Collider.LinearVelocity
	local force = force or Vector2()
	
	local message = Networking.Start("syncCharacterVelocity")
	message.WriteUInt16(character.ID)
	message.WriteSingle(velocity.x)
	message.WriteSingle(velocity.y)
	message.WriteSingle(force.x)
	message.WriteSingle(force.y)
	
	if client ~= nil then
		Networking.Send(message, client.Connection)
	else
		Networking.Send(message)
	end
end

-- Actual networking below

DD.clientsWithLua = {}
Networking.Receive("pingServer", function (message, client)
	DD.clientsWithLua[client] = true
	
	local message = Networking.Start("pingClient")
	Networking.Send(message, client.Connection)
end)
-- Ping reset if server restarts
local message = Networking.Start("pingReset")
Networking.Send(message)

local function escapeQuotes (str)
    return str:gsub("\"", "\\\"")
end

local function discordChatMessage (message, hook)
	if CLIENT or (not Game.ServerSettings.IsPublic) or (Game.ServerSettings.HasPassword) then return end

	local discordWebHook = DD.discordWebHook
	if hook ~= nil then
		discordWebHook = hook
	end
    local escapedName = escapeQuotes(Game.ServerSettings.ServerName)
    local escapedMessage = escapeQuotes(message)

    Networking.RequestPostHTTP(discordWebHook, function(result) end, '{\"content\": \"'..escapedMessage..'\", \"username\": \"'..escapedName..'\"}')
end

Hook.Add("client.connected", "DD.discordClientConnect", function (connectedClient)
	if SERVER and Game.ServerSettings.IsPublic and (not Game.ServerSettings.HasPassword) then
		local name = connectedClient.Name
		
		if DD.stringHas(name, 'http://') or DD.stringHas(name, 'https://') then
			name = '**[CENSORED]**'
		end
	
		if #Client.ClientList > 1 then
			discordChatMessage('01| ' .. name .. ' has joined! There are ' .. #Client.ClientList .. ' clients.')
		elseif #Client.ClientList > 0 then
			discordChatMessage('02| ' .. name .. ' has joined! There is ' .. #Client.ClientList .. ' client.')
		else
			discordChatMessage('03| ' .. name .. ' has joined! There are no clients.')
		end
	end
end)

Hook.Add("client.disconnected", "DD.discordClientDisconnect", function (disconnectedClient)
	if SERVER then
		DD.clientsWithLua[disconnectedClient] = nil
	end
	if SERVER and Game.ServerSettings.IsPublic and (not Game.ServerSettings.HasPassword) then
		local name = disconnectedClient.Name
		
		if DD.stringHas(name, 'http://') or DD.stringHas(name, 'https://') then
			name = '**[CENSORED]**'
		end
		
		if (#Client.ClientList - 1) > 1 then
			discordChatMessage('04| ' .. name .. ' has left. There are ' .. (#Client.ClientList - 1) .. ' clients.')
		elseif (#Client.ClientList - 1) > 0 then
			discordChatMessage('05| ' .. name .. ' has left. There is ' .. (#Client.ClientList - 1) .. ' client.')
		else
			discordChatMessage('06| ' .. name .. ' has left. There are no clients.')
		end
	end
end)

if SERVER and Game.ServerSettings.IsPublic and (not Game.ServerSettings.HasPassword) then
	discordChatMessage('00| Server is up and running!')
end

Networking.Receive("requestUpdateJobBans", function (message, client)
	if client.HasPermission(ClientPermissions.ConsoleCommands) then
		local message = Networking.Start("updateJobBans")
		message.WriteString(json.serialize(DD.jobBans))
		Networking.Send(message, client.Connection)
	end
end)

local clientRequestUpdateGUICharacterRoleCooldown = {}
Networking.Receive("requestUpdateGUICharacterRole", function (message, client)
	if client == nil then return end
	if (clientRequestUpdateGUICharacterRoleCooldown[client] ~= nil) and (DD.thinkCounter <= clientRequestUpdateGUICharacterRoleCooldown[client]) then return end
	clientRequestUpdateGUICharacterRoleCooldown[client] = DD.thinkCounter + 60 * 2

	local characterRole = {}
	local assignClientRole = function (client, role)
		if client == nil then return end
		if not DD.isClientCharacterAlive(client) then return end
		if characterRole[tostring(client.Character.ID)] == nil then characterRole[tostring(client.Character.ID)] = {} end
		characterRole[tostring(client.Character.ID)][role] = true
	end
	for event in DD.eventDirector.events do
		if (event.name == 'revolution') and (event.rebelsSet[client] or (DD.isClientCharacterAlive(client) and client.Character.TeamID == CharacterTeamType.Team2) or event.rebelsDoxHappened or not DD.isClientCharacterAlive(client)) then
			for rebel in event.rebels do
				assignClientRole(rebel, 'rebel')
			end
		elseif (event.name == 'gang') and event.gangstersSet[client] then
			assignClientRole(event.boss, 'boss')
			for goon in event.goons do
				assignClientRole(goon, 'goon')
			end
		elseif (event.name == 'murder') and (event.murderer == client) then
			assignClientRole(event.victim, 'victim')
		elseif (event.name == 'vip') and ((event.vip == client) or (event.guard == client)) then
			assignClientRole(event.vip, 'vip')
			assignClientRole(event.guard, 'guard')
		elseif ((event.name == 'arrest') or (event.name == 'arrest1984')) and event.isTargetKnown then
			assignClientRole(event.target, 'arresttarget')
		end
	end

	local message = Networking.Start("updateGUICharacterRole")
	message.WriteString(json.serialize(characterRole))
	Networking.Send(message, client.Connection)
end)