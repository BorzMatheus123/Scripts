-- ========================================================================
-- SurvivorUIToggleHandler.lua
-- Script para alternar visibilidade da GUI SurvivorUI
-- ========================================================================

-- Servidores
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer

local gui = script.Parent

gui.Enabled = false

-- Configurações de animação
local ANIMATION_CONFIG = {
	UI_FADE_DURATION = 1.8,
	ELEMENT_FADE_DURATION = 1.2,
	KEY_FADE_DURATION = 0.8,
	ELEMENT_STAGGER_DELAY = 0.6,
	FADE_OUT_DURATION = 1.2,
	FADE_OUT_STAGGER = 0.3,
	EASING_STYLE = Enum.EasingStyle.Quad,
	EASING_DIRECTION = Enum.EasingDirection.Out
}

-- Ordem para survivors/heroes
local SURVIVOR_ORDER = {"Lamp", "Door", "Taunt", "Ability", "Run"}

local activeTweens = {}

local function clearActiveTweens()
	for _, tween in pairs(activeTweens) do
		if tween and tween.PlaybackState ~= Enum.PlaybackState.Completed then
			tween:Cancel()
		end
	end
	activeTweens = {}
end

local function setElementTransparency(element, transparency)
	if not element then return end

	if element:IsA("ImageLabel") or element:IsA("ImageButton") then
		element.ImageTransparency = transparency
	elseif element:IsA("TextLabel") or element:IsA("TextButton") then
		element.TextTransparency = transparency
	elseif element:IsA("Frame") then
		element.BackgroundTransparency = transparency
	end
end

local function setKeyTransparency(element, transparency)
	if not element then return end
	local keyElement = element:FindFirstChild("Key")
	if keyElement and (keyElement:IsA("TextLabel") or keyElement:IsA("TextButton")) then
		keyElement.TextTransparency = transparency
	end
end

local function setCooldownTransparency(element, transparency)
	if not element then return end
	local cooldownElement = element:FindFirstChild("Cooldown")
	if cooldownElement and (cooldownElement:IsA("TextLabel") or cooldownElement:IsA("TextButton")) then
		cooldownElement.TextTransparency = transparency
	end
end

local function getPlayerRole()
	if player:FindFirstChild("Hero") or player:FindFirstChild("Contestant") then
		return "Survivor"
	end
	return "Unknown"
end

local function getElementOrder()
	return SURVIVOR_ORDER
end

-- Inicializar transparência de todos os elementos
do
	local uiElement = gui:FindFirstChild("UI")
	if uiElement then
		setElementTransparency(uiElement, 1)
		local allElements = {"Run", "Ability", "Door", "Taunt", "Lamp"}
		for _, elementName in ipairs(allElements) do
			local element = uiElement:FindFirstChild(elementName)
			if element then
				setElementTransparency(element, 1)
				setCooldownTransparency(element, 1)
				setKeyTransparency(element, 1)
			end
		end
	end
end

local function fadeUIIn()
	local uiElement = gui:FindFirstChild("UI")
	if not uiElement then return end

	local tweenInfo = TweenInfo.new(
		ANIMATION_CONFIG.UI_FADE_DURATION,
		ANIMATION_CONFIG.EASING_STYLE,
		ANIMATION_CONFIG.EASING_DIRECTION
	)

	local targetProperties = {}
	if uiElement:IsA("ImageLabel") or uiElement:IsA("ImageButton") then
		targetProperties.ImageTransparency = 0
	elseif uiElement:IsA("TextLabel") or uiElement:IsA("TextButton") then
		targetProperties.TextTransparency = 0
	elseif uiElement:IsA("Frame") then
		targetProperties.BackgroundTransparency = 0
	end

	local uiTween = TweenService:Create(uiElement, tweenInfo, targetProperties)
	table.insert(activeTweens, uiTween)
	uiTween:Play()

	print("UI principal apareceu")
	return uiTween
end

