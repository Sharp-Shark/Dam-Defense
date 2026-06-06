local registerCommand = function (name, help, onExecute, validArgs, isCheat)
	local name = 'dd_' .. name
	local func = onExecute
	if CLIENT then
		if Game.IsMultiplayer then
			func = function () return end
		else
			func = function (args) onExecute(nil, nil, args) end
		end
	end
	Game.AddCommand(name, help, func, validArgs, isCheat)
	if SERVER then
		Game.AssignOnClientRequestExecute(name, onExecute)
	end
end

local printPrivate = function (client, ...)
	local text = ''
	for key, value in pairs(table.pack(...)) do
		if key ~= 'n' then text = text .. tostring(value) end
	end
	if client == nil then
		print(text)
	else
		DD.messageClient(client, text, {preset = 'console'})
	end
end

-- Debug console dd_test
local func = function (client, cursorScreenPosition, args)
	local name = 'nil'
	if client ~= nil then name = '"' .. client.Name .. '"' end
	local position = 'nil'
	if cursorScreenPosition ~= nil then position = '(' .. cursorScreenPosition.X .. ', ' .. cursorScreenPosition.Y .. ')' end
	printPrivate(client, 'dd_test client:', name, ' position:', position, ' args:', DD.tablePrint(args, true))
end
if CLIENT and Game.IsMultiplayer then
	func = function () return end
end
local validArgs = function ()
	local tbl = {}
	local alphabet = DD.stringSplit('ABCDEFGHIJKLMNOPQRSTUVWXYZ', '')
	alphabet[27] = nil
	for n = 0, 9 do
		table.insert(tbl, {})
		for m = 0, #alphabet - 1 do
			table.insert(tbl[n+1], n .. alphabet[m + 1])
		end
	end
	return tbl
end
registerCommand('test', 'Prints the arguments as table.', func, validArgs, false)

-- Debug console dd_wiki
local func = function (client, cursorScreenPosition, args)
	local path = DD.generateWikiHTML()
	printPrivate(client, 'Wiki was created at ' .. path)
end
if SERVER then
	func = function () return end
end
registerCommand('wiki', 'Calls the "DD.generateWikiHTML" lua method.', func, nil, false)

-- Debug console dd_save
local func = function (client, cursorScreenPosition, args)
	printPrivate(client, DD.saving.save(args))
end
if CLIENT and Game.IsMultiplayer then
	func = function () return end
end
local validArgs = function ()
	local tbl = {}
	for n = 1, #DD.saving.keys do
		table.insert(tbl, {})
		for key in DD.saving.keys do
			table.insert(tbl[n], key)
		end
	end
	return tbl
end
registerCommand('save', 'Manually trigger saving of certain key-values. Useful if autosaving is disabled.', func, validArgs, false)

-- Debug console dd_showsave
local func = function (client, cursorScreenPosition, args)
	printPrivate(client, DD.saving.debug(true))
end
if CLIENT and Game.IsMultiplayer then
	func = function () return end
end
registerCommand('showsave', 'Prints out the value of keys that are saved. Useful for debugging.', func, nil, false)

-- Debug console dd_saveall
local func = function (client, cursorScreenPosition, args)
	printPrivate(client, DD.saving.save())
end
if CLIENT and Game.IsMultiplayer then
	func = function () return end
end
registerCommand('saveall', 'Manually trigger saving of all key-values. Useful if autosaving is disabled.', func, nil, false)

-- Debug console dd_toggledebugmode
local func = function (client, cursorScreenPosition, args)
	DD.debugMode = not DD.debugMode
	if DD.debugMode then
		printPrivate(client, 'Debug mode enabled.')
	else
		printPrivate(client, 'Debug mode disabled.')
	end
	if DD.saving.autoSave then DD.saving.save({'debugMode'}) end
end
if CLIENT and Game.IsMultiplayer then
	func = function () return end
end
registerCommand('toggledebugmode', 'Toggles debug mode. Debug mode should only be used for debugging.', func, nil, false)

