-- ========================================================================
-- InventoryItemsModule.lua
-- Módulo para criar e gerenciar itens do inventário
-- ========================================================================

-- Serviços
local Players = game:GetService("Players")

-- Importar módulos
local ConfigModule = require(script.Parent.ConfigModule)
local DisplayModule = require(script.Parent.DisplayModule)
local StatsModule = require(script.Parent.StatsModule)
local CostumesModule = require(script.Parent.CostumesModule)

local InventoryItemsModule = {}
local player = Players.LocalPlayer

-- Cores específicas para itens equipados
local function getEquippedColor(itemType)
	if itemType == "slasher" then
		return Color3.fromRGB(255, 0, 0)
	elseif itemType == "hero" then
		return Color3.fromRGB(255, 255, 0)
	else
		return Color3.fromRGB(0, 255, 0)
	end
end

function InventoryItemsModule.createInventoryItem(itemName, itemType, parentFrame, parentItemName, itemTemplate, soundsTemplate, equipSound, errorSound, currentSelectedItems, currentItemTypes, lastSelectedFrame, currentSkinDisplayModel, statsSlashersFrame, statsHeroesFrame, statsGearsFrame, costumesFrame, costumesTemplate, slashersFrame, heroesFrame, gearsFrame)
	if parentFrame.Folder:FindFirstChild(itemName) then
		return lastSelectedFrame, currentSelectedItems, currentItemTypes, currentSkinDisplayModel
	end

	local itemData, parentItem = InventoryItemsModule._getItemData(itemName, itemType, parentItemName)

	if not itemData then
		warn("Item data não encontrado para: " .. itemName .. " (tipo: " .. itemType .. ")")
		return lastSelectedFrame, currentSelectedItems, currentItemTypes, currentSkinDisplayModel
	end

	local frame = (itemType == "taunt" or itemType == "deathSound") and soundsTemplate:Clone() or itemTemplate:Clone()
	frame.Name = itemName

	local displayName = InventoryItemsModule._getDisplayName(itemName, itemType, itemData, parentItem)

	local title = frame:FindFirstChild("Title")
	if title then
		title.Text = displayName
	end

	local isEquipped, equippedCostume = InventoryItemsModule._isItemEquipped(itemName, itemType, parentItem)

	if isEquipped then
		title.TextColor3 = getEquippedColor(itemType)
		frame.BackgroundColor3 = Color3.fromRGB(40, 207, 31)
		lastSelectedFrame = frame
		currentSelectedItems[itemType] = equippedCostume or itemName
		currentItemTypes[itemType] = itemType
	else
		title.TextColor3 = Color3.fromRGB(255, 255, 255)
		frame.BackgroundColor3 = Color3.fromRGB(207, 207, 207)
	end

	frame.Parent = parentFrame.Folder

	local previewButton = frame:WaitForChild("Preview")
	previewButton.MouseButton1Click:Connect(function()
		lastSelectedFrame, currentSelectedItems, currentItemTypes, currentSkinDisplayModel = InventoryItemsModule._handlePreviewClick(
			itemName, itemType, parentItemName, parentFrame, itemData, parentItem, 
			equipSound, errorSound, currentSelectedItems, currentItemTypes, frame, 
			currentSkinDisplayModel, statsSlashersFrame, statsHeroesFrame, statsGearsFrame, 
			costumesFrame, costumesTemplate, slashersFrame, heroesFrame, gearsFrame
		)
	end)

	if itemType == "taunt" or itemType == "deathSound" then
		previewButton.MouseButton1Click:Connect(function()
			currentSkinDisplayModel = DisplayModule.displayInWardrobe(itemData, itemType, currentSkinDisplayModel)
		end)
	end

	return lastSelectedFrame, currentSelectedItems, currentItemTypes, currentSkinDisplayModel
end