local function fadeElementIn(element, delay)
	if not element then return end

	spawn(function()
		task.wait(delay)

		local tweenInfo = TweenInfo.new(
			ANIMATION_CONFIG.ELEMENT_FADE_DURATION,
			ANIMATION_CONFIG.EASING_STYLE,
			ANIMATION_CONFIG.EASING_DIRECTION
		)

		local targetProperties = {}
		if element:IsA("ImageLabel") or element:IsA("ImageButton") then
			targetProperties.ImageTransparency = 0
		elseif element:IsA("TextLabel") or element:IsA("TextButton") then
			targetProperties.TextTransparency = 0
		elseif element:IsA("Frame") then
			targetProperties.BackgroundTransparency = 0
		end

		local mainTween = TweenService:Create(element, tweenInfo, targetProperties)
		table.insert(activeTweens, mainTween)
		mainTween:Play()

		local cooldownElement = element:FindFirstChild("Cooldown")
		if cooldownElement and (cooldownElement:IsA("TextLabel") or cooldownElement:IsA("TextButton")) then
			local cooldownTween = TweenService:Create(
				cooldownElement,
				tweenInfo,
				{TextTransparency = 0}
			)
			table.insert(activeTweens, cooldownTween)
			cooldownTween:Play()
		end

		print("Elemento " .. element.Name .. " apareceu (" .. getPlayerRole() .. ")")
	end)
end

local function fadeAllKeysInSimultaneously()
	local uiContainer = gui:FindFirstChild("UI")
	if not uiContainer then return end

	local tweenInfo = TweenInfo.new(
		ANIMATION_CONFIG.KEY_FADE_DURATION,
		ANIMATION_CONFIG.EASING_STYLE,
		ANIMATION_CONFIG.EASING_DIRECTION
	)

	local elementOrder = getElementOrder()
	for _, elementName in ipairs(elementOrder) do
		local element = uiContainer:FindFirstChild(elementName)
		if element then
			local keyElement = element:FindFirstChild("Key")
			if keyElement and (keyElement:IsA("TextLabel") or keyElement:IsA("TextButton")) then
				local keyTween = TweenService:Create(
					keyElement,
					tweenInfo,
					{TextTransparency = 0}
				)
				table.insert(activeTweens, keyTween)
				keyTween:Play()
			end
		end
	end

	print("Todas as Keys apareceram simultaneamente (" .. getPlayerRole() .. ")")
end

local function fadeElementOut(element, delay)
	if not element then return end

	local tweenInfo = TweenInfo.new(
		ANIMATION_CONFIG.FADE_OUT_DURATION,
		ANIMATION_CONFIG.EASING_STYLE,
		ANIMATION_CONFIG.EASING_DIRECTION
	)

	spawn(function()
		task.wait(delay)

		local childElements = {element:FindFirstChild("Cooldown"), element:FindFirstChild("Key")}
		for _, childElement in pairs(childElements) do
			if childElement and (childElement:IsA("TextLabel") or childElement:IsA("TextButton")) then
				local textTween = TweenService:Create(
					childElement,
					TweenInfo.new(ANIMATION_CONFIG.FADE_OUT_DURATION * 0.7, ANIMATION_CONFIG.EASING_STYLE, ANIMATION_CONFIG.EASING_DIRECTION),
					{TextTransparency = 1}
				)
				table.insert(activeTweens, textTween)
				textTween:Play()
			end
		end

		local targetProperties = {}
		if element:IsA("ImageLabel") or element:IsA("ImageButton") then
			targetProperties.ImageTransparency = 1
		elseif element:IsA("TextLabel") or element:IsA("TextButton") then
			targetProperties.TextTransparency = 1
		elseif element:IsA("Frame") then
			targetProperties.BackgroundTransparency = 1
		end

		local mainTween = TweenService:Create(element, tweenInfo, targetProperties)
		table.insert(activeTweens, mainTween)
		mainTween:Play()

		print("Elemento " .. element.Name .. " desapareceu")
	end)
end

