-- ========================================================================
-- Game Logic.lua
-- Script principal para gerenciar o ciclo de jogo
-- ========================================================================

-- Módulos
local Round = require(script.RoundModule)
local PlayerManagement = require(script.PlayerManagementModule)  
local MapVoting = require(script.MapVotingModule)
local ObjectivesModule = require(script.ObjectivesModule)

-- Serviços
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")
local StarterGui = game:GetService("StarterGui")
local Players = game:GetService("Players")

-- Configuração do jogo
local GameLogic = {}
GameLogic.MinPlayersRequired = 2
GameLogic.IntermissionDuration = 80
GameLogic.CountdownStart = 15
GameLogic.RoundDuration = 600
GameLogic.CutsceneDuration = 7

-- Referências de objetos
local GameStats = ReplicatedStorage.GameStats
local MainGui = StarterGui:WaitForChild("MainGUI")

-- Eventos do servidor
local Events = {
	UpdateTimer = ReplicatedStorage.UpdateTimer,
	ResetPlayerState = ReplicatedStorage.Events.Server.ResetPlayerState,
	ApplyMapSettings = ReplicatedStorage.Events.Server.ApplyMapSettings,
	RestoreDefaultSettings = ReplicatedStorage.Events.Server.RestoreDefaultSettings,
	ToggleButtons = ReplicatedStorage.Events.Server.ToggleButtons,
	ShowPlayersHUD = ReplicatedStorage.Events.Client.ShowPlayersHUD,
	HidePlayersHUD = ReplicatedStorage.Events.Client.HidePlayersHUD,
	-- Eventos de cutscene
	FadeScreen = ReplicatedStorage.Events.Server.Cutscene.FadeScreen,
	SetCameraCFrame = ReplicatedStorage.Events.Server.Cutscene.SetCameraCFrame,
	ShowVictoryMessage = ReplicatedStorage.Events.Server.Cutscene.ShowVictoryMessage,
	RestoreCamera = ReplicatedStorage.Events.Server.Cutscene.RestoreCamera,
	PlayVictoryAnimation = ReplicatedStorage.Events.Server.Cutscene.PlayVictoryAnimation,
	PlayCutscene = ReplicatedStorage.Events.Server.Cutscene.PlayCutscene,
	ShowMapName = ReplicatedStorage.Events.Server.Cutscene.ShowMapName,
	RestoreCameraAfterCutscene = ReplicatedStorage.Events.Server.Cutscene.RestoreCameraAfterCutscene,
	-- Outros eventos
	ShowRoleAlert = ReplicatedStorage.Events.Server.ShowRoleAlert,
	StartCountdown = ReplicatedStorage.Events.Server.StartCountdown,
	ShowSurvivorStartAlert = ReplicatedStorage.Events.Server.ShowSurvivorStartAlert,
	ToggleSlasherUI = ReplicatedStorage.Events.Server.ToggleSlasherUI,
	ToggleCrouch = ReplicatedStorage.Events.Server.ToggleCrouch,
	ToggleSurvivorUI = ReplicatedStorage.Events.Server.ToggleSurvivorUI,
	HideHUDElements = ReplicatedStorage.Events.Server.HideHUDElements,
}

Events.RemovePlayerFromRound = ReplicatedStorage.Events.Server:FindFirstChild("RemovePlayerFromRound")
	or Instance.new("RemoteEvent", ReplicatedStorage.Events.Server)
Events.RemovePlayerFromRound.Name = "RemovePlayerFromRound"

Events.SetPlayerInRound = ReplicatedStorage.Events.Server:FindFirstChild("SetPlayerInRound")
	or Instance.new("RemoteEvent", ReplicatedStorage.Events.Server)
Events.SetPlayerInRound.Name = "SetPlayerInRound"

-- Sistema de áudio
local AudioSystem = {}
AudioSystem.Sounds = {}

function AudioSystem:Initialize()
	local soundNames = {"ClockTick", "ClockTick2", "ClockChime", "RoundBegin"}

	for _, soundName in pairs(soundNames) do
		local originalSound = MainGui:WaitForChild(soundName)
		local clonedSound = originalSound:Clone()
		clonedSound.Name = soundName .. "Sound"
		clonedSound.Parent = Workspace
		self.Sounds[soundName] = clonedSound
	end

	self.isClockTicking = true
