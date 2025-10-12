-- =================================================
-- ObjectivesModule.lua
-- Sistema de gerenciamento de objetivos por mapa
-- =================================================

local module = {}

-- Serviços
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

-- Eventos
local UpdateObjectiveEvent = ReplicatedStorage.Events.Server:FindFirstChild("UpdateObjective") 
	or Instance.new("RemoteEvent", ReplicatedStorage.Events.Server)
UpdateObjectiveEvent.Name = "UpdateObjective"

local InitializeObjectivesEvent = ReplicatedStorage.Events.Server:FindFirstChild("InitializeObjectives")
	or Instance.new("RemoteEvent", ReplicatedStorage.Events.Server)
InitializeObjectivesEvent.Name = "InitializeObjectives"

-- Armazenamento de objetivos ativos
local activeObjectives = {}
local objectiveProgress = {}
local currentMapInstance = nil

-- ========================================================================
-- FUNÇÕES DE CONFIGURAÇÃO
-- ========================================================================

-- Obter o tipo de objetivo do mapa
function module.GetObjectiveType(mapInstance)
	local objectivesFolder = mapInstance:FindFirstChild("Settings")
	if not objectivesFolder then
		return "ESCAPE" -- Valor padrão
	end

	local objectiveType = objectivesFolder:FindFirstChild("ObjectiveType")
	if objectiveType and objectiveType:IsA("StringValue") then
		return objectiveType.Value
	end

	return "ESCAPE" -- Valor padrão
end

