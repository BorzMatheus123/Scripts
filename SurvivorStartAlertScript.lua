-- =======================================================
-- SurvivorStartAlertScript.lua
-- Script para exibir alerta de início dos sobreviventes
-- =======================================================

-- Serviços
local player = game.Players.LocalPlayer
local gui = script.Parent

-- Servidores
local tweenService = game:GetService("TweenService")

-- Elementos da GUI
local alertText = gui:WaitForChild("Alert")

-- Sons
local suspenseSound = game.ReplicatedStorage.Sounds:WaitForChild("SurviveTheNightSound")

-- Função para mostrar o alerta de início dos sobreviventes
local function showSurvivorStartAlert(objectiveType)
	gui.Enabled = true
	alertText.Visible = false

	-- Definir o texto do objetivo (com validação)
	if objectiveType and objectiveType ~= "" then
		alertText.Text = objectiveType:upper()
	else
		alertText.Text = "ESCAPE!"
	end

	alertText.TextTransparency = 1 -- Começar invisível
	alertText.Visible = true
	print("🎯 Objetivo exibido:", alertText.Text, "para", player.Name)

	-- Animação de entrada do texto
	local showTweenInfo = TweenInfo.new(
		1, -- Duração da entrada
		Enum.EasingStyle.Linear,
		Enum.EasingDirection.In
	)
	local showTween = tweenService:Create(alertText, showTweenInfo, {TextTransparency = 0})
	showTween:Play()
	showTween.Completed:Wait()
	print("Texto do objetivo apareceu para", player.Name)

	-- Tocar o som de suspense
	local suspenseClone = suspenseSound:Clone()
	suspenseClone.Parent = gui
	suspenseClone:Play()
	suspenseClone.Ended:Connect(function()
		suspenseClone:Destroy()
	end)
	print("Som de suspense tocado para", player.Name)

	-- Esperar alguns segundos para o jogador ler
	wait(3)

	-- Animação de saída do texto
	local hideTweenInfo = TweenInfo.new(
		1.8, -- Duração do desaparecimento
		Enum.EasingStyle.Linear,
		Enum.EasingDirection.Out
	)
	local hideTween = tweenService:Create(alertText, hideTweenInfo, {TextTransparency = 1})
	hideTween:Play()
	hideTween.Completed:Wait()
	print("Texto do objetivo desapareceu para", player.Name)

	-- Finalizar
	alertText.Visible = false
	gui.Enabled = false

	-- Disparar evento para o servidor ao final do alerta
	game.ReplicatedStorage.Events.Server.EndSurvivorStartAlert:FireServer()
	print("EndSurvivorStartAlert disparado para", player.Name)
end

-- Conectar o evento remoto (agora recebe objectiveType como parâmetro)
game.ReplicatedStorage.Events.Server.ShowSurvivorStartAlert.OnClientEvent:Connect(function(objectiveType)
	showSurvivorStartAlert(objectiveType)
end)

-- Inicializar o GUI desativado
gui.Enabled = false