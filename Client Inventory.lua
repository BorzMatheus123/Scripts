-- ========================================================================
-- Client Inventory.lua
-- Script modularizado para gerenciar o inventário do jogador
-- ========================================================================

-- Serviços
local player = game.Players.LocalPlayer
local inventoryGui = script.Parent
local Workspace = game:GetService("Workspace")

-- Importar módulos
local ConfigModule = require(script.ConfigModule)
local DisplayModule = require(script.DisplayModule)
local StatsModule = require(script.StatsModule)
local CostumesModule = require(script.CostumesModule)
local InventoryItemsModule = require(script.InventoryItemsModule)
local InventoryManagerModule = require(script.InventoryManagerModule)

-- Modelos
local inventoryModel = Workspace:WaitForChild("Inventory")
local interface1 = inventoryModel:WaitForChild("Interface1")
local interface2 = inventoryModel:WaitForChild("Interface2")
local interface3 = inventoryModel:WaitForChild("Interface3")

-- Referências da UI
local slashersBtn = interface1:WaitForChild("SurfaceGui"):WaitForChild("SlashersButton")
local heroesBtn = interface1:WaitForChild("SurfaceGui"):WaitForChild("HeroesButton")
local tauntsBtn = interface1:WaitForChild("SurfaceGui"):WaitForChild("TauntsButton")
local deathSoundsBtn = interface1:WaitForChild("SurfaceGui"):WaitForChild("DeathSoundsButton")
local gearsBtn = interface1:WaitForChild("SurfaceGui"):WaitForChild("GearsButton")
local lampsBtn = interface1:WaitForChild("SurfaceGui"):WaitForChild("LampsButton")
local posesBtn = interface1:WaitForChild("SurfaceGui"):WaitForChild("PosesButton")
local toggleBtn = inventoryModel:WaitForChild("Toggle"):WaitForChild("SurfaceGui"):WaitForChild("ToggleButton")
local closeBtn = interface1:WaitForChild("SurfaceGui"):WaitForChild("Close")

local slashersFrame = interface1:WaitForChild("SurfaceGui"):WaitForChild("Slashers")
local heroesFrame = interface1:WaitForChild("SurfaceGui"):WaitForChild("Heroes")
local tauntsFrame = interface1:WaitForChild("SurfaceGui"):WaitForChild("Taunts")
local deathSoundsFrame = interface1:WaitForChild("SurfaceGui"):WaitForChild("DeathSounds")
local gearsFrame = interface1:WaitForChild("SurfaceGui"):WaitForChild("Gears")
local lampsFrame = interface1:WaitForChild("SurfaceGui"):WaitForChild("Lamps")
local posesFrame = interface1:WaitForChild("SurfaceGui"):WaitForChild("Poses")

local description = interface2:WaitForChild("SurfaceGui"):WaitForChild("Description")
local stats = interface2:WaitForChild("SurfaceGui"):WaitForChild("Stats")
local infoLabel = interface2:WaitForChild("SurfaceGui"):WaitForChild("Info")

local costumesFrame = interface2:WaitForChild("SurfaceGui"):WaitForChild("Costumes")

local statsSlashersFrame = interface3:WaitForChild("SurfaceGui"):WaitForChild("StatsSlashers")
local statsHeroesFrame = interface3:WaitForChild("SurfaceGui"):WaitForChild("StatsHeroes")
local statsGearsFrame = interface3:WaitForChild("SurfaceGui"):WaitForChild("StatsGears")

local itemTemplate = script.Template
local soundsTemplate = script.TemplateSounds
local costumesTemplate = script.TemplateCostumes

-- Áudios
local equipSound = inventoryGui.EquipSound
local errorSound = inventoryGui.ErrorSound
local clickSound = inventoryGui.ClickSound

local lastActiveCategory = nil
local lastActiveButton = nil

local function playClickSound()
	if clickSound then
		clickSound:Play()
	end
end

-- Sistema de cores dos botões
local defaultButtonColor = Color3.fromRGB(154, 154, 154)
local slashersActiveColor = Color3.fromRGB(255, 0, 0) -- Vermelho
local heroesActiveColor = Color3.fromRGB(255, 255, 0) -- Amarelo
local otherActiveColor = Color3.fromRGB(255, 255, 255) -- Branco

local allButtons = {slashersBtn, heroesBtn, tauntsBtn, deathSoundsBtn, gearsBtn, lampsBtn, posesBtn}