-- Debug console dd_toggleeventdirector
local func = function (client, cursorScreenPosition, args)
	if CLIENT then printPrivate(client, 'Server-side only!') return end
	
	DD.eventDirector.enabled = not DD.eventDirector.enabled
	if DD.eventDirector.enabled then
		printPrivate(client, 'Event director enabled.')
	else
		printPrivate(client, 'Event director disabled.')
	end
	DD.saving.autoSave({'eventDirector.enabled'})
end
if CLIENT and Game.IsMultiplayer then
	func = function () return end
end
registerCommand('toggledirector', 'Toggles the event director. The event director is a system which automatically starts events.', func, nil, false)

-- Debug console dd_listevents
local func = function (client, cursorScreenPosition, args)
	if CLIENT then printPrivate(client, 'Server-side only!') return end
	
	printPrivate(client, DD.eventDirector.listEvents(true))
end
if CLIENT and Game.IsMultiplayer then
	func = function () return end
end
registerCommand('listevents', 'Lists all active events.', func, nil, false)

-- Debug console dd_startevent
local func = function (client, cursorScreenPosition, args)
	if CLIENT then printPrivate(client, 'Server-side only!') return end
	
	local eventName = table.remove(args, 1)
	local eventClass = DD[eventName]
	
	local convertFunctions = {}
	convertFunctions.string = function (str)
		return str
	end
	convertFunctions.stringList = function (str)
		return DD.stringSplit(str, ',')
	end
	convertFunctions.number = function (str)
		return tonumber(str)
	end
	convertFunctions.boolean = function (str)
		if str == 'true' then
			return true
		elseif str == 'false' then
			return false
		end
		return
	end
	convertFunctions.event = function (str)
		return DD[str]
	end
	convertFunctions.client = function (str)
		return DD.findClient('Name', str)
	end
	convertFunctions.clientList = function (str)
		local split = DD.stringSplit(str, ',')
		local list = {}
		for value in split do table.insert(list, convertFunctions.client(value)) end
		return list
	end
	
	local eventArgs = {}
	for n = 1, #args do
		local convertFunction = convertFunctions[eventClass.tbl.paramType[n]]
		convertFunction = convertFunction or convertFunctions.string
		table.insert(eventArgs, convertFunction(args[n]))
	end
	
	local event = eventClass.new(unpack(eventArgs))
	event.manuallyTriggered = true
	event.start()
	
	if event.isMainEvent then
		DD.eventDirector.mainEvent = event
	end
	
	if event.failed then printPrivate(client, 'Event failed. This usually happens because the conditions necessary for it to occur were not met.') end
end
local validArgs = function ()
	local eventNames = {}
	for event in DD.eventDirector.eventPool do
		for key, value in pairs(DD) do
			if value == event then
				table.insert(eventNames, key)
			end
		end
	end

	-- 1st argument will be an eventName
	local tbl = {eventNames}
	-- other arguments will be valid arguments to events
	local validEventArgs = {}
	table.insert(validEventArgs, 'true')
	table.insert(validEventArgs, 'false')
	for client in Client.ClientList do table.insert(validEventArgs, client.Name) end
	for eventName in eventNames do table.insert(validEventArgs, eventName) end
	for n = 1, 8 do
		table.insert(tbl, validEventArgs)
	end
	
	return tbl
end
if CLIENT and Game.IsMultiplayer then
	func = function () return end
end
registerCommand('startevent', 'dd_startevent [eventidentifier]: Manually creates and starts an event with the provided identifier.', func, validArgs, false)

