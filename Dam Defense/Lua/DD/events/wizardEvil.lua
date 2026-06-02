-- APOCALYPSE NOW
DD.eventWizardEvil = DD.class(DD.eventSecretAntag, function (self, wizard)
	self.wizard = wizard
end, {
	paramType = {'client'},
	clientKeys = {'wizard'},
	public = true,
	
	name = 'wizardevil',
	isMainEvent = true,
	cooldown = 60 * 3,
	weight = 1,
	goodness = -10,
	minimunDeadPercentage = 0.01,
	minimunTimeElapsed = 20 * 60,
	
	timeToExplode = 5 * 60, -- in seconds
	informKillerTargetLocationInitialCooldown = 30, -- in seconds
	
	onStart = function (self)
		self.timePressureStrength = 0
		
		-- pick client to be wizard
		if self.wizard == nil then
			for client in DD.arrShuffle(Client.ClientList) do
				if DD.isClientRespawnable(client) and client.InGame then
					self.wizard = client
					break
				end
			end
		end
		
		-- event requires 5 or more players
		if (self.wizard == nil) or ((not self.manuallyTriggered) and (DD.tableSize(Client.ClientList) <= 4)) then
			self.fail('conditions to start could not be met')
			return
		else
			-- Spawn wizard
			local job = 'wizardevil'
			local waypoint = DD.findRandomWaypointByJob(job)
			if waypoint == nil then waypoint = DD.findRandomWaypointByJob('clown') end
			local pos = waypoint.WorldPosition
			local subclass = 0
			local character = DD.spawnHuman(self.wizard, job, pos, DD.stringLocalize('wizardevilName'), subclass)
			character.SetOriginalTeamAndChangeTeam(CharacterTeamType.Team2, true)
			character.UpdateTeam()
			-- Evil and foreboding
			for client in Client.ClientList do
				if client ~= self.wizard then
					DD.messageClient(client, DD.stringLocalize('wizardevilStart'), {preset = 'crit'})
				end
			end
			for character in Character.CharacterList do
				DD.giveAfflictionCharacter(character, 'doomfx', 999)
			end
		end
	end,
	
	onThink = function (self)
		if (DD.thinkCounter % 30 ~= 0) or (not Game.RoundStarted) then return end
		local timesPerSecond = 2
		
		if self.wizard == nil then
			self.fail('"self.wizard" is nil at "onThink"')
			return
		end
		
		-- inform killer about nearest target location every minute
		self.informKillerTargetLocationCountdown({self.wizard}, Client.ClientList, timesPerSecond)
		
		if DD.isClientCharacterAlive(self.wizard) then
			if DD.isCharacterArrested(self.wizard.Character) then
				self.finish()
			else
				-- time pressure which cannot be decreased
				self.timePressureStrength = self.timePressureStrength + 60/self.timeToExplode/timesPerSecond
				if self.timePressureStrength > 1 then
					local affliction = self.wizard.Character.CharacterHealth.GetAffliction('timepressure', true)
					if affliction == nil then
						DD.giveAfflictionCharacter(self.wizard.Character, 'timepressure', 1)
					else
						affliction.SetStrength(self.timePressureStrength)
					end
				end
			end
		else
			self.finish()
		end
	end,
	
	onCharacterDeath = function (self, character)
		if self.wizard == nil then
			self.fail('"self.wizard" is nil at "onCharacterDeath"')
			return
		end
		
		if (self.wizard.Character == nil) or (self.wizard.Character == character) then
			self.finish()
		end
	end,

	onChatMessage = function (self, message, sender)
		if string.sub(message, 1, 1) == '/' then return end
		if DD.isClientCharacterAlive(sender) then return end
		DD.messageClient(self.wizard, message, {type = 'Dead', sender = sender.Name})
	end,
	
	onFinish = function (self)
		DD.messageAllClients(DD.stringLocalize('wizardevilEnd'), {preset = 'goodinfo'})
	end,
	
	onFinishAlways = function (self)
		if (self.wizard ~= nil) and DD.isClientCharacterAlive(self.wizard) then
			DD.giveAfflictionCharacter(self.wizard.Character, 'judgement', 1)
		end
	end
})