-- Função para resetar todas as cores dos botões para a cor padrão
local function resetAllButtonColors()
	for _, button in pairs(allButtons) do
		-- Tentar diferentes estruturas possíveis do botão
		if button:IsA("TextButton") then
			-- Se for um TextButton direto
			button.TextColor3 = defaultButtonColor
		elseif button:FindFirstChild("TextLabel") then
			-- Se tiver um TextLabel filho
			button.TextLabel.TextColor3 = defaultButtonColor
		elseif button.ClassName == "TextLabel" then
			-- Se for um TextLabel direto
			button.TextColor3 = defaultButtonColor
		else
			-- Debug: tentar encontrar qualquer TextLabel ou TextButton dentro
			for _, child in pairs(button:GetDescendants()) do
				if child:IsA("TextLabel") or child:IsA("TextButton") then
					child.TextColor3 = defaultButtonColor
					break
				end
			end
		end
	end
end

-- Função para definir cor ativa de um botão específico
local function setActiveButtonColor(button, color)
	resetAllButtonColors()
	-- Tentar diferentes estruturas possíveis do botão
	if button:IsA("TextButton") then
		-- Se for um TextButton direto
		button.TextColor3 = color
	elseif button:FindFirstChild("TextLabel") then
		-- Se tiver um TextLabel filho
		button.TextLabel.TextColor3 = color
	elseif button.ClassName == "TextLabel" then
		-- Se for um TextLabel direto
		button.TextColor3 = color
	else
		-- Debug: tentar encontrar qualquer TextLabel ou TextButton dentro
		for _, child in pairs(button:GetDescendants()) do
			if child:IsA("TextLabel") or child:IsA("TextButton") then
				child.TextColor3 = color
				break
			end
		end
	end

	-- Debug: imprimir informações do botão para ajudar a identificar a estrutura
	print("Botão clicado:", button.Name, "- Classe:", button.ClassName)
	for _, child in pairs(button:GetChildren()) do
		print("  Filho:", child.Name, "- Classe:", child.ClassName)
	end
end

-- Variáveis de estado
local lastSelectedFrame = nil
local currentSelectedItems = {
	slasher = nil,
	hero = nil,
	taunt = nil,
	deathSound = nil,
	gear = nil,
	pose = nil,
	lamp = nil
}
local currentItemTypes = {
	slasher = nil,
	hero = nil,
	taunt = nil,
	deathSound = nil,
	gear = nil,
	pose = nil,
	lamp = nil
}
local currentSkinDisplayModel = nil

_G.CurrentSelectedObject = nil
_G.CurrentItemType = nil
local showingStats = false

-- Configuração inicial
slashersFrame.Visible = false
heroesFrame.Visible = false
tauntsFrame.Visible = false
deathSoundsFrame.Visible = false
gearsFrame.Visible = false
lampsFrame.Visible = false
posesFrame.Visible = false
statsSlashersFrame.Visible = false
statsHeroesFrame.Visible = false
statsGearsFrame.Visible = false
costumesFrame.Visible = false

-- Inicialmente esconder tudo
description.Visible = false
stats.Visible = false
infoLabel.Visible = false

-- Função para alternar entre descrição e stats
local function toggleDisplay()
	if not _G.CurrentSelectedObject then return end

	showingStats = not showingStats
	_G.InventoryShowingStats = showingStats

	playClickSound()

	-- Esconder tudo primeiro
	description.Visible = false
	infoLabel.Visible = false
	stats.Visible = false
	statsSlashersFrame.Visible = false
	statsHeroesFrame.Visible = false
	statsGearsFrame.Visible = false

	if showingStats then
		-- Mostrar stats
		stats.Visible = true
		StatsModule.displayStats(_G.CurrentSelectedObject, _G.CurrentItemType, statsSlashersFrame, statsHeroesFrame, statsGearsFrame)
	else
		-- Mostrar descrição
		description.Visible = true
		infoLabel.Visible = true
	end
end

-- Conectar o botão toggle
toggleBtn.MouseButton1Click:Connect(toggleDisplay)

-- Função para limpar frames
local function clearFrames()
	for _, child in pairs(slashersFrame.Folder:GetChildren()) do
		if child:IsA("Frame") then child:Destroy() end
	end
	for _, child in pairs(heroesFrame.Folder:GetChildren()) do
		if child:IsA("Frame") then child:Destroy() end
	end
	for _, child in pairs(tauntsFrame.Folder:GetChildren()) do
		if child:IsA("Frame") then child:Destroy() end
	end
	for _, child in pairs(deathSoundsFrame.Folder:GetChildren()) do
		if child:IsA("Frame") then child:Destroy() end
	end
	for _, child in pairs(gearsFrame.Folder:GetChildren()) do
		if child:IsA("Frame") then child:Destroy() end
	end
	for _, child in pairs(costumesFrame.Folder:GetChildren()) do
		if child:IsA("Frame") then child:Destroy() end
	end
	for _, child in pairs(lampsFrame.Folder:GetChildren()) do
		if child:IsA("Frame") then child:Destroy() end
	end
	for _, child in pairs(posesFrame.Folder:GetChildren()) do
		if child:IsA("Frame") then child:Destroy() end
	end