-- Debug console dd_jobBan
local func = function (client, cursorScreenPosition, args)
	if CLIENT then printPrivate(client, 'Server-side only!') return end
	
	if args[1] == nil then
		printPrivate(client, DD.tablePrint(DD.jobBans, true, 1))
		return
	end
	
	local targetName = args[1]
	local job = args[2]
	local duration = args[3]
	local durationFormatted = ''
	local shadowban = args[4]
	local reason = args[5]
	if (duration == nil) or (duration == 'forever') then
		duration = true
		durationFormatted = DD.stringLocalize('jobbanForever')
	else
		local days = tonumber(string.match(duration, '(%d+)[%G]?d')) or 0
		local hours = tonumber(string.match(duration, '(%d+)[%G]?h')) or 0
		if days + hours <= 0 then printPrivate(client, 'Invalid duration!') return end
		
		duration = math.floor(os.time()) + (days * 24 + hours) * 60 * 60
		if days > 0 then durationFormatted = durationFormatted .. tostring(days) .. ' ' .. DD.stringLocalize('days') end
		if hours > 0 then durationFormatted = durationFormatted .. tostring(hours) .. ' ' .. DD.stringLocalize('hours') end
	end
	if reason == nil then reason = '' end
	if (shadowban == nil) or (shadowban == 'true') then
		shadowban = true
	elseif (shadowban == 'false') then
		shadowban = false
	else
		printPrivate(client, 'Shadowban value can only be "true" or "false".')
	end
	
	local target
	for client in Client.ClientList do
		if client.Name == targetName then
			target = client
			break
		end
		if tostring(client.SessionId) == targetName then
			target = client
			break
		end
	end
	
	-- target oopsie
	if target == nil then
		printPrivate(client, 'Could not find specified client.')
		
		local tbl = {}
		for client in Client.ClientList do
			tbl[client.SessionId] = client.Name
		end
		printPrivate(client, DD.tablePrint(tbl, true, 1))
		return
	end
	
	-- info
	if args[2] == nil then
		printPrivate(client, DD.tablePrint(DD.jobBans[target.AccountId.StringRepresentation], true, 1))
		return
	end
	
	local jobSet = {}
	for jobPrefab in JobPrefab.Prefabs do
		if (jobPrefab.MaxNumber > 0) and (not jobPrefab.HiddenJob) and (jobPrefab.identifier ~= 'randomjob') then
			jobSet[tostring(jobPrefab.Identifier)] = true
		end
	end
	jobSet['all'] = true
	jobSet['antagsafe'] = true
	jobSet['security'] = true
	jobSet['medical'] = true
	jobSet['staff'] = true
	-- job oopsie
	if not jobSet[job] then
		printPrivate(client, job .. ' is not a valid job.')
		return
	end
	
	-- actually applies the job ban
	if DD.jobBans[target.AccountId.StringRepresentation] == nil then
		DD.jobBans[target.AccountId.StringRepresentation] = {names = {}, reasons = {}}
	end
	if not DD.tableHas(DD.jobBans[target.AccountId.StringRepresentation].names, target.Name) then
		table.insert(DD.jobBans[target.AccountId.StringRepresentation].names, target.Name)
	end
	local pluralize = false -- pluralize is used for the message client receives when job banned
	if job == 'all' then
		local jobSet = {}
		for jobPrefab in JobPrefab.Prefabs do
			if (jobPrefab.MaxNumber > 0) and (not jobPrefab.HiddenJob) then
				DD.jobBans[target.AccountId.StringRepresentation][tostring(jobPrefab.Identifier)] = duration
				DD.jobBans[target.AccountId.StringRepresentation].reasons[tostring(jobPrefab.Identifier)] = reason
			end
		end
		pluralize = true
	elseif job == 'antagsafe' then
		local jobSet = {}
		for jobPrefab in JobPrefab.Prefabs do
			if (jobPrefab.MaxNumber > 0) and (not jobPrefab.HiddenJob) and DD.antagSafeJobs[tostring(jobPrefab.Identifier)] then
				DD.jobBans[target.AccountId.StringRepresentation][tostring(jobPrefab.Identifier)] = duration
				DD.jobBans[target.AccountId.StringRepresentation].reasons[tostring(jobPrefab.Identifier)] = reason
			end
		end
		pluralize = true
	elseif job == 'security' then
		local jobSet = {}
		for jobPrefab in JobPrefab.Prefabs do
			if (jobPrefab.MaxNumber > 0) and (not jobPrefab.HiddenJob) and DD.securityJobs[tostring(jobPrefab.Identifier)] then
				DD.jobBans[target.AccountId.StringRepresentation][tostring(jobPrefab.Identifier)] = duration
				DD.jobBans[target.AccountId.StringRepresentation].reasons[tostring(jobPrefab.Identifier)] = reason
			end
		end
		pluralize = true
	elseif job == 'medical' then
		local jobSet = {}
		for jobPrefab in JobPrefab.Prefabs do
			if (jobPrefab.MaxNumber > 0) and (not jobPrefab.HiddenJob) and DD.medicalJobs[tostring(jobPrefab.Identifier)] then
				DD.jobBans[target.AccountId.StringRepresentation][tostring(jobPrefab.Identifier)] = duration
				DD.jobBans[target.AccountId.StringRepresentation].reasons[tostring(jobPrefab.Identifier)] = reason
			end
		end
		pluralize = true
	elseif job == 'staff' then
		local jobSet = {}
		for jobPrefab in JobPrefab.Prefabs do
			if (jobPrefab.MaxNumber > 0) and (not jobPrefab.HiddenJob) and DD.staffJobs[tostring(jobPrefab.Identifier)] then
				DD.jobBans[target.AccountId.StringRepresentation][tostring(jobPrefab.Identifier)] = duration
				DD.jobBans[target.AccountId.StringRepresentation].reasons[tostring(jobPrefab.Identifier)] = reason
			end
		end
		pluralize = true
	else
		DD.jobBans[target.AccountId.StringRepresentation][job] = duration
		DD.jobBans[target.AccountId.StringRepresentation].reasons[job] = reason
	end
	
	-- give message
	if not shadowban then
		local localizeKey = pluralize and 'jobbanNoticePlural' or 'jobbanNoticeSingular'
		DD.messageClient(target, DD.stringLocalize(localizeKey, {jobName = job, duration = durationFormatted, reason = reason}), {preset = 'crit'})
	end
	
	-- debug
	local text = 'Banned ' .. DD.clientLogName(target) .. ' from ' .. string.rep('the', pluralize and 0 or 1) .. ' ' .. job .. ' job' .. string.rep('s', pluralize and 1 or 0) .. ' for ' .. durationFormatted .. ' because: ' .. reason .. '.'
	printPrivate(client, text)
	Game.Log(text, 10)
	
	-- network
	local message = Networking.Start("updateJobBans")
	message.WriteString(json.serialize(DD.jobBans))
	for client in Client.ClientList do
		if client.HasPermission(ClientPermissions.ConsoleCommands) then
			printPrivate(client, DD.tablePrint(DD.jobBans[target.AccountId.StringRepresentation], true, 1))
			Networking.Send(message, client.Connection)
		end
	end
	
	-- saving
	DD.saving.autoSave({'jobBans'})
