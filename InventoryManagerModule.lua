-- ========================================================================
-- InventoryManagerModule.lua
-- Módulo principal para gerenciar o carregamento de categorias do inventário
-- ========================================================================

-- Serviços
local Players = game:GetService("Players")

-- Importar módulos
local InventoryItemsModule = require(script.Parent.InventoryItemsModule)
local DisplayModule = require(script.Parent.DisplayModule)
local StatsModule = require(script.Parent.StatsModule)
local CostumesModule = require(script.Parent.CostumesModule)
local ConfigModule = require(script.Parent.ConfigModule)

local InventoryManagerModule = {}
local player = Players.LocalPlayer

function InventoryManagerModule.loadCategory(inventoryFolder, itemType, targetFrame, itemTemplate, soundsTemplate, equipSound, errorSound, currentSelectedItems, currentItemTypes, lastSelectedFrame, currentSkinDisplayModel, statsSlashersFrame, statsHeroesFrame, statsGearsFrame, costumesFrame, costumesTemplate, slashersFrame, heroesFrame, gearsFrame)
	for _, child in pairs(targetFrame.Folder:GetChildren()) do
		if child:IsA("Frame") then child:Destroy() end
	end

	local shouldClearDisplay = false

	if currentItemTypes and currentSelectedItems then
		local hasCurrentSelection = false
		for itemTypeKey, _ in pairs(currentSelectedItems) do
			if currentItemTypes[itemTypeKey] == itemTypeKey and itemTypeKey ~= itemType then
				hasCurrentSelection = true
				break
			end
		end

		if hasCurrentSelection then
			shouldClearDisplay = true
		end
	end

	if shouldClearDisplay then
		costumesFrame.Visible = false
		currentSkinDisplayModel = DisplayModule.clearDisplayDetails(true, statsSlashersFrame, statsHeroesFrame, statsGearsFrame, costumesFrame, currentSkinDisplayModel)
	end

	local addedItems = {}

	if itemType == "slasher" or itemType == "hero" then
		lastSelectedFrame, currentSelectedItems, currentItemTypes, currentSkinDisplayModel = InventoryManagerModule._loadSlashersOrHeroes(inventoryFolder, itemType, targetFrame, itemTemplate, soundsTemplate, equipSound, errorSound, currentSelectedItems, currentItemTypes, lastSelectedFrame, currentSkinDisplayModel, statsSlashersFrame, statsHeroesFrame, statsGearsFrame, costumesFrame, costumesTemplate, slashersFrame, heroesFrame, gearsFrame, addedItems)
	elseif itemType == "gear" then
		lastSelectedFrame, currentSelectedItems, currentItemTypes, currentSkinDisplayModel = InventoryManagerModule._loadGears(inventoryFolder, itemType, targetFrame, itemTemplate, soundsTemplate, equipSound, errorSound, currentSelectedItems, currentItemTypes, lastSelectedFrame, currentSkinDisplayModel, statsSlashersFrame, statsHeroesFrame, statsGearsFrame, costumesFrame, costumesTemplate, slashersFrame, heroesFrame, gearsFrame, addedItems)
	else
		costumesFrame.Visible = false

		for _, item in pairs(inventoryFolder:GetChildren()) do
			if not addedItems[item.Name] then
				lastSelectedFrame, currentSelectedItems, currentItemTypes, currentSkinDisplayModel = InventoryItemsModule.createInventoryItem(
					item.Name, itemType, targetFrame, nil, itemTemplate, soundsTemplate, 
					equipSound, errorSound, currentSelectedItems, currentItemTypes, 
					lastSelectedFrame, currentSkinDisplayModel, statsSlashersFrame, statsHeroesFrame, 
					statsGearsFrame, costumesFrame, costumesTemplate, slashersFrame, heroesFrame, gearsFrame
				)
				addedItems[item.Name] = true
			end
		end
	end

	lastSelectedFrame, currentSelectedItems, currentItemTypes, currentSkinDisplayModel = InventoryManagerModule._displayEquippedItem(itemType, targetFrame, currentSelectedItems, currentItemTypes, lastSelectedFrame, currentSkinDisplayModel, statsSlashersFrame, statsHeroesFrame, statsGearsFrame, costumesFrame, costumesTemplate, slashersFrame, heroesFrame, gearsFrame)

	return currentSelectedItems, currentItemTypes, lastSelectedFrame, currentSkinDisplayModel
end