end

function AudioSystem:PlayClockTick()
	self.isClockTicking = not self.isClockTicking
	if self.isClockTicking then
		self.Sounds.ClockTick2:Play()
	else
		self.Sounds.ClockTick:Play()
	end
end

function AudioSystem:StopAllSounds()
	for _, sound in pairs(self.Sounds) do
		sound:Stop()
	end
end

function AudioSystem:CleanupSounds()
	for _, sound in pairs(self.Sounds) do
		sound:Destroy()
	end
	self.Sounds = {}
end

function AudioSystem:RecreateSound(soundName)
	local originalSound = MainGui:WaitForChild(soundName)
	local clonedSound = originalSound:Clone()
	clonedSound.Name = soundName .. "Sound"
	clonedSound.Parent = Workspace
	self.Sounds[soundName] = clonedSound
end

-- Gerenciamento de estado do jogo
function GameLogic:InitializeGameStats()
	GameStats:SetAttribute("GameTimer", 0)
	GameStats:SetAttribute("Intermission", 0)
	GameStats:SetAttribute("StartHour", 12)
	GameStats:SetAttribute("TimerSuffix", "AM")
	GameStats:SetAttribute("GoingTowards", "DAWN")
	GameStats:SetAttribute("GameInProgress", false)
end

-- Função para remover jogador da rodada (chamada quando escapa)
function GameLogic:RemovePlayerFromRound(player)
	if not player or not player.Parent then 
		warn("⚠️ Jogador inválido para remoção")
		return 
	end

	print("🚪 Removendo " .. player.Name .. " da rodada...")

	-- Remover highlights
	local AuraHighlightModule = require(script.AuraHighlight)
	if player.Character then
		local highlight = player.Character:FindFirstChildOfClass("Highlight")
		if highlight then
			highlight:Destroy()
		end
	end

	-- Desativar música de perseguição
	local ChaseMusicModule = require(script.ChaseMusic)
	if ChaseMusicModule.OnPlayerLeft then
		ChaseMusicModule.OnPlayerLeft(player)
	end

	-- Remover todas as tags
	if player:FindFirstChild("Hero") then player.Hero:Destroy() end
	if player:FindFirstChild("Contestant") then player.Contestant:Destroy() end
	if player:FindFirstChild("EquippedGear") then player.EquippedGear:Destroy() end

	-- Ocultar UIs
	Events.ToggleSurvivorUI:FireClient(player, false)
	Events.ToggleCrouch:FireClient(player, false)
	Events.HidePlayersHUD:FireClient(player)

	Events.SetPlayerInRound:FireClient(player, false)

	print("✅ " .. player.Name .. " removido da rodada - UI do lobby restaurada")
end

-- Obter jogadores disponíveis (não no menu)
function GameLogic:GetAvailablePlayers()
	local availablePlayers = {}
	for _, player in pairs(Players:GetPlayers()) do
		if not player:FindFirstChild("InMenu") then
			table.insert(availablePlayers, player)
		end
	end
	return availablePlayers
end

-- Aguardar jogadores suficientes
function GameLogic:WaitForPlayers()
	repeat
		local availablePlayers = self:GetAvailablePlayers()
		Events.UpdateTimer:FireAllClients("11 PM", "1 PLAYER NEEDED")
		wait(2)
	until #availablePlayers >= self.MinPlayersRequired
end