function InventoryItemsModule._getItemData(itemName, itemType, parentItemName)
	local itemData = nil
	local parentItem = nil

	if itemType == "slasher" then
		local slasherFolder = game.ReplicatedStorage.Slashers:FindFirstChild(itemName)
		if not slasherFolder then 
			warn("Skin folder não encontrado: " .. itemName) 
			return nil, nil 
		end
		local costumesFolder = slasherFolder:FindFirstChild("Costumes")
		if not costumesFolder then 
			warn("Costumes folder não encontrado em: " .. slasherFolder.Name) 
			return nil, nil 
		end
		itemData = costumesFolder:FindFirstChild("DEFAULT")
		parentItem = slasherFolder

	elseif itemType == "hero" then
		local heroFolder = game.ReplicatedStorage.Heroes:FindFirstChild(itemName)
		if not heroFolder then 
			warn("Hero folder não encontrado: " .. itemName) 
			return nil, nil 
		end
		local costumesFolder = heroFolder:FindFirstChild("Costumes")
		if not costumesFolder then 
			warn("Costumes folder não encontrado em: " .. heroFolder.Name) 
			return nil, nil 
		end
		itemData = costumesFolder:FindFirstChild("DEFAULT")
		parentItem = heroFolder

	elseif itemType == "gear" then
		local gearFolder = game.ReplicatedStorage.Gears:FindFirstChild(itemName)
		if not gearFolder then
			warn("Pasta do gear não encontrada: " .. itemName)
			return nil, nil
		end

		local costumesFolder = gearFolder:FindFirstChild("Costumes")
		if costumesFolder and costumesFolder:FindFirstChild("DEFAULT") then
			itemData = costumesFolder:FindFirstChild("DEFAULT")
			parentItem = gearFolder
		else
			local settingsFolder = gearFolder:FindFirstChild("SettingsItem")
			if settingsFolder then
				itemData = gearFolder
				parentItem = gearFolder
			else
				warn("SettingItem não encontrado para o item: " .. itemName)
				return nil, nil
			end
		end

	elseif itemType == "taunt" then
		itemData = game.ReplicatedStorage.Taunts:FindFirstChild(itemName)
		if not itemData then 
			warn("Taunt não encontrado em ReplicatedStorage.Taunts: " .. itemName) 
			return nil, nil 
		end

	elseif itemType == "deathSound" then
		itemData = game.ReplicatedStorage.DeathSounds:FindFirstChild(itemName)
		if not itemData then 
			warn("DeathSound não encontrado em ReplicatedStorage.DeathSounds: " .. itemName) 
			return nil, nil 
		end

	elseif itemType == "lamp" then
		itemData = game.ReplicatedStorage.Lamps:FindFirstChild(itemName)
		if not itemData then 
			warn("Lamp não encontrada em ReplicatedStorage.Lamps: " .. itemName) 
			return nil, nil 
		end

	elseif itemType == "pose" then
		itemData = game.ReplicatedStorage.Poses:FindFirstChild(itemName)
		if not itemData then 
			warn("Pose não encontrada em ReplicatedStorage.Poses: " .. itemName) 
			return nil, nil 
		end
	end

	return itemData, parentItem
end

function InventoryItemsModule._getDisplayName(itemName, itemType, itemData, parentItem)
	local displayName = itemName

	if itemType == "slasher" or itemType == "hero" then
		if parentItem then
			local settingsFolder = parentItem:FindFirstChild("SettingsItem")
			if settingsFolder then
				local nameAttribute = settingsFolder:GetAttribute("Name")
				if nameAttribute then
					displayName = nameAttribute
				else
					displayName = parentItem.Name
				end
			else
				displayName = parentItem.Name
			end
		end
	elseif itemType == "gear" then
		local settingsFolder = itemData:FindFirstChild("SettingsItem")
		if settingsFolder then
			local nameAttribute = settingsFolder:GetAttribute("Name")
			if nameAttribute then
				displayName = nameAttribute
			else
				displayName = itemData.Name
			end
		else
			displayName = itemData.Name
		end
	end

	return displayName
end

function InventoryItemsModule._isItemEquipped(itemName, itemType, parentItem)
	local equippedValue = InventoryItemsModule._getEquippedValue(itemType)

	if not equippedValue or equippedValue == "" then
		return false, nil
	end

	local isEquipped = false
	local equippedCostume = nil

	if itemType == "slasher" or itemType == "hero" or itemType == "gear" then
		if parentItem then
			if equippedValue == parentItem.Name then
				isEquipped = true
				equippedCostume = parentItem.Name
			else
				local costumesFolder = parentItem:FindFirstChild("Costumes")
				if costumesFolder then
					for _, costume in pairs(costumesFolder:GetChildren()) do
						if equippedValue == costume.Name then
							isEquipped = true
							equippedCostume = costume.Name
							break
						end
					end
				end
			end

			if not isEquipped and itemType == "gear" then
				if equippedValue == itemName then
					isEquipped = true
					equippedCostume = itemName
				end
			end
		else
			isEquipped = equippedValue == itemName
			equippedCostume = itemName
		end
	else
		isEquipped = equippedValue == itemName
		equippedCostume = itemName
	end

	return isEquipped, equippedCostume
end

function InventoryItemsModule._getEquippedValue(itemType)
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