function InventoryManagerModule._loadSlashersOrHeroes(inventoryFolder, itemType, targetFrame, itemTemplate, soundsTemplate, equipSound, errorSound, currentSelectedItems, currentItemTypes, lastSelectedFrame, currentSkinDisplayModel, statsSlashersFrame, statsHeroesFrame, statsGearsFrame, costumesFrame, costumesTemplate, slashersFrame, heroesFrame, gearsFrame, addedItems)
	local mainItemsAdded = {}

	-- Processar APENAS itens do inventário do jogador
	for _, item in pairs(inventoryFolder:GetChildren()) do
		local mainItemName = InventoryManagerModule._getMainItemName(item.Name, itemType)
		if mainItemName and not mainItemsAdded[mainItemName] then
			lastSelectedFrame, currentSelectedItems, currentItemTypes, currentSkinDisplayModel = InventoryItemsModule.createInventoryItem(
				mainItemName, itemType, targetFrame, nil, itemTemplate, soundsTemplate, 
				equipSound, errorSound, currentSelectedItems, currentItemTypes, 
				lastSelectedFrame, currentSkinDisplayModel, statsSlashersFrame, statsHeroesFrame, 
				statsGearsFrame, costumesFrame, costumesTemplate, slashersFrame, heroesFrame, gearsFrame
			)
			mainItemsAdded[mainItemName] = true
			addedItems[item.Name] = true
		end
	end

	return lastSelectedFrame, currentSelectedItems, currentItemTypes, currentSkinDisplayModel
end

function InventoryManagerModule._loadGears(inventoryFolder, itemType, targetFrame, itemTemplate, soundsTemplate, equipSound, errorSound, currentSelectedItems, currentItemTypes, lastSelectedFrame, currentSkinDisplayModel, statsSlashersFrame, statsHeroesFrame, statsGearsFrame, costumesFrame, costumesTemplate, slashersFrame, heroesFrame, gearsFrame, addedItems)
	local mainItemsAdded = {}

	-- Processar APENAS itens do inventário do jogador
	for _, item in pairs(inventoryFolder:GetChildren()) do
		local mainItemName = InventoryManagerModule._getMainItemName(item.Name, "gear")
		if mainItemName and not mainItemsAdded[mainItemName] then
			lastSelectedFrame, currentSelectedItems, currentItemTypes, currentSkinDisplayModel = InventoryItemsModule.createInventoryItem(
				mainItemName, itemType, targetFrame, nil, itemTemplate, soundsTemplate, 
				equipSound, errorSound, currentSelectedItems, currentItemTypes, 
				lastSelectedFrame, currentSkinDisplayModel, statsSlashersFrame, statsHeroesFrame, 
				statsGearsFrame, costumesFrame, costumesTemplate, slashersFrame, heroesFrame, gearsFrame
			)
			mainItemsAdded[mainItemName] = true
			addedItems[item.Name] = true
		end
	end

	return lastSelectedFrame, currentSelectedItems, currentItemTypes, currentSkinDisplayModel
end

function InventoryManagerModule._displayEquippedItem(itemType, targetFrame, currentSelectedItems, currentItemTypes, lastSelectedFrame, currentSkinDisplayModel, statsSlashersFrame, statsHeroesFrame, statsGearsFrame, costumesFrame, costumesTemplate, slashersFrame, heroesFrame, gearsFrame)
	local equippedValue = InventoryManagerModule._getEquippedValue(itemType)

	if equippedValue and equippedValue ~= "" then
		local itemData, parentItem = InventoryManagerModule._getEquippedItemData(equippedValue, itemType)

		if itemData then
			local parentName = parentItem and parentItem.Name or equippedValue

			currentSelectedItems[itemType] = parentName
			currentItemTypes[itemType] = itemType

			-- Encontrar e marcar o frame do item equipado como selecionado
			local itemFrame = targetFrame.Folder:FindFirstChild(parentName)
			if itemFrame then
				lastSelectedFrame = itemFrame
				itemFrame.BackgroundColor3 = Color3.fromRGB(85, 170, 85)

				for _, child in pairs(targetFrame.Folder:GetChildren()) do
					if child:IsA("Frame") and child ~= itemFrame then
						child.BackgroundColor3 = Color3.fromRGB(64, 64, 64)
					end
				end
			end

			-- Reexibir o item no wardrobe
			currentSkinDisplayModel = DisplayModule.displayInWardrobe(itemData, itemType, currentSkinDisplayModel)

			-- Configurar as variáveis para o sistema de toggle
			InventoryManagerModule._setupToggleForItem(itemData, itemType)

			-- Reestabelecer costumes para itens com sistema de costumes
			if (itemType == "slasher" or itemType == "hero") and parentItem then
				currentSkinDisplayModel, currentSelectedItems, currentItemTypes = CostumesModule.displayCostumes(
					parentItem, itemType, costumesFrame, costumesTemplate, nil, nil,
					currentSelectedItems, currentItemTypes, currentSkinDisplayModel, statsSlashersFrame, 
					statsHeroesFrame, statsGearsFrame, slashersFrame, heroesFrame, gearsFrame
				)
			elseif itemType == "gear" and parentItem then
				local costumesFolder = parentItem:FindFirstChild("Costumes")
				if costumesFolder and #costumesFolder:GetChildren() > 0 then
					currentSkinDisplayModel, currentSelectedItems, currentItemTypes = CostumesModule.displayCostumes(
						parentItem, itemType, costumesFrame, costumesTemplate, nil, nil,
						currentSelectedItems, currentItemTypes, currentSkinDisplayModel, statsSlashersFrame, 
						statsHeroesFrame, statsGearsFrame, slashersFrame, heroesFrame, gearsFrame
					)
				else
					costumesFrame.Visible = false
				end
			else
				costumesFrame.Visible = false
			end

			StatsModule.displayStats(itemData, itemType, statsSlashersFrame, statsHeroesFrame, statsGearsFrame)
		end
	else
		costumesFrame.Visible = false
	end

	return lastSelectedFrame, currentSelectedItems, currentItemTypes, currentSkinDisplayModel