end

-- Função para limpar display e resetar estado
local function clearDisplayDetails(clearModels)
	if clearModels == nil or clearModels then
		currentSkinDisplayModel = DisplayModule.clearDisplayDetails(true, statsSlashersFrame, statsHeroesFrame, statsGearsFrame, costumesFrame, currentSkinDisplayModel)
	end

	-- Limpar variáveis de controle do toggle
	_G.CurrentSelectedObject = nil
	_G.CurrentItemType = nil
	-- NÃO resetar showingStats aqui - será controlado por categoria

	-- Esconder TUDO inicialmente
	description.Visible = false
	infoLabel.Visible = false
	stats.Visible = false

	-- Limpar stats
	statsSlashersFrame.Visible = false
	statsHeroesFrame.Visible = false
	statsGearsFrame.Visible = false
end

-- Função para ajustar câmera
local function adjustCamera()
	local inventoryModel = game.Workspace:FindFirstChild("Inventory")
	if not inventoryModel then
		warn("Modelo Inventory não encontrado no Workspace!")
		game.Workspace.CurrentCamera.CameraType = Enum.CameraType.Scriptable
		game.Workspace.CurrentCamera.CFrame = CFrame.new(Vector3.new(0, 5, 10), Vector3.new(0, 0, 0))
		return
	end

	local cameraPart = inventoryModel:FindFirstChild("CameraPart")
	if cameraPart then
		game.Workspace.CurrentCamera.CameraType = Enum.CameraType.Scriptable
		game.Workspace.CurrentCamera.CFrame = cameraPart.CFrame
	else
		warn("CameraPart não encontrado no modelo Inventory no Workspace!")
		game.Workspace.CurrentCamera.CameraType = Enum.CameraType.Scriptable
		game.Workspace.CurrentCamera.CFrame = CFrame.new(Vector3.new(0, 5, 10), Vector3.new(0, 0, 0))
	end
end

-- Função para configurar visibilidade das abas
local function setupTabVisibility(
	slashersVisible, heroesVisible, tauntsVisible, deathSoundsVisible, 
	gearsVisible, lampsVisible, posesVisible, showWhiteGoods, showTextElements
)
	slashersFrame.Visible = slashersVisible
	heroesFrame.Visible = heroesVisible
	tauntsFrame.Visible = tauntsVisible
	deathSoundsFrame.Visible = deathSoundsVisible
	gearsFrame.Visible = gearsVisible
	lampsFrame.Visible = lampsVisible
	posesFrame.Visible = posesVisible

	interface2.SurfaceGui.WhiteGoods2.Visible = showWhiteGoods
	interface2.SurfaceGui.WhiteGoods3.Visible = showWhiteGoods
	interface2.SurfaceGui.TextSlashers.Visible = showTextElements
	interface2.SurfaceGui.Stats.Visible = showTextElements

	if slashersVisible or heroesVisible or gearsVisible then
		toggleBtn.Visible = true
	else
		toggleBtn.Visible = false
	end
end