local function applySequentialFadeTransition(enabled)
	local role = getPlayerRole()
	print("Iniciando animacao sequencial " .. role .. "UI: " .. (enabled and "IN" or "OUT"))

	clearActiveTweens()

	if enabled then
		local uiElement = gui:FindFirstChild("UI")
		if uiElement then
			setElementTransparency(uiElement, 1)

			-- Esconder todos os elementos primeiro
			local allElements = {"Run", "Ability", "Door", "Taunt", "Lamp"}
			for _, elementName in ipairs(allElements) do
				local element = uiElement:FindFirstChild(elementName)
				if element then
					setElementTransparency(element, 1)
					setCooldownTransparency(element, 1)
					setKeyTransparency(element, 1)
				end
			end
		end

		gui.Enabled = true

		spawn(function()
			-- 1. Mostrar UI primeiro
			local uiTween = fadeUIIn()
			if uiTween then
				uiTween.Completed:Wait()
			else
				task.wait(ANIMATION_CONFIG.UI_FADE_DURATION)
			end

			print("UI terminado - iniciando elementos (" .. role .. ")")

			-- 2. Mostrar elementos na ordem correta baseada no papel
			local uiContainer = gui:FindFirstChild("UI")
			if uiContainer then
				local elementOrder = getElementOrder()

				for i, elementName in ipairs(elementOrder) do
					local element = uiContainer:FindFirstChild(elementName)
					if element then
						fadeElementIn(element, (i - 1) * ANIMATION_CONFIG.ELEMENT_STAGGER_DELAY)
					end
				end

				local elementsDelay = (#elementOrder - 1) * ANIMATION_CONFIG.ELEMENT_STAGGER_DELAY + ANIMATION_CONFIG.ELEMENT_FADE_DURATION
				task.wait(elementsDelay)

				print("Elementos terminados - iniciando keys (" .. role .. ")")

				-- 3. Mostrar todas as keys simultaneamente por último
				fadeAllKeysInSimultaneously()
			end
		end)

		print("Animacao sequencial iniciada (" .. role .. "): UI > Elementos > Keys")

	else
		local uiElement = gui:FindFirstChild("UI")
		if uiElement then
			local elementOrder = getElementOrder()
			local reverseOrder = {}
			for i = #elementOrder, 1, -1 do
				table.insert(reverseOrder, elementOrder[i])
			end

			for i, elementName in ipairs(reverseOrder) do
				local element = uiElement:FindFirstChild(elementName)
				if element then
					local delay = (i - 1) * ANIMATION_CONFIG.FADE_OUT_STAGGER
					fadeElementOut(element, delay)
				end
			end

			local uiDelay = #reverseOrder * ANIMATION_CONFIG.FADE_OUT_STAGGER
			fadeElementOut(uiElement, uiDelay)
		end

		spawn(function()
			local elementOrder = getElementOrder()
			local totalDuration = (#elementOrder + 1) * ANIMATION_CONFIG.FADE_OUT_STAGGER + ANIMATION_CONFIG.FADE_OUT_DURATION
			task.wait(totalDuration + 0.2)

			if gui.Parent and gui.Enabled then
				gui.Enabled = false
				print("GUI desabilitado")
			end
		end)

		print("Fade OUT iniciado (" .. role .. ")")
	end
end

ReplicatedStorage.Events.Server.ToggleSurvivorUI.OnClientEvent:Connect(function(enabled)
	applySequentialFadeTransition(enabled)
	print("SurvivorGUI " .. (enabled and "ATIVADO" or "DESATIVADO") .. " para " .. player.Name .. " (" .. getPlayerRole() .. ")")
end)

ReplicatedStorage.Events.Server.EndCountdown.OnClientEvent:Connect(function()
	local hasSurvivorTag = player:FindFirstChild("Contestant") ~= nil or player:FindFirstChild("Hero") ~= nil
	if hasSurvivorTag then
		applySequentialFadeTransition(true)
		print("Countdown finalizado - UI ativado para sobrevivente")
	end
end)

player.AncestryChanged:Connect(function()
	if not player:IsDescendantOf(game) then
		applySequentialFadeTransition(false)
		print("Jogador saindo - desativando UI")
	end
end)

script.AncestryChanged:Connect(function()
	if not script.Parent then
		clearActiveTweens()
		print("SurvivorUIToggleHandler limpo")
	end
end)

print("SurvivorUIToggleHandler inicializado")