end

function InventoryManagerModule._setupToggleForItem(itemData, itemType)
	-- Configurar as variáveis do sistema de toggle quando um item é exibido
	if _G.InventoryOnItemSelected and itemData then
		_G.InventoryOnItemSelected(itemData, itemType)
	end
end

function InventoryManagerModule.onItemSelected(itemData, itemType)
	InventoryManagerModule._setupToggleForItem(itemData, itemType)
end

function InventoryManagerModule._getEquippedValue(itemType)
	if itemType == "slasher" then
		return player.EquippedSlasher.Value
	elseif itemType == "hero" then
		return player.EquippedHero.Value
	elseif itemType == "taunt" then
		return player.EquippedTaunt.Value
	elseif itemType == "deathSound" then
		return player.EquippedDeathSound.Value
	elseif itemType == "gear" then
		return player.EquippedGear.Value
	elseif itemType == "lamp" then
		return player.EquippedLamp.Value
	elseif itemType == "pose" then
		return player.EquippedPose.Value
	end
	return nil
end

function InventoryManagerModule._getEquippedItemData(equippedValue, itemType)
	local itemData = nil
	local parentItem = nil

	if itemType == "slasher" then
		-- Tentar encontrar como item principal
		local slasherFolder = game.ReplicatedStorage.Slashers:FindFirstChild(equippedValue)
		if slasherFolder then
			local costumesFolder = slasherFolder:FindFirstChild("Costumes")
			if costumesFolder then
				itemData = costumesFolder:FindFirstChild("DEFAULT")
				parentItem = slasherFolder
			end
		else
			-- Procurar como costume
			for _, folder in pairs(game.ReplicatedStorage.Slashers:GetChildren()) do
				local costumesFolder = folder:FindFirstChild("Costumes")
				if costumesFolder then
					local costume = costumesFolder:FindFirstChild(equippedValue)
					if costume then
						itemData = costume
						parentItem = folder
						break
					end
				end
			end
		end

	elseif itemType == "hero" then
		-- Tentar encontrar como item principal
		local heroFolder = game.ReplicatedStorage.Heroes:FindFirstChild(equippedValue)
		if heroFolder then
			local costumesFolder = heroFolder:FindFirstChild("Costumes")
			if costumesFolder then
				itemData = costumesFolder:FindFirstChild("DEFAULT")
				parentItem = heroFolder
			end
		else
			-- Procurar como costume
			for _, folder in pairs(game.ReplicatedStorage.Heroes:GetChildren()) do
				local costumesFolder = folder:FindFirstChild("Costumes")
				if costumesFolder then
					local costume = costumesFolder:FindFirstChild(equippedValue)
					if costume then
						itemData = costume
						parentItem = folder
						break
					end
				end
			end
		end

	elseif itemType == "gear" then
		-- Tentar encontrar como item principal
		local gearFolder = game.ReplicatedStorage.Gears:FindFirstChild(equippedValue)
		if gearFolder then
			local costumesFolder = gearFolder:FindFirstChild("Costumes")
			if costumesFolder then
				itemData = costumesFolder:FindFirstChild("DEFAULT")
				parentItem = gearFolder
			else
				itemData = gearFolder
				parentItem = gearFolder
			end
		else
			-- Procurar como costume
			for _, folder in pairs(game.ReplicatedStorage.Gears:GetChildren()) do
				local costumesFolder = folder:FindFirstChild("Costumes")
				if costumesFolder then
					local costume = costumesFolder:FindFirstChild(equippedValue)
					if costume then
						itemData = costume
						parentItem = folder
						break
					end
				end
			end
		end

	elseif itemType == "taunt" then
		itemData = game.ReplicatedStorage.Taunts:FindFirstChild(equippedValue)

	elseif itemType == "deathSound" then
		itemData = game.ReplicatedStorage.DeathSounds:FindFirstChild(equippedValue)

	elseif itemType == "lamp" then
		itemData = game.ReplicatedStorage.Lamps:FindFirstChild(equippedValue)

	elseif itemType == "pose" then
		itemData = game.ReplicatedStorage.Poses:FindFirstChild(equippedValue)
	end

	return itemData, parentItem