function InventoryItemsModule._handlePreviewClick(itemName, itemType, parentItemName, parentFrame, itemData, parentItem, equipSound, errorSound, currentSelectedItems, currentItemTypes, frame, currentSkinDisplayModel, statsSlashersFrame, statsHeroesFrame, statsGearsFrame, costumesFrame, costumesTemplate, slashersFrame, heroesFrame, gearsFrame)
	local currentEquippedValue = InventoryItemsModule._getEquippedValue(itemType)
	local shouldPreserveCurrentCostume = false
	local targetItemName = itemName

	if (itemType == "slasher" or itemType == "hero" or itemType == "gear") and parentItem then
		if currentEquippedValue and currentEquippedValue ~= "" then
			local costumesFolder = parentItem:FindFirstChild("Costumes")
			if costumesFolder then
				for _, costume in pairs(costumesFolder:GetChildren()) do
					if currentEquippedValue == costume.Name then
						shouldPreserveCurrentCostume = true
						targetItemName = currentEquippedValue
						break
					end
				end

				if currentEquippedValue == parentItem.Name then
					shouldPreserveCurrentCostume = true
					targetItemName = currentEquippedValue
				end
			end
		end
	end

	if not shouldPreserveCurrentCostume then
		if (itemType == "slasher" or itemType == "hero" or itemType == "gear") and parentItem then
			local costumesFolder = parentItem:FindFirstChild("Costumes")
			if costumesFolder and costumesFolder:FindFirstChild("DEFAULT") then
				targetItemName = "DEFAULT"
			else
				targetItemName = itemName
			end
		else
			targetItemName = itemName
		end
	end

	local parentItemType = itemType
	local result = game.ReplicatedStorage.Events.Server.BuyItem:InvokeServer(targetItemName, itemType, parentItemType, parentItem and parentItem.Name or itemName)

	if result == "equipped" then
		for _, otherFrame in pairs(parentFrame.Folder:GetChildren()) do
			if otherFrame:IsA("Frame") then
				local otherTitle = otherFrame:FindFirstChild("Title")
				if otherFrame.Name == itemName then
					otherTitle.TextColor3 = getEquippedColor(itemType)
					otherFrame.BackgroundColor3 = Color3.fromRGB(40, 207, 31)
				else
					otherTitle.TextColor3 = Color3.fromRGB(255, 255, 255)
					otherFrame.BackgroundColor3 = Color3.fromRGB(207, 207, 207)
				end
			end
		end
		equipSound:Play()
		DisplayModule.playSandEffect()
		currentSelectedItems[itemType] = targetItemName
		currentItemTypes[itemType] = itemType
	elseif result == "failed" then
		errorSound:Play()
	end

	local lastSelectedFrame = frame

	local displayItemData = itemData
	if shouldPreserveCurrentCostume and parentItem then
		local costumesFolder = parentItem:FindFirstChild("Costumes")
		if costumesFolder then
			local equippedCostume = costumesFolder:FindFirstChild(targetItemName)
			if equippedCostume then
				displayItemData = equippedCostume
			end
		end
	end

	currentSkinDisplayModel = DisplayModule.displayInWardrobe(displayItemData, itemType, currentSkinDisplayModel)

	if itemType == "lamp" then
	elseif itemType == "slasher" or itemType == "hero" or itemType == "gear" then
		if displayItemData then
			DisplayModule.playItemSound(displayItemData, itemType)
		end
	end

	StatsModule.displayStats(displayItemData, itemType, statsSlashersFrame, statsHeroesFrame, statsGearsFrame)

	if (itemType == "slasher" or itemType == "hero") and parentItem then
		currentSkinDisplayModel, currentSelectedItems, currentItemTypes = CostumesModule.displayCostumes(
			parentItem, itemType, costumesFrame, costumesTemplate, equipSound, errorSound, 
			currentSelectedItems, currentItemTypes, currentSkinDisplayModel, statsSlashersFrame, 
			statsHeroesFrame, statsGearsFrame, slashersFrame, heroesFrame, gearsFrame
		)
	elseif itemType == "gear" and parentItem then
		local costumesFolder = parentItem:FindFirstChild("Costumes")
		if costumesFolder and #costumesFolder:GetChildren() > 0 then
			currentSkinDisplayModel, currentSelectedItems, currentItemTypes = CostumesModule.displayCostumes(
				parentItem, itemType, costumesFrame, costumesTemplate, equipSound, errorSound, 
				currentSelectedItems, currentItemTypes, currentSkinDisplayModel, statsSlashersFrame, 
				statsHeroesFrame, statsGearsFrame, slashersFrame, heroesFrame, gearsFrame
			)
		else
			costumesFrame.Visible = false
		end
	else
		costumesFrame.Visible = false
	end

	return lastSelectedFrame, currentSelectedItems, currentItemTypes, currentSkinDisplayModel
end

return InventoryItemsModule