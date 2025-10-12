-- ===========================================================
-- RoundModule.lua
-- Script principal para gerenciar lógica de rodadas e timer
-- ===========================================================

local module = {}

-- Servidores
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

-- Módulos
local ChaseMusicModule = require(script.Parent.ChaseMusic)
local AuraHighlightModule = require(script.Parent.AuraHighlight)

-- Sons
local StarterGui = game:GetService("StarterGui")
local MainGui = StarterGui:WaitForChild("MainGUI")
local clockChime = MainGui:WaitForChild("ClockChime")
local clockChimeSound = clockChime:Clone()
clockChimeSound.Name = "ClockChimeSound"
clockChimeSound.Parent = game.Workspace

-- ========================================================================
-- LÓGICA PRINCIPAL DA RODADA
-- ========================================================================

local ShowPlayersHUDEvent = ReplicatedStorage.Events.Client:FindFirstChild("ShowPlayersHUD")

local SetPlayerInRoundEvent = ReplicatedStorage.Events.Server:FindFirstChild("SetPlayerInRound")

function module.StartRound(length, slasher, hero, chapterMap, roundParticipants)
	local outcome
	local pendingOutcome = nil -- Armazena o outcome antes de confirmá-lo oficialmente
	game.ServerStorage.GameValues.GameInProgress.Value = true

	-- Desabilitar ataque inicial do Slasher
	ServerStorage.GameValues.SlasherCanAttack.Value = false
	ReplicatedStorage.Events.Server.Game.SlasherCanAttack.Value = false

	-- Aplicar highlights após delay
	spawn(function()
		wait(2)
		AuraHighlightModule.ApplyHighlightsToRound(roundParticipants)
	end)

	-- Contar contestants
	local contestants = {}
	for _, player in pairs(roundParticipants) do
		if player:FindFirstChild("Contestant") or player:FindFirstChild("Hero") then
			table.insert(contestants, player)
		end
	end

	local survivorAlertsDone = 0

	-- Imobilizar Slasher inicialmente
	if slasher and slasher.Character and slasher.Character:FindFirstChild("Humanoid") then
		slasher.Character.Humanoid.WalkSpeed = 0
		slasher.Character.Humanoid.JumpPower = 0
		ServerStorage.GameValues.SlasherCanAttack.Value = false
		print("Slasher", slasher.Name, "imobilizado no início de StartRound (WalkSpeed = 0, JumpPower = 0).")
		ReplicatedStorage.Events.Server.StartCountdown:FireClient(slasher, 15)
	end

	-- Configurar eventos de morte
	local deathConnections = {}
	local function onPlayerDied(player)
		if player:FindFirstChild("Hero") or player:FindFirstChild("Contestant") then
			-- Remover tags
			if player:FindFirstChild("Hero") then
				player.Hero:Destroy()
			elseif player:FindFirstChild("Contestant") then
				player.Contestant:Destroy()
			end

			if SetPlayerInRoundEvent then
				SetPlayerInRoundEvent:FireClient(player, false)
				print("🪦 Jogador", player.Name, "morreu - UI do lobby restaurada")
			end

			-- Desativar UIs de sobrevivente
			ReplicatedStorage.Events.Server.ToggleSurvivorUI:FireClient(player, false)
			ReplicatedStorage.Events.Server.ToggleCrouch:FireClient(player, false)

			local HidePlayersHUDEvent = ReplicatedStorage.Events.Client:FindFirstChild("HidePlayersHUD")
			if HidePlayersHUDEvent then
				HidePlayersHUDEvent:FireClient(player)
			end

			-- Verificar se todos morreram
			local remainingContestants = {}
			for _, p in pairs(roundParticipants) do
				if p:FindFirstChild("Contestant") or p:FindFirstChild("Hero") then
					table.insert(remainingContestants, p)
				end
			end

			if #remainingContestants == 0 and not pendingOutcome then
				pendingOutcome = "slasher-killed-everyone"
				print("⚠️ Todos os sobreviventes morreram - aguardando próxima hora para finalizar")
			end
		elseif player:FindFirstChild("Slasher") then
			ChaseMusicModule.OnSlasherLeft(player)
		end
	end

	-- Conectar eventos de morte e respawn
	for _, player in pairs(roundParticipants) do
		if player.Character and player.Character:FindFirstChild("Humanoid") then
			local humanoid = player.Character.Humanoid
			deathConnections[player] = humanoid.Died:Connect(function()
				onPlayerDied(player)
			end)
		end

		player.CharacterAdded:Connect(function(character)
			local humanoid = character:WaitForChild("Humanoid")
			if deathConnections[player] then
				deathConnections[player]:Disconnect()
			end
			deathConnections[player] = humanoid.Died:Connect(function()
				onPlayerDied(player)
			end)

			if player:FindFirstChild("Slasher") then
				humanoid.WalkSpeed = 0
				humanoid.JumpPower = 0
				print("Slasher", player.Name, "imobilizado após CharacterAdded (WalkSpeed = 0, JumpPower = 0).")

				spawn(function()
					wait(1)
					ChaseMusicModule.StartChaseMusic(player)
				end)
			end
		end)
	end

	local playerRemoving = game.Players.PlayerRemoving:Connect(function(player)
		if player:FindFirstChild("Slasher") then
			ChaseMusicModule.OnSlasherLeft(player)
		end
	end)

	-- Ativar ToggleSurvivorUI imediatamente para todos os sobreviventes
	for _, player in pairs(roundParticipants) do
		if player:FindFirstChild("Contestant") or player:FindFirstChild("Hero") then
			ReplicatedStorage.Events.Server.ToggleSurvivorUI:FireClient(player, true)
			print("ToggleSurvivorUI ativado imediatamente para", player.Name)

			if ShowPlayersHUDEvent then
				ShowPlayersHUDEvent:FireClient(player, roundParticipants)
			end

			if player.Character and player.Character:FindFirstChild("Humanoid") then
				player.Character.Humanoid.WalkSpeed = 16
				print("Sobrevivente", player.Name, "liberado para mover (WalkSpeed = 16).")
			end
		end
	end

	-- Aguardar alerts dos survivors
	local survivorConnection = ReplicatedStorage.Events.Server.EndSurvivorStartAlert.OnServerEvent:Connect(function(player)
		if player:FindFirstChild("Contestant") or player:FindFirstChild("Hero") then
			survivorAlertsDone = survivorAlertsDone + 1
			print("Survivor/Hero alert concluído para", player.Name, "(" .. survivorAlertsDone .. "/" .. #contestants .. ")")
		end
	end)

	-- Aguardar todos os survivors terminarem seus alertas
	while survivorAlertsDone < #contestants do
		wait(1)
		length = length - 1
		if length <= 0 then
			outcome = "time-up"
			break
		end
		if outcome then
			break
		end
	end

	-- Iniciar timer principal do jogo
	if not outcome then
		outcome = module.RunGameTimer(length, roundParticipants, pendingOutcome)
	end

	-- Desconectar eventos
	for _, conn in pairs(deathConnections) do
		conn:Disconnect()
	end
	survivorConnection:Disconnect()
	playerRemoving:Disconnect()

	-- ATUALIZAR RELÓGIO E MENSAGEM BASEADO NO OUTCOME
	if outcome == "slasher-killed-everyone" then
		ReplicatedStorage.UpdateTimer:FireAllClients("6:00 AM", "SLASHER VICTORY")
		print("Rodada finalizada - SLASHER VICTORY")
	elseif outcome == "escaped" then
		ReplicatedStorage.UpdateTimer:FireAllClients("6:00 AM", "SURVIVORS ESCAPED")
		print("Rodada finalizada - SURVIVORS ESCAPED")
	elseif outcome == "time-up" then
		ReplicatedStorage.UpdateTimer:FireAllClients("6:00 AM", "DAWN")
		print("Rodada finalizada - DAWN")
	elseif outcome == "slasher-left" then
		ReplicatedStorage.UpdateTimer:FireAllClients("6:00 AM", "SURVIVORS WIN")
		print("Rodada finalizada - Slasher saiu")
	end

	-- Definir status final
	local status = ReplicatedStorage.Events.Server:WaitForChild("Status")
	if outcome == "slasher-killed-everyone" then
		status.Value = "Slasher has killed everyone!"
	elseif outcome == "time-up" then
		status.Value = "Time Out! Dawn has arrived!"
	elseif outcome == "slasher-left" then
		status.Value = "Slasher has died/left. Survivors win!"
	elseif outcome == "escaped" then
		status.Value = "The survivors escaped! Slasher loses."
	end

	-- Sistema de recompensas
	local winners = module.RewardWinners(outcome, slasher, roundParticipants)

	wait(5)
	return outcome, winners
end

-- ========================================================================
-- SISTEMA DE TIMER DO JOGO
-- ========================================================================

function module.RunGameTimer(totalRoundSeconds, roundParticipants, pendingOutcomeRef)
	local totalGameMinutes = 330
	local secondsPerMinute = totalRoundSeconds / totalGameMinutes
	local currentMinuteTotal = 0


	local function toHM(minutesElapsed)
		local totalMinutes = 30 + minutesElapsed
		local hours = math.floor(totalMinutes / 60)
		local mins = totalMinutes % 60
		local displayHour = hours > 12 and hours - 12 or (hours == 0 and 12 or hours)
		return string.format("%d:%02d %s", displayHour, mins, "AM")
	end

	local function hoursBeforeDawn(minutesElapsed)
		if minutesElapsed < 30 then
			return nil
		end
		return math.ceil((totalGameMinutes - minutesElapsed) / 60)
	end

	local function hasHourChanged(previousMinutes, currentMinutes)
		local previousHour = math.floor((30 + previousMinutes) / 60)
		local currentHour = math.floor((30 + currentMinutes) / 60)
		return currentHour > previousHour
	end

	-- Inicializar com valor que garanta que a primeira hora será mostrada
	local previousMinuteTotal = 0
	local lastShownHour = nil

	local initialMinutes = 0
	local initialHoursLeft = hoursBeforeDawn(initialMinutes)

	if initialHoursLeft then
		local initialHoursText = initialHoursLeft == 1 and initialHoursLeft .. " HOUR BEFORE DAWN" or initialHoursLeft .. " HOURS BEFORE DAWN"

		for _, player in pairs(roundParticipants) do
			if player.Parent and (player:FindFirstChild("Contestant") or player:FindFirstChild("Hero")) then
				ReplicatedStorage.Events.Client.ShowHoursBeforeDawn:FireClient(player, initialHoursText)
			end
		end

		lastShownHour = initialHoursLeft
		print("Primeira hora mostrada:", initialHoursText)
	else
		print("Jogo iniciado antes de 1:00 AM - não mostrando horas iniciais")
	end

	while currentMinuteTotal < totalGameMinutes do
		local currentTime = (currentMinuteTotal + 1 >= totalGameMinutes) and "6:00 AM" or toHM(currentMinuteTotal)
		local hoursLeft = hoursBeforeDawn(currentMinuteTotal)
		local totalHoursLeft = math.ceil((totalGameMinutes - currentMinuteTotal) / 60)
		local msgText = totalHoursLeft == 1 and totalHoursLeft .. " HOUR BEFORE DAWN" or totalHoursLeft .. " HOURS BEFORE DAWN"

		if hoursLeft then
			msgText = hoursLeft == 1 and hoursLeft .. " HOUR BEFORE DAWN" or hoursLeft .. " HOURS BEFORE DAWN"
		end

		if hoursLeft and hasHourChanged(previousMinuteTotal, currentMinuteTotal) and lastShownHour ~= hoursLeft then
			local hoursText = hoursLeft == 1 and hoursLeft .. " HOUR BEFORE DAWN" or hoursLeft .. " HOURS BEFORE DAWN"

			for _, player in pairs(roundParticipants) do
				if player.Parent and (player:FindFirstChild("Contestant") or player:FindFirstChild("Hero")) then
					ReplicatedStorage.Events.Client.ShowHoursBeforeDawn:FireClient(player, hoursText)
				end
			end

			lastShownHour = hoursLeft
			print("Nova hora mostrada:", currentTime, "(" .. hoursText .. ")")
		end

		ReplicatedStorage.UpdateTimer:FireAllClients(currentTime, msgText)

		-- Verificar condições de vitória
		local outcome = module.CheckWinConditions(roundParticipants, currentMinuteTotal, totalGameMinutes, pendingOutcomeRef)
		if outcome then
			return outcome
		end

		previousMinuteTotal = currentMinuteTotal
		currentMinuteTotal = currentMinuteTotal + 1
		wait(secondsPerMinute)
	end

	return "time-up"
end

-- ========================================================================
-- VERIFICAÇÃO DE CONDIÇÕES DE VITÓRIA
-- ========================================================================

function module.CheckWinConditions(roundParticipants, currentMinuteTotal, totalGameMinutes, pendingOutcomeRef)
	local isSlasherHere = false
	local Escapees = 0
	local contestants = {}

	-- 🔥 NOVO: Verificar jogadores que ainda estão no servidor
	local playersStillInGame = {}
	for _, player in pairs(roundParticipants) do
		if player.Parent then -- Jogador ainda está no servidor
			table.insert(playersStillInGame, player)
		end
	end

	-- Verificar papéis dos jogadores que ainda estão no jogo
	for _, player in pairs(playersStillInGame) do
		if player:FindFirstChild("Contestant") or player:FindFirstChild("Hero") then
			table.insert(contestants, player)
		elseif player:FindFirstChild("Slasher") then
			isSlasherHere = true
		end

		if player:FindFirstChild("Escaped") then
			Escapees = Escapees + 1
		end
	end

	-- Função auxiliar para verificar se estamos em um minuto cheio (ex: 3:00, 4:00, 5:00)
	local function isFullMinute(minutesElapsed)
		local totalMinutes = 30 + minutesElapsed
		return totalMinutes % 60 == 0
	end

	-- Verificar se Slasher saiu do jogo PRIMEIRO (prioridade máxima)
	if not isSlasherHere then
		print("⚠️ Slasher saiu do servidor - vitória imediata dos sobreviventes")
		return "slasher-left"
	end

	-- Verificar se TODOS os sobreviventes saíram do servidor
	if #contestants == 0 and Escapees == 0 then
		if not pendingOutcomeRef then
			pendingOutcomeRef = "slasher-killed-everyone"
			print("⚠️ Todos os sobreviventes saíram/morreram - aguardando próximo minuto cheio para finalizar")
		end

		-- Confirmar outcome no próximo minuto cheio (ex: 4:24 → espera até 5:00)
		if isFullMinute(currentMinuteTotal) or currentMinuteTotal + 1 >= totalGameMinutes then
			print("✅ Minuto cheio alcançado - finalizando com SLASHER VICTORY")
			return "slasher-killed-everyone"
		end
	end

	-- Verificar se todos escaparam (confirma no próximo minuto cheio)
	if Escapees > 0 and #contestants == 0 then
		if not pendingOutcomeRef then
			pendingOutcomeRef = "escaped"
			print("⚠️ Todos os sobreviventes escaparam - aguardando próximo minuto cheio para finalizar")
		end

		-- Confirmar outcome no próximo minuto cheio (ex: 2:45 → espera até 3:00)
		if isFullMinute(currentMinuteTotal) or currentMinuteTotal + 1 >= totalGameMinutes then
			print("✅ Minuto cheio alcançado - finalizando com SURVIVORS ESCAPED")
			return "escaped"
		end
	end

	-- Verificar se o tempo acabou
	if currentMinuteTotal + 1 >= totalGameMinutes then
		return "time-up"
	end

	return nil
end

-- ========================================================================
-- SISTEMA DE RECOMPENSAS
-- ========================================================================

function module.RewardWinners(outcome, slasher, roundParticipants)
	local TOKEN_REWARD = 5
	local winners = {}

	if outcome == "slasher-killed-everyone" then
		if slasher and slasher.Parent then
			table.insert(winners, slasher)
			if slasher:FindFirstChild("Tokens") then
				slasher.Tokens.Value = slasher.Tokens.Value + TOKEN_REWARD
			end
		end
	elseif outcome == "escaped" then
		for _, player in pairs(roundParticipants) do
			if player.Parent and player:FindFirstChild("Escaped") then
				table.insert(winners, player)
				if player:FindFirstChild("Tokens") then
					player.Tokens.Value = player.Tokens.Value + TOKEN_REWARD
				end
			end
		end
	else
		for _, player in pairs(roundParticipants) do
			if player.Parent and (player:FindFirstChild("Contestant") or player:FindFirstChild("Hero")) then
				table.insert(winners, player)
				if player:FindFirstChild("Tokens") then
					player.Tokens.Value = player.Tokens.Value + TOKEN_REWARD
				end
			end
		end
	end

	if #winners > 0 then
		for _, winner in pairs(winners) do
			ReplicatedStorage.Events.Server.NotifyTokens:FireClient(winner, "YOU WON THE ROUND! +" .. TOKEN_REWARD .. " tokens")
		end
	else
		warn("No winners to award tokens to!")
	end

	return winners
end

-- ========================================================================
-- LIMPEZA FINAL
-- ========================================================================

function module.RemoveTags()
	game.ServerStorage.GameValues.GameInProgress.Value = false

	ReplicatedStorage.Events.Server.ToggleCrouch:FireAllClients(false)
	ReplicatedStorage.Events.Server.ToggleSurvivorUI:FireAllClients(false)

	local HidePlayersHUDEvent = ReplicatedStorage.Events.Client:FindFirstChild("HidePlayersHUD")
	if HidePlayersHUDEvent then
		HidePlayersHUDEvent:FireAllClients()
	end

	ChaseMusicModule.StopAllChaseMusic()
	AuraHighlightModule.RemoveAllHighlights()

	for _, player in pairs(game.Players:GetChildren()) do
		ReplicatedStorage.Events.Server.ToggleSlasherUI:FireClient(player, false)

		-- Notificar cliente que a rodada terminou ANTES de resetar
		local SetPlayerInRoundEvent = ReplicatedStorage.Events.Server:FindFirstChild("SetPlayerInRound")
		if SetPlayerInRoundEvent then
			SetPlayerInRoundEvent:FireClient(player, false)
			print("🎮 Notificando", player.Name, "que a rodada terminou")
		end

		-- Remover tags
		if player:FindFirstChild("Slasher") then
			player.Slasher:Destroy()
		end
		if player:FindFirstChild("Contestant") then
			player.Contestant:Destroy()
		end
		if player:FindFirstChild("Hero") then
			player.Hero:Destroy()
		end
		if player:FindFirstChild("Escaped") then
			player.Escaped:Destroy()
		end
		if player:FindFirstChild("EquippedGear") then
			player.EquippedGear:Destroy()
		end

		-- Resetar personagem
		if player.Character then
			player.Character:Destroy()
		end

		if clockChimeSound then
			clockChimeSound:Stop()
		end

		player:LoadCharacter()
	end
end

return module