end

function InventoryManagerModule.updateInventory(itemName, inventoryFolderName, slashersFrame, heroesFrame, tauntsFrame, deathSoundsFrame, gearsFrame, lampsFrame, posesFrame, itemTemplate, soundsTemplate, equipSound, errorSound, currentSelectedItems, currentItemTypes, lastSelectedFrame, currentSkinDisplayModel, statsSlashersFrame, statsHeroesFrame, statsGearsFrame, costumesFrame, costumesTemplate)
	local inventoryFolder = player:FindFirstChild(inventoryFolderName)
	local targetFrame, itemType = InventoryManagerModule._getFrameAndType(inventoryFolderName, slashersFrame, heroesFrame, tauntsFrame, deathSoundsFrame, gearsFrame, lampsFrame, posesFrame)

	if inventoryFolder and targetFrame and targetFrame.Visible then
		local existingFrame = targetFrame.Folder:FindFirstChild(itemName)
		if not existingFrame then
			lastSelectedFrame, currentSelectedItems, currentItemTypes, currentSkinDisplayModel = InventoryItemsModule.createInventoryItem(
				itemName, itemType, targetFrame, nil, itemTemplate, soundsTemplate, 
				equipSound, errorSound, currentSelectedItems, currentItemTypes, 
				lastSelectedFrame, currentSkinDisplayModel, statsSlashersFrame, statsHeroesFrame, 
				statsGearsFrame, costumesFrame, costumesTemplate, slashersFrame, heroesFrame, gearsFrame
			)
		end
	end

	return currentSelectedItems, currentItemTypes, lastSelectedFrame, currentSkinDisplayModel
end

function InventoryManagerModule._getFrameAndType(inventoryFolderName, slashersFrame, heroesFrame, tauntsFrame, deathSoundsFrame, gearsFrame, lampsFrame, posesFrame)
	if inventoryFolderName == "SlasherInventory" then
		return slashersFrame, "slasher"
	elseif inventoryFolderName == "HeroInventory" then
		return heroesFrame, "hero"
	elseif inventoryFolderName == "TauntInventory" then
		return tauntsFrame, "taunt"
	elseif inventoryFolderName == "DeathSoundInventory" then
		return deathSoundsFrame, "deathSound"
	elseif inventoryFolderName == "GearInventory" then
		return gearsFrame, "gear"
	elseif inventoryFolderName == "PoseInventory" then
		return posesFrame, "pose"
	elseif inventoryFolderName == "LampInventory" then
		return lampsFrame, "lamp"
	end
	return nil, nil
end

function InventoryManagerModule._getMainItemName(itemName, itemType)
	-- Identifica o item principal a partir do nome do costume/item
	if itemType == "slasher" then
		local slasherFolder = game.ReplicatedStorage.Slashers:FindFirstChild(itemName)
		if slasherFolder then
			return itemName
		end

		for _, folder in pairs(game.ReplicatedStorage.Slashers:GetChildren()) do
			local costumesFolder = folder:FindFirstChild("Costumes")
			if costumesFolder and costumesFolder:FindFirstChild(itemName) then
				return folder.Name
			end
		end

	elseif itemType == "hero" then
		local heroFolder = game.ReplicatedStorage.Heroes:FindFirstChild(itemName)
		if heroFolder then
			return itemName
		end

		for _, folder in pairs(game.ReplicatedStorage.Heroes:GetChildren()) do
			local costumesFolder = folder:FindFirstChild("Costumes")
			if costumesFolder and costumesFolder:FindFirstChild(itemName) then
				return folder.Name
			end
		end

	elseif itemType == "gear" then
		local gearFolder = game.ReplicatedStorage.Gears:FindFirstChild(itemName)
		if gearFolder then
			return itemName
		end

		for _, folder in pairs(game.ReplicatedStorage.Gears:GetChildren()) do
			local costumesFolder = folder:FindFirstChild("Costumes")
			if costumesFolder and costumesFolder:FindFirstChild(itemName) then
				return folder.Name
			end
		end
	end

	return itemName
end

return InventoryManagerModule