-- Função personalizada para carregar categoria e configurar toggle
local function loadCategoryWithToggle(inventoryFolder, itemType, targetFrame)
	-- Limpar display antes de carregar nova categoria
	clearDisplayDetails(true)

	-- SEMPRE mostrar Stats ao abrir uma categoria que tenha stats
	if itemType == "slasher" or itemType == "hero" or itemType == "gear" then
		showingStats = true
		_G.InventoryShowingStats = true
	else
		-- Para categorias sem stats
		showingStats = false
		_G.InventoryShowingStats = false
	end

	-- Carregar categoria usando o módulo existente
	currentSelectedItems, currentItemTypes, lastSelectedFrame, currentSkinDisplayModel = InventoryManagerModule.loadCategory(
		inventoryFolder, itemType, targetFrame, itemTemplate, soundsTemplate, 
		equipSound, errorSound, currentSelectedItems, currentItemTypes, 
		lastSelectedFrame, currentSkinDisplayModel, statsSlashersFrame, statsHeroesFrame, 
		statsGearsFrame, costumesFrame, costumesTemplate, slashersFrame, heroesFrame, gearsFrame
	)

	-- Após carregar, garantir que Stats está visível E atualizar descrição
	if showingStats and _G.CurrentSelectedObject then
		-- Atualizar a descrição ANTES de mostrar stats
		local infoText = "No description available"

		-- Para gears sem Costumes (que são Folders), buscar SettingsItem diretamente
		if itemType == "gear" and _G.CurrentSelectedObject:IsA("Folder") then
			local settingsFolder = _G.CurrentSelectedObject:FindFirstChild("SettingsItem")
			if settingsFolder then
				local infoAttribute = settingsFolder:GetAttribute("Info")
				if infoAttribute then
					infoText = infoAttribute
				end
			end
		else
			-- Para slashers, heroes e gears com Costumes (que são Models)
			infoText = ConfigModule.getSetting(_G.CurrentSelectedObject, "Info", "No description available")
		end

		infoLabel.Text = infoText

		-- Garantir estado limpo e correto
		description.Visible = false
		infoLabel.Visible = false
		stats.Visible = true
		statsSlashersFrame.Visible = false
		statsHeroesFrame.Visible = false
		statsGearsFrame.Visible = false

		-- Mostrar stats
		StatsModule.displayStats(_G.CurrentSelectedObject, _G.CurrentItemType, statsSlashersFrame, statsHeroesFrame, statsGearsFrame)
	end
end

-- Event Handlers para os botões
slashersBtn.MouseButton1Click:Connect(function()
	playClickSound()
	setActiveButtonColor(slashersBtn, slashersActiveColor)
	setupTabVisibility(true, false, false, false, false, false, false, true, true)
	loadCategoryWithToggle(player.SlasherInventory, "slasher", slashersFrame)
	lastActiveCategory = "slasher"
	lastActiveButton = slashersBtn
end)

heroesBtn.MouseButton1Click:Connect(function()
	playClickSound()
	setActiveButtonColor(heroesBtn, heroesActiveColor)
	setupTabVisibility(false, true, false, false, false, false, false, true, true)
	loadCategoryWithToggle(player.HeroInventory, "hero", heroesFrame)
	lastActiveCategory = "hero"
	lastActiveButton = heroesBtn
end)

tauntsBtn.MouseButton1Click:Connect(function()
	playClickSound()
	setActiveButtonColor(tauntsBtn, otherActiveColor)
	setupTabVisibility(false, false, true, false, false, false, false, false, false)
	loadCategoryWithToggle(player.TauntInventory, "taunt", tauntsFrame)
	lastActiveCategory = "taunt"
	lastActiveButton = tauntsBtn
end)

deathSoundsBtn.MouseButton1Click:Connect(function()
	playClickSound()
	setActiveButtonColor(deathSoundsBtn, otherActiveColor)
	setupTabVisibility(false, false, false, true, false, false, false, false, false)
	loadCategoryWithToggle(player.DeathSoundInventory, "deathSound", deathSoundsFrame)
	lastActiveCategory = "deathSound"
	lastActiveButton = deathSoundsBtn
end)

gearsBtn.MouseButton1Click:Connect(function()
	playClickSound()
	setActiveButtonColor(gearsBtn, otherActiveColor)
	setupTabVisibility(false, false, false, false, true, false, false, true, true)
	loadCategoryWithToggle(player.GearInventory, "gear", gearsFrame)
	lastActiveCategory = "gear"
	lastActiveButton = gearsBtn
end)

lampsBtn.MouseButton1Click:Connect(function()
	playClickSound()
	setActiveButtonColor(lampsBtn, otherActiveColor)
	setupTabVisibility(false, false, false, false, false, true, false, false, false)
	loadCategoryWithToggle(player.LampInventory, "lamp", lampsFrame)
	lastActiveCategory = "lamp"
	lastActiveButton = lampsBtn
end)

posesBtn.MouseButton1Click:Connect(function()
	playClickSound()
	setActiveButtonColor(posesBtn, otherActiveColor)
	setupTabVisibility(false, false, false, false, false, false, true, false, false)
	loadCategoryWithToggle(player.PoseInventory, "pose", posesFrame)
	lastActiveCategory = "pose"
	lastActiveButton = posesBtn
end)

closeBtn.MouseButton1Click:Connect(function()
	inventoryGui.Visible = false
	playClickSound()
end)

-- Event para quando o inventário se torna visível
inventoryGui:GetPropertyChangedSignal("Visible"):Connect(function()
	if inventoryGui.Visible then
		adjustCamera()
	end
end)

