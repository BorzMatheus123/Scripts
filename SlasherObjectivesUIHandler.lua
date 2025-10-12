-- ========================================================================
-- SlasherObjectivesUIHandler.lua
-- Script para gerenciar UI de objetivos do Slasher
-- ========================================================================

-- Serviços
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer

-- Referências da UI
local slasherGui = script.Parent.Parent -- SlasherUI
local objectivesFrame = script.Parent -- Objectives Frame
local objectivesTextLabel = slasherGui:FindFirstChild("ObjectivesText") -- Título "OBJECTIVES"
local templateLabel = objectivesFrame:FindFirstChild("TextLabel") -- Template para clonar
local frameLinha = slasherGui:FindFirstChild("Frame")

if not templateLabel then
	error("❌ TextLabel template não encontrado em Objectives (SlasherUI)!")
end

-- Esconder template original
templateLabel.Visible = false

-- Configurações de animação
local ANIMATION_CONFIG = {
	OBJECTIVES_TEXT_DURATION = 1.2,
	OBJECTIVES_FRAME_DURATION = 1.0,
	OBJECTIVE_FADE_DURATION = 0.8,
	OBJECTIVE_STAGGER_DELAY = 0.3,
	COMPLETION_COLOR_DURATION = 1.5,
	EASING_STYLE = Enum.EasingStyle.Quad,
	EASING_DIRECTION = Enum.EasingDirection.Out
}

-- Cores para Slasher (vermelho/roxo)
local COLOR_INCOMPLETE = Color3.fromRGB(255, 50, 50) -- Vermelho
local COLOR_COMPLETE = Color3.fromRGB(150, 0, 255) -- Roxo

-- Armazenamento
local activeObjectiveLabels = {}
local activeTweens = {}

-- ========================================================================
-- FUNÇÕES DE UTILIDADE
-- ========================================================================

local function clearActiveTweens()
	for _, tween in pairs(activeTweens) do
		if tween and tween.PlaybackState ~= Enum.PlaybackState.Completed then
			tween:Cancel()
		end
	end
	activeTweens = {}
end

local function setTransparency(element, transparency)
	if not element then return end

	if element:IsA("TextLabel") or element:IsA("TextButton") then
		element.TextTransparency = transparency
	elseif element:IsA("ImageLabel") or element:IsA("ImageButton") then
		element.ImageTransparency = transparency
	elseif element:IsA("Frame") then
		element.BackgroundTransparency = transparency
	end
end

-- ========================================================================
-- ANIMAÇÕES DE FADE
-- ========================================================================

local function fadeElementIn(element, duration, delay)
	delay = delay or 0

	spawn(function()
		task.wait(delay)

		local tweenInfo = TweenInfo.new(
			duration,
			ANIMATION_CONFIG.EASING_STYLE,
			ANIMATION_CONFIG.EASING_DIRECTION
		)

		local targetProps = {}
		if element:IsA("TextLabel") or element:IsA("TextButton") then
			targetProps.TextTransparency = 0
		elseif element:IsA("ImageLabel") or element:IsA("ImageButton") then
			targetProps.ImageTransparency = 0
		elseif element:IsA("Frame") then
			-- Frame de Objectives tem BackgroundTransparency = 1 (invisível)
			return
		end

		local tween = TweenService:Create(element, tweenInfo, targetProps)
		table.insert(activeTweens, tween)
		tween:Play()

		return tween
	end)
end

local function fadeElementOut(element, duration, delay)
	delay = delay or 0

	spawn(function()
		task.wait(delay)

		local tweenInfo = TweenInfo.new(
			duration,
			ANIMATION_CONFIG.EASING_STYLE,
			ANIMATION_CONFIG.EASING_DIRECTION
		)

		local targetProps = {}
		if element:IsA("TextLabel") or element:IsA("TextButton") then
			targetProps.TextTransparency = 1
		elseif element:IsA("ImageLabel") or element:IsA("ImageButton") then
			targetProps.ImageTransparency = 1
		elseif element:IsA("Frame") then
			-- Frame de Objectives permanece invisível
			return
		end

		local tween = TweenService:Create(element, tweenInfo, targetProps)
		table.insert(activeTweens, tween)
		tween:Play()
	end)
end

-- ========================================================================
-- CRIAÇÃO DE OBJETIVOS
-- ========================================================================

local function createObjectiveLabel(objectiveData)
	local newLabel = templateLabel:Clone()
	newLabel.Name = objectiveData.ID
	newLabel.Visible = true
	newLabel.TextTransparency = 1
	newLabel.TextColor3 = COLOR_INCOMPLETE

	local progressText = ""
	if objectiveData.Required > 1 then
		progressText = string.format(" [%d/%d]", objectiveData.Current, objectiveData.Required)
	end

	newLabel.Text = string.format("- %s%s", objectiveData.Title, progressText)
	newLabel.Parent = objectivesFrame

	return newLabel
end

-- ========================================================================
-- INICIALIZAÇÃO DOS OBJETIVOS
-- ========================================================================