end
local validArgs = function ()
	local tbl = {{}, {}, {'8h', '7d', 'forever'}, {'true', 'false'}, {'', 'no reason specified', 'you were being an idiot', 'an admin felt like it', 'you literally asked for it'}}
	
	if CLIENT and Game.IsMultiplayer and (not DD.receivedCaptainWhitelist) then
		local message = Networking.Start("requestUpdateJobBans")
		Networking.Send(message)
	end
	
	for client in Client.ClientList do
		table.insert(tbl[1], client.Name)
	end
	
	table.insert(tbl[2], 'all')
	table.insert(tbl[2], 'antagsafe')
	table.insert(tbl[2], 'security')
	table.insert(tbl[2], 'medical')
	table.insert(tbl[2], 'staff')
	for jobPrefab in JobPrefab.Prefabs do
		if (jobPrefab.MaxNumber > 0) and (not jobPrefab.HiddenJob) and (jobPrefab.identifier ~= 'randomjob') then
			table.insert(tbl[2], tostring(jobPrefab.Identifier))
		end
	end
	
	return tbl
end
if CLIENT and Game.IsMultiplayer then
	func = function () return end
end
registerCommand('jobban', 'dd_jobban [name/number] [job] [duration] [shadowban] [reason]: Job bans a client. Specify no arguments to get the full list of job bans.', func, validArgs, false)