-- Carregar objetivos do mapa
function module.LoadMapObjectives(mapInstance)
	local objectivesFolder = mapInstance:FindFirstChild("Objectives")
	if not objectivesFolder then
		warn("⚠️ Nenhuma pasta 'Objectives' encontrada no mapa:", mapInstance.Name)
		return nil
	end

	local survivorObjectives = objectivesFolder:FindFirstChild("SurvivorObjectives")
	local slasherObjectives = objectivesFolder:FindFirstChild("SlasherObjectives")

	local objectives = {
		Survivor = {},
		Slasher = {}
	}

	-- Carregar objetivos dos Survivors
	if survivorObjectives then
		for _, objectiveConfig in pairs(survivorObjectives:GetChildren()) do
			if objectiveConfig:IsA("Configuration") or objectiveConfig:IsA("Folder") then
				local objectiveData = module.ParseObjectiveConfig(objectiveConfig)
				if objectiveData then
					table.insert(objectives.Survivor, objectiveData)
				end
			end
		end
	end

	-- Carregar objetivos dos Slashers
	if slasherObjectives then
		for _, objectiveConfig in pairs(slasherObjectives:GetChildren()) do
			if objectiveConfig:IsA("Configuration") or objectiveConfig:IsA("Folder") then
				local objectiveData = module.ParseObjectiveConfig(objectiveConfig)
				if objectiveData then
					table.insert(objectives.Slasher, objectiveData)
				end
			end
		end
	end

	print("✅ Objetivos carregados do mapa:", mapInstance.Name)
	print("   - Survivors:", #objectives.Survivor, "objetivos")
	print("   - Slashers:", #objectives.Slasher, "objetivos")

	return objectives
end

-- Interpretar configuração de um objetivo
function module.ParseObjectiveConfig(config)
	local title = config:FindFirstChild("Title")
	local objType = config:FindFirstChild("Type")
	local required = config:FindFirstChild("Required")

	if not title or not objType then
		warn("⚠️ Configuração de objetivo incompleta:", config.Name)
		return nil
	end

	local objectiveData = {
		ID = config.Name,
		Title = title.Value,
		Type = objType.Value,
		Required = required and required.Value or 1,
		Current = 0,
		Completed = false
	}

	return objectiveData
end

-- ========================================================================
-- INICIALIZAÇÃO DOS OBJETIVOS
-- ========================================================================

function module.InitializeObjectives(mapInstance, roundParticipants)
	local objectives = module.LoadMapObjectives(mapInstance)
	if not objectives then return end

	-- Armazenar referência do mapa atual
	currentMapInstance = mapInstance

	-- Resetar progresso
	activeObjectives = objectives
	objectiveProgress = {
		Survivor = {},
		Slasher = {}
	}

	-- Inicializar progresso
	for _, obj in pairs(objectives.Survivor) do
		objectiveProgress.Survivor[obj.ID] = {
			Current = 0,
			Required = obj.Required,
			Completed = false
		}
	end

	for _, obj in pairs(objectives.Slasher) do
		objectiveProgress.Slasher[obj.ID] = {
			Current = 0,
			Required = obj.Required,
			Completed = false
		}
	end

	-- Enviar objetivos para os jogadores
	for _, player in pairs(roundParticipants) do
		if player:FindFirstChild("Contestant") or player:FindFirstChild("Hero") then
			InitializeObjectivesEvent:FireClient(player, objectives.Survivor)
			print("📋 Objetivos enviados para Survivor:", player.Name)
		elseif player:FindFirstChild("Slasher") then
			InitializeObjectivesEvent:FireClient(player, objectives.Slasher)
			print("📋 Objetivos enviados para Slasher:", player.Name)
		end
	end

	print("✅ Sistema de objetivos inicializado para", #roundParticipants, "jogadores")
end

-- ========================================================================
-- ATUALIZAÇÃO DE PROGRESSO
-- ========================================================================

function module.UpdateObjective(objectiveID, role, increment)
	increment = increment or 1

	if not objectiveProgress[role] or not objectiveProgress[role][objectiveID] then
		warn("⚠️ Objetivo não encontrado:", objectiveID, "para", role)
		return
	end

	local progress = objectiveProgress[role][objectiveID]
	if progress.Completed then
		return -- Já completado
	end

	-- Atualizar progresso
	progress.Current = math.min(progress.Current + increment, progress.Required)

	-- Verificar se foi completado
	if progress.Current >= progress.Required then
		progress.Completed = true
		print("✅ Objetivo completado:", objectiveID, "(" .. role .. ")")
	end

	-- Enviar atualização para jogadores
	for _, player in pairs(Players:GetPlayers()) do
		if role == "Survivor" and (player:FindFirstChild("Contestant") or player:FindFirstChild("Hero")) then
			UpdateObjectiveEvent:FireClient(player, objectiveID, progress.Current, progress.Required, progress.Completed)
		elseif role == "Slasher" and player:FindFirstChild("Slasher") then
			UpdateObjectiveEvent:FireClient(player, objectiveID, progress.Current, progress.Required, progress.Completed)
		end
	end

	print("📊 Progresso atualizado:", objectiveID, "->", progress.Current .. "/" .. progress.Required)

	-- 🎯 VERIFICAR SE TODOS OS OBJETIVOS FORAM COMPLETOS
	if role == "Survivor" and module.AreAllObjectivesComplete("Survivor") then
		print("🎉 TODOS OS OBJETIVOS DOS SURVIVORS COMPLETOS!")
		module.OnAllObjectivesComplete()
	end
end

-- ========================================================================
-- VERIFICAÇÃO DE OBJETIVOS COMPLETOS
-- ========================================================================

function module.AreAllObjectivesComplete(role)
	if not objectiveProgress[role] then return false end

	for objectiveID, progress in pairs(objectiveProgress[role]) do
		if not progress.Completed then
			return false
		end
	end

	return true
end

-- Obter progresso de um objetivo específico
function module.GetObjectiveProgress(objectiveID, role)
	if not objectiveProgress[role] or not objectiveProgress[role][objectiveID] then
		return nil
	end
	return objectiveProgress[role][objectiveID]
end

-- ========================================================================
-- CALLBACK QUANDO TODOS OS OBJETIVOS SÃO COMPLETOS
-- ========================================================================

function module.OnAllObjectivesComplete()
	if not currentMapInstance then
		warn("⚠️ Nenhum mapa ativo")
		return
	end

	-- Ativar todas as EscapeParts do mapa via atributo
	for _, descendant in pairs(currentMapInstance:GetDescendants()) do
		if descendant:IsA("BasePart") and descendant.Name == "EscapePart" then
			descendant:SetAttribute("EscapeZoneActive", true)
			print("✅ EscapePart ativada:", descendant:GetFullName())
		end
	end

	print("🎯 Todas as zonas de fuga do mapa foram ativadas!")
end

-- ========================================================================
-- LIMPEZA
-- ========================================================================

function module.ClearObjectives()
	-- Desativar todas as EscapeParts
	if currentMapInstance then
		for _, descendant in pairs(currentMapInstance:GetDescendants()) do
			if descendant:IsA("BasePart") and descendant.Name == "EscapePart" then
				descendant:SetAttribute("EscapeZoneActive", false)
			end
		end
	end

	activeObjectives = {}
	objectiveProgress = {}
	currentMapInstance = nil

	print("🧹 Objetivos limpos")
end

return module