local function initializeObjectives(objectivesList)
	-- Limpar objetivos anteriores
	for _, label in pairs(activeObjectiveLabels) do
		if label and label.Parent then
			label:Destroy()
		end
	end
	activeObjectiveLabels = {}
	clearActiveTweens()

	-- Esconder tudo inicialmente
	if objectivesTextLabel then
		setTransparency(objectivesTextLabel, 1)
		objectivesTextLabel.Visible = false
	end

	if frameLinha then
		frameLinha.BackgroundTransparency = 1
		frameLinha.Visible = false
	end

	-- Objectives Frame sempre com BackgroundTransparency = 1
	objectivesFrame.BackgroundTransparency = 1
	objectivesFrame.Visible = false

	-- Criar labels para cada objetivo
	for _, objective in ipairs(objectivesList) do
		local label = createObjectiveLabel(objective)
		activeObjectiveLabels[objective.ID] = label
	end

	print("✅ Objetivos criados:", #objectivesList)

	-- Iniciar animação de aparição
	spawn(function()
		-- 1. Mostrar "OBJECTIVES" primeiro
		if objectivesTextLabel then
			objectivesTextLabel.Visible = true
			fadeElementIn(objectivesTextLabel, ANIMATION_CONFIG.OBJECTIVES_TEXT_DURATION)
			task.wait(ANIMATION_CONFIG.OBJECTIVES_TEXT_DURATION)
		end

		print("📋 ObjectivesText apareceu")

		if frameLinha then
			frameLinha.Visible = true
			local tweenInfo = TweenInfo.new(
				ANIMATION_CONFIG.OBJECTIVES_FRAME_DURATION,
				ANIMATION_CONFIG.EASING_STYLE,
				ANIMATION_CONFIG.EASING_DIRECTION
			)
			local frameTween = TweenService:Create(frameLinha, tweenInfo, {
				BackgroundTransparency = 0
			})
			table.insert(activeTweens, frameTween)
			frameTween:Play()
			task.wait(ANIMATION_CONFIG.OBJECTIVES_FRAME_DURATION)
		end

		print("📋 Frame separador apareceu")

		-- 3. Mostrar Objectives Frame (tornar visível, mas fundo permanece transparente)
		objectivesFrame.Visible = true

		print("📋 Objectives Frame ativado")

		-- 4. Mostrar cada objetivo em sequência
		for i, objective in ipairs(objectivesList) do
			local label = activeObjectiveLabels[objective.ID]
			if label then
				local delay = (i - 1) * ANIMATION_CONFIG.OBJECTIVE_STAGGER_DELAY
				fadeElementIn(label, ANIMATION_CONFIG.OBJECTIVE_FADE_DURATION, delay)
			end
		end

		print("📋 Todos os objetivos apareceram")
	end)
end

-- ========================================================================
-- ATUALIZAÇÃO DE PROGRESSO
-- ========================================================================

local function updateObjective(objectiveID, current, required, completed)
	local label = activeObjectiveLabels[objectiveID]
	if not label then
		warn("⚠️ Label de objetivo (Slasher) não encontrado:", objectiveID)
		return
	end

	local progressText = ""
	if required > 1 then
		progressText = string.format(" [%d/%d]", current, required)
	end

	local title = label.Text:match("^%-%s(.-)%s%[") or label.Text:match("^%-%s(.+)$")

	label.Text = string.format("- %s%s", title, progressText)

	-- Se completado, mudar cor suavemente
	if completed then
		local tweenInfo = TweenInfo.new(
			ANIMATION_CONFIG.COMPLETION_COLOR_DURATION,
			ANIMATION_CONFIG.EASING_STYLE,
			ANIMATION_CONFIG.EASING_DIRECTION
		)

		local colorTween = TweenService:Create(label, tweenInfo, {
			TextColor3 = COLOR_COMPLETE
		})

		table.insert(activeTweens, colorTween)
		colorTween:Play()

		print("✅ Objetivo do Slasher completado:", objectiveID)
	end

	print("📊 Objetivo do Slasher atualizado:", label.Text)
end

-- ========================================================================
-- LIMPEZA
-- ========================================================================

local function clearObjectives()
	clearActiveTweens()

	for _, label in pairs(activeObjectiveLabels) do
		if label and label.Parent then
			label:Destroy()
		end
	end

	activeObjectiveLabels = {}

	if objectivesTextLabel then
		objectivesTextLabel.Visible = false
	end

	if frameLinha then
		frameLinha.Visible = false
	end

	objectivesFrame.Visible = false

	print("🧹 UI de objetivos limpa")
end

-- ========================================================================
-- EVENTOS DO SERVIDOR
-- ========================================================================

ReplicatedStorage.Events.Server.InitializeObjectives.OnClientEvent:Connect(function(objectivesList)
	-- Verificar se é Slasher
	if not player:FindFirstChild("Slasher") then
		return
	end

	initializeObjectives(objectivesList)
	print("📋 Objetivos do Slasher inicializados para", player.Name)
end)

ReplicatedStorage.Events.Server.UpdateObjective.OnClientEvent:Connect(function(objectiveID, current, required, completed)
	-- Verificar se é Slasher
	if not player:FindFirstChild("Slasher") then
		return
	end

	updateObjective(objectiveID, current, required, completed)
end)

-- Limpar ao sair do jogo
player.AncestryChanged:Connect(function()
	if not player:IsDescendantOf(game) then
		clearObjectives()
	end
end)

print("📋 SlasherObjectivesUIHandler inicializado para", player.Name)