-- Sistema de intermissão
function GameLogic:RunIntermission()

	for _, player in pairs(Players:GetPlayers()) do
		if not player:FindFirstChild("InMenu") then
			Events.SetPlayerInRound:FireClient(player, false)
		end
	end

	local chosenChapter = nil
	local voteStarted = false
	local voteEnded = false

	for i = self.IntermissionDuration, 0, -1 do
		GameStats:SetAttribute("Intermission", i)

		-- Lógica de votação e timer
		if i > 20 then
			if i > 50 then
				Events.UpdateTimer:FireAllClients("11 PM", "INTERMISSION " .. i)
			elseif i > 35 then
				if not voteStarted then
					Events.UpdateTimer:FireAllClients("11 PM", "VOTING FOR MAP...")
					voteStarted = true
					coroutine.wrap(function()
						chosenChapter = MapVoting.SelectChapter()
						voteEnded = true
						print("Selected chapter:", chosenChapter and chosenChapter.Name or "None")
					end)()
				elseif voteEnded then
					Events.UpdateTimer:FireAllClients("11 PM", "INTERMISSION " .. i)
				else
					Events.UpdateTimer:FireAllClients("11 PM", "VOTING FOR MAP...")
				end
			else
				Events.UpdateTimer:FireAllClients("11 PM", "INTERMISSION " .. i)
			end
		elseif i > 0 then
			Events.UpdateTimer:FireAllClients("MIDNIGHT", "INTERMISSION " .. i)
		else
			Events.UpdateTimer:FireAllClients("MIDNIGHT", "ROUND STARTING")
			AudioSystem.Sounds.RoundBegin:Play()
		end

		-- Controle do som do relógio
		if i > 50 or i <= 35 or voteEnded then
			AudioSystem:PlayClockTick()
		else
			AudioSystem.Sounds.ClockTick:Stop()
			AudioSystem.Sounds.ClockTick2:Stop()
		end

		-- Som do sino às 20
		if i == 20 then
			AudioSystem.Sounds.ClockChime:Play()
		end

		wait(1)
	end

	GameStats:SetAttribute("Intermission", 0)

	-- Garantir que um capítulo foi selecionado
	if not chosenChapter then
		warn("No chapter selected, selecting default or random chapter")
		chosenChapter = MapVoting.SelectChapter()
	end

	return chosenChapter
end

-- Configuração do mapa
function GameLogic:SetupMap(chosenChapter)
	local clonedChapter = chosenChapter:Clone()
	clonedChapter.Name = "Map"
	clonedChapter.Parent = Workspace
	print("Cloned chapter:", clonedChapter.Name, "Parent:", clonedChapter.Parent)
	return clonedChapter
end

-- Seleção de papéis dos jogadores
function GameLogic:AssignPlayerRoles(contestants)
	print("PlayerManagement:", PlayerManagement)
	print("ChooseSlasher function:", PlayerManagement.ChooseSlasher)
	local roundParticipants = {}
	for _, player in pairs(contestants) do
		table.insert(roundParticipants, player)
	end

	local chosenSlasher = PlayerManagement.ChooseSlasher(contestants)
	for i, player in pairs(contestants) do
		if player == chosenSlasher then
			table.remove(contestants, i)
			break
		end
	end

	local chosenHero = PlayerManagement.ChooseHero(contestants)
	for i, player in pairs(contestants) do
		if player == chosenHero then
			table.remove(contestants, i)
			break
		end
	end

	PlayerManagement.InsertTag(contestants, "Contestant")
	PlayerManagement.InsertTag({chosenSlasher}, "Slasher")
	PlayerManagement.InsertTag({chosenHero}, "Hero")

	for _, player in pairs(roundParticipants) do
		Events.SetPlayerInRound:FireClient(player, true)
	end

	return roundParticipants, chosenSlasher, chosenHero, contestants
end

-- Aplicar configurações do mapa
function GameLogic:ApplyMapSettings(clonedChapter, roundParticipants)
	local mapSettings = clonedChapter:FindFirstChild("MapSettings")
	if not mapSettings then return end

	-- Clonar som ambiente se existir
	local ambientSound = mapSettings:FindFirstChild("AmbientSound")
	if ambientSound and ambientSound:IsA("Sound") then
		ambientSound:Clone().Parent = clonedChapter
		print("Cloned AmbientSound to", clonedChapter.Name)
	end

	-- Aplicar configurações para jogadores com tag
	local taggedPlayers = {}
	for _, player in pairs(roundParticipants) do
		if player:FindFirstChild("Contestant") or player:FindFirstChild("Slasher") or player:FindFirstChild("Hero") then
			table.insert(taggedPlayers, player)
		end
	end

	print("Tagged players:", #taggedPlayers)
	for _, player in pairs(taggedPlayers) do
		Events.ApplyMapSettings:FireClient(player, mapSettings)
	end
end

-- Mostrar alertas de papel
function GameLogic:ShowRoleAlerts(roundParticipants)
	for _, player in pairs(roundParticipants) do
		if player:FindFirstChild("Slasher") then
			print("Disparando alerta para Slasher:", player.Name)
			Events.ShowRoleAlert:FireClient(player, "YouAreTheSlasher", "SlasherAlertSound")
		elseif player:FindFirstChild("Hero") then
			print("Disparando alerta para Hero:", player.Name)
			Events.ShowRoleAlert:FireClient(player, "YouAreTheHero", "HeroAlertSound")
		elseif player:FindFirstChild("Contestant") then
			print("Disparando alerta para Survivor:", player.Name)
			Events.ShowRoleAlert:FireClient(player, "YouAreSurvivor", "SurvivorAlertSound")
		end
	end
end

-- Preparar jogadores para a partida
function GameLogic:PreparePlayersForRound(chosenSlasher, chosenHero, contestants, clonedChapter, roundParticipants)
	-- Vestir personagens
	PlayerManagement.DressSlasher(chosenSlasher)
	PlayerManagement.DressHero(chosenHero)

	-- Teletransportar Slasher
	PlayerManagement.TeleportSlasher(chosenSlasher, clonedChapter)

	-- Teletransportar outros jogadores
	if clonedChapter:FindFirstChild("PlayerSpawns") then
		local allPlayers = {chosenHero}
		for _, contestant in pairs(contestants) do
			table.insert(allPlayers, contestant)
		end
		PlayerManagement.TeleportPlayers(allPlayers, clonedChapter.PlayerSpawns:GetChildren(), true)
	else
		warn("No player spawns found.")
	end
end

-- Executar cutscene
function GameLogic:PlayCutscene(clonedChapter, roundParticipants, chosenChapter)
	-- Fade para preto
	for _, player in pairs(roundParticipants) do
		Events.FadeScreen:FireClient(player, "black", 1)
	end
	wait(1.5)

	-- Reproduzir cutscene se as câmeras existirem
	local camera1 = clonedChapter:FindFirstChild("CutscenesCamera") and clonedChapter.CutscenesCamera:FindFirstChild("Camera1")
	local camera2 = clonedChapter:FindFirstChild("CutscenesCamera") and clonedChapter.CutscenesCamera:FindFirstChild("Camera2")

	if camera1 and camera2 then
		for _, player in pairs(roundParticipants) do
			Events.PlayCutscene:FireClient(player, camera1.CFrame, camera2.CFrame, self.CutsceneDuration)
			Events.ShowMapName:FireClient(player, chosenChapter.Name, self.CutsceneDuration)
			Events.FadeScreen:FireClient(player, "clear", 1)
		end
	else
		warn("Camera1 ou Camera2 não encontradas em CutscenesCamera no mapa " .. clonedChapter.Name)
	end

	wait(self.CutsceneDuration)

	-- Transição final da cutscene
	for _, player in pairs(roundParticipants) do
		Events.FadeScreen:FireClient(player, "black", 1.5)
	end
	wait(1.5)

	for _, player in pairs(roundParticipants) do
		Events.FadeScreen:FireClient(player, "clear", 1.5)
		Events.RestoreCameraAfterCutscene:FireClient(player)
	end
	wait(1.5)
end

-- Iniciar HUDs e contagens
function GameLogic:StartGameHUD(roundParticipants, clonedChapter)
	-- Obter o tipo de objetivo do mapa
	local objectiveType = ObjectivesModule.GetObjectiveType(clonedChapter)
	print("🎯 ObjectiveType para alerta:", objectiveType)

	-- Mostrar HUD para Heróis e Contestants
	for _, player in pairs(roundParticipants) do
		if player:FindFirstChild("Hero") or player:FindFirstChild("Contestant") then
			Events.ShowPlayersHUD:FireClient(player, roundParticipants)
		end
	end

	-- Iniciar contagens específicas por papel
	for _, player in pairs(roundParticipants) do
		if player:FindFirstChild("Slasher") then
			Events.StartCountdown:FireClient(player, self.CountdownStart)
		elseif player:FindFirstChild("Hero") or player:FindFirstChild("Contestant") then
			Events.ShowSurvivorStartAlert:FireClient(player, objectiveType)
		end
	end
end

-- Tela de vitória
function GameLogic:ShowVictoryScreen(outcome, winners, roundParticipants)
	-- Desabilitar UIs do jogo
	for _, player in pairs(Players:GetPlayers()) do
		Events.ToggleSlasherUI:FireClient(player, false)
		Events.ToggleCrouch:FireClient(player, false)
		Events.ToggleSurvivorUI:FireClient(player, false)
	end

	-- Remover auras e desabilitar ataque do Slasher
	local AuraHighlightModule = require(script.AuraHighlight)
	AuraHighlightModule.RemoveAllHighlights()

	-- Desabilitar ataque do Slasher
	ServerStorage.GameValues.SlasherCanAttack.Value = false
	ReplicatedStorage.Events.Server.Game.SlasherCanAttack.Value = false

	-- Imobilizar Slasher se ainda estiver no jogo
	for _, player in pairs(roundParticipants) do
		if player:FindFirstChild("Slasher") and player.Character and player.Character:FindFirstChild("Humanoid") then
			player.Character.Humanoid.WalkSpeed = 0
			player.Character.Humanoid.JumpPower = 0
			print("Slasher", player.Name, "imobilizado durante vitória")
		end
	end

	-- Fade para preto
	for _, player in pairs(Players:GetPlayers()) do
		if not player:FindFirstChild("InMenu") then
			Events.FadeScreen:FireClient(player, "black", 2)
		end
	end
	wait(2)

	-- Determinar qual local de vitória usar
	local victoryPlaceName = (outcome == "slasher-killed-everyone") and "SlasherVictory" or "SurvivorVictory"
	local victoryPlace = Workspace:FindFirstChild(victoryPlaceName)

	if not victoryPlace then
		warn(victoryPlaceName .. " não encontrado no Workspace!")
		return
	end

	-- Configurar câmera de vitória
	local victoryCamera = victoryPlace:FindFirstChild("CameraPart")
	if victoryCamera and victoryCamera:IsA("BasePart") then
		for _, player in pairs(Players:GetPlayers()) do
			if not player:FindFirstChild("InMenu") then
				Events.SetCameraCFrame:FireClient(player, victoryCamera.CFrame)
			end
		end
	else
		warn("CameraPart não encontrado em " .. victoryPlaceName .. "!")
	end

	-- Mostrar mensagem de vitória
	local victoryMessage = (outcome == "slasher-killed-everyone") and "Slasher Victory!" or "Survivor Victory!"
	for _, player in pairs(Players:GetPlayers()) do
		if not player:FindFirstChild("InMenu") then
			Events.ShowVictoryMessage:FireClient(player, victoryMessage)
		end
	end

	-- Teletransportar vencedores
	local spawnsFolder = victoryPlace:FindFirstChild("Spawns")
	if spawnsFolder then
		local victorySpawns = spawnsFolder:GetChildren()
		if #victorySpawns >= #winners then
			for i, winner in pairs(winners) do
				if winner and winner.Parent then
					if not winner.Character then
						print("Aguardando personagem do vencedor:", winner.Name)
						winner.CharacterAdded:Wait()
					end

					local character = winner.Character
					if character and character:FindFirstChild("HumanoidRootPart") then
						local spawn = victorySpawns[i]
						local humanoid = character:FindFirstChild("Humanoid")
						if humanoid then
							humanoid.WalkSpeed = 0
							humanoid.JumpPower = 0
						end
						character.HumanoidRootPart.CFrame = spawn.CFrame + Vector3.new(0, 2, 0)
						print("Teletransportado", winner.Name, "para", spawn.Name, "em", victoryPlaceName)
						Events.PlayVictoryAnimation:FireClient(winner)
					else
						warn("HumanoidRootPart não encontrado para", winner.Name)
					end
				else
					warn("Vencedor não está mais no jogo!")
				end
			end
		else
			warn("Não há spawns suficientes em " .. victoryPlaceName .. " para todos os vencedores!")
		end
	else
		warn("Spawns não encontrado em " .. victoryPlaceName .. " para teletransporte!")
	end

	-- Mostrar tela de vitória
	for _, player in pairs(Players:GetPlayers()) do
		if not player:FindFirstChild("InMenu") then
			Events.FadeScreen:FireClient(player, "clear", 1)
		end
	end

	wait(6) -- Tempo para mostrar a vitória

	-- Fade final
	for _, player in pairs(Players:GetPlayers()) do
		if not player:FindFirstChild("InMenu") then
			Events.FadeScreen:FireClient(player, "black", 1)
		end
	end
	wait(1)
end

-- Limpeza pós-partida
function GameLogic:CleanupAfterRound(clonedChapter)
	ObjectivesModule.ClearObjectives()

	Events.UpdateTimer:FireAllClients("11 PM", "RETURNING TO LOBBY")
	wait(0.5)

	for _, player in pairs(Players:GetPlayers()) do
		if not player:FindFirstChild("InMenu") then
			Events.SetPlayerInRound:FireClient(player, false)
		end
	end

	for _, player in pairs(Players:GetPlayers()) do
		if not player:FindFirstChild("InMenu") then
			Events.RestoreCamera:FireClient(player)
			Events.FadeScreen:FireClient(player, "clear", 1)
			if player.Character and player.Character:FindFirstChild("Humanoid") then
				player.Character.Humanoid.WalkSpeed = 16
				player.Character.Humanoid.JumpPower = 50
			end
		end
	end

	-- Teletransportar jogadores de volta ao lobby
	local contestants = self:GetAvailablePlayers()
	if Workspace.Lobby:FindFirstChild("Spawns") then
		PlayerManagement.TeleportPlayers(contestants, Workspace.Lobby.Spawns:GetChildren(), false)
	else
		warn("No spawns in lobby")
	end

	-- Limpar estado do jogo
	Events.HidePlayersHUD:FireAllClients()
	Events.ResetPlayerState:FireAllClients()
	Round.RemoveTags()

	-- Restaurar configurações padrão
	for _, player in pairs(Players:GetPlayers()) do
		Events.RestoreDefaultSettings:FireClient(player)
	end

	GameStats:SetAttribute("GameInProgress", false)

	-- Limpar e recriar sons
	AudioSystem:CleanupSounds()
	AudioSystem:Initialize()

	-- Destruir mapa clonado
	clonedChapter:Destroy()
	wait(2)
end

-- Evento para remover jogador da rodada quando escapa
Events.RemovePlayerFromRound.OnServerEvent:Connect(function(player)
	GameLogic:RemovePlayerFromRound(player)
end)

-- Loop principal do jogo
function GameLogic:RunGameLoop()
	self:InitializeGameStats()
	AudioSystem:Initialize()

	while wait() do
		-- Aguardar jogadores suficientes
		self:WaitForPlayers()

		-- Executar intermissão e votação de mapa
		local chosenChapter = self:RunIntermission()

		-- Configurar mapa
		local clonedChapter = self:SetupMap(chosenChapter)

		-- Obter jogadores e atribuir papéis
		local contestants = self:GetAvailablePlayers()
		local roundParticipants, chosenSlasher, chosenHero, remainingContestants = self:AssignPlayerRoles(contestants)

		-- Aplicar configurações do mapa
		self:ApplyMapSettings(clonedChapter, roundParticipants)

		wait(2)

		-- Desabilitar botões e mostrar alertas de papel
		Events.ToggleButtons:FireAllClients(false)
		self:ShowRoleAlerts(roundParticipants)

		wait(6)

		-- Preparar jogadores para a partida
		self:PreparePlayersForRound(chosenSlasher, chosenHero, remainingContestants, clonedChapter, roundParticipants)

		-- Reproduzir cutscene
		self:PlayCutscene(clonedChapter, roundParticipants, chosenChapter)

		-- Iniciar HUDs e contagens
		self:StartGameHUD(roundParticipants, clonedChapter)

		-- INICIALIZAR OBJETIVOS APÓS O COUNTDOWN (aguardar 2 segundos)
		wait(2)
		ObjectivesModule.InitializeObjectives(clonedChapter, roundParticipants)
		print("🎯 Sistema de objetivos inicializado!")

		-- Iniciar rodada
		GameStats:SetAttribute("GameInProgress", true)
		local outcome, winners = Round.StartRound(self.RoundDuration, chosenSlasher, chosenHero, clonedChapter, roundParticipants)
		print("Round ended with outcome:", outcome)

		-- Mostrar tela de vitória
		self:ShowVictoryScreen(outcome, winners, roundParticipants)

		-- Limpeza pós-partida
		self:CleanupAfterRound(clonedChapter)
	end
end

-- Iniciar o sistema de jogo
GameLogic:RunGameLoop()