-- Event para quando novos itens são adicionados ao inventário
game.ReplicatedStorage.Events.Server.BadgeAwarded.OnClientEvent:Connect(function(itemName, inventoryFolderName)
	currentSelectedItems, currentItemTypes, lastSelectedFrame, currentSkinDisplayModel = InventoryManagerModule.updateInventory(
		itemName, inventoryFolderName, slashersFrame, heroesFrame, tauntsFrame, deathSoundsFrame, 
		gearsFrame, lampsFrame, posesFrame, itemTemplate, soundsTemplate, equipSound, errorSound, 
		currentSelectedItems, currentItemTypes, lastSelectedFrame, currentSkinDisplayModel, 
		statsSlashersFrame, statsHeroesFrame, statsGearsFrame, costumesFrame, costumesTemplate
	)
end)

-- Função para abrir a aba de slashers por padrão
local function openSlashersTab()
	if not lastActiveCategory then
		setActiveButtonColor(slashersBtn, slashersActiveColor)
		setupTabVisibility(true, false, false, false, false, false, false, true, true)
		loadCategoryWithToggle(player.SlasherInventory, "slasher", slashersFrame)
		lastActiveCategory = "slasher"
		lastActiveButton = slashersBtn
	else
		if lastActiveCategory == "slasher" then
			setActiveButtonColor(slashersBtn, slashersActiveColor)
			setupTabVisibility(true, false, false, false, false, false, false, true, true)
		elseif lastActiveCategory == "hero" then
			setActiveButtonColor(heroesBtn, heroesActiveColor)
			setupTabVisibility(false, true, false, false, false, false, false, true, true)
		elseif lastActiveCategory == "taunt" then
			setActiveButtonColor(tauntsBtn, otherActiveColor)
			setupTabVisibility(false, false, true, false, false, false, false, false, false)
		elseif lastActiveCategory == "deathSound" then
			setActiveButtonColor(deathSoundsBtn, otherActiveColor)
			setupTabVisibility(false, false, false, true, false, false, false, false, false)
		elseif lastActiveCategory == "gear" then
			setActiveButtonColor(gearsBtn, otherActiveColor)
			setupTabVisibility(false, false, false, false, true, false, false, true, true)
		elseif lastActiveCategory == "lamp" then
			setActiveButtonColor(lampsBtn, otherActiveColor)
			setupTabVisibility(false, false, false, false, false, true, false, false, false)
		elseif lastActiveCategory == "pose" then
			setActiveButtonColor(posesBtn, otherActiveColor)
			setupTabVisibility(false, false, false, false, false, false, true, false, false)
		end
	end
	adjustCamera()
end

-- Esta função deve ser chamada quando um item é selecionado no inventário
local function onItemSelected(itemObject, itemType)
	_G.CurrentSelectedObject = itemObject
	_G.CurrentItemType = itemType
	_G.InventoryShowingStats = showingStats

	-- Esconder tudo primeiro
	description.Visible = false
	infoLabel.Visible = false
	stats.Visible = false
	statsSlashersFrame.Visible = false
	statsHeroesFrame.Visible = false
	statsGearsFrame.Visible = false

	-- Para categorias com stats (slasher, hero, gear)
	if itemType == "slasher" or itemType == "hero" or itemType == "gear" then
		-- Sempre mostrar stats por padrão ao selecionar
		showingStats = true
		_G.InventoryShowingStats = true

		stats.Visible = true
		StatsModule.displayStats(itemObject, itemType, statsSlashersFrame, statsHeroesFrame, statsGearsFrame)

		-- Atualizar infoLabel para quando alternar (importante para gears)
		local infoText = "No description available"

		-- Para gears sem Costumes (que são Folders), buscar SettingsItem diretamente
		if itemType == "gear" and itemObject:IsA("Folder") then
			local settingsFolder = itemObject:FindFirstChild("SettingsItem")
			if settingsFolder then
				local infoAttribute = settingsFolder:GetAttribute("Info")
				if infoAttribute then
					infoText = infoAttribute
				end
			end
		else
			-- Para slashers, heroes e gears com Costumes (que são Models)
			if itemObject and ConfigModule and ConfigModule.getSetting then
				infoText = ConfigModule.getSetting(itemObject, "Info", "No description available")
			end
		end

		infoLabel.Text = infoText
	else
		-- Para outras categorias (taunt, deathSound, lamp, pose)
		showingStats = false
		_G.InventoryShowingStats = false
	end
end

_G.InventoryOnItemSelected = onItemSelected

openSlashersTab()