-- Debug console dd_jobUnban
local func = function (client, cursorScreenPosition, args)
	if CLIENT then printPrivate(client, 'Server-side only!') return end
	
	if args[1] == nil then
		printPrivate(client, DD.tablePrint(DD.jobBans, true, 1))
		return
	end
	
	local accountId
	local targetIdentifier = args[1]
	local job = args[2]
	
	-- find accountId
	for otherAccountId, value in pairs(DD.jobBans) do
		if targetIdentifier == otherAccountId then
			accountId = targetIdentifier
			foundAccountId = true
			break
		end
	end
	if accountId == nil then
		for client in Client.ClientList do
			if (client.Name == targetIdentifier) and (DD.jobBans[client.AccountId.StringRepresentation] ~= nil) then
				accountId = client.AccountId.StringRepresentation
				break
			end
		end
	end
	if accountId == nil then
		printPrivate(client, 'Could not find specified client.')
		local tbl = {}
		for key, value in pairs(DD.jobBans) do
			tbl[key] = value.names
		end
		printPrivate(client, DD.tablePrint(tbl, true, 1))
		return
	end
	
	-- see what jobs client can be unbanned from
	local jobSet = {}
	for key, value in pairs(DD.jobBans[accountId]) do
		if DD.antagSafeJobs[key] then
			jobSet['antagsafe'] = true
		end
		if DD.securityJobs[key] then
			jobSet['security'] = true
		end
		if DD.medicalJobs[key] then
			jobSet['medical'] = true
		end
		if DD.staffJobs[key] then
			jobSet['staff'] = true
		end
		if type(value) == 'boolean' then
			jobSet[key] = true
		end
	end
	jobSet['all'] = true
	-- job oopsie
	if not jobSet[job] then
		if job ~= nil then
			printPrivate(client, 'Client is not banned from ' .. job .. ' job')
		end
		printPrivate(client, DD.tablePrint(DD.jobBans[accountId], true, 1))
		return
	end
	
	local name = DD.jobBans[accountId].names[1]
	if args[2] == 'all' then
		DD.jobBans[accountId] = nil
	elseif job == 'antagsafe' then
		for job, value in pairs(DD.antagSafeJobs) do
			DD.jobBans[accountId][job] = nil
			DD.jobBans[accountId].reasons[job] = nil
		end
	elseif job == 'security' then
		for job, value in pairs(DD.securityJobs) do
			DD.jobBans[accountId][job] = nil
			DD.jobBans[accountId].reasons[job] = nil
		end
	elseif job == 'medical' then
		for job, value in pairs(DD.medicalJobs) do
			DD.jobBans[accountId][job] = nil
			DD.jobBans[accountId].reasons[job] = nil
		end
	elseif job == 'staff' then
		for job, value in pairs(DD.staffJobs) do
			DD.jobBans[accountId][job] = nil
			DD.jobBans[accountId].reasons[job] = nil
		end
	else
		DD.jobBans[accountId][job] = nil
		DD.jobBans[accountId].reasons[job] = nil
	end
	
	-- debug
	if args[2] == 'all' then
		local text = 'Revoked all job bans and job ban data from ' .. name .. '.'
		printPrivate(client, text)
		Game.Log(text, 10)
	else
		local text = 'Revoked ' .. args[2] ..' job ban from ' .. name .. '.'
		printPrivate(client, text)
		Game.Log(text, 10)
		printPrivate(client, DD.tablePrint(DD.jobBans[accountId], true, 1))
	end
	
	-- network
	local message = Networking.Start("updateJobBans")
	message.WriteString(json.serialize(DD.jobBans))
	for client in Client.ClientList do
		if client.HasPermission(ClientPermissions.ConsoleCommands) then
			Networking.Send(message, client.Connection)
		end
	end
	
	-- saving
	DD.saving.autoSave({'jobBans'})
end
local validArgs = function ()
	local tbl = {{}, {}}
	
	if CLIENT and Game.IsMultiplayer and (not DD.receivedCaptainWhitelist) then
		local message = Networking.Start("requestUpdateJobBans")
		Networking.Send(message)
	end
	
	for client in Client.ClientList do
		table.insert(tbl[1], client.Name)
	end
	for accountId, value in pairs(DD.jobBans) do
		table.insert(tbl[1], accountId)
	end
	
	table.insert(tbl[2], 'all')
	table.insert(tbl[2], 'antagsafe')
	table.insert(tbl[2], 'security')
	table.insert(tbl[2], 'medical')
	table.insert(tbl[2], 'staff')
	for jobPrefab in JobPrefab.Prefabs do
		if (jobPrefab.MaxNumber > 0) and (not jobPrefab.HiddenJob) then
			table.insert(tbl[2], tostring(jobPrefab.Identifier))
		end
	end
	
	return tbl
end
if CLIENT and Game.IsMultiplayer then
	func = function () return end
end
registerCommand('jobunban', 'dd_jobunban [accountId/name] [job]: Unbans a client of a job. Do not specify a job to clear all the job ban data of a client. Specify no arguments to get the full list of job bans.', func, validArgs, false)

-- Debug console dd_judgement
local func = function (client, cursorScreenPosition, args)
	local client = DD.findClient('Name', args[1])
	if client == nil then
		printPrivate(client, 'Could not find specified client.')
		return
	end
	if not DD.isClientCharacterAlive(client) then
		printPrivate(client, 'Specified client is not alive.')
		return
	end
	
	DD.giveAfflictionCharacter(client.Character, 'judgement', 1)
end
if CLIENT and Game.IsMultiplayer then
	func = function () return end
end
local validArgs = function ()
	local tbl = {{}}
	for client in Client.ClientList do
		if DD.isClientCharacterAlive(client) then
			table.insert(tbl[1], client.Name)
		end
	end
	return tbl
end
registerCommand('judgement', 'dd_judgement [name]: Cast judgement upon a player and smite their character.', func, validArgs, false)

-- Debug console dd_bloodwhisper
local func = function (client, cursorScreenPosition, args)
	local text = ''
	for arg in args do
		text = text .. arg .. ' '
	end
	text = string.sub(text, 1, #text - 1)
	
	local success = false
	for event in DD.eventDirector.getEventInstances('bloodCult') do
		event.bloodWhisper(text)
		success = true
	end
	if success then
		printPrivate(client, 'Tchernobog hath spoken.')
	else
		printPrivate(client, 'There is no blood cult.')
	end
end
if CLIENT and Game.IsMultiplayer then
	func = function () return end
end
registerCommand('bloodwhisper', 'dd_bloodwhisper [message]: Whisper a message to all cultists as Tchernobog.', func, nil, false)

-- Debug console dd_whisper
local func = function (client, cursorScreenPosition, args)
	local client = DD.findClient('Name', table.remove(args, 1))
	if client == nil then
		printPrivate(client, 'Could not find specified client.')
		return
	end
	
	local text = ''
	for arg in args do
		text = text .. arg .. ' '
	end
	text = string.sub(text, 1, #text - 1)
	
	printPrivate(client, DD.stringReplace('Whispered to {name}.', {name = client.Name}))
	DD.messageClient(client, text, {preset = 'private', sender = 'ADMIN'})
end
if CLIENT and Game.IsMultiplayer then
	func = function () return end
end
local validArgs = function ()
	local tbl = {{}}
	for client in Client.ClientList do
		table.insert(tbl[1], client.Name)
	end
	return tbl
end
registerCommand('whisper', 'dd_whisper [name] [message]: Whisper a message to a client.', func